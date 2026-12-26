import SwiftUI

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
    case days = "Pick days", perWeek = "Times a week"      // 2026-12-21, see HabitDays.swift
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
    var remindAt: Int? = nil             // minutes after midnight; nil = no reminder (added 2026-12-09)
    var stepsTaken: Int? = nil           // tiny steps done, in order, and the day they were (2026-12-21)
    var stepsOn: Date? = nil
    var weekdays: [Int]? = nil           // for "Pick days": 1 = Sunday (2026-12-21)
    var timesAWeek: Int? = nil           // for "Times a week"
    var addedOn: Date? = nil             // the day it was added; days before it never list it (2026-12-21)

    var tile: Color { Color(hex: tileHex) }

    var isDoneToday: Bool {
        guard let d = doneOn else { return false }
        return Calendar.current.isDateInToday(d)
    }
}

struct Completion: Codable {
    var habitID: UUID
    var date: Date
}
