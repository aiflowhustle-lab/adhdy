# Mei "Day done" celebration: beat-by-beat spec

Final video: `Mei-day-done.mp4` (H.264, 1206 x 2622, 60 fps, 210 frames, 3.50 s, silent).

All positions are in pixels on the 1206 x 2622 frame (divide by 3 for iOS points). Rotation is in degrees, positive = counter-clockwise. "World" positions are before the camera move; the camera adds a slow upward drift and a gentle zoom (last two rows of the table).

## Beats

| Time (s) | What moves | From | To | How big | Easing |
|---|---|---|---|---|---|
| 0.00–0.42 | 3 habit cards slide together into a pile | Their Home rows (tops y 1612 / 1853 / 2094, x 67–1140, 1073 x 175, radius 73) | One pile centred on the middle card, offsets −14 / −4 / +8 px | ~240 px travel each, staggered 0.04 s | ease-in-out cubic |
| 0.40–0.58 | Top card's icon, label and tick fade out | opacity 1 | 0 | – | ease-in-out cubic |
| 0.40–0.86 | Top card shrinks and morphs into the envelope | 1073 x 175, radius 73 | 231 x 157 (envelope at 0.77), radius 17 | rises in a 60 px arc to (462, 1408) | ease-in-out cubic |
| 0.40–0.75 | Lower two cards shrink and fade under it | scale 1, opacity 1 | scale 0.6, opacity 0 | – | ease-in-out cubic |
| 0.52–0.80 | Envelope black outline grows in | 0 px | 5.6 px (same as Mei's line) | – | ease-in-out cubic |
| 0.70–1.00 | Mailbox appears beside Mei (foot at 215, 1472) | scale 0.72, opacity 0 | scale 1.0 (part ×0.85), opacity 1 | small overshoot | spring (2.0 Hz, damping 6.5); fade 0.18 s |
| 0.80–0.98 | Envelope flap folds down | flap height ×−1 (pointing up) | ×1 (closed) | 110 px tall | ease-in-out cubic |
| 0.95–1.06 | Flap art fades into the soft fold line | flap opacity 1, line 0 | flap 0, line 0.20 | – | ease-in-out cubic |
| 0.90–1.04 | Mei crouches | height 100% | 94% | – | ease-in-out cubic |
| 0.92–1.44 | Mei looks down at the envelope | EyesOpen | EyesDown | part swap | instant |
| 1.04–1.26 | Mei hops forward | feet (690, 1420) | feet (655, 1446) | 46 px arc, stretch 5% | ease-in-out cubic |
| 1.26–1.40 | Landing squash | 100% | ~94% height, settles | – | damped wobble (2.6 Hz) |
| 1.16–1.30 | Left arm reaches to the envelope | ArmLHip | ArmLDown, rotate 0 → 44° | paw lands on envelope | ease-in-out cubic |
| 1.30 | Paw press: blue paw-print stamp appears where the paw touches | opacity 0, scale 1.18 | opacity 1, scale 1.0, rot −8° | stamp 69 px wide | fade 0.06 s; back-out |
| 1.30–1.50 | Envelope and Mei squash together | 100% | envelope −6%, Mei −4%, settle | – | damped wobble (3.2 / 3.0 Hz) |
| 1.44–1.56 | Mei lifts envelope with the left paw | arm 44° | arm −30° | envelope rides the paw, scale 0.77 → 0.60, rot 0 → 8° | ease-in-out cubic |
| 1.50–1.72 | Mei leans toward the mailbox | 0° | 7° | 2° wobble | ease-in-out sine |
| 1.56–1.68 | Arm swaps to ArmLUp and settles | 34.5° | 0° | paw stays on envelope | ease-out cubic |
| 1.66–1.86 | Envelope tossed in an arc to the slot | paw | 92 px above slot, rot 90° (on edge) | 70 px arc, scale → 0.52 | ease-in-out cubic |
| 1.86–1.98 | Envelope slides down into the slot | above slot | slot + 110 px (hidden below slot line) | clipped at slot | ease-in cubic |
| 1.66–1.90 | Arm drops back to hip | ArmLUp 22° → 67.5°, then swap to ArmLHip | hip | small wobble | ease-in-out cubic |
| 1.86–2.20 | Mei leans back upright | 7° | 0° | – | ease-in-out sine |
| 1.98 | Mailbox "receives" bump | 100% | 104% height, settles | – | damped wobble (3.2 Hz) |
| 1.98–2.40 | Flag flips up | −90° (lying flat) | 0° (up), overshoots ~7° | pivot at arm bottom | spring (2.0 Hz, damping 10) |
| 2.04–2.40 | 3 white sparkles at flag tip | scale 0, opacity 0 | scale 0.9 / 0.62 / 0.5, fade out | drift up 14 px, rotate 20° | back-out pop 0.18 s, staggered 0.07 s |
| 2.18–2.64 | Mei turns to the viewer | width 100%, height 100% | width −3.5%, height +1.2%, rises 6 px, then back | – | sin² (starts and ends at zero speed) |
| 2.30–2.62 | Happy face | EyesOpen + MouthW | EyesHappy + MouthOpen | part swap | instant |
| 2.36–2.78 | "Day done." appears above Mei | opacity 0, 26 px lower, scale 0.94 | opacity 1, final, scale 1.0 | Nunito Black 112 px, white, soft navy shadow | fade 0.30 s ease-in-out; rise ease-out cubic; scale spring (1.8 Hz) |
| 2.48–2.64 | Left paw comes up beside the cheek | ArmLHip, swap to ArmLUp at 67.5° (same paw spot) | ArmLUp −12° | – | ease-in-out cubic |
| 2.56–2.70 | Wink tilt: whole Mei tilts from the feet (top leans to screen right) | 0° | −6° | pivot = feet | ease-in-out cubic |
| 2.56–2.74 | Small hop with the tilt | feet on floor | up 12 px and back, then a 3% squash on landing | – | sine arc; damped wobble (3.0 Hz) |
| 2.56–2.86 | Ears and eyes lead the tilt | 0 px | 3.5 px ahead (toward the lean), then settle late 2.70–2.86 with a small overshoot | 3.5 px | ease-in-out sine; back-out (1.6) |
| 2.70–3.00 | Eyes swap | EyesHappy | EyesWink, then back to EyesHappy (mouth MouthW) | part swap | instant |
| 3.00–3.20 | Tilt back upright | −6° | 0° | – | ease-in-out cubic |
| 3.00–3.36 | Ears and eyes lead the return | 0 px | 3.5 px ahead the other way, settle late 3.20–3.36 | 3.5 px | ease-in-out sine; back-out (1.6) |
| 2.64–2.96 | Short wave (rides on the tilt) | ArmLUp −12° | ±12° waggle, 3.2 Hz (about one wave) | ~0.3 s | sine, eased in and out |
| 2.96–3.18 | Paw goes back down | ArmLUp −12° | 67.5°, swap to ArmLHip at 3.18 | small settle | ease-in-out cubic; damped wobble 5° |
| 2.60–3.50 | Mei breathes | – | height ±1.1%, width ∓0.6% | 0.62 Hz | sine |
| 2.60–3.50 | Idle ear and tail sway | – | ears ±1.5°, tail ±3.5° | 0.5 Hz | sine |
| all | Ears and tail follow the body late (except the wink tilt, where the ears lead; the tail still follows) | – | – | lag ≈ 0.06–0.10 s | delayed copy of body motion |
| 0.45–2.85 | Camera drifts up | 0 | 330 px | whole scene | ease-in-out sine |
| 0.70–2.90 | Camera zoom about (470, 1420) | 1.00 | 1.12 | whole scene (title is not zoomed) | ease-in-out sine |
| 3.18–3.50 | Hold and settle | – | – | breathing only | – |

## Layers (back to front)

1. Background gradient #86A2F8 (top) → #6C8CF5
2. Card shadows and cards
3. Floor shadows (Mei: HomeRigShadow; envelope and mailbox: soft ellipse)
4. Mailbox body
5. Mei back layer: Tail, EarL, EarR, BodyNoArm, eyes, mouth, Arm (right arm holding sunglasses)
6. Envelope (and stamp on it)
7. Mei front layer: left arm (ArmLHip / ArmLDown / ArmLUp)
8. Mailbox flag (in front so the overshoot never hides behind the box)
9. Sparkles
10. "Day done." title (after camera zoom)

## Mei rig (your parts, unchanged)

Mei is built only from the 510 x 540 `HomeRig*` parts, drawn at scale 1.25 (1.28 after the hop). Feet point in the art is (209, 512).

| Part | Pivot (art px) | Used |
|---|---|---|
| EarL / EarR | (140, 172) / (300, 176) | lag + idle sway |
| Tail | (352, 440) | lag + idle sway |
| ArmLHip | (150, 330) | 0–1.16 s, 1.90–2.48 s, 3.18 s on |
| ArmLDown | (152, 332) | 1.16–1.56 s (paw point 82, 382) |
| ArmLUp | (160, 345) | 1.56–1.90 s and the wave 2.48–3.18 s (paw point 90, 292) |
| Arm (right, sunglasses) | (340, 345) | whole video |
| Eyes | (255, 270) for the lead shift | Open → Down → Open → Happy → Wink → Happy |
| Mouth | – | Small → W → Open → W |

Note: Mei-standing.png has a slightly different right paw from the rig stack, so I used the rig stack everywhere.

## New pictures I drew (in `parts/`, transparent PNG, on-screen @3x size, outline 5.6 px #101010 to match Mei)

| File | Size (px) | Anchor / notes |
|---|---|---|
| envelope.png | 253 x 179 | closed envelope with soft fold line; shown at 100% on the floor (centre 462, 1408), 78% while held, 68% when posted |
| envelope-blank.png | 253 x 179 | same shape without fold lines (end of the card morph) |
| envelope-flap.png | 253 x 110 | flap triangle, hinge on top edge |
| paw-stamp.png | 112 x 112 | blue #3D5AD6 paw print; shown at 62–77% |
| mailbox.png | 231 x 369 | foot (106, 355); slot line from x 51 to 160 at y 99; flag pivot (205, 134) |
| mailbox-flag.png | 88 x 126 | drawn pointing up; pivot (20, 106) at arm bottom; rotate −90° for "down" |
| sparkle.png | 44 x 44 | white 4-point star |

## Your habit cards (in `parts/`, transparent PNG, 1073 x 175)

card-1-done.png, card-2-done.png, card-3-done.png are cut from your Home-today.png (scaled ×0.914 to the 1206 px frame, rounded corners radius 73). In your screenshot only "Drink a glass of water" was ticked, so for "Day done" I set the other two to the same done look: label muted to card 1's colour with the same strike line, the "+5 paw" reward removed, and card 1's green tick copied over the empty check circle. Their icon chips (pale yellow, mint) are your app's own art, so I kept them. Envelope, mailbox, stamp and sparkles still use only your listed colours.
