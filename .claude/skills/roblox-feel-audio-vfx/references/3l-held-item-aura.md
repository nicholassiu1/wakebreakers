## 3l. An aura on a held item (sword, staff, tool)

An effect that is always on while an item is held: at rest, through a slow sway and through fast swings, at dusk and against a bright sky. Read 3k first; this section is what 3k does not say about an effect that lives on a moving item.

Evidence (2026-11-24, Studio Play on a desktop, a lab stage: camera 16.5 studs away at a field of view of 40, the sword leaning, a dusk wall and a daylight sky, a loop of rest, sway and two swings of 70 degrees in 0.22 s; recordings cut into sheets of consecutive frames). A fire aura on a greatsword was built by hand over six builds. Two frost auras for a second sword were then built by a smaller model, one from stills of the fire, one from a design document written from the fire plus the fire's engine; the owner picked the document build as clearly the better one, while two blind judges reading frame sheets scored the stills build higher on quality (61 against 56 of 100) and the document build higher on "same game as the fire" (14 against 9 of 20). A glitter aura was built by a smaller model from this guide alone; two more were then built with this section and the kit pack, one for each of two targets from a reference clip (the first target again, and a second one). By our own reading of the recordings the pack builds are a clear step up from the guide-only one (crisp chips in place of round dots, the blade still readable, a blue body under the glitter); the owner then judged all of them as too far from the target, and our "step up" reading was wrong: no capture had been set beside the target at the target's own scale ("Read the target first" and "Check it" say what that hid). Their rows below are marked as rejected with their build; the piece in a row was not judged alone. The target was then rebuilt by hand three times on a stand-in of the right item, a thin dark wire: a dense spark cluster was rejected as "an electric sword", and pale vapor with very small points on it was called much better by the owner. The "Ingredients" table is from that build. The effects lane of a second game of ours reviewed stills of the earlier builds; its points are under "Limits". Nothing was measured on a phone.

**Ready parts.** The RoDesigner kit pack `fx` (`get_kit_pack`; without `pack` it lists the packs) has the engine that draws an aura from a theme table (`ItemAura`), three worked themes (a fire that flows off the blade, a glitter that rides it, and pale vapor with points in it on a thin item), the textures with their image ids, and the full rules with numbers (`docs/ITEM-AURA.md`). With the pack, a new aura is a new theme table, started from the nearer of the three themes. Without it, build to the rules below.

