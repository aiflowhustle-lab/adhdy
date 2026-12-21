import Foundation

// MARK: - Low energy day (2026-12-21)
// One tap on Home leaves a single tiny habit for today, and doing it counts as a full day: the streak,
// the day's bonus and "Day done" all follow from today's list being that one habit. Over at midnight.

struct LowDay: Codable, Equatable {
    var day: Date           // start of the day it was asked for
    var habit: UUID
}

extension Habit {
    /// How long it takes, from words such as "10 sec" or "2 min". Three minutes when it does not say.
    var roughSeconds: Int {
        let words = duration.lowercased()
        guard let n = Int(words.prefix { $0.isNumber }) else { return 180 }
        if words.contains("sec") { return n }
        return words.contains("hour") ? n * 3600 : n * 60
    }
}

extension HabitStore {
    /// The one habit of a low energy day, while it is on.
    var lowHabit: Habit? {
        guard let lowDay, Calendar.current.isDateInToday(lowDay.day) else { return nil }
        return dueToday.first { $0.id == lowDay.habit }
    }

    /// Offered while nothing is ticked yet: after a tick the day already counts.
    var canGoLow: Bool {
        guard lowHabit == nil else { return false }
        let list = dueToday
        return list.count > 1 && !list.contains(where: \.isDoneToday)
    }

    /// Today's habits not done, the shortest first.
    private var easiest: [Habit] {
        dueToday.filter { !$0.isDoneToday }.enumerated()
            .sorted { ($0.element.roughSeconds, $0.offset) < ($1.element.roughSeconds, $1.offset) }
            .map(\.element)
    }

    func startLowDay() {
        guard canGoLow, let pick = easiest.first else { return }
        setLowDay(LowDay(day: Calendar.current.startOfDay(for: Date()), habit: pick.id))
    }

    /// Another small one instead, going round.
    func swapLowHabit() {
        let list = easiest
        guard let now = lowHabit, list.count > 1, let i = list.firstIndex(where: { $0.id == now.id }) else { return }
        setLowDay(LowDay(day: Calendar.current.startOfDay(for: Date()), habit: list[(i + 1) % list.count].id))
    }

    /// More energy after all: the whole list is back. What is ticked stays ticked.
    func endLowDay() { setLowDay(nil) }
}
