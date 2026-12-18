# Mei "Quest done": beat-by-beat spec (v2, matched to the app)

Videos:
- `Mei-quest-done.mp4`: H.264, 1206 x 2622, 60 fps, 60 frames, 1.00 s, silent. Shows the 2nd quest of the day (paw 1 already gold, the stamp lands on paw 2).
- `Mei-quest-done-all-gold.mp4`: 48 frames, 0.80 s. The "just for fun" case, all three paws already gold, so the stamp pops softly in place.

v2 plays on your real "Mei picked this one!" screen, rebuilt from your recording (wheel-spin.mp4): big white title, the card with "FROM YOUR HABITS", the lavender icon tile, the yellow "+5 paws" chip and the grey tick ring, the separate "I did it!" and "Save for later" buttons, the light beams, the sparkles and the big peeking Mei. The pill is your blue "Today's quests" pill with white text and white paws.

All positions are in points on the 402 x 874 stage (video = points x 3). Rotation is in degrees, positive = counter-clockwise. "k" is progress 0 to 1 through a beat. Every piece is a function of time only, so you can drive it from one `t`.

## Haptics (medium impact, intensity 1.0)

| Time (s) | Moment |
|---|---|
| 0.10 | Tick disc fills |
| 0.76 | Stamp lands, paw turns gold |
| (all-gold version) 0.10 and 0.58 | Tick fills; stamp's soft pop peaks |

## Stage and pieces at t = 0 (your app's screen; only the marked pieces move)

| Piece | Position (pt) | Size | Look | Moves? |
|---|---|---|---|---|
| Background | full stage | 402 x 874 | your gradient: #809DF8 (y 0) → #6E8DF5 (y 181) → #9EB4F9 (y 408) → #CCD8FB (y 544) → #ECF1FE (y 635) → white from y 726; two light beams: white 20 % over the polygons (0,195)(150,254)(64,603)(0,603) and (402,132)(240,603)(402,603), fading out over their last 70 pt | – |
| Close X | centre (32.7, 79.2) | 13.6 pt, stroke 1.9 | near-black | – |
| "Today's quests" pill | centre (201, 79.2), on the X's row | 167.4 x 28.6, radius 14.3 | #5571E3; text white Nunito ExtraBold 12.6 pt, left edge x 129.3 | bumps on landing |
| Pill paws 1 / 2 / 3 | centres (230, 79.6) / (248, 79.6) / (266, 79.6) | 12.6 pt box | empty = white at 42 %, done = gold #F5B82E | paw 2 turns gold |
| Title "Mei picked / this one!" | centred, baselines 143.4 and 191.5 | Nunito Black 39.7 pt | white, soft shadow #3A55C8 30 %, blur 4, y +1.5 | – |
| Quest card | centre (201, 305.4) | 309.4 x 103.5, radius 27.2 | white; shadow ellipse 284.6 x 60, #3A55C8 16 %, blur 8.7, centre y 343.1 | flips into the stamp |
| Icon tile | card (14.5, 30) top-left | 43.1 x 43.1, radius 12 | #EBE3FF, ring-check icon #483B7D 19.5 pt | with the card |
| "FROM YOUR HABITS" | card x 71.6, baseline 25 | Nunito ExtraBold 10.2 pt, tracking +0.45 | #475E73 | with the card |
| Quest sentence | card x 70.7, baseline 51.4 | Nunito Bold 17.6 pt | #0E0E12 ("Take my meds") | with the card |
| "+5 paws" chip | card (70.7, 62.2) top-left | 73 x 26.8, radius 13.4 | #FEF2C3, text #5A3C00 Nunito ExtraBold 12.75 pt | with the card |
| Tick ring | screen (326, 305.4) = card (279.7, 51.8) | radius 12.7, ring 1.6 | #DADBDE | fills |
| "I did it!" button | centre (201, 448.6) | 251.4 x 54.4, fully round | gradient #7B93F5 (top) → #3D5AD6 (bottom); white Nunito ExtraBold 17.4 pt; shadow #3A55C8 30 %, blur 3, y +4 | tap dip |
| "Save for later" button | centre (201, 516.5) | 251.4 x 50.4, fully round | white; #3550CF Nunito ExtraBold 16 pt; shadow 10 %, y +3 | – |
| Sparkles | (53.5, 250.5) 19 pt, (330.3, 375.6) 30 pt, (295, 387.8) 17 pt | – | white four-point stars | – |
| Peeking Mei | art (0, 0) at (45.2, 622.9), scale 0.6135 pt per art px | – | your parts: Tail, EarL, EarR, BodyNoArm, EyesOpen, MouthOpen (see note) | – |

