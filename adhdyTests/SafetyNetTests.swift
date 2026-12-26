import XCTest
@testable import adhdy

/// Written before the code was tidied (2026-12-26): what must stay the same whatever file the code lives in.
/// The save, word for word, and the streak rules, checked against a plain copy of how they were.
@MainActor
final class SafetyNetTests: XCTestCase {
    private func scratch() -> UserDefaults {
        let name = "goj.tests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    // MARK: The save

    /// Every field a phone can have saved, as text, so a renamed field or word in the code is noticed.
    private static let fullSave = """
    {"habits":[
       {"id":"11111111-1111-1111-1111-111111111111","title":"Drink water","duration":"1 min","icon":"icon-water","tileHex":14545661,
        "time":"Morning","repeatRule":"Every day","steps":["Find the glass","Drink"],"doneOn":804000000,"remindAt":540,
        "stepsTaken":1,"stepsOn":804000000,"addedOn":800000000},
       {"id":"22222222-2222-2222-2222-222222222222","title":"Gym","duration":"","icon":"icon-star","tileHex":14545661,
        "time":"Anytime","repeatRule":"Pick days","steps":[],"weekdays":[2,4]},
       {"id":"33333333-3333-3333-3333-333333333333","title":"Run","duration":"","icon":"icon-star","tileHex":14545661,
        "time":"Evening","repeatRule":"Times a week","steps":[],"timesAWeek":3}],
     "completions":[{"habitID":"11111111-1111-1111-1111-111111111111","date":803900000},
                    {"habitID":"11111111-1111-1111-1111-111111111111","date":804000000}],
     "paws":12,"tripIndex":3,"giftsReady":1,"startDate":800000000,"stars":77,
     "focusSession":{"task":"Gym","habitID":"22222222-2222-2222-2222-222222222222","minutes":10,"startedAt":804000000,
                     "endDate":804000600,"pausedRemaining":30,"activeSeconds":5},
     "focusLogs":[{"date":803900000,"minutes":10}],"parkedThoughts":["Call"],
     "moods":[{"date":803900000,"mood":"Foggy","why":"sleptBadly"},{"date":804000000,"mood":"Sparky"}],
     "brainDump":[{"id":"44444444-4444-4444-4444-444444444444","text":"Buy milk","doneOn":804000000}],
     "funMenu":[{"id":"55555555-5555-5555-5555-555555555555","text":"Dance"}],
     "windDown":[{"id":"66666666-6666-6666-6666-666666666666","text":"Dim"}],
     "questClaims":{"2026-06-20":["tickHabits","focusMinutes","moodCheckIn"]},
     "joinedEvents":["e"],"eventDays":{"e":["2026-06-20"]},"eventsWon":["f"],
     "ownedOutfits":["beanie","scarf","rug"],"wearing":"beanie","worn":["beanie","scarf"],
     "questDay":{"day":"2026-06-20","used":2},
     "choreLogs":[{"date":804000000,"chore":"Clear Chair","paws":5},{"date":804000000,"chore":"Run","goal":true}],
     "waitingQuests":[{"chore":4,"prize":10,"swapped":true},
        {"chore":-1,"prize":5,"mine":{"kind":"habit","ref":"33333333-3333-3333-3333-333333333333","text":"Run","picture":"icon-star"}},
        {"chore":-1,"prize":5,"mine":{"kind":"note","ref":"44444444-4444-4444-4444-444444444444","text":"Buy milk"}}],
     "lastWheelChore":7,"scratchCard":{"chore":9,"bonus":15,"revealed":true},
     "ownedDecor":["a"],"placedDecor":["a"],"setsDone":["snow"],
     "pawsEver":400,"dotsFound":1,"streakShown":7,"streakShownOn":804000000,"giftStars":20,
     "weekendsOff":[{"from":800000000,"to":801000000},{"from":801000000,"to":802000000,"weekdays":[1,7]},
                    {"from":802000000,"to":803000000,"weekdays":[],"free":4}],
     "goodThings":[{"id":"77777777-7777-7777-7777-777777777777","text":"Sun","date":804000000}],
     "breaks":[{"from":800100000,"to":800300000}],
     "lowDay":{"day":804000000,"habit":"11111111-1111-1111-1111-111111111111"}}
    """

    private func words(_ data: Data) throws -> NSDictionary {
        try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? NSDictionary)
    }

