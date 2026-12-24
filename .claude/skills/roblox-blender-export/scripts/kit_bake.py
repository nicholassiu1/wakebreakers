# kit_bake: colour bake for close props (roblox-blender-export section 16).
# Each face's base colour (its palette texel, or its material's Principled Base Color) x surface noise by kind x
# ambient occlusion, plus a light edge from a Bevel node, written by a Cycles EMIT bake (no lights) into one map on a
# new UV (smart project at 66 degrees, a box pack, then the concave packer). The object is left with one Principled
# material showing the map and only the bake UV, named "UVMap". Kinds: paint, cloth, wood, plain, metal, crust.
#   Python: import kit_bake; kit_bake.bake(obj, "/out/Piece.png", palette=None, kinds=None) -> dict
#   CLI:    blender -b scene.blend --python kit_bake.py -- <out_dir> [ObjectName ...] [--palette path]
#           (no names = every mesh object) writes <out_dir>/<Name>.png and <Name>.fbx (section 2's export call, so
#           the mesh and its map come from one run) and prints one JSON line per object.
# MIT, RoDesignerAI/roblox-skills.
import json
import math
import os
import sys
import time

import bmesh
import bpy
from mathutils import Vector

# kind: AO strength, edge light, (noise scale, detail, amount): the table in section 16
FX = {
    "paint": (0.62, 0.05, (1.6, 2.0, 0.03)),
    "cloth": (0.42, 0.0, (26.0, 3.0, 0.07)),
    "wood": (0.55, 0.07, (2.2, 5.0, 0.2)),
    "plain": (0.5, 0.03, (1.6, 2.0, 0.03)),
    "metal": (0.45, 0.16, (1.6, 2.0, 0.03)),
    "crust": (0.5, 0.03, (2.5, 3.0, 0.1)),
}
# Below DENSE texels per stud the fine cloth noise and wood grain turn to speckle, so big pieces get coarser values
# (eat-chips furniture baked at 26-108 texels per stud with the fine ones, a 15-stud stall at 12 with the coarse ones).
DENSE = 20.0
CLOTH_COARSE = (3.0, 3.0, 0.05)
WOOD_MAP = {True: (7.0, 0.45), False: (1.5, 0.3)}   # noise mapping scale across and along the grain: dense, coarse
CRUST_TOP = (0.18, 0.30, 0.42)    # share of r, g, b a crust face loses as it turns up (golden-brown top, pale sides)
METAL_LIGHT = (0.35, -0.5, 0.79)  # the fixed light direction of metal
PACK_MARGIN = 0.004               # gap between UV islands, fraction of the map (4 texels at 1024)


def _face_kinds(me, kinds):
    """Kind name per face: the face int attribute "kind" through kinds {name: value}, else the material name's prefix
    ("wood_oak" -> wood). Anything else is plain."""
    attr = me.attributes.get("kind")
    if kinds and attr is not None and attr.domain == "FACE":
        inv = {v: k for k, v in kinds.items()}
        vals = [0] * len(me.polygons)
        attr.data.foreach_get("value", vals)
        names = [inv.get(v, "plain") for v in vals]
    else:
        mats = list(me.materials)
        names = []
        for p in me.polygons:
            m = mats[p.material_index] if p.material_index < len(mats) else None
            names.append(m.name.split("_")[0].split(".")[0].lower() if m else "plain")
    return [k if k in FX else "plain" for k in names]


def _grain_axes(me, faces):
    """Longest object-space axis (0 x, 1 y, 2 z) of the connected island of each listed face: the wood grain."""
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    axis = {}
    for i in faces:
        if i in axis:
            continue
        seen = {bm.faces[i]}
        stack = [bm.faces[i]]
        while stack:
            f = stack.pop()
            for e in f.edges:
                for g in e.link_faces:
                    if g not in seen:
                        seen.add(g)
                        stack.append(g)
        cos = [v.co for f in seen for v in f.verts]
        ext = [max(c[k] for c in cos) - min(c[k] for c in cos) for k in range(3)]
        a = max(range(3), key=lambda k: ext[k])
        for f in seen:
            axis[f.index] = a
    bm.free()
    return axis


def _base_colour(m):
    """Linear Base Color of a material, which is what an Emission bake needs (the map is written back as sRGB)."""
    if m is None:
        return (0.8, 0.8, 0.8, 1.0)
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
    return tuple(bsdf.inputs["Base Color"].default_value) if bsdf else tuple(m.diffuse_color)


def _new_material(name):
    m = bpy.data.materials.new(name)
    if m.node_tree is None:     # Blender 4.x; in 5.x new materials have nodes
        m.use_nodes = True
    return m


