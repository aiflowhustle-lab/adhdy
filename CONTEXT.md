# Mei: start here

Read this first in a new chat, then open only the parts of `CLAUDE.md` your task needs. `CLAUDE.md` is the full history and the rules for every screen; where two parts disagree, the newer date wins. Written 2026-12-24.

## What Mei is

An iPhone habit app for people with ADHD (SwiftUI, iOS 17+, no outside packages, no account). Mei is a white cat with round black sunglasses. People tick small goals, Mei reacts, they earn **paws** (Mei travels a map) and **stars** (clothes and room pieces). Little on screen, no guilt, quick wins. The app was called Goj and before that adhdy: code names, saved keys and picture names still say `Goj` and `adhdy`, and that is fine. Text people read says Mei.

Version 1.0 (build 2) has not been submitted to the App Store yet.

## What is in it

- **Welcome:** pick Mei's colour (then the "first tick" celebration), she or he, nickname, your name, six short questions, five "Do you relate?" picture cards, a plan made from the answers, when Mei says hi, then the paywall once.
- **Home:** Mei in a room that follows the time of day, today's goals three at a time, tiny steps, low energy day, tick yesterday, mood check-in, Mei's jar (notes), Sit with Mei (focus timer).
- **Quests:** the Quest Wheel and the scratch card, three turns a day.
- **Me:** profile, streak, closet, room, journey, mood month, insights, good things, keepsakes. Settings is behind the menu icon on Home.
- **Also:** widgets, Lock Screen timer, kind reminders, a copy of progress in the person's own iCloud (moods left out).
- **Mei Plus:** $39.99 a year or $6.99 a month. Free: five goals and everything for looking after yourself. Plus: no goal limit, extra and monthly outfits and room pieces, twice the stars, one shop piece at half price a day, 45 and 60 minute focus.

## What the owner wants

- Top quality, calm and premium. Look at top apps (Finch most of all) for ideas, but never copy their words, art or layout one to one.
- **Only the app's own colours:** periwinkle blues and white, gold only for paws and stars. No yellow or new colour, no black text. Names are in `Theme.swift`.
- **Plain, short words.** People tick a "goal", never a "habit". No guilt, no slang, no emoji.
- **Animations are what they love most.** The level to reach is the "first tick" after picking the cat (`MeiChosen.swift`). Mei should never stand still while waiting.
- **Vibration, not sounds.** Strong taps (`Haptics.typeTick()`); don't add new sounds.
- Strong ideas only. They cancelled these, so don't bring them back unasked: breathing, tiny pets, focus sounds, a knitted blanket, rows under the paywall pictures, Mei on the Free and Plus page.
- When art is needed: one polished prompt in one code block, with the zip of reference pictures named beside it. They make the art in Claude Duet.
- Finished, tested work goes into the local branch without asking. **Push, merge or a pull request only when they say so.**
- Short, simple answers with a picture of the result. Say what was not checked.

## Where things are

| What | Where |
|---|---|
| Home, tabs | `adhdy/Goj/Home*.swift` (one file for each job, see CLAUDE.md), `GojRootView.swift` |
| All saved data and rules | `adhdy/Goj/HabitStore.swift`; the save's fields in `HabitSave.swift`, the streak in `TickHistory.swift` |
| Animation maths | `adhdy/Goj/Motion.swift` |
| Mei drawn from parts | `GojHomeRig.swift`, `GojPet.swift`, `GojCoat.swift` |
| Colours, fonts | `adhdy/Theme/Theme.swift` |
| Welcome | `adhdy/Onboarding/` |
| Paywall, Mei Plus | `PaywallView.swift`, `TrialTimeline.swift`, `MeiPlus.swift` |
| Celebrations | `MeiChosen`, `DayDone`, `QuestDone`, `SliceCatch`, `StreakPush`, `GojMoment`, `DailyMoodMoment`, `GoodThingGarden` |
| Open any screen for a picture | `DebugScreens.swift` (`-debug.open home`, `paywall`, `streak` ...) |
| Widget and Lock Screen | `GojWidget/` |
| Tests | `adhdyTests/` |
| Art, prompts, pictures | `design/` |

## Build and test

```bash
xcodebuild -project adhdy.xcodeproj -scheme adhdy -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' build
```

For the tests use the same line with `test`. There are 168 (numbers of 2026-12-26). The purchase test (`MeiPlusTests`) works on iOS 27, not on 26.5, and often hangs the first time on a simulator that was just started: stop it and run it again. Use a simulator of your own; others may belong to another chat.

The owner's iPhone is 375 pt wide. Look at the paywall at that size: `-debug.open paywall -goj.plus.demo YES -debug.paywallPage 3 -debug.width 375 -debug.height 734`. Look at an iPhone SE too.

Every change: a note in `CLAUDE.md` (what, why, what was not checked) and its own commit. Any new celebration goes in `AnimationLabView.Item`.

## Where the work stands (2026-12-26)

- Working branch: `claude/project-thread-no3vif`. It is ahead of `step-1-foundation`, the default branch.
- **Tidier code (2026-12-26):** in the main version on GitHub since 2026-12-26, with the full welcome. Not yet tried on a real iPhone. Nothing changes for a person using the app. See "Tidier code, same app" in CLAUDE.md.
- **Newest visible work (2026-12-26), waiting for the owner's verdict:** Home after six reviews ("fix all"): celebrations that can't get lost, Undo, a finished three that stays, a clearer middle, Mei acting each tick, a bed at night (no walks on Home: the owner had them removed). See "Home after six reviews" in CLAUDE.md. Left for the owner: whether goals from the welcome count among the five free ones.
- **Before that (2026-12-25), waiting for the owner's verdict on a real iPhone:** the journey map as a world (Mei waddles along the paws earned on her own painted feet, never drawn legs, runs to places, arrives, then the gift), and Mei's garden (the good things grow in a garden you walk through, opened from a living card on Me; since the evening in the map's colours, every flower its own, easier to swipe, and each of the first seven brings something that stays). The same day Home was fixed: on iOS 27.2 it did not show a tick.
- **Before that:** the paywall. Home's own blue (`Theme.bluePage`), one bold title a page, short rows, two wide plan cards where only a white border shows the picked one, "Best deal" on the yearly plan. Before that: the paper flower garden on Good things, Mei taking the slice off the wheel, the mood of the day.
- "Say hello to a friend" was taken out on 2026-12-26 (in git, can come back in an update).

### Before sending it to Apple

A practice review on 2026-12-24 found the app close to ready ([full report](https://claude.ai/artifact/BW2FP5jB44QbWELr9q8uCy), private to the owner). The owner said yes on 2026-12-26 and its points about paywall words, iCloud, prices, Start over and the hidden hello cards are done (see "Ready for Apple" in CLAUDE.md). Left: **the store screenshots show an older app. Retake them last.**

**Very last step before sending:** take out the testing tools (`BuildInfo.isTesting`, Test animations, Preview onboarding, the reset arrow). The owner uses them and wants them kept until then.

### Only the owner can do these

- Free offers in App Store Connect: 1 week on yearly, 3 days on monthly. Until then the paywall shows no free days.
- Publish the new privacy, help and terms texts.
- Try the app on a real iPhone: vibration, smoothness, a real purchase.
- Make the GitHub repository private.

### Ideas waiting for an answer

- **"Phone down, Mei up":** lay the phone face down, it purrs, a focus round starts, and turning it over shows what Mei dreamed. Don't build it before a yes.
- A bigger thank-you after buying Mei Plus, "Your week with Mei", and the second map opening could get full animations.
- New monthly art is needed before December 2027.
