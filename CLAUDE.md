# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws**. Built for people with ADHD: little on screen at once, no shame, quick wins. Keep all game features: paws and trips, daily quests, seasonal events, Goj's closet (outfits bought with stars).

## Tech
- SwiftUI, iOS 16+ code in an iOS 17 project, Xcode 16+. No third-party packages.
- State: one `ObservableObject` (`HabitStore`) injected with `.environmentObject`. Saved as JSON in `UserDefaults` (key `goj.habits.v1`); every field added after v1 is optional so old saves load.
- Images are in `adhdy/Goj/Goj.xcassets` (@3x PNGs). The chime is `adhdy/Goj/Sounds/chime.wav`.
- Font: **Nunito** (owner's pick, 2026-12-06), bundled in `adhdy/Theme/Fonts/` (Regular to Black, OFL licence) and registered at launch by `Theme.registerFonts()`. Always go through `Theme.font(size, weight)`; it falls back to the rounded system font.
- Build: `xcodebuild -project adhdy.xcodeproj -scheme adhdy -destination 'platform=iOS Simulator,name=iPhone 17' build`.

## Files
Goj lives inside the `adhdy` Xcode project (scheme `adhdy`). Onboarding, the paywall and Settings come from the older adhdy app; after onboarding `AdhdyApp` shows `GojRootView`. The project uses synced folders, so any file put under `adhdy/` is built automatically.
- `adhdy/Goj/GojRootView.swift`: `GojRootView`, `AppTab`, `GojTabBar` and `MeView`. Hides the tab bar while a focus session runs.
- `adhdy/Goj/HomeView.swift`: Home day view (`HomeView`, `HomeHabitRow`, sky scene pieces, `DayPickerSheet`).
- `adhdy/Goj/AddHabitView.swift`: Quick add (`AddHabitView(startSplit:)`), `TopRoundedShape`, `FlowLayout`.
- `adhdy/Goj/HabitStore.swift`: habits, batches of 3, other days (`habits(on:)`, `isDone(_:on:)`), paws and trips, stars, streak with rest days, focus, parked thoughts, moods, brain-tool lists, quests, events, closet, saving.
- `adhdy/Goj/GojModels.swift`: `FocusSession`, `FocusLog`, `Mood`, `ListItem`, `Quest`, `SeasonalEvent`, `OutfitID`, `DayStatus`.
- `adhdy/Goj/GojComponents.swift`: shared pieces (`GojNav`, buttons, chips, progress, headers, `ToolSheet`, `SpeechBubble`, `IconTile`). Not named Components.swift because onboarding already has one.
- `adhdy/Goj/ToolsView.swift`, `FocusView.swift` (+ `RainSound.swift`), `QuestsView.swift`, `ProgressTab.swift` (Me), `Celebration.swift` (`Chime`, `ConfettiBurst`, `PawsBadge`).
- `adhdy/Theme/Theme.swift`: colours, `Theme.font`, `.card()`, glass pills, `GlossyIcon`, `GojPageBackground`. `Color(hex:)` and `Haptics` are in `adhdy/Theme/OnboardingTheme.swift`.
- `design/goj/polished/`: the owner's current design pack (`mockups/`, `source/`, `CLAUDE-polished.md` = the pack's own notes, `CLAUDE_CODE_PROMPT.md` = the brief). `design/goj/art/` and `design/goj/source/` hold the source art and drawing scripts.

## Design source of truth
- `design/goj/polished/mockups/*.png` — approved screens: `Goj-Home`, `Goj-Tools`, `Goj-Focus`, `Goj-Quests`, `Goj-Me`. Match them closely.
- `design/goj/polished/source/` — scripts that drew the art and the HTML mockups (`mockup-home.py`, `mockup-polish.py`, `mockup-more.py` hold exact sizes, colours and spacing; ignore the old room Home inside `mockup-more.py`). Reference only.

