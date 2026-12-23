import Foundation

/// Nothing a person earned may get lost because one part of the save can't be read (2026-12-16).
/// Before, a single unknown word (a newer build's outfit, say) made the app drop the whole save and
/// start again, and that fresh start was then written over the save and over the copy in iCloud.
extension HabitStore.Snapshot {
    /// Reads a save. `whole` is false when some part could not be read and was left out.
    static func read(_ data: Data) -> (save: Self, whole: Bool)? {
        if let save = try? JSONDecoder().decode(Self.self, from: data) { return (save, true) }
        guard var raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }

        func fits<T: Decodable>(_ type: T.Type, _ value: Any) -> Bool {
            // In a list, because a single word is not a JSON document by itself.
            guard JSONSerialization.isValidJSONObject([value]),
                  let one = try? JSONSerialization.data(withJSONObject: [value]) else { return false }
            return (try? JSONDecoder().decode([T].self, from: one)) != nil
        }
        /// Keeps the items of a list that can be read.
        func sift<T: Decodable>(_ key: String, _ type: T.Type) {
            guard let value = raw[key], !fits([T].self, value) else { return }
            raw[key] = (value as? [Any] ?? []).filter { fits(T.self, $0) }
        }
        /// Leaves a single value out if it can't be read; the store then uses its usual start value.
        func check<T: Decodable>(_ key: String, _ type: T.Type) {
            if let value = raw[key], !fits(T.self, value) { raw[key] = nil }
        }

        // A habit is never dropped for an unknown time of day or repeat: it gets the plain ones.
        if let list = raw["habits"] as? [[String: Any]] {
            raw["habits"] = list.map { habit -> [String: Any] in
                guard !fits(Habit.self, habit) else { return habit }
                var fixed = habit
                if let t = habit["time"] as? String, TimeOfDay(rawValue: t) == nil { fixed["time"] = TimeOfDay.anytime.rawValue }
                if let r = habit["repeatRule"] as? String, RepeatRule(rawValue: r) == nil { fixed["repeatRule"] = RepeatRule.daily.rawValue }
                return fixed
            }
        }
        sift("habits", Habit.self)
        sift("completions", Completion.self)
        sift("focusLogs", FocusLog.self)
        sift("moods", MoodEntry.self)
        sift("brainDump", ListItem.self)
        sift("funMenu", ListItem.self)
        sift("windDown", ListItem.self)
        sift("ownedOutfits", OutfitID.self)
        sift("worn", OutfitID.self)
        sift("choreLogs", ChoreLog.self)
        sift("waitingQuests", WaitingQuest.self)
        sift("weekendsOff", DaySpan.self)
        sift("goodThings", GoodThing.self)
        sift("breaks", DaySpan.self)
        check("lowDay", LowDay.self)
        check("wearing", OutfitID.self)
        check("focusSession", FocusSession.self)
        check("scratchCard", ScratchCard.self)
        check("questDay", QuestDay.self)
        check("questClaims", [String: [QuestKind]].self)
        check("eventDays", [String: [String]].self)

        guard let clean = try? JSONSerialization.data(withJSONObject: raw),
              let save = try? JSONDecoder().decode(Self.self, from: clean) else { return nil }
        return (save, false)
    }

    /// Anything a person would miss.
    var hasProgress: Bool { !completions.isEmpty || paws > 0 || tripIndex > 0 }

    var totalPaws: Int { pawsEver ?? tripIndex * 25 + paws }
    var firstDay: Date? { startDate ?? completions.map(\.date).min() }
}

/// Days from `from` up to, not including, `to` (nil = still going on).
struct DaySpan: Codable, Equatable {
    var from: Date
    var to: Date?
    /// Free days (2026-12-21): the weekdays with nothing to do (nil = the weekend), or how many a week.
    var weekdays: [Int]?
    var free: Int?

    func holds(_ day: Date) -> Bool { day >= from && (to.map { day < $0 } ?? true) }
}
