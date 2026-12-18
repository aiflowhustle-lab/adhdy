# Mei "All quests done": beat-by-beat spec (v2, matched to the app)

Video: `Mei-all-quests-done.mp4` (H.264, 1206 x 2622, 60 fps, 189 frames, 3.15 s, silent). Mei in white.

Plays once a day on your real "Mei picked this one!" screen, right after Quest done has landed the third paw (start this at Quest done's 1.00 s). The screen's title, buttons and sparkles step aside and the big peeking Mei sinks out of view, so the moment has room; both come back at the end. All positions are in points on the 402 x 874 stage (video = points x 3). Rotation is in degrees, positive = counter-clockwise. "k" is progress 0 to 1 through a beat; d = time since a beat's start. Every piece is a function of time only.

## Haptics (medium impact, intensity 1.0)

| Time (s) | Moment |
|---|---|
| 1.06 | The three paws hop together into the badge |
| 1.48 | Mei catches the badge |

Only two, on purpose: Day done is the big one, this stays calmer.

## Tap to skip

A tap at any time jumps to the fade-back beat (below) with a 0.25 s duration from the current state, sets the pill's paws straight to gold, and brings the screen (title, buttons, sparkles, peeking Mei) back over the same 0.25 s.

## Stage at t = 0

The "Mei picked this one!" screen as Quest done leaves it (see the Quest done spec for every piece): background with the two beams, X at (32.7, 79.2), the blue pill at (201, 79.2) with all three paws gold at (230, 79.6), (248, 79.6), (266, 79.6), 12.6 pt each, the title, "I did it!" and "Save for later", the sparkles and the peeking Mei. The quest card is already gone (it became the stamp).

## The screen steps aside and comes back

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 0.00–0.30 | Title, both buttons, sparkles (as one group) | opacity 1 | 0 | – | ease-in-out cubic |
| 0.00–0.32 | Peeking Mei sinks | y +0 | y +160 pt (fully below the screen) | – | ease-in cubic |
| 2.80–3.15 | Peeking Mei rises back | y +160 pt | y +0 | – | ease-out cubic |
| 2.86–3.15 | Title, buttons, sparkles | opacity 0 | 1 | – | ease-in-out cubic |

The X, the pill and the background never move.

## Beats

### The three paws (i = 0, 1, 2; each starts at t0 = 0.08 + 0.07 i, so 0.08 / 0.15 / 0.22)

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| t0 – t0+0.14 | Paw lifts off the pill | its pill spot | 10 pt higher | size 12.6 → 17.6 pt | ease-out cubic |
| t0+0.06 – t0+0.22 | Empty slot shows in the pill | opacity 0 | 42 % | white paw | ease-in-out cubic |
| t0+0.12 – t0+0.62 | Paw floats down to the middle | lifted spot | row (155, 372) / (201, 372) / (247, 372) | size 17.6 → 34 pt; sideways drift x += (16 + 10 i) sin(πk) x (−1, −0.4, +0.8)[i]; rotation 7 sin(πk), sign + for paws 0 and 2, − for paw 1 | ease-in-out sine |
| t0+0.62 – 0.80 | Gentle bob in the row | – | – | y += 2 sin(2π·1.1 d) | sine |
| 0.80–1.06 | Paws hop together | row spots | (201, 372) | up arc 20 pt (middle paw 14 pt) x sin(πk); size 34 → 26.5 pt; rotation → 0 | ease-in-out cubic (x), sin(πk) (arc) |
| 1.04–1.10 | Paws fade into the badge | opacity 1 | 0 | – | linear |

### Badge

Badge = 60 pt white disc, #7B93F5 inner disc 52 pt (light app blue, the top of your "I did it!" gradient) (4 pt white edge), gold paw 31 pt (your app's four-toe paw) in the middle (0.5 pt below centre); soft shadow #2A3A8C 25 %, blur 3.3, y +2.7. No outline.

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 1.04–1.40 | Badge pops in | (201, 372), scale 0.62 | scale 1.0 | small overshoot | spring 2.6 Hz, damping 8: 1 − e^(−8d)(cos ωd + (8/ω) sin ωd), ω = 2π·2.6 |
| 1.06–1.22 | Badge rises a little | y 372 | y 366 | – | ease-in-out sine |
| 1.22–1.48 | Badge hops to Mei's raised paw | (201, 366) | (139.6, 546.1) | arc 34 pt up x sin(πk); scale → 0.72 (43 pt); rotation 0 → −16° | ease-in-out cubic |
| 1.48–2.62 | Badge held | rides the paw: ArmLUp art point (52, 226) through the arm's and Mei's transforms (about (140–155, 539–546)) | – | rotation = −14° + Mei's tilt + 0.35 x arm rotation | follows the paw |
| 2.62–2.92 | Fades with Mei | – | – | see fade-back | – |

The badge is drawn between Mei's body and her left arm, so the paw grips its lower edge.

### Mei (only her own HomeRig parts, moved, turned, scaled, swapped)

Rig scale 1.05 art px per video px = 0.35 pt per art px. Feet point in the art is (209, 512); feet rest at (190, 650).

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 0.00–0.30 | Waiting off screen (while the screen steps aside) | feet x −110 | – | – | – |
| 0.30–0.60 | Hop 1 in from the left | feet x −110, y 650 | x 68.3 | arc 21.3 pt x sin(πk); in the air height +5 %, width −2.5 % (x sin πk) | ease-in-out sine (x) |
| 0.60 | Landing squash | – | – | height −7 % x w, width +4.2 % x w; w = 1.6 e^(−8d) sin(2π·2.8d) | damped wobble |
| 0.62–0.92 | Hop 2 | x 68.3 | x 190 | arc 15.3 pt; same stretch | ease-in-out cubic (x) |
| 0.92 | Landing squash | – | – | height −6 % x w, width +3.6 % x w | damped wobble |
| 0.92 on | Left arm settles at the hip | ArmLHip | – | 6° x w (2.4 Hz, damping 6) | damped |
| 0.86–0.94 | Blink | EyesOpen | EyesClosed, back | part swap | instant |
| 0.76–1.08 | Watching the paws | EyesOpen + MouthSmall | – | – | – |
| 1.08–1.48 | Sees the badge | EyesSparkle + MouthW | – | part swap | instant |
| 1.12–1.44 | Left paw comes up to catch | swap ArmLHip → ArmLUp at 67.5° (same paw spot) | ArmLUp −6° | about pivot (160, 345) | ease-in-out cubic |
| 1.48 | Catch | – | – | arm +12° x w dip (3.0 Hz, damping 8); body height −3.5 % x w, width +2.1 % x w | damped wobble |
| 1.48–2.10 | Happy face | EyesHappy + MouthOpen | – | part swap | instant |
| 1.56–1.86 | Holds it up | ArmLUp −6° | −14° | – | ease-in-out cubic |
| 1.58–2.22 | Little wiggle | 0° | ±4° about the feet | 4 sin(2π·2.5 d) x sin(πk); arm adds 3 sin(2π·2.5 d + 0.9) x sin(πk) | sine, eased in and out |
| 2.10 on | Mouth | MouthOpen | MouthW | part swap | instant |
| 1.90 on | Breathing | – | – | height ±1.0 %, width ∓0.5 %, 0.62 Hz (eased in over 0.4 s) | sine |
| all | Ears and tail follow late | – | – | ears ±10° from vertical speed sampled 0.07 s late plus 0.9 x the tilt change over 0.09 s; tail 12° from speed sampled 0.12 s late, 1.2 x tilt change over 0.15 s, swings back up to 8° while Mei travels right; idle ears ±1.5° and tail ±3.5° from 1.9 s | delayed copy of body motion |
| 0.92 on | Right arm (sunglasses) | Arm | – | −3° x w (2.2 Hz, damping 6) | damped |
| all | Shadow | HomeRigShadow on the floor at y 650 | – | shrinks to 75 % and fades to 60 % at the top of each hop | follows the arc |

### The line

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 1.72–1.98 | "Three quests. Nice work." fades in | opacity 0 | 1 | Nunito Black 24 pt, #2F3550, centred at x 201 | ease-in-out cubic |
| 1.72–2.06 | Line rises | centre y 704 | 694 | – | ease-out cubic |

### Fade back (starts 0.9 s after the line starts)

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 2.62–2.92 | Mei and the badge, as one group | opacity 1, scale 1 | opacity 0, scale 0.96 about the feet, 3.3 pt lower | group the layers first so the parts don't show through each other | ease-in-out cubic |
| 2.62–2.90 | Line | opacity 1 | 0 | – | ease-in-out cubic |
| 2.84–3.15 | Empty slots in the pill | opacity 42 % | 0 | – | ease-in-out cubic |
| 2.84 + 0.04 i, 0.22 s each | Gold paws come back to the pill | scale 0.6, opacity 0 | scale 1, opacity 1 (opacity over the first 0.12 s) | – | ease-out back (overshoot 1.8) |
| 2.80–3.15 | The screen comes back | – | – | see "The screen steps aside and comes back" | – |
| 3.15 | End | – | – | the screen as before, pill with three gold paws | – |

## Layers (back to front)

1. Background with beams, X
2. Peeking Mei, then title, buttons and sparkles
3. Pill, empty slots, gold paws in the pill
4. Mei group: HomeRigShadow, then Tail, EarL, EarR, BodyNoArm, eyes, mouth, Arm (sunglasses), then the held badge, then the left arm (ArmLHip / ArmLUp)
5. Floating paws
6. Badge before the catch
7. The line

## Mei rig (your parts, unchanged)

| Part | Pivot (art px) | Used |
|---|---|---|
| EarL / EarR | (140, 172) / (300, 176) | lag + idle sway |
| Tail | (352, 440) | lag + idle sway |
| ArmLHip | (150, 330) | 0–1.12 s |
| ArmLUp | (160, 345) | 1.12 s on (paw centre (90, 292), badge grip (52, 226)) |
| Arm (sunglasses) | (340, 345) | whole video |
| Eyes | – | Open → Closed (blink) → Open → Sparkle → Happy |
| Mouth | – | Small → W → Open → W |

## Per coat (white, black, orange, grey, pink)

- Only Mei's own parts change (the hopping Mei and the peeking Mei); the paws, badge, pill, card and line are the same for every coat (blues, white and gold don't clash with any of the five).
- White: the badge's white edge sits against Mei's white face; the soft blue shadow under the badge is what separates them, so keep it.
- Black and grey: the white edge reads strongly, nothing to change.
- Orange and pink: fine as is; the gold paw stays clearly different from an orange coat because it sits on the blue disc.
- If a coat's ArmLUp picture puts the paw in a different spot, re-measure the paw centre and the grip point (52, 226) for that coat; everything else follows.

## Pictures (in `parts/`)

badge.png (180 x 180 px, 60 pt, no shadow; add the shadow in code), paw-gold-float.png (34 pt), paw-gold.png and paw-empty.png (pill), line-three-quests.png (874 x 79 px, for reference; set it as live text in the app).

Source: `source/all_done.py` (`python3 all_done.py <out_dir>`), with `screen.py`, `common.py`, `ease.py`, `gfx.py`; needs the mei-pack27 parts in `source/art/` and Nunito.
