## 4a. HUD motion

How each HUD element moves, measured frame by frame on 60 fps captures of five live games and on 33 more UI clips (two sets of reads, 2026-11-05 and 2026-11-19). Times are in ms; easing names are `Enum.EasingStyle` and `Enum.EasingDirection` (Quad Out is style Quad, direction Out).

| Basis | Means |
|---|---|
| measured | read frame by frame on several clips or games |
| measured, one game | one live game, or a read of medium confidence |
| judgment | no clip shows it; set from the measured rows around it |
| not measured yet | no clip covered this case; a starting value. Capture your build at 60 fps and tune it |

Panels and the HUD that leaves for them: section 4. `Kit.count`, `Kit.fly`, `Kit.list` and `Kit.bob` keep their own numbers (the call table there: a 0.5 s count with a bump, at most 8 pieces at 0.4 s, rows 30-35 ms apart, a 2-3 px float); the rows here are for HUD code you write yourself. A stud-style game may keep its house pop, button squash and count-up (`roblox-ui-genre-studs` section 5, judgment); the rows here are what live games were measured doing.

**Rules for every element**

| Rule | Value | Basis |
|---|---|---|
| Entrances are fast | Routine UI 133-270 ms, Quad or Exponential Out. Over 400 ms only for a hero moment | measured |
| Exits are shorter | 0.35-0.6 of the entrance; a hard cut is fine for routine UI | measured |
| Overshoot only on pops | Back Out on pops: live games overshoot 1-5% of the element's size, Roblox's Back Out about 10% of the travel. None on toasts, fills, counters or closes | measured |
| Counts are short | 330-850 ms for any size of change, never over 1 s | measured |
| Flash | On for 1 frame, then a 330-530 ms decay, Quad or Exponential Out; at most 3 a second (`roblox-feel-audio-vfx` section 3b) | measured |
| Stagger | 50-83 ms between the items of a dense grid, 117-150 ms between cards; the whole group within 600 ms, at most 12 animated items | measured |
| Idle motion is tiny | A glow breathes +7% brightness over a 2.1 s period; a featured item moves under 1 px. No large bob, no spin on HUD icons | measured |
| Never tween | `TextSize`, the `Thickness` of a `UIStroke` on text, or the `Size` of text: scale a `UIScale` instead (`roblox-ui-typography` section 4) | docs |
| Reduced motion | With `GuiService.ReducedMotionEnabled`, scales and slides are instant or a Linear fade of 100 ms or less; no flashes, loops or shakes; counts take 300 ms or less | judgment (the setting: docs) |

**Counters (currency, power, any stat readout)**

| Event | Build to | Basis |
|---|---|---|
| Value goes up (reward, sell, claim) | Count from the old value to the new one in 650 ms Quart Out (fast start, short tail). Linear over 330-830 ms is the other measured form: Linear when the count is the show (a results screen), Quart or Cubic Out on the HUD | measured (HUD cash 650 ms Quart Out, a popup amount 850 ms Cubic Out, results rows Linear 330-830 ms) |
| Small pickup (a coin, +1) | No count: swap the number in the same frame. Never hold the readout until a flight lands (`roblox-feel-audio-vfx` section 3b) | measured |
| Bump on change | Most measured counters do not bump. Two games do, in two sizes: a small punch, `UIScale` 1.00 -> 1.05 and back in 65 ms in all; or a spring punch on the icon and the number together, +12% in one frame, then -8% at 50 ms, +2% at 120 ms, -3% at 200 ms and at rest by 270 ms, with a brightness flash of about +9% on the row that decays over the same 270 ms. Either only on a discrete arrival, never during a count | measured (no bump); measured, one game (each punch; the spring at 60 fps, high confidence) |
| Suffix change (K, M, B) | Switch the suffix during the count as the value crosses it, with no extra effect | measured |
| Digits | Equal-width digits, or right-aligned in a fixed box, so the number does not jitter while counting (fonts: `roblox-ui-typography` section 6) | measured |
| Timer digits | Swap once a second, no tween | measured, one game |

