import SwiftUI

// MARK: - Models

enum TimeOfDay: String, CaseIterable, Identifiable, Codable {
    case morning = "Morning", afternoon = "Afternoon", evening = "Evening", anytime = "Anytime"
    var id: String { rawValue }

    /// Icon asset shown next to the section title.
    var icon: String {
        switch self {
        case .morning: return "icon-sun"
        case .afternoon: return "icon-cloudsun"
        case .evening: return "icon-moon"
        case .anytime: return "icon-star"
        }
    }
}

enum RepeatRule: String, CaseIterable, Identifiable, Codable {
    case once = "Once", daily = "Every day", weekdays = "Weekdays"
    var id: String { rawValue }
}

struct Habit: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var duration: String = ""            // e.g. "2 min"
    var icon: String = "icon-star"       // asset name
    var tileHex: UInt32 = 0xDDF2FD       // pastel tile behind the icon
    var time: TimeOfDay = .anytime
    var repeatRule: RepeatRule = .daily
    var steps: [String] = []
    var doneOn: Date? = nil

    var tile: Color { Color(hex: tileHex) }

    var isDoneToday: Bool {
        guard let d = doneOn else { return false }
        return Calendar.current.isDateInToday(d)
    }

    var isDueToday: Bool {
        switch repeatRule {
        case .daily: return true
        case .weekdays: return !Calendar.current.isDateInWeekend(Date())
        case .once: return doneOn == nil || isDoneToday
        }
    }
}

struct Completion: Codable {
    var habitID: UUID
    var date: Date
}

// MARK: - Store

final class HabitStore: ObservableObject {
    @Published private(set) var habits: [Habit] = []
    @Published private(set) var completions: [Completion] = []
    @Published private(set) var paws = 0              // points toward the current trip
    @Published private(set) var tripIndex = 0         // which adventure Goj is on
    @Published private(set) var giftsReady = 0        // finished trips not opened yet

    let pawsPerHabit = 5
    let pawsPerTrip = 25
    let batchSize = 3                                 // habits shown at once
    let trips = ["Cloud Garden", "Starry Hill", "Rainbow Lake", "Snow Peak", "Moon Beach"]

    private let saveKey = "goj.habits.v1"

    init() {
        if !load() { seedStarterHabits() }
    }

    // MARK: Today

    /// Today's habits, sorted by time of day (then the order they were added).
    var today: [Habit] {
        let order = TimeOfDay.allCases
        return habits.enumerated()
            .filter { $0.element.isDueToday }
            .sorted {
                let a = order.firstIndex(of: $0.element.time) ?? 0
                let b = order.firstIndex(of: $1.element.time) ?? 0
                return a == b ? $0.offset < $1.offset : a < b
            }
            .map { $0.element }
    }

    /// The batch of up to 3 on screen. Ticked ones stay; the next 3 come once all 3 are done.
    var currentBatch: [Habit] {
        let list = today
        var start = 0
        while start < list.count {
            let chunk = Array(list[start..<min(start + batchSize, list.count)])
            if chunk.contains(where: { !$0.isDoneToday }) { return chunk }
            start += batchSize
        }
        return Array(list.suffix(min(batchSize, list.count)))   // everything done: show the last batch
    }

    /// Not-done habits that aren't in the current batch.
    var waitingForLater: [Habit] {
        let ids = Set(currentBatch.map(\.id))
        return today.filter { !ids.contains($0.id) && !$0.isDoneToday }
    }

    var doneTodayCount: Int { today.filter(\.isDoneToday).count }
    var allDoneToday: Bool { !today.isEmpty && today.allSatisfy(\.isDoneToday) }
    var tripName: String { trips[tripIndex % trips.count] }

    /// What Goj says when nothing is happening. Chill and cool.
    var idleLine: String {
        if today.isEmpty { return "Add one tiny thing. I'll be here." }
        if allDoneToday { return "Done for today. Rest is part of it." }
        if currentBatch.allSatisfy(\.isDoneToday) { return "All three. Take a breather." }
        if doneTodayCount == 0 { return "No rush. One thing. You got this." }
        return "Smooth. One more when you're ready."
    }

