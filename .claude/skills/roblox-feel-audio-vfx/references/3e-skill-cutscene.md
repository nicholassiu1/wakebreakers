## 3e. Skill cutscene from elements (camera, impact frames, energy, debris, lettering)

Two kinds: a reveal (a rare roll, an unlock, 10-15 s: build order, rules and modules first, below) and a strike (a charged punch, 7.2 s: its anatomy, impact frames and elements at the end). Both run on one clock from the modules listed here.

Files: `scripts/skill_cutscene.luau` (the timeline), `cine_camera`, `impact_frames`, `flash_safety`, `screen_overlays`, `lightning`, `energy_sphere`, `ground_burst`, `ink_shapes`, `lettering`, `pose_beats`, plus `fx_clock`, `fx_textures`, `fx_capture` of 3d, `cine_stage` (palette, test stage, dummies) and `cine_demos` (one demo per element, setup in its header). Each module runs alone or, with `opts.clock` and `opts.at`, inside the cutscene clock. Comments r1-r4 name the capture round that found a problem. Strips: `assets/cutscene-examples/`.

**A reveal cutscene (a rare roll, an unlock, 10-15 s).** A reveal runs longer than the strike at the end of this section and travels. Sixteen builds of one reveal brief by a smaller model with this guide, each judged blind against a VFX artist's posted 15 s roll reveal (two judges a sitting), took it from 50 against 69 to 74 against 71 (sums out of 100; the table at the end of this part). The rules below are what those judges named, as they stand after the last build; the build-by-build record with the judges' words is `references/cutscene-builds.md`.

**Build order** (each step names its module; every module is in the file list above):

1. Write the shot list first, 12-14 s to full black: a dark start with two angles (0-1.2 s), a whip-out into the sky (a cut from the face to the widest shot), a travel of 3-4 shots that each step one thing up, a first burst, a mark at the middle, a peak of its own (1.2-1.5 s), the name, the fade. The artist's cut is the shape to beat:

| Shot | Time s | What |
|---|---|---|
| Dark start | 0-1.2 | black screen, one thin four-point star that grows, turns and changes hue (green, blue, violet); the odds counter already runs |
| Whip out | 1.2-2.1 | a cut to an extreme close-up of the face behind the star, then a fast pull-back into a wide sunset sky, the character spread out and small props drifting round it |
| Drift | 2.1-3.2 | two wide shots from above and beside, the character small, the camera turning |
| Energy arrives | 3.2-5.3 | ribbons with a star at the head come in one, then three, then four or five run parallel behind the flying character in a side shot, then wind round the body |
| First burst | 5.3-6.4 | crystal stars open beside the character, one white four-point flash that fills a third of the frame for 2 frames |
| Hover | 6.4-7.4 | a calm wide shot, the character glowing, small arcs round it |
| Bloom | 7.4-8.7 | crystal bursts open outward on turning ribbon arms, each bigger than the last |
| Peak | 8.8-10.7 | a full white frame, then a held close-up (1.6 s): the face ringed by crystal stars over a radial speed-line background, a slow push-in |
| Exit | 10.9-13.4 | a cut to a streak that shoots to the horizon, then a golden cross-star with thin rays and two rings over the sky; the counter lands on its last number about 1 s into this shot |
| Out | 13.6-14.2 | white-out, then a fade through grey |

2. The stage: `Sky.enter("void")` for the dark start, `sky:stage(character)`, `sky:sea()` once, `sky:drift()` for things between the lens and the horizon, `sky:portrait(character)` on the face in the dark (`cine_sky`).
3. The character: `PoseBeats.prepare(character)`, then every key of the scene in one `PoseBeats.play` with `sway` and `follow`; `PoseBeats.face(character)` for the expressions (`pose_beats`).
4. The camera: the shot list as a `CineCamera.play` table with the character (its root or head) as the subject (`cine_camera`). In Studio, `play` runs `CineCamera.audit` once per shot list and warns while it plays; fix every line before the first capture.
5. The shapes: recipes of `fx_recipe` (3i): `star_glint` in the dark, `trail_star` ribbons or `FxRecipe.orbit` comets on the travel, `shard_burst` for the middle mark, `FxRecipe.crown(3)`, `(6)`, `(12)` as the motif that grows, `reveal_star` behind the name. Pass `owner = clock` to each.
6. The peak: `sky:tunnel` and an `emblem` ring (the code at "A peak of its own" below).
7. The landing: `ScreenOverlays.counter`, `ScreenOverlays.title` and `ScreenOverlays.flash` on one beat; `ScreenOverlays.fade` for the way out (`screen_overlays`).
8. Sound: the `rare_reveal` cue of `roblox-audio` section 1. Skip: `roblox-cinematics` section 3a; `master:stop()` ends every effect and overlay made with `clock = master` or `owner = master`.
9. Check: record one whole cycle at 1x from a fresh start (lights and timing are wrong in slow motion), then read stills at every cut, the peak and the name; the rules below are the list.

