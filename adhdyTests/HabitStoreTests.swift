import XCTest
@testable import adhdy

/// The rules a streak app must never get wrong (2026-12-15): streaks, the weekly rest day,
/// trips, midnight, saving, and the plan made from the welcome's answers. Every test uses its
/// own scratch save, so the app's real progress on the simulator is never touched.
@MainActor
final class HabitStoreTests: XCTestCase {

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
        XCTAssertEqual(s.stars, s.starsPerTrip)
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

    func testPlanAlwaysStartsWithWaterAndStaysSmall() {
        let plan = HabitStore.starterPlan(answers: [:], blockers: [])
        XCTAssertEqual(plan.first?.title, "Drink a glass of water")
        XCTAssertGreaterThanOrEqual(plan.count, 3)
        XCTAssertLessThanOrEqual(plan.count, 6)
    }

    func testSlowMorningsAndADHDShapeThePlan() {
        let plan = HabitStore.starterPlan(answers: ["wakeup": "gt30"], blockers: ["adhd"]).map(\.title)
        XCTAssertTrue(plan.contains("Get out of bed"))
        XCTAssertTrue(plan.contains("Take my meds"))
        let none = HabitStore.starterPlan(answers: ["wakeup": "0to10"], blockers: ["nothing"]).map(\.title)
        XCTAssertFalse(none.contains("Get out of bed"))
        XCTAssertFalse(none.contains("Take my meds"))
    }

    func testPutOffAndShortSleepAddTheirHabits() {
        let plan = HabitStore.starterPlan(answers: ["procrastinate": "yes", "sleep": "lt6"], blockers: []).map(\.title)
        XCTAssertTrue(plan.contains("Start one task for 2 minutes"))
        XCTAssertTrue(plan.contains("Phone on the charger at bedtime"))
    }

    func testPlanHasNoRepeatsAndOnlyRealIcons() {
        let plan = HabitStore.starterPlan(answers: ["goal": "active", "distraction": "very", "support": "few"],
                                          blockers: ["adhd", "plan", "motivation"])
        XCTAssertEqual(Set(plan.map(\.title)).count, plan.count)
        for h in plan { XCTAssertNotNil(UIImage(named: h.icon), "missing icon \(h.icon)") }
    }

    func testUsingThePlanReplacesTheBuiltInList() {
        let s = HabitStore(defaults: scratch(), live: false)
        s.useStarterPlan(answers: ["wakeup": "gt30"], blockers: [])
        XCTAssertTrue(s.habits.contains { $0.title == "Get out of bed" })
        XCTAssertEqual(s.idleLine, HabitStore.firstDayLine(answers: ["wakeup": "gt30"]))
    }

    func testThePlanNeverReplacesProgress() {
        let s = HabitStore(defaults: scratch(), live: false)
        _ = s.toggle(s.today[0])
        let before = s.habits.map(\.title)
        s.useStarterPlan(answers: ["wakeup": "gt30"], blockers: ["adhd"])
        XCTAssertEqual(s.habits.map(\.title), before)
    }

    // MARK: Moods and tiny friends (2026-12-15)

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
        XCTAssertNil(moodStore(.foggy, firsts: [0, 0, 0, 0, 0]).moodPattern, "never about hard days")
    }

    func testAFriendComesOnAGoodDayAndStays() {
        let d = scratch()
        let s = HabitStore(defaults: d, live: false, friendList: Friend.all)
        let three = Array(s.currentBatch)
        s.toggle(three[0]); s.toggle(three[1])
        XCTAssertTrue(s.friends.isEmpty)
        s.toggle(s.habits.first { $0.id == three[2].id }!)
        XCTAssertEqual(s.friends.map(\.id), ["Pip"])
        XCTAssertEqual(s.friendToGreet?.id, "Pip")
        XCTAssertNil(s.visitor, "not on Home before the hello")
        s.greeted(Friend.all[0])
        XCTAssertNil(s.friendToGreet)
        XCTAssertEqual(s.visitor?.id, "Pip")
        // Un-ticking and ticking again neither takes the friend away nor brings another.
        s.toggle(s.habits.first { $0.id == three[2].id }!)
        s.toggle(s.habits.first { $0.id == three[2].id }!)
        XCTAssertEqual(s.friends.count, 1)
        XCTAssertEqual(HabitStore(defaults: d, live: false, friendList: Friend.all).friends.count, 1)
        XCTAssertTrue(HabitStore(defaults: d, live: false, friendList: []).visitor == nil, "no picture, no friend")
    }

    func testTheNextFriendWaitsForItsGoodDays() {
        func friends(goodDaysBefore: [Int]) -> Int {
            let d = scratch()
            let met = [0, 1].map { FriendMet(id: Friend.all[$0].id, date: day($0 + 1, month: 1), greeted: true) }
            let claims = Dictionary(uniqueKeysWithValues: goodDaysBefore.map {
                (HabitStore.dayKey(day($0, month: 1)), [QuestKind.tickHabits]) })
            let h = Habit(title: "Water", duration: "", icon: "icon-water", tileHex: 0, time: .morning)
            let snap = HabitStore.Snapshot(habits: [h], completions: [], paws: 0, tripIndex: 0, giftsReady: 0,
                                           startDate: day(1, month: 1), questClaims: claims, friends: met)
            d.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
            let s = HabitStore(defaults: d, live: false, friendList: Friend.all)
            s.toggle(h)          // today is a good day too
            return s.friends.count
        }
        XCTAssertEqual(friends(goodDaysBefore: [1, 2]), 2, "the third friend needs two good days after the second")
        XCTAssertEqual(friends(goodDaysBefore: [1, 2, 5]), 3)
    }
}
