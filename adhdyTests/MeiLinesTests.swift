import XCTest
@testable import adhdy

/// What Mei says on Home: the right kind of line for the moment, and never the same one twice in a row.
@MainActor
final class MeiLinesTests: XCTestCase {
    typealias M = MeiLines.Moment

    private func scratch() -> UserDefaults {
        let name = "goj.tests.\(UUID().uuidString)"
        return UserDefaults(suiteName: name)!
    }

    /// Every moment there can be, a few values of each number.
    private func everyMoment(_ body: (M) -> Void) {
        for part in MeiLines.Part.allCases { for asleep in part == .night ? [true, false] : [false] {
        for mood in [nil] + Mood.allCases.map(Optional.some) { for lowDay in [false, true] { for onBreak in [false, true] {
        for (due, done, set) in [(0, 0, false), (1, 0, false), (1, 1, true), (5, 0, false), (5, 2, false), (5, 3, true), (5, 5, true)] {
        for hasGoals in due == 0 ? [true, false] : [true] { for streak in [0, 2, 3, 40] { for first in [true, false] {
        for day1 in done == 0 && streak == 0 ? [true, false] : [false] { for away in [0, 1, 2, 9] {
            body(M(part: part, asleep: asleep, mood: mood, onBreak: onBreak, lowDay: lowDay, hasGoals: hasGoals, due: due, done: done,
                   setDone: set, streak: streak, firstOfDay: first, firstDay: day1, daysAway: away))
        } } } } } } } } } } }
    }

    func testEveryGroupCanBeSaid() {
        var seen = Set<MeiLines.Group>()
        everyMoment { m in
            seen.insert(MeiLines.group(m))
            if m.done > 0 { seen.insert(MeiLines.tickGroup(m)) }
        }
        XCTAssertEqual(seen, Set(MeiLines.Group.allCases))
    }

    func testTheLineFitsTheMoment() {
        let night: Set<MeiLines.Group> = [.nightNone, .nightSome, .nightDone, .nightLow]
        let calm: Set<MeiLines.Group> = [.lowMood, .lowMoodRest, .nightLow, .onBreak]
        everyMoment { m in
            let g = MeiLines.group(m)
            XCTAssertEqual(night.contains(g), m.asleep, "sleepy lines exactly while Mei sleeps: \(m)")
            if [.stressed, .sad, .foggy].contains(m.mood) {
                XCTAssertTrue(calm.contains(g), "a hard mood wins: \(m)")
                if m.done > 0 { XCTAssertEqual(MeiLines.tickGroup(m), .tickLow) }
            }
            let name = g.rawValue
            if name.hasSuffix("None") { XCTAssertEqual(m.done, 0, "\(m)") }
            if name.hasSuffix("Some") { XCTAssertTrue(m.done > 0 && m.done < m.due, "\(m)") }
            if name.hasSuffix("Done") { XCTAssertTrue(m.done > 0 && (m.done == m.due || g == .setDone), "\(m)") }
            for p in MeiLines.Part.allCases where name.hasPrefix(p.rawValue) { XCTAssertEqual(m.part, p) }
            if g == .streak { XCTAssertTrue(m.streak >= 3 && m.done == 0 && m.firstOfDay) }
            if g == .back { XCTAssertTrue(m.daysAway >= 2 && m.done == 0) }
            if g == .lowMoodRest { XCTAssertTrue(m.done == m.due) }
        }
    }

    func testTheHoursOfTheDay() {
        func part(_ h: Int) -> MeiLines.Part { .init(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: h))!) }
        XCTAssertEqual([4, 5, 10, 11, 16, 17, 21, 22, 23, 0].map(part),
                       [.night, .morning, .morning, .midday, .midday, .evening, .evening, .night, .night, .night])
    }

    func testOneLineAllVisitAndNoneTwiceInARow() {
        let d = scratch(), lines = MeiLines(defaults: d)
        for group in MeiLines.Group.allCases {
            let more = group == .middayNone ? ["Extra."] : []
            let all = Set(group.lines + more)
            XCTAssertGreaterThanOrEqual(all.count, 3)
            var last: String?
            for _ in 0..<4 {                                   // four times through the group
                var round = Set<String>()
                for _ in all.indices {
                    lines.newVisit()
                    let line = lines.line(group, more: more)
                    XCTAssertEqual(lines.line(group, more: more), line, "the same all visit")
                    XCTAssertNotEqual(line, last)
                    round.insert(line)
                    last = line
                }
                XCTAssertEqual(round, all, "\(group) is used up before anything comes back")
            }
        }
        // Another launch goes on where this one stopped.
        let said = lines.next(.tick)
        XCTAssertNotEqual(MeiLines(defaults: d).next(.tick), said)
    }

    func testDaysAwayAndTheFirstVisitOfTheDay() {
        let d = scratch(), lines = MeiLines(defaults: d)
        XCTAssertTrue(lines.firstOfDay); XCTAssertEqual(lines.daysAway, 0)
        lines.newVisit()
        XCTAssertFalse(lines.firstOfDay)
        lines.newVisit(at: Date().addingTimeInterval(3 * 86400))
        XCTAssertTrue(lines.firstOfDay); XCTAssertEqual(lines.daysAway, 3)
    }

    func testEveryLineIsKindAndFitsOneRowOnASmallPhone() {
        let font = UIFont(name: "Nunito-ExtraBold", size: 14)!
        var all: [String] = []
        for g in MeiLines.Group.allCases { all += g.lines }
        XCTAssertEqual(Set(all).count, all.count, "no line is in two groups")
        for line in all + MeiMood.allCases.flatMap({ [$0.ask, $0.after, $0.thanks] }) {
            let words = MeiLines.filled(line, streak: 128)
            XCTAssertFalse(words.contains("{"), words)
            for bad in ["miss", "forgot", "should", "must", "lazy", "fail", "habit", "again?", "why"] {
                XCTAssertFalse(words.lowercased().contains(bad), "\(words): \(bad)")
            }
            let width = (words as NSString).size(withAttributes: [.font: font]).width
            XCTAssertLessThanOrEqual(width, 375 - 56, words)
        }
    }

    func testTheStoreSaysTheRightThing() {
        let s = HabitStore(defaults: scratch(), live: false)
        let first = s.idleLine(asleep: false, part: .morning)
        XCTAssertTrue(MeiLines.Group.firstDay.lines.map { MeiLines.filled($0, streak: 0) }.contains(first))
        XCTAssertEqual(s.idleLine(asleep: false, part: .morning), first)
        XCTAssertTrue(s.idleLine(asleep: true, part: .night).contains("leep") || s.idleLine(asleep: true, part: .night).contains("Zzz")
                      || s.idleLine(asleep: true, part: .night).contains("rest"))
        _ = s.toggle(s.today[0])
        XCTAssertTrue((MeiLines.Group.middaySome.lines + [MeiMood.of().after]).contains(s.idleLine(asleep: false, part: .midday)))
        _ = s.checkIn(.sad)
        XCTAssertTrue(MeiLines.Group.lowMood.lines.contains(s.idleLine(asleep: false, part: .midday)))
        XCTAssertTrue(MeiLines.Group.tickLow.lines.contains(s.cheerLine()))
    }
}
