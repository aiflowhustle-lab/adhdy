import Foundation

// MARK: - Choose your days (2026-12-21)
// Besides Once, Every day and Weekdays, a habit can come on picked weekdays ("Mon, Thu") or a number of
// times a week on any days ("3 times a week"). A day with nothing to do is never a missed day.

extension Habit {
    /// Calendar weekday numbers (1 = Sunday), in the order Mei shows a week: Monday first.
    static let weekOrder = [2, 3, 4, 5, 6, 7, 1]

    /// How often a flexible habit is meant to happen (1 to 6).
    var weeklyGoal: Int { min(6, max(1, timesAWeek ?? 3)) }

    /// What the add screen and My goals say: "Every day", "Mon, Thu", "3 times a week".
    var repeatText: String { Self.repeatText(repeatRule, days: weekdays ?? [], times: weeklyGoal) }

    static func repeatText(_ rule: RepeatRule, days: [Int], times: Int) -> String {
        switch rule {
        case .days:
            guard !days.isEmpty, days.count < 7 else { return RepeatRule.daily.rawValue }
            let names = Calendar.current.shortStandaloneWeekdaySymbols
            return weekOrder.filter(days.contains).map { names[$0 - 1] }.joined(separator: ", ")
        case .perWeek: return times == 1 ? "Once a week" : "\(times) times a week"
        default: return rule.rawValue
        }
    }

    /// The weekdays a repeating habit is meant for. Nil for one with no days of its own.
    var ownWeekdays: Set<Int>? {
        switch repeatRule {
        case .daily: return Set(1...7)
        case .weekdays: return Set(1...7).subtracting(Self.weekendDays)
        case .days: return weekdays.flatMap { $0.isEmpty ? nil : Set($0) } ?? Set(1...7)
        case .once, .perWeek: return nil
        }
    }

    /// Saturday and Sunday, or whatever the phone's region calls the weekend.
    static var weekendDays: Set<Int> {
        let cal = Calendar.current
        let days = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: Date()) }
        return Set(days.filter(cal.isDateInWeekend).map { cal.component(.weekday, from: $0) })
    }
}

extension HabitStore {
    /// Whether a habit is on the list of a day. One ticked on that day always is. A habit for some times
    /// a week is there every day until the week has them all.
    func isDue(_ habit: Habit, on day: Date) -> Bool {
        let cal = Calendar.current
        let today = cal.isDateInToday(day)
        if today ? habit.isDoneToday : ticked(habit.id, on: day) { return true }
        // A habit added later does not belong to the days before it, so it never looks missed there.
        if let added = habit.addedOn, cal.startOfDay(for: day) < cal.startOfDay(for: added) { return false }
        switch habit.repeatRule {
        case .once:
            return habit.doneOn == nil && (today || cal.startOfDay(for: day) > cal.startOfDay(for: Date()))
        case .perWeek:
            return timesDone(habit, inWeekOf: day, before: day) < habit.weeklyGoal
        default:
            return habit.ownWeekdays?.contains(cal.component(.weekday, from: day)) ?? true
        }
    }

    /// Days of that week (Monday first) with the habit ticked; `before` counts only the days before it.
    func timesDone(_ habit: Habit, inWeekOf day: Date, before: Date? = nil) -> Int {
        let cal = weekCalendar
        guard let start = cal.dateInterval(of: .weekOfYear, for: day)?.start else { return 0 }
        let end = before.map { cal.startOfDay(for: $0) }
        return (0..<7).filter { offset in
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { return false }
            return (end.map { d < $0 } ?? true) && ticked(habit.id, on: d)
        }.count
    }

    /// "1 of 3 this week", on the card of a habit for some times a week.
    func weekLine(_ habit: Habit, on day: Date) -> String? {
        guard habit.repeatRule == .perWeek else { return nil }
        let done = timesDone(habit, inWeekOf: day), goal = habit.weeklyGoal
        // Never a zero on a fresh week.
        guard done > 0 else { return goal == 1 ? "Once this week" : "\(goal) times this week" }
        return "\(done) of \(goal) this week"
    }

    /// The days of the coming week with no repeating habit to do: Mei sends no message then.
    func emptyDays(now: Date = Date()) -> [Date] {
        let cal = Calendar.current
        let repeating = habits.filter { $0.repeatRule != .once }
        guard !repeating.isEmpty else { return [] }
        return (0...7).compactMap { cal.date(byAdding: .day, value: $0, to: cal.startOfDay(for: now)) }
            .filter { day in !repeating.contains { isDue($0, on: day) } }
    }

    /// The free days the habits leave in a week, or nil with something to do every day.
    /// With picked days only, the other weekdays are free. With a "3 times a week" habit any day can be
    /// free, so the week has a number of free days instead.
    var freeDaysNow: DaySpan? {
        let repeating = habits.filter { $0.repeatRule != .once }
        let start = Calendar.current.startOfDay(for: Date())
        guard !repeating.isEmpty else { return nil }
        if repeating.allSatisfy({ $0.repeatRule == .weekdays }) { return DaySpan(from: start) }
        let fixed = repeating.compactMap(\.ownWeekdays).reduce(into: Set<Int>()) { $0.formUnion($1) }
        guard let times = repeating.filter({ $0.repeatRule == .perWeek }).map(\.weeklyGoal).max() else {
            let off = Set(1...7).subtracting(fixed)
            return off.isEmpty ? nil : DaySpan(from: start, weekdays: off.sorted())
        }
        let free = 7 - max(fixed.count, times)
        return free > 0 ? DaySpan(from: start, weekdays: [], free: free) : nil
    }
}
