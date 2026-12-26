import Foundation

/// What the streak, the calendar and Me ask for, worked out once from all the ticks and kept until a tick
/// changes (2026-12-15). Before, every question read the whole history again for every day, and Home froze
/// for seconds after half a year of use. One missed day a week counts as a rest day.
///
/// Knows nothing about saving or the screen: ticks and days off go in, answers come out. A class, so the
/// answers it has already worked out stay with it.
final class TickHistory {
    private let zone: TimeZone                  // a new time zone moves the midnights: count again
    private let start: Date                     // the first day with Mei
    private let daysOff: [DaySpan]
    private let breaks: [DaySpan]
    private var wins: [Date: Int] = [:]         // start of day -> ticks
    private var days: [UUID: Set<Date>] = [:]   // habit -> the days it was ticked
    private var streaks: [Date: Int] = [:]      // start of "now"'s day -> answer
    private var longest: [Date: Int] = [:]

    init(ticks: [Completion], start: Date, daysOff: [DaySpan], breaks: [DaySpan]) {
        let cal = Calendar.current
        zone = cal.timeZone
        self.start = start
        self.daysOff = daysOff
        self.breaks = breaks
        var day: DateInterval?              // ticks come in order, so most share the last one's day
        for c in ticks {
            if day == nil || c.date < day!.start || c.date >= day!.end { day = cal.dateInterval(of: .day, for: c.date) }
            let start = day?.start ?? cal.startOfDay(for: c.date)
            wins[start, default: 0] += 1
            days[c.habitID, default: []].insert(start)
        }
    }

    var isCurrent: Bool { zone == Calendar.current.timeZone }

    func wins(on day: Date) -> Int { wins[Calendar.current.startOfDay(for: day)] ?? 0 }

    func ticked(_ id: UUID, on day: Date) -> Bool { days[id]?.contains(Calendar.current.startOfDay(for: day)) ?? false }

    private func didWin(on day: Date) -> Bool { wins(on: day) > 0 }

    // MARK: Monthly keepsakes

    func keepsakeDays(inMonthOf day: Date) -> Int {
        let cal = Keepsake.calendar
        return wins.keys.filter { cal.isDate($0, equalTo: day, toGranularity: .month) }.count
    }

    func keepsakes(before: Date) -> Set<Int> {
        var days: [DateComponents: Int] = [:]
        for day in wins.keys where day < before {
            days[Keepsake.calendar.dateComponents([.year, .month], from: day), default: 0] += 1
        }
        return Set(days.filter { $0.value >= Keepsake.daysNeeded }.compactMap(\.key.month))
    }

    // MARK: Rest days

    /// The days of that week without a tick that keep the streak: first the free ones a "3 times a week"
    /// habit leaves, then the weekly rest day.
    func rests(inWeekOf day: Date, asOf now: Date) -> (free: [Date], weekly: Date?) {
        var cal = Calendar.current
        cal.firstWeekday = 2                // weeks start on Monday
        var free: [Date] = [], weekly: Date?
        guard let week = cal.dateInterval(of: .weekOfYear, for: day) else { return (free, weekly) }
        let first = cal.startOfDay(for: start)
        let todayStart = cal.startOfDay(for: now)
        var d = week.start
        while d < week.end && d < todayStart {
            if d >= first && !didWin(on: d) && !daysOff.isDayOff(d) && !breaks.isOnBreak(d) {
                let allowed = daysOff.last { $0.holds(d) }?.free ?? 0
                if free.count < allowed { free.append(d) } else if weekly == nil { weekly = d }
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        return (free, weekly)
    }

    func status(of day: Date, asOf now: Date) -> DayStatus {
        let cal = Calendar.current
        let d = cal.startOfDay(for: day)
        let todayStart = cal.startOfDay(for: now)
        if d == todayStart { return .today(wins(on: d)) }
        if d > todayStart || d < cal.startOfDay(for: start) { return .future }
        if didWin(on: d) { return .done }
        if daysOff.isDayOff(d) || breaks.isOnBreak(d) { return .rest }
        let rest = rests(inWeekOf: d, asOf: now)
        if rest.weekly == d || rest.free.contains(d) { return .rest }
        return .missed
    }

    // MARK: Streak

    func streak(asOf now: Date) -> Int {
        let key = Calendar.current.startOfDay(for: now)
        if let known = streaks[key] { return known }
        let answer = countStreak(asOf: now)
        streaks[key] = answer
        return answer
    }

    private func countStreak(asOf now: Date) -> Int {
        let cal = Calendar.current
        var count = didWin(on: now) ? 1 : 0
        guard var day = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: now)) else { return count }
        let first = cal.startOfDay(for: start)
        while day >= first {
            switch status(of: day, asOf: now) {
            case .done: count += 1
            case .rest: break
            default: return count
            }
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    func longestStreak(asOf now: Date) -> Int {
        let key = Calendar.current.startOfDay(for: now)
        if let known = longest[key] { return known }
        let answer = countLongest(asOf: now)
        longest[key] = answer
        return answer
    }

    private func countLongest(asOf now: Date) -> Int {
        let cal = Calendar.current
        var day = cal.startOfDay(for: start)
        let todayStart = cal.startOfDay(for: now)
        var run = 0, best = 0
        while day <= todayStart {
            switch status(of: day, asOf: now) {
            case .done: run += 1
            case .today(let n): if n > 0 { run += 1 }
            case .missed: run = 0
            case .rest, .future: break
            }
            best = max(best, run)
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return max(best, streak(asOf: now))
    }
}

extension [DaySpan] {
    /// A weekday with nothing to do.
    func isDayOff(_ day: Date) -> Bool {
        let cal = Calendar.current
        return contains { span in
            guard span.holds(day) else { return false }
            return span.weekdays.map { $0.contains(cal.component(.weekday, from: day)) } ?? cal.isDateInWeekend(day)
        }
    }

    func isOnBreak(_ day: Date) -> Bool {
        let d = Calendar.current.startOfDay(for: day)
        return contains { $0.holds(d) }
    }
}