    /// What Goj says right after a tick.
    func cheerLine() -> String {
        if allDoneToday { return "That's everything. So cool." }
        if currentBatch.allSatisfy(\.isDoneToday) { return "All three. Take a breather." }
        return ["Nice. That's one. Easy.", "Smooth. Keep it chill.", "Look at you. Cool.", "Yep. You did that."].randomElement()!
    }

    // MARK: Actions

    /// Ticks or un-ticks a habit. Returns true if Goj just finished a trip.
    @discardableResult
    func toggle(_ habit: Habit) -> Bool {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return false }
        var finishedTrip = false
        if habits[i].isDoneToday {
            habits[i].doneOn = nil
            if let j = completions.lastIndex(where: { $0.habitID == habit.id && Calendar.current.isDateInToday($0.date) }) {
                completions.remove(at: j)
            }
            paws = max(0, paws - pawsPerHabit)
        } else {
            habits[i].doneOn = Date()
            completions.append(Completion(habitID: habit.id, date: Date()))
            paws += pawsPerHabit
            if paws >= pawsPerTrip {
                paws -= pawsPerTrip
                tripIndex += 1
                giftsReady += 1
                finishedTrip = true
            }
        }
        save()
        return finishedTrip
    }

    func add(_ habit: Habit) {
        habits.append(habit)
        save()
    }

    func delete(_ habit: Habit) {
        habits.removeAll { $0.id == habit.id }
        save()
    }

    func openGifts() {
        giftsReady = 0
        save()
    }

    // MARK: Streak (one missed day a week counts as a rest day)

    private func didWin(on day: Date) -> Bool {
        completions.contains { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    var streak: Int {
        var cal = Calendar.current
        cal.firstWeekday = 2
        var count = didWin(on: Date()) ? 1 : 0
        var restUsed: [Int: Int] = [:]
        guard var day = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date())) else { return count }
        for _ in 0..<365 {
            if didWin(on: day) {
                count += 1
            } else {
                let week = cal.component(.weekOfYear, from: day)
                if restUsed[week, default: 0] < 1 {
                    restUsed[week, default: 0] += 1
                } else {
                    break
                }
            }
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    // MARK: Saving

    private struct Snapshot: Codable {
        var habits: [Habit]
        var completions: [Completion]
        var paws: Int
        var tripIndex: Int
        var giftsReady: Int
    }

    private func save() {
        let snap = Snapshot(habits: habits, completions: completions, paws: paws, tripIndex: tripIndex, giftsReady: giftsReady)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func load() -> Bool {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return false }
        habits = s.habits
        completions = s.completions
        paws = s.paws
        tripIndex = s.tripIndex
        giftsReady = s.giftsReady
        return true
    }

    /// Starter habits for the first launch.
    private func seedStarterHabits() {
        habits = [
            Habit(title: "Drink a glass of water", duration: "1 min", icon: "icon-water", tileHex: 0xDDF2FD, time: .morning),
            Habit(title: "Stretch like a cat", duration: "2 min", icon: "icon-stretch", tileHex: 0xEEE8FC, time: .morning),
            Habit(title: "Open the curtains", duration: "10 sec", icon: "icon-curtains", tileHex: 0xFFF2D2, time: .morning),
            Habit(title: "Take my meds", duration: "10 sec", icon: "icon-pills", tileHex: 0xE0F7EE, time: .morning),
            Habit(title: "Walk to the mailbox", duration: "5 min", icon: "icon-sneaker", tileHex: 0xFFE7E1, time: .afternoon),
            Habit(title: "Reply to one text", duration: "1 min", icon: "icon-phone", tileHex: 0xE3E6FB, time: .afternoon),
            Habit(title: "Brain dump for 2 min", duration: "2 min", icon: "icon-notebook", tileHex: 0xEEE8FC, time: .evening),
        ]
        paws = 10
        save()
    }
}
