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
- `adhdy/Goj/HomeView.swift`: Home day view (`HomeView`, scene pieces, the chore chain: `ChainCard`, `ChainLinks`, `Keyframes`, `ChainSparkle`; `StatusBarCover`, `DayPickerSheet`).
- `adhdy/Goj/AddHabitView.swift`: Quick add (`AddHabitView(startSplit:)`), `TopRoundedShape`, `FlowLayout`.
- `adhdy/Goj/HabitStore.swift`: habits, batches of 3, other days (`habits(on:)`, `isDone(_:on:)`), paws and trips, stars, streak with rest days, focus, parked thoughts, moods, brain-tool lists, quests, events, closet, saving.
- `adhdy/Goj/GojModels.swift`: `FocusSession`, `FocusLog`, `Mood`, `ListItem`, `Quest`, `SeasonalEvent`, `OutfitID`, `DayStatus`.
- `adhdy/Goj/GojComponents.swift`: shared pieces (`GojNav`, buttons, chips, progress, headers, `ToolSheet`, `SpeechBubble`, `IconTile`). Not named Components.swift because onboarding already has one.
- `adhdy/Goj/WeekStrip.swift`: Home's week strip (`WeekStrip`, `DayColumn`).
- `adhdy/Goj/GojPet.swift`: Goj in Home's scene (`GojPet`): face frames, idle blinks and looks, petting.
- `adhdy/Goj/ChoreWheelView.swift`: Chore Wheel tab (`ChoreWheelView`, `ChoreActionView`, `Chore`, `WheelGlyph` tab icon); `WheelCat.swift` holds the cat beside the wheel (`WheelCat`) and the action screen's blinking cat (`PeekCat`); `SVGPath.swift` draws the design's SVG paths.
- `adhdy/Goj/ChoresView.swift`: the Chores tab (`ChoresView`): a Wheel | Scratch switch over `ChoreWheelView` or `ScratchCardView`. `adhdy/Goj/ScratchCardView.swift`: the Lucky Paw scratch card (`ScratchCardView`, `ScratchProgress`).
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
- Icons: `tab-<name>-on` for the selected tab, `tab-<name>-off` (desaturated) for the rest, 28 pt. Home uses the owner's house icon (2026-12-07; `design/icons/home-original.png`, cut out of its baked-in checkerboard by `design/icons/cut_icons.py`, art unchanged).
- Selected tab: pale tile `#E8EDFE` (radius 18) behind icon and label, label `#3D5AD6` bold. Unselected labels `#5A7894` (the pack says `#A3B1C2`; darkened for 4.5:1 contrast).
- Chores: the owner's wheel icon (`tab-chores`, from `design/icons/wheel-original.png` via the same script) at 28 pt in line with Home and Me, same tile and label (owner, 2026-12-08; the raised circle is gone). One picture, greyed (saturation 0.15) when not selected.

