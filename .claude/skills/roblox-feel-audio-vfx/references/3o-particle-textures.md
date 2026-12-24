## 3o. Particle texture effects (Studio beta): a burning edge and a window onto another space (rift, nebula, sword cut)

Three beta property groups on `ParticleEmitter` draw what a plain particle cannot: `AlphaErosion` eats the picture away from its lowest alpha up, a warp map pushes the picture around so its edge shimmers (`WarpEnabled`, `WarpContent`), and a second picture drawn inside the particle can hold still in the world while the particle moves (`DetailEnabled`, `DetailContent`). This section is the method behind three looks built on them: a tear in space that rises like smoke with a still crimson space seen through it (rift), the same tear onto a night sky (nebula), and a sword cut drawn as a hairline that opens into a lens, shimmers and thins out like smoke (cut). A second batch (a gate, breaking glass, a black hole, lightning, a burning hole, claw marks, a circle on the ground, an eye) added how the picture orders a shape, the curve as the animation and the event round each look. Build order:

1. Tell the user the limits below before anything else: today the result is for Studio previews and clips, not for a live game.
2. Paint your own pictures (a base shape whose alpha is a height, one smooth warp map, an opaque detail tile), look at what erosion leaves on a sheet, then upload them to the account or group that owns the game (uploads are permanent: ask first).
3. Build one look as three layers (glow, rim, body) on one 0.05-stud part, all emitted in the same frame with one picture, one warp map and one erosion curve shifted per layer (recipe 1). Tune the erosion curve first, then the warp, then the colours.
4. Give the body the detail picture and the window scroll (recipe 2), then the motion: a stream of fixed variants (recipe 3) or a stroke with a flash (recipe 4). Then the event round it, so the look says what it is (recipe 5).
5. Capture it in Studio with the beta on and with it off, and go through the check list at the end.

**Limits, state them to the user first.**

