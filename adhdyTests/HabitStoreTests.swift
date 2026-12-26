import XCTest
@testable import adhdy

/// The rules a streak app must never get wrong (2026-12-15): streaks, the weekly rest day,
/// trips, midnight, saving, and the plan made from the welcome's answers. Every test uses its
/// own scratch save, so the app's real progress on the simulator is never touched.
@MainActor
final class HabitStoreTests: XCTestCase {
    /// A gift opened by hand on this simulator would double the stars here.
    override func setUp() async throws { await MeiPlus.shared.forgetTaste() }


    // MARK: Helpers

    private let cal = Calendar.current
    /// "Now" for the streak tests: Wednesday 16 December 2026 at noon. Weeks start on Monday,
    /// so this week is Mon 14 to Sun 20 and the one before is Mon 7 to Sun 13.
    private lazy var now = day(16, hour: 12)

    private func day(_ d: Int, month: Int = 12, hour: Int = 10) -> Date {
        cal.date(from: DateComponents(year: 2026, month: month, day: d, hour: hour))!
    }

    private func scratch() -> UserDefaults {
        let name = "goj.tests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    /// A store whose save has one tick on each of `days` (day numbers in December 2026).
    private func store(ticked days: [Int], start: Int = 1, paws: Int = 0) -> HabitStore {
        let defaults = scratch()
        let id = UUID()
        let snap = HabitStore.Snapshot(habits: [], completions: days.map { Completion(habitID: id, date: day($0)) },
                                       paws: paws, tripIndex: 0, giftsReady: 0, startDate: day(start, hour: 8))
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: defaults, live: false)
    }

    // MARK: What Home owes, sets of three, taking a tick back (2026-12-26)

    /// Six goals for every day, nothing ticked, `paws` on the first road.
    private func sixGoals(paws: Int = 0) -> (HabitStore, UserDefaults) {
        let defaults = scratch()
        let habits = (1...6).map { Habit(title: "Goal \($0)", icon: "icon-star", tileHex: 0xE8EDFE, time: .anytime) }
        let snap = HabitStore.Snapshot(habits: habits, completions: [], paws: paws, tripIndex: 0, giftsReady: 0, startDate: Date())
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return (HabitStore(defaults: defaults, live: false), defaults)
    }

    func testTheFinishedThreeStayUntilMoreIsAskedFor() {
        let (s, defaults) = sixGoals()
        let first = s.currentBatch.map(\.id)
        XCTAssertEqual(s.nextSetSize, 0)
        for h in s.currentBatch { s.toggle(h) }
        XCTAssertEqual(s.currentBatch.map(\.id), first, "the three green ones stay")
        XCTAssertTrue(s.currentBatch.allSatisfy(\.isDoneToday))
        XCTAssertEqual(s.nextSetSize, 3)
        XCTAssertNotNil(s.nextGoal)
        s.showNextSet()
        XCTAssertTrue(Set(s.currentBatch.map(\.id)).isDisjoint(with: first))
        XCTAssertEqual(s.nextSetSize, 0)
        XCTAssertEqual(HabitStore(defaults: defaults, live: false).currentBatch.map(\.id), s.currentBatch.map(\.id), "still open after a restart")
        for h in s.currentBatch { s.toggle(h) }
        XCTAssertEqual(s.nextSetSize, 0, "nothing is left")
        XCTAssertTrue(s.allDoneToday)
    }

    func testAQuickSecondTickLosesNoCelebration() {
        let (s, defaults) = sixGoals(paws: 20)
        XCTAssertFalse(s.owesArrival)
        XCTAssertTrue(s.toggle(s.today[0]), "a trip is over")
        s.toggle(s.today[1])
        XCTAssertTrue(s.owesArrival, "still owed after the next tick")
        XCTAssertTrue(HabitStore(defaults: defaults, live: false).owesArrival, "and after the app was closed")
        s.arrivalWasShown()
        XCTAssertFalse(s.owesArrival)

        // Day done, once a day; the first goal, once ever.
        let (d, _) = sixGoals()
        XCTAssertFalse(d.owesFirstTick)
        d.toggle(d.today[0])
        XCTAssertTrue(d.owesFirstTick)
        d.toggle(d.today[1])
        XCTAssertTrue(d.owesFirstTick, "two quick ones do not lose it")
        XCTAssertNil(d.owedDayDone)
        d.firstTickWasShown()
        XCTAssertFalse(d.owesFirstTick)
        d.applyTicks([(d.today[2].id, Date())])            // from Sit with Mei or the widget
        XCTAssertEqual(d.owedDayDone?.count, 3)
        d.dayDoneWasShown()
        XCTAssertNil(d.owedDayDone)
    }

    func testTakingATickBackTakesBackAllItGave() {
        let (s, _) = sixGoals(paws: 20)
        let stars = s.stars
        s.toggle(s.today[0])
        XCTAssertEqual(s.tripIndex, 1)
        s.toggle(s.today[0])
        XCTAssertEqual([s.tripIndex, s.paws, s.giftsReady, s.stars], [0, 20, 0, stars], "the trip too")
        XCTAssertFalse(s.owesArrival)
        // The third one's bonus comes and goes with it, and can't be earned twice.
        let (d, _) = sixGoals()
        for h in d.currentBatch { d.toggle(h) }
        let full = d.pawsEver
        for _ in 0..<3 { d.toggle(d.today[2]); d.toggle(d.today[2]) }
        XCTAssertEqual(d.pawsEver, full)
        for i in [2, 1, 0] { d.toggle(d.today[i]) }
        XCTAssertEqual(d.pawsEver, 0)
        // Something spent in between: only the paws of the tick itself, as before.
        let (e, _) = sixGoals()
        e.toggle(e.today[0]); e.addPaws(3); e.toggle(e.today[0])
        XCTAssertEqual(e.pawsEver, 3)
    }

    /// Mei's walks on Home: she ends where she began, never jumps, and a foot on the ground does not slide.
    func testMeisWalksOnHomeHoldTogether() {
        for kind in MeiStroll.Kind.allCases {
            let end = MeiStroll.seconds(kind), step = 1.0 / 60
            var last = MeiStroll.frame(kind, 0), t = 0.0
            XCTAssertEqual(last.x, 0, accuracy: 0.01)
            while t < end + 0.1 {
                t += step
                let f = MeiStroll.frame(kind, t)
                XCTAssertLessThan(abs(f.x - last.x), 12, "\(kind) at \(t)")
                XCTAssertLessThan(abs(f.heading - last.heading), 0.25, "\(kind) turns at \(t)")
                XCTAssertFalse(f.x.isNaN || f.step.lean.isNaN)
                last = f
            }
            XCTAssertEqual(last.x, 0, accuracy: 0.01)
            XCTAssertEqual(last.heading, 0, accuracy: 0.01)
            XCTAssertTrue(last.over)
            XCTAssertLessThan(end, 8, "short enough to stay calm")
            // Called back at the far end she is home within a second.
            let far = MeiStroll.way(kind)
            XCTAssertLessThan(MeiStroll.dash(far), 0.85)
            XCTAssertEqual(MeiStroll.frame(hurry: far, 2).x, 0)
        }
    }

    // MARK: Monthly keepsakes

    func testTheTenthDayBringsTheMonthsKeepsakeOnce() {
        let nine = store(ticked: [1, 2, 3, 5, 8, 9, 11, 13, 13, 15])
        XCTAssertEqual(nine.keepsakeDays(inMonthOf: now), 9, "two ticks on one day are one day")
        XCTAssertNil(nine.owedKeepsake(asOf: now))
        XCTAssertTrue(nine.keepsakes().isEmpty)
        let ten = store(ticked: [1, 2, 3, 5, 8, 9, 11, 13, 15, 16])
        XCTAssertEqual(ten.owedKeepsake(asOf: now), 12)
        XCTAssertEqual(ten.keepsakes(), [12])
        ten.keepsakeWasGiven(on: now)
        XCTAssertNil(ten.owedKeepsake(asOf: now), "once")
        XCTAssertEqual(ten.keepsakes(), [12], "and it stays")
        XCTAssertEqual(ten.keepsakeDays(inMonthOf: day(3, month: 11)), 0)
        XCTAssertNil(ten.owedKeepsake(asOf: day(2, month: 13)), "a new month starts from nothing")
        XCTAssertEqual(Keepsake.order([12, 11, 3], now: now), [12, 11, 3, 1, 2, 4, 5, 6, 7, 8, 9, 10])
        for m in 1...12 { XCTAssertNotNil(UIImage(named: Keepsake.asset(m)), Keepsake.name(m)) }
    }

    // MARK: This week

