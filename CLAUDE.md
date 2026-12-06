# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws** that move Goj along an adventure. The app is built for people with ADHD: little on screen at once, no shame, quick wins.

## Tech
- SwiftUI, iOS 16+ code in an iOS 17 project, Xcode 16+. No third-party packages.
- State: one `ObservableObject` (`HabitStore`) injected with `.environmentObject`. Saved as JSON in `UserDefaults` (key `goj.habits.v1`).
- Images are in `adhdy/Goj/Goj.xcassets` (@3x PNGs). The chime is `adhdy/Goj/Sounds/chime.wav`.
- Font: **Nunito** (owner's pick, 2026-12-06), bundled in `adhdy/Theme/Fonts/` (Regular to Black, OFL licence) and registered at launch by `Theme.registerFonts()`. Always go through `Theme.font(size, weight)`; it falls back to the rounded system font.

## Files
Goj lives inside the `adhdy` Xcode project (scheme `adhdy`, iOS 17 target; Goj code stays iOS 16 friendly where it can). Onboarding, the paywall and Settings come from the older adhdy app; after onboarding `AdhdyApp` shows `GojRootView`. The project uses synced folders, so any file put under `adhdy/` is built automatically.
- `adhdy/Goj/GojRootView.swift`: `GojRootView`, `AppTab`, full-width `GojTabBar` (Home, Tools, Focus = Goj's head in the middle, Quests, Me) and `MeView` (progress + Settings gear). Hides the tab bar while a focus session runs.
- `adhdy/Goj/HomeView.swift`: Home = Goj's cloud house. `RoomLayout` (reads `adhdy/Goj/Rooms/room-bedroom.json`), swipeable room, Goj layer (idle/blink/cheer), object buttons and `RoomTag`s, `EdgeArrow`, top bar pills, drawer pill, `RoomListSheet` (all objects as a list, for VoiceOver), `pinned(at:)`.
- `adhdy/Goj/TaskDrawer.swift`: the pull-up task drawer (`TaskDrawer`, `DrawerHabitCard`, `PawButton`, `DrawerSection`).
- `adhdy/Theme/Theme.swift`: colours, pastel tiles, `Theme.font`, `.card()`, and the outline style `.outlined(_:fill:edge:)` (`.card`, `.pill`, `.round`, `.tag`, `.tile(r)`). `Color(hex:)` and `Haptics` live in `adhdy/Theme/OnboardingTheme.swift`.
- `adhdy/Goj/HabitStore.swift`: habits, batches of 3, paws and trips, stars, streak with rest days, focus sessions and logs, parked thoughts, moods, brain-tool lists, quests, events, closet, saving. Saved as JSON in `UserDefaults` under `goj.habits.v1`; every field added after v1 is optional so old saves load.
- `adhdy/Goj/GojModels.swift`: `FocusSession`, `FocusLog`, `Mood`, `ListItem`, `Quest`, `SeasonalEvent`, `OutfitID`, `DayStatus`.
- `adhdy/Goj/GojComponents.swift`: shared pieces (`GojNav`, `SceneImage`, `PrimaryPill`, `OutlinePill`, `TextChip`, `ChoicePill`, `GojProgressBar`, `TimerRing`, `Eyebrow`, `ScreenSectionTitle`, `EditableList`, `ToolSheet`, `CloseButton`). Not named Components.swift because onboarding already has one.
- `adhdy/Goj/TodayView.swift`: the old Today screen, no longer shown (Home replaced it); its small pieces are still used elsewhere (`RoomHeader`, `SpeechBubble`, `AdventureCard`, `HabitCard`, `PawCheck`, `SectionTitle`, `EmptyToday`, `IconTile`, `RoundButton`).
- `adhdy/Goj/AddHabitView.swift`: Quick add (`AddHabitView(startSplit:)`), `TopRoundedShape`, `FlowLayout`.
- `adhdy/Goj/FocusView.swift`: Focus with Goj and `FocusTaskPicker`. `adhdy/Goj/RainSound.swift`: rain made in code.
- `adhdy/Goj/ToolsView.swift`: Brain tools, `BreatheView`, `BrainDumpView`, `FunMenuView`, `WindDownView`.
- `adhdy/Goj/QuestsView.swift`: event banner, daily quests, closet, `MoodCheckInView`.
- `adhdy/Goj/ProgressTab.swift`: wins this week, streak card, mood this month, stat tiles.
- `adhdy/Goj/Celebration.swift`: `Chime`, `ConfettiBurst`, `PawsBadge`.
- `adhdy/Goj/Goj.xcassets`: Goj poses (`Pose*`, `GojIdle`, `GojBlink`, `GojCheer`, `GojHead`, `GojWave`, `GojThink`), `RoomBedroom`, `tab-*` icons, scenes (`Scene*`, `RoomEmpty`) and drawn `icon-*` icons. `adhdy/Goj/Sounds/chime.wav`.
- `design/goj/house/`: the cloud house package: `mockups/` (Home, drawer, tab bar; these win over the older mockups for Home and the tab bar), `room-bedroom.json` (master copy; the app bundles `adhdy/Goj/Rooms/room-bedroom.json`), `source/`, and the package's own `CLAUDE-cloud-house.md`.
- `design/goj/mockups/`: the approved screen designs (PNG) for the other screens. Match them.
- `design/goj/art/`: source art for scenes and poses.
- `design/goj/source/`: Python scripts that draw Goj (`coolcat.py`), icons (`icons.py`) and scenes (`scenes.py`). They use `rsvg-convert`; fix the hard-coded `/home/claude/...` paths before running.

## Design rules (decided with the owner)
- Colours: walls/page `#D0FCFF` → `#F2FEFF`, page `#F2FDFF`, white cards, main blue `#3FA9F5` (buttons, check, "Up next"), pale sky `#E3F3FF` (selected tiles), text navy `#1F3A5C`, secondary `#5A7894`, link blue `#1F6FB5`. Don't add colours outside these (older screens still use the pastel tiles in `Theme`).
- Outline style: cards, chips, pills, labels and buttons have a navy `#1F3A5C` border (~2–2.5 pt) and a solid light-blue edge underneath `#A9D4FF` (0 blur, y offset 3–5 pt). No blurry grey shadows on these. The tab bar is the exception: white, no outline, soft blurred shadow.
- Goj's voice: chill and cool, short. "No rush. One thing. You got this." Never pushy, never guilt.
- Points are **paws** (paw-print icon). +5 per habit. 25 paws finish a trip; a finished trip gives a gift.
- Keep all game features: paws, Goj's adventure, daily quests, seasonal events, Goj's closet (outfits bought with stars).
- Home = Goj's cloud house: a room you swipe left and right (~3 screens), opening on Goj (`startOffsetX`). Only Bedroom is unlocked; the room pill shows a dot per room and a lock on locked ones. Streak and paws pills top right. Tappable objects with outlined name tags; small round arrows at the edges. Goj is a separate layer (idle, blink, cheer) with a speech bubble.
- Today's habits live in a pull-up drawer: closed = "3 tiny things" pill above the tab bar; open = sheet with **3 habits at once**, grouped Morning / Afternoon / Evening, "N more waiting for later", room dimmed. Ticked cards stay (crossed out, blue check); the next 3 show once all 3 are done.
- Ticking: Goj cheers and jumps, confetti, soft chime, success haptic, "+5 paws" by the paws pill, bubble changes.
- Tab bar: Home, Tools, Focus (GojHead in a blue circle, lifted a little), Quests, Me. Full-width, edge-to-edge bar in pale sky `#D0FCFF` (runs under the home indicator), thin `#A9D4FF` line on top, no floating white card. Big full-colour `tab-*` icons with labels under them; selected tab gets a soft white rounded tile (radius 20) and a `#1F6FB5` label, unselected labels `#5A7894`. (Replaced the floating white option A bar on 2026-12-05 at the owner's request.)
- Missing a day is never punished: one missed day a week becomes a rest day and keeps the streak.
- Focus screen hides the tab bar.
- Every screen has Goj in a pose that fits it. Drawn icons only (`icon-*`, `tab-*`), never emoji. Don't redraw or regenerate the art; use the assets as given.
- Touch targets at least 44 pt. Every object and icon-only button has an `accessibilityLabel`. VoiceOver users can reach every room object without swiping (the Bedroom pill opens a list). Dynamic Type must not break the drawer. `Theme.font` scales with Dynamic Type; pass `scales: false` only where the size already comes from `@ScaledMetric` (drawer) or the layout can't grow (tab bar, onboarding). Art-pinned text (room tags, Goj's bubble, the Focus glass bar) is capped with `.dynamicTypeSize(...)`. Secondary text is `#5A7894` (4.6:1 on white).
- Don't copy any other app's screens or characters. Goj and all art here are original.
