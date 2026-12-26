import XCTest
@testable import adhdy

/// What Home does next (`HomeTurns.swift`): the order of the big moments, Mei's part in a tick and her hello.
@MainActor
final class HomeTurnsTests: XCTestCase {
    private func store(goals: Int = 6, paws: Int = 0, trip: Int = 0, ticksOn back: [Int] = [], shown: Int = 0) -> (HabitStore, UserDefaults) {
        let name = "goj.tests.\(UUID().uuidString)", d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        let cal = Calendar.current, habits = (0..<goals).map { Habit(title: "Goal \($0)") }
        let ticks = back.sorted(by: >).map { Completion(habitID: habits[0].id, date: cal.date(byAdding: .day, value: -$0, to: Date())!) }
        var snap = HabitStore.Snapshot(habits: habits, completions: ticks, paws: paws, tripIndex: trip, giftsReady: 0,
                                       startDate: ticks.first?.date ?? Date())
        snap.pawsEver = 0
        snap.streakShown = shown
        d.set(try! JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
        return (HabitStore(defaults: d, live: false), d)
    }

    /// Everything at once: the day's three, a new place and a streak of three. One after the other, each once.
    func testTheBigMomentsComeInTheirOrder() {
        let (s, _) = store(paws: 10, ticksOn: [1, 2])
        XCTAssertNil(HomeDebt.next(s))
        for h in s.currentBatch { s.toggle(h) }
        XCTAssertEqual(HomeDebt.next(s), .dayDone)
        s.dayDoneWasShown()
        XCTAssertEqual(HomeDebt.next(s), .arrival)
        s.arrivalWasShown()
        XCTAssertEqual(HomeDebt.next(s), .streak(3))
        s.streakWasShown(3)
        XCTAssertNil(HomeDebt.next(s))
    }

    func testTheVeryFirstTickAndAFreshStart() {
        let (first, _) = store()
        first.toggle(first.today[0])
        XCTAssertEqual(HomeDebt.next(first), .firstTick)
        first.firstTickWasShown()
        XCTAssertNil(HomeDebt.next(first))

        let (again, _) = store(ticksOn: [20, 21])
        again.toggle(again.today[0])
        XCTAssertEqual(HomeDebt.next(again), .freshStart)
        again.freshStartWasShown()
        XCTAssertNil(HomeDebt.next(again))
    }

    func testAnExtraWaitsForTheDaysFirstGoal() {
        let (s, _) = store(ticksOn: Array(1...9))
        XCTAssertNil(HomeExtra.next(s))
        s.startFocus(task: "x", habitID: nil, minutes: 2)
        s.toggle(s.today[0])
        XCTAssertNil(HomeExtra.next(s), "not while a round is running")
    }

    // MARK: Mei's part

    private func names(_ steps: TickParty.Steps) -> String { steps.map { "\($0.0) \($0.1)" }.joined(separator: ", ") }
    private func faces(set: Bool = false, day: Bool = false, streak: Bool = false, helps: Bool = false, still: Bool = false) -> String {
        names(TickParty.faces(finishesSet: set, dayDoneNext: day, bigStreak: streak, helpsMei: helps, thanks: .proud, still: still))
    }

    func testMeiAfterATick() {
        XCTAssertEqual(faces(), "")
        XCTAssertEqual(faces(helps: true), "proud 1.8")
        XCTAssertEqual(faces(streak: true, helps: true), "streak 2.0")
        XCTAssertEqual(faces(set: true, day: true, streak: true), "")
        XCTAssertEqual(faces(set: true, still: true), "proud 1.6")
        XCTAssertEqual(faces(set: true), "dance1 0.3, dance2 0.3, dance1 0.3, dance2 0.3, dance1 0.3, dance2 0.3, proud 1.6")
    }

    func testMeisWordsAfterATick() {
        XCTAssertEqual(TickParty.words(tripDone: true, own: "Own", bonus: 10, cheer: "Cheer"), "Trip done! A gift is waiting.")
        XCTAssertEqual(TickParty.words(tripDone: false, own: "Own", bonus: 10, cheer: "Cheer"), "Own")
        XCTAssertEqual(TickParty.words(tripDone: false, own: nil, bonus: 10, cheer: "Cheer"), "Nice run. 10 bonus paws.")
        var asked = 0
        func cheer() -> String { asked += 1; return "Cheer" }
        XCTAssertEqual(TickParty.words(tripDone: false, own: nil, bonus: 0, cheer: cheer()), "Cheer")
        _ = TickParty.words(tripDone: true, own: nil, bonus: 0, cheer: cheer())
        XCTAssertEqual(asked, 1, "a line is only used up when it is said")
    }

    func testMeisHello() {
        func hello(_ away: Int, _ morning: Bool, _ asks: GojPet.Face? = nil, gift: Bool = false) -> String {
            names(HomeHello.steps(away: away, morning: morning, asks: asks, giftWaits: gift))
        }
        XCTAssertEqual(hello(1, true, .rest), "yawn 1.1, stretch 1.2, wave 1.3")
        XCTAssertEqual(hello(1, false), "wave 1.6")
        XCTAssertEqual(hello(1, false, .rest), "wave 1.0, rest 1.8")
        XCTAssertEqual(hello(2, true, .rest, gift: true), "miss 2.6, surprised 1.2")
    }

    func testTheWordsOnAnotherDay() {
        func line(past: Bool = true, planned: Bool = true, fix: Bool = false, wins: Int = 0, rest: Bool = false, did: Bool = false) -> String {
            HomeHello.line(past: past, planned: planned, canFix: fix, wins: wins, rest: rest, didOne: did)
        }
        XCTAssertEqual(line(past: false), "Here's what's planned. No rush.")
        XCTAssertEqual(line(past: false, planned: false), "Nothing planned. Nice and open.")
        XCTAssertEqual(line(fix: true, rest: true), "Did you do one yesterday? Tap it. It still counts.")
        XCTAssertEqual(line(planned: false, fix: true, rest: true), "Rest day. That still counts.")
        XCTAssertEqual(line(fix: true, wins: 1, did: true), "Look at that day. You showed up.")
        XCTAssertEqual(line(), "That day's done. No need to fix it.")
    }
}