- Studio beta only: File > Beta Features > "ParticleEmitter Detail & Warp Effects" (DevForum t/5016333; feature id `ParticleTextureEffects`), off by default; restart Studio after switching it on. With the beta off the properties can be set and nothing changes on screen.
- Published games currently draw the particle without the effects (DevForum t/5016333); no client release date was known on 2026-12-22 (the release note of version 749 lists the feature, and the docs' pending page still marks it Pending). So today this is for Studio previews, clips and getting a look ready, not for a live game. An effect that must ship now needs a fallback look that reads without the texture effects (from 3g, 3i or 3n).
- Not measured or checked yet: what these looks show in a live client; their cost on a phone (one piece is about 25 stacked quads of 16-20 studs); whether uploaded image ids draw in a game owned by another account. Keep the PNG files and the upload step with the effect, not only the ids.
- The engine API reference listed none of these properties on 2026-12-10: every name below is spelled as it ran in Studio 0.750.

Evidence: built and measured in Studio 0.750 with the beta on, 2026-12-10, in Edit mode and Play, on a stage with a dark slate floor (46, 52, 64) and a camera fixed 38 studs away at `FieldOfView` 40, the looks 8.6-11.6 studs above the floor. Our own pictures, painted in Python (numpy and Pillow). Recorded version by version at 60 fps. The second batch: the same floor, a camera 37-38 studs away, the looks 10 studs up (the lightning 12.1 so its feet land, the circle on the ground 0.25); its counts are read from the build. Not run in a live client, on a phone, or in a game owned by another account.

**Engine facts.**

| Fact | Value | Evidence |
|---|---|---|
| `AlphaErosion` e | alpha a becomes (a - e) / (1 - e). What is left always ramps from 0 at its edge to 1 where a is 1, so erosion alone never gives a crisp edge (recipe 1 makes one). What is left is where a > e | measured, Studio 0.750, 2026-12-10 |
| Where particles are born | anywhere inside the emitter's part: a 1-stud part smears a stack emitted in one frame; use a 0.05-stud part | measured, Studio 0.750, 2026-12-10 |
| Quad size | 2 x `Size` studs wide; it shows one detail tile at `DetailSize` 1. Section 3 has a ring texture about 1.05 x `Size` across, measured without the beta; the two are not reconciled, so check it on your own stage | measured, Studio 0.750, 2026-12-10 |
| `DetailScrollSpeedX`, `DetailScrollSpeedY` | tiles per second; +Y moves the picture up, +X moves it left | measured, Studio 0.750, 2026-12-10 |
| `DetailSize` 2 | magnifies the picture about its centre | measured, Studio 0.750, 2026-12-10 |
| `Squash` | positive = taller and narrower | measured, Studio 0.750, 2026-12-10 |
| Warp map | R and G push, 0.5 = no push; 256 px; low bands only | measured, Studio 0.750, 2026-12-10 |
| `Emit` | works in Edit mode; a newly uploaded picture needs a few seconds before it draws | measured, Studio 0.750, 2026-12-10 |
| `DetailRotSpeed` | a `NumberRange`, like `RotSpeed`; a fixed value turns the detail picture inside the shape (ours -80 on a spiral seen through a round gate). Unit and direction not measured | seen on a recording, Studio 0.750, 2026-12-10 |
| Flat on the ground | `Orientation` VelocityPerpendicular with `Speed` 0.01 and `EmissionDirection` Top: the quad lies flat (a circle on the ground, a scar, a ground ring), ours 0.25-0.35 studs over the floor | seen on a recording, Studio 0.750, 2026-12-10 |

**Pictures to paint.** Ours were painted with numpy and Pillow from periodic noise (a filtered random spectrum), so the noise tiles. 512 x 512 px RGBA unless said.

| Picture | What it must be | How ours were painted |
|---|---|---|
| Base shape (the particle's `Texture`) | RGB white, tinted by the emitter's `Color`. Alpha is a height field: the body in 0.5-1, a soft skirt under 0.5, so erosion 0.5 -> 1 sweeps the whole shape from its rim to its peak. Keep 8-12% empty margin: the warp pushes content past the quad's border and it is cut off flat | height = a radial falloff plus band-limited noise of about 3 cycles across plus a little of 6, times a soft mask that empties the border (the snippet below). A steep spectrum gave one potato; high bands and a full-range warp gave straight bars and mess |
| Rift pieces (5) | one shape per picture, about half the quad, off its centre, so pieces emitted from one point land in different places (recipe 2) | the same height recipe with noise of 4.6 and 9 cycles across the whole quad, each shape round its own centre (up to 0.3 of the half width out) |
| Cut | a leaning lens with pointed ends; its alpha highest on the spine near the start, so a falling erosion first leaves a hairline from the start to the end (the stroke), then opens the lens | start at (0.68, 0.07) of the picture (upper right), end at (0.33, 0.93) (lower left), a soft bow; half width 0.082 x sin(pi t)^0.8 along the stroke t; height across^0.75 x (1 - 0.24 t); outside it a blurred copy of the shape (5 px) kept under 0.5 as the skirt |
| Warp map (`WarpContent`) | 256 px. R and G 0.5 plus a smooth push, B 0.5, alpha 1. Smooth swirls: low bands and a moderate range, not the full 0-1 range | R and G each 0.5 + 0.16 x band-limited noise at about 2.6 cycles across, two seeds. One map for every layer of every look |
| Detail tile (`DetailContent`) | opaque and tileable, colour in RGB, with mid-bright shapes of its own: clouds, veins or filaments, stars. A dark picture under a dark body colour reads as plain black | one lab tile of ours: clouds from smooth noise; filaments where two other noises cross their middle (thin ridges); stars on about 0.15% of the pixels, each a soft 3 x 3 dot; a floor of 0.18 so nothing is black; the hue from one more noise. A grey copy of the same tile takes the emitter's colour instead |

**The order of appearance comes from the picture.** Erosion leaves the highest alpha first, so the height field decides the order in which a shape appears as the curve falls, and the reverse order in which it goes as the curve climbs back (this follows from the erosion fact; the orders below were seen on recordings, Studio 0.750, 2026-12-10):

| Height field in the base picture | What a falling erosion draws | Used for |
|---|---|---|
| highest at the centre, falling to the rim | a point that grows into a disc | a gate, a black hole, a burning hole (with noise added) |
| lines higher than the cells between them | the cracks, then the pieces open | glass that breaks |
| strokes painted a step lower each, each also falling along its length | one stroke after another, each from its start | three claw marks; a lightning trunk before its side trunks and branches |
| falling with the angle round the centre | a circle drawn like a clock hand | a circle on the ground |
| highest on a horizontal line, falling above and below it | a slit that parts | eyelids |

Leave a gap in alpha between two steps where the curve can hold: the glass's crack lines peak above alpha 0.8 and its cells stay under it, so a hold at 0.8 shows the cracks alone before the break. The preview sheet below shows the order before any upload.

A base shape and its preview sheet (what each erosion value leaves):

```python
import numpy as np
from PIL import Image
N = 512
def band(n, k0, width, seed):  # periodic noise with its energy round k0 cycles across
    r = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n)[:, None] * n; fx = np.fft.fftfreq(n)[None, :] * n
    spec = (r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))) * np.exp(-((np.hypot(fx, fy) - k0) / width) ** 2)
    a = np.real(np.fft.ifft2(spec)); return (a - a.mean()) / a.std()
def height_to_alpha(h):  # body in 0.5..1, skirt 0..0.5 for h in -0.05..0
    return np.clip(np.where(h > 0, 0.5 + 0.5 * np.clip(h, 0, 1), np.clip(1 + h / 0.05, 0, 1) * 0.5), 0, 1)
y, x = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
r = np.hypot(x, y); edge = np.clip((0.95 - r) / 0.3, 0, 1) ** 0.7  # keeps the border empty
h = 0.42 + 0.20 * (1 - r / 0.8) + 0.21 * band(N, 2.8, 1.3, 1) + 0.035 * band(N, 6, 2, 2)
a = height_to_alpha(h * edge - (1 - edge) * 0.3)
Image.fromarray((np.dstack([np.ones((N, N, 3)), a]) * 255 + 0.5).astype(np.uint8), "RGBA").save("base.png")
for e in (0.6, 0.72, 0.85):  # what erosion e leaves: alpha > e
    Image.fromarray(((a > e) * 255).astype(np.uint8)).save("cut_%.2f.png" % e)
```

**Recipe 1: a crisp glowing edge (every look).** Three emitters on one anchored, invisible 0.05-stud part, `Rate` 0, each fired with `Emit(count)` in the same frame. Every layer has the same base picture, the same warp map and warp values, a fixed `Rotation` and a fixed `WarpRotation` (a random range breaks the match), `LightInfluence` 0 and `Orientation` FacingCamera. Each layer's `AlphaErosion` is the look's curve moved by a fixed offset and clamped to 0-1:

| Layer | Erosion against the curve | Count | Blend | Colour and the rest (rift / nebula / cut) | Job |
|---|---|---|---|---|---|
| Glow | 0.03 lower (0.035 on the rift): a slightly bigger shape | 1 | additive: `LightEmission` 1, `Brightness` 1.3 / 1.2 / 1.2 | (255, 24, 16) / (120, 130, 255) / (190, 90, 255); `Transparency` 0.4 / 0.5 / 0.5; `ZOffset` 0 | a soft coloured halo just outside the edge |
| Rim | the curve itself | 10 / 8 / 10 | `LightEmission` 0.4 / 0.45 / 0.5, `Brightness` 4 / 2.4 / 3 | (255, 36, 28) / (235, 240, 255) / (240, 175, 255); `ZOffset` 0.03 | the bright edge: its stacked copies saturate on the ramp |
| Body | 0.05 / 0.045 / 0.045 higher: a smaller shape | 14 | alpha blended, `LightEmission` 0 | (235, 225, 225) / (205, 205, 235) / (225, 210, 245); `ZOffset` 0.06; carries the detail picture | covers the rim's light inside, so the rim shows only as a band round it |

Stacking is what makes the edge crisp: one particle's edge is a soft ramp (the fact table), many copies of one shape in one place are not. A body count of 4 read as smoke. The body's tint is pale (205-235 per channel) so the detail picture shows in its own colours.

**The curve is the animation.** A look is one `Emit`; everything it does on screen comes from its `AlphaErosion` keypoints and its warp over the `Lifetime`. Curve shapes from the second batch (seen on recordings at 60 fps, Studio 0.750, 2026-12-10):

| Curve | Reads as | Ours |
|---|---|---|
| falls, then holds | opens and stays | the hold value picks how much of the picture shows |
| a hairline stage, then a sharp drop | a crack that snaps open | lightning: a hairline within 0.02 s, then a drop of 0.34 in the next 0.03 s; glass: the cracks, a hold, then a drop of 0.24 in 0.06 s |
| back and forth after opening | a flicker (lightning) | four swings shrinking from 0.2 to 0.05 over about 0.7 s |
| down, up to almost closed (0.97), down again | a blink | about 0.55 s from open to open |
| climbs back to 0.995-1 with the warp kept low | closes the way it opened, in the reverse of the height order: a hole heals, a crack shuts like a seam | glass and a burning hole end at 0.995; the lightning shuts in 0.42 s at warp 0.03, branches first, then the trunk from its foot up |
| climbs to 1 under a warp rising to 1.6-1.9 | frays and thins out like smoke | the cut of recipe 4, the claw marks, the circle on the ground |

A layer whose erosion sits below the curve (a glow or an aura: a positive offset) still keeps every pixel whose alpha is above 1 minus its offset when the curve reaches 1, so it never closes by erosion alone. Fade it out with `Transparency` keypoints while the shape shuts (ours start with the close and reach 1 a little before it ends). Without the fade a fat ghost of the lightning's trunk stayed after the crack had shut, until the particle died (seen on a 30 fps strip, Studio 0.750, 2026-12-10).

**Recipe 2: the inside stays still (a window onto another space).** On the body layer:

- `DetailWarpStrength` 0, `DetailScrollSpeedX` 0, `DetailScrollSpeedY` = -`Speed` / (2 x `Size`). The quad is 2 x `Size` studs and shows one tile, and +Y moves the picture up, so this scroll cancels the particle's rise (-1.15 / 16 on the rift).
- A constant `Size` (one value), no `Rotation`, every piece emitted from the same point (the 0.05-stud part), no jitter; otherwise the pieces' pictures do not line up where they overlap.
- Pieces still land in different places because their shapes sit off-centre in a big quad (the rift pieces above).

**Recipe 3: a rift that rises and keeps changing (a stream).**

- The look built 5 times, each with its own piece picture and its own fixed `WarpRotation` (ours 0, 70, 160, 250 and 310 degrees), each on its own 0.05-stud part at the same place.
- Emit them in turn every 2.2 s. `Lifetime` 4.4 s, `Speed` 1.15 up, `LockedToPart` false, `Size` 8 (a 16-stud quad). With the life twice the interval, two pieces are alive at a time: they open, drift up, join and tear apart.
- `AlphaErosion` 0.97 -> 0.6 (at 18% of the life) -> 0.67 (at 50%) -> 1: it opens, holds, tears.
- `BaseWarpStrength` 0.9 -> 2.0 over the life, `WarpSize` 1, `WarpScrollSpeedX` 0.08, `WarpScrollSpeedY` 0.16: a slow shimmer.
- The nebula is the same shape data with the nebula colours above and a night-sky inside: stars and lightning.

**Recipe 4: a sword cut (a stroke, it opens, shimmers, thins out like smoke).**

- The cut picture above, `Speed` 0, `Lifetime` 3.4 s, `Size` 10 (a 20-stud quad), window on. One cast is one `Emit` of every layer; ours repeated every 3.7 s.
- `AlphaErosion` 0.985 -> 0.87 (at 4.5%) -> 0.55 (15%) -> 0.6 (60%) -> 1: the hairline, the opening, a hold, then the edge frays.
- `BaseWarpStrength` 0.08 -> 0.35 (15%) -> 0.7 (60%) -> 1.9, `WarpSize` 0.9, `WarpScrollSpeedX` 0.05, `WarpScrollSpeedY` 0.2. `WarpSize` 1.4 bent the whole lens into an S.
- A fourth layer, the flash: additive (`LightEmission` 1, `Brightness` 4), colour (255, 225, 255), erosion 0.015 lower than the curve, count 3, `ZOffset` 0.1, visible for about the first 0.2 s (its `Transparency` keypoints: 0 to 5% of the life, 1 from 11%). At 0.06 lower it was a fat white blob.

The body layer in code (the rift's, one variant; the three ids are your own uploads; the base picture is a plain id string, the other two go through `Content.fromUri`):

```lua
local NS, K = NumberSequence.new, NumberSequenceKeypoint.new
local e = Instance.new("ParticleEmitter") -- the rift's Body layer, one variant
e.Texture = PIECE_ID -- your base picture, "rbxassetid://..."
e.Rate, e.Lifetime, e.Speed = 0, NumberRange.new(4.4), NumberRange.new(1.15)
e.Size, e.Rotation, e.LockedToPart = NS(8), NumberRange.new(0), false
e.Color = ColorSequence.new(Color3.fromRGB(235, 225, 225))
e.LightEmission, e.LightInfluence, e.ZOffset = 0, 0, 0.06
e.WarpEnabled = true
e.WarpContent = Content.fromUri(WARP_ID)
e.BaseWarpStrength = NS({ K(0, 0.9), K(1, 2.0) })
e.WarpSize, e.WarpScrollSpeedX, e.WarpScrollSpeedY = NS(1), NS(0.08), NS(0.16)
e.WarpRotation = NumberRange.new(70) -- fixed per variant, never a range
e.AlphaErosion = NS({ K(0, 1), K(0.18, 0.65), K(0.5, 0.72), K(1, 1) }) -- the curve + 0.05
e.DetailEnabled = true
e.DetailContent = Content.fromUri(DETAIL_ID)
e.DetailSize, e.DetailWarpStrength, e.DetailScrollSpeedX = NS(1), NS(0), NS(0)
e.DetailScrollSpeedY = NS(-1.15 / (2 * 8)) -- window: cancels the rise
e.Parent = part -- 0.05-stud anchored part, Transparency 1; Glow and Rim sit on it too
e:Emit(14) -- in the same frame as the Glow's Emit(1) and the Rim's Emit(10)
```

**Recipe 5: give the look an event (a shape alone does not say what it is).** On the second batch's recordings, looks that only appeared and went did not say what they were ("cannot tell what it is"). Each was rebuilt as the texture-effect core plus plain emitters (no warp, no erosion) started by the same cast, each on a delay or a rate window (seen on recordings, Studio 0.750, 2026-12-10).

- The event tells what happened. Glass breaks: a flash and shards that fly out and fall with gravity, drag and spin. A gate or a black hole: streaks fall INTO it from all round while it is open; the black hole ends in a flash and an expanding ring as it collapses. Lightning: sky flashes, then where each trunk meets the ground a flash, sparks, fast streaks, a flat scar and a ring. A circle on the ground: a flash, a pillar of light and motes rising over it once the drawing is complete. An eye: a ring pulse goes out as it stares.
- Hosts, each a small anchored invisible part placed when the look is built: a ring of parts on a circle in the plane the camera sees the look in (our camera was fixed), each turned to the centre and emitting from its Front face (the snippet); a box the size of an area (particles are born anywhere inside the part); an offset point, such as the ground under a lightning foot.
- Time each event to a key of the curve: the burst on the drop, the inflow while the curve holds open, the cast flash as the drawing completes, a pulse just after the eye opens, the collapse burst as the curve closes.
- Streaks: `Orientation` VelocityParallel, and `Speed` x `Lifetime` about the ring's radius minus the look's, so each streak dies on the rim (computed from the build). Event sprites at `ZOffset` 0.2 draw in front of the look; a sky flash at -0.5 behind it.
- Height: hold the look above the floor by more than it reaches down: half its quad (`Size` studs) and its lowest host (a ring's radius). Ours stood 10 studs up with rings of 8.8 and 10.5 studs: the larger ring's lowest host sat 0.5 studs inside the floor (not checked on screen). A circle on the ground needs free height above it for its pillar. A look that must touch the ground (lightning) goes (v - 0.5) x 2 x `Size` studs up, v being its feet's height in the picture from the top (0-1).

A ring of hosts that sends streaks into a look from `on` to `off` seconds after its cast:

```lua
-- n hosts round a look that faces a fixed camera along Z; each emits from its Front face toward the centre
local function inflow(centre: Vector3, n: number, radius: number, rim: number, tex: string, on: number, off: number)
	local set = {}
	for i = 1, n do
		local a = (i - 1) / n * 2 * math.pi
		local host = Instance.new("Part")
		host.Anchored, host.CanCollide, host.CanQuery, host.Transparency = true, false, false, 1
		host.Size, host.Parent = Vector3.new(0.05, 0.05, 0.05), workspace
		host.CFrame = CFrame.lookAt(centre + Vector3.new(math.cos(a), math.sin(a), 0) * radius, centre)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.EmissionDirection = tex, 0, Enum.NormalId.Front -- a streak picture
		e.Orientation, e.LightEmission, e.LightInfluence = Enum.ParticleOrientation.VelocityParallel, 1, 0
		e.Lifetime, e.Speed = NumberRange.new(0.7), NumberRange.new((radius - rim) / 0.7) -- dies on the rim
		e.SpreadAngle, e.Parent = Vector2.new(12, 12), host
		table.insert(set, e)
	end
	task.delay(on, function() for _, e in set do e.Rate = 8 end end)
	task.delay(off, function() for _, e in set do e.Rate = 0 end end)
end
```

**Counts** (from the build, not a frame-cost measurement): a rift or nebula piece is 3 emitters and 25 particles; a stream of 5 variants is 5 parts and 15 emitters and keeps about 2 pieces (50 quads of 16 studs) alive; a cut is 4 emitters and 28 particles of 20 studs.
Five looks of the second batch with their events (upper bounds read from the build; phone not measured): 6-18 emitters; 9-30 core quads of 15-17 studs stacked on one point; event bursts of 1-32 particles; rate windows (streaks falling in, rising motes) at up to about 46-69 particles alive (hosts x rate x the longest lifetime); a cast lasts 4.2-6.1 s.

**Pitfalls met.**

- A flat cut at a particle's bottom was the floor hiding the quad, not the texture: raise the emitter. Our stage held each look a little more than `Size` studs up (8.6 for `Size` 8, 11.6 for `Size` 10), so the 2 x `Size` quad cleared the floor.
- Content the warp pushes past the quad's border is cut off flat: keep 8-12% empty margin in every picture.
- A random range on `Rotation` or `WarpRotation`, or another picture or warp on one layer: the layers stop drawing one shape. A 1-stud part smears the stack. Vary a look with fixed variants (recipe 3).
- A newly uploaded picture draws a few seconds late: wait before calling it missing. A newly uploaded detail picture drew white for about the first second of the first take, and a new or 1024 px base picture drew blank on its first cast: run one cast before recording (seen on recordings, Studio 0.750, 2026-12-10).
- Thin additive lines turned white against a bright sky: draw lines mostly alpha-blended (`LightEmission` 0.1) and add a faint additive glow (one particle, `LightEmission` 1, `Transparency` 0.75) (seen on a recording, Studio 0.750, 2026-12-10).
- Rigid looks keep the warp tiny: 0.04 on glass, 0.03 on lightning, 0.02-0.04 on a circle on the ground while it shows. A round gate stays round at 0.25-0.3 while open; on an earlier tall oval gate 0.5 made a potato (seen on recordings, Studio 0.750, 2026-12-10).
- Tip: more layers on the same picture give an edge a character. A dark alpha-blended layer (`LightEmission` 0, `ZOffset` just under the others) 0.11 lower than the curve draws a burnt border round a hole; an additive layer 0.4 lower draws a halo, but only over a wide blurred skirt painted into the picture for it (ours blurred 26 px of 512 instead of 6). Both sit below the curve, so both need the closing fade (the curve block above).
- Recording a Studio window in the background at 60 fps: emitter `TimeScale` 1/4 and every wait x 4, record 30 s, speed the clip up 4 times, and read its frame times for stalls before showing it (3k, "Watching an effect from an agent").

**Check list.**

| Check | Capture | Wrong looks like |
|---|---|---|
| The beta is on | one look emitted in Edit mode | the properties are set and nothing changes: the beta is off, or Studio was not restarted |
| Each stage of the sweep | Edit mode: the look on a row of 0.05-stud parts with its curve held at fixed values (each layer keeps its offset), `Lifetime` 20 (the most a particle gets), emitted once | a soft smoky edge (counts too low), one potato (spectrum too steep), straight bars and mess (high bands, a full-range warp) |
| One shape per look | a frozen frame | the rim or the glow not following the body's outline |
| The window | a real-speed recording | the inside rises with the piece, or overlapping pieces show different pictures |
| The inside | a frozen frame | plain black |
| Edges | frozen frames through the life | a straight cut at the bottom (the floor) or at a side (no margin) |
| The cut | a recording at 1/4 speed | no hairline before it opens; a white blob at the start (the flash's offset too big); an S instead of a lens (`WarpSize` too big) |
| Without the beta | the same shot with the beta off (restart Studio) | the effect reads only with the beta on: a game that ships now needs its fallback look. Whether a live client draws what this shot shows is not checked |
| The look says what it is | a real-speed recording shown without a title to someone who did not build it | they cannot name it: the shape only appears and goes; add the event (recipe 5) |
| Nothing stays after it closes | frozen frames from the end of the close to the particle's death | a ghost of the shape: a layer below the curve without a `Transparency` fade |
| The recording | its frame times | a gap over about 3 times the median: a stall, record again |