**Rules.** "(audit)" marks what `CineCamera.audit` names before the run, "(run)" what `CineCamera` or `ScreenOverlays` warns while it plays; the rest is checked by eye.

*The character and its face*

- The character is in every shot: head, torso and hands not all out of the picture for 40% of a shot (run). A shot where it is under a tenth of the frame height lasts under a second; in travel it fills 15-35% of the frame height; a run of shots over 1.2 s under 25% is named (audit). A wide is 1 s or less or carries effects and movement.
- The head fills 40% of the frame height or less on every frame (run, with the distance to keep). Two close shots of 0.4-1.2 s with the head at 25-40%: the face reacting near the start (held about 0.8 s), and head and raised arms at the peak while the last digits run (audit names a list with none).
- The face shows in the shots that matter. A burst is shot from within about 60 degrees of the front (audit: over 110 degrees at both ends; run: a burst or the last shot that shows the face under 40% of its time, or the body over it). The first shot opens on the face, three-quarter front (audit: over 110 degrees round). A face close-up sits within about 10 degrees of eye level or above it (audit: from more than 15 degrees below), never looks down from more than about 50 degrees (audit) and never sees the crown (run). No shot shows the soles (run): a flying hero is shot from the front three-quarter or the side.
- An avatar's face reads only lit and at 25-40% of the frame: the `gaze` pose (chin up), the camera 5-8 studs away, `sky:portrait`; colour on the rim only, a neutral or warm key.
- Never the default pose: every held shot has an authored pose (an overshoot and settle of about 0.3 s, then a small idle); `fly` and `bank` alternate between the cuts of a flight. The opening reacts to the flares (surprise, a hand reaching up); one expression until the peak; the peak's first frame already smiles (change the face 0.1 s or more before the cut). The smile is spent once: the reaction close-up before the peak is not the name shot.

*The camera*

- Every held shot moves: a 5-10% push-in or a 10-15 degree orbit (audit: a shot over 0.5 s whose frame does not move; `hold = true` marks one held on purpose).
- The cold open has two angles cut at about 0.6 s: the face, then a closer face, the raised hand or the star (audit: an opening of 1 s or more in one framing).
- Cut from close to wide: the extreme close-up that whips out to the widest shot was the strongest cut of the artist's piece, and an over-the-shoulder whip-out into the sky was a judge's best transition (whip-outs are exempt from the burst-from-behind lines).
- A cut inside a travel changes the side by 60 degrees or more or the size by half, every 0.6-0.9 s, and steps one thing up: nearer, faster, more trails, a new colour (audit: a run of shots over 1.6 s from within 30 degrees at a like distance).
- The beat after a burst opens as close or closer and pushes in, with the pose still rising (audit: a pull-out over 8%, or a shot that opens more than 20% smaller than the burst ended).
- No setup holds the same face over about 0.8 s in the climb without a new event: split it, with a flare beat between.
- The sea is a floor to look across: the camera within about 15 degrees of level, the horizon in the frame. Keep the low sun behind the character or out of a calm shot (`Sky.enter` guards the bloom while the camera looks near the sun). A sky change on a cut is at once or under a flash (`sky:to` warns when it leaves `void` in under 0.6 s).

*The effects*

- Designed shapes, not soft dots: thin four-point stars, pointed crystals and shards, ribbons that taper to nothing with a star at the head, all from `fx_recipe`. A soft round sprite is a fill light behind a shape, under a fifth of what is on screen. No untextured particle (flat squares read as bare parts). Do not use the `star` slot of `fx_textures` for a designed star.
- The effects belong to the character: they arrive at it, run behind it, wind round it and open from it. An orbit passes beside the body and behind it, never between the lens and it; one to three ribbons with star heads, not five side by side.
- One motif that grows: `FxRecipe.crown(3)` at the first beat, `(6)` at the middle, `(12)` behind the name, in place of a different loose burst every time.
- One burst at one place at a time: 0.4 s and 3 studs apart, or one larger one; a burst over the body goes behind it (`depth = -(1.2 + scale)`). The burst under the name is the largest of the film; the earlier ones are 50-60% of it.
- Two palettes, one for the build and one for the peak, checked against the sky: a saturated one in travel (the pale `ice` and `holy` wash out on a sunset sky); white only for the heart of a shape. The colour story is carried by the effects, the rim light and the counter; keep the clouds in one family (no whole-sky tint).
- Never one flat colour over the whole frame for more than 2 frames. A flash is `ScreenOverlays.flash` (an exposure jump in the world, 2 frames, gone in 0.14 s), never a white cover of your own; at most 3 screen-wide flashes in any second (`flash_safety` counts them).
- Depth: two or three layers pass the camera at different speeds (near wisps or `sky:drift()` crystals, props, far clouds), each whole in the frame or not in it.

