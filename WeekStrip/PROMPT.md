# Prompt to paste into Claude Code

First copy this `WeekStrip` folder into your Goj project folder. Then open Claude Code there and paste everything below the line.

---

Add a **week streak strip** to the Home screen and make the **level bar smaller**. This is a small, contained change: **do not change anything else** — not the background, Goj and his scene, Goj's line, the "Today" title, the Calendar button, the task cards and chains, the tab bar, colours elsewhere, fonts, or any logic beyond what's needed below. If something else seems to need changing, ask me first.

Look at `WeekStrip/Mockups/Home-with-week-strip.png` (full Home) and `WeekStrip/Mockups/Week-strip-closeup.png` (the strip). Match them.

**Steps**
1. Read the current Home screen code and the store that holds the streak / completion history. Take a simulator screenshot of Home *before* changing anything.
2. Add the 3 image sets from `WeekStrip/Assets/` to `Assets.xcassets`: `GojDayPleased`, `GojDayMissed`, `GojDayFuture`.
3. **Replace only the big top card** (Goj avatar, "GOJ  2 days", the wide Lv.2 bar, gift button) with:
   - **A compact level pill** (left, fills the width) + the **same gift button** (right, 44 pt circle), in one row at the top.
     - Pill: white ~92%, height 44, capsule, soft shadow. Inside, left to right: Goj avatar in a 34 pt circle, "GOJ" (13.5 pt, heavy), a "Lv.2" badge (blue gradient `#5C74F2`→`#3E55DC`, white 11.5 pt heavy, capsule, 22 pt tall), a thin progress bar (flexible width, 8 pt tall, track `#E2E7FB`, fill gradient `#8EA7F8`→`#4A60E6`), then "5/25" (12 pt heavy, `#5A6BA8`) with the orange paw. Use the same level and paws values the old card used.
   - **The week strip** right under it (about 12 pt gap): a frosted rounded container (white 18%, corner radius 26, 1 pt inner white 28% border), height 104, 14 pt side margins, 7 day columns spread evenly.
4. **Each day column:** weekday label on top ("Wed", 10.5 pt bold, white 80%; today's label 100%), 4 pt gap, then a tile 42 × 72 pt, corner radius 14, clipped:
   - Date number centred near the top (15 pt heavy, white), 3 pt from the top.
   - Goj's head image at the bottom: 50 pt wide, centred, 3 pt below the tile's bottom edge (so the chest is cut off and the ears sit just under the date).
   - States:
     - **Done** (at least one habit ticked that day): blue gradient `#5C74F2`→`#4357E0`, `GojDayPleased`, a small white 4-point sparkle at the top right.
     - **Today**: lighter blue gradient `#86A6FF`→`#6A86F7`, `GojDayPleased`, plus a 2.5 pt white ring around the tile and a soft shadow.
     - **Missed** (a past day with no habits ticked): white 22% (see-through), `GojDayMissed`, date in white 80%.
     - **Future**: white 22%, `GojDayFuture`, date in white 80%.
5. **Which 7 days:** the 5 days before today, today, and tomorrow (today is 6th of 7). Use the real completion history from the store. Tapping a day does nothing for now.
6. Accessibility: each tile has a label like "Thursday 3, missed" / "Friday 4, done" / "Today, Monday 7".
7. Build, run, take an *after* screenshot, compare with the mockups and with the *before* screenshot. Everything below the strip must look exactly as it did before (it may move down slightly if needed — nothing else changes). Fix any differences, then show me both screenshots and list exactly which files you changed.
