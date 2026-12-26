import Foundation

// The save itself: every field a phone or iCloud can hold. Names and words in it must never change, only new
// optional fields may come (`SafetyNetTests` has them all as text). Reading a broken one is in `SaveSafety.swift`.

extension HabitStore {
    struct Snapshot: Codable {
        var habits: [Habit]
        var completions: [Completion]
        var paws: Int
        var tripIndex: Int
        var giftsReady: Int
        // Added later. Optional so saves from the first version still load.
        var startDate: Date?
        var stars: Int?
        var focusSession: FocusSession?
        var focusLogs: [FocusLog]?
        var parkedThoughts: [String]?
        var moods: [MoodEntry]?
        var brainDump: [ListItem]?
        var funMenu: [ListItem]?
        var windDown: [ListItem]?
        var questClaims: [String: [QuestKind]]?
        var joinedEvents: [String]?
        var eventDays: [String: [String]]?
        var eventsWon: [String]?
        var ownedOutfits: [OutfitID]?
        var wearing: OutfitID?         // the one piece, before slots; still written for older builds
        var worn: [OutfitID]?
        var questDay: QuestDay?        // the half-hour spins and cards of older saves are not read any more
        var choreLogs: [ChoreLog]?
        var waitingQuests: [WaitingQuest]?
        var lastWheelChore: Int?
        var scratchCard: ScratchCard?
        var ownedDecor: [String]?
        var placedDecor: [String]?
        var setsDone: [String]?
        // Longer trips (2026-12-16). A save without `pawsEver` is from when every trip was 25 paws.
        var pawsEver: Int?
        var dotsFound: Int?
        var streakShown: Int?
        var streakShownOn: Date?
        var giftStars: Int?
        var weekendsOff: [DaySpan]?
        var goodThings: [GoodThing]?
        var breaks: [DaySpan]?
        var lowDay: LowDay?
    }
}

extension HabitStore.Snapshot {
    /// The save as it goes to iCloud: without anything about how someone feels. Apple's rule 5.1.3 keeps health
    /// information out of iCloud, so moods, low energy days and the mark of a mood check-in stay on this phone.
    var forCloud: Self {
        var s = self
        s.moods = nil
        s.lowDay = nil
        s.questClaims = questClaims?.compactMapValues { let rest = $0.filter { $0 != .moodCheckIn }; return rest.isEmpty ? nil : rest }
        return s
    }

    /// Whether this copy is the same person's longer life: it began at least a day earlier, has more paws,
    /// and is not from before "Start over".
    func isOlderLife(ahead total: Int, since start: Date, defaults: UserDefaults) -> Bool {
        guard let first = firstDay else { return false }
        if let erased = defaults.object(forKey: HabitStore.startedOverKey) as? Date, first < erased { return false }
        return totalPaws > total && first < start.addingTimeInterval(-86_400)
    }
}