*The counter, the name and the way out*

- The counter never passes its last number: it reaches the last digits by the flash, ticks them, and lands with a punch.
- The number, the flash and the name are one beat, within 0.15 s of each other, on the cut out of the peak (run: `ScreenOverlays` names the gap and the nearest big flash). The name lands opaque on that first frame (`ScreenOverlays.title` lands by scale alone).
- The name shot is waist-up, the head at 20-25% of the frame, the raised hands inside the letterbox (audit: a last shot starting under 75% of the frame height; run: a raised hand outside the picture for 30% of the last shot). The name's lowest edge clears the top of the hair by 20 px or more (run).
- The name holds about 2 s (audit: a last shot under 2 s or over 2.9 s) with a slow push-in or a 10-15 degree orbit and one more pulse of the motif about 1 s in; end on that shot, no wider shot after it.
- Leave through a fade: `ScreenOverlays.fade` raises the black over 0.5 s with the bars, the name and the counter still on, and the game comes back under it. Count the runtime to full black against the brief. Nothing outlives the cutscene (`owner = clock`).
- Skip sits in the top bar at the right, inside the safe area; a vignette, if any, stays at `strength` 0.25 or under.

**Modules for a cutscene above the map** (Studio 0.748 Play captures with an avatar on the stage, 2026-11-21 and 22):