**Read the target first.** From a reference clip or the brief, write a table before any emitter: each piece (what it is, where on the item it sits, how big against the item's width), and what changes between two frames 1/30 s apart (which pieces are new, which drift, which hold). Parts that belong to the item's model (fins, rings, a glowing gem) are not the effect. The aura is that table, not "glow plus sparkles".

Read it large. Draw single frames at 3 times the clip's size or more and zoom again on the effect, frame by frame, and note for each piece: a soft or a hard edge; a point, a line or a sheet; how many frames it lasts. On sheets at 1.3 times the clip's size, pale vapor with small points on it and a cluster of sparks looked the same, and the build that followed was the wrong element (the "electric sword" above). Also build on the target's kind of item: the same pieces on a wide pale blade and on a thin dark wire read as two different effects.

**Structure** (seen on the fire):

- Two places, not one: the main mass on the upper half of the blade and a second, small, different effect at the guard's gem. Between them the blade is clean. An aura spread evenly from guard to tip hid the sword and had no focus (first build, rejected).
- Back to front: a soft underlay near the blade's width, the element's dark side as paint (low `LightEmission`), the body, a brightest middle that gets its white from clipping (3g), then the few pieces that leave (sparks, specks).
- The body is a pair: each piece once as paint (`LightEmission` 0.3-0.45) and once lit (0.8-1). The lit one glows at dusk; the paint one keeps colour and mass against a bright sky, where the lit one alone turned pale and thin. How little light the paint may carry depends on the sky: red held at 0.2; a cold colour has only value contrast with a blue sky and needed 0.08 and darker colours.
- Gaps are part of the look: rates were lowered until the background showed between pieces. At about twice those rates the fire was one solid shape.
- The item stays readable: the fire at rest is 1.3-1.6 blade widths thick. Wider, and the sword disappears inside it.

**Where pieces are born.** Unseen, non-colliding parts inside the item's model, sized from the blade (length, width, thickness measured once in the grip frame), one per zone: the upper blade (about 0.7 of the width, the upper half), a narrow core inside it, thin strips on the edges, the tip, a small box on the gem. One emitter per layer per zone. Read the gem's position from the model: on one sword it sat 0.31 studs below the blade's base, and an effect placed at the base floated on the blade.

**What rides the item and what stays in the world.**

| Piece | Setting | Seen |
|---|---|---|
| Mass that flows fast (flames, strands: 3.5-9 studs a second, alive 0.1-0.4 s) | in the world (`LockedToPart` off) | in a swing it stays behind and draws the arc; at rest it re-forms in under 0.3 s |
| Anything slow, or that belongs to the steel (a sheen, frost lines, glints, a slow vapour) | `LockedToPart` on, short lives | an unlocked mist stood in empty sky for about 0.7 s after a swing (the glitter build) |
| The few pieces that leave (sparks, specks) | in the world, with `Drag` | a short wake that is gone within about 0.35 s |

**Pieces that worked.**

| Need | Build | Source |
|---|---|---|
| A body that changes shape through its life | an eroding wisp flipbook played once over the life, laid along its velocity and stretched (`VelocityParallel`, `Squash` -0.5 to -0.9, no free rotation). Slow and turning freely the same wisp reads as a round puff | the fire; the first frost build |
| Flow lines | single thin tongues, one random cell each, along their velocity, `Squash` -0.7 to -1.1. A positive `Squash` made needles lying across the flow | the fire |
| The element's own pull | a world-space `Acceleration` (fire: up 12-20), so on a leaning blade the fire leans up off the steel. Without it the aura was a straight torch along the blade | the fire |
| A slow cold vapour | eroding wisps with little light of their own, born on the blade and sinking; the owner called it well expressed | first frost build, owner's verdict |
| A thin lit edge line | soft dots on an edge strip, `VelocityParallel` at almost no speed, `Squash` about -1.6, `Rotation` 0, size 0.14-0.3, life 0.2-0.3 s, many alive so they overlap into one line. With a random `Rotation` they read as stars | the glitter build, rejected with its build |
| A twinkle | size 0 at birth, full at about 20% of life, 0 at death, life 0.06-0.2 s, locked. On a soft dot at 0.1 studs they read up close as small round dots, not sharp points: use a crisp piece (a sheet of fine chips, one random cell) for glitter and keep the soft dot for light | the glitter build, rejected with its build |

**Ingredients: what to reach for, by what the target shows.** From the hand builds above (the fire, and the vapor on a wire 2.9 studs long seen from 9.5 studs; sizes in studs). Textures named in code style are in the kit pack `fx`; "the public spark" is the small four-point spark of 3d's texture table.

| The target shows | Reach for | Numbers that worked | The wrong pick, as seen |
|---|---|---|---|
| Pale smoke, steam or mist sitting on the item | a soft smoke sheet flipbook played once over the life (`dust_smoke`), lit: `LightEmission` 0.6-0.85, white to a tinted end colour, free rotation | 0.3-0.75 studs, life 0.28-0.5 s, about 11 a second per box, transparency 0.35 at its fullest; in the world, so a moving item leaves a little behind | a puff flipbook with a drawn outline: cartoon clouds. Twice the rate at transparency 0.15: one white mass like a flame |
| Grey smoke | the same sheet, grey, `LightEmission` 0.35 | 0.4-0.9 studs, life 0.6-0.9 s | |
| Soft streaks that rise or stream off one side | an eroding wisp flipbook (`dust_wisp`) thrown out of the item's side, along its velocity and stretched (`Squash` -0.3 to -0.7), with the element's world pull | 0.4-0.75 studs, life 0.18-0.3 s, 12 a second per box | thin tongue pieces: petals |
| Very small bright points, grainy, new each frame | the public spark so small that its arms are not read, as a twinkle, locked to the item | 0.15-0.17 studs at its fullest, life 0.07-0.18 s, about 170 alive on the wire | the same spark at 0.25-0.3 studs: an electric crackle. Soft dots: balls. Sliver chips: commas |
| A few bright glints | the public spark, larger and rare | 0.34-0.75 studs, life 0.14-0.24 s, 1.5-14 a second | many of them: a field of stars |
| Electricity | thin forked line pieces, one random cell each (`crackle`), any rotation | life 0.05-0.09 s, 0.3-0.4 studs; a few a second is "a little electricity", from about 80 a second per box the lines are the whole look | lines used to add density to a cluster: the element changes |
| A colour cast behind a pale body | the smoke sheet in the colour, behind (`ZOffset` -1), transparency 0.7 | 0.9-1.5 studs, 6 a second | a soft dot of any size from 0.13 to 0.5 studs: a ball or a balloon |
| A coloured fringe round a white body | points in the colour in a wider box, `LightEmission` about 0.35 | 0.24 studs, 110 a second per box | fully additive: white-lilac on a pale backdrop |
| Something that leaves the tip | the smoke sheet, a few a second, in the world, a longer life | life 0.5-0.8 s, speed 0.8-1.6 | |
| Flames, flow lines, sparks that fall | the fire's pieces: "Pieces that worked" above | | |

A cloud along an item is boxes of equal length, wider toward the tip and pushed to one side: an emitter's rate is per box, so an extra short box where the cloud should be widest made a ball there. On an item thinner than about a twelfth of its length, size the boxes from the cloud's width, not from the steel's.

**What was rejected** (the owner's verdicts on the frost builds; blade 0.76 studs wide, seen from 16.5 studs): a star-burst sprite and flat gem meshes beside the blade; soft glow dots of 0.5-1.6 studs on the blade (a large light); white dots of 0.13-0.24 studs falling beside it (snowballs); thin needles standing out of the blade's top. They are rows of the bar in 3k. From the glitter build (rejected with its build): an edge sheen dense enough to be a steady line (170 pieces a second per edge at `Brightness` 2) whitened the whole blade, so the item's own colour and shape were lost; keep a sheen to the edge's width and let the faces show.

**Limits** (from that review; numbers marked judgment are that lane's, not measured here). Work in single steps: a row per layer before code, then after every change six consecutive frames and one swing beside the target's sheet, the single worst difference written down, and only that changed. Check limits, not adjectives:

| Limit | How to check |
|---|---|
| Every life 0.35 s or less, the exceptions named and few | from the theme's data (the pack's `ItemAura.audit`) |
| No piece wider than the item allows (the fire: 1.5 blade widths); pieces alive in a stated range | the same |
| The item's own surface shows on at least half the blade | the blade's mean colour with the aura off and on. Three of the first four builds whitened the whole blade; treat it as a failed limit |
| One focus, three values: one bright place, a second small one at most, quiet between; white, a saturated body, a dark rim | a frame: white on no more than about 15% of the effect's pixels (judgment); density about 3 to 1 toward the focus |
| A piece is never seen alone | the swing frames: no lone dot left in empty air |
| The element is its own | its pull and body written down before a worked theme is opened: a frost aura with a torn body rising off the blade is the fire in another colour |

A game adds checks the lab stage does not have: bloom off or weak (the stage's bloom is far stronger than that second game's, and an aura tuned on it looks thinner there; points are tuned with bloom off); a pale floor in daylight seen from 30 to 45 degrees above (additive pieces vanish over snow and sand, only the paint layers carry the shape); the game's own play camera; the game's own swing effect (while it plays, lower the aura's world-space layers so one effect owns the arc: draft, not tried in a game); and a budget per screen instead of per item (twelve players' auras at once; a distance beyond which an item keeps two or three layers; no PointLight on other players' items).

**Sharp points.** A soft circle is a ball at any size. A glint needs a texture with a hard core and a steep falloff (optionally thin arms), shown briefly and rarely: that lane's blade uses a four-point star of up to 0.8 studs, alive 0.16-0.28 s, 0.8 to 3.2 a second along the whole blade. On a phone a 0.1-stud speck is 3 px and reads only by contrast and brevity (full size in the first fifth of its life, dead in 2-4 frames, a darker neighbourhood). Where the area around a point is already white, no point reads.

**Time.** No fixed period anywhere: every stream's rate breathes (x 0.7 to 1.0 by smooth noise, each layer on its own phase), a gust comes every 1.3-2.8 s for 0.3 s (body rates x 1.4-1.6), bursts of 3-7 sparks every 0.3-0.9 s, and the one PointLight flickers by noise. Anything that pulses on a beat reads as a heartbeat.

Working in Studio: a script's `Source` cannot be fetched from a Play client, so each round is stop Play, set the `Source` in Edit, start Play. A Studio window covered by another window rendered and recorded at 15 frames a second in our runs: bring it to the front before a recording that is read frame by frame.

**Check it** against the target at the target's own scale first: rotate and scale a capture so the item has the same length and angle as in the target frame, crop both alike and set them side by side, with a copy of yours shrunk to the clip's pixel size and blown up again (what a compressed clip keeps). Close captures were 4-6 times larger than the target and hid a density of about a quarter of it. Then **check it** on the stage above: at rest, in a close view of the upper blade and one of the guard, against the daylight sky, and through the sway and the swings; read sheets of consecutive frames next to the target's, and then watch it at real speed. A still can look wrong where the motion looks right, and the other way round.

**Cost** (one item, computed as rate x mean life, not profiled): the fire is 15 emitters and about 75 pieces alive; the glitter build 16 emitters and about 270; the vapor theme 27 emitters and about 264, of which about 170 are points. Other players' items run at a share of the rates (0.4 intended, not checked on a second client) and without the light. That is still over the cap for auras other players see (2 emitters and a trail per player, `roblox-fun-effects` section 5): on other players' items keep only the layers that fit it.