**Currency flying to the counter**

| Part | Build to | Basis |
|---|---|---|
| Burst | 9-12 icons leave the source in 150-180 ms, Exponential Out, scattered 40-90 px | measured, one game (12 bills in about 150 ms); judgment (the scatter) |
| Flight | Each icon flies to the counter's icon in 680 ms Quad In (slow start, fast arrival), over about 0.43 of the screen width. For other distances: clamp(250 + 0.6 x distance, 380, 700) ms, with the distance in px on a 1080 px tall screen | measured, one game (the flight); judgment (the formula) |
| Launch stagger | 15-50 ms between icons; the measured game launched one a frame, about 30 icons | measured, one game |
| Counter | Counts in parallel (counters above), not in step with the arrivals; the last icon lands about 1.1 s after the burst | measured, one game |
| Phones | At most 12 live icons, from one reused pool; no trail on low graphics quality | judgment |

**Numbers over the world (+N, damage, stat gain)**

| Event | Build to | Basis |
|---|---|---|
| Damage number | Appears at full size in 1 frame, holds 230 ms while drifting 8 px, then breaks up or fades over 310 ms Quad In. No slow float upward | measured, one game |
| Stat or multiplier text | Pops 0.80 -> 1.00 in 100 ms with no overshoot; each later change punches +5% and returns in 65 ms | measured, one game |
| High fire rate | Do not scale a number in on every hit; show it at full size | measured, one game |
| Combo or streak text | Wipes in over 230 ms Exponential Out and settles 1.15 -> 1.00 over 340 ms Back Out, all within 500 ms; holds about 3 s, with no bounce while it holds | measured, one game |

**Bars (HP, XP, level, progress)**

| Event | Build to | Basis |
|---|---|---|
| Stat or XP bar fills to its value | Linear, about 1.0-1.1 s per bar; several bars fill one after another, 1.2 s apart, the active row scaled to about 1.4x while it fills | measured, one game |
| Hold-to-confirm bar | Speeds up: 0 -> 100% over 2.3 s Quad In, then holds full for 280 ms before the result | measured |
| Timing or power marker | Appears in 100 ms; moves faster and faster (Quad In) | measured, one game |
| XP bar gains | The label number swaps in the same frame as the gain; the fill follows. Form A: Linear at a constant 1.5 bar widths a second (a gain of 38% of the bar takes 250 ms), and the bar's plate squashes wider and flatter, +1.3 to +2.6% in width and -4% in height, for about 200 ms on each gain. Form B: the fill eases out to its target over about 200 ms, no squash | measured, two games (60 fps, high confidence) |
| XP bar on a level up | Form A: the bar empties and the label changes to the new level in one frame; it does not wait for the fill to reach the end, and there is no flash. Form B: the label changes, the plate punches +3% in one frame and springs back (-4.5% at 50 ms, +1.4% at 130 ms, at rest by 270 ms), and the fill runs down from full to the new value over about 270 ms, easing out | measured, two games |
| Resource bar that empties (stamina) | The fill turns red while it recovers from empty and goes back to its normal colour when it is usable again; the bar hides while empty | measured, one game (read from frames, no curve fitted) |
| HP bar loses health | The front bar snaps to the new value in 1 frame; a lighter bar behind it waits 250 ms, then shrinks over 300 ms Quad Out (the late "ghost" bar of `roblox-feel-audio-vfx` section 3b) | not measured yet |

**Skill and action buttons**