| Need | Module | Use |
|---|---|---|
| A sky with shapes | `cine_sky.luau` | `local sky = Sky.enter("sunset", { focus = root.Position })` lifts the stage 1,200 studs over the map (`sky.origin`); `sky:stage(character)` anchors the root, moves the character there and hides its ForceField, and `sky:leave()` puts all three back. Up there the engine's own cloud deck (a `Clouds` object, `Cover` 0.62, `Density` 0.8), a low sun (`ClockTime` 17.5) and an `Atmosphere` of `Density` 0.3 give cloud shapes with a lit and a shaded side, a horizon and a sun to frame against. Presets: `void` (the black start), `sunset`, `gold` (the peak), `day`, `night`. `sky:to(name, seconds)` crosses between two, `sky:wind({ dir, speed })` streams thin wind streaks past in a travel shot, `sky:leave()` puts the game's Lighting, Atmosphere, Sky, Clouds and post effects back. Measured: `Density` 0.42 with `Haze` 2.2 and a warm colour turned the same view into flat pink with teal patches, the look both judges marked down |
| A sea under the stage | `cine_sky.luau` | `sky:sea()`, once after `Sky.enter`: about 35 cloud towers with lilac feet and warm lit heads in three bands of distance over a floor in the shadow tone (`shade`, default the preset's `Atmosphere.Decay`; pick it off the hue of the hero effect: a violet floor swallowed a violet burst), about 1,600 particles, and a far bank of soft cloud 440-500 studs out that rises to about 10 degrees (1,160 more; `horizon = false` leaves it out) and covers the stepped slabs the engine's cloud deck draws near the horizon on low graphics (3k). It follows the preset, hides under `void` and is renewed by `Emit` every 18 s. `density = 0.5` halves the counts; the frame cost on a phone is not measured. `style = "clear"` lost to the default in both of its sittings |
| Depth | `cine_sky.luau` | `sky:drift()` floats clusters of crystals round the stage at three depths (14-40, 50-120 and 140-300 studs), lit on the sun's side, drawn with Beams, hazed with distance; `{ along = dir, length = 200 }` for a flight. A piece fades out inside 2 heights + 4 studs of the camera. The game's own props (coins, crates, the item) are better where it has them |
| Lights on the stage | `cine_sky.luau` | After the jump up there PointLights light nothing for 6.5-10 s (measured, below), so while a sky is entered every `fx_recipe` light is added to the ambient light for its frames (`Sky.enter(preset, { lights = "local" })` keeps PointLights). `local face = sky:portrait(character)` puts a warm key and two coloured rims on the head for a close-up in the dark (`face.stop(0.3)`; options `key`, `rim`, `rim2`, `strength`) |
| Poses | `pose_beats.luau` | `PoseBeats.prepare(character)` makes a live avatar posable (a Motor6D twin for every AnimationConstraint joint, the Animate script and playing tracks stopped) and returns the function that undoes it. `PoseBeats.POSES`: `stand`, `gaze`, `rise`, `fly`, `bank`, `coil`, `burst`, `hover`, `reach`, `hero`, `cheer`, `fall`; `PoseBeats.mirror(pose)` gives the other side. Key them (`{ t = 5.7, pose = "burst", ease = "outExpo" }`), pass `sway = 2.5` so a held pose breathes (in flight the legs kick and the arms trim) and `follow = 1` so the limbs arrive after the chest (each joint on a spring, looser down the limbs). One `play` with every key of the scene, or `keep = true` on each: between two plays without it the rig stood in its rest pose. Anchor the root and move it yourself |
| A face | `pose_beats.luau` | `local face = PoseBeats.face(character)`, `face.set("joy", 0.2)` at the peak, `face.stop()` on the way out. `PoseBeats.FACES`: `neutral`, `smile`, `joy`, `awe`, `grim`, `shut`. It writes `FaceControls` weights every frame; a classic head with a face decal has none (`face.has` is false) |
| A counter and a title | `screen_overlays.luau` | `ScreenOverlays.counter({ to, land })` climbs in log space, never passes its last value, holds five closing values over its last 0.9 s (`stretch`, `steps`) and lands white for two frames with a 1.2x punch and two glints (`flare = false`: none); it is 0.085 of the screen height, centred in the bottom bar, and pulses at each power of ten. `ScreenOverlays.title(name, { sub })` is opaque from its first frame, lands by scale (1.3 to 1) over a soft dark band (`band = false`), 0.1 of the screen height. Both warn when they land more than 0.15 s apart or away from a big flash |
| A flash | `screen_overlays.luau` | `ScreenOverlays.flash()`: an exposure jump in the world under a thin cover, under the bars, the counter and the title, 2 frames up and an ease-out fall, counted by `flash_safety` |
| A way out | `screen_overlays.luau` | `ScreenOverlays.fade({ onCovered })` raises the black over 0.5 s with the bars, the title and the counter kept on, calls `onCovered` (undo the pose, `sky:leave()`, give the camera back) and fades the game in over 0.45 s. Give the title and the counter a `dur` that ends when the black is full; it warns when either is already fading |
| Sharp shapes without uploads | `fx_recipe.luau` | The kind `spikes` draws pointed rays as tapered beams. `star_glint` (one four-point star that opens, turns and closes), `shard_burst` (19 pointed crystals in two sets thrown out of a star with one ring), `reveal_star` (level long arms, a cross, twelve thin rays of four lengths, a shockwave ring and an inner echo ring), `trail_star` (a tapering ribbon with a turning star at its head: play it on an invisible part you move, `{ follow = true }`), `FxRecipe.crown(count)` (crystals in a ring round the anchor, dealt one after another, a thin ring through their tails; it lies flat to the camera, so start it after the cut to the shot that shows it). A ray runs from a white heart to the palette's colour at its point over a wider rim in that colour; change it with `palette` |
| A peak of its own | `cine_sky.luau`, `fx_recipe.luau` | `sky:tunnel({ subject, dur = 1.3, owner = clock })` puts a dark plate behind the subject on the camera's line, with a pulsing core, 20 still rays, streaks and two layers of stars rushing out, soft clouds turning in two rings, all placed from the camera every frame; clouds, sea, drift and haze go while it runs. It leaves in a burst (the core swells to a white disc behind the hero) that asks `flash_safety` and fades instead when it would be a fourth flash in a second (`exit = "fade"` or `"cut"`); it ends on the first frame at or past its start plus `dur`. `FxRecipe.orbit(character, { recipe = "emblem", ... })` deals a ring of gold four-point stars round the hero; without `recipe`, comets: ribbons with a star at the head on rings that lean different ways and close in steps `every` 0.8 s (`wrap = true` keeps them in the body's own space so they wind round it). Phones: `count = 22` (frame cost not measured) |

The lab's peak shot (2026-11-22): the hero in the `hero` pose, the camera 12 studs above and 5 behind it turning 50 degrees round it, the ring filling about two thirds of the frame height:

```lua
-- one shot in the cutscene's list
{ t = peakAt, len = 1.3, subject = character, name = "peak",
	from = { offset = Vector3.new(0, 12, 5), look = Vector3.new(0, 0.5, 0) }, orbit = 50 },
-- on the cutscene's clock
clock:at(peakAt, function()
	sky:tunnel({ subject = character, dur = 1.3, owner = clock })
	FxRecipe.orbit(character, { recipe = "emblem", count = 9, dur = 1.3, turns = 0.12, tilt = 0, every = 0, r0 = 6, r1 = 5, palette = "gold", owner = clock })
end)
```

The burst out of the tunnel is one of the three flashes a second allows: land the counter and the name on it and leave `ScreenOverlays.flash` off its frames. Since build 16 the audit names this shot: it looks down from about 67 degrees, and a judge of that build, whose peak was shot from above, marked "the peak burst shot sees the top and back of the head; the face is hidden at the most important moment" and asked to aim it "at the character's front at chest height". A front peak is not built in the lab yet: the emblem ring lies level round the body (`tilt = 0`), so seen from chest height it is a line of stars edge on; lean it toward the camera with `tilt` and check the face and the ring on stills before using it.

