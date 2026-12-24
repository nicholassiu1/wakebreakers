# kit_check: engine-side checks for a finished kit mesh before export (roblox-blender-export section 15).
# Faults no Blender render shows and Roblox does: inside-out closed islands (negative signed volume), coplanar
# islands (faces of two islands in one plane, facing the same way and overlapping: they flicker), a ground piece
# not standing on Blender z 0, and a triangle budget. Shape checks (2026-12-14): floating parts (islands that touch
# nothing that reaches the ground), zero-area faces and zero-length edges, transforms not applied, an image
# texture on a mesh with no UV; open edges and holes are reported as warnings only.
#   Python: import kit_check; kit_check.report(obj) -> dict with "ok"; kit_check.inside_out(obj, fix=True) flips;
#           kit_check.degenerate(obj, fix=True) dissolves; kit_check.floating(objs) for a piece of several objects.
#   CLI:    blender -b scene.blend --python kit_check.py -- [--held] [ObjectName ...]
#           (no names = every mesh object, taken as the objects of one piece; --held = a tool or hanging piece, no
#           ground) prints one JSON line per object and a last line for the piece ("kit"), exit code 1 when any is
#           not ok. obj["kit_float_ok"] = True lets that object's islands float on purpose.
# MIT, RoDesignerAI/roblox-skills.
import json
import math
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ZERO_AREA = 1e-6   # studs^2: under this a face is degenerate
ZERO_EDGE = 1e-4   # studs: Blender's Merge by Distance default
TOUCH = 0.01       # studs: two islands this close (or interpenetrating) are joined
HOLE_SHARE = 0.25  # an open island is a hole when filling its boundary loops adds at most this share of its area


def _islands(bm):
    bm.faces.ensure_lookup_table()
    isl = [-1] * len(bm.faces)
    n = 0
    for f0 in bm.faces:
        if isl[f0.index] >= 0:
            continue
        stack = [f0]
        isl[f0.index] = n
        while stack:
            f = stack.pop()
            for e in f.edges:
                for g in e.link_faces:
                    if isl[g.index] < 0:
                        isl[g.index] = n
                        stack.append(g)
        n += 1
    return n, isl


def _closed(faces):
    return all(len(e.link_faces) == 2 for f in faces for e in f.edges)


def _volume(faces):
    vol = 0.0
    for f in faces:
        vs = [v.co for v in f.verts]
        for i in range(1, len(vs) - 1):
            vol += vs[0].dot(vs[i].cross(vs[i + 1]))
    return vol / 6.0


def inside_out(obj, fix=False):
    """Closed islands with a negative signed volume: (n_bad, n_closed). With fix=True they are reversed in place.
    Open shells are skipped."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    n, isl = _islands(bm)
    groups = [[] for _ in range(n)]
    for f in bm.faces:
        groups[isl[f.index]].append(f)
    closed = [g for g in groups if _closed(g)]
    bad = [g for g in closed if _volume(g) < 0]
    if fix and bad:
        for g in bad:
            bmesh.ops.reverse_faces(bm, faces=g)
        bm.to_mesh(obj.data)
        obj.data.update()
    bm.free()
    return len(bad), len(closed)


def coplanar(obj, eps=0.004, min_dot=0.999, min_area=0.004):
    """Pairs of islands with overlapping faces in one plane (within eps studs) facing the same way:
    ({(island_a, island_b): {"hits", "at" (world position), "area"}}, n_islands). Pairs whose largest hit face is
    min_area studs^2 or less are dropped."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    n, isl = _islands(bm)
    bm.faces.ensure_lookup_table()
    bvh = BVHTree.FromBMesh(bm)
    pairs = {}
    for f in bm.faces:
        area = f.calc_area()
        if area < 1e-4:
            continue
        mid = f.calc_center_median()
        for c in [mid] + [(mid + v.co) / 2 for v in f.verts]:
            for loc, _nrm, idx, _d in bvh.find_nearest_range(c, eps):
                if idx == f.index or isl[idx] == isl[f.index]:
                    continue
                g = bm.faces[idx]
                if f.normal.dot(g.normal) < min_dot or (c - loc).length > eps:
                    continue
                key = (min(isl[f.index], isl[idx]), max(isl[f.index], isl[idx]))
                d = pairs.setdefault(key, {"hits": 0, "at": [round(x, 2) for x in (obj.matrix_world @ c)],
                                           "area": 0.0})
                d["hits"] += 1
                d["area"] = max(d["area"], area)
    bm.free()
    return {k: d for k, d in pairs.items() if d["area"] > min_area}, n


