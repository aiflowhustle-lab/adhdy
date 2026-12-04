import SwiftUI

enum DaySection: String, CaseIterable, Identifiable {
    case morning = "Morning"
    case afternoon = "Afternoon"
    case evening = "Evening"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .morning: return "sun.max"
        case .afternoon: return "cloud.sun"
        case .evening: return "moon.stars"
        }
    }
}

struct Habit: Identifiable {
    let id = UUID()
    var title: String
    var symbol: String          // SF Symbol name
    var tint: Color             // icon colour
    var tile: Color             // circle behind the icon
    var section: DaySection
    var reward: Int = 5         // leaves earned
    var isDone = false
}

extension Habit {
    static let samples: [Habit] = [
        Habit(title: "Drink a glass of water", symbol: "drop.fill",
              tint: Color(hex: 0x4FA3D1), tile: Color(hex: 0xDCEEF5), section: .morning),
        Habit(title: "Stretch for 2 minutes", symbol: "figure.flexibility",
              tint: Color(hex: 0xFF8A73), tile: Color(hex: 0xFFE7E1), section: .morning),
        Habit(title: "Open the curtains", symbol: "sun.max.fill",
              tint: Color(hex: 0xE8B84E), tile: Color(hex: 0xFBF0C9), section: .morning),
        Habit(title: "Step outside for 5 minutes", symbol: "figure.walk",
              tint: Theme.mint, tile: Color(hex: 0xE0F7EE), section: .afternoon),
        Habit(title: "Tidy one small thing", symbol: "sparkles",
              tint: Color(hex: 0x9B7BD8), tile: Color(hex: 0xEFE8FB), section: .afternoon),
        Habit(title: "Write one line in my journal", symbol: "book.closed.fill",
              tint: Theme.sky, tile: Theme.skyWash, section: .evening),
        Habit(title: "Phone down 30 min before bed", symbol: "moon.zzz.fill",
              tint: Color(hex: 0x6C7BD8), tile: Color(hex: 0xE6E9FB), section: .evening),
    ]
}

final class HabitStore: ObservableObject {
    @Published var habits: [Habit] = Habit.samples
    @Published var leaves = 0
    @Published var level = 1

    let leavesPerLevel = 15

    var habitsLeft: Int { habits.filter { !$0.isDone }.count }

    func habits(in section: DaySection) -> [Habit] {
        habits.filter { $0.section == section }
    }

    func toggle(_ habit: Habit) {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        habits[i].isDone.toggle()

        if habits[i].isDone {
            leaves += habits[i].reward
            while leaves >= leavesPerLevel {      // level up
                leaves -= leavesPerLevel
                level += 1
            }
        } else {
            leaves -= habits[i].reward
            while leaves < 0 && level > 1 {       // undo a level up
                level -= 1
                leaves += leavesPerLevel
            }
            leaves = max(0, leaves)
        }
    }

    func add(title: String, section: DaySection) {
        habits.append(Habit(title: title, symbol: "star.fill",
                            tint: Theme.sky, tile: Theme.skyWash, section: section))
    }
}