## Visual style: "polished soft" (sky blue and white)
The UI must feel premium and calm, never generic. The rules that create that:
- **One colour family.** Page background is a vertical gradient `#BEE6FF` → `#DCF1FF` (26%) → `#EDF5FC` (52%) → `#F1F4F9`. Accent blue gradient `#5BB8F7` → `#2F8FE0` (buttons, progress, selected). Text navy `#142B4D`, secondary `#6E86A0`, link `#1F6FB5`. Other colours appear only inside the glossy icons and small chips.
- **Big, confident type.** **Nunito** (owner's pick, see Tech): screen titles 34 pt, card values 26 pt, labels 15–16 pt semibold, captions 12–13 pt semibold in the secondary colour. Hierarchy comes from size and weight, not borders.
- **Roomy white cards.** Corner radius 30 (continuous), no borders, very soft shadow (`#2F8FE0` at ~7% opacity, radius 15, y 10). Inner padding 16–18. Two-column bento grid with 14 pt gaps on Tools. Inside sheets, rows sit on `#F5F9FD` with radius 24.
- **Glossy icons.** Use `glossy-*` assets (gradient + white highlight, no outline) for labels, cards, settings rows and stats, at 24–30 pt.
- **Goj lives on the cards.** He sits on top of hero cards (`GojPoint` on Tools, `GojPeek` on the Me profile card) — drawn behind the card so the card's top edge covers his feet. `GojPlus` (beanie and scarf) on the Goj Plus banner. `GojEmpty` (faded grey face) for empty states like "Mood: Not yet".
- **Cards show real state:** values, rings, chips, progress — not just a button.
- **Glass pills** over art (home scene, focus scene, quests): white at 86% with background blur, radius 22, soft shadow.
- **Primary buttons:** blue gradient, capsule, white bold text, coloured shadow. Secondary: `#EEF3F8` capsule with navy text.
- No outlines on UI elements (the drawn art has its own outlines — that's fine). No emoji. No fake status bar.
- Goj's voice: chill and cool, short. "No rush. One thing. You got this." Never guilt.

## Tab bar
- Tabs: **Home, Tools, Focus, Quests, Me**. White bar, 96 pt tall including the home indicator area, soft top shadow, no border.
- Icons: `tab-<name>-on` (blue gradient) for the selected tab, `tab-<name>-off` (soft grey) for the rest, 28 pt.
- Selected tab: pale tile `#E6F4FF` (radius 18) behind icon and label, label `#1F6FB5` bold. Unselected labels `#5A7894` (the pack says `#A3B1C2`; darkened for 4.5:1 contrast).
- Focus: `GojHead` in a raised 62 pt circle (radial gradient `#8FD6FF` → `#3FA9F5`, 4 pt white ring, blue shadow), sticking up above the bar.

## Home: simple day view (mockup `Goj-Home.png`)
Keep it calm and simple. From top to bottom:
- **Day switcher:** "◀ Today ▶" — title 44 pt heavy, filled triangle arrows (left navy, right faded `#9FB3C8` when on today). Arrows move one day back/forward; the title becomes "Yesterday", "Tomorrow" or a date ("Fri 4 Dec"). Past days are read-only (ticks shown, can't change); future days show what's planned.
- **Actions row** (left, under the title): "Add habit" glass capsule with a small blue gradient plus badge (opens Quick add).
- **Shortcuts column** (top right, owner's ask 2026-12-07): main sections stay in the bottom tab bar; extras sit in a column of round glass buttons (46 pt) with small labels: Calendar (month picker; `#FF7A6B` dot until first opened), Closet, Mood, Breathe. The paws counter sits just below the column.
- **Hero scene** (about 300 pt tall, no card, part of the page): sky gradient `#BCE5FF` → `#D6F0FF` → `#EAF6FD` with a soft white radial glow where Goj stands; soft white blurred cloud bars (75% white, height 30, radius 15); pale blue 4-point sparkles and small white dots, drifting slowly. Goj in the centre (`GojHomeIdle`, ~150 pt wide) on a glowing cloud floor; `HomePlant` on the left; paws counter on the right (white circle with `glossy-paw` + number, 28 pt heavy navy).
- **Goj's line** under the scene, centred, 15 pt bold navy (from `HabitStore`'s chill lines).
- **"3 tiny things" card** (white, radius 30): header with `glossy-paw` + "3 tiny things" and "0 of 3" on the right; three rows divided by thin `#EEF2F6` lines: pastel icon tile (48 pt, radius 16), title 16 pt bold, caption (the next one says "Up next · 1 min"), and a 44 pt round paw button — blue gradient with a white paw for the next task, `#F1F5F9` with a grey paw for the others, blue gradient with a white check when done (title crossed out in `#9AAFC3`). If more habits wait, a quiet "N more later" row at the bottom expands them.
- **Idle life:** Goj breathes (tiny scale), tail sways; sparkles drift.
- **On tick:** swap to `GojHomeCheer` with a bounce, confetti burst over the scene, chime, success haptic, "+5" floats up to the paws counter and the number counts up, Goj's line changes.

## Habits rules
- 3 habits visible at once; ticked ones stay; next 3 appear when all 3 are done.
- Ticking: Goj cheers (swap to `GojHomeCheer` + bounce), confetti, soft chime, success haptic, "+5 paws" by the paws pill, bubble line changes.
- +5 paws per habit, 25 paws finish a trip; one missed day a week is a rest day and keeps the streak.

## Accessibility
- Touch targets ≥ 44 pt. Every icon-only button has an `accessibilityLabel` (the day arrows say "Previous day" / "Next day"). Text keeps 4.5:1 contrast on its background. Dynamic Type must not break the cards.
- `Theme.font` scales with Dynamic Type; pass `scales: false` only where the size already comes from `@ScaledMetric` or the layout can't grow (tab bar, onboarding). Text pinned to art (Home's scene, the Focus glass bar) is capped with `.dynamicTypeSize(...)`. Secondary text is `#5A7894` (4.6:1 on white).
- Reduce Motion: no breathing, bounce, drifting sparkles or "+5" flight.
- Don't redraw or regenerate the art; use the assets as given. Drawn icons only, never emoji. Don't copy any other app's screens or characters.
