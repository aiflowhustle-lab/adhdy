# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws**. Built for people with ADHD: little on screen at once, no shame, quick wins.

## Tech
- SwiftUI, iOS 16+, Xcode 15+. No third-party packages.
- One `ObservableObject` store (`HabitStore`) via `.environmentObject`, saved as JSON in `UserDefaults`.
- Images live in the asset catalog (@3x PNGs). The chime is `chime.wav`.

## Design source of truth
- `Design/mockups/*.png` — approved screens: `Goj-Home`, `Goj-Home-drawer`, `Goj-Tools`, `Goj-Focus`, `Goj-Quests`, `Goj-Me`, plus `Room-whole-bedroom`. Match them closely.
- `Design/room-bedroom.json` — the room's size, where Goj stands, every tappable object (frame, label anchor, icon, action), in the room's own points (1170 x 844).
- `Design/source/` — scripts that drew the art and the HTML mockups (`mockup-polish.py`, `mockup-more.py` hold exact sizes, colours and spacing). Reference only.

## Visual style: "polished soft" (sky blue and white)
The UI must feel premium and calm, never generic. The rules that create that:
- **One colour family.** Page background is a vertical gradient `#BEE6FF` → `#DCF1FF` (26%) → `#EDF5FC` (52%) → `#F1F4F9`. Accent blue gradient `#5BB8F7` → `#2F8FE0` (buttons, progress, selected). Text navy `#142B4D`, secondary `#6E86A0`, link `#1F6FB5`. Other colours appear only inside the glossy icons and small chips.
- **Big, confident type.** Rounded heavy font (Poppins ExtraBold if bundled, else `.rounded` `.heavy`): screen titles 34 pt, card values 26 pt, labels 15–16 pt semibold, captions 12–13 pt semibold in the secondary colour. Hierarchy comes from size and weight, not borders.
- **Roomy white cards.** Corner radius 30 (continuous), no borders, very soft shadow (`#2F8FE0` at ~7% opacity, radius 15, y 10). Inner padding 16–18. Two-column bento grid with 14 pt gaps on Tools. Inside sheets, rows sit on `#F5F9FD` with radius 24.
- **Glossy icons.** Use `glossy-*` assets (gradient + white highlight, no outline) for labels, cards, settings rows and stats, at 24–30 pt.
- **Goj lives on the cards.** He sits on top of hero cards (`GojPoint` on Tools, `GojPeek` on the Me profile card) — drawn behind the card so the card's top edge covers his feet. `GojPlus` (beanie and scarf) on the Goj Plus banner. `GojEmpty` (faded grey face) for empty states like "Mood: Not yet".
- **Cards show real state:** values, rings, chips, progress — not just a button.
- **Glass pills** over art (room, focus scene, quests): white at 86% with background blur, radius 22, soft shadow.
- **Primary buttons:** blue gradient, capsule, white bold text, coloured shadow. Secondary: `#EEF3F8` capsule with navy text.
- No outlines on UI elements (the drawn art has its own outlines — that's fine). No emoji. No fake status bar.
- Goj's voice: chill and cool, short. "No rush. One thing. You got this." Never guilt.

## Tab bar
- Tabs: **Home, Tools, Focus, Quests, Me**. White bar, 96 pt tall including the home indicator area, soft top shadow, no border.
- Icons: `tab-<name>-on` (blue gradient) for the selected tab, `tab-<name>-off` (soft grey) for the rest, 28 pt.
- Selected tab: pale tile `#E6F4FF` (radius 18) behind icon and label, label `#1F6FB5` bold. Unselected labels `#A3B1C2`.
- Focus: `GojHead` in a raised 62 pt circle (radial gradient `#8FD6FF` → `#3FA9F5`, 4 pt white ring, blue shadow), sticking up above the bar.

## Home = Goj's cloud house
- A room you **swipe left and right** (about 3 screens wide), opening in the middle on Goj (`startOffsetX` 390).
- Several rooms; only **Bedroom** is unlocked. Glass pill top-left: cloud badge, "Bedroom", page dots. Top-right glass pills: streak (`glossy-star`) and paws (`glossy-paw`).
- Tappable objects with small glass labels (glossy icon + name). Small white round arrow buttons at the screen edges.
- Goj is a separate layer (`GojIdle`, `GojCheer`, `GojBlink`) for idle breathing, blinking and cheering. White speech bubble with a small "GOJ" caption.
- **Habits drawer.** Closed: a white rounded card above the tab bar — paw tile, "3 tiny things", 3 progress dots, up-chevron. Open: white sheet (radius 34) with grabber, title, "1 done · 4 more waiting for later", gradient progress bar, time-of-day heading, task rows. The next task has a pale blue gradient fill, a 2 pt `#7CC6F2` inner ring and an "UP NEXT" gradient tag; done tasks get a filled gradient check and a crossed-out title; others show a grey paw button.

## Habits rules
- 3 habits visible at once; ticked ones stay; next 3 appear when all 3 are done.
- Ticking: Goj cheers (swap to `GojCheer` + bounce), confetti, soft chime, success haptic, "+5 paws" by the paws pill, bubble line changes.
- +5 paws per habit, 25 paws finish a trip; one missed day a week is a rest day and keeps the streak.

## Accessibility
- Touch targets ≥ 44 pt. Every room object and icon-only button has an `accessibilityLabel`. VoiceOver users can reach all room objects without swiping. Text keeps 4.5:1 contrast on its background. Dynamic Type must not break the drawer or cards.