## Home (periwinkle polish, owner approved 2026-12-07)
Replaced the chore chain after the owner compared Home with Finch and found it "off and cheap". Same data and saving (`currentBatch` / `habits(on:)`, `store.toggle`). The whole page scrolls; a `StatusBarCover` keeps content from scrolling under the clock. Top to bottom:
- **Page:** periwinkle `Theme.peri` `#6C8CF5` (top `periLight` `#86A2F8`), also behind the Chore Wheel. White cards, navy text on white, white text on the page. One accent for buttons and progress (`Theme.action` `#3D5AD6`), one for paws (`Theme.paw` `#FFB43C`), green `#2FBF71` for done, pink only in small accents.
- **Streak label:** "N day streak" (white paw + 14 pt heavy white + chevron) above the week strip. The status card at the top was removed (owner, 2026-12-08).
- **Week strip** (`WeekStrip.swift`, mockups in `WeekStrip/Mockups/`): 8 pt under the streak label, frosted container (white 18%, radius 26, 1 pt white 28% border), 104 pt tall, 14 pt side margins. The 5 days before today, today and tomorrow. Tiles 42 x 72, radius 14, date on top, Goj's head (`GojDayPleased` / `GojDayMissed` / `GojDayFuture`, 50 pt wide) cut off at the bottom. Done (a habit ticked, `store.wins(on:)`): blue gradient + sparkle; today: lighter blue + 2.5 pt white ring; missed and future: white 22%. The streak label (with a chevron) and the strip are one button that opens the streak screen.
- **Scene:** clouds and sparkles in white on the periwinkle, a soft floor under Goj, plant on the left, Goj (`GojPet`, 140 x 148 pt: 20% smaller than the first 175, owner 2026-12-08; scene 172 pt tall) in the middle, Goj's line under it in white.
- **Level bar** under Goj's feet (owner, 2026-12-08): a 270 pt row, tucked 16 pt into the scene's bottom: a frosted capsule (white 18%, 1 pt white 28% edge, 32 pt tall) with "Lv.N" (trip + 1), a 10 pt white bar on a white 30% track (paws toward the 25-paw trip), "paws/25" + gold paw (the "+5" flies here); then the gift as a 32 pt white circle (44 pt touch area; gift when one is ready, otherwise the closet). Goj's line sits under it.
- **Goj** (frames in `design/goj-frames/`): `GojHomeIdle`, `Blink`, `Sleepy`, `LookL`, `LookR`, `Ear`, `Happy`, `Cheer`, stacked and swapped by opacity. Breathing, shadow and cheer bounce from HomeView. Idle every 2.2–4.4 s: blink (55%), double blink (13%), look left / right 1.4 s (11% each), ear (6%), sleepy 1.8 s (4%); skipped while cheering or petted. Tap ("Pet Goj"): happy 1.5 s, light haptic, 0.6 s hop, three pink hearts. Idle runs only while Home is on screen and the app is active. Reduce Motion: faces only.
- **Title row:** day title 38 pt black white (tap to go back to today), white "Calendar" chip (month picker; `#FF7A6B` dot until first opened).
- **Chore chain** (owner brought it back the same day, with tighter gaps): `ChainCard`s, white (owner, 2026-12-07), radius 28, soft periwinkle shadow, resting tilts -2°, 1.5°, -1.5°, 2° repeating. The whole card is the button ("Mark done: …"). Habit icon in a 48 pt circle on its pastel tile, title 18 pt heavy navy, a chunky 40 pt check: pressed-in well (`checkWell` with an inner shadow), then green `#2FBF71` with a white tick that pops 0.4 → 1.25 → 1; title struck through and muted. Pressed: 95%. No time-of-day sections (the chain runs through all cards).
- **Chains** (`ChainLinks`): two short white chains (two interlocking links) 56 pt in from each side, 50 pt tall and tucked 13 pt behind each card, so cards sit 24 pt apart; the gap is a button ("Shake the chain under …").
- **Motion** (`Keyframes`, driven by `KickRotation` in a `TimelineView`, a new tap restarts): a card tap swings that card (4°, -3°, 1.5°, 0 over 0.8 s, around a point 24 pt above its top) and jiggles the chains next to it (10°, -8°, 5°, -2°, 0 over 0.9 s; left and right opposite). A chain tap jiggles it and swings both cards, without ticking. Reduce Motion: no swing, jiggle, pop or press scale. White sparkles by the first and last card.
- "N more later" is a white pill; **"Add a goal"** (a pressed-in row on the page, white + tile) ends the list and opens Quick add. No floating + button.
- **On tick:** `GojHomeCheer` + bounce, confetti, chime, haptic, "+5" flies to the level bar and the number counts up, Goj's line changes.

## Streak screen (owner, 2026-12-08)
`StreakView.swift`, a full-screen cover from Home's streak label and week strip. Inspired by a reference the owner sent, in our periwinkle: close X and share at the top, a white cat-paw badge (`StreakBadge`, `PawShape`: blue beans, white tick on the big pad; owner, 2026-12-08) beside the big streak number and "day streak!", Goj's line, "Longest: N days" (`store.longestStreak`), a frosted Rest day card (1/1 this week, glossy moon) in place of the reference's repair items, `GojPeek` peeking over a white hill, then a Monday-first month calendar on white: kept days (ticked or the rest day) in the same week join into a blue pill, rest days get a small moon, today is a small paw with the date on its big pad. Month arrows go back to the first month used.

