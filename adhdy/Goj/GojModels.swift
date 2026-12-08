import SwiftUI

// Models added for Focus, Brain tools, Quests and Progress.
// Everything here is Codable and saved with the rest of HabitStore.

// MARK: - Focus

/// A focus session in progress. Time is kept with dates, not a counter,
/// so it stays right when the app is in the background or closed.
struct FocusSession: Codable, Equatable {
    var task: String
    var habitID: UUID?
    var minutes: Int
    var startedAt: Date
    var endDate: Date                 // when it ends if it keeps running
    var pausedRemaining: TimeInterval? // set while paused
    var activeSeconds: TimeInterval = 0 // time already counted before the last resume

    var isPaused: Bool { pausedRemaining != nil }
    var total: TimeInterval { TimeInterval(minutes * 60) }

    func remaining(at now: Date = Date()) -> TimeInterval {
        if let p = pausedRemaining { return max(0, p) }
        return max(0, endDate.timeIntervalSince(now))
    }

    func isFinished(at now: Date = Date()) -> Bool { remaining(at: now) <= 0 }

    /// Seconds actually spent focusing so far.
    func elapsed(at now: Date = Date()) -> TimeInterval { min(total, total - remaining(at: now)) }
}

/// Focus minutes logged on a day.
struct FocusLog: Codable {
    var date: Date
    var minutes: Int
}

/// A chore from the Chore Wheel marked as done.
struct ChoreLog: Codable {
    var date: Date
    var chore: String
}

/// The Lucky Paw card on the table: which chore is under the silver, its bonus paws, and
/// whether it has been revealed.
struct ScratchCard: Codable, Equatable {
    var chore: Int          // index into Chore.all
    var bonus: Int          // 5, 10, 15 or 20
    var revealed = false
}

// MARK: - Mood

enum Mood: String, CaseIterable, Identifiable, Codable {
    case sparky = "Sparky", okay = "Okay", scattered = "Scattered", foggy = "Foggy"
    var id: String { rawValue }

    var color: Color {
        switch self {
        case .sparky: return Theme.sky
        case .okay: return Color(hex: 0x9BE3C9)
        case .scattered: return Color(hex: 0xFFD66B)
        case .foggy: return Color(hex: 0xC9B6F0)
        }
    }

    var blurb: String {
        switch self {
        case .sparky: return "Lots of energy"
        case .okay: return "Steady enough"
        case .scattered: return "All over the place"
        case .foggy: return "Slow and blurry"
        }
    }

    var pose: String {
        switch self {
        case .sparky: return "PoseCheer"
        case .okay: return "PoseCalm"
        case .scattered: return "PoseDizzy"
        case .foggy: return "PoseSleepy"
        }
    }
}

struct MoodEntry: Codable {
    var date: Date
    var mood: Mood
}

// MARK: - Lists for Brain tools

/// A line in the brain dump, fun menu or wind-down list.
struct ListItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var doneOn: Date? = nil

    var isDoneToday: Bool {
        guard let d = doneOn else { return false }
        return Calendar.current.isDateInToday(d)
    }
}

// MARK: - Quests

enum QuestKind: String, Codable, CaseIterable, Identifiable {
    case tickHabits, focusMinutes, moodCheckIn
    var id: String { rawValue }
}

struct Quest: Identifiable {
    var kind: QuestKind
    var title: String
    var icon: String
    var tile: Color
    var progress: Int
    var goal: Int
    var reward: Int          // paws
    var claimed: Bool

    var id: QuestKind { kind }
    var isDone: Bool { progress >= goal }
    var fraction: CGFloat { goal == 0 ? 1 : min(1, CGFloat(progress) / CGFloat(goal)) }
}

// MARK: - Seasonal events

struct SeasonalEvent: Identifiable {
    var id: String
    var name: String
    var season: String
    var start: Date
    var end: Date                // last day, inclusive
    var prize: String            // what the copy promises
    var prizeOutfit: OutfitID?   // outfit you win, if any
    var prizeStars: Int          // stars you win otherwise
    var daysNeeded: Int          // days with all 3 quests done