def _bm_world(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.transform(obj.matrix_world)
    return bm


def _bbox(cos):
    return [[round(min(c[i] for c in cos), 3) for i in range(3)], [round(max(c[i] for c in cos), 3) for i in range(3)]]


def _degenerates(bm, area, dist):
    bm.faces.ensure_lookup_table()
    faces = [f for f in bm.faces if f.calc_area() < area]
    edges = [e for e in bm.edges if e.calc_length() < dist]
    return faces, edges


def degenerate(obj, fix=False, area=ZERO_AREA, dist=ZERO_EDGE):
    """Faces under `area` studs^2 and edges under `dist` studs (world space): (n_faces, n_edges). With fix=True
    they are dissolved in place (bmesh dissolve_degenerate, then the shortest edge of any face still too small is
    collapsed)."""
    bm = _bm_world(obj)
    faces, edges = _degenerates(bm, area, dist)
    bm.free()
    if fix and (faces or edges):
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.dissolve_degenerate(bm, dist=dist, edges=bm.edges[:])
        for _ in range(100):
            small = [f for f in bm.faces if f.is_valid and f.calc_area() < area]
            if not small:
                break
            bmesh.ops.collapse(bm, edges=[min(small[0].edges, key=lambda e: e.calc_length())])
        bm.to_mesh(obj.data)
        obj.data.update()
        bm.free()
    return len(faces), len(edges)


AXES = [Vector(d) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1))]


def _covered(p, parts, own, tree, ground_tol, cover):
    """A point no camera sees: at the ground, against another island, or boxed in (rays along +-x, +-y and +z all hit
    the object; the ground stops -z)."""
    if p.z <= ground_tol:
        return True
    for k, q in enumerate(parts):
        if k != own and all(q["lo"][j] - cover <= p[j] <= q["hi"][j] + cover for j in range(3)) and \
                q["tree"].find_nearest(p, cover)[0] is not None:
            return True
    return all(tree.ray_cast(p + d * 1e-4, d)[0] is not None for d in AXES)


def open_edges(obj, share=HOLE_SHARE, ground_tol=0.05, cover=0.02):
    """Boundary edges (one face) and non-manifold edges (three or more) per island, and holes. A boundary loop is
    covered when its corners and its centre each lie at z ground_tol or lower, within `cover` studs of another island
    or boxed in by the object: the face that was there is hidden (the cut of section 1). An island is a hole when its
    uncovered loops, filled, would add at most `share` of its area (a box with a face missing; a plane or a card is
    open but not a hole). open_top lists the islands with uncovered or non-manifold edges. Returns a dict; these are
    warnings, not faults."""
    bm = _bm_world(obj)
    n, isl = _islands(bm)
    groups = [[] for _ in range(n)]
    for f in bm.faces:
        groups[isl[f.index]].append(f)
    parts, tree = None, None
    n_open = n_bound = n_cov = n_nm = 0
    holes, opens = [], []
    for i, g in enumerate(groups):
        edges = {e for f in g for e in f.edges}
        bound = [e for e in edges if len(e.link_faces) == 1]
        nm = sum(1 for e in edges if len(e.link_faces) > 2)
        n_nm += nm
        if not bound and not nm:
            continue
        n_open += bool(bound)
        n_bound += len(bound)
        # boundary loops: edges joined through shared vertices; filled area = |sum of (a - o) x (b - o)| / 2 with
        # each edge running the way its face winds
        o = sum((v.co for e in bound for v in e.verts), Vector()) / max(1, 2 * len(bound))
        left, loops, fill, cov = set(bound), 0, 0.0, 0
        while left:
            stack, vec = [left.pop()], Vector()
            ring = list(stack)
            while stack:
                e = stack.pop()
                lp = next(lp for lp in e.link_loops)
                a, b = lp.vert.co, lp.link_loop_next.vert.co
                vec += (a - o).cross(b - o)
                for v in e.verts:
                    for e2 in v.link_edges:
                        if e2 in left:
                            left.discard(e2)
                            stack.append(e2)
                            ring.append(e2)
            cos = [v.co for v in {v for e in ring for v in e.verts}]
            cos.append(sum(cos, Vector()) / len(cos))
            if parts is None:
                parts, tree = _island_parts(obj), BVHTree.FromBMesh(bm)
            if all(_covered(c, parts, i, tree, ground_tol, cover) for c in cos):
                cov += len(ring)
                continue
            loops += 1
            fill += vec.length / 2
        n_cov += cov
        box = _bbox([v.co for f in g for v in f.verts])
        if len(bound) > cov or nm:
            opens.append({"island": i, "boundary_edges": len(bound), "covered": cov, "nonmanifold_edges": nm,
                          "bbox": box})
        area = sum(f.calc_area() for f in g)
        if loops and area > 0 and fill <= share * area:
            holes.append({"island": i, "loops": loops, "boundary_edges": len(bound),
                          "fill_share": round(fill / area, 3), "bbox": box})
    bm.free()
    return {"open_edges": n_bound, "open_edges_covered": n_cov, "open_islands": n_open, "nonmanifold_edges": n_nm,
            "open_top": opens[:8], "holes": len(holes), "holes_top": holes[:8]}


