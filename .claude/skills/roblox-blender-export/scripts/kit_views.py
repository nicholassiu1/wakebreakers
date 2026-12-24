# kit_views: renders and pairs for the compare loop (roblox-blender-export section 14).
# render_views renders one object alone from the model sheet's four angles, framed to its bounding box: front
# (camera on -Y, a little above), side (camera on +X), back (camera on +Y) and three-quarter (+X and -Y, higher);
# Cycles with denoising, a soft sun, a fill and a light grey world so white paint keeps its form. pairs cuts the sheet
# into its views at background-only column gaps and lays each sheet view (left) beside the same model view (right) at
# one height.
#   Python: import kit_views; paths = kit_views.render_views(obj, "/out", "stall")
#           kit_views.pairs("/in/sheet.png", paths, "/out/pairs.png")
#   CLI:    blender -b scene.blend --python kit_views.py -- <sheet.png> <out_dir> <ObjectName>
#           writes <out_dir>/<ObjectName>_{front,side,back,q}.png and <ObjectName>_pairs.png
# A sheet whose side view faces the other way: kit_views.VIEWS["side"] = (-1.0, 0.0, 0.12) before rendering.
# An older three-view sheet (front, side, three-quarter): render_views(..., views=("front", "side", "q")).
# Only bpy and numpy (Blender's Python has no PIL). MIT, RoDesignerAI/roblox-skills.
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

VIEWS = {"front": (0.0, -1.0, 0.12), "side": (1.0, 0.0, 0.12), "back": (0.0, 1.0, 0.12), "q": (1.0, -1.0, 0.45)}
BG_TOL = 18 / 255      # a pixel is background when the luminance of its difference from the background is this or less
PAIRS_BG = (36, 36, 42)
PAD = 20


def fit_dist(cam, corners, c, d, fill=0.9):
    """Distance along d at which the corners fill the frame like a sheet view (fill of the tighter axis)."""
    sc = bpy.context.scene
    aspect = sc.render.resolution_x / sc.render.resolution_y
    t = math.tan(cam.data.angle / 2) * fill             # sensor fit AUTO: the angle spans the longer side
    tan_h, tan_v = (t, t / aspect) if aspect >= 1 else (t * aspect, t)
    fwd = -d
    right = fwd.cross(Vector((0, 0, 1))).normalized()
    up = right.cross(fwd)
    lo, hi = 0.1, 500.0
    for _ in range(60):
        mid = (lo + hi) / 2
        pos = c + d * mid
        ok = True
        for p in corners:
            v = p - pos
            z = v.dot(fwd)
            if z <= 0 or abs(v.dot(right)) / z > tan_h or abs(v.dot(up)) / z > tan_v:
                ok = False
                break
        lo, hi = (lo, mid) if ok else (mid, hi)
    return hi


def render_views(obj, out_dir, prefix, res=(640, 560), views=("front", "side", "back", "q"), engine="CYCLES"):
    """Renders obj alone to <out_dir>/<prefix>_<view>.png and returns the paths. Other objects are hidden from the
    render and the scene settings are put back afterwards."""
    sc = bpy.context.scene
    r = sc.render
    saved = [(o, "hide_render", o.hide_render) for o in sc.objects]
    saved += [(o, a, getattr(o, a)) for o, a in (
        (r, "engine"), (r, "resolution_x"), (r, "resolution_y"), (r, "resolution_percentage"), (r, "filepath"),
        (r, "film_transparent"), (r.image_settings, "file_format"), (sc, "camera"), (sc, "world"),
        (sc.view_settings, "view_transform"), (sc.view_settings, "look"), (sc.cycles, "device"),
        (sc.cycles, "samples"), (sc.cycles, "use_denoising"))]
    r.engine = engine
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True    # EEVEE drew a ragged soft-shadow edge that is not in the mesh
    r.resolution_x, r.resolution_y = res
    r.resolution_percentage = 100
    r.film_transparent = False
    r.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("kv_world")
    if world.node_tree is None:     # Blender 4.x; in 5.x new worlds have nodes
        world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.644, 0.644, 0.644, 1)    # light grey (D2D2D2)
    bg.inputs[1].default_value = 0.8
    sc.world = world
    made = []
    # softer than a plaza light so white paint keeps its form instead of clipping
    for name, energy, rot, shadow in (("kv_sun", 2.4, (50, -12, -35), True), ("kv_fill", 0.6, (70, 0, 150), False)):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.angle = math.radians(3)
        ld.use_shadow = shadow
        o = bpy.data.objects.new(name, ld)
        o.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(o)
        made.append(o)
    cd = bpy.data.cameras.new("kv_cam")
    cd.lens = 50
    cam = bpy.data.objects.new("kv_cam", cd)
    sc.collection.objects.link(cam)
    made.append(cam)
    sc.camera = cam
    for o in sc.objects:
        o.hide_render = o is not obj and o not in made

    bpy.context.view_layer.update()
    corners = [obj.matrix_world @ Vector(v) for v in obj.bound_box]
    c = sum(corners, Vector()) / 8
    out = []
    try:
        for name in views:
            d = Vector(VIEWS[name]).normalized()
            cam.location = c + d * fit_dist(cam, corners, c, d)
            cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
            r.filepath = os.path.join(os.path.abspath(out_dir), "%s_%s.png" % (prefix, name))
            bpy.ops.render.render(write_still=True)
            out.append(r.filepath)
    finally:
        for o, a, v in saved:
            setattr(o, a, v)
        for o in made:
            data = o.data
            bpy.data.objects.remove(o)
            if isinstance(data, bpy.types.Camera):
                bpy.data.cameras.remove(data)
            else:
                bpy.data.lights.remove(data)
        bpy.data.worlds.remove(world)
    return out


