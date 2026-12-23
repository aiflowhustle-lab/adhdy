import XCTest
@testable import adhdy

/// The day's first mood check-in: once a day, and never on top of another moment.
@MainActor
final class DailyMoodTests: XCTestCase {
    private var cal: Calendar { Calendar.current }
    private func at(_ hour: Int, day: Int = 10) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: 5))!
    }
    private func facts(_ hour: Int = 9, _ change: (inout DailyMood.Facts) -> Void = { _ in }) -> DailyMood.Facts {
        var f = DailyMood.Facts()
        f.now = at(hour)
        change(&f)
        return f
    }
    private func scratch() -> UserDefaults {
        let name = "daily-mood-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }

    func testTheFirstOpenOfTheDayGetsTheWholeMoment() {
        XCTAssertEqual(DailyMood.door(facts()), .full)
        XCTAssertEqual(DailyMood.door(facts { $0.shownOn = HabitStore.dayKey(self.at(9, day: 9)) }), .full, "yesterday's does not count")
    }

    func testOnlyOneBigScreenForEachOpening() {
        XCTAssertEqual(DailyMood.door(facts { $0.bigOneDue = true }), .card, "a streak, the week or a gift plays alone")
        XCTAssertEqual(DailyMood.door(facts { $0.busy = true }), .card, "nothing opens over something open")
        XCTAssertEqual(DailyMood.door(facts { $0.cameToDo = true }), .card, "from a reminder or the widget")
        XCTAssertEqual(DailyMood.door(facts { $0.onBreak = true }), .card)
    }

    func testOnceADayWhateverHappened() {
        let daily = DailyMood(defaults: scratch())
        XCTAssertEqual(DailyMood.door(facts { $0.shownOn = daily.shownOn }), .full)
        daily.markShown(on: at(9))                  // picked, skipped or the app was closed: all the same
        XCTAssertEqual(DailyMood.door(facts(20) { $0.shownOn = daily.shownOn }), .none)
        XCTAssertEqual(DailyMood.door(facts(20) { $0.shownOn = daily.shownOn; $0.bigOneDue = true }), .none, "no card either")
        var next = facts { $0.shownOn = daily.shownOn }
        next.now = at(7, day: 11)
        XCTAssertEqual(DailyMood.door(next), .full, "a new day")
    }

    func testTheCardCountsAsTheDaysOneAndIsOnlyForToday() {
        let daily = DailyMood(defaults: scratch())
        daily.showCard(on: at(9))
        XCTAssertTrue(daily.hasCard(on: at(21)))
        XCTAssertFalse(daily.hasCard(on: at(6, day: 11)))
        XCTAssertEqual(DailyMood.door(facts(21) { $0.shownOn = daily.shownOn }), .none)
        daily.dropCard()
        XCTAssertFalse(daily.hasCard(on: at(21)))
    }

    func testNeverAfterACheckInOrOnTheFirstDay() {
        XCTAssertEqual(DailyMood.door(facts { $0.checkedIn = true }), .none)
        XCTAssertEqual(DailyMood.door(facts { $0.firstDay = true }), .none)
    }

    func testStillUpAfterMidnightIsAskedInTheMorning() {
        XCTAssertEqual(DailyMood.door(facts(1)), .later)
        XCTAssertEqual(DailyMood.door(facts(5)), .full)
        XCTAssertEqual(DailyMood.door(facts { $0.active = false }), .later)
    }

    func testATapOnAReminderCountsForThatOpeningOnly() {
        let daily = DailyMood(defaults: scratch())
        XCTAssertFalse(daily.cameToDo(asOf: at(9)))
        daily.cameToDoSomething(at: at(9))
        XCTAssertTrue(daily.cameToDo(asOf: at(9).addingTimeInterval(1)))
        XCTAssertFalse(daily.cameToDo(asOf: at(10)))
    }

    /// The faces, Mei, the words and "Not now" fit every phone, also with bigger text.
    func testEverythingFitsOnEveryPhone() {
        let phones: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(375, 667, 20, 0), (375, 812, 50, 34), (402, 874, 59, 34), (440, 956, 62, 34)]
        for (w, h, top, bottom) in phones {
            for type in [1.0, 1.3, 2.0] {
                let plan = MoodLayout(size: CGSize(width: w, height: h), top: top, bottom: bottom, type: type)
                let name = "\(Int(w))x\(Int(h)) text \(type)"
                let last = plan.spot(.sad)
                XCTAssertLessThanOrEqual(last.y - plan.face / 2 + plan.rowHeight, h - bottom + 1, name)
                XCTAssertGreaterThanOrEqual(plan.meiWidth, 90, name)
                XCTAssertGreaterThan(plan.feet.y - plan.meiWidth * 0.93, plan.titleY + plan.titleHeight / 2 - 4, "Mei under the question, \(name)")
                XCTAssertLessThan(plan.feet.y, plan.gridTop, name)
                for mood in Mood.allCases {
                    let spot = plan.spot(mood), rows = MoodLayout.rows(mood.line)
                    XCTAssertEqual(plan.face(at: spot), mood, name)
                    XCTAssertGreaterThanOrEqual(spot.x - plan.face / 2, 0, name)
                    XCTAssertGreaterThanOrEqual(min(plan.cell, plan.rowHeight), 44, name)
                    XCTAssertLessThanOrEqual(rows.count, 2)
                    for row in rows {
                        let wide = (row as NSString).size(withAttributes: [.font: UIFont(name: "Nunito-Black", size: plan.lineSize) ?? .systemFont(ofSize: plan.lineSize, weight: .black)]).width
                        XCTAssertLessThan(wide, w - 24, "\(row), \(name)")
                    }
                    XCTAssertLessThanOrEqual(plan.badge(rows.count).y + plan.face * 0.6, h, name)
                    XCTAssertGreaterThan(plan.badge(rows.count).y - plan.face * 0.5, plan.lineY(rows.count) + plan.lineHeight(rows.count) / 2 - 8, "the face is under the words, \(name)")
                }
            }
        }
    }

    /// From the pick to Home in about three seconds, and the hard moods never buzz hard.
    func testItIsShortAndHardMoodsAreGentle() {
        for mood in Mood.allCases {
            XCTAssertLessThan(mood.leaves + MoodClock.leaving, 3.3)
            let c = MoodClock(t: 5, wait: 0, hover: nil, hoverFor: 0, pet: nil, pick: mood, r: 0, q: 0, skipping: false, still: false, morning: false)
            if mood.isHard { XCTAssertFalse(c.cues.contains { $0.feel == .firm }) }
        }
        XCTAssertTrue(Mood.stressed.isHard && Mood.sad.isHard)
    }
}