## Beats

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 0.00–0.12 | "I did it!" button (the tap) | scale 1 | 0.96 and back to 1 | about its centre | sin(πk) |
| 0.00–0.12 | Tick disc fills | radius 0 | radius 12.7, #3D5AD6 | grows from the centre, over the grey ring | ease-out cubic |
| 0.06–0.20 | Check mark draws | length 0 | full | white, 3.0 pt, round caps; points (−0.42, 0.02), (−0.12, 0.32), (0.44, −0.28) x radius from the circle centre | ease-in-out cubic |
| 0.00–0.24 | Tick pops | scale 1 | 1.16 at 0.12, back to 1 | – | sin(πk) |
| 0.14–0.32 | Card shrinks | scale 1 | 0.42 | uniform | ease-in cubic |
| 0.14–0.46 | Card (then stamp) rises | y 305.4 | y 291.4 | – | ease-in-out sine |
| 0.18–0.32 | Card turns over (edge-on at 0.32) | width x1 | width x0 | scaleX = cos(90° x easeInCubic(k)) | ease-in cubic |
| 0.14–0.32 | Card shadow | 100 % | 30 % | follows the card's width and scale | linear |
| 0.32 | Swap | card | paw stamp | – | instant (edge-on, nothing visible) |
| 0.32–0.46 | Stamp turns face-on | width x0 | x1 | scaleX = sin(90° x easeOutCubic(k)); size 72 pt; rotation −10°; swells 1 → 1.06 → 1 | ease-out cubic |
| 0.46–0.76 | Stamp flies to paw 2 | (201, 291.4) | (248, 79.6) | quadratic Bézier, control point (326, 225.5): a short arc up and out to the right | ease-in-out cubic on the path |
| 0.46–0.76 | Stamp size | 72 pt | 12.6 pt (pill paw size) | rotation −10° → 0° | ease-in-out cubic (same k) |
| 0.46–0.76 | Stamp stretch along the flight | – | – | width x(1 − 0.06 sin πk), height x(1 + 0.08 sin πk) | – |
| 0.46–~0.70 | Stamp shadow | on | off once the stamp is under 26 pt | #2A3A8C 22 %, blur 4, y +3.3 | – |
| 0.76 | Landing | blue stamp | gold paw 2 | stamp removed, paw 2 swaps empty → gold | instant (one frame) |
| 0.76–1.00 | Paw 2 squash and bounce | – | settles | sx = 1 + 0.30 e^(−9d) cos(2π·3.2d), sy = 1 − 0.30 e^(−9d) cos(2π·3.2d), d = t − 0.76; pivot = paw's bottom edge (centre y + 5.3) | damped spring |
| 0.79–1.00 | Paw 2 hop | y 0 | settles | y offset = −4.5 e^(−7d) sin(2π·2.6d) pt | damped |
| 0.76–1.00 | Pill bump (pill and its paws) | scale 1 | settles | 1 + 0.035 e^(−9d) sin(2π·3.0d) | damped |
| 1.00 | End | – | – | everything at rest | – |

The card is gone at the end (it became the stamp). Whatever your app does next (closing this screen, or the next spin) can start from 0.76 on, so it never competes with the flight.

## "Just for fun" version (all three paws already gold), 0.80 s

0.00–0.46 is the same as above. No pill change at all.

| Time (s) | Piece | From | To | Scale / rotation / opacity | Easing |
|---|---|---|---|---|---|
| 0.46–0.58 | Stamp swells | scale 1 | 1.12 | rotation −10° → −4° | ease-out cubic |
| 0.58–0.76 | Stamp shrinks and fades | scale 1.12, opacity 1, y 291.4 | scale 0.69, opacity 0, y 281.4 | – | ease-in-out cubic |
| 0.76–0.80 | Hold | – | – | – | – |

## Layers (back to front)

1. Background with beams, sparkles, peeking Mei, X, title, "Save for later"
2. "I did it!" button
3. Pill, then its three paws
4. Card shadow, card (tile, label, sentence, chip, tick)
5. Stamp

## Pictures (in `parts/`, transparent PNG, @3x)

| File | Size (px) | Notes |
|---|---|---|
| background.png | 1206 x 2622 | the gradient with the two beams |
| pill-blank.png | 502 x 86 | blue pill with "Today's quests", no paws |
| paw-empty.png | 38 x 38 | white paw; draw at 42 % opacity in the pill |
| paw-gold.png | 38 x 38 | gold #F5B82E pill paw |
| paw-stamp-blue.png | 216 x 216 | #3D5AD6 stamp (72 pt) |
| quest-card.png | 928 x 310 | the card without the tick |
| tick-empty.png / tick-done.png | 112 x 112 | grey ring, and the filled tick (centre = image centre) |
| button-i-did-it.png | 832 x 241 | button with its shadow (button centre = image centre) |
| button-save-for-later.png | 820 x 217 | same |
| sparkle.png | 90 x 90 | 30 pt star; scale for the others |

The paw now uses your app's shape: a bell-shaped pad and four oval toes, the inner two higher. As fractions of the paw's box: pad = merged circles r 0.155 at (0.50, 0.57), r 0.145 at (0.36, 0.79) and (0.64, 0.79), r 0.17 at (0.50, 0.74); toes = ellipses 0.21 x 0.29 at (0.37, 0.21) and (0.63, 0.21), 0.20 x 0.25 at (0.145, 0.45) and (0.855, 0.45).

## Per coat

Nothing in Quest done animates Mei. The peeking Mei on this screen is your app's own layer, so it shows whichever coat the person picked, as it does today.

## Notes

- Your "Mei picked this one!" screen has no pill of its own, so I put your blue "Today's quests" pill on the X's row, centred, for the stamp to land in. If your app goes back to the spin screen instead, the target is the same pill at y 112.7, and only the flight's end point changes.
- The peeking Mei in your app rests two paws at the bottom edge; that pose isn't in the parts pack, so the video shows the body without them. In the app, keep your own peeking Mei; it doesn't move here.
- Source: `source/quest_done.py` (`python3 quest_done.py normal|fun <out_dir>`), screen pieces in `source/screen.py`, shared pieces in `source/common.py`.
