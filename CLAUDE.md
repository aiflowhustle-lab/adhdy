# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws** that move Goj along an adventure. The app is built for people with ADHD: little on screen at once, no shame, quick wins.

## Tech
- SwiftUI, iOS 16+, Xcode 15+. No third-party packages.
- State: one `ObservableObject` (`HabitStore`) injected with `.environmentObject`. Saved as JSON in `UserDefaults` (key `goj.habits.v1`).
- Images are in the asset catalog (`Assets/*.imageset`, @3x PNGs). The chime is `Sounds/chime.wav`.
- Font: Poppins if it's in the project, otherwise the rounded system font (`Theme.font`).

## Files
- `Goj/GojApp.swift`: app entry, `RootView`, `GojTabBar` (Today, Tools, Focus = Goj's head in the middle, Quests, Progress), `ComingSoonView` placeholder.
- `Goj/Theme.swift`: colours, pastel tiles, `Theme.font`, `.card()`.
- `Goj/HabitStore.swift`: models (`Habit`, `TimeOfDay`, `RepeatRule`, `Completion`), batches of 3, paws and trips, streak with rest days, saving, starter habits.
- `Goj/TodayView.swift`: the Today screen (`RoomHeader`, `SpeechBubble`, `AdventureCard`, `HabitCard`, `PawCheck`, `SectionTitle`, `EmptyToday`, `IconTile`, `RoundButton`).
- `Goj/Celebration.swift`: `Chime`, `Haptics`, `ConfettiBurst`, `PawsBadge`.
- `Goj/AddHabitView.swift`: the Quick add sheet, `TopRoundedShape`, `FlowLayout`.
- `Design/mockups/`: the approved screen designs (PNG). Match them.
- `Design/art/`: scene and Goj pose art for the screens not built yet.
- `Design/source/`: Python scripts that draw Goj (`coolcat.py`), icons (`icons.py`) and scenes (`scenes.py`). They use `rsvg-convert`; fix the hard-coded `/home/claude/...` paths before running.

## Design rules (decided with the owner)
- Look: pastel drawn scenes, sky blue `#3FA9F5` and white, pale cyan skies `#D0FCFF` → `#E2FEFE`. Text `#1F3A5C`, secondary `#5A7894`.
- Goj's voice: chill and cool, short. "No rush. One thing. You got this." Never pushy, never guilt.
- Points are **paws** (paw-print icon). +5 per habit. 25 paws finish a trip; a finished trip gives a gift.
- Keep all game features: paws, Goj's adventure, daily quests, seasonal events, Goj's closet (outfits bought with stars).
- Today: big room with Goj on top; show **3 habits at once**, grouped Morning / Afternoon / Evening; the rest wait under "N more waiting for later". Ticked cards stay on screen (crossed out, blue check); the next 3 show once all 3 are done.
- Ticking: Goj cheers and jumps, confetti, soft chime, haptic, "+5 paws" badge by the adventure bar, bubble changes.
- Missing a day is never punished: one missed day a week becomes a rest day and keeps the streak.
- Focus screen hides the tab bar.
- Every screen has Goj in a pose that fits it. Use drawn icons (`icon-*` assets), never emoji.
- Touch targets at least 44 pt. Every icon-only button has an `accessibilityLabel`.
- Don't copy any other app's screens or characters. Goj and all art here are original.
