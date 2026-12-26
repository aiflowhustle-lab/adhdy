import SwiftUI

// What Home does next, worked out apart from the screen so it can be tested: `HomeView` only shows it.

/// The big moments Home owes, in the order they are shown, one at a time.
enum HomeDebt: Equatable {
    case dayDone, arrival, streak(Int), freshStart, firstTick

    static func next(_ store: HabitStore) -> HomeDebt? {
        if store.owedDayDone != nil { return .dayDone }
        if store.owesArrival { return .arrival }
        if let days = store.owedStreak() { return .streak(days) }
        if store.owesFreshStart() { return .freshStart }
        return store.owesFirstTick ? .firstTick : nil
    }
}

/// The week, the month's keepsake and Mei's gift of two days: one of them for each opening, and never
/// before the day's first goal is done.
enum HomeExtra {
    case week(WeekRecap), keepsake(Int), taste

    @MainActor static func next(_ store: HabitStore) -> HomeExtra? {
        guard store.doneTodayCount > 0, store.giftsReady == 0, store.focusSession == nil else { return nil }
        if let due = store.recapDue { return .week(due) }
        if let month = store.owedKeepsake() { return .keepsake(month) }
        return PlusTaste.isDue(store: store) ? .taste : nil
    }
}

/// What Mei does and says for a tick.
enum TickParty {
    typealias Steps = [(GojPet.Face, Double)]

    /// After the cheer: a dance and a proud pose for the whole set, the coin on a big streak day, or
    /// Mei's mood of the day, taken care of by the first tick.
    static func faces(finishesSet: Bool, dayDoneNext: Bool, bigStreak: @autoclosure () -> Bool, helpsMei: @autoclosure () -> Bool,
                      thanks: @autoclosure () -> GojPet.Face, still: Bool) -> Steps {
        if finishesSet {
            if dayDoneNext { return [] }        // under "Day done" the dance would happen unseen
            let dance: Steps = still ? [] : (0..<3).flatMap { _ in [(GojPet.Face.dance1, 0.3), (.dance2, 0.3)] }
            return dance + [(.proud, 1.6)]
        }
        if bigStreak() { return [(.streak, 2.0)] }
        // On her spot: she walked to the bowl for a day, and the owner had it taken off Home.
        return helpsMei() ? [(thanks(), 1.8)] : []
    }

    /// A daily bonus is named, so the extra paws are felt.
    static func words(tripDone: Bool, own: String?, bonus: Int, cheer: @autoclosure () -> String) -> String {
        if tripDone { return "Trip done! A gift is waiting." }
        return own ?? (bonus > 0 ? "Nice run. \(bonus) bonus paws." : cheer())
    }
}

/// Mei's hello for the day, and the words on a day that is not today.
enum HomeHello {
    /// `asks`: Mei's face for her mood of the day, when her line asks for the first tick.
    static func steps(away: Int, morning: Bool, asks: @autoclosure () -> GojPet.Face?, giftWaits: Bool) -> TickParty.Steps {
        var steps: TickParty.Steps
        if away >= 2 {
            steps = [(.miss, 2.6)]
        } else if morning {
            steps = [(.yawn, 1.1), (.stretch, 1.2), (.wave, 1.3)]
        } else if let asks = asks() {
            steps = [(.wave, 1.0), (asks, 1.8)]
        } else {
            steps = [(.wave, 1.6)]
        }
        if giftWaits { steps.append((.surprised, 1.2)) }
        return steps
    }

    static func line(past: Bool, planned: Bool, canFix: Bool, wins: @autoclosure () -> Int,
                     rest: @autoclosure () -> Bool, didOne: @autoclosure () -> Bool) -> String {
        guard past else { return planned ? "Here's what's planned. No rush." : "Nothing planned. Nice and open." }
        if canFix, planned, wins() == 0 { return "Did you do one yesterday? Tap it. It still counts." }
        if rest() { return "Rest day. That still counts." }
        return didOne() ? "Look at that day. You showed up." : "That day's done. No need to fix it."
    }
}
