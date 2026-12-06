# Prompt to paste into Claude Code

Before pasting: copy everything in this folder (CLAUDE.md, Design/, Assets/) into your Goj Xcode project folder, replacing the older CLAUDE.md and Design folder. Then open Claude Code in that folder and paste everything below the line.

---

You're working on **Goj**, an ADHD-friendly habit app for iOS in SwiftUI (iOS 16+, no third-party packages). The visual design has been upgraded to a polished, premium "soft" style with a simple Home. Read `CLAUDE.md` first — it is the source of truth and replaces older notes (ignore anything earlier about a swipeable room or a pull-up drawer). The bar for this work is "looks like a top App Store app", not "a generic template".

**First**
1. Read `CLAUDE.md`, every Swift file in the project, and look at every PNG in `Design/mockups/`. The HTML mockup sources in `Design/source/mockup-*.py` have the exact sizes, colours and spacing — use them when a value isn't in `CLAUDE.md`.
2. Add every folder in `Assets/` to `Assets.xcassets`, replacing assets with the same name. Remove old assets that are no longer used (`RoomScene`, `RoomEmpty`, `GojWave`, `GojCheer`, `GojThink` and the old `tab-home`, `tab-tools`, `tab-quests`, `tab-me` sets) once nothing references them.
3. Build (`xcodebuild -scheme Goj -destination 'platform=iOS Simulator,name=iPhone 15' build`, or the nearest simulator) and fix any errors before changing anything. Tell me what you fixed.

**Keep:** `HabitStore` (habits, batches of 3, paws, trips, streak with rest days, saving), `Celebration.swift` (chime, haptics, confetti, paws badge) and the Quick add sheet's logic (restyle it to match).

**Build one step at a time. After each step: build, run in the simulator, take a screenshot, compare it side by side with the matching mockup, and fix differences before moving on.**

1. **Design system** — rewrite `Theme` for the polished style: page gradient, accent gradient, text colours, type scale (44/34/26/16/13), card style (radius 30, soft blue shadow, no border), glass capsule, primary and secondary capsule buttons, glossy icon helper (`Image("glossy-…")`). Put them in `Theme.swift` and `Components.swift`.

2. **Tab bar** — Home, Tools, Focus (raised Goj head), Quests, Me with `tab-*-on/off` icons and the pale selected tile. The Focus screen hides the tab bar.

3. **Home** (`Goj-Home.png`) — replace the current Today screen with the simple day view described in `CLAUDE.md`: "◀ Today ▶" day switcher (add a selected date to the store or view; past days read-only), "Add habit" capsule (opens Quick add), calendar button (simple month picker sheet), the hero sky scene drawn in SwiftUI (gradients, blurred cloud bars, sparkles, glow) with `GojHomeIdle`, `HomePlant` and the paws counter, Goj's line, and the "3 tiny things" card driven by `HabitStore`'s current batch. Idle life (Goj breathing, tail sway, drifting sparkles) and the full tick celebration (`GojHomeCheer` bounce, confetti over the scene, chime, haptic, "+5" floating to the paws counter which counts up). Respect Reduce Motion.

4. **Quick add** — restyle the existing sheet to the polished style (white sheet, radius 34, glossy icons, gradient primary button). Keep its logic.

5. **Tools** (`Goj-Tools.png`) — title and subtitle, the blue "Stuck? Start with Goj for 2 minutes" card with `GojPoint` sitting on it (Start → Focus with 2 minutes), then the bento grid: Mood (not-yet state with `GojEmpty`), Breathe (rings), Brain dump (thought chips), Focus (today's minutes + ring), Fun menu ("Pick for me"), Wind-down (time). Use real data where the store has it; otherwise simple local state, and tell me which.

6. **Focus** (`Goj-Focus.png`) — `SceneFocusNight` on top with glass buttons (back, title, rain sound toggle), white sheet with "Working on" (pick one of today's unfinished habits), gradient timer ring (keeps correct time in the background by storing the end date), Pause and "I did it!" (ticks the habit and runs the celebration), and the Parked thoughts box (saves thoughts as chips; show them when the timer ends). No tab bar while focusing. Rain sound only if you can make or find one with a free licence; otherwise leave a TODO and tell me.

7. **Quests** (`Goj-Quests.png`) — title with stars pill, the Stargazing Week event card using `SceneStargazing` (title top-left, Join button), today's 3 quests with gradient progress and paw rewards driven by real data (habits ticked, focus minutes, mood check-in), and Goj's closet (scarf, beanie, bow tie; states Wearing / Owned / price in stars). Add a `stars` balance and owned outfits to the store and save them.

8. **Me** (`Goj-Me.png`) — profile card with `GojPeek` on top, name, level chip, and 3 stats (streak, paws, outfits); Goj Plus banner with `GojPlus` (tap shows a simple "coming soon" sheet — no payments); 3 widget tiles (can be "coming soon"); Settings list with glossy icons (Notifications, Reminder times, Sounds and haptics, Language).

9. **Accessibility pass** — 44 pt targets, labels on every icon-only button (day arrows: "Previous day" / "Next day"), contrast, Dynamic Type, Reduce Motion.

**Rules**
- Match the mockups and `CLAUDE.md`. If they disagree, ask me.
- No emoji, no colours outside `CLAUDE.md`, no outlines on UI elements, no third-party packages, no payments.
- Don't redraw or regenerate the art; use the assets as given. If something is missing or looks wrong, tell me.
- After each step, give me a short summary, the simulator screenshot, and anything you couldn't do.