    /// Events repeat every year on the same dates.
    static func events(around date: Date) -> [SeasonalEvent] {
        let cal = Calendar.current
        let year = cal.component(.year, from: date)
        func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
            cal.date(from: DateComponents(year: y, month: m, day: day)) ?? date
        }
        var list: [SeasonalEvent] = []
        for y in [year - 1, year, year + 1] {
            list.append(SeasonalEvent(id: "cloud-picnic-\(y)", name: "Cloud Picnic", season: "Spring event",
                                      start: d(y, 3, 20), end: d(y, 3, 30),
                                      prize: "Win 50 stars", prizeOutfit: nil, prizeStars: 50, daysNeeded: 5))
            list.append(SeasonalEvent(id: "rainbow-lake-\(y)", name: "Rainbow Lake Days", season: "Summer event",
                                      start: d(y, 6, 21), end: d(y, 7, 1),
                                      prize: "Win 50 stars", prizeOutfit: nil, prizeStars: 50, daysNeeded: 5))
            list.append(SeasonalEvent(id: "leaf-pile-\(y)", name: "Leaf Pile Week", season: "Autumn event",
                                      start: d(y, 9, 22), end: d(y, 10, 2),
                                      prize: "Win 50 stars", prizeOutfit: nil, prizeStars: 50, daysNeeded: 5))
            list.append(SeasonalEvent(id: "stargazing-\(y)", name: "Stargazing Week", season: "Winter event",
                                      start: d(y, 12, 1), end: d(y, 12, 14),
                                      prize: "Win Goj's star scarf", prizeOutfit: .scarf, prizeStars: 0, daysNeeded: 5))
        }
        return list.sorted { $0.start < $1.start }
    }

    /// The event running now, or the next one.
    static func current(at date: Date = Date()) -> SeasonalEvent? {
        let today = Calendar.current.startOfDay(for: date)
        return events(around: date).first { $0.end >= today }
    }

    func isRunning(at date: Date = Date()) -> Bool {
        let today = Calendar.current.startOfDay(for: date)
        return start <= today && today <= end
    }

    func daysLeft(at date: Date = Date()) -> Int {
        let today = Calendar.current.startOfDay(for: date)
        return (Calendar.current.dateComponents([.day], from: today, to: end).day ?? 0) + 1
    }

    func daysUntilStart(at date: Date = Date()) -> Int {
        let today = Calendar.current.startOfDay(for: date)
        return Calendar.current.dateComponents([.day], from: today, to: start).day ?? 0
    }
}

// MARK: - Goj's closet

enum OutfitID: String, Codable, CaseIterable, Identifiable {
    case scarf, beanie, bowTie, rug
    var id: String { rawValue }

    var name: String {
        switch self {
        case .scarf: return "Scarf"
        case .beanie: return "Beanie"
        case .bowTie: return "Bow tie"
        case .rug: return "Rug"
        }
    }

    var icon: String {
        switch self {
        case .scarf: return "icon-scarf"
        case .beanie: return "icon-beanie"
        case .bowTie: return "icon-bow"
        case .rug: return "icon-rug"
        }
    }

    var tile: Color {
        switch self {
        case .scarf: return Theme.tileBlue
        case .beanie: return Theme.tileCoral
        case .bowTie: return Theme.tileLavender
        case .rug: return Theme.tileMint
        }
    }

    /// Price in stars.
    var price: Int {
        switch self {
        case .scarf: return 25
        case .beanie: return 30
        case .bowTie: return 40
        case .rug: return 60
        }
    }
}

// MARK: - Day status for the streak card

enum DayStatus: Equatable {
    case done          // at least one tick
    case rest          // missed, but it's the week's rest day
    case missed        // missed, not covered
    case today(Int)    // today, with today's wins
    case future        // later this week, or before you started
}