**What the modules do for you** (Studio Play stills and recordings, 2026-11-21 and 22):

- A star is never bigger than the frame it is seen in: `FxRecipe.play` fits a recipe's stars, rings, bursts and trails to the camera every frame (`opts.fit`, default 2.6: the longest arm as a share of half the frame height at the anchor's depth; within 6 studs of the lens the share falls; `fit = false` turns it off). A trail is at most 8% of the frame height and goes out where it passes within 4 studs of the lens or runs near the line of sight. A gather sphere ends short of the lens.
- Shapes in the near part of the gap between the lens and the framed subject fade out (from a fifth of the gap, gone at 0.45: `FxClock.frontAt`), so an orbit shows its sides and far half in a close shot. Without `opts.depth`, an effect the camera sees in front of a kept-clear head goes behind it; `cine_camera` keeps the framed head clear (`shot.clear = false` for a shot that wants the cover; `FxRecipe.keepClear(part, radius)` for a camera of your own).
- `opts.owner = clock` stops an effect when that clock stops; an element without `at` starts at the clock's current time, and a past `at` warns (`FxClock.attach`). Clock events run at their scheduled time.
- Recipe lights are set for a body seen from 10 studs and more: next to a face in a close-up pass `{ light = 0.4 }` (0 for none).

**Lights after a jump** (measured 2026-11-21, a blank place, Studio Play, brightness read per frame from recordings). A builder's face "2 studs from the camera stayed dark brown with every point-light setting":

| What moved (camera, Focus, subject and lights together) | PointLights dark for |
|---|---|
| 40 or 80 studs up; 350 or 450 studs sideways | no gap |
| 200 studs up | 6.5 s |
| 300 studs up | 8.5 s |
| 900 studs sideways | 7.5 s |
| 1,200 studs up in 15 steps of 80 over 1.5 s | 10 s |

Then every light comes on in one frame; sun, ambient light and post effects are right from the first frame. One exception: with the camera within 8 studs of the subject and `Camera.Focus` within 3 studs of it, the lights drew at once at about two thirds of their later strength. A slow-motion check gives the lights real seconds to arrive, which is why it misjudged them. On a stage of your own, keep it within 80 studs of height and 450 of distance of where the camera was, move there 10 s early, or light the subject with ambient light and the sun. About 8 s after the entry `sky:portrait` gains about half again, so it is for the opening shots.

Found by a builder, not measured by us: a black void is `Atmosphere` `Density` 1 and `Offset` 1 with black colours, `ClockTime` 0 and `Lighting.Brightness` 0 (blank sky textures still drew the default sky); a `BillboardGui` drawn about 1,900 px wide did not render while 100 px ones did, so large flat shapes go in a `ScreenGui` placed with `WorldToViewportPoint` (or as `spikes`, which are beams); a `CanvasGroup` did not draw inside a `BillboardGui`.

**The builds** (the same brief; each sitting two judges, sums out of 100; build 11 was made while Studio was signed out, so the served textures drew nothing, and was not judged; the record of each sitting is `references/cutscene-builds.md`):

| Build | Score | Artist's cut | What decided it |
|---|---|---|---|
| 1 | 50 | 69 | level on structure and the counter; lost on the shapes of its effects (4 against 8 of 10), its last shot and its sky |
| 2 | 63 | 76 | the first rules; flat untextured particles, haze, a burst that blew the frame white |
| 3 | 58 | 68 | flat pink haze, a T-pose, soft spheres, the title 2 s before the counter: each became a module |
| 4 | 62 | 72 | sky, poses, faces, counter and fade named as strengths; soft round glows carried the start and end |
| 5 | 69 | 81 | `fx_recipe` and the audit used; effects almost all white |
| 6 | 65 | 77 | colours separated; a flat fog floor, flat cones, a blank white frame |
| 7 | 66 | 76 | lit face and designed shapes; a star across the face, ribbons as slabs |
| 8 | 60 | 71 | no close shot at all: the medium-close rule followed to the letter |
| 9 | 67 | 80 | face first, head and arms at the peak; a near-lens wedge, a flat peak star |
| 10 | 60 | 74 | ribbons crossed the lens; ended on a wider shot after the name |
| 12 | 61 | 78 | the peak tunnel; a black frame on a sky change, a dead shot after the burst |
| 13 | 76 | 72 | first build over the artist's cut (which a recording of a live game marks down for its HUD) |
| 14 | 73 | 72 | a ghosted title on the cut, a burst from behind, bursts all one size |
| 15 | 70 | 68 | black frames without the hero, the camera in the hair, a slack stretch before the burst |
| 16 | 74 | 71 | the peak seen from above, soles, the title over the hair, the landing 0.8 s after the flash |