## Chore Wheel (owner's design, 2026-12-07)
Ported from `design/chore-wheel/Main.dc.html` and `Action.dc.html` (HTML sent in chat; not in the repo). Colours: periwinkle gradient to white behind it (2026-12-07), badge `#3D5AD6`/`#5873E3`, pink pointer `#f0609f`, pale periwinkle result band, black `#1c1c1e` buttons, white action card.
- 10 chores in `Chore.all`. 3 spins per window; the 30-minute refresh starts at the window's first spin. Spins left, refresh time and done chores (`ChoreLog`) are saved in `HabitStore`.
- Spin 4.2 s ease-out (1.2 s with Reduce Motion), lands exactly on a random slice; 0.7 s later "Time to take action!" opens. Mark as Done logs the chore and closes after 1 s.
- Sound (owner, 2026-12-07, softened the same day because the first version was too loud and harsh): a muted sine "tup" (~520 Hz, 60 ms, volume 0.15) each time a slice passes the pointer, with a soft haptic bump (`Haptics.slice()`, `.soft` at 0.55), so both slow with the wheel; a mellow C5-E5-G5 chime (volume 0.25) plus the success haptic when it lands. Keep them soft: sine only, gentle attacks, no noise or bright overtones. `WheelSounds` in `Celebration.swift` (4 tick players so fast ticks overlap), files `Sounds/wheel_tick.wav` and `wheel_land.wav`, synthesized by `design/chore-wheel/sounds/make_wheel_sounds.py` (`wheel-sound-preview.wav` next to it is a full spin to listen to). Ambient session, so the silent switch mutes them.
- Motion: the spin is a Core Animation rotation (`SpinningWheel`, a `UIViewRepresentable`: the slices are drawn once into a picture with `ImageRenderer`, and a `CABasicAnimation` with the design's curve turns that layer), so it runs in the system's render server and nothing in the app is redrawn per frame. `SpinMotion` holds the same curve in code; a 30 fps `TimelineView` around the result bar only uses it to show the slice under the pointer. Sparkles twinkle (`.twinkle`). The action card pops in after the screen slides up. Reduce Motion: no twinkle, card just fades.
- Ticks and bumps: one per slice change, but at most one every 60 ms (`TickGate`), because at full speed several slices pass per frame. `Haptics.prepareSlice()` wakes the haptic engine on appear and at spin start.
- Testing builds only (`BuildInfo.isTesting`: debug builds and TestFlight, never the App Store build): a reset arrow at the top right calls `store.resetWheel()` (3 spins, no countdown).
- Keep it smooth: never put the wheel back inside a per-frame `TimelineView`, and keep heavy drawing out of the one around the result bar.
- The cat on the action screen is the owner's `cat_peek.png` (asset `CatPeek`, copy in `design/chore-wheel/`), same size and place. `PeekCat` (in `WheelCat.swift`) adds a 0.14 s blink every 2.2–4.4 s (15% double) and, on a tap, a deep blush for 2 s that still blinks (`PeekBlink`, `PeekBlush`, `PeekBlushBlink` from `design/chore-wheel/cat-frames/`); another tap extends it.
- **The cat beside the wheel** (owner, 2026-12-08; additive, behaviour from `design/chore-wheel/Spin.dc.html`, art `design/chore-wheel/spin-cat/` as `SpinCat*` assets). `wheelStage` in `ChoreWheelView` is a 390 x 310 pt stage scaled to the screen: the same `WheelStack` at 66% with its centre at (259, 165), and `WheelCat` (160 pt, at 4, 138) at its lower left with a white bubble above ("Let's spin!"). Idle: 2.8 s sway; every 2–4.2 s blink (50%), double blink (12%), `LookW` 1.3 s (16%), `LookU` 1.1 s (12%), ear 0.32 s (10%). Tap ("Pet the cat"): `Shy` 0.9 s then `Shy2` 0.9 s, a wiggle, three hearts, "Hehe~ stop it!"; ignored while spinning. Spin: `Reach` 0.38 s ("Wheee!"), then `Push` as the unchanged spin starts; 0.32 s later the stage zooms to 1.2x with the wheel centred (it stays inside its 310 pt, above the result bar) while the cat slides 240 pt left and fades with the bubble. 0.6 s after the landing chime it zooms back and the cat returns on `Cheer` with a hop ("Yay!"); 1.1 s later the action screen opens (so 1.7 s after landing, was 0.7). `busy` (spinning, cat not idle, or zoomed) disables Spin and Reset. Timers stop when the screen is hidden, covered by the action screen or the app is in the background. Reduce Motion: faces and bubble only, no sway, wiggle, hearts, hop, slide or zoom.

## Lucky Paw scratch card (owner, 2026-12-08)
Additive, beside the Chore Wheel; reference `design/chore-wheel/Scratch.dc.html` (layout only, our periwinkle colours). The wheel is untouched; `ChoreBackground`, `ChoreResultBar`, `BigTitle` and `WheelCat` are shared.
- **Switch:** `ChoresView` puts a frosted capsule "Wheel | Scratch" in its own row at the top (`safeAreaInset`); the choice is saved in `@AppStorage("goj.chores.mode")`, Wheel by default.
- **Layout:** a 390 x 330 pt stage scaled to the screen. `WheelCat` (150 pt) on the left with its bubble; the card on the right, 226 x 300, white edge with radius 12, pink `#FBD8F6` inside, tilted 2°, soft white glow. Under the silver: "You got", the chore icon in a white circle, the chore sentence, a gold "+N paws" pill. Silver layer (212 x 286, radius 5): grey gradient, paw, "SCRATCH ME!", "Lucky Paw card", which fade after 6% is scratched.
- **Scratching:** a `DragGesture` adds strokes; a `Canvas` mask with `.destinationOut` erases the silver (44 pt round line, so a 22 pt brush radius). `ScratchProgress` counts hidden sample points (stepped every 6 pt along the drag) only to know when 55% is cleared. Then: the rest fades, sparkles burst, success haptic, the wheel's landing chime. "Reveal it for me" does the same at once.
- **Cat:** idle "Scratch it!"; while scratching `LookW` and "Ooh, what is it?"; finger lifted early "Keep going!"; on reveal `Cheer` with a hop and "Yay!"; petting as on the wheel.
- **After:** the result bar shows the chore ("What will it be?" before). 1.7 s after the reveal the wheel's `ChoreActionView` opens; Mark as Done logs a `ChoreLog` and adds the card's bonus paws (`store.finishScratchChore`). The button then reads "New card (x/3)" or "No cards left".
- **Saved in `HabitStore`:** `scratchCardsLeft`, `scratchRefreshAt`, `scratchCard` (chore, bonus 5/10/10/15/20, revealed). 3 cards per 30 minutes, own counter, the countdown starts at the window's first card (the first card on screen counts as one). A new card never repeats the last chore. Testing builds have a reset arrow (`store.resetScratch`).
- Reduce Motion: scratching and faces stay; no sway, hop, hearts or sparkle burst.

## Habits rules
- 3 habits visible at once; ticked ones stay; next 3 appear when all 3 are done.
- Ticking: Goj cheers (swap to `GojHomeCheer` + bounce), confetti, soft chime, success haptic, "+5 paws" flies to the level bar, Goj's line changes.
- +5 paws per habit, 25 paws finish a trip; one missed day a week is a rest day and keeps the streak.

## Accessibility
- Touch targets ≥ 44 pt. Every icon-only button has an `accessibilityLabel` (the "Add a goal" row says "Add a goal"). Text keeps 4.5:1 contrast on its background. Dynamic Type must not break the cards.
- `Theme.font` scales with Dynamic Type; pass `scales: false` only where the size already comes from `@ScaledMetric` or the layout can't grow (tab bar, onboarding). Text pinned to art (Home's scene, the Focus glass bar) is capped with `.dynamicTypeSize(...)`. Secondary text is `#5A7894` (4.6:1 on white).
- Reduce Motion: no breathing, bounce, drifting sparkles or "+5" flight.
- Don't redraw or regenerate the art; use the assets as given. Drawn icons only, never emoji. Don't copy any other app's screens or characters.