    func testMeAndTheWeekRecapCountTheSameWeek() throws {
        let monday = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 12, day: 14)))
        // Two ticks last week (Sunday the 13th is only three days ago), four this week, one on the next Monday.
        let s = store(ticked: [10, 13, 14, 14, 15, 16, 21])
        XCTAssertEqual(s.ticks(inWeekOf: now).count, 4, "last Sunday belongs to last week")
        XCTAssertEqual(s.weekRecap(startingAt: monday).ticks, 4)

        // The same with today's real date, as Me and the recap ask for it.
        let start = try XCTUnwrap(s.weekCalendar.dateInterval(of: .weekOfYear, for: Date())?.start)
        let id = UUID(), defaults = scratch()
        let dates = [start.addingTimeInterval(-3600), start, Date()]         // Sunday 11 pm, Monday 0:00, now
        let snap = HabitStore.Snapshot(habits: [], completions: dates.map { Completion(habitID: id, date: $0) },
                                       paws: 0, tripIndex: 0, giftsReady: 0, startDate: start.addingTimeInterval(-86400 * 3))
        defaults.set(try JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        let live = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(MeFacts(store: live).tickedThisWeek, 2)
        XCTAssertEqual(live.weekSoFar.ticks, 2)
    }

    // MARK: Nothing gets lost (2026-12-16)

    private func json(_ s: HabitStore.Snapshot) -> [String: Any] {
        try! JSONSerialization.jsonObject(with: JSONEncoder().encode(s)) as! [String: Any]
    }
    private func bytes(_ o: [String: Any]) -> Data { try! JSONSerialization.data(withJSONObject: o) }

    private func life(from start: Date, ticks: [Date], paws: Int = 10, trip: Int = 3, ever: Int = 160) -> HabitStore.Snapshot {
        let h = Habit(title: "Water")
        return .init(habits: [h], completions: ticks.map { Completion(habitID: h.id, date: $0) }, paws: paws,
                     tripIndex: trip, giftsReady: 0, startDate: start, stars: 40, ownedOutfits: [.beanie], pawsEver: ever)
    }

    func testOneUnknownWordDoesNotLoseTheSave() {
        var raw = json(life(from: day(1), ticks: [day(14), day(15)]))
        raw["ownedOutfits"] = ["beanie", "spaceHelmet"]
        raw["worn"] = ["spaceHelmet"]
        var habits = raw["habits"] as! [[String: Any]]
        habits[0]["time"] = "Midnight"
        raw["habits"] = habits
        let defaults = scratch()
        defaults.set(bytes(raw), forKey: HabitStore.saveKey)
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(s.completions.count, 2)
        XCTAssertEqual(s.paws, 10)
        XCTAssertEqual(s.tripIndex, 3)
        XCTAssertEqual(s.ownedOutfits, [.beanie])
        XCTAssertTrue(s.worn.isEmpty)
        XCTAssertEqual(s.habits.map(\.title), ["Water"])
        XCTAssertEqual(defaults.data(forKey: HabitStore.unreadableKey), bytes(raw), "the save is kept as it was")
    }

    func testABrokenSaveIsKeptAside() {
        let defaults = scratch(), broken = Data("{\"habits\": [".utf8)
        defaults.set(broken, forKey: HabitStore.saveKey)
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertFalse(s.habits.isEmpty)
        XCTAssertEqual(defaults.data(forKey: HabitStore.unreadableKey), broken)
    }

    func testANewPhoneWithOneTickStillGetsTheOldLife() throws {
        let s = HabitStore(defaults: scratch(), live: false)
        _ = s.toggle(s.today[0])
        let month = cal.date(byAdding: .day, value: -30, to: Date())!
        let yesterday = cal.date(byAdding: .day, value: -1, to: Date())!
        let old = life(from: month, ticks: [yesterday])
        XCTAssertTrue(s.takeIn(try JSONEncoder().encode(old)))
        XCTAssertEqual(s.tripIndex, 3)
        XCTAssertEqual(s.pawsEver, 165, "the new phone's tick counts too")
        XCTAssertEqual(s.streak, 2)
        XCTAssertFalse(s.takeIn(try JSONEncoder().encode(old)), "only once")
    }

    func testAShorterLifeNeverReplacesThisOne() throws {
        let s = store(ticked: [14, 15], paws: 20)
        XCTAssertFalse(s.takeIn(try JSONEncoder().encode(life(from: day(10), ticks: [day(10)], paws: 5, trip: 0, ever: 5))))
        XCTAssertFalse(s.takeIn(try JSONEncoder().encode(life(from: day(1, month: 11), ticks: [], paws: 0, trip: 0, ever: 0))))
        XCTAssertEqual(s.completions.count, 2)
    }

    func testStartOverStaysStartedOver() throws {
        let s = store(ticked: [14, 15], paws: 15)
        s.eraseEverything()
        XCTAssertFalse(s.takeIn(try JSONEncoder().encode(life(from: day(1), ticks: [day(14)]))))
        XCTAssertTrue(s.isFresh)
    }

    // MARK: Weekday habits

    private func weekdayStore(_ rule: RepeatRule, ticked days: [Int]) -> HabitStore {
        let defaults = scratch()
        let h = Habit(title: "Standup", repeatRule: rule)
        let snap = HabitStore.Snapshot(habits: [h], completions: days.map { Completion(habitID: h.id, date: day($0)) },
                                       paws: 0, tripIndex: 0, giftsReady: 0, startDate: day(1, hour: 8))
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: defaults, live: false)
    }

    // 1 December 2026 is a Tuesday: 5, 6, 12 and 13 are weekends.
    private let weekdays = [1, 2, 3, 4, 7, 8, 9, 10, 11, 14, 15, 16]

    func testFreeWeekendsKeepAWeekdayStreak() {
        let s = weekdayStore(.weekdays, ticked: weekdays)
        XCTAssertEqual(s.streak(asOf: now), 12)
        XCTAssertEqual(s.longestStreak(asOf: now), 12)
        XCTAssertEqual(s.status(of: day(12), asOf: now), .rest)
        XCTAssertEqual(weekdayStore(.daily, ticked: weekdays).streak(asOf: now), 3, "a daily habit can be missed on a weekend")
    }

    func testAFreeWeekendLeavesTheRestDay() {
        XCTAssertEqual(weekdayStore(.weekdays, ticked: weekdays.filter { $0 != 9 }).streak(asOf: now), 11)
        XCTAssertEqual(weekdayStore(.weekdays, ticked: weekdays.filter { $0 != 9 && $0 != 10 }).streak(asOf: now), 4)
    }

    func testAddingADailyHabitKeepsThePastWeekends() {
        let s = weekdayStore(.weekdays, ticked: weekdays)
        s.add(Habit(title: "Water"))
        XCTAssertNotNil(s.weekendsOff.last?.to)
        // The span closes today, so only weekends before the real today stay free.
        if cal.startOfDay(for: Date()) > day(13) { XCTAssertEqual(s.streak(asOf: now), 12) }
    }

    func testANewHabitIsNotMissedOnTheDaysBeforeIt() {
        let s = HabitStore(defaults: scratch(), live: false)
        let yesterday = cal.date(byAdding: .day, value: -1, to: Date())!
        let old = s.habits(on: yesterday).count
        s.add(Habit(title: "Water the plant"))
        XCTAssertEqual(s.habits(on: yesterday).count, old, "not listed before the day it was added")
        XCTAssertTrue(s.today.contains { $0.title == "Water the plant" })
        let tomorrow = cal.date(byAdding: .day, value: 1, to: Date())!
        XCTAssertTrue(s.habits(on: tomorrow).contains { $0.title == "Water the plant" })
    }

    func testNoMessageOnAFreeWeekend() {
        let plan = MeiHello.plan(now: day(17, hour: 7), minutes: 9 * 60, facts: .init(emptyDays: [19, 20].map { cal.startOfDay(for: day($0)) }))
        XCTAssertEqual(plan.map { cal.component(.day, from: $0.day) }, [17, 18, 24])
    }

    // MARK: Sit with Mei after the app was closed

    func testATimerThatRanOutWhileClosedAsksAndNeverTicksByItself() {
        let s = HabitStore(defaults: scratch(), live: false), h = s.today[0]
        s.startFocus(task: h.title, habitID: h.id, minutes: 10)
        s.settleFocus()
        s.settleFocus(now: Date().addingTimeInterval(601))
        XCTAssertNotNil(s.focusSession, "time is up: Home opens it to ask")
        XCTAssertTrue(s.completions.isEmpty)
        s.endFocus(now: Date().addingTimeInterval(601))
        XCTAssertEqual(s.focusLogs.map(\.minutes), [10])
        XCTAssertTrue(s.completions.isEmpty)
    }

    func testARoundForgottenForHoursEndsQuietly() {
        let s = HabitStore(defaults: scratch(), live: false), h = s.today[0]
        s.startFocus(task: h.title, habitID: h.id, minutes: 2)
        s.settleFocus(now: Date().addingTimeInterval(7 * 3600))
        XCTAssertNil(s.focusSession)
        XCTAssertEqual(s.focusLogs.map(\.minutes), [2])
        XCTAssertTrue(s.completions.isEmpty)
    }

    func testTickItOffTicksAndPaysOnce() {
        let s = HabitStore(defaults: scratch(), live: false), h = s.today[0]
        s.startFocus(task: h.title, habitID: h.id, minutes: 2)
        let end = Date()
        s.endFocus(now: end)
        let before = s.pawsEver
        XCTAssertTrue(s.tickAfterFocus(h.id, at: end))
        XCTAssertEqual(s.pawsEver, before + s.pawsPerHabit)
        XCTAssertFalse(s.tickAfterFocus(h.id, at: end), "a second tap does nothing")
        XCTAssertEqual(s.pawsEver, before + s.pawsPerHabit)
        XCTAssertEqual(s.completions.count, 1)
    }

    func testAGoalTickedDuringTheRoundIsNotPaidAgain() {
        let s = HabitStore(defaults: scratch(), live: false), h = s.today[0]
        s.startFocus(task: h.title, habitID: h.id, minutes: 2)
        s.toggle(h)
        let paws = s.pawsEver
        s.endFocus()
        XCTAssertFalse(s.tickAfterFocus(h.id, at: Date()))
        XCTAssertEqual(s.pawsEver, paws)
        XCTAssertEqual(s.completions.count, 1)
    }

    func testTwoMinutesIsFree() {
        XCTAssertEqual(MeiPlus.freeFocus, [2, 5, 10, 25])
        XCTAssertFalse(MeiPlus.freeFocus.contains { MeiPlus.locksFocus($0) })
    }

    func testAForgottenPauseEndsWithoutATick() {
        let s = HabitStore(defaults: scratch(), live: false), h = s.today[0]
        s.startFocus(task: h.title, habitID: h.id, minutes: 10)
        s.pauseFocus()
        s.settleFocus(now: Date().addingTimeInterval(3600))
        XCTAssertNotNil(s.focusSession)
        s.settleFocus(now: Date().addingTimeInterval(7 * 3600))
        XCTAssertNil(s.focusSession)
        XCTAssertTrue(s.completions.isEmpty)
    }

    func testAOneTimeHabitTickedYesterdayOnTheWidgetStaysDone() {
        let s = HabitStore(defaults: scratch(), live: false)
        let h = Habit(title: "Call the bank", repeatRule: .once)
        s.add(h)
        s.applyTicks([(h.id, cal.date(byAdding: .day, value: -1, to: Date())!)])
        XCTAssertFalse(s.today.contains { $0.id == h.id })
    }

    // MARK: Quests and their paws

    private func empty() -> HabitStore { store(ticked: []) }

    func testOnlyThreeQuestsADayPay() {
        let s = empty()
        let paid = (0..<5).map { s.finishQuest(s.keepQuest(chore: $0, prize: 5), name: "q\($0)", now: now) }
        XCTAssertEqual(paid, [5, 5, 5, 0, 0])
        XCTAssertEqual(s.pawsEver, 15)
        XCTAssertEqual(s.choreLogs.count, 5, "the ones for fun are still counted as done")
        XCTAssertFalse(s.questPays(on: now))
        XCTAssertEqual(s.finishQuest(s.keepQuest(chore: 6, prize: 20), name: "next day", now: day(17)), 20)
    }

    func testAQuestPaysOnlyOnce() {
        let s = empty()
        let q = s.keepQuest(chore: 2, prize: 10)
        XCTAssertEqual(s.finishQuest(q, name: "q", now: now), 10)
        XCTAssertEqual(s.finishQuest(q, name: "q", now: now), 0)
        XCTAssertEqual(s.pawsEver, 10)
        XCTAssertEqual(s.choreLogs.count, 1)
    }

    func testDoItLaterKeepsTheQuestAndItsPrize() {
        let defaults = scratch()
        let s = HabitStore(defaults: defaults, live: false)
        s.keepQuest(chore: 4, prize: 20)
        s.keepQuest(chore: 4, prize: 5)
        let again = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(again.waitingQuests, [WaitingQuest(chore: 4, prize: 20)])
        XCTAssertEqual(again.finishQuest(again.waitingQuests[0], name: "q"), 20)
        XCTAssertTrue(again.waitingQuests.isEmpty)
    }

    func testTheWheelNeverRepeatsOrGivesAWaitingChore() {
        let s = empty()
        s.keepQuest(chore: 3, prize: 5)
        var last = -1
        for _ in 0..<300 {
            let pick = s.pickWheelChore(from: Array(0..<10))
            XCTAssertNotEqual(pick, last)
            XCTAssertNotEqual(pick, 3)
            last = pick
        }
        (0..<10).forEach { s.keepQuest(chore: $0, prize: 5) }
        XCTAssertNotEqual(s.pickWheelChore(from: Array(0..<10)), last, "with all ten waiting it still does not repeat")
    }

    func testTheWheelSkipsWhatWasDoneToday() {
        let s = empty()
        for i in 0..<8 { s.finishQuest(s.keepQuest(chore: i, prize: 5), name: Chore.all[i].sentence) }
        for _ in 0..<50 { XCTAssertGreaterThanOrEqual(s.pickWheelChore(from: Array(0..<10)), 8) }
    }

    func testTheQuestList() {
        XCTAssertEqual(Chore.all.count, 30)
        XCTAssertEqual(Set(Chore.all.map(\.sentence)).count, 30)
        XCTAssertTrue(Chore.all.allSatisfy { $0.label.count <= 11 }, "longer names run into the wheel's middle")
        XCTAssertEqual(Chore.index(named: "Clean the appliances"), 9, "old logs still count on Me")
    }

    func testEveryDaysWheelIsAMix() {
        var seen = Set<Int>(), before = Set<Int>()
        for d in 0..<30 {
            let wheel = Chore.wheel(on: cal.date(byAdding: .day, value: d, to: now)!)
            let ids = Set(wheel.map(\.id))
            XCTAssertEqual(ids.count, 10)
            for g in Chore.Group.allCases { XCTAssertEqual(wheel.filter { $0.group == g }.count, 2) }
            for i in 0..<10 { XCTAssertNotEqual(wheel[i].group, wheel[(i + 1) % 10].group) }
            XCTAssertLessThanOrEqual(ids.intersection(before).count, 2, "the next day brings other quests")
            seen.formUnion(ids); before = ids
        }
        XCTAssertEqual(seen.count, 30, "every quest gets its turn within a month")
        XCTAssertEqual(Chore.wheel(on: day(16, hour: 0)).map(\.id), Chore.wheel(on: day(16, hour: 23)).map(\.id))
    }

    func testAQuestDoesNotCountForTheStreak() {
        let s = empty()
        s.finishQuest(s.keepQuest(chore: 0, prize: 5), name: "q")
        XCTAssertEqual(s.streak, 0)
    }

    // MARK: Three turns a day (2026-12-23)

    func testThreeTurnsADayForWheelAndCardsTogether() {
        let s = empty(), wheel = Chore.wheel(on: now)
        XCTAssertEqual(s.turnsLeft(now: now), 3)
        XCTAssertNotNil(s.spin(wheel, now: now))
        XCTAssertTrue(s.dealScratchCard(now: now))
        XCTAssertEqual(s.turnsLeft(now: now), 2, "a card on the table is free until it is opened")
        XCTAssertNotNil(s.revealScratchCard(now: now))
        XCTAssertNil(s.revealScratchCard(now: now), "a card opens once")
        XCTAssertNotNil(s.spin(wheel, now: now))
        XCTAssertEqual(s.turnsLeft(now: now), 0)
        XCTAssertNil(s.spin(wheel, now: now))
        XCTAssertFalse(s.dealScratchCard(now: now))
        XCTAssertEqual(s.waitingQuests.count, 3, "every turn gave a quest of its own")
        XCTAssertEqual(s.turnsLeft(now: now.addingTimeInterval(3 * 3600)), 0, "nothing comes back in half an hour")
        XCTAssertEqual(s.turnsLeft(now: day(17, hour: 0)), 3, "all of them at midnight")
    }

    func testASilverCardFromYesterdayOpensToday() {
        let s = empty()
        XCTAssertTrue(s.dealScratchCard(now: now))
        for _ in 0..<3 { s.spin(Chore.wheel(on: now), now: now) }
        XCTAssertNil(s.revealScratchCard(now: now))
        XCTAssertNotNil(s.revealScratchCard(now: day(17)))
        XCTAssertEqual(s.turnsLeft(now: day(17)), 2)
    }

    func testAQuestIsKeptFromTheMomentItsTurnIsUsed() {
        let defaults = scratch()
        let s = HabitStore(defaults: defaults, live: false)
        let won = s.spin(Chore.wheel())!
        XCTAssertTrue(s.waitingShown.isEmpty, "not shown while the wheel still turns")
        let again = HabitStore(defaults: defaults, live: false)          // the app was closed in the middle
        XCTAssertEqual(again.waitingShown, [won.quest])
        XCTAssertEqual(again.turnsLeft(), 2)
        s.questArrived()
        XCTAssertEqual(s.waitingShown, [won.quest])
    }

    func testNotThisOneGivesAnotherQuestOnceForEachTurn() {
        let s = empty()
        let first = s.keepQuest(chore: 4, prize: 20)
        let other = s.swapQuest(first)!
        XCTAssertNotEqual(other.chore, 4)
        XCTAssertEqual(other.prize, 20, "the card's prize stays")
        XCTAssertEqual(s.waitingQuests, [other])
        XCTAssertEqual(s.turnsLeft(now: now), 3, "it is free")
        XCTAssertNil(s.swapQuest(other))
        XCTAssertEqual(s.finishQuest(first, name: "q", now: now), 0, "the first one is gone")
        XCTAssertEqual(s.finishQuest(other, name: "q", now: now), 20)
    }

    func testSwappingAGoalLeavesTheGoalAlone() {
        let s = with(["Walk"])
        let other = s.swapQuest(s.keepMine(s.mineForWheel[0]))!
        XCTAssertNil(other.mine)
        XCTAssertEqual(other.prize, HabitStore.wheelPrize)
        XCTAssertFalse(s.habits[0].isDoneToday)
        XCTAssertEqual(s.habits.count, 1)
    }

    func testUpdatingInTheMiddleOfAHalfHourLosesNothingAndPaysOnce() {
        // A save as the build before wrote it: two done and paid, two waiting, one spin and one card left.
        let defaults = scratch(), t = Date()
        var snap = HabitStore.Snapshot(habits: [], completions: [], paws: 15, tripIndex: 0, giftsReady: 0, startDate: t, pawsEver: 15)
        snap.choreLogs = [ChoreLog(date: t, chore: Chore.all[0].sentence, paws: 5), ChoreLog(date: t, chore: Chore.all[1].sentence, paws: 10)]
        snap.waitingQuests = [WaitingQuest(chore: 5, prize: 5), WaitingQuest(chore: 6, prize: 20)]
        snap.scratchCard = ScratchCard(chore: 9, bonus: 15, revealed: false)
        var raw = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(snap)) as! [String: Any]
        raw["questDay"] = nil
        raw["wheelSpinsLeft"] = 1; raw["wheelRefreshAt"] = t.addingTimeInterval(900).timeIntervalSinceReferenceDate
        raw["scratchCardsLeft"] = 1; raw["scratchRefreshAt"] = t.addingTimeInterval(900).timeIntervalSinceReferenceDate
        defaults.set(try! JSONSerialization.data(withJSONObject: raw), forKey: HabitStore.saveKey)

        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(s.waitingQuests.map(\.chore), [5, 6])
        XCTAssertEqual(s.questsDone(), 2)
        XCTAssertEqual(s.turnsLeft(), 1)
        XCTAssertEqual(s.scratchCard?.chore, 9, "the card on the table is still there")
        XCTAssertEqual(s.finishQuest(s.waitingQuests[1], name: "q"), 20)
        XCTAssertEqual(s.finishQuest(s.waitingQuests[0], name: "q"), 0, "three a day pay, with the two from before")
        XCTAssertEqual(s.pawsEver, 35)
    }

    // MARK: Places, not levels (2026-12-23)

    func testMeSaysWhereMeiIsAndNeverALevel() {
        func after(_ trips: Int) -> HabitStore {
            let defaults = scratch()
            let snap = HabitStore.Snapshot(habits: [], completions: [], paws: 0, tripIndex: trips, giftsReady: 0, startDate: Date(), pawsEver: 9000)
            defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
            return HabitStore(defaults: defaults, live: false)
        }
        XCTAssertEqual(MeFacts(store: after(0)).place, "On the way to Cloud Garden")
        XCTAssertEqual(after(0).nextPlace, "Cloud Garden")
        for (i, spot) in Souvenir.all.enumerated() {
            XCTAssertTrue(MeFacts(store: after(i + 1)).place.hasSuffix("reached \(spot.place)"))
        }
        XCTAssertNil(after(20).nextPlace)
        XCTAssertTrue(MeFacts(store: after(40)).place.hasSuffix("reached Sky Castle"), "trips go on after the last place")
    }

    // MARK: Big streak days

    /// A store with those ticks where a streak of `shown` days was celebrated on day `on`.
    /// Home's streak pill says words instead of a zero (2026-12-23).
    func testNoZeroStreakOnHome() {
        let new = HabitStore(defaults: scratch(), live: false)
        XCTAssertEqual(new.streak, 0)
        XCTAssertEqual(new.streakWords, "Day 1 with \(MeiName.shown)")
        let ago = { (d: Int) in Calendar.current.date(byAdding: .day, value: -d, to: Date())! }
        func words(_ days: [Int]) -> String {
            let defaults = scratch(), id = UUID()
            let snap = HabitStore.Snapshot(habits: [], completions: days.map { Completion(habitID: id, date: ago($0)) },
                                           paws: 0, tripIndex: 0, giftsReady: 0, startDate: ago(20))
            defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
            return HabitStore(defaults: defaults, live: false).streakWords
        }
        XCTAssertEqual(words([]), "One tick starts it")
        XCTAssertEqual(words([12, 11, 10]), "One tick starts it")
        XCTAssertEqual(words([0]), "1 day streak")
        XCTAssertEqual(words([1, 0]), "2 day streak")
    }

    private func store(ticked days: [Int], shown: Int, on: Int? = nil) -> HabitStore {
        let defaults = scratch()
        let id = UUID()
        var snap = HabitStore.Snapshot(habits: [], completions: days.map { Completion(habitID: id, date: day($0)) },
                                       paws: 0, tripIndex: 0, giftsReady: 0, startDate: day(1, hour: 8))
        snap.streakShown = shown
        snap.streakShownOn = on.map { day($0) }
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: defaults, live: false)
    }

    func testWhichStreakDaysAreBig() {
        XCTAssertEqual((0...400).filter(GojMoment.isStreakDay), [3, 7, 14, 30, 50, 100, 150, 200, 250, 300, 350, 365, 400])
    }

    func testABigStreakDayIsCelebratedOnce() {
        let s = store(ticked: Array(10...16), shown: 3)
        XCTAssertEqual(s.owedStreak(asOf: now), 7)
        s.streakWasShown(7, on: now)
        XCTAssertNil(s.owedStreak(asOf: now))
    }

    func testAnOrdinaryDayOwesNothing() {
        XCTAssertNil(store(ticked: Array(9...16), shown: 7).owedStreak(asOf: now))
    }

    func testWidgetTicksOweTheCelebration() {
        let defaults = scratch()
        let days = (0..<3).map { cal.date(byAdding: .day, value: -$0, to: Date())! }
        let habits = HabitStore(defaults: scratch(), live: false).habits, id = habits[0].id
        defaults.set(try! JSONEncoder().encode(HabitStore.Snapshot(habits: habits, completions: [], paws: 0, tripIndex: 0, giftsReady: 0,
                                                                  startDate: days[2])), forKey: HabitStore.saveKey)
        let s = HabitStore(defaults: defaults, live: false)
        s.applyTicks(days.map { (id, $0) })
        XCTAssertEqual(s.owedStreak(), 3)
        s.noticeLostStreak()
        XCTAssertEqual(s.owedStreak(), 3)
        XCTAssertEqual(HabitStore(defaults: defaults, live: false).owedStreak(), 3, "still waiting after the app was closed")
    }

    /// Reached on the widget, the app opened a day late: the real number is shown, not the missed one.
    func testAPassedBigDayIsShownWithTodaysNumber() {
        XCTAssertEqual(store(ticked: Array(9...16), shown: 3).owedStreak(asOf: now), 8)
    }

    func testUntickingAndTickingAgainDoesNotCelebrateTwice() {
        let before = store(ticked: Array(10...15), shown: 7, on: 16)      // 7 was shown today, then un-ticked
        before.noticeLostStreak(asOf: now)
        XCTAssertEqual(before.streakShown, 7)
    }

    func testARebuiltStreakIsCelebratedAgain() {
        let s = store(ticked: [1, 2, 3, 4, 5, 6, 7, 14, 15], shown: 7, on: 7)
        s.noticeLostStreak(asOf: now)
        XCTAssertEqual(s.streakShown, 2)
        XCTAssertNil(s.owedStreak(asOf: now))
        let again = store(ticked: [14, 15, 16], shown: 2, on: 7)
        XCTAssertEqual(again.owedStreak(asOf: now), 3)
    }

    func testAnOldSaveDoesNotCelebrateItsPastAgain() {
        let defaults = scratch()
        let id = UUID()
        let ticks = (0..<14).map { Completion(habitID: id, date: cal.date(byAdding: .day, value: -$0, to: Date())!) }
        defaults.set(try! JSONEncoder().encode(HabitStore.Snapshot(habits: [], completions: ticks, paws: 0, tripIndex: 0, giftsReady: 0,
                                                                  startDate: ticks.last!.date)), forKey: HabitStore.saveKey)
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(s.streak, 14)
        XCTAssertNil(s.owedStreak())
    }

    // MARK: Streak

    func testStreakCountsEveryDayInARow() {
        let s = store(ticked: Array(1...15))
        XCTAssertEqual(s.streak(asOf: now), 15, "today not ticked yet must not break the run")
        let withToday = store(ticked: Array(1...16))
        XCTAssertEqual(withToday.streak(asOf: now), 16)
    }

    func testOneMissedDayAWeekIsARestDay() {
        let s = store(ticked: Array(1...15).filter { $0 != 10 })
        XCTAssertEqual(s.status(of: day(10), asOf: now), .rest)
        XCTAssertEqual(s.streak(asOf: now), 14, "the rest day keeps the run but does not add to it")
    }

    func testTwoMissedDaysInOneWeekBreakTheStreak() {
        let s = store(ticked: Array(1...15).filter { $0 != 10 && $0 != 11 })
        XCTAssertEqual(s.status(of: day(10), asOf: now), .rest)
        XCTAssertEqual(s.status(of: day(11), asOf: now), .missed)
        XCTAssertEqual(s.streak(asOf: now), 4, "only 12 to 15 count")
    }

    func testRestDaysInDifferentWeeksBothCount() {
        let s = store(ticked: Array(1...15).filter { $0 != 4 && $0 != 10 })
        XCTAssertEqual(s.streak(asOf: now), 13)
    }

    func testDaysBeforeTheFirstDayAreNotMissed() {
        let s = store(ticked: [13, 14, 15], start: 13)
        XCTAssertEqual(s.status(of: day(5), asOf: now), .future)
        XCTAssertEqual(s.streak(asOf: now), 3)
    }

    func testNothingTickedIsNoStreak() {
        XCTAssertEqual(store(ticked: [], start: 16).streak(asOf: now), 0)
    }

    func testLongestStreakRemembersABrokenRun() {
        // 1 to 9 in a row, then 10 and 11 missed (one week), then 12 to 15.
        let s = store(ticked: Array(1...15).filter { $0 != 10 && $0 != 11 })
        XCTAssertEqual(s.longestStreak(asOf: now), 9)
        XCTAssertGreaterThanOrEqual(s.longestStreak(asOf: now), s.streak(asOf: now))
    }

    // MARK: Trips

    func testTwentyFivePawsFinishATrip() {
        let s = store(ticked: [], paws: 20)
        XCTAssertTrue(s.addPaws(5))
        XCTAssertEqual(s.paws, 0)
        XCTAssertEqual(s.tripIndex, 1)
        XCTAssertEqual(s.giftsReady, 1)
        XCTAssertEqual(s.stars, 20, "the save stood on the fourth dot already")
        XCTAssertEqual(s.giftStars, 20)
    }

    func testTheTenPlacesLastAboutSixWeeks() {
        XCTAssertEqual(Trip.costs.count, Souvenir.all.count)
        XCTAssertEqual(RoadFind.things.map(\.count), Array(repeating: Trip.dots, count: Souvenir.all.count))
        XCTAssertEqual(Trip.costs, Trip.costs.sorted(), "a trip is never shorter than the one before")
        XCTAssertTrue(Trip.costs.allSatisfy { $0 % 25 == 0 })
        let s = store(ticked: [])
        var days = 0
        while s.tripIndex < 10 { s.addPaws(5); s.addPaws(5); s.addPaws(15); s.addPaws(5); days += 1 }   // three habits, the bonus, a mood
        XCTAssertTrue((38...45).contains(days), "\(days) days")
        while s.tripIndex < Souvenir.all.count { s.addPaws(5); s.addPaws(5); s.addPaws(15); s.addPaws(5); days += 1 }
        XCTAssertTrue((108...120).contains(days), "both maps: \(days) days")
        XCTAssertEqual(s.pawsEver, days * 30)
        s.openGifts()
        XCTAssertEqual(s.souvenirs.count, 20)
        s.addPaws(Trip.costAfter)
        XCTAssertEqual(s.souvenirs.count, 20, "after the last place no new one comes")
    }

    func testEveryDotIsFoundOnceEvenAfterUnticking() {
        let s = store(ticked: [])
        let h = Habit(title: "Water")
        s.add(h)
        s.addPaws(5)                                       // trip 1, dot 1
        XCTAssertEqual(s.takeFind(), RoadFind(trip: 0, dot: 0))
        XCTAssertNil(s.takeFind(), "told once")
        s.addPaws(20 + 25)                                 // over the first place, halfway into the second trip
        XCTAssertEqual(s.tripIndex, 1)
        XCTAssertEqual(s.paws, 25)
        XCTAssertEqual(s.dotsFound, 2)
        XCTAssertEqual(s.giftStars, 20 + 3, "the three dots jumped over are in the gift")
        XCTAssertEqual(s.stars, 1 + 23 + 2 * 2)
        s.toggle(h)                                        // 5 for the habit, 10 for the whole day: dot 4
        XCTAssertEqual(s.paws, 40)
        XCTAssertEqual(s.dotsFound, 4)
        let stars = s.stars
        s.toggle(s.habits[0]); s.toggle(s.habits[0]); s.toggle(s.habits[0]); s.toggle(s.habits[0])
        XCTAssertEqual(s.stars, stars, "un-ticking and ticking again gives no second find")
        XCTAssertEqual(s.dotsFound, 4)
    }

    func testAnOldSaveKeepsItsPlacesAndItsSpotOnTheRoad() {
        let d = scratch()
        let snap = HabitStore.Snapshot(habits: [], completions: [], paws: 20, tripIndex: 3, giftsReady: 1, startDate: day(1), stars: 44)
        d.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        let s = HabitStore(defaults: d, live: false)
        XCTAssertEqual(s.tripIndex, 3)
        XCTAssertEqual(s.souvenirs.count, 2)
        XCTAssertEqual(s.paws, 80, "20 of 25 is 80 of 100")
        XCTAssertEqual(s.pawsEver, 95)
        XCTAssertEqual(s.stars, 44, "opening the new version gives and takes nothing")
        XCTAssertEqual(s.giftStars, 20)
        XCTAssertEqual(s.dotsFound, 4)
        s.addPaws(5)                                       // saved by the next change, not converted twice
        s.openGifts()
        let again = HabitStore(defaults: d, live: false)
        XCTAssertEqual(again.paws, 85)
        XCTAssertEqual(again.pawsEver, 100)
        XCTAssertEqual(again.giftStars, 0)
    }

    // MARK: Mei's message

    private func offsets(_ plan: [MeiHello.Message]) -> [Int] {
        plan.map { cal.dateComponents([.day], from: cal.startOfDay(for: now), to: $0.day).day! }
    }

    func testTheMessageSkipsATickedDayAndGoesQuietWhenAway() {
        let evening = 19 * 60
        XCTAssertEqual(offsets(MeiHello.plan(now: now, minutes: evening, facts: .init())), [0, 1, 2, 3, 7])
        XCTAssertEqual(offsets(MeiHello.plan(now: now, minutes: evening, facts: .init(tickedToday: true))), [1, 2, 3, 7])
        XCTAssertEqual(offsets(MeiHello.plan(now: now, minutes: 9 * 60, facts: .init())), [1, 2, 3, 7], "9:00 is over at noon")
    }

    func testTheWordsDoNotRepeatWithinFiveDays() {
        let facts = MeiHello.Facts(nextPlace: "Snow Peak", pawsLeft: 60, streak: 4)
        for minutes in [9 * 60, 14 * 60, 19 * 60] {
            var recent: [Int: String] = [:], kinds: [String] = []
            for d in 1...28 {                             // opened every day before the message, nothing ticked yet
                let first = MeiHello.plan(now: day(d, hour: 7), minutes: minutes, facts: facts, recent: recent)[0]
                recent[MeiHello.stamp(first.day)] = first.kind
                XCTAssertFalse(kinds.suffix(5).contains(first.kind), "\(first.kind) again on day \(d)")
                kinds.append(first.kind)
            }
            XCTAssertTrue(kinds.contains("road") && kinds.contains("streak"))
        }
    }

    func testTheMessageOnlySaysWhatIsTrue() {
        func bodies(_ f: MeiHello.Facts) -> [String] {
            (1...28).flatMap { MeiHello.plan(now: day($0, hour: 7), minutes: 19 * 60, facts: f).map(\.body) }
        }
        let done = bodies(.init(nextPlace: nil, pawsLeft: 40, streak: 1))
        XCTAssertFalse(done.contains { $0.contains("paw") || $0.contains("gift") || $0.contains("days.") })
        XCTAssertTrue(bodies(.init(nextPlace: "Snow Peak", pawsLeft: 10)).contains("Only 10 paws to Snow Peak. We're almost there."))
        // Two days without a tick: the streak may be gone, so it is not mentioned.
        for d in 1...28 {
            let plan = MeiHello.plan(now: day(d, hour: 7), minutes: 19 * 60, facts: .init(tickedToday: true, streak: 9))
            XCTAssertFalse(plan.dropFirst().contains { $0.kind == "streak" })
        }
    }

    func testTheOldEveningNudgeBecomesAnEveningMessage() {
        let d = scratch()
        d.set(true, forKey: MeiHello.oldNudgeKey)
        MeiHello.moveOldNudge(d)
        XCTAssertTrue(d.bool(forKey: GojPrefs.reminderOnKey))
        XCTAssertEqual(d.integer(forKey: GojPrefs.reminderMinutesKey), 20 * 60)
        let both = scratch()
        both.set(true, forKey: MeiHello.oldNudgeKey); both.set(true, forKey: GojPrefs.reminderOnKey)
        both.set(8 * 60, forKey: GojPrefs.reminderMinutesKey)
        MeiHello.moveOldNudge(both)
        XCTAssertEqual(both.integer(forKey: GojPrefs.reminderMinutesKey), 8 * 60, "their own time wins")
    }

    // MARK: Outfit sets

    func testAWholeSetGivesItsBonusOnce() {
        let s = store(ticked: [], paws: 0)
        for _ in 0..<12 { s.addPaws(25) }                 // 12 trips of stars
        let snow = OutfitSet.all.first { $0.id == "snow" }!
        let before = s.stars
        XCTAssertTrue(s.buyRest(of: snow))
        XCTAssertEqual(s.stars, before - snow.pieces.reduce(0) { $0 + $1.price })
        s.wear(set: snow)
        XCTAssertTrue(snow.pieces.allSatisfy(s.isWearing))
        let after = s.stars
        XCTAssertEqual(s.finishSetIfWorn()?.id, "snow")
        XCTAssertEqual(s.stars, after + snow.bonus)
        XCTAssertNil(s.finishSetIfWorn())                 // only once
    }

    func testPawsOverATripCarryOn() {
        let s = store(ticked: [], paws: 20)
        s.addPaws(15)
        XCTAssertEqual(s.paws, 10)
        XCTAssertEqual(s.tripIndex, 1)
    }

    func testNotEnoughPawsIsNoTrip() {
        let s = store(ticked: [], paws: 0)
        XCTAssertFalse(s.addPaws(5))
        XCTAssertEqual(s.tripIndex, 0)
    }

    // MARK: Ticking and midnight

    func testTickAndUntickGivePawsAndTakeThemBack() {
        let s = HabitStore(defaults: scratch(), live: false)
        guard let first = s.today.first else { return XCTFail("a new store has habits") }
        let before = s.paws
        _ = s.toggle(first)
        XCTAssertGreaterThanOrEqual(s.paws, before + s.pawsPerHabit)
        XCTAssertEqual(s.wins(on: Date()), 1)
        _ = s.toggle(s.today.first { $0.id == first.id }!)
        XCTAssertEqual(s.wins(on: Date()), 0)
    }

    func testAHabitDoneYesterdayIsNotDoneToday() {
        let yesterday = cal.date(byAdding: .day, value: -1, to: Date())!
        let h = Habit(title: "Water", doneOn: yesterday)
        XCTAssertFalse(h.isDoneToday, "after midnight the tick must clear")
        XCTAssertTrue(Habit(title: "Water", doneOn: Date()).isDoneToday)
    }

    // MARK: Saving

    func testProgressSurvivesARestart() {
        let defaults = scratch()
        let a = HabitStore(defaults: defaults, live: false)
        _ = a.toggle(a.today[0])
        let b = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(b.paws, a.paws)
        XCTAssertEqual(b.completions.count, 1)
        XCTAssertEqual(b.habits.map(\.title), a.habits.map(\.title))
    }

    func testStartOverForgetsEverything() {
        let s = store(ticked: [14, 15], paws: 15)
        s.eraseEverything()
        XCTAssertEqual(s.paws, 0)
        XCTAssertTrue(s.completions.isEmpty)
        XCTAssertTrue(s.isFresh)
    }

    // MARK: Plan from the welcome

    private static let quiz: [(id: String, options: [String])] = [
        ("wakeup", ["0to10", "10to20", "20to30", "gt30"]),
        ("energy", ["high", "medium", "low"]), ("goal", ["productive", "active", "consistent", "calm", "unsure"]),
    ]
    /// "Nothing" stands alone; the other four in any mix.
    private static let blockerSets: [Set<String>] = [["nothing"]] + (1..<16).map { bits in
        Set(["adhd", "motivation", "plan", "time"].enumerated().filter { bits >> $0.offset & 1 == 1 }.map(\.element))
    }

    /// Every reason a plan may give, and the answer it needs.
    private func isTrue(_ reason: String, yes: Set<String>, _ a: [String: String], _ b: Set<String>) -> Bool {
        switch reason {
        case "Because you get up quickly": return a["wakeup"] == "0to10"
        case "Because getting up takes a moment": return a["wakeup"] == "10to20"
        case "Because getting up takes a while": return a["wakeup"] == "20to30"
        case "Because mornings are slow": return a["wakeup"] == "gt30"
        case "Because you want to get more done": return a["goal"] == "productive"
        case "Because you want to move more": return a["goal"] == "active"
        case "Because you want to be consistent": return a["goal"] == "consistent"
        case "Because you want to feel calmer": return a["goal"] == "calm"
        case "Because you're not sure yet": return a["goal"] == "unsure"
        case "Because clothes pile up": return yes.contains("relate_chair")
        case "Because one task becomes twenty": return yes.contains("relate_tabs")
        case "Because your coffee goes cold": return yes.contains("relate_coffee")
        case "Because you forget why you came": return yes.contains("relate_doorway")
        case "Because phone minutes add up": return yes.contains("relate_time")
        case "Because you forget to eat": return yes.contains("relate_hyperfocus")
        case "Because of your ADHD brain": return b.contains("adhd")
        case "Because motivation runs low": return b.contains("motivation")
        case "Because your day has no plan yet": return b.contains("plan")
        case "Because time is tight": return b.contains("time")
        case "Because your energy is low": return a["energy"] == "low"
        case "Because your energy fades later": return a["energy"] == "medium"
        case "Because you have plenty of energy": return a["energy"] == "high"
        default: return false
        }
    }

    /// All 960 ways to answer the four questions, for one set of Yes cards.
    private func checkEveryAnswer(yes: [String]) {
        let quiz = Self.quiz, sets = Self.blockerSets, counts = quiz.map(\.options.count) + [sets.count]
        let total = counts.reduce(1, *), yesSet = Set(yes)
        var seen = [Int](repeating: 0, count: total), wrong: [String] = []
        for n in 0..<total {
            var rest = n, a: [String: String] = [:]
            for q in quiz { a[q.id] = q.options[rest % q.options.count]; rest /= q.options.count }
            let b = sets[rest], plan = StarterPlan(yes: yes, answers: a, blockers: b)
            let titles = plan.goals.map(\.title)
            func check(_ ok: Bool, _ what: String) { if !ok { wrong.append("\(what): \(yes) \(a) \(b) \(titles)") } }
            check(titles.count == (yes.count >= 2 ? 4 : 3), "how many")
            check(Set(titles).count == titles.count, "twice the same")
            check(!titles.contains { $0.lowercased().contains("meds") }, "meds")
            check(plan.goals.allSatisfy { $0.reason.map { isTrue($0, yes: yesSet, a, b) } == true }, "a reason nobody gave")
            check(plan.goals.filter { $0.picture != nil && $0.picture != "fix_bed" }.count == min(yes.count, 2), "Yes cards")
            if let line = plan.firstDay, let named = line.components(separatedBy: "First: ").dropFirst().first {
                check(titles.contains { $0.lowercased() + "." == named.lowercased() }, "first day names something else")
            }
            var h = Hasher()
            for g in plan.goals { h.combine(g.title); h.combine(g.duration); h.combine(g.time); h.combine(g.reason) }
            h.combine(plan.words); h.combine(plan.hello); h.combine(plan.helloWhy)
            seen[n] = h.finalize()
        }
        // One answer changed, the rest the same: something the person sees is different.
        var step = 1
        for (q, count) in counts.enumerated() {
            for n in 0..<total where n / step % count == 0 {
                if Set((0..<count).map { seen[n + $0 * step] }).count != count {
                    wrong.append("\(q < quiz.count ? quiz[q].id : "blockers") changes nothing, yes \(yes), n \(n)")
                }
            }
            step *= count
        }
        XCTAssertTrue(wrong.isEmpty, "\(wrong.count) wrong, first: \(wrong.first ?? "")")
    }

    func testEveryAnswerChangesThePlanWithoutAYesCard() { checkEveryAnswer(yes: []) }

    func testEveryAnswerChangesThePlanWithOneYesCard() {
        for card in RelateStatement.all { checkEveryAnswer(yes: [card.id]) }
    }

    func testEveryAnswerChangesThePlanWithTwoYesCards() {
        let ids = RelateStatement.all.map(\.id)
        for i in ids.indices { for j in ids.indices where j > i { checkEveryAnswer(yes: [ids[i], ids[j]]) } }
    }

    func testEveryYesCardStillLeavesRoomForTheOtherAnswers() { checkEveryAnswer(yes: RelateStatement.all.map(\.id)) }

    func testLowEnergyGivesTheSmallestSteps() {
        for card in RelateStatement.all {
            for wake in Self.quiz[0].options { for goal in Self.quiz[2].options {
                let low = StarterPlan(yes: [card.id], answers: ["energy": "low", "wakeup": wake, "goal": goal], blockers: ["time"])
                XCTAssertTrue(low.goals.allSatisfy { ["10 sec", "1 min"].contains($0.duration) }, "\(low.goals.map(\.title))")
            } }
        }
    }

    /// The cards follow what was said: two for someone with nothing in the way, else three or four.
    func testTheCardsFollowTheAnswers() {
        let all = RelateStatement.all.filter { $0.id != "relate_time" }        // as in the app, one has no picture yet
        var seen = Set<[String]>()
        for w in Self.quiz[0].options { for e in Self.quiz[1].options { for g in Self.quiz[2].options { for b in Self.blockerSets {
            let a = ["wakeup": w, "energy": e, "goal": g]
            let ids = StarterPlan.cardsToShow(answers: a, blockers: b, of: all).map(\.id)
            XCTAssertEqual(Set(ids).count, ids.count)
            XCTAssertTrue(b == ["nothing"] ? ids.count == 2 : (3...4).contains(ids.count), "\(a) \(b) \(ids)")
            if b == ["adhd"] { XCTAssertTrue(ids.contains("relate_tabs")) }
            if b == ["time"] { XCTAssertEqual(ids.first, "relate_coffee") }
            seen.insert(ids)
            // Home makes the plan from what was saved, and it is the plan that was on screen.
            for yes in [[], [ids[1]], [ids[0], ids[1]], ids] {
                var saved = a
                for id in ids { saved[id] = yes.contains(id) ? "yes" : "no" }
                XCTAssertEqual(StarterPlan(yes: StarterPlan.yesCards(in: saved, blockers: b), answers: saved, blockers: b).goals,
                               StarterPlan(yes: yes, answers: a, blockers: b).goals)
            }
        } } } }
        XCTAssertGreaterThan(seen.count, 20, "different people see different cards")
    }

    /// Answers to questions that are no longer asked change nothing.
    func testOldAnswersDoNoHarm() {
        let new = ["wakeup": "gt30", "energy": "low", "goal": "calm"]
        let old = new.merging(["sleep": "lt6", "support": "few", "relateYes": "3"]) { $1 }
        XCTAssertEqual(StarterPlan(yes: [], answers: old, blockers: ["adhd"]), StarterPlan(yes: [], answers: new, blockers: ["adhd"]))
        XCTAssertEqual(StarterPlan.said(answers: old, blockers: ["adhd"]), StarterPlan.said(answers: new, blockers: ["adhd"]))
    }

    func testNothingIsMadeUpWithoutAnswers() {
        let plan = StarterPlan(yes: [], answers: [:], blockers: [])
        XCTAssertEqual(plan.goals.count, 3)
        XCTAssertTrue(plan.goals.allSatisfy { $0.reason == nil })
        XCTAssertNil(plan.helloWhy)
        XCTAssertNil(plan.firstDay)
    }

    func testPlanIconsAreInTheAppAndPicturesUseThePlansWords() {
        for energy in ["low", "medium", "high"] { for goal in Self.quiz[2].options { for wake in Self.quiz[0].options {
            for b in Self.blockerSets {
                let a = ["energy": energy, "goal": goal, "wakeup": wake]
                for yes in [[], RelateStatement.all.map(\.id)] {
                    let plan = StarterPlan(yes: yes, answers: a, blockers: b)
                    for g in plan.goals { XCTAssertNotNil(UIImage(named: g.icon), "missing icon \(g.icon)") }
                    for card in plan.cards { XCTAssertTrue(plan.goals.contains { $0.title == card.habit }) }
                }
            }
        } } }
    }

    func testOwnHabitsFromThePlanScreenComeAfterThePlan() {
        UserDefaults.standard.set(["Feed the cat"], forKey: StarterFix.ownKey)
        defer { UserDefaults.standard.removeObject(forKey: StarterFix.ownKey) }
        let s = HabitStore(defaults: scratch(), live: false)
        s.useStarterPlan(answers: [:], blockers: [])
        XCTAssertEqual(s.habits.last?.title, "Feed the cat")
    }

    func testUsingThePlanReplacesTheBuiltInList() {
        let s = HabitStore(defaults: scratch(), live: false)
        s.useStarterPlan(answers: ["wakeup": "gt30", "relate_chair": "yes", "relate_tabs": "no"], blockers: [])
        XCTAssertEqual(s.today.map(\.title), ["Sit up, feet on the floor", "Put 5 things away", "Do one thing I like"])
        XCTAssertEqual(s.idleLine(asleep: false, part: .midday), "Slow mornings are OK. First: sit up, feet on the floor.")
    }

    func testThePlanNeverReplacesProgress() {
        let s = HabitStore(defaults: scratch(), live: false)
        _ = s.toggle(s.today[0])
        let before = s.habits.map(\.title)
        s.useStarterPlan(answers: ["wakeup": "gt30"], blockers: ["adhd"])
        XCTAssertEqual(s.habits.map(\.title), before)
    }

    // MARK: Moods (2026-12-15)

    func testAMoodKeepsItsReasonAndOldMoodsStillLoad() throws {
        let d = scratch()
        let s = HabitStore(defaults: d, live: false)
        XCTAssertEqual(s.checkIn(.foggy), 5)
        XCTAssertEqual(s.checkIn(.foggy, why: .noFood), 0, "adding the reason earns nothing more")
        let again = HabitStore(defaults: d, live: false)
        XCTAssertEqual(again.moodToday, .foggy)
        XCTAssertEqual(again.whyToday, .noFood)
        XCTAssertEqual(again.moods.count, 1)
        let old = try JSONDecoder().decode(MoodEntry.self, from: Data(#"{"date":0,"mood":"Okay"}"#.utf8))
        XCTAssertNil(old.why)
    }

    /// A store with one mood and one first habit on each day.
    private func moodStore(_ mood: Mood, firsts: [Int]) -> HabitStore {
        let d = scratch()
        let a = Habit(title: "Water", duration: "", icon: "icon-water", tileHex: 0, time: .morning)
        let b = Habit(title: "Walk", duration: "", icon: "icon-sneaker", tileHex: 0, time: .morning)
        var ticks: [Completion] = []
        for (i, f) in firsts.enumerated() {
            ticks.append(Completion(habitID: [a, b][1 - f].id, date: day(i + 1, hour: 15)))
            ticks.append(Completion(habitID: [a, b][f].id, date: day(i + 1, hour: 9)))
        }
        let snap = HabitStore.Snapshot(habits: [a, b], completions: ticks, paws: 0, tripIndex: 0, giftsReady: 0,
                                       startDate: day(1), moods: firsts.indices.map { MoodEntry(date: day($0 + 1), mood: mood) })
        d.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: d, live: false)
    }

    func testMoodPatternOnlySaysWhatIsTrue() {
        XCTAssertEqual(moodStore(.sparky, firsts: [0, 0, 1, 0]).moodPattern?.habit, "Water")
        XCTAssertNil(moodStore(.sparky, firsts: [0, 0, 0]).moodPattern, "three days are too few")
        XCTAssertNil(moodStore(.sparky, firsts: [0, 0, 1, 1]).moodPattern, "no habit came first three times")
        for hard in [Mood.foggy, .scattered, .stressed, .sad] {
            XCTAssertNil(moodStore(hard, firsts: [0, 0, 0, 0, 0]).moodPattern, "never about hard days")
        }
    }

    // MARK: Speed (2026-12-15: Home froze for seconds after half a year of ticks)

    /// Two years of use, five ticks a day with a gap now and then.
    private func longSave() -> (store: HabitStore, ticks: [Completion], start: Date) {
        let start = cal.date(byAdding: .day, value: -730, to: now)!
        let id = UUID()
        var ticks: [Completion] = []
        for d in 0..<730 where d % 9 != 0 && d % 100 != 3 {
            let day = cal.date(byAdding: .day, value: d, to: start)!
            for k in 0..<5 { ticks.append(Completion(habitID: id, date: day.addingTimeInterval(Double(k) * 600))) }
        }
        let defaults = scratch()
        let snap = HabitStore.Snapshot(habits: [], completions: ticks, paws: 0, tripIndex: 0, giftsReady: 0, startDate: start)
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return (HabitStore(defaults: defaults, live: false), ticks, start)
    }

    func testTwoYearsOfTicksAnswerAtOnce() {
        let s = longSave().store
        let from = Date()
        for _ in 0..<50 { _ = s.streak(asOf: now); _ = s.longestStreak(asOf: now) }
        XCTAssertLessThan(Date().timeIntervalSince(from), 0.5, "the streak must not read the whole history again each time")
    }

    func testTheKeptDayCountsMatchTheTicks() {
        let (s, ticks, start) = longSave()
        for d in stride(from: 0, through: 730, by: 13) {
            let day = cal.date(byAdding: .day, value: d, to: start)!
            XCTAssertEqual(s.wins(on: day), ticks.filter { cal.isDate($0.date, inSameDayAs: day) }.count)
        }
    }

    func testTickingChangesTheStreakAtOnce() {
        let s = HabitStore(defaults: scratch(), live: false)
        XCTAssertEqual(s.streak, 0)
        let habit = s.today[0]
        s.toggle(habit)
        XCTAssertEqual(s.streak, 1)
        XCTAssertEqual(s.wins(on: Date()), 1)
        s.toggle(s.habits.first { $0.id == habit.id }!)
        XCTAssertEqual(s.streak, 0)
        XCTAssertEqual(s.longestStreak, 0)
    }

    // MARK: Your own things on the wheel (2026-12-16)

    private func with(_ titles: [String]) -> HabitStore {
        let defaults = scratch()
        let snap = HabitStore.Snapshot(habits: titles.map { Habit(title: $0) }, completions: [],
                                       paws: 0, tripIndex: 0, giftsReady: 0, startDate: Date())
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: defaults, live: false)
    }

    func testTheWheelTakesThreeHabitsAndTwoNotes() {
        let s = with(["Water", "Walk", "Read", "Stretch"])
        s.dropInJar("Call the dentist")
        s.dropInJar("Pay the phone bill")
        let mine = s.mineForWheel
        XCTAssertEqual(mine.map(\.kind), [.habit, .habit, .habit, .note, .note])
        XCTAssertEqual(mine[3].text, "Pay the phone bill")       // the newest note first
        let wheel = Chore.wheel(on: now, mine: mine)
        XCTAssertEqual(wheel.count, 10)
        XCTAssertEqual(wheel.compactMap(\.mine).count, 5)
        XCTAssertEqual(Set(wheel.filter { $0.mine == nil }.map(\.group)).count, 5)   // one quest from every group
        XCTAssertEqual(Set(wheel.map(\.id)).count, 10)
        for i in wheel.indices where wheel[i].mine != nil {     // never side by side
            XCTAssertNil(wheel[(i + 1) % 10].mine)
        }
        XCTAssertEqual(with([]).mineForWheel, [])
    }

    func testAHabitDoneFromTheWheelIsTickedNotAPaidQuest() {
        let s = with(["Drink a glass of water"])
        let q = s.keepMine(s.mineForWheel[0])
        let earned = s.finishMine(q)
        XCTAssertGreaterThanOrEqual(earned, s.pawsPerHabit)
        XCTAssertTrue(s.habits[0].isDoneToday)
        XCTAssertEqual(s.paidQuests(), 0)
        XCTAssertEqual(s.questsDone(), 1, "it is one of the day's three")
        XCTAssertTrue(s.mineForWheel.isEmpty)
        XCTAssertEqual(s.finishMine(q), 0)                       // never twice
    }

    func testANoteDoneFromTheWheelPaysAndLeavesTheJar() {
        let s = with([])
        s.dropInJar("Answer the landlord")
        let q = s.keepMine(s.mineForWheel[0])
        XCTAssertEqual(s.finishMine(q, now: Date()), HabitStore.wheelPrize)
        XCTAssertTrue(s.brainDump.isEmpty)
        XCTAssertEqual(s.paidQuests(), 1)
    }

    func testAWaitingThingDoneElsewhereLeavesTheList() {
        let s = with(["Walk"])
        s.keepMine(s.mineForWheel[0])
        s.toggle(s.habits[0])
        s.pruneMine()
        XCTAssertTrue(s.waitingQuests.isEmpty)
    }

    func testOwnWordsFitOnASlice() {
        for text in ["Drink water and stretch", "Supercalifragilistic", "Walk", "Call mum about Sunday", "  x  "] {
            XCTAssertLessThanOrEqual(Chore.short(text).count, 11, text)
        }
        XCTAssertEqual(Chore.short("Walk"), "Walk")
        XCTAssertEqual(Chore.short("Take my meds"), "Take meds")
        XCTAssertEqual(Chore.short("Drink a glass of water"), "Drink water")
        XCTAssertEqual(Chore.short("Get out of bed"), "Out of bed")
    }

    func testAQuestNeverSaysTheSameAsYours() {
        for d in 1...30 {
            let wheel = Chore.wheel(on: day(d), mine: [MineTask(kind: .habit, ref: UUID(), text: "Drink a glass of water")])
            XCTAssertEqual(wheel.filter { $0.label.lowercased() == "drink water" }.count, 1)
            XCTAssertEqual(Set(wheel.map(\.id)).count, 10)
        }
    }

    func testMeiNicknameIsOptionalAndTrimmed() {
        let d = UserDefaults.standard
        let old = d.string(forKey: MeiName.key)
        defer { if let old { d.set(old, forKey: MeiName.key) } else { d.removeObject(forKey: MeiName.key) } }
        d.removeObject(forKey: MeiName.key)
        XCTAssertEqual(MeiName.shown, "Mei")
        d.set("   ", forKey: MeiName.key)
        XCTAssertEqual(MeiName.shown, "Mei")
        d.set("  Biscuit ", forKey: MeiName.key)
        XCTAssertEqual(MeiName.shown, "Biscuit")
        XCTAssertEqual(MeiName.clean("Sir Fluffington the Third").count, MeiName.maxLength)
    }

    func testOneGoodThingADayIsKeptAndSurvivesASave() {
        let defaults = scratch()
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertNil(s.goodThingToday)
        s.keepGoodThing("  The sun came out  ")
        XCTAssertEqual(s.goodThingToday?.text, "The sun came out")
        s.keepGoodThing("Tea with a friend")                 // one a day: changed, not added
        XCTAssertEqual(s.goodThings.count, 1)
        s.keepGoodThing(String(repeating: "a", count: 200))
        XCTAssertEqual(s.goodThingToday?.text.count, GoodThing.maxLength)
        s.keepGoodThing("Tea with a friend")
        let again = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(again.goodThingToday?.text, "Tea with a friend")
        again.keepGoodThing("   ")                            // an empty line takes it away
        XCTAssertNil(again.goodThingToday)
    }

    func testEveryPlaceHasATripStory() {
        XCTAssertEqual(Souvenir.stories.count, Souvenir.all.count)
        for place in Souvenir.all {
            XCTAssertFalse(place.story.isEmpty)
            let stop = "Stop" + place.place.replacingOccurrences(of: " ", with: "")
            for name in [place.asset, place.postcard, stop] { XCTAssertNotNil(UIImage(named: name), name) }
        }
        XCTAssertEqual(Set(RoadFind.things.flatMap { $0 }).count, RoadFind.things.flatMap { $0 }.count, "every find is its own")
        XCTAssertEqual([Souvenir.shown(0), Souvenir.shown(9), Souvenir.shown(10)], [10, 10, 20])
        for h in FriendHello.all { XCTAssertNotNil(UIImage(named: h.scene), h.scene) }
    }

    func testABreakHoldsTheStreakAndEnds() {
        let s = store(ticked: [1, 2, 3])
        XCTAssertEqual(s.streak(asOf: day(7)), 0)          // three days missed: the run is gone
        s.takeBreak(days: 3, now: day(4))                  // the 4th, 5th and 6th
        XCTAssertTrue(s.isOnBreak(day(6)))
        XCTAssertFalse(s.isOnBreak(day(7)))
        XCTAssertEqual(s.status(of: day(5), asOf: day(7)), .rest)
        XCTAssertEqual(s.streak(asOf: day(7)), 3)          // held, not grown

        let now = store(ticked: [])
        now.takeBreak(days: 7)
        XCTAssertNotNil(now.breakUntil)
        now.endBreak()
        XCTAssertNil(now.breakUntil)                     // "I'm back" ends it now
        XCTAssertFalse(now.isOnBreak(Date()))
    }

    func testQuietHoursMoveASnoozeToTheMorning() {
        let cal = Calendar.current
        let late = cal.date(bySettingHour: 23, minute: 10, second: 0, of: Date())!
        let morning = QuietHours.after(late)
        XCTAssertEqual(cal.component(.hour, from: morning), 8)
        XCTAssertTrue(cal.isDate(morning, inSameDayAs: cal.date(byAdding: .day, value: 1, to: late)!))
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
        XCTAssertEqual(QuietHours.after(noon), noon)
        XCTAssertTrue(QuietHours.holds(minutes: 23 * 60))
        XCTAssertFalse(QuietHours.holds(minutes: 9 * 60))
    }

    func testEveryNotificationCanCarryMeisFace() {
        XCTAssertNotNil(MeiFace.attachment())
        XCTAssertNotNil(MeiFace.attachment())         // a fresh copy each time
    }

    // MARK: Tiny steps (2026-12-21)

    private func splitHabit(_ rule: RepeatRule = .daily) -> (HabitStore, UUID) {
        let s = HabitStore(defaults: scratch(), live: false)
        let h = Habit(title: "Go for a walk", repeatRule: rule, steps: ["Shoes on", "Open the door", "Walk"])
        s.add(h)
        return (s, h.id)
    }

    func testStepsComeOneAtATimeAndTheLastTicksTheHabit() {
        let (s, id) = splitHabit()
        func h() -> Habit { s.habits.first { $0.id == id }! }
        XCTAssertEqual(h().currentStep?.text, "Shoes on")
        XCTAssertTrue(s.takeStep(h()))
        XCTAssertTrue(s.takeStep(h()))
        XCTAssertEqual(h().currentStep?.text, "Walk")
        s.undoStep(h())
        XCTAssertEqual(h().currentStep?.text, "Open the door")
        XCTAssertTrue(s.takeStep(h()))
        XCTAssertEqual(s.pawsEver, 0, "steps give no paws")
        XCTAssertFalse(s.takeStep(h()), "the last step ticks the habit")
        s.toggle(h())
        XCTAssertNil(h().currentStep)
        s.toggle(h())
        XCTAssertEqual(h().currentStep?.text, "Walk", "un-ticked: back on the last step")
    }

    func testStepsBeginAgainTheNextDayButNotForAOneTimeHabit() {
        let tomorrow = cal.date(byAdding: .day, value: 1, to: Date())!
        for (rule, left) in [(RepeatRule.daily, 0), (.once, 1)] {
            let (s, id) = splitHabit(rule)
            s.takeStep(s.habits.first { $0.id == id }!)
            XCTAssertEqual(s.habits.first { $0.id == id }!.stepsDone(on: tomorrow), left)
        }
    }

    func testEditingKeepsTheStepsThatReadTheSame() {
        let (s, id) = splitHabit()
        func h() -> Habit { s.habits.first { $0.id == id }! }
        s.takeStep(h()); s.takeStep(h())
        var changed = h()
        changed.steps = ["Shoes on", "Take the keys", "Walk", "Home again"]
        s.update(changed)
        XCTAssertEqual(h().currentStep?.text, "Take the keys")
        changed.steps = []
        s.update(changed)
        XCTAssertNil(h().currentStep)
    }

    func testAHabitFromAnOlderSaveHasNoStepsDone() throws {
        let old = #"{"id":"\#(UUID().uuidString)","title":"Walk","duration":"","icon":"icon-star","tileHex":1,"time":"Anytime","repeatRule":"Every day","steps":["A","B"]}"#
        XCTAssertEqual(try JSONDecoder().decode(Habit.self, from: Data(old.utf8)).currentStep?.text, "A")
    }

    // MARK: Yesterday (2026-12-21)

    /// A daily habit ticked on each of the days that many days ago; the first day is the earliest one.
    private func store(ago days: [Int], shown: Int? = nil, rule: RepeatRule = .daily) -> HabitStore {
        let defaults = scratch(), h = Habit(title: "Water", repeatRule: rule)
        let ticks = days.sorted(by: >).map { Completion(habitID: h.id, date: cal.date(byAdding: .day, value: -$0, to: Date())!) }
        let snap = HabitStore.Snapshot(habits: [h], completions: ticks, paws: 0, tripIndex: 0, giftsReady: 0,
                                       startDate: cal.date(byAdding: .day, value: -(days.max() ?? 0), to: Date())!,
                                       pawsEver: 0, streakShown: shown)
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: defaults, live: false)
    }
    private var yesterday: Date { cal.date(byAdding: .day, value: -1, to: Date())! }

    func testTickingYesterdaySavesTheStreak() {
        let s = store(ago: [8, 7, 6, 5, 4, 3, 2])
        XCTAssertTrue(s.offersYesterday())
        s.toggleYesterday(s.habits[0])
        XCTAssertEqual(s.streak, 8)
        XCTAssertEqual(s.wins(on: yesterday), 1)
        XCTAssertEqual(s.pawsEver, 5)
        XCTAssertFalse(s.habits[0].isDoneToday, "today is still open")
        XCTAssertFalse(s.offersYesterday())
        s.toggle(s.habits[0])
        XCTAssertEqual(s.streak, 9)
        s.toggleYesterday(s.habits[0])
        XCTAssertEqual(s.wins(on: yesterday), 0)
        XCTAssertTrue(s.habits[0].isDoneToday, "today's tick stays")
        XCTAssertEqual(s.pawsEver, 15, "today's 5 and its daily bonus of 10")
    }

    func testOnlyYesterdayCanBeFixed() {
        let s = store(ago: [5])
        XCTAssertTrue(s.canFix(yesterday))
        for n in [0, 2, 3, -1] { XCTAssertFalse(s.canFix(cal.date(byAdding: .day, value: -n, to: Date())!)) }
        let new = HabitStore(defaults: scratch(), live: false)
        XCTAssertFalse(new.canFix(yesterday), "not a day before the first one")
        new.toggleYesterday(new.habits[0])
        XCTAssertTrue(new.completions.isEmpty)
    }

    func testARepairedStreakDoesNotCelebrateOldDaysAgain() {
        // 10 days up to the day before yesterday; the lost streak was already noticed.
        let s = store(ago: Array(2...11), shown: 0)
        s.toggleYesterday(s.habits[0])
        XCTAssertEqual(s.streak, 11)
        XCTAssertNil(s.owedStreak(), "3 and 7 were celebrated before")
        // Day 7 itself, reached by yesterday's tick, is new.
        let t = store(ago: Array(2...7), shown: 0)
        t.toggleYesterday(t.habits[0])
        XCTAssertEqual(t.owedStreak(), 7)
    }

    func testYesterdayStaysAfterASave() {
        let defaults = scratch()
        let h = Habit(title: "Water")
        let snap = HabitStore.Snapshot(habits: [h], completions: [], paws: 0, tripIndex: 0, giftsReady: 0,
                                       startDate: cal.date(byAdding: .day, value: -4, to: Date())!)
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        let s = HabitStore(defaults: defaults, live: false)
        s.toggleYesterday(h)
        XCTAssertEqual(HabitStore(defaults: defaults, live: false).wins(on: yesterday), 1)
    }

    // MARK: Choose your days (2026-12-21)

    /// One habit with its own days, ticked on `days` of December 2026.
    private func daysStore(_ habit: Habit, ticked days: [Int]) -> HabitStore {
        let defaults = scratch()
        let snap = HabitStore.Snapshot(habits: [habit], completions: days.map { Completion(habitID: habit.id, date: day($0)) },
                                       paws: 0, tripIndex: 0, giftsReady: 0, startDate: day(1, hour: 8))
        defaults.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return HabitStore(defaults: defaults, live: false)
    }

    func testPickedDaysAreTheOnlyDaysItIsDue() {
        let h = Habit(title: "Laundry", repeatRule: .days, weekdays: [2, 5])      // Monday and Thursday
        let s = daysStore(h, ticked: [])
        XCTAssertEqual((7...13).filter { s.isDue(h, on: day($0)) || !s.habits(on: day($0)).isEmpty }, [7, 10])
        XCTAssertEqual((28...34).filter { s.isDue(h, on: day($0)) }.count, 2, "coming weeks too")
        XCTAssertTrue(h.repeatText.contains(", "))
        XCTAssertEqual(Habit(title: "A", repeatRule: .days, weekdays: []).repeatText, "Every day")
    }

    func testDaysWithNothingToDoKeepTheStreak() {
        let h = Habit(title: "Laundry", repeatRule: .days, weekdays: [2, 5])
        let s = daysStore(h, ticked: [3, 7, 10, 14])                               // Thu, Mon, Thu, Mon
        XCTAssertEqual(s.streak(asOf: now), 4)
        XCTAssertEqual(s.status(of: day(9), asOf: now), .rest)
        // One missed Monday is the week's rest day; missing the Thursday too ends it.
        XCTAssertEqual(daysStore(h, ticked: [3, 10, 14]).streak(asOf: now), 3)
        XCTAssertEqual(daysStore(h, ticked: [3, 14]).streak(asOf: now), 1)
    }

    func testTimesAWeekLeavesTheListOnceTheWeekHasThemAll() {
        let h = Habit(title: "Walk", repeatRule: .perWeek, timesAWeek: 3)
        let s = daysStore(h, ticked: [7, 8, 10])
        XCTAssertEqual((7...14).filter { s.isDue(h, on: day($0)) }, [7, 8, 9, 10, 14], "Thursday was the third, Monday starts again")
        XCTAssertEqual(s.timesDone(h, inWeekOf: day(13)), 3)
        XCTAssertEqual(s.weekLine(h, on: day(12)), "3 of 3 this week")
        XCTAssertEqual(s.weekLine(h, on: day(14)), "3 times this week", "never a zero")
        XCTAssertEqual(h.repeatText, "3 times a week")
    }

    func testTimesAWeekKeepsTheStreak() {
        let h = Habit(title: "Walk", repeatRule: .perWeek, timesAWeek: 3)
        XCTAssertEqual(daysStore(h, ticked: [1, 3, 5, 7, 9, 11, 15]).streak(asOf: now), 7)
        XCTAssertEqual(daysStore(h, ticked: [1, 3, 5, 15]).streak(asOf: now), 1, "a whole week without it ends the run")
        // The free days do not use up the weekly rest day.
        XCTAssertNil(daysStore(h, ticked: [7, 9, 11]).restDay(inWeekOf: day(8), asOf: now))
        // With a daily habit next to it, nothing is free.
        let s = daysStore(h, ticked: [1, 3, 5])
        s.add(Habit(title: "Water"))
        XCTAssertNil(s.freeDaysNow)
    }

    func testDaysSurviveASaveAndABrokenOneIsNotLost() {
        let defaults = scratch()
        let s = HabitStore(defaults: defaults, live: false)
        s.add(Habit(title: "Laundry", repeatRule: .days, weekdays: [2, 5]))
        s.add(Habit(title: "Walk", repeatRule: .perWeek, timesAWeek: 2))
        let again = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(again.habits.suffix(2).map(\.repeatRule), [.days, .perWeek])
        XCTAssertEqual(again.habits.last?.weeklyGoal, 2)
        XCTAssertEqual(again.habits.dropLast().last?.weekdays, [2, 5])
    }

    // MARK: Low energy day (2026-12-21)

    func testALowEnergyDayIsOneTinyHabitAndAFullDay() {
        let defaults = scratch()
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertTrue(s.canGoLow)
        s.startLowDay()
        XCTAssertEqual(s.today.map(\.duration), ["10 sec"], "the shortest one")
        XCTAssertEqual(s.currentBatch.count, 1)
        XCTAssertTrue(s.waitingForLater.isEmpty)
        let first = s.lowHabit
        s.swapLowHabit()
        XCTAssertNotEqual(s.lowHabit, first)

        let again = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(again.lowHabit?.id, s.lowHabit?.id, "still on after a restart")
        again.toggle(again.lowHabit!)
        XCTAssertTrue(again.allDoneToday)
        XCTAssertEqual(again.streak, 1)
        XCTAssertEqual(again.pawsEver, 15, "5 for the habit and the full day's 10")
        XCTAssertFalse(again.canGoLow)

        again.endLowDay()
        XCTAssertEqual(again.today.count, 7)
        XCTAssertEqual(again.doneTodayCount, 1, "the tick stays")
        XCTAssertFalse(again.canGoLow, "the day counts already")
    }

    func testALowEnergyDayEndsAtMidnightOrWithItsHabit() {
        let s = HabitStore(defaults: scratch(), live: false)
        s.setLowDay(LowDay(day: cal.startOfDay(for: Date().addingTimeInterval(-86_400)), habit: s.habits[0].id))
        XCTAssertNil(s.lowHabit)
        XCTAssertEqual(s.today.count, 7)
        s.startLowDay()
        s.delete(s.lowHabit!)
        XCTAssertNil(s.lowHabit)
        XCTAssertEqual(s.today.count, 6)
    }
}