def transform(obj, tol=1e-4):
    """Rotation and scale of the world matrix: (ok, rotation in degrees XYZ, scale). Location is not checked: pivot
    parts sit at their pivot with identity rotation and scale (section 1)."""
    m = obj.matrix_world.to_3x3()
    ok = all(abs(m[i][j] - (1.0 if i == j else 0.0)) <= tol for i in range(3) for j in range(3))
    rot = [round(math.degrees(a), 3) + 0.0 for a in m.to_euler()]
    return ok, rot, [round(x, 4) for x in m.to_scale()]


def _has_image(tree):
    return any(n.type == "TEX_IMAGE" or (n.type == "GROUP" and n.node_tree and _has_image(n.node_tree))
               for n in tree.nodes)


def uv_missing(obj):
    """Materials that use an Image Texture node (also inside node groups) on a mesh with no UV layer:
    (ok, n_uv_layers, image material names)."""
    mats = [m.name for m in obj.data.materials if m and m.use_nodes and m.node_tree and _has_image(m.node_tree)]
    n = len(obj.data.uv_layers)
    return not (mats and n == 0), n, mats


def _island_parts(obj):
    """World-space islands of one object: dicts with the BVH tree, sample points, z min, bbox, area, closed."""
    bm = _bm_world(obj)
    n, isl = _islands(bm)
    groups = [[] for _ in range(n)]
    for f in bm.faces:
        groups[isl[f.index]].append(f)
    out = []
    for i, g in enumerate(groups):
        vidx, cos, polys = {}, [], []
        for f in g:
            poly = []
            for v in f.verts:
                if v.index not in vidx:
                    vidx[v.index] = len(cos)
                    cos.append(v.co.copy())
                poly.append(vidx[v.index])
            polys.append(poly)
        edges = {e for f in g for e in f.edges}
        samples = cos + [(e.verts[0].co + e.verts[1].co) / 2 for e in edges] + [f.calc_center_median() for f in g]
        lo = Vector([min(c[k] for c in cos) for k in range(3)])
        hi = Vector([max(c[k] for c in cos) for k in range(3)])
        out.append({"object": obj.name, "island": i, "tree": BVHTree.FromPolygons(cos, polys),
                    "samples": samples, "lo": lo, "hi": hi, "area": sum(f.calc_area() for f in g),
                    "closed": all(len(e.link_faces) == 2 for e in edges), "tris": sum(len(f.verts) - 2 for f in g),
                    "float_ok": bool(obj.get("kit_float_ok", False))})
    bm.free()
    return out


def _inside(tree, p):
    d = Vector((0.123, 0.271, 0.955)).normalized()
    hits, o = 0, p.copy()
    for _ in range(1000):
        loc, _n, _i, _d = tree.ray_cast(o, d)
        if loc is None:
            break
        hits += 1
        o = loc + d * 1e-5
    return hits % 2 == 1


def _touch(a, b, gap):
    if any(a["lo"][k] > b["hi"][k] + gap or b["lo"][k] > a["hi"][k] + gap for k in range(3)):
        return False
    if a["tree"].overlap(b["tree"]):
        return True
    for p, q in ((a, b), (b, a)):
        for c in p["samples"]:
            if all(q["lo"][k] - gap <= c[k] <= q["hi"][k] + gap for k in range(3)) and \
                    q["tree"].find_nearest(c, gap)[0] is not None:
                return True
    for p, q in ((a, b), (b, a)):
        if q["closed"] and all(q["lo"][k] <= p["lo"][k] and p["hi"][k] <= q["hi"][k] for k in range(3)) \
                and _inside(q["tree"], p["samples"][0]):
            return True
    return False