def _kind_material(name, kind, axis, dense, colour, pal, palette_uv, ao_distance, bevel_radius):
    ao_s, edge_e, (n_scale, n_detail, amp) = FX[kind]
    if kind == "cloth" and not dense:
        n_scale, n_detail, amp = CLOTH_COARSE
    m = _new_material(name)
    nt = m.node_tree
    nt.nodes.clear()
    N, Lk = nt.nodes.new, nt.links.new

    def math_node(op, a, b):
        n = N("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                Lk(v, n.inputs[i])
        return n.outputs[0]

    def vec_node(op, a, b):
        n = N("ShaderNodeVectorMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, tuple):
                n.inputs[i].default_value = v
            else:
                Lk(v, n.inputs[i])
        # a dot product is on "Value": a link from the hidden "Vector" output is dropped and the input falls back to
        # its default (0.5), which put the full edge light on every face
        return n.outputs["Value"] if op == "DOT_PRODUCT" else n.outputs[0]

    def scale_node(v, s):
        n = N("ShaderNodeVectorMath")
        n.operation = "SCALE"
        if isinstance(v, tuple):
            n.inputs[0].default_value = v
        else:
            Lk(v, n.inputs[0])
        Lk(s, n.inputs["Scale"])
        return n.outputs[0]

    out = N("ShaderNodeOutputMaterial")
    emit = N("ShaderNodeEmission")
    Lk(emit.outputs[0], out.inputs["Surface"])
    if pal is not None:
        uvn = N("ShaderNodeUVMap")
        uvn.uv_map = palette_uv
        tex = N("ShaderNodeTexImage")
        tex.image = pal
        tex.interpolation = "Closest"
        Lk(uvn.outputs["UV"], tex.inputs["Vector"])
        base = tex.outputs["Color"]
    else:
        rgb = N("ShaderNodeRGB")
        rgb.outputs[0].default_value = colour
        base = rgb.outputs[0]

    coord = N("ShaderNodeTexCoord")
    mapping = N("ShaderNodeMapping")
    noise = N("ShaderNodeTexNoise")
    Lk(coord.outputs["Object"], mapping.inputs["Vector"])
    Lk(mapping.outputs["Vector"], noise.inputs["Vector"])
    if kind == "wood":
        across, along = WOOD_MAP[dense]
        sc = [across] * 3
        sc[axis] = along
        mapping.inputs["Scale"].default_value = sc
    noise.inputs["Scale"].default_value = n_scale
    noise.inputs["Detail"].default_value = n_detail
    noise.inputs["Roughness"].default_value = 0.62 if kind == "wood" else 0.5
    k = math_node("ADD", math_node("MULTIPLY", math_node("SUBTRACT", noise.outputs["Fac"], 0.5), amp * 2), 1.0)

    ao = N("ShaderNodeAmbientOcclusion")
    ao.samples = 24
    ao.only_local = True
    ao.inputs["Distance"].default_value = ao_distance
    shade = math_node("MULTIPLY", k, math_node("ADD", math_node("MULTIPLY", ao.outputs["AO"], ao_s), 1.0 - ao_s))
    if kind == "metal":
        g = N("ShaderNodeNewGeometry")
        d = vec_node("DOT_PRODUCT", g.outputs["True Normal"], tuple(Vector(METAL_LIGHT).normalized()))
        shade = math_node("MULTIPLY", shade, math_node("ADD", math_node("MULTIPLY", d, 0.2), 0.9))
    colour_out = scale_node(base, shade)
    if kind == "crust":
        g = N("ShaderNodeNewGeometry")
        sep = N("ShaderNodeSeparateXYZ")
        Lk(g.outputs["Normal"], sep.inputs[0])
        t = math_node("POWER", math_node("MAXIMUM", sep.outputs["Z"], 0.0), 1.5)
        colour_out = vec_node("MULTIPLY", colour_out, vec_node("SUBTRACT", (1.0, 1.0, 1.0), scale_node(CRUST_TOP, t)))
    if edge_e > 0:
        bev = N("ShaderNodeBevel")
        bev.samples = 6
        bev.inputs["Radius"].default_value = bevel_radius
        geo = N("ShaderNodeNewGeometry")
        dot = vec_node("DOT_PRODUCT", bev.outputs[0], geo.outputs["Normal"])
        edge = math_node("MINIMUM", math_node("MULTIPLY", math_node("SUBTRACT", 1.0, dot), 9.0), 1.0)
        colour_out = vec_node("ADD", colour_out, scale_node((1.0, 1.0, 1.0), math_node("MULTIPLY", edge, edge_e)))
    Lk(colour_out, emit.inputs["Color"])
    return m


def texels_per_stud(me, res, uv_name):
    """(texels per stud, UV area as a share of the map, surface area in studs^2)."""
    uvd = me.uv_layers[uv_name].data
    a3 = a2 = 0.0
    for p in me.polygons:
        a3 += p.area
        pts = [uvd[i].uv for i in p.loop_indices]
        a2 += abs(sum(pts[i].x * pts[i - 1].y - pts[i - 1].x * pts[i].y for i in range(len(pts)))) / 2
    return math.sqrt(a2 * res * res / a3), a2, a3


def bake(obj, out_png, res=1024, samples=24, margin=8, palette=None, palette_uv="UVMap", kinds=None,
         ao_distance=1.4, bevel_radius=0.1):
    """Bakes obj into out_png (res x res) on a new UV; see the header. palette: palette PNG read through palette_uv
    (else each face's material Base Color). kinds: {kind name: value} of a face int attribute "kind" (else the
    material name prefix). Returns map, res, texels_per_stud, uv_fill, area (studs^2), slots, seconds."""
    t0 = time.time()
    me = obj.data
    fk = _face_kinds(me, kinds)

    me.uv_layers.active = me.uv_layers.new(name="BakeUV")
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.reveal()
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0)
    # smart project alone packed a quarter of a stall's map; the concave packer filled a third. A box pack first:
    # straight from smart project the concave packer took 45 s on a 3-stud box standing on z 0 (0.6 s after it).
    for shape in ("AABB", "CONCAVE"):
        bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, margin_method="FRACTION",
                                margin=PACK_MARGIN, shape_method=shape)
    bpy.ops.object.mode_set(mode="OBJECT")
    tps, uv_fill, area = texels_per_stud(me, res, "BakeUV")
    dense = tps >= DENSE

    pal = None
    if palette:
        pal = bpy.data.images.load(os.path.abspath(palette), check_existing=True)
        pal.colorspace_settings.name = "sRGB"
    axes = _grain_axes(me, [i for i, k in enumerate(fk) if k == "wood"])
    old = list(me.materials)
    slots, colours, idx = [], {}, []
    for p in me.polygons:
        m = None if pal else (old[p.material_index] if p.material_index < len(old) else None)
        key = (m.name if m else None, fk[p.index], axes.get(p.index))
        if key not in colours:
            slots.append(key)
            colours[key] = _base_colour(m)
        idx.append(slots.index(key))
    mats = [_kind_material("kb_%s_%d" % (obj.name, i), k, a, dense, colours[(mn, k, a)], pal, palette_uv,
                           ao_distance, bevel_radius) for i, (mn, k, a) in enumerate(slots)]
    me.materials.clear()
    for m in mats:
        me.materials.append(m)
    me.polygons.foreach_set("material_index", idx)

    img = bpy.data.images.new(os.path.splitext(os.path.basename(out_png))[0], res, res, alpha=False)
    img.colorspace_settings.name = "sRGB"
    for m in mats:
        n = m.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = img
        for o in m.node_tree.nodes:
            o.select = False
        n.select = True
        m.node_tree.nodes.active = n
    sc = bpy.context.scene
    engine = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    bpy.ops.object.bake(type="EMIT", uv_layer="BakeUV", margin=margin, use_clear=True, target="IMAGE_TEXTURES",
                        use_selected_to_active=False)
    sc.render.engine = engine
    out_png = os.path.abspath(out_png)
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    img.filepath_raw = out_png
    img.file_format = "PNG"
    img.save()

    for name in [u.name for u in me.uv_layers if u.name != "BakeUV"]:
        me.uv_layers.remove(me.uv_layers[name])
    me.uv_layers["BakeUV"].name = "UVMap"
    final = _new_material(obj.name + "_baked")
    bsdf = next(n for n in final.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    tex = final.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    final.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.7
    me.materials.clear()
    me.materials.append(final)
    me.polygons.foreach_set("material_index", [0] * len(me.polygons))
    for m in mats:
        bpy.data.materials.remove(m)
    return {"map": out_png, "res": res, "texels_per_stud": round(tps, 1), "uv_fill": round(uv_fill, 3),
            "area": round(area, 1), "slots": ["%s%s%s" % (mn + ":" if mn else "", k, "" if a is None else "_" + "xyz"[a])
                                              for mn, k, a in slots], "seconds": round(time.time() - t0, 1)}


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    palette = None
    if "--palette" in argv:
        i = argv.index("--palette")
        palette = argv[i + 1]
        del argv[i:i + 2]
    out_dir = os.path.abspath(argv[0])
    objs = [bpy.data.objects[n] for n in argv[1:]] or [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in objs:
        r = bake(o, os.path.join(out_dir, o.name + ".png"), palette=palette)
        for p in bpy.context.view_layer.objects:
            p.select_set(False)
        o.select_set(True)
        r["fbx"] = os.path.join(out_dir, o.name + ".fbx")
        bpy.ops.export_scene.fbx(filepath=r["fbx"], use_selection=True, object_types={'MESH'},
                                 global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
                                 axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
                                 mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
                                 bake_anim=False, path_mode='COPY', embed_textures=True)
        print(json.dumps(r))