**A strike cutscene (7.2 s).** A flashy skill cutscene (a charged punch, 7.2 s) built from nine element modules on one clock. Evidence: a demo built in Studio 0.747 and 0.748 Play on R15 dummies over a grey tiled floor, 3-7 capture rounds per element; the owner judged the cutscene well made, camera moves and effects good (2026-11-18); ported to `scripts/` with the code unchanged apart from module names, an opt-in capture marker and `cine_stage.buildRigs`, and the port captured again in Studio 0.748 Play (2026-11-18: every element and the cutscene with no Output errors or warnings, the same flash log and live counts as the demo, the 3d effects run once on the merged clock). Target ranges ("clips") were read frame by frame from four public showcase clips at 30-60 fps (2026-11-17): a lead from four samples, not a norm. Our values were chosen by eye. No real phone, no published game, no frame-cost measurement.

**Anatomy** (ours in 60 fps frames in brackets; clip frame counts are at each clip's own rate, 30 or 60 fps):

| Beat | Time s | Ours | Clips |
|---|---|---|---|
| Build-up | 0-2.62 | low wide dolly 1.05 [63], then 3 close-ups of 30-33 f: fist, target face from below, over the shoulder; charge ball and crackle grow on the fist; letterbox and vignette in | 2-4 close-ups of 10-36 f |
| Dark beat | 2.62-3.12 | 0.5 [30]: world near black, silhouettes, only the energy glows; a glint grows on the fist over the last 7 f | 0.25-0.7 s |
| Impact block | 3.12-3.33 | 0.21 [13], 4 states of 3-4 f; the strike pose snaps in inside it (the move is never shown); the sphere bursts | 3-5 states, 0.15-0.25 s |
| Peak | 3.33-4.00 | 6 shots of 4-8 f, 8 cuts in 0.88 s (9.1 per s), 8 layers at 3.4 s, world kept dark | shots 1-8 f, 6-9 cuts per s, 5-6 layers |
| Hold | 4.00-6.60 | 2.6 [156]: one low wide, pull-out 18 f, finish pose, debris and dust; sphere pops at 4.64 into smoke and a second, smaller burst; lettering gone by 5.4 | 92-168 f, 1-3 layers |
| Hand-back | 6.60-7.20 | 0.6 ease to a view behind the player, letterbox out | - |

Peak position: block start at 43 % of 7.2 s, burst frames at 46-56 % (clips 30-75 %). Whole scene 12 cuts (1.7 per s; clips 0.5-3.2). One hue (electric cyan, `cine_stage` `HUE`) on a near-grey stage; clips used 1-2 hues on stages of saturation 0.05-0.10.

**Impact frame states** (`impact_frames.luau`; L is the screen value `flash_safety` counts):

| State | Built with | L |
|---|---|---|
| White / black | `ColorCorrectionEffect` under the Camera, `Brightness` +1 / -1 | 1 / 0.03 |
| Colour field, flat silhouettes | Neon plane 0.6 studs in front of the camera, re-placed every frame; `Highlight` per character, `DepthMode` AlwaysOnTop, fill only (cyan field + black figures, blue field + white figures) | 0.85 x field + 0.15 x figures |
| Invert | CC `Contrast` -2, `Saturation` -1, `Brightness` -0.15 | 0.45 |
| World desaturated, one hue kept | CC `Saturation` -1, `Contrast` 3; the kept subject's Highlight keeps its fill hue | 0.6 |
| Dark beat | `Lighting.Brightness` 0, ambients and fog to near black, `ExposureCompensation` -1.2 (fade-in 0.08 s); navy Highlights, Occluded; Neon, beams and additive particles keep glowing | 0.08 |
| White-out | CC `Brightness` +1 for 0.1 s, out-cubic decay over 0.17 s (10 f) | 1 |

The cutscene block: white 0.05, cyan field 0.05, invert 0.05, blue field 0.06 s; it hands over to a planned peak dim (the dark beat with no fade and no silhouettes, 3.33-4.00) so the peak cuts stay at one level. Failed: invert with a cyan tint read as a flat light-blue card; `Saturation` -1 alone turned the cyan Neon pink-white; `Brightness` +1 with a tint gave a flat field but tinted the figures too; a field plane 15 studs ahead was cut by the floor. Weakest: silhouettes are the blocky rig outline with no inner lines; the invert of a grey stage is mostly grey.

**Elements:**

| Element | Built with | Numbers | Failed, then | Weakest |
|---|---|---|---|---|
| Overlays | one ScreenGui `CineScreen` (`IgnoreGuiInset`, `ScreenInsets` None, `ZIndexBehavior` Sibling): letterbox Frames, 4 edge `UIGradient`s, speed lines = thin Frames rotated toward a focus with a transparency taper | bars 11 % of the height, in 0.25 s, out 0.3 s; 56 lines for 16 f, re-shaped every 1.5 f, clear radius 0.3 of the height, 1.5-6 px at 360 px high | white lines lost on the light floor: navy 1.5 px edge | uniform straight tapers |
| Lightning | midpoint-displaced polyline (depth 4-5, 1-3 branches at 25-45 deg); 3 untextured camera-facing Beams per segment: core (LE 1, `Brightness` 6), body 2.6x, halo 8x at 0.62 | bolt 0.1-0.12 s + restrike after 0.04 s; re-shaped every 1.5 f; ground strikes from 40-48 studs up with flash, 18 sparks, light; crackle bolts 2-6 f on the fist | pooled bolts hidden by an older timer: owner token | thin and pale on a light floor |
| Energy sphere | Neon core and body balls, 2 ForceField shells, 3 inner arcs, rim of 28 points plus 7 spikes in Beams, navy halo particle behind, light | charge 2.07 s at r 0.5 on the fist; burst to R 5.5 in 0.22 s (out-quart); hold 1.3 s; blink on 2 f, off 2 f; 16 smoke puffs | core 0.45r washed close shots white: 0.3r after the burst | rim reads beaded |
| Ground burst | flat ring + navy dark ring + upright wall (beam ribbons of 20); 9 slabs; 18 debris parts moved by the clock (gravity 120, bounce); dust particles; light | ring radius 1 to 13 in 0.32 s; debris 0.45-3 studs, life 70-120 f, shrink in the last 0.35 s; dust 30-70 f, 2.5 to 7 studs, `LightInfluence` 0; floor `Material` and `Color` by raycast | box pile and black dust ball: smaller pieces, lighter dust | plain boxes, darker than the floor |
| Ink shapes | triangles of two Neon WedgeParts each, laid in screen units on a camera-facing plane, re-laid every frame | 2-5 f; spikes behind the figures, smears and white shards in front; under about 35 % of the frame | shards behind were cut by the floor | straight edges |
| Lettering | TextLabel (`Bangers`, `TextScaled`), `UIStroke` 7 % of the height, white-cyan `UIGradient`, navy drop copy, `UIScale` pop | 0.14-0.23 of the screen height, tilt -12 / +9 deg; pop 1.25 to 1 in 2 f; jitter 0.4 % and 0.6 deg every frame; fade in 2 f, out 3 f; hold 1.6-2.06 s | opaque first frame; 1.6 deg jitter read as wobble | no inner white edge |
| Poses | `Motor6D.Transform` per frame from key poses (`snap`, `out`, `inout`), re-applied on PreSimulation | holds of 18-140 f; strike snaps in inside the block; knock-back 0.35 s | no posing on AnimationConstraint joints (facts) | rigid, no follow-through |

**Camera** (`cine_camera.luau`). One row per shot: `{ t, len, subject, from = { offset, look }, to, fov, roll, move = { t0, t1, ease }, shake = { amp, roll, len, step } }`, offsets in the subject's space; `cine_camera.anchor(part, root)` follows a head or fist without turning with it. Hard cuts only. It sets `Camera.Focus` to the shot's subject on every frame (a Scriptable camera does not move Focus by itself, and the engine draws local lights by their distance to it); a camera of your own must do the same.

| Framing | Used | FOV |
|---|---|---|
| Low wide | camera about 0.6 studs over the floor, looking up | 50-62 |
| ECU face or fist | 2-3 studs from the part, often from below | 40-42 |
| Over the shoulder, medium side, reverse wide | 5-29 studs from the hero's root | 48-55 |

- Roll (dutch) -20 to +25 deg per shot, a new sign on most cuts (clips 8-25, up to about 30). Push-ins 12 and 10 f, pull-out 18 f (clips 4-18 f).
- Shake: rotation only, trauma squared over the shot, a new uniform random pose every 0.05 s (0.033 in the hold); peak shots 2.5-3 deg plus 10-12 deg roll, hold 1.2 deg plus 3 deg roll (clips: 5-10 % of the frame, roll swings every 2-4 f). Smooth noise used a third of its range (facts). Gameplay shakes keep section 3b.
- `CameraType` Scriptable and the `CFrame` are written every frame. Hand-back: 0.6 s ease to 12 studs behind the player's root, then `CameraType`, `CameraSubject` and `FieldOfView` restored from the values saved at the start.
- Phones: `GuiService.TouchControlsEnabled` false while it plays, restored at the end (the thumbstick and jump button sat over every shot). Skip, death exit and movement lock: `roblox-cinematics` sections 3a and 5.

**Safety** (`flash_safety.luau`). At most 3 screen-wide flashes in any second (WCAG 2.3.1, section 3b), counted and enforced in code: each screen-wide state asks with its L; a change of 0.2 or more is a transition, two opposite transitions are one flash (the way up from one flash to the next counts too, so of a quick row of `ScreenOverlays.flash` two show in a second); a state that would be the 4th in any 1.0 s of clock time is refused (the previous one stays), a block drops states from its end until it fits, and a block, dark beat or white-out that does not fit at all is left out. Leave a gap between screen-wide effects: each end counts as the return to the scene, so effects that overlap can pass the cap. Counted: the states of the impact table and the end of the peak dim. Not counted: local glows, lettering, ink under about 35 % of the frame, hard cuts (so the peak stays dark across its cuts). Logged by the cutscene: flashes at 3.12, 3.17 and 4.00 s, max 3 per second. With `GuiService.ReducedMotionEnabled`: every block, dark beat and white-out becomes one soft dim, counted too (CC `Brightness` -0.25 in 0.08 s, back in about 0.3 s), no shake, no lettering jitter, speed lines drawn once. Gameplay flashes have the same limit: at most 3 in any second (section 3b). The count lives on the clock: `ScreenOverlays.flash` called without `opts.clock` counts only itself, so a game that flashes from several places keeps one counter of its own.

**Measured while building** (Studio 0.747 Play, 2026-11-18):

| Fact | Consequence |
|---|---|
| CC under the Camera recolours parts, particles, Neon, beams and BillboardGuis, not ScreenGuis and not Highlight fills | silhouettes and kept hues use Highlights; overlays and lettering stay black and white through every state |
| A Highlight with AlwaysOnTop draws through a part in front of the camera | field = Neon plane + Highlights |
| CC `Brightness` +1 / -1 gives pure white / black; `Contrast` -2 inverts (cyan to red-orange) | white, black and invert states |
| `Saturation` -1 turned cyan Neon pink-white; with `Contrast` 3 the world goes hard black and white and Highlights keep their hue | the one-hue-kept state |
| `Brightness` +1 with a cyan `TintColor` gives a flat field with no silhouettes | not used for fields |
| A Neon plane 15 studs ahead was cut by the floor in a low shot; 0.6 studs ahead covers the frame | plane at 0.6 |
| A dense Atmosphere fades distance to the sky's colour; legacy fog works only with no Atmosphere; `EnvironmentDiffuseScale` 0 removed the sky's blue tint on figures | grey stage: walls, ceiling and fog |
| Floor grout under 0.5 studs vanished 30-60 studs away in low wides | 0.5-stud grout |
| `CreateHumanoidModelFromDescription` rigs use AnimationConstraint joints: on our dummies `Transform` writes did nothing and `C0` errored (read only). On another such rig with a track playing, an offset written in `PreSimulation` did show (`roblox-character-motion` section 1) | `cine_stage.buildRigs` swaps them for Motor6Ds |
| A new ScreenGui's `ZIndexBehavior` is Global: a later layer drew over the letterbox | Sibling |
| `execute_luau` resets a changed camera to Custom | drive the camera every frame |
| Smooth `math.noise` at 0.05 s steps stayed within about +-0.3 of its range | stepped uniform random shake |
| Debris lit only by `Ambient` 110 went near black next to the same-coloured floor | Ambient 135, OutdoorAmbient 148 |
| Peak live counts: 10 emitters, 399 beams (most hidden pool beams), 5 lights, 152 parts, 4 Highlights, 68 GuiObjects | the phone risk is the beam pools |

**Verify.** `fx_capture.run(tag, play, times, { hold = 1.8, scale = 0.25, marker = true })` slows the clock to 0.25x and stops on each beat; a background capture of the Studio window saves a frame when the bottom-left marker shows the beat's index. Capture each shot boundary, the block and the peak as consecutive 60 fps frames (0.017 s apart), and the hold every 0.3-0.5 s, from the real cutscene camera, never a free camera; start every play from your own call. Check: each close-up shows its subject (not a shoulder, a body or the sphere from inside); the dark beat reads as silhouettes plus glow; every block state is full-screen; 5 or more layers at the peak; the hold has moving debris or dust to its end; the `CUTSCENE|flashes=...` line says max 3; camera, FOV and touch controls are back after the end; then one run in the Device Simulator (Galaxy A06, viewport 705 x 338): letterbox full width, lettering readable, no touch controls over a shot.

**Known limits.** Code poses are rigid (no follow-through or smear pose); debris are plain boxes; the sphere rim is beaded; ink edges are straight; silhouettes are the rig outline; R15 dummies limit every close-up (a face close-up reads as a dark block). 399 beams at the peak with no real-phone measurement. Elements and facts: Studio 0.747; cutscene and phone pass: 0.748; nothing checked in a published game or with several players. Uploaded art would raise it: drawn full-screen impact frames as ImageLabels, a spiky-ring texture or flipbook for the rim, a sphere mesh with scrolling noise, a bolt flipbook, 4-6 low-poly rock meshes and a crater decal, a dust flipbook, brush-stroke ink images, per-word lettering images with an inner edge, and keyframed attack and hit-reaction animations (`roblox-character-motion`).