def floating(objs, grounded=True, ground_tol=0.05, touch=TOUCH):
    """Floating parts of one piece made of the mesh objects `objs` (world space). Islands within `touch` studs of
    each other, or interpenetrating, or one inside the other, are joined. grounded=True (a prop on the ground): every
    joined group must have an island whose lowest point reaches z ground_tol or lower, and the piece's lowest point
    is at z 0 (ground_z). grounded=False (a tool, held item or hanging piece): every island must join the largest
    group (by area). Islands of an object with obj["kit_float_ok"] = True may float."""
    parts = [p for o in objs for p in _island_parts(o)]
    up = list(range(len(parts)))

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for i in range(len(parts)):
        for j in range(i + 1, len(parts)):
            ri, rj = root(i), root(j)
            if ri != rj and _touch(parts[i], parts[j], touch):
                up[ri] = rj
    comps = {}
    for i in range(len(parts)):
        comps.setdefault(root(i), []).append(parts[i])
    if grounded:
        bad = [c for c in comps.values() if not any(p["lo"].z <= ground_tol for p in c)]
    else:
        big = max(comps.values(), key=lambda c: sum(p["area"] for p in c)) if comps else []
        bad = [c for c in comps.values() if c is not big]
    bad = [c for c in bad if not all(p["float_ok"] for p in c)]
    isl = [p for c in bad for p in c]
    out = {"kit": [o.name for o in objs], "grounded": grounded, "islands": len(parts), "groups": len(comps),
           "floating": len(bad), "floating_islands": len(isl),
           "floating_top": [{"object": p["object"], "island": p["island"], "tris": p["tris"],
                             "bbox": [[round(x, 3) for x in p["lo"]], [round(x, 3) for x in p["hi"]]]}
                            for p in isl[:8]],
           "float_ok_objects": sorted({o.name for o in objs if o.get("kit_float_ok", False)})}
    ok = not bad
    if grounded and parts:
        out["ground_z"] = round(min(p["lo"].z for p in parts), 3) + 0.0
        out["ground_ok"] = abs(out["ground_z"]) <= ground_tol
        ok = ok and out["ground_ok"]
    out["ok"] = ok
    return out


def report(obj, tris_cap=20000, ground_tol=0.05, grounded=True, alone=True):
    """All checks on one mesh object. tris_cap: pass the piece's budget from section 1 (the default is Roblox's hard
    limit per mesh). ground_z is the lowest vertex in object space: with the pivot at the centre of the base
    (section 1) a ground piece has it at 0. grounded=False for a tool, held item or hanging piece: no ground check,
    and every island must join the largest one. alone=False when obj is one of several objects of one piece (a body,
    its lid, its glow): run floating(objs) over all of them instead, which also holds the ground check."""
    me = obj.data
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    zmin = min(v.co.z for v in me.vertices)
    flipped, _ = inside_out(obj)
    cop, n = coplanar(obj)
    top = sorted(cop.values(), key=lambda d: -d["area"])[:8]
    for d in top:
        d["area"] = round(d["area"], 4)
    out = {"name": obj.name, "tris": tris, "tris_ok": tris <= tris_cap, "islands": n, "inside_out": flipped,
           "coplanar_pairs": len(cop), "coplanar_top": top, "ground_z": round(zmin, 3),
           "ground_ok": abs(zmin) <= ground_tol}
    out["floating"] = floating([obj], grounded, ground_tol) if alone else None
    bm = _bm_world(obj)
    _, isl = _islands(bm)
    faces, edges = _degenerates(bm, ZERO_AREA, ZERO_EDGE)
    out["zero_area_faces"], out["zero_length_edges"] = len(faces), len(edges)
    out["degenerate_top"] = [{"face": f.index, "island": isl[f.index], "at": [round(x, 3) for x in
                                                                              f.calc_center_median()]}
                             for f in faces[:8]]
    bm.free()
    out.update(open_edges(obj, ground_tol=ground_tol))
    out["transform_ok"], out["rotation_deg"], out["scale"] = transform(obj)
    out["uv_ok"], out["uv_layers"], out["image_materials"] = uv_missing(obj)
    out["warnings"] = [k for k, v in (("open_edges", out["open_edges"] > out["open_edges_covered"]),
                                      ("nonmanifold_edges", out["nonmanifold_edges"]), ("holes", out["holes"])) if v]
    out["ok"] = (out["tris_ok"] and flipped == 0 and not cop and (out["ground_ok"] or not grounded or not alone)
                 and (out["floating"] is None or out["floating"]["ok"]) and not faces and not edges
                 and out["transform_ok"] and out["uv_ok"])
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    held = "--held" in argv
    names = [a for a in argv if a != "--held"]
    objs = [bpy.data.objects[n] for n in names] or [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bad = 0
    for o in objs:
        r = report(o, grounded=not held, alone=len(objs) == 1)
        bad += not r["ok"]
        print(json.dumps(r))
    k = floating(objs, grounded=not held)
    bad += not k["ok"]
    print(json.dumps(k))
    sys.exit(1 if bad else 0)
