import Foundation
import WidgetKit

/// What the Home Screen widget shows. The widget (the `GojWidget` target) has its own copy of this
/// struct in `GojWidget/GojWidget.swift`: keep the two the same.
struct GojWidgetSnapshot: Codable, Equatable {
    struct Item: Codable, Equatable {
        var title: String
        var done: Bool
    }
    var day: Date                 // start of the day this was written on
    var batch: [Item]             // the three on Home right now
    var fresh: [String]           // the first three of a new day, for after midnight
    var doneToday: Int
    var streak: Int
    var worn: [String]            // outfit layer pictures, in drawing order

    static let group = "group.com.adhdy.app"
    static let key = "goj.widget.v1"
}

extension HabitStore {
    private static var lastPublished: Data?

    /// Writes today's state where the widget can read it (the shared app group) and asks the system
    /// to redraw the widget, only when something it shows has changed.
    func publishWidget() {
        let list = today
        let snap = GojWidgetSnapshot(
            day: Calendar.current.startOfDay(for: Date()),
            batch: currentBatch.map { .init(title: $0.title, done: $0.isDoneToday) },
            fresh: list.prefix(batchSize).map(\.title),
            doneToday: list.filter(\.isDoneToday).count,
            streak: streak,
            worn: (worn.filter { $0.slot == .floor } + worn.filter { $0.slot != .floor }).map(\.layer)
        )
        guard let data = try? JSONEncoder().encode(snap), data != Self.lastPublished,
              let shared = UserDefaults(suiteName: GojWidgetSnapshot.group) else { return }
        Self.lastPublished = data
        shared.set(data, forKey: GojWidgetSnapshot.key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
