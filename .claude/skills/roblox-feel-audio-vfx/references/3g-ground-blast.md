## 3g. Fire and impact from small short-lived pieces (ground blast)

House rule (owner, 2026-11-18): every effect is built from small units, in size and in lifetime, even when that takes longer or is harder. This section is the method that reached that bar on one effect, an area explosion on the floor that leaves cracks and small fires (4.1 s).

Evidence: built in Studio 0.748 Play on 2026-11-18. Three earlier builds were rejected by the owner (stretched soft circles; flat drawn shapes; pale lumps with one whole-flame sprite standing alone). The fourth was rebuilt over 8 capture rounds, each read next to a reference clip of a similar effect at the same 16 beat times, then checked in real-time captures; the owner judged it good on its captures. Timing, layer order and staging come from the clip; every texture, mesh and shape was made for this build. Numbers are chosen by eye, not measured optima. No real phone, no published game, no frame-cost measurement. The effect was then ported to `scripts/` with the module and texture names changed and captured again the same day: the 16 beats match the demo's, no Output errors or warnings, nothing left in Workspace after the end.

Files: `scripts/ground_blast.luau` on `scripts/fx_clock.luau`, `scripts/fx_textures.luau` and `scripts/fx_kit.luau`; `scripts/ground_blast_textures.py` (the 15 textures; numpy, scipy, Pillow), `scripts/fx_own_textures.luau` (the ids table to fill), `scripts/ground_blast_swirl.py` (the swirl mesh, Blender headless); strips in `assets/vfx-examples/`. `GroundBlast.play(cframe, { hue, radius, timeScale, reducedMotion, seed })` returns the clock; call `GroundBlast.preload()` once first. Client only; others' casts follow section 3b, Cost.

Setup, once per game:

1. Run `ground_blast_textures.py <outDir> --preview` and look at `preview.jpg`: yellow only in the hottest parts, red at the rims.
2. Upload the PNG files as Images to the account or group that owns the game (asset uploads are permanent: ask the user first) and write the ids into `fx_own_textures`. No texture id ships with this skill, and there is no stand-in: while an id is missing `play` raises an error that lists the missing names (public textures stretched over these layers gave large one-colour shapes that read as pasted images).
3. Optional, the swirl as a mesh: run `ground_blast_swirl.py`, upload the FBX as a Model, and build the template its header describes (a MeshPart named Swirl in a folder FxMeshTemplates in ReplicatedStorage, with a SurfaceAppearance whose two maps are the `swirl_streaks` texture). Without the template streak beams draw the swirl.

**Six rules.**

| # | Rule | Without it |
|---|---|---|
| 1 | Colour bands come from one greyscale sprite: a wide luminance range in the texture, one deep saturated tint, `Brightness` 3-6 | flat single-colour shapes or pale yellow balls |
| 2 | The mass is layers, back to front: tinted smoke, banded fire lumps, tongues, thin hot crack lines, chips, embers, small black smoke bits | one layer of fire sprites reads as a cotton ball |
| 3 | Every piece lives 0.05-0.3 s and is replaced for as long as the effect burns | a sprite that stays for many frames reads as a slow, soft puff |
| 4 | No sprite is a picture of a whole thing. A flame is 5-8 tongue pieces alive at once; a dying fire shrinks and then stops | one sprite seen alone is a pasted image; fading by darkening leaves a flat dark cut-out |
| 5 | Judge on a dark stage that is not black; keep the mass low and wide; let the floor cut it straight | additive colour washes out on a bright floor; black smoke and the scorch vanish on a black one |
| 6 | Capture your build at the reference's beat times and read the two side by side every round | two builds made from text notes alone came out as a different look |