    func testEveryFieldOfASaveComesBackAsItWas() throws {
        let defaults = scratch(), data = Data(Self.fullSave.utf8)
        defaults.set(data, forKey: "goj.habits.v1")             // the key itself must never change
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertNil(defaults.data(forKey: HabitStore.unreadableKey), "all of it can be read")
        s.setLowDay(s.lowDay)                                   // saves, changes nothing
        let was = try words(data), now = try words(try XCTUnwrap(defaults.data(forKey: "goj.habits.v1")))
        XCTAssertEqual(Set(was.allKeys as! [String]), Set(now.allKeys as! [String]))
        for (key, value) in was { XCTAssertEqual(value as! NSObject, now[key] as? NSObject, "\(key)") }
    }

    func testTheICloudCopyIsTheSaveWithoutFeelings() throws {
        let snap = try JSONDecoder().decode(HabitStore.Snapshot.self, from: Data(Self.fullSave.utf8))
        let was = NSMutableDictionary(dictionary: try words(Data(Self.fullSave.utf8)))
        was.removeObjects(forKeys: ["moods", "lowDay"])
        was["questClaims"] = ["2026-06-20": ["tickHabits", "focusMinutes"]]
        XCTAssertEqual(try words(try JSONEncoder().encode(snap.forCloud)), was)
    }

    /// The first save there ever was: five fields.
    func testTheVeryFirstSaveStillLoads() {
        let defaults = scratch()
        defaults.set(Data("""
        {"habits":[],"completions":[{"habitID":"11111111-1111-1111-1111-111111111111","date":800000000}],"paws":20,"tripIndex":3,"giftsReady":1}
        """.utf8), forKey: "goj.habits.v1")
        let s = HabitStore(defaults: defaults, live: false)
        XCTAssertEqual(s.paws, 80)
        XCTAssertEqual(s.pawsEver, 95)
        XCTAssertEqual(s.stars, 60)
        XCTAssertEqual(s.giftStars, 20)
        XCTAssertEqual(s.startDate, Date(timeIntervalSinceReferenceDate: 800_000_000))
    }

    // MARK: The streak

    /// How the streak was counted on 2026-12-26, slowly and plainly.
    private struct Plain {
        let ticks: Set<Date>, start: Date, off: [DaySpan], breaks: [DaySpan], now: Date
        let cal: Calendar = { var c = Calendar.current; c.firstWeekday = 2; return c }()
        func dayOff(_ d: Date) -> Bool {
            off.contains { s in s.holds(d) && (s.weekdays.map { $0.contains(cal.component(.weekday, from: d)) } ?? cal.isDateInWeekend(d)) }
        }
        func onBreak(_ d: Date) -> Bool { breaks.contains { $0.holds(d) } }
        func rests(_ day: Date) -> (free: [Date], weekly: Date?) {
            var free: [Date] = [], weekly: Date?
            let week = cal.dateInterval(of: .weekOfYear, for: day)!
            var d = week.start
            while d < week.end, d < cal.startOfDay(for: now) {
                if d >= cal.startOfDay(for: start), !ticks.contains(d), !dayOff(d), !onBreak(d) {
                    if free.count < (off.last { $0.holds(d) }?.free ?? 0) { free.append(d) } else if weekly == nil { weekly = d }
                }
                d = cal.date(byAdding: .day, value: 1, to: d)!
            }
            return (free, weekly)
        }
        func kept(_ d: Date) -> Bool? {         // true: a tick, nil: a rest day, false: missed
            if ticks.contains(d) { return true }
            let r = rests(d)
            return dayOff(d) || onBreak(d) || r.weekly == d || r.free.contains(d) ? nil : false
        }
        var streak: Int {
            let today = cal.startOfDay(for: now)
            var n = ticks.contains(today) ? 1 : 0, d = cal.date(byAdding: .day, value: -1, to: today)!
            while d >= cal.startOfDay(for: start) {
                guard let k = kept(d) ?? nil else { if kept(d) == nil { d = cal.date(byAdding: .day, value: -1, to: d)!; continue } else { break } }
                if !k { break }
                n += 1
                d = cal.date(byAdding: .day, value: -1, to: d)!
            }
            return n
        }
        var longest: Int {
            var d = cal.startOfDay(for: start), run = 0, best = 0
            while d < cal.startOfDay(for: now) {
                switch kept(d) { case true?: run += 1; case false?: run = 0; case nil: break }
                best = max(best, run)
                d = cal.date(byAdding: .day, value: 1, to: d)!
            }
            if ticks.contains(d) { run += 1 }
            return max(best, run, streak)
        }
    }

