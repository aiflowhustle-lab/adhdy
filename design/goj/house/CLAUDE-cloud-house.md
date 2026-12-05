# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws**. Built for people with ADHD: little on screen at once, no shame, quick wins.

## Tech
- SwiftUI, iOS 16+, Xcode 15+. No third-party packages.
- One `ObservableObject` store (`HabitStore`) via `.environmentObject`, saved as JSON in `UserDefaults`.
- Images live in the asset catalog (@3x PNGs). The chime is `chime.wav`.

## Design source of truth
- `Design/mockups/*.png` — approved screens. Match them.
- `Design/room-bedroom.json` — the room's size, where Goj stands, and every tappable object (frame + label anchor + action), in the room's own points (1170 x 844).
- `Design/source/` — scripts and SVG that drew the art (for reference; you don't need to run them).

## Look: sky blue and white, with drawn outlines
- Colours: walls/page `#D0FCFF` → `#F2FEFF`, page `#F2FDFF`, white cards, main blue `#3FA9F5` (buttons, check, "Up next"), pale sky `#E3F3FF` (selected tiles), text navy `#1F3A5C`, secondary `#5A7894`, link blue `#1F6FB5`.
- Outline style: cards, chips, pills, labels and buttons have a **navy `#1F3A5C` border (~2–2.5 pt)** and a **solid light-blue edge underneath `#A9D4FF`** (shadow with 0 blur, y offset 3–5 pt). No dark brown, no blurry grey shadows on these.
- The tab bar is the exception: white, no outline, soft blurred shadow.
- Small colour accents only (string lights, books, sticky notes, yellow pot, mint plants). No emoji anywhere. Drawn icons only (`icon-*`, `tab-*`).
- Goj's voice: chill and cool, short. "No rush. One thing. You got this." Never guilt.

## Home = Goj's cloud house
- Home is a room you **swipe left and right** (about 3 screens wide). It opens in the middle, on Goj (`startOffsetX` 390).
- The house has several rooms; only **Bedroom** is unlocked. Top-left pill shows "Bedroom" with a dot for each room and a lock on locked ones.
- Top-right: streak pill (star) and paws pill.
- Tappable objects with small outlined name labels: Closet, Mood (window), Breathe (plant), Tasks (board), Wind-down (bed), Brain dump (shelf), Focus (desk), Quests (balcony telescope). Small round arrow buttons at the screen edges hint you can swipe.
- Goj is a separate layer on his rug (`GojIdle`, `GojCheer`, `GojBlink`) so he can blink, bounce and cheer. Speech bubble beside him.
- **Today's habits are in a pull-up drawer.** Closed by default: a pill "3 tiny things" with a count, just above the tab bar. Pulled up: sheet with "3 tiny things", "N more waiting for later", Morning / Afternoon / Evening, 3 task cards with paw buttons. Room dims behind it.

## Tab bar (option A)
- Tabs: **Home, Tools, Focus, Quests, Me**. Focus is Goj's head (`GojHead`) in a raised blue circle in the middle.
- Floating white bar, 84 pt tall, corner radius 28, 12 pt from the sides.
- Selected tab: pale sky tile `#E3F3FF` (radius ~20) behind icon **and** label, label `#1F6FB5`. Unselected: icon desaturated (saturation ~0.25, opacity ~0.75), label `#7F97AE`.

## Habits rules (unchanged)
- 3 habits visible at once; ticked ones stay (crossed out, blue check); next 3 appear when all 3 are done.
- Ticking: Goj cheers (swap to `GojCheer` + bounce), confetti, soft chime, success haptic, "+5 paws" by the paws pill, bubble line changes.
- +5 paws per habit, 25 paws finish a trip; one missed day a week is a rest day and keeps the streak.

## Accessibility
- Touch targets ≥ 44 pt (expand hotspot tap areas if an object is smaller). Every object button and icon-only button has an `accessibilityLabel` ("Closet", "Focus", …). VoiceOver users must be able to reach all objects without swiping the room (e.g. an accessibility list of objects).