def _load(path):
    """RGB floats 0-1 as stored in the file, top row first."""
    im = bpy.data.images.load(os.path.abspath(path))
    im.colorspace_settings.is_data = True     # no colour transform (a 16-bit PNG would load as linear floats)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1, :, :3]


def _save(a, path):
    h, w = a.shape[:2]
    im = bpy.data.images.new(os.path.basename(path), w, h, alpha=False)
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = a[::-1]
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw = path
    jpg = path.lower().endswith((".jpg", ".jpeg"))
    im.file_format = "JPEG" if jpg else "PNG"
    im.save(quality=90) if jpg else im.save()
    bpy.data.images.remove(im)


def _background(a):
    """Median of the four corner pixels, 8 px in."""
    return np.median(np.stack([a[8, 8], a[8, -9], a[-9, 8], a[-9, -9]]), axis=0)


def _content(a, bg):
    return (np.abs(a - bg) @ np.array([0.299, 0.587, 0.114])) > BG_TOL


def _cut(a, bg):
    m = _content(a, bg)
    ys, xs = np.nonzero(m)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1] if len(ys) else a


def split_sheet(sheet, n):
    """Column ranges (x0, x1) of the sheet's n views: runs of columns with content, split by background-only columns.
    The narrowest gaps are closed until n runs are left (a view may have gaps of its own). Fewer runs than n (views
    that touch, or a gap with a few stray pixels): n columns of about equal width, as the sheet is drawn with even
    spacing, each cut moved to the emptiest column within a third of a view's width of its equal position."""
    count = _content(sheet, _background(sheet)).sum(axis=0)
    cols = count > 2      # 3+ content pixels: specks open no view
    runs, x, w = [], 0, len(cols)
    while x < w:
        if cols[x]:
            x0 = x
            while x < w and cols[x]:
                x += 1
            runs.append([x0, x])
        else:
            x += 1
    while len(runs) > n:
        i = min(range(len(runs) - 1), key=lambda k: runs[k + 1][0] - runs[k][1])
        runs[i:i + 2] = [[runs[i][0], runs[i + 1][1]]]
    if len(runs) < n:
        print("kit_views: sheet split found %d views, expected %d; cut into %d columns of about equal width"
              % (len(runs), n, n))
        # the search windows are a third of a view apart, so the cuts stay in order at least that far apart
        view = w / n
        cuts = [0]
        for i in range(1, n):
            lo, hi = round(view * i - view / 3), round(view * i + view / 3)
            cuts.append(min(range(lo, hi + 1), key=lambda x: (count[x], abs(x - view * i))))
        cuts.append(w)
        return [(cuts[i], cuts[i + 1]) for i in range(n)]
    return [tuple(r) for r in runs]


def _resize(a, h):
    """Scale to height h: box average by the whole factor when shrinking, then bilinear."""
    f = a.shape[0] // h
    if f >= 2:
        hh, ww = a.shape[0] // f * f, a.shape[1] // f * f
        a = a[:hh, :ww].reshape(hh // f, f, ww // f, f, 3).mean(axis=(1, 3))
    w = max(1, round(a.shape[1] * h / a.shape[0]))
    ys = np.clip((np.arange(h) + 0.5) * a.shape[0] / h - 0.5, 0, a.shape[0] - 1)
    xs = np.clip((np.arange(w) + 0.5) * a.shape[1] / w - 0.5, 0, a.shape[1] - 1)
    y0, x0 = ys.astype(int), xs.astype(int)
    y1, x1 = np.minimum(y0 + 1, a.shape[0] - 1), np.minimum(x0 + 1, a.shape[1] - 1)
    fy, fx = (ys - y0)[:, None, None], (xs - x0)[None, :, None]
    top = a[y0][:, x0] * (1 - fx) + a[y0][:, x1] * fx
    bot = a[y1][:, x0] * (1 - fx) + a[y1][:, x1] * fx
    return top * (1 - fy) + bot * fy


def pairs(sheet_png, view_pngs, out_png, height=700):
    """One row per view: the sheet's view (left, in the sheet's left-to-right order) beside view_pngs[i] (right),
    each cut to its content and scaled to height, on a dark background. Returns out_png."""
    sheet = _load(sheet_png)
    bg = _background(sheet)
    rows = []
    for (x0, x1), vp in zip(split_sheet(sheet, len(view_pngs)), view_pngs):
        m = _load(vp)
        rows.append((_resize(_cut(sheet[:, x0:x1], bg), height), _resize(_cut(m, _background(m)), height)))
    w = max(a.shape[1] + b.shape[1] for a, b in rows) + 3 * PAD
    row_h = height + 2 * PAD
    canvas = np.empty((row_h * len(rows), w, 3), np.float32)
    canvas[:] = np.array(PAIRS_BG) / 255
    for i, (a, b) in enumerate(rows):
        y = i * row_h + PAD
        canvas[y:y + height, PAD:PAD + a.shape[1]] = a
        canvas[y:y + height, 2 * PAD + a.shape[1]:2 * PAD + a.shape[1] + b.shape[1]] = b
    out_png = os.path.abspath(out_png)
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    _save(canvas, out_png)
    return out_png


if __name__ == "__main__":
    sheet_png, out_dir, name = sys.argv[sys.argv.index("--") + 1:][:3]
    paths = render_views(bpy.data.objects[name], out_dir, name)
    print("\n".join(paths + [pairs(sheet_png, paths, os.path.join(out_dir, name + "_pairs.png"))]))