    private struct Dice: RandomNumberGenerator {
        var x: UInt64
        mutating func next() -> UInt64 { x ^= x << 13; x ^= x >> 7; x ^= x << 17; return x }
    }

    func testTheStreakRulesAreWhatTheyWere() throws {
        let cal = Calendar.current
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12))!
        var dice = Dice(x: 20_261_226)
        for life in 0..<120 {
            let length = Int.random(in: 1...70, using: &dice), often = Double.random(in: 0.3...1, using: &dice)
            func at(_ back: Int, _ hour: Int = 0) -> Date {
                cal.date(byAdding: .day, value: -back, to: cal.startOfDay(for: now))!.addingTimeInterval(Double(hour) * 3600)
            }
            var ticks: [Completion] = []
            for back in (0...length).reversed() where Double.random(in: 0...1, using: &dice) < often {
                for _ in 0..<Int.random(in: 1...3, using: &dice) { ticks.append(Completion(habitID: UUID(), date: at(back, 9))) }
            }
            var off: [DaySpan] = [], breaks: [DaySpan] = []
            switch life % 5 {
            case 1: off = [DaySpan(from: at(length), to: life % 2 == 0 ? nil : at(length / 2))]
            case 2: off = [DaySpan(from: at(length), weekdays: [2, 5])]
            case 3: off = [DaySpan(from: at(length), weekdays: [], free: Int.random(in: 1...5, using: &dice))]
            default: break
            }
            if life % 3 == 0 { breaks = [DaySpan(from: at(length / 2), to: at(max(0, length / 2 - 4)))] }

            let defaults = scratch()
            var snap = HabitStore.Snapshot(habits: [], completions: ticks, paws: 0, tripIndex: 0, giftsReady: 0, startDate: at(length, 8))
            snap.weekendsOff = off
            snap.breaks = breaks
            defaults.set(try JSONEncoder().encode(snap), forKey: HabitStore.saveKey)
            let s = HabitStore(defaults: defaults, live: false)
            let plain = Plain(ticks: Set(ticks.map { cal.startOfDay(for: $0.date) }), start: at(length, 8), off: off, breaks: breaks, now: now)
            XCTAssertEqual(s.streak(asOf: now), plain.streak, "life \(life)")
            XCTAssertEqual(s.longestStreak(asOf: now), plain.longest, "life \(life)")
            for back in 0...length + 2 {
                let day = at(back)
                XCTAssertEqual(s.isDayOff(day), plain.dayOff(day))
                XCTAssertEqual(s.isOnBreak(day), plain.onBreak(day))
                XCTAssertEqual(s.restDay(inWeekOf: day, asOf: now), plain.rests(day).weekly)
                guard back > 0, back <= length else { continue }
                let status = s.status(of: day, asOf: now)
                switch plain.kept(day) {
                case true?: XCTAssertEqual(status, .done)
                case false?: XCTAssertEqual(status, .missed)
                case nil: XCTAssertEqual(status, .rest)
                }
            }
        }
    }
}