| Event | Build to | Basis |
|---|---|---|
| Press | Three measured forms: no scale, a hard step to 0.67 of the brightness while held and an 83 ms white flash (+27%) on release; a squash, `UIScale` 1.00 -> 0.875 in 50 ms (decelerating), held about 33 ms, back to 1.00 in 50-67 ms with a +1% overshoot, about 150 ms in all; or nothing at all | measured (no scale, nothing); measured, one game (the squash, 60 fps, high confidence) |
| After a press that starts something | A 320 ms dark "pending" state, then the new state (disabled or cooling down) | measured, one game |
| Cooldown sweep | A dark overlay cleared clockwise from 12 o'clock at constant speed (Linear, so the time left reads true); whole seconds as a number while more than 1 s is left, ticking once a second with no tween. One game showed a segmented ring gauge that drains clockwise at a constant rate (not timed) | not measured yet |
| Ready again | `UIScale` 1.00 -> 1.10 -> 1.00 in 200 ms Back Out, plus a 1-frame flash with a 330 ms decay | not measured yet |
| Hover (desktop only) | Scale 1.02-1.15 in 100-170 ms, or +16% brightness in 110 ms with no scale; out in 60-160 ms. Touch has no hover: the press gives the feedback | measured |
| Selected slot ring | Jumps to the new slot and grows 0.93 -> 1.00 in 133 ms Quad Out; the old ring goes at once | measured, one game |

**Toasts, banners and prompts**

| Kind | Build to | Basis |
|---|---|---|
| Plain text toast (no plate) | Fades in over 400 ms, holds 2 s, fades out over 170 ms; no slide | measured, one game (low confidence) |
| Stat or level toast on a band | Slides in from the left edge in 358 ms Quart Out, no overshoot; holds over 2 s | measured, one game |
| Call-to-action popup from the top | Drops in over 200 ms, overshoots by 24% of its travel and comes back in 200 ms; stays until tapped. The only toast that overshoots | measured, one game |
| Win or result banner | Grows from 8% of its width to full in 400 ms Quad Out while rising 34 px | measured |
| Level-up banner | Unfolds in 600 ms Back Out (2.5% overshoot) after a 60 ms lead flash, or hard-pops in 70 ms with a 130 ms gold flash; its particles outlive it by about 1 s | measured (unfold); measured, one game (hard pop) |
| Subtitle or dialogue line | The box appears in 1 frame; the text fades in over 90 ms or types at 45-90 characters a second; out with a 100 ms Linear fade | measured, one game |
| Tooltip or hint card | The card appears in 1 frame and its text fades in over 80 ms, or the card drops 82 px in 500 ms Quad Out; it leaves with a hard cut | measured (appear, cut); measured, one game (drop) |
| Tutorial focus | The world dims to about 10% brightness in 400 ms Exponential Out, with a highlight on the target; back in 300 ms Quad Out | measured, one game |
| Quest tracker update | Hard swaps: a new objective replaces the old one in one frame at full size; the progress number and its bar follow the value with no tween; at completion the bar and the number vanish and a one-word praise line takes their place in the same frame, then holds until the next hint replaces it. A softer option: a 1-frame flash with a 330 ms decay on the completed row | measured, one game (50 ms steps); judgment (the flash) |

**Badges and idle attention**

| Event | Build to | Basis |
|---|---|---|
| Alert badge ("!" or a red dot) | Appears at full size in one frame, no scale-in. Of three badges seen, two stay still and one pulses: a continuous loop between 0.89 and 1.11 of its mean size (+25% from smallest to largest), about 600 ms each way with a short rest at both ends, a 1.23 s period, Sine InOut, on a `UIScale`. At most 2 badges pulsing at once. A wobble or a colour pulse also fits. Never tween the badge's `Size`; a pulse is continuous scaling, so a "!" drawn as text steps between font sizes (`roblox-ui-genre-studs` section 5): draw the mark as an image, or wobble or pulse colour | measured, one game (the pulse at 60 fps, high confidence; the appear); judgment (at most 2, wobble or colour) |
| Card or button glint | A diagonal highlight crosses in 330-500 ms, once every 4 s, on hero items only | measured |
| Glow breathing | +7% brightness, 1050 ms each way Sine InOut | measured |
| Sparkle | Lives 250 ms (brightest at 100 ms); a new one every 150-250 ms | measured, one game |

**The HUD as a whole**

| Event | Build to | Basis |
|---|---|---|
| HUD appears after loading or a cutscene | Every group in one frame after a 630 ms beat with no UI, or a 560 ms cross-fade | measured, two games |
| HUD leaves for a panel | Section 4 | |
| Phone budget | About 40 live tweens at once; pause loops while their group is hidden; at most 24 pooled particle images | judgment (working limits, not from Roblox docs) |

