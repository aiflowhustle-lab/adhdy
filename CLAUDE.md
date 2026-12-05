# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws** that move Goj along an adventure. The app is built for people with ADHD: little on screen at once, no shame, quick wins.

## Tech
- SwiftUI, iOS 16+ code in an iOS 17 project, Xcode 16+. No third-party packages.
- State: one `ObservableObject` (`HabitStore`) injected with `.environmentObject`. Saved as JSON in `UserDefaults` (key `goj.habits.v1`).
- Images are in `adhdy/Goj/Goj.xcassets` (@3x PNGs). The chime is `adhdy/Goj/Sounds/chime.wav`.
- Font: Poppins if it's in the project, otherwise the rounded system font (`Theme.font`).

## Files
Goj lives inside the `adhdy` Xcode project (scheme `adhdy`, iOS 17 target; Goj code stays iOS 16 friendly where it can). Onboarding, the paywall and Settings come from the older adhdy app; after onboarding `AdhdyApp` shows `GojRootView`. The project uses synced folders, so any file put under `adhdy/` is built automatically.
- `adhdy/Goj/GojRootView.swift`: `GojRootView`, `AppTab`, `GojTabBar` (Today, Tools, Focus = Goj's head in the middle, Quests, Progress). Hides the tab bar while a focus session runs.
- `adhdy/Theme/Theme.swift`: colours, pastel tiles, `Theme.font`, `.card()`. `Color(hex:)` and `Haptics` live in `adhdy/Theme/OnboardingTheme.swift`.
- `adhdy/Goj/HabitStore.swift`: habits, batches of 3, paws and trips, stars, streak with rest days, focus sessions and logs, parked thoughts, moods, brain-tool lists, quests, events, closet, saving. Saved as JSON in `UserDefaults` under `goj.habits.v1`; every field added after v1 is optional so old saves load.
- `adhdy/Goj/GojModels.swift`: `FocusSession`, `FocusLog`, `Mood`, `ListItem`, `Quest`, `SeasonalEvent`, `OutfitID`, `DayStatus`.
- `adhdy/Goj/GojComponents.swift`: shared pieces (`GojNav`, `SceneImage`, `PrimaryPill`, `OutlinePill`, `TextChip`, `ChoicePill`, `GojProgressBar`, `TimerRing`, `Eyebrow`, `ScreenSectionTitle`, `EditableList`, `ToolSheet`, `CloseButton`). Not named Components.swift because onboarding already has one.
- `adhdy/Goj/TodayView.swift`: the Today screen (`RoomHeader`, `SpeechBubble`, `AdventureCard`, `HabitCard`, `PawCheck`, `SectionTitle`, `EmptyToday`, `IconTile`, `RoundButton`).
- `adhdy/Goj/AddHabitView.swift`: Quick add (`AddHabitView(startSplit:)`), `TopRoundedShape`, `FlowLayout`.
- `adhdy/Goj/FocusView.swift`: Focus with Goj and `FocusTaskPicker`. `adhdy/Goj/RainSound.swift`: rain made in code.
- `adhdy/Goj/ToolsView.swift`: Brain tools, `BreatheView`, `BrainDumpView`, `FunMenuView`, `WindDownView`.
- `adhdy/Goj/QuestsView.swift`: event banner, daily quests, closet, `MoodCheckInView`.
- `adhdy/Goj/ProgressTab.swift`: wins this week, streak card, mood this month, stat tiles.
- `adhdy/Goj/Celebration.swift`: `Chime`, `ConfettiBurst`, `PawsBadge`.
- `adhdy/Goj/Goj.xcassets`: Goj poses (`Pose*`, `GojHead`, `GojWave`, `GojCheer`, `GojThink`), scenes (`Scene*`, `RoomEmpty`) and drawn `icon-*` icons. `adhdy/Goj/Sounds/chime.wav`.
- `design/goj/mockups/`: the approved screen designs (PNG). Match them.
- `design/goj/art/`: source art for scenes and poses.
- `design/goj/source/`: Python scripts that draw Goj (`coolcat.py`), icons (`icons.py`) and scenes (`scenes.py`). They use `rsvg-convert`; fix the hard-coded `/home/claude/...` paths before running.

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
