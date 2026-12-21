import Foundation
import WidgetKit

/// What the Home Screen widget shows. The widget (the `GojWidget` target) has its own copy of this
/// struct in `GojWidget/GojWidget.swift`: keep the stored fields the same.
struct GojWidgetSnapshot: Codable, Equatable {
    struct Item: Codable, Equatable {
        var id: String
        var title: String
        var done: Bool
    }
    var day: Date                 // start of the day this was written on
    var batch: [Item]             // the three on Home right now
    var fresh: [Item]             // the first three of a new day, for after midnight
    var doneToday: Int
    var streak: Int
    var worn: [String]            // outfit layer pictures, in drawing order
    var coat: String?             // "" or nil = white, else "Black", "Orange", "Grey", "Pink"
    var ahead: [[Item]]?          // the first three of each of the next 7 days (habits have their own days)

    static let group = "group.com.adhdy.app"
    static let key = "goj.widget.v2"
    /// Habits ticked on the widget while the app was not looking: [["id": uuid, "at": seconds]].
    static let ticksKey = "goj.widget.ticks"
}

extension HabitStore {
    /// Writes today's state where the widget can read it (the shared app group) and asks the system
    /// to redraw the widget, only when something it shows has changed.
    func publishWidget() {
        guard let shared = UserDefaults(suiteName: GojWidgetSnapshot.group) else { return }
        let list = today
        let cal = Calendar.current
        let ahead = (1...7).compactMap { cal.date(byAdding: .day, value: $0, to: cal.startOfDay(for: Date())) }
            .map { day in habits(on: day).prefix(batchSize).map { GojWidgetSnapshot.Item(id: $0.id.uuidString, title: $0.title, done: false) } }
        let snap = GojWidgetSnapshot(
            day: Calendar.current.startOfDay(for: Date()),
            batch: currentBatch.map { .init(id: $0.id.uuidString, title: $0.title, done: $0.isDoneToday) },
            fresh: ahead.first ?? [],
            doneToday: list.filter(\.isDoneToday).count,
            streak: streak,
            worn: (worn.filter { $0.slot == .floor } + worn.filter { $0.slot != .floor }).map(\.layer),
            coat: GojCoat.current.suffix,
            ahead: ahead
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys      // the same state always gives the same bytes
        guard let data = try? encoder.encode(snap), data != shared.data(forKey: GojWidgetSnapshot.key) else { return }
        shared.set(data, forKey: GojWidgetSnapshot.key)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Takes in the habits ticked on the widget since the app last looked (paws, streak and all).
    /// Returns true if one of them finished a trip.
    @discardableResult
    func takeWidgetTicks() -> Bool {
        guard let shared = UserDefaults(suiteName: GojWidgetSnapshot.group),
              let raw = shared.array(forKey: GojWidgetSnapshot.ticksKey) as? [[String: Any]], !raw.isEmpty else { return false }
        shared.removeObject(forKey: GojWidgetSnapshot.ticksKey)
        let ticks: [(UUID, Date)] = raw.compactMap { entry in
            guard let id = (entry["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let at = entry["at"] as? Double else { return nil }
            return (id, Date(timeIntervalSinceReferenceDate: at))
        }
        return applyTicks(ticks)
    }
}