**UI particles: the native emitter**

`ParticleEmitter2D` emits 2D particles from any `GuiObject` and was released for live games on 2026-12-09 (staff update in DevForum t/4996850, read 2026-12-16); the docs page still carried the beta note on 2026-12-15. Both it and pooled ImageLabels under the budget above can ship. Its cost on a phone is not measured, and the rows below marked Studio 0.748 were measured in the beta.

| Point | Value | Basis |
|---|---|---|
| What it can replace | The burst and sparkle layers: ring and spray bursts, confetti, button sparkle, hit sparks, the particles a level-up banner leaves behind. The flight to the counter stays scripted: particles move by speed, acceleration and drag and cannot home on a target | judgment |
| Units | `Size` is a half size in offset px (32 draws 64 px across); `Speed` in px a second; `Acceleration` in px a second squared on the parent's X and Y; `EmissionOffset` and `EmissionSpread` are fractions of the parent's size | docs |
| Direction | Emits up by default; `EmissionAngle` in degrees adds to the parent's rotation; `SpreadAngle` 360 sends particles every way; `EmissionMode` Point (centre) or BoundingBox (the whole parent) | docs |
| Look | `Color`, `Transparency` and `Size` follow the particle's age; `Squash` stretches it; `Blend` 0 is normal, 1 additive; `Brightness` above 1 glows; `TimeScale` 0-1 slows or freezes; `Emit()` sends 16 (it drew nothing in our test: see Bursts below); flipbooks 2x2, 4x4, 8x8 or Custom at up to 30 frames a second; `FlipbookStartRandom` with a framerate of 0 gives each particle one random frame | docs |
| Layering | Particles draw above the parent's strokes and inset shadows; `ZIndex` orders only emitters on the same parent | docs |
| Known limits | Not clipped in a SurfaceGui or BillboardGui; styling (`StyleSheet`) does not apply; particles vanish at once when the parent is culled | docs (release notes) |
| Defaults of a new emitter | Enabled, `Rate` 20, `Lifetime` 5-10 s, `Speed` 64, `Size` 32, BoundingBox, the built-in sparkle texture: it streams until you turn it off, so set `Enabled` false for a burst-only emitter. Writes clamp `Blend` and `TimeScale` to 0-1, `Brightness` to 0 or more and the flipbook grid to 1-64 | measured (property reads, Studio 0.748, beta off) |
| Where it draws | In Edit and in Play, under a `GuiObject` in a ScreenGui, with no beta switch | measured (Studio 0.750, 2026-12-11) |
| Bursts | `Emit(n)` drew nothing: with `Rate` 0, 0.01 or set to 0 later, with and without a flipbook. A short `Rate` pulse works: set `Rate = n / 0.12`, set it back to 0 after 0.12 s, and about n particles come out (give or take a frame). For a burst-only emitter keep `Enabled` true and `Rate` 0 between bursts | measured (Studio 0.748, beta on, Play, 2026-11-20) |
| Spawn and direction | Particles start at a random point inside the parent (the default BoundingBox), so the size of the parent frame is the spawn area. `EmissionAngle` 0 sends them up and 90 to the right; `Acceleration` +Y pulls them down the screen; `Blend` 1 adds light | measured (same build) |
| Scale | A `UIScale` above the emitter scales particle size and travel alike. Build the effect at one design size (for example a 1280x720 stage), fit the stage to the screen with one `UIScale`, and it keeps its look on every screen | measured (same build) |
| Cost on a phone, clipping by `ClipsDescendants` or a `CanvasGroup` | Not measured yet. Before relying on it, compare live particle counts against a pooled-ImageLabel baseline in the Device Simulator | not measured yet |

The rows marked not measured yet (HP bar loss, cooldown sweep, ready pop) have no measured clip behind them: the captured games are simulators and show neither, so they need 60 fps captures of combat or RPG games. Build them from the starting values, capture your build at 60 fps and count frames against the rules above.
