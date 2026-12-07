# Goj — ADHD-friendly habit app (iOS, SwiftUI)

Goj is a white cat with round black sunglasses. Users tick off tiny habits, Goj reacts, and they earn **paws**. Built for people with ADHD: little on screen at once, no shame, quick wins. Game features: paws and trips, Goj's closet (outfits bought with stars). The Tools and Quests tabs were removed by the owner on 2026-12-07.

## Tech
- SwiftUI, iOS 16+ code in an iOS 17 project, Xcode 16+. No third-party packages.
- State: one `ObservableObject` (`HabitStore`) injected with `.environmentObject`. Saved as JSON in `UserDefaults` (key `goj.habits.v1`); every field added after v1 is optional so old saves load.
- Images are in `adhdy/Goj/Goj.xcassets` (@3x PNGs). The chime is `adhdy/Goj/Sounds/chime.wav`; the Chore Wheel's tick and landing sounds are next to it.
- Font: **Nunito** (owner's pick, 2026-12-06), bundled in `adhdy/Theme/Fonts/` (Regular to Black, OFL licence) and registered at launch by `Theme.registerFonts()`. Always go through `Theme.font(size, weight)`; it falls back to the rounded system font.
- Build: `xcodebuild -project adhdy.xcodeproj -scheme adhdy -destination 'platform=iOS Simulator,name=iPhone 17' build`.

## Files
Goj lives inside the `adhdy` Xcode project (scheme `adhdy`). Onboarding, the paywall and Settings come from the older adhdy app; after onboarding `AdhdyApp` shows `GojRootView`. The project uses synced folders, so any file put under `adhdy/` is built automatically.
- `adhdy/Goj/GojRootView.swift`: `GojRootView`, `AppTab`, `GojTabBar` and `MeView`. Hides the tab bar while a focus session runs.
- `adhdy/Goj/HomeView.swift`: Home day view (`HomeView`, sky scene pieces, the chore chain: `ChainCard`, `ChainLinks`, `ChainMotion`, `ChainSparkle`; `DayPickerSheet`).
- `adhdy/Goj/AddHabitView.swift`: Quick add (`AddHabitView(startSplit:)`), `TopRoundedShape`, `FlowLayout`.
- `adhdy/Goj/HabitStore.swift`: habits, batches of 3, other days (`habits(on:)`, `isDone(_:on:)`), paws and trips, stars, streak with rest days, focus, parked thoughts, moods, brain-tool lists, quests, events, closet, saving.
- `adhdy/Goj/GojModels.swift`: `FocusSession`, `FocusLog`, `Mood`, `ListItem`, `Quest`, `SeasonalEvent`, `OutfitID`, `DayStatus`.
- `adhdy/Goj/GojComponents.swift`: shared pieces (`GojNav`, buttons, chips, progress, headers, `ToolSheet`, `SpeechBubble`, `IconTile`). Not named Components.swift because onboarding already has one.
- `adhdy/Goj/GojPet.swift`: Goj in Home's scene (`GojPet`): face frames, idle blinks and looks, petting.
- `adhdy/Goj/ChoreWheelView.swift`: Chore Wheel tab (`ChoreWheelView`, `ChoreActionView`, `Chore`, `WheelGlyph` tab icon); `SVGPath.swift` draws the design's SVG paths.
- `adhdy/Goj/FocusView.swift` (+ `RainSound.swift`, not reachable from the bar since 2026-12-07), `ProgressTab.swift` (Me), `Celebration.swift` (`Chime`, `ConfettiBurst`, `PawsBadge`), `ClosetView.swift` (`ClosetView`, `OutfitCard`, `StarsBadge`, `MoodCheckInView`), `BreatheView.swift` (`BreatheView`, `PressScale`).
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
- Tabs: **Home, Chores, Me** (Tools and Quests removed, Focus replaced by the Chore Wheel; owner, 2026-12-07). White bar, 96 pt tall including the home indicator area, soft top shadow, no border.
- Icons: `tab-<name>-on` (blue gradient) for the selected tab, `tab-<name>-off` (soft grey) for the rest, 28 pt.
- Selected tab: pale tile `#E6F4FF` (radius 18) behind icon and label, label `#1F6FB5` bold. Unselected labels `#5A7894` (the pack says `#A3B1C2`; darkened for 4.5:1 contrast).
- Chores: a white wheel glyph (`WheelGlyph`: circle, 10 slice lines, pointer) in a raised 62 pt circle (radial gradient `#8FD6FF` → `#3FA9F5`, 4 pt white ring, blue shadow), sticking up above the bar.

## Home (owner's references, 2026-12-07)
Top from the owner's Lovable reference (kept on purpose: owner, 2026-12-07); below it the **chore chain** from `design/chore-wheel/Home.dc.html`, on the same pale sky as the top (owner dropped the design's deep blue background, 2026-12-07). The cards keep the design's pink `#fbd8f6` and black check. Same data and saving as before (`currentBatch` / `habits(on:)`, `store.toggle`). The whole page scrolls. Top to bottom:
- **Status card:** one white shape (`StatusCardShape`): a tab on the left that flows into the bar below through a soft concave curve (GojHead avatar, "GOJ", streak "N days"); the bell "done / 3" pill on the right was removed (owner, 2026-12-07); under it a white bar with the **level bar** (31 pt tall, solid blue `#2F8FE0` fill on 70% blue track, "Lv.N" = trip + 1, "paws / 25" + paw) and a gift button (opens the gift when one is ready, otherwise the closet).
- **Scene:** pale sky (`SkyBackdrop`), clouds, sparkles, plant on the left, Goj (175 pt, `GojPet` in `GojPet.swift`) in the middle, Goj's line under it.
- **Goj** (owner, 2026-12-07; frames in `design/goj-frames/`, 510 x 540 @3x, same framing): `GojHomeIdle`, `GojHomeBlink`, `GojHomeSleepy`, `GojHomeLookL`, `GojHomeLookR`, `GojHomeEar`, `GojHomeHappy`, `GojHomeCheer`, stacked and swapped by opacity so nothing flickers. Keeps the breathing, shadow and cheer bounce from HomeView. Idle: every 2.2–4.4 s one action: blink 0.14 s (55%), double blink (13%), look left / right 1.4 s (11% each), ear 0.32 s (6%), sleepy 1.8 s (4%); skipped while cheering or petted. Tap ("Pet Goj"): happy face 1.5 s, light haptic, 0.6 s hop (squash, up 18 pt, land), three pink hearts rising 90 pt over 1.3 s; a new tap restarts it. The idle loop runs only while Home is on screen and the app is active. Reduce Motion: faces only, no hop or hearts. (A separate peeking cat at the bottom was tried and removed, 2026-12-07.)
- **Title row:** day title 40 pt black navy (tap to go back to today), white "Calendar" chip with a soft shadow (month picker; `#FF7A6B` dot until first opened).
- **Cards** (`ChainCard`): the whole card is the button ("Mark done: …" / "Mark not done: …"). `#fbd8f6`, 6 pt white border, radius 28, white glow plus a soft blue shadow (`#2F8FE0` 14%); resting tilts -2°, 1.5°, -1.5°, 2° repeating. Habit icon in a 48 pt white circle, title 18 pt heavy, check circle 30 pt (outline, then `#1c1c1e` with a white tick that pops 0.4 → 1.25 → 1 in 0.35 s; title struck through). Pressed: 95%, springs back.
- **Chains** (`ChainLinks`): two white chains with a thin blue shadow so they read on the pale sky, 56 pt in from each side, 64 pt tall and tucked 10 pt behind each card, so the gap is a 44 pt button ("Shake the chain under …").
- **Motion** (`ChainMotion` keyframes, eased out per segment, driven by `KickRotation` in a `TimelineView` from a start time, so a new tap restarts instead of queueing): a card tap swings that card (4°, -3°, 1.5°, 0 over 0.8 s, around a point 24 pt above its top centre) and jiggles the chains above and below it (10°, -8°, 5°, -2°, 0 over 0.9 s, around the top; left and right opposite). A chain tap jiggles it and swings both cards, without ticking. Directions flip on each trigger. Reduce Motion: no swing, jiggle, pop or press scale.
- Pale blue sparkles (`ChainSparkle`, `#9FD2FF`) by the first and last card. "N more later" is a white pill under the chain.
- A round blue **+** button (64 pt) floats centred above the raised Chores button and opens Quick add; at the end of the list it sits under the chain.
- **On tick:** `GojHomeCheer` + bounce, confetti, chime, haptic, "+5" flies to the level bar and the number counts up, Goj's line changes.