@MainActor
final class FriendHelloTests: XCTestCase {
    func testEveryCardHasWordsThatFitAndMakesAPicture() throws {
        XCTAssertEqual(Set(FriendHello.all.map(\.id)).count, FriendHello.all.count)
        for h in FriendHello.all {
            XCTAssertLessThanOrEqual(h.words.count, FriendHello.longest)
            let url = try XCTUnwrap(HelloCard.file(h, words: h.words, from: FriendHello.from("Sam"), worn: [.beanie]))
            let picture = try XCTUnwrap(UIImage(contentsOfFile: url.path))
            XCTAssertEqual(picture.size.width * picture.scale, (HelloCard.size.width + 44) * 3)
            #if targetEnvironment(simulator)
            if let to = ProcessInfo.processInfo.environment["HELLO_OUT"] { try? Data(contentsOf: url).write(to: URL(fileURLWithPath: "\(to)/hello-\(h.id).png")) }
            #endif
        }
        XCTAssertEqual(FriendHello.from("  "), "From me and Mei")
        XCTAssertEqual(FriendHello.from("Sam"), "From Sam and Mei")
    }

    /// The moment after the wheel stops: the paw is on the slice when it takes it, nothing jumps from
    /// one frame to the next, the card ends exactly in its place, and no tap works before the quest is saved.
    func testMeiTakesTheSliceWithoutAJump() {
        func fx(_ t: Double, skip: Double? = nil) -> SliceFX {
            SliceFX(t: t, skipAt: skip, centre: CGPoint(x: 201, y: 380), unit: 0.75)
        }
        let grab = fx(SliceFX.grab), before = fx(SliceFX.grab - 0.0001)
        let paw = grab.mei()!.grip, held = before.slice(before.mei()!).hold
        XCTAssertEqual(paw.x, held.x, accuracy: 1)
        XCTAssertEqual(paw.y, held.y, accuracy: 1)

        var last: MeiAQ?
        for i in 0...200 {
            let mei = fx(Double(i) / 60).mei()
            if let a = last, let b = mei {
                XCTAssertLessThan(hypot(a.feet.x - b.feet.x, a.feet.y - a.lift - b.feet.y + b.lift), 75, "frame \(i)")
            }
            last = mei
        }
        let place = CGPoint(x: 201, y: 300), end = fx(SliceFX.card)
        XCTAssertEqual(end.flight(from: .zero, to: place).y, place.y, accuracy: 0.5)
        XCTAssertEqual(fx(SliceFX.length).cardLook().x, 1, accuracy: 0.01)
        XCTAssertFalse(fx(0.9, skip: 0.4).canTap)
        XCTAssertTrue(fx(1.6, skip: 0.4).canTap)
        XCTAssertTrue(fx(SliceFX.length).canTap)
    }
}