The same rules held in another game (field notes, 2026-11-18): a fan of spikes on a slam, first two hard beams per spike, read better (the owner's pick in a side-by-side) as 28 dashes and 16 points per spike, thrown fast out of the root and braking (`Drag` 7), so each spike is a spray of short lines that breaks into points. When the game caps particles per effect, give each piece a share of the cap: one boss hit of about 25 eruptions ran its three jets at shares of 0.34, 0.2 and 0.16, after a first build with full jets at nine points per lane starved every lane past the first.

**Colour bands from one sprite (measured).** `ParticleEmitter.Brightness` and `Beam.Brightness` scale the emitted colour before it is clipped per channel: shown = clip(tint x texture luminance x Brightness). With tint (1, 0.22, 0.03) and `Brightness` 4:

| Texture luminance | Shown |
|---|---|
| 1.0 | (1, 0.88, 0.12) yellow |
| 0.5 | (1, 0.44, 0.06) orange |
| 0.25 | (1, 0.22, 0.03) red-orange |
| 0.1 | (0.4, 0.09, 0.01) dark red |

- The texture decides where the bands sit; `Brightness` slides them. Animating it from 6 down to 2 took the same sprites from yellow-white to red.
- A sheet whose luminance is nearly even inside (0.6-1) turned into one flat yellow shape with a thin red rim at `Brightness` 4. The range has to be in the texture: about 0.08 at the cool rim, 1 only in the hottest patches.
- Tint for a hue h: `Color3.fromHSV(h - 0.037, 0.97, 1)`. Orange fire used h = 0.07; h = 0.75 gave violet with a pink inside (flatter: its second channel never rises).
- `LightEmission` 0.7-1 for fire, 0.3 for the tinted smoke behind it. Keep the tint's weakest channel near 0, or a stack of sprites goes white. Fully additive ribbons over a bright sky washed to white; 0.55 kept their colour.
- Two sprites in step (a body sheet and a core sheet) and a per-sprite colour sequence were both tried first and gave pale lumps.

**Layers** (R = effect radius, 8 studs in the build; rates are particles per second at the peak):

| Layer | Texture | Numbers |
|---|---|---|
| Swirl, 0.01-0.17 s | streaks on a swirl mesh (below) | 3 clones, each alive 0.12-0.15 s, 8-12 rad/s, tilted up to 20 degrees, growing 0.7 to 1.35 of its size |
| Flash, 0.12-0.27 s | one fan of 6 fat bent blades | a white fan over a tint fan at `Brightness` 6, on a soft glow; 0.7 R to 1.6 R tall |
| Fire lumps, 0.19-0.66 s | 4x4 flipbook from a fluid simulation | two box volumes (a low wide slab and a smaller crest): 60-90 per s, life 0.14-0.26 s, size 3.4 to 6 studs, `Brightness` 6 to 2 over 0.6 s |
| Tongues | 16 different single tongues, one random cell each | 46 per s, life 0.1-0.18 s, upright within 28 degrees |
| Red smoke | simulated smoke, tinted | 50-60 per s, life 0.22-0.4 s, transparency 0.45, `LightEmission` 0.3 |
| Crack lines, 0.3-1.0 s | 4 webs of thin broken lines | 50-60 per s, life 0.05-0.1 s, speed 0, inside the middle of the mass |
| Chips, 0.48-1.2 s | 4 scatters of small chips | 60-70 per s, life 0.06-0.13 s |
| Black smoke bits | simulated smoke, near black | 26 per s, life 0.28-0.5 s, size 1.1 to 2.1 studs, low round the foot |
| Embers | soft dot | size 0.2 down to 0.04 studs, tint to red, never white |
| Ejecta | soft trail | 4 arcs, one curved beam each: flight 0.48-0.58 s, apex 0.9-1.35 R, trail 0.28 s long, `Brightness` 2.2 |
| Small fires | the tongue sheet | 55 tongues per s per spot, life 0.1-0.2 s; the tongue size follows the spot's strength and the spot stops below 30 percent |
| Floor | scorch, forked radial cracks | crack `Brightness` 3.2 to 0.6 as it cools |

The mass is about 1.9 R wide and 0.8 R tall. A first version heaped 7-stud lumps into a ball as tall as it was wide and read as a balloon.

**Textures.**

- White on alpha, greyscale: luminance carries heat, alpha carries the shape.
- Fire and smoke flipbooks from a small 2D fluid simulation (stable fluids with vorticity confinement, 256 px cells): the lump rolls, splits into lobes and tears. Drawn or noise-built puffs kept one outline that only swelled.
- Start recording two frames into the simulation: the first frames are smooth round blobs and read as bubbles in the engine.
- Late frames lose area from their cool parts; they do not fade as a whole.
- A crisper alpha edge than a soft sheet (smoothstep 0.07 to 0.36 on density).
- Piece sheets hold different pieces, not an animation: `FlipbookMode` Loop, `FlipbookStartRandom` true, `FlipbookFramerate` 0 gave each particle one random cell.
- A preview that draws clip(tint x luminance x Brightness) over the stage colour shows a sheet's bands before any upload.

**A swirl as a mesh (measured).** The swirl is a band modelled in Blender that winds 290 degrees round the centre, flares and rises, with UV U across the band and V along the flow, uploaded as a Model and textured through a `SurfaceAppearance`.

| Question | Result |
|---|---|
| `MeshPart.TextureID` with an alpha texture | the alpha shows; `MeshPart.Color` does not tint it; `Neon` adds no glow |
| `SurfaceAppearance`, `AlphaMode` Transparency, part `Transparency` 0.02 | the alpha shows and `SurfaceAppearance.Color` tints |
| Glow | a textured mesh is drawn with the scene's light and looks dull; an emissive mask with `EmissiveStrength` makes it glow and bloom, and strength 8-12 pushed red toward orange-yellow, the same banding as `Brightness` |
| What the emissive mask reads | the colour channels, not alpha: with a white-RGB texture the whole surface glowed and the streaks merged into a solid bowl. The mesh texture carries the pattern in RGB too |
| Dark texels | a streak whose colour map was near black drew as a black band; luminance stays at 0.5 or more and the tail leaves through alpha |
| What a LocalScript may write | `Color`, `EmissiveStrength`, `EmissiveTint`, `AlphaMode`, part `Size`, `DoubleSided`, `TextureID`, and `AssetService:CreateMeshPartAsync` ran. `ColorMap` and `EmissiveMaskContent` failed with "lacking capability Plugin" |
| So | the maps go into a template in the place (set in Studio Edit mode) and the effect clones it and drives colour, strength, size and transparency |
| Pivot | the part's CFrame is its bounding-box centre; the swirl's axis is the template's `PivotOffset`. When scaling by `Size`, shift the part by minus `PivotOffset.Position` times the scale |

A `Texture` instance on a mesh: section 3h. Not tested: `Decal` instances on a mesh, UV scrolling on a mesh.

**Measured on the way** (Studio 0.748 Play):

| Fact | Consequence |
|---|---|
| `ParticleEmitter:Emit()` put its particles where the attachment was when the frame was drawn: several emits in one frame from one moving attachment all landed at its last position (a burst of lumps became one white ball). Measured again on 2026-11-22: the same with a moved Part and with `Attachment.Position`; the pieces take the emitter's properties of that moment too (a `Lifetime` set right after `Emit` was the one they got); and a Studio window drew 15 frames a second while `Heartbeat` ran 60 times, so five emits on five `Heartbeat`s from one moving attachment landed at two places | `clock:emitAt(e, cf, count, props)` (`fx_clock`) gives each place in a step its own copy of the emitter, and `clock:stream`'s `before` uses it; or emit from a Part volume, or one attachment per emitter and one emit per drawn frame (`PreRender`, which the clock runs on) |
| A beam that was just switched on drew flat and untextured in one capture frame | keep it fully transparent for its first 0.025 s |
| The stage floor's Part colour (107, 115, 120) drew as about (38, 44, 62) under the dim stage light | set the floor from a screenshot, not from the colour picker |
| A paused-clock capture shows each beat exactly, but pieces looked longer-lived than in play | add a real-time burst of screenshots before judging lifetimes, and check that no piece is ever seen alone |

**Counts** (one cast): 19 beams, 21 emitters, 18 helper parts, 3 mesh parts, 1 light; with `reducedMotion` 17, 17, 14, 2, 1; nothing left in Workspace after the end. Live at once at the 16 beats of the served code: at most 15 beams and 21 emitters. A second hue, a 5-stud radius, and a cast without the mesh template ran.

**Known limits.** No sound. The swirl needs its own mesh upload and a template in the place. The violet variant is flatter than the orange one. The reference's first frame (a crown of blades and a ring wall) is only hinted. No phone preset and no frame cost were measured: the fire peak holds about 20 live sprites of 3-6 studs, which is fill rate (section 3, first bullet).
