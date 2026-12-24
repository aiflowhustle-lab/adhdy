# Mei "Good thing": beat-by-beat spec (v4, the garden with more depth and detail)

## The idea

The good thing becomes a paper flower. The card rolls up into a bud with the words on it, and the "Keep it" button shrinks into a seed that drops into the ground and grows the stem. Mei helps it bloom with a boop, leans in to smell it and sneezes, and then the camera pulls back on a whole garden of earlier good things that open one by one around the new flower.

Why it is stronger than the lanterns: the lanterns float away from Mei into the sky, but a flower stays planted right beside her, so the good thing is kept, not sent off. The whole story is about growing, which fits a habit app, and the card itself turns into the flower (button included), so it reads as one magic trick. The sneeze gives Mei a real comic beat.

Video: `Mei-good-thing-v4.mp4` (H.264, 1206 x 2622, 60 fps, 927 frames, 15.45 s, silent). White Mei, no clothes.

The video is one take: part 1 (0.00 to 2.60 s), the waiting loop played once (2.60 to 8.60 s), then part 3 from the second tap (L = 8.60 s in the video) to the finished screen (L + 6.45 = 15.05 s), then a 0.40 s hold.

All positions are in points on the 402 x 874 stage (video = points x 3). Rotation is in degrees, positive = counter-clockwise for Mei; for the flower, "lean" is positive to the right. "k" is progress 0 to 1 through a beat; d = time since a beat's start. Every piece is a pure function of time: nothing reads the frame before, nothing is simulated.

Easing names: `ease-in-out cubic` 4k³ / 1-(-2k+2)³/2; `ease-out cubic` 1-(1-k)³; `ease-in quad` k²; `ease-in-out sine` (1-cos πk)/2; `spring(f, z)` 1 - e^(-z d)(cos ωd + (z/ω) sin ωd), ω = 2πf; `wobble(f, z, a)` a e^(-z d) sin(2πf d); `bump(a, b)` sin(π k) over a..b (0 → 1 → 0).

## What v4 adds to v3

The story, Mei, every beat and all timings are exactly as in v3. v4 is an art pass for depth and detail:

1. **Paper you can feel.** The flower's paper carries a fine paper grain with a few long fibres (paper-grain-tile.png, multiplied at full strength once the petals are cut, so the start card stays clean white). Each petal gets three pairs of fine side veins (#B9C7F8, 0.7 pt) beside its main vein, a faint fold crease where the petals will open (v −0.42 + 2 pt, #D8DCEA at 35 %), and a soft white rim light just inside every cut edge (6 pt soft stroke under the navy edge).
2. **Rounder shading.** The cup darkens up to 10 % toward its silhouette and 12 % low near the calyx, with a cool bounce #DDE5FF from below; the inside of an open flower is 6 % deeper at the base of each petal. The heart gains a ring of twelve fine stamens on thin stalks.
3. **Leaves with life.** Each leaf has four pairs of side veins (navy 30 %), a soft shade toward its base and light toward its tip, and a light catching its edge.
4. **A real floor.** A soft lighter floor (#86A2F8, 50 % x evening, ellipse 500 x 80 pt at (205, 656)) under Mei and the flower from the first evening light. Three small paper grass tufts (grass-tufts.png) spring up round the stem's base with spring(2.4, 6.5) from 1.00 s, and stand at the base of every flower from before.
5. **Layered paper hills.** Each hill band is filled with a gradient (lighter at its top edge, deeper below), carries the paper grain at 50 %, has a #B4C5FB rim, small grass tufts cut into the edge of the near hills, and casts a soft navy shadow (20 %, blur 4 pt, 2.5 pt up) onto the layer behind it, like a paper diorama.
6. **Paper clouds.** Five long soft paper clouds sit far behind the hills (depths 12, 18 and 26), drifting slowly with parallax; they come and go with the evening, so the start and end screens are untouched (cloud.png).
7. **A foreground hill.** A soft blurred hill at depth 0.75 (#4A62CF) slides in at the bottom during the pull-back and frames the wide shot between Mei and the nearest flowers.
8. **More depth of field.** Flowers at depth 4 and beyond blur by 0.5 + 0.12 x (depth − 4) pt; near ones stay soft as in v3.
9. **Light that lands.** Every flower from before throws a small pool of warm light on its hill when it opens, and the horizon warms softly to cream (#FFF1DF at 30 %) while the wave passes (L+3.55–4.75), then fades as the camera comes back in.
10. **A gentle vignette.** Navy #1E2147 up to 16 % at the corners, only while it is evening (vignette.png), so the eye stays on Mei and the flower.

## Haptics (at most ten)

| Time | Kind | Moment |
|---|---|---|
| 0.00 | light | "Keep it" is pressed |
| 0.78 | soft | the seed lands in the ground |
| 1.20 | soft | the bud settles onto its stem |
| 1.72 | medium | Mei lands beside the flower |
| L+0.22 | medium | the boop |
| L+0.58 | medium (intensity 1.0) | the flower blooms |
| L+1.97 | rigid, short | the sneeze |
| L+3.64 | soft | the wave of opening flowers reaches the first flower |
| L+3.90 | soft | the wave reaches the far edge of the garden |
| L+6.45 | light | today's card settles on the finished screen |

Nothing for the pill or the loop: the loop repeats and should stay quiet. The leaf pat in the loop has no haptic.

## Tap to skip

A tap at any moment (part 1, the loop or part 3) ends it in 0.3 s:

- Everything on the animation layer (card or flower, seed, Mei, heart, garden, hills, glow, floor light, the line) fades to 0 and scales to 0.97 about its own centre over 0.30 s, ease-in-out cubic.
- At the same time the finished screen comes in over 0.30 s: background to the day blue, X and title (opacity 0 → 1, y −8 → 0), the small Mei at the top (opacity 0 → 1), the pill "I'm keeping this one safe." (opacity, scale 0.94 → 1), today's card (y +24 → 0, opacity), the Before list (y +32 → 0, opacity).
- The small flowers appear straight in their end-screen places (table "Finished screen") with opacity 0 → 1 and scale y 0.6 → 1 from their base, today's flower first and the others 0.03 s apart.
- If the skip comes before the bloom, today's flower still ends open on the finished screen. One light haptic at the end.

## Stage at t = 0 (= Screen-start.png)

- Background: the screen's day blue, top (107, 140, 245) to bottom (100, 128, 242).
- X at centre (40.0, 92.0), title "Good things" centred at (201, 93), small Mei (feet (186.6, 280.4), scale 0.3148 pt per art px), the pill "Big or tiny. A warm drink counts." centred at (201, 309).
- White card: x 18 → 384, y 342 → 546, corner 32, no shadow, centre (201, 444).
- On the card: "One good thing today?" (Nunito, #2C3D88), the field (x 39.3 → 362.3, y 404.3 → 460.0, corner 18, #E8EDFE), the words, the "Keep it" button (x 39.3 → 362.3, y 472.7 → 525.7, pill, #4F6FE8, white Nunito label).
- The words: Caveat Bold 28 pt, #2F3550, left edge x 52.5, baseline y 441.0.

## Part 1: card to bud, button to seed (0.00 to 2.60 s)

### The screen slips away (0.00 to 0.40)

- X: y −10, opacity 1 → 0 over 0.04–0.34 / 0.04–0.30, ease-in-out cubic. Title the same at 0.06–0.36.
- Small Mei: y −14, scale 1 → 0.95 about (201, 280), opacity 1 → 0, 0.08–0.40.
- Pill: y −8, opacity 1 → 0, 0.10–0.40.
- The question on the card: y −6, opacity 1 → 0, 0.05–0.32.
- The sky turns to evening over 0.00–0.90 s (see "Sky").

### The button becomes a seed (0.00 to 0.95)

- 0.00–0.22: the button squashes under the finger: scale y 1 − 0.06·bump, x 1 + 0.018·bump, about its centre (201, 499.2).
- 0.10–0.22: the label "Keep it" fades out and shrinks to 0.7.
- 0.12–0.42: the pill pulls itself in toward its centre: width 323 → 14 pt (ease-in-out cubic), height 53 → 14 pt (0.20–0.42), centre y 499.2 → 495.2. From halfway it gets a 2 pt navy (#1E2147) outline (opacity 0 → 1). It moves with the card while the card lifts (it is drawn in the card's own space).
- 0.42: it is now the seed: a 7 pt radius circle, #4F6FE8, 2 pt navy outline, a 2.4 pt highlight #7E98F4 at (−2.0, −2.2) (seed.png). It leaves the card here, starting at (201, 485.8).
- 0.42–0.78: it falls to the ground: x 201 → 140 (ease-in-out sine), y 485.8 → 644 (ease-in quad) with a small arc (−10.8·sin πk). It is drawn over the card.
- 0.78: it lands at (140, 644). A small hump of ground rises under it: mound.png, width 76 pt x height 24 pt at full size, scale = spring(2.6, 7.0) from 0.78. The seed sinks 9 pt into it (0.80–0.92, ease-out cubic) and fades out (0.86–0.94).

### The card lifts and leans (0.06 to 0.50)

- lift = ease-out cubic over 0.06–0.50. Card centre y 444 → 432, scale 1 → 1.05.
- Tilt: rx 0 → 8° (top away from you), ry 0 → −11°, roll 0 → −1.5°.
- Soft card shadow under it: #2A3A8C at 30 % x lift, blur 6 → 16 pt, offset 8 + 16·lift pt, fades with the curl (0.62–1.0).
- The field behind the words fades out (0.14–0.46).

### The card breathes in (0.48 to 0.82)

- Height 204 → 140 pt (0.50–0.74, ease-in-out cubic); scale dips by 0.035·bump(0.50, 0.80).
- Each word drops to its new line first (ease-out cubic, 0.48 + 0.03·i to +0.24), then all words slide across together (0.53–0.82, ease-in-out cubic), size shrinking early (from 0.46 + 0.03·i, 0.24 s). Words never cross.

### How the card turns into the bud (step by step)

The bud is the same paper sheet (366 x 140 pt) wrapped into a body of revolution, drawn as a textured 3D mesh: 5 petal strips (12 x 40 cells each), all triangles sorted back to front together, so petals overlap correctly. u runs −1 → 1 across the sheet, v −1 (top) → 1 (bottom).

1. Corners: 32 → 0 pt (0.55–0.90).
2. Curl: c = ease-in-out cubic over 0.60–0.98. Bend radius r0 = 366 / (2π c); angle φ = π c u; x = r sin φ, z = r cos φ − r0. At c = 1 it is a closed tube.
3. Petals are cut into the top edge at the same time (cut = ease-in-out cubic over 0.62–0.95): the top edge becomes five rounded petals, petal centres at u = 0, ±0.4, ±0.8, edges at u = ±0.2, ±0.6, ±1. Top edge per petal: v_top(x) = −1 + 0.58·cut·|x|^1.7, x = (u − u_centre) / 0.2. At cut = 1 the slits reach the hinge ring v = −0.42. The cut is the paper's alpha (petal-sheet-texture.png at full cut); a 2.6 pt navy edge is printed along the cut edge (opacity grows with the cut), so petal edges show on both sides of the paper.
4. Swell into the bud shape: s = spring(2.1, 6.5) from 0.80 (it starts while still curling). Radius r(v) = r0 + s·(58·R(v) − 58.25), height y(v) = v·70 + s·(Y(v) − v·70). Profile (monotone cubic through these points):

| v | −1.00 | −0.85 | −0.65 | −0.42 | −0.20 | 0.10 | 0.40 | 0.65 | 0.85 | 1.00 |
|---|---|---|---|---|---|---|---|---|---|---|
| R (x 58 pt) | 0.22 | 0.48 | 0.76 | 0.94 | 1.00 | 0.99 | 0.90 | 0.70 | 0.44 | 0.17 |
| Y (pt) | −74 | −64.5 | −49 | −30.5 | −14 | 7 | 28 | 44 | 55 | 60 |

   The words sit between v −0.3 and 0.45, where Y ≈ 70 v, so they are not stretched.
5. Colour: paper white → cream #FFF6E4 (0.60–0.92); petal tips tint toward #A9BDFA (tint 0.70–1.05, strongest above v −0.84, none below v −0.22); a pale vein #AFC0F8 grows up each petal (0.78–1.10).
6. Outline: a 2.2 pt navy outline round the whole bud fades in (0.66–0.90).
7. A soft breath of light while it forms: #FFF6E8 glow, bump(0.76, 1.40), radius 140 pt behind, and a 62 pt bloom inside the paper.
8. The bud floats to its place: centre from the card's centre to (140, 510) over 0.55–1.20 (ease-in-out cubic); scale to 0.92 over 0.80–1.18, plus 0.04·bump(0.82, 1.22). Tilt eases to rx −4° (you see a little into the top), ry 0, roll 0 by 1.25.

### The stem, the cup and the leaves (0.92 to 1.60)

- The stem grows up from the mound: a 7 pt line #4F6FE8 with a 2 pt navy edge on each side and a 1.6 pt highlight #7E98F4 along its left, drawn as a cubic from the base (140, 650) to the bud's bottom (140, 560). Grown length = ease-out cubic over 0.92–1.20.
- The calyx (three small blue sepals, calyx.png) opens under the bud with spring(3.0, 7.0) from 1.12.
- At 1.20 the bud sits down on the stem: the stem length dips by 4·wobble(2.2, 6.5) (it settles, it does not bounce).
- Leaves unfurl from the stem (scale y = spring(2.4, 6.0), scale x 0.35 + 0.65 x that): the right leaf at 1.20 (40 % up the stem, 64° out, 60 x 27 pt), the left leaf at 1.30 (62 % up, −50° out, 46 x 23 pt). Leaf colour #4F6FE8 with the lighter half #7E98F4, navy edge and midrib.

### Mei hops in, reads, and asks (1.18 to 2.60)

- Two hops in from the right: x 480 → 392 (1.18–1.40, 30 pt high), land squash (1.40–1.47), x 392 → 282 (1.47–1.72, 38 pt high), land squash wobble(2.8, 7, 1.2): scale y −11 %, x +6.5 %. Feet on the floor at y 650. Shadow stays on the floor and fades while she is high.
- Reads: leans 7° toward the flower (1.76–1.96), back to 2° by 2.40, x −6 pt. Eyes: Closed (1.72–1.78), LookL (1.78–2.02), Happy + MouthW (2.02–2.22). Blush up to 1.0 at 2.2, 0.55 by 2.6.
- Asks: ArmLHip → ArmLUp at the matched spot (+65.5°), then turns to +14° over 2.26–2.52, small wobble(2.4, 6, 4°).

### The pill (2.34 to 2.62)

White pill, text "Tap to help it bloom" (Nunito ExtraBold 16, #2C3D88), centre (201, 748), height 38, width text + 40, soft shadow #2A3A8C 18 %. Opacity 0 → 1 (2.34–2.50), scale 0.86 → 1 (ease-out back, 2.34–2.62), y +6 → 0. In the loop it breathes: scale 1 + 0.02·sin(2π τ / 2).

## Part 2: waiting for the tap (2.60 to 8.60 s, loop τ 0 → 6)

Everything here repeats every 6 s with no seam.

- The flower sways: lean 2.2·sin(2π τ / 6), head roll + 2·sin(2π τ / 3 + 0.7), turn 4·sin(2π τ / 6 + 1.0). Leaves sway 3·sin(2π τ / 3 + 0.3 / 1.6).
- Mei: arm back to hip (0–0.45), looks at the flower (EyesLookL, 0.30–1.30), blinks (1.30–1.38), a happy sway with EyesHappy + MouthW (2.15–3.05), looks again (3.05–3.52).
- The pat (3.22–3.86): she leans 8° and 12 pt toward the flower; ArmLHip → ArmLOut at the matched spot (+37.8°), aims at the right leaf's tip (+1°) at 3.52, taps it, back. The leaf dips with −18·wobble(1.6, 3.2) from 3.52, the flower leans 3·wobble and turns 6·wobble. Her face: EyesSparkle + MouthO, then MouthOpen (3.52–4.05).
- Ear flicks: left ear 9° (1.85–2.05), right ear 15° (5.00–5.34). Blink 4.70–4.78.
- 5.30–5.90: the paw comes back up to ask (ArmLUp +14°), so τ = 6 matches τ = 0.

## Part 3: the bloom, the sneeze and the garden (from the second tap, L = 8.60 s)

### Boop (L+0.00 to 0.40)

- Wind-up: Mei rotates 2 → −6° and moves +4 pt (0–0.14), ArmLUp → ArmLOut at the matched spot (−11.1°), drawn back +30°.
- Boop at 0.22: rotation 3°, x −6 pt, paw on the bud's lower right (186, 534) (ArmLOut −36°). Eyes Squint + MouthW (0.04–0.22), then Wide + MouthO (0.22–0.36).
- The flower rocks back: lean −3.5·wobble(1.4, 3.2), roll −5·wobble, turn 8·wobble from 0.22.
- A pink heart of light (heart.png, #FF8FB0 with #FFD3DF inside and a soft #FFB9CB glow) pops from the paw (ease-out back, 0.21–0.27, 30 pt) and flies into the bud's centre on a small arc (0.22–0.38), shrinking to 45 % and fading (0.33–0.40). The pill shrinks a little and fades (0.05–0.24).
- Arm back: ArmLUp +14° → +65.5° (0.46–0.64), then ArmLHip.

### The bud gathers itself (L+0.30 to 0.62)

- It squashes about its bottom: width x (1 + 0.06·bump(0.30, 0.62)), height x (1 − 0.08·bump).
- It trembles: roll 1.6·sin(2π·13·d)·bump(0.36, 0.60).
- Light builds inside: the inner bloom 0.9·bump(0.30, 0.75).
- Mei watches: EyesSparkle + MouthSmall (0.36–0.58).

### The bloom (L+0.58)

- Each petal turns outward about the hinge ring (v = −0.42). Petal bloom b = spring(1.7, 5.0) starting 0.58 + 0.03·n, with the order of petals −0.8, −0.4, 0, 0.4, 0.8 starting at n = 3, 1, 4, 0, 2 (so it opens unevenly, like a real flower).
- For a point above the hinge at distance s along the petal (s = (−0.42 − v) / 0.58, 0 → 1), the turn is α = 98° x b x (1 − (1 − s)²) x a, with a = 0.86 for the front petal (so the words stay clear) and 1.0 / 1.05 for the others. In the radius–height plane around the hinge point (r_h, y_h): r' = r_h + Δr cos α − Δy sin α, y' = y_h + Δr sin α + Δy cos α. Each petal keeps its paper width as it moves out (its angle span shrinks by r_h / r', not below 0.74), so small gaps open between petals. The cup also relaxes: radius + 4 pt x b near the hinge.
- The flower tips toward you: rx −4° → −24° (0.58–0.98), so you see into it.
- Its heart appears (0.66–1.05): a warm disc #FFF3DF → #FFE3BD, radius 19 pt, with seven small #4F6FE8 stamens and a #4F66D8 centre, squashed by the tilt (flower-heart.png). It sits on the flower's axis 8 pt above the hinge, drawn between the far and near halves of the paper.
- The inside of the petals warms (0.60–1.00): cream #FFF4E2 at the tips to #FFE3BD at the heart; the outside of the cup gets 42 % of #FFEBD2 near its middle, as if light shines through the paper. Unopened paper outside stays cool: x (0.91, 0.93, 1.0) at 60 % in the evening.
- The words get a soft white halo and turn #2C3D88 (0.62–0.95).
- The flower rises 9 pt on its stem (bump(0.58, 0.86)); the leaves flap ±16·wobble(2.0, 4.5) from 0.60.
- Glow: a warm halo (glow.png) radius 115 pt at 75 %, plus a wider one 193 pt at 95 % x bump(0.58, 1.30); light on the floor (light-floor.png) 150 pt wide at 80 %.
- Mei: EyesWide + MouthO (0.58–0.72), then EyesSparkle + MouthOpen. A small happy hop in place (0.74–0.96, 13 pt high, stretch 5 %), landing squash wobble(3.0, 8.0) 10 %. Warm light on her (light-on-mei.png, source-atop, up to 48 % of #FFE6C4, from the flower's heart).

### The flower bows, Mei smells it (L+1.05 to 1.55)

- The flower bows toward Mei: lean + 3°, head roll + 10° + 4.5° (1.05–1.42, ease-in-out cubic), turn −6°.
- Mei leans in 7° and 5 pt (1.05–1.38). Eyes Closed + MouthSmall (1.22–1.55), a breath in: height + 3 % (bump(1.25, 1.55)).
- The petals pass behind her head, never over her face.

### Ah... ah... choo! (L+1.55 to 2.62)

- "Ah": head goes back: rotation 7 → 0 (1.55–1.68), 2 (1.76), −5 (1.93); height 1.05 (1.68), 1.03 (1.76), 1.08 (1.93), width the inverse. EyesHalf + MouthO. Ears fold back 6°.
- "Choo" at 1.97: rotation −5 → +15 in 0.06 s, then 9 (2.12), 3 (2.35), 0 (2.62); x −12 pt; squash height 0.84, width 1.09 at 1.99, back by 2.30. EyesSquint + MouthYawn (1.95–2.14). Ears flick forward 14° then settle.
- Her paw goes to her mouth: ArmLHip crossfades to ArmLYawn over 1.95–2.02 (the two arm drawings fade across, so the paw never jumps), ArmLYawn turns −6° → 0 (1.97–2.12).
- The flower is blown back: lean +3 → −24° (1.95–2.06, ease-out cubic), then swings back to upright: −24·e^(−3.6 d)·cos(2π·1.35 d) from 2.06. Head roll follows at 0.7 x plus the lean x 1.5. Petals flutter: 20°·e^(−3 d)·s·sin(2π·6.5 d + 1.9·petal), and open 10 % more for a moment. Leaves shake −22 / −26·e^(−3.4 d)·sin(2π·2.4 d).
- Giggle (2.14–2.56): EyesHappy + MouthW behind the paw, paw wiggles ±5° at 5 Hz, body ±2.2° at 6 Hz, blush 1.0.
- 2.58–2.66: ArmLYawn crossfades back to ArmLHip. EyesHappy, then EyesSparkle + MouthOpen from 2.95.

### The camera pulls back (L+2.55 to 3.55)

The camera zooms out about the screen point A = (201, 290). A thing at depth d (today's flower and Mei are depth 1) is drawn at A + (P − cam) / (D + d − 1), where D is the camera distance and cam its aim (in stage pt).

| Time | D | cam |
|---|---|---|
| until L+2.55 | 1.0 | (201, 290) – nothing moves |
| L+2.55 → 3.55 (ease-in-out sine) | 1.0 → 2.3 | (201, 290) → (209, −63) |
| L+3.55 → 4.55 (ease-in-out sine) | 2.3 → 2.18 | (209, −63) → (209, −57), a slow push in |
| L+4.55 → 5.25 (ease-in-out cubic) | 2.18 → 1.0 | back to (201, 290) |

At the widest, Mei and today's flower stand at y ≈ 600 in the middle; the garden spreads behind them up to the hills near y 350, and near flowers come in large and soft at the bottom corners.

Hills and the garden fade up from the evening as the camera leaves (hills: L+2.55 → 3.20; flowers from before: L+2.62 → 3.25, later for far ones).

### The garden of good things (12 places)

Each flower from before is the same plant at its own depth and size, with base on the ground (world y 650). x is the world x; it is placed so it sits at "screen x at the widest".

| # | Screen x at the widest | Depth | Size | World x | Words | Opens at |
|---|---|---|---|---|---|---|
| 1 | 52 | 0.35 | 1.00 | −36.8 | Ate a real breakfast | L+3.75 |
| 2 | 352 | 0.12 | 1.00 | 423.4 | My sister called | L+3.91 |
| 3 | 150 | 2.6 | 1.05 | 10.1 | – | L+3.64 |
| 4 | 300 | 1.7 | 1.00 | 506.0 | A long hot shower | L+3.71 |
| 5 | 380 | 0.62 | 0.95 | 552.7 | Finished the laundry | L+3.85 |
| 6 | 70 | 4.2 | 1.00 | −511.5 | – | L+3.77 |
| 7 | 262 | 2.6 | 0.95 | 446.9 | – | L+3.69 |
| 8 | 345 | 4.2 | 1.10 | 1001.0 | – | L+3.87 |
| 9 | 30 | 1.7 | 0.95 | −304.0 | – | L+3.73 |
| 10 | 200 | 7.0 | 1.00 | 200.7 | – | L+3.78 |
| 11 | 120 | 7.0 | 0.90 | −463.3 | – | L+3.79 |
| 12 | 390 | 2.6 | 1.00 | 946.1 | – | L+3.89 |

With fewer flowers before, use places 1 to n in this order (the four named ones come first, so the people's own words are seen).

- Before the wave they are closed buds, cooled by the evening (x (0.91, 0.93, 1.0) at 60 %) and hazed toward #7C95F0 (10 % near, up to 50 % far).
- Each sways on its own: lean 2·sin(2π·0.22 d + 1.3 i), head roll 2·sin(2π·0.33 d + 1.3 i + 1), leaves 3·sin(2π·0.4 d …).
- The wave: each opens at L + 3.45 + (distance on screen from today's flower at the widest) / 540 pt per s (table). It opens like today's flower (spring(1.8, 5.2)), tips to rx −20°, warms and shows its heart, rises 6 pt and its leaves flap 14·wobble(1.6, 4.0). Its own warm glow (radius 110 x size) comes up with it. Named flowers show their words in #2C3D88 with a soft halo.
- Depth of field: flowers nearer than depth 1 blur by (scale − 0.78) x 5 pt (at most 3 pt), so the named ones stay readable.
- While the wave passes, the evening lifts a little: evening 1 → 0.58 over L+3.50–4.90 (the garden's light brings some of the day back).

### Hills

Six paper-cut hill bands, one per depth, each a soft wave: top y = 650 − h·(0.55 + 0.30 sin(x / λ + φ) + 0.15 sin(x / 0.43λ + 2φ)), in world pt, drawn at their depth, with a 2.2 pt #86A2F8 rim at 55 %.

| Depth | h | λ | φ | Colour (evening) |
|---|---|---|---|---|
| 11.0 | 70 | 260 | 0.3 | #7690EF |
| 7.0 | 60 | 230 | 1.7 | #6E89EC |
| 4.2 | 56 | 210 | 2.9 | #6680E8 |
| 2.6 | 50 | 190 | 0.9 | #5E79E3 |
| 1.7 | 44 | 170 | 4.1 | #5872DD |
| 1.0 | 38 | 160 | 5.2 | #526BD6 |

As the evening lifts, each mixes 15 % toward #8FA6F6. Far hills (depth > 3) and every flower from before fade out while the camera comes back in (L+4.62–5.05), so the line has clear sky; the three nearest hills stay behind Mei until the settle.

### Back in to Mei (L+4.55 to 5.75)

- Camera back to D = 1 (table above). Mei looks at you: EyesOpen (until L+5.07), EyesHappy + MouthW, one slow EyesWink (L+5.40–5.73), EyesHappy.
- The line "That's a good one." (Caveat Bold 38, white, soft #2A3A8C shadow 25 %) writes itself on with a soft edge moving left to right (L+5.21–5.75), centred, baseline 394 → 388; it fades out L+5.71–5.89.

### Settles into the finished screen (L+5.77 to 6.45)

- Mei hops up to her end place: feet (282, 650) → (186.6, 280.4), scale 0.40 → 0.3148 (L+5.77–6.25, ease-in-out cubic), 34 pt arc, stretch 5 %, landing squash wobble(3.0, 9.0) 5 %. Tail turns to −3.5°. EyesOpen + MouthSmall from L+6.15. The warm light leaves her.
- Today's flower travels with her: its base (140, 650) → (104, 283), scale 1 → 0.34, 30 pt arc, same timing.
- Hills and ground light fade out (L+5.75–6.10); the sky returns to day (L+5.80–6.40).
- End pieces: today's card (y +90 → 0, opacity) from L+6.03, the Before list (y +140 → 0) from L+6.09, X and title from L+6.00, the pill "I'm keeping this one safe." from L+6.15 (scale 0.92 → 1, ease-out back).
- Small flowers come up beside Mei (scale y = spring(2.2, 6.0) from their base, x 0.6 → 1): from L+6.02, 0.07 s apart.
- The screen's own Mei crossfades in over the rig Mei (L+6.37–6.45), which stays solid until then. Last frame = Screen-end.png plus the small flowers.

### Finished screen: where the flowers stay

| Flower | Base (x, y) | Scale | Note |
|---|---|---|---|
| Today's | (104, 283) | 0.34 | open, beside Mei, words too small to read (the card below says them) |
| From before 1 | (46, 286) | 0.22 | open |
| From before 2 | (326, 285) | 0.26 | open, right of Mei's tail |
| From before 3 | (368, 287) | 0.19 | open |

With fewer flowers before, show only as many as there are (up to 3). They stand above the pill and never cover the X, the title or Mei.

## Sky

- Day (t = 0 and the end): the screen's own gradient, top (107, 140, 245) → bottom (100, 128, 242).
- Evening (from 0.90 s): stops #4F66D8 at y 0, #5D78E6 at y 520, #7894F4 at y 874 (sky-evening.png). While the camera pulls back the stops move down by 0.25 x (camera y change).
- Seven soft haze circles, #86A2F8 at 12–22 %, radius 40–110 pt, drifting 7–9 pt with a 6 s period (sky-haze.png).

## Layers (back to front)

1. Sky gradient and haze circles, paper clouds, horizon glow
2. For each depth from far to near (> 1): its hill band, then its flowers (glow, leaves, stem, calyx, head), then a haze wash on that flower
3. The nearest hill (depth 1)
4. Start screen pieces leaving (first 0.6 s only)
5. Today's flower group (camera applied): floor shadow and floor light, card shadow, glow, mound, leaves, stem, calyx, head (paper mesh with heart, one outlined layer), then the seed
6. End screen cards while they rise, then the small end flowers
7. Mei group: Shadow, Tail, EarL, EarR, BodyNoArm, eyes, mouth, cheek glow, Arm (sunglasses), left arm (ArmLHip / ArmLUp / ArmLOut / ArmLYawn, with the crossfade), evening shade, then light-on-mei (source-atop over the whole group). Group first so opacity and light apply once.
8. Flowers from before nearer than depth 1 and the foreground hill (soft), then the vignette
9. Question and button on the card (first 0.42 s)
10. Heart of light, pill "Tap to help it bloom", the line "That's a good one."
11. End screen X, title, pill
12. Status bar

## Mei rig (the user's parts, unchanged)

Scale 0.40 pt per art px on the floor, 0.3148 on the finished screen. Feet point (209, 512). Floor y 650. Mei stands at x 282.

| Part | Pivot (art px) | Paw pad (art px) | Used |
|---|---|---|---|
| EarL / EarR | (140, 172) / (300, 176) | – | lag + idle sway + flicks, fold back on "ah" |
| Tail | (352, 440) | – | lag + idle sway |
| Arm (sunglasses, right side of the picture) | (340, 345) | – | the whole video, never moves to anything else |
| ArmLHip | (150, 330) | (88, 398) | rest, reading, end |
| ArmLUp | (160, 345) | (74, 297) | asking (+14°) |
| ArmLOut | (165, 345) | (61, 339) | the leaf pat (+1°) and the boop (−36°) |
| ArmLYawn | (165, 345) | (177, 305) | paw to her mouth after the sneeze (crossfaded with ArmLHip, never a jump) |
| Eyes | – | – | Open, Closed, LookL, Happy, Sparkle, Wide, Squint, Half, Wink |
| Mouth | – | – | Small, W, O, Open, Yawn |

Arm swaps happen where both paws sit on the same spot (ArmLHip 0° = ArmLUp +65.5° = ArmLOut +37.8°; ArmLUp +14° = ArmLOut −11.1°), except ArmLYawn, which crossfades over 0.07 s and 0.08 s during fast body moves. The left arm (left side of the picture) does every touch; the right arm always holds the sunglasses.

Ears and tail follow late: ears += −0.022° per pt/s of vertical speed sampled 0.07 s late (clamped ±12°) plus 0.9 x the body's rotation change over 0.09 s; tail += 0.012° per pt/s of sideways speed sampled 0.12 s late plus 1.2 x the rotation change over 0.15 s.

No new body parts. The seed, flower, heart, light and cheek glow are objects or light, not parts of Mei.

## Words: how the text size changes

On the card the words stay where the app puts them (Caveat Bold 28 pt). On the bud the app lays them out centred, then they are drawn into the paper so they curve with it. Sizes are in sheet pt; on the bud's front they look about 0.92 x as big.

| Words | Lines | Max line width (sheet pt) | Size (sheet pt) | Looks like on the bud |
|---|---|---|---|---|
| fits on one line ("Tea") | 1 | 100 | 27 → down to 19 | 25 pt |
| "The sun came out" | 2 | 112 | 24 → down to 14.5 | 22 pt |
| up to 80 letters | 3 | 112 | 19 → down to 10.5 | 10 – 17 pt |

Rule: try one line at the largest size that fits; if it needs less than 19 pt, wrap to two lines (largest size ≤ 24 that fits); if that needs less than 14.5 pt, wrap to three lines (≤ 19). Line height 0.98 x size; the block is centred 3 pt below the middle of the sheet, below the petal slits. An 80-letter good thing ("Called the dentist at last, then walked home slowly and watched the sky go pink.") is 10.5 sheet pt and still readable on the front (see the still).

## Per coat (white, black, orange, grey, pink)

- Only Mei's parts change. The flower, garden, light, sky and pill are the same for every coat.
- The light on Mei is light-on-mei.png drawn source-atop at up to 48 % of #FFE6C4, after a 9 % #4F66D8 evening shade: on black and grey fur it lifts the fur toward a warm grey, which reads as light on her. Keep it source-atop, so it never spills outside Mei.
- Pink and orange: the warm light makes them a little warmer; the cheek glow stays visible.
- ArmLYawn on another coat: check where its paw sits on her mouth; the crossfade works for any paw.

## The very first good thing (no flowers before)

- The camera pulls back less: D 1 → 1.75, cam → (205, 60), so today's flower stays big and the hills spread wide and empty behind it.
- Its light reaches further while the camera holds: an extra glow, radius 300 pt at 85 % x bump(L+3.3, 4.9), and a wide pool of light on the ground (260 pt) under it.
- On the finished screen it stands alone beside Mei at (104, 283), scale 0.34.

## A hard day

Nothing changes in the timing or colours. The brightest moment is the bloom's warm glow; the sneeze is the only quick move, and it is soft (no flash, no sound). If you want it calmer for a sad entry, keep the sneeze but drop its haptic.

## Pictures (in `parts/`, 3x, transparent, no words)

| File | Size (pt) | What |
|---|---|---|
| flower-bud-closed.png | 240 x 220, bud bottom at (120, 200) | the closed bud, outlined, no words |
| flower-half-open.png | 240 x 220 | halfway through the bloom |
| flower-open.png | 240 x 220 | fully open, with its heart, tipped −24° |
| plant-closed.png, plant-open.png | 240 x 310, base at (120, 300) | the whole plant (stem, leaves, calyx, head), for flowers from before |
| petal-sheet-texture.png | 366 x 140 at 4x | the paper sheet with five petals cut in and veins, to map onto the 3D surface (the app adds the words) |
| flower-heart.png | 60 x 60 | the flower's heart (draw squashed by the tilt) |
| calyx.png | 50 x 40 | the three blue sepals under the bud |
| leaf-right.png, leaf-left.png | 40 x 64, base at (20, 60) | the two leaves |
| stem.png | 24 x 102 | the straight stem (draw it as a curve in code) |
| seed.png | 24 x 24 | the seed the button becomes |
| mound.png | 90 x 24 | the hump of ground where the seed lands |
| hill-depth-*.png | 402 x 200 | one hill band per depth (11, 7, 4.2, 2.6, 1.7, 1) |
| light-on-mei.png | 480 x 480, centre = light source | warm light, draw source-atop over the Mei group |
| light-floor.png | 300 x 70 | the pool of light on the ground |
| glow.png | 260 x 260 | soft warm glow behind an open flower |
| heart.png | 48 x 48 | the heart of light |
| sky-haze.png | 200 x 200 | one haze circle |
| sky-evening.png | 402 x 874, opaque | the evening sky |
| paper-grain-tile.png | 512 x 512 px, tiles | paper grain, multiply over the petal paper and the hills |
| cloud.png | 320 x 80 | one paper cloud |
| grass-tufts.png | 80 x 30 | the three grass tufts at a flower's base |
| vignette.png | 402 x 874 | the evening vignette at full strength |

## Stills (in `stills/`)

1. `1-card-half-turned-into-bud.png` (0.84 s)
2. `2-mei-reading.png` (1.93 s)
3. `3-the-sneeze.png` (L+1.99)
4. `4-garden-with-12-flowers.png` (L+4.30)
5. `5-garden-very-first-good-thing.png` (L+4.30, no flowers before)
6. `6-eighty-letter-good-thing.png` (1.93 s, 80 letters)

Extras: `extra-bloom.png` (L+0.80), `extra-80-letters-open.png` (the long text open, L+1.00), `extra-garden-3-flowers.png` (three flowers before) and `extra-end-very-first-good-thing.png` (the finished screen with only today's flower).

## Source

`source/` holds the Python that made every frame (`scene4.py` (with `flower.DETAIL = 1`), `scene3.py`, `flower.py`, `lantern.py` (shared helpers), `rig.py`, `common.py`, `screens.py`, `render.py`, `export_parts4.py`, `stills4.py`). It needs skia-python, numpy, scipy and Pillow, the pack's `mei-parts/` and fonts, and the two screens. `python3 screens.py` cuts the screens into layers, then `SCENE=scene4 python3 render.py <out>` writes the frames.
