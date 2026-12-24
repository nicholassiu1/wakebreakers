## 3f. An effect built from a reference clip (formation seal, sky pillar)

Two served effects that were built by reading a reference clip of a similar effect frame by frame and rebuilding its timing and layer structure with our own shapes: a polygon seal with a floating orb (5.2 s) and a pillar that drops from the sky and holds (5.7 s). Nothing of the clips is used: no frame, texture or design. Evidence: built in Studio 0.748 Play, 3 capture-and-fix rounds for the seal and 2 for the pillar, then ported to `scripts/` with only the module names changed and captured again (2026-11-18: no Output errors or warnings; the seal's live counts matched the demo, the pillar peaked at 113 beams against 118 in the demo because its sashes re-form on a random timer); the owner compared the seal with a second build of the same clip and preferred this one. Numbers are read from the code: chosen by eye, not measured optima. No real phone, no published game, no frame-cost measurement.

Files: `scripts/fx_kit.luau`, `scripts/formation_seal.luau`, `scripts/void_pillar.luau`, on `scripts/fx_clock.luau` and `scripts/fx_textures.luau` (section 3d); strips in `assets/vfx-examples/`. Copy the five as ModuleScripts of the same names into one folder and require them from a LocalScript. `Formation.play(cframe, { sides = 3..6, hue, radius, hold, timeScale, reducedMotion })` and `VoidPillar.play(cframe, { hue, width, height, hold, timeScale, reducedMotion })` return the clock. Client only; others' casts follow section 3b, Cost.

**Reading the clip.** Do this before any code; it is the brief. With the RoDesigner MCP connected, `make_motion` step `find` finds a clip and step `get` on its id returns its beats, timing and a short-lived video URL. Frames are for reading: one from a library clip, another game or someone's video is never an image-generation input (owner's decision, 2026-12-22; `roblox-game-pipeline` section 3, step 6). When a texture or picture is needed, take it from `scripts/fx_textures.luau` (section 3d) or describe its shape, colours and edge in words and generate from that text. The result must not reproduce the clip's characters, names, logos or text.

| Step | How | Output |
|---|---|---|
| 1. Beats | step the clip in 2-5 frame steps and write down every frame where something starts, peaks or ends | a beat table with times (the header of each script) |
| 2. Layers per beat | for each beat list what is on screen as shapes: line, crescent, disc, ring, pillar, wall, star, particle kind, light, screen grade | the layer list |
| 3. Sizes as ratios | measure against the effect's own radius or the character, never in pixels | orb diameter 0.74 of the radius, orb height 1.5, first orbit 0.42 |
| 4. Speeds | count frames per turn or per sweep | 1.5 turns/s on the inner orbit; an edge draws in 0.05 s |
| 5. Order | what leads what: the anticipation frame, the snap, what lingers | corner stars swell 0.1 s before the edges draw |
| 6. Build, freeze, compare | build on `fx_clock`, capture the same beat times with `fx_capture`, read your strip against your notes | 2-3 rounds |

Take timing, order and layer structure. Make the shapes, colours and textures your own.

**Seal anatomy** (beats in the script header): seed stars on the inner circle; one crescent per corner orbiting, with a thin dotted thread; the crescents spiral up into one spike with a flare; a wide soft flash from which the orb grows (overshoot 1.2, settled by 1.30 s); a blade per corner falls from the orb to its corner; a wind-up turn on the outer circle; corner stars swell (anticipation, 0.1 s); the edges draw corner to corner (0.05 s each, 0.015 s apart) with corner pillars, a tether and a floor fill; walls of rising cloud and flame wisps on every edge through the hold; release (the orb sinks and shrinks, walls fall) and a faint afterglow outline.

**Pillar anatomy:** a floor glow and a hair-thin flickering line (0.30 s of warning); the strike (one flash, the pillar's lower end travels from the sky to the floor in 0.05 s at 1.7 times its width); the sustain: nine camera-facing vertical beams (wide sheath with a rising scroll, soft glow, dark core, hot band beside the core, thin hot line, two electric skins), a floor disc, a shock ring every 0.42 s, flickering floor rays, seven broad sashes that spiral up around the base and re-form every 0.55-1.05 s (dark, glowing and streaked kinds), short lightning arcs re-rolled every 0.08 s, a horizontal lens streak, floor mist, dark shards, rising sparks, grey smoke behind; the collapse (the pillar thins to a line in 0.3 s, one last ring).

**Measured while building** (Studio 0.748 Play; each row cost a capture round):

| Fact | Consequence |
|---|---|
| `fx_clock:ribbon` curves each beam from its joints' X axes; a chain whose joints run head to tail while X is the travel direction kinked at every joint (crescents looked like armour plates, arcs like polygons) | X points from joint j to joint j+1: order the joints tail to head, or flip the tangent |
| A chain of additive beams shows a brighter seam at every joint | a crescent is ONE curved beam (`ribbon(1, ...)`, `Segments` 16) with the soft circle at `TextureMode.Stretch`, `TextureLength` 1; keep one arc under about 100 degrees |
| A Beam reads its `Transparency` sequence at the segment rows: with `Segments` 1 only the two ends count, so a ray with clear ends and an opaque middle was invisible | `Segments` at least the number of keys (10 for a 5-key ray) |
| The soft circle wrapped along a beam at 0.3 studs showed ladder stripes from 25 studs; at 0.05-0.07 studs it was an even soft-edged band on these captures (section 3d saw moire at 0.05 on another camera) | check the band on a capture at play distance |
| A star's long ray along world up leaned outward at the sides of a wide view | stars in screen space: rays along the camera's up and right (`fx_kit.glint`) |
| Upright wall strips with opaque tops read as blocks | fade every wall strip to transparency 1 at the top |
| The explosion flipbook tinted blue gave brown blotches (its own colours multiply) | flame wisps from the smoke slot, tinted, `Squash` 1.4, `LightEmission` 1 |
| A hard white Neon ball as the orb's centre read as a pasted-on dot; layers offset toward the camera drift apart off the screen centre | the centre is a soft camera-facing disc at the balls' own centre; concentric Parts for the body and shell |
| The first cast of a session drew squares for a few frames (textures not in memory); a 1 px ImageLabel plus a tiny Beam per texture at start made it rare, not zero | `fx_kit.warm()` at start; do not open a session with the hero effect |
| Removing the Sky brings the default skybox back above the haze | a far wall in the haze colour for a flat backdrop |

**Peak live counts** (`fx_capture`, per frame): seal 63 beams, 5 emitters, 9 parts, 2 lights at 3 sides (79, 95, 111 beams at 4, 5, 6 sides); pillar 113-118 beams over two runs, 4 emitters, 5 parts, 1 light; a 4-sided seal with `reducedMotion` 69 beams. Reduced motion: the seal drops the runners and the orb arcs; the pillar drops the white-out to a grade brightness of 0.12, halves the ring rate and runs 4 sashes and 2 arcs.

**Known limits.** No sound. The seal's fill shows faint wedge facets and its release is plain. The pillar's sashes are flat ribbons and read as paper from some angles; its strike is one full-screen flash (count it in the flash budget of section 3b). Six-sided seals and the pillar are over 100 beams: measure on a phone before shipping. The phone check is the Galaxy A06 Device Simulator preset only (viewport 705 x 338, same counts), run on the demo before the port.