## Chore Wheel (owner's design, 2026-12-07)
Ported from `design/chore-wheel/Main.dc.html` and `Action.dc.html` (HTML sent in chat; not in the repo). It keeps its own colours (sky gradient `#4aa8f0` to white, badge `#4377f2`/`#6b93f5`, pink `#f0609f`, black `#1c1c1e` buttons, card `#fbd8f6`): owner's pick, outside the sky-blue family above.
- 10 chores in `Chore.all`. 3 spins per window; the 30-minute refresh starts at the window's first spin. Spins left, refresh time and done chores (`ChoreLog`) are saved in `HabitStore`.
- Spin 4.2 s ease-out (1.2 s with Reduce Motion), lands exactly on a random slice; 0.7 s later "Time to take action!" opens. Mark as Done logs the chore and closes after 1 s.
- Sound (owner, 2026-12-07, softened the same day because the first version was too loud and harsh): a muted sine "tup" (~520 Hz, 60 ms, volume 0.15) each time a slice passes the pointer, with a soft haptic bump (`Haptics.slice()`, `.soft` at 0.55), so both slow with the wheel; a mellow C5-E5-G5 chime (volume 0.25) plus the success haptic when it lands. Keep them soft: sine only, gentle attacks, no noise or bright overtones. `WheelSounds` in `Celebration.swift` (4 tick players so fast ticks overlap), files `Sounds/wheel_tick.wav` and `wheel_land.wav`, synthesized by `design/chore-wheel/sounds/make_wheel_sounds.py` (`wheel-sound-preview.wav` next to it is a full spin to listen to). Ambient session, so the silent switch mutes them.
- Motion: the spin is driven frame by frame (`SpinMotion` in a `TimelineView`), so the result bar shows the slice under the pointer live, with a selection haptic per slice. Sparkles twinkle (`.twinkle`). The action card pops in after the screen slides up. Reduce Motion: no twinkle, card just fades.
- Debug builds only (`#if DEBUG`): a reset arrow at the top right calls `store.resetWheel()` (3 spins, no countdown) for testing. Not in release builds.
- The cat on the action screen is the owner's `cat_peek.png` (asset `CatPeek`, copy in `design/chore-wheel/`).

## Habits rules
- 3 habits visible at once; ticked ones stay; next 3 appear when all 3 are done.
- Ticking: Goj cheers (swap to `GojHomeCheer` + bounce), confetti, soft chime, success haptic, "+5 paws" flies to the level bar, Goj's line changes.
- +5 paws per habit, 25 paws finish a trip; one missed day a week is a rest day and keeps the streak.

## Accessibility
- Touch targets ≥ 44 pt. Every icon-only button has an `accessibilityLabel` (the + button says "Add a habit"). Text keeps 4.5:1 contrast on its background. Dynamic Type must not break the cards.
- `Theme.font` scales with Dynamic Type; pass `scales: false` only where the size already comes from `@ScaledMetric` or the layout can't grow (tab bar, onboarding). Text pinned to art (Home's scene, the Focus glass bar) is capped with `.dynamicTypeSize(...)`. Secondary text is `#5A7894` (4.6:1 on white).
- Reduce Motion: no breathing, bounce, drifting sparkles or "+5" flight.
- Don't redraw or regenerate the art; use the assets as given. Drawn icons only, never emoji. Don't copy any other app's screens or characters.
