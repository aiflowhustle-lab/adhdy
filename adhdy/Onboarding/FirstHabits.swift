import SwiftUI

/// "Here's where we start" (owner, 2026-12-18): after "Mei's got you", the person's first habits as
/// picture cards, each one the fix for a relate picture they said Yes to (the same woman, same
/// scene), plus water, meds and getting up from the quiz. They come already picked; a tap unpicks.
/// Shows only once the fix pictures are in the app (`design/art-brief/pack28/`); until then
/// Home's first habits come from `HabitStore.starterPlan` as before.
struct StarterFix: Identifiable, Equatable {
    /// The picture's name in the asset catalogue, also what is saved in `pickedKey`.
    var image: String
    var habit: String
    var duration: String
    var icon: String
    var tile: UInt32
    var time: TimeOfDay
    /// The relate picture this one answers (nil: it comes from the quiz instead).
    var answers: String?
    var id: String { image }

    var asHabit: Habit { Habit(title: habit, duration: duration, icon: icon, tileHex: tile, time: time) }

    static let all: [StarterFix] = [
        .init(image: "fix_chair", habit: "Put 5 things away", duration: "2 min", icon: "icon-laundry",
              tile: 0xEEE8FC, time: .evening, answers: "relate_chair"),
        .init(image: "fix_tabs", habit: "One tab, one task", duration: "1 min", icon: "icon-tabs",
              tile: 0xE3E6FB, time: .anytime, answers: "relate_tabs"),
        .init(image: "fix_coffee", habit: "Coffee while it's warm", duration: "5 min", icon: "icon-coffee",
              tile: 0xFFE7E1, time: .morning, answers: "relate_coffee"),
        .init(image: "fix_doorway", habit: "Say it out loud first", duration: "10 sec", icon: "icon-chat",
              tile: 0xDDF2FD, time: .anytime, answers: "relate_doorway"),
        .init(image: "fix_phone", habit: "Phone face down", duration: "10 min", icon: "icon-phone",
              tile: 0xE3E6FB, time: .afternoon, answers: "relate_time"),
        .init(image: "fix_water", habit: "Drink a glass of water", duration: "1 min", icon: "icon-water",
              tile: 0xDDF2FD, time: .morning, answers: "relate_hyperfocus"),
        .init(image: "fix_meds", habit: "Take my meds", duration: "10 sec", icon: "icon-pills",
              tile: 0xE0F7EE, time: .morning, answers: nil),
        .init(image: "fix_bed", habit: "Get out of bed", duration: "1 min", icon: "icon-sun",
              tile: 0xFFF2D2, time: .morning, answers: nil),
    ]

    static let pickedKey = "adhdy.starterPicks"
    static let declinedKey = "adhdy.starterDeclined"

    static var ready: [StarterFix] { all.filter { UIImage(named: $0.image) != nil } }

    /// One card for each relate picture answered Yes, in the quiz's order (owner, 2026-12-19:
    /// "like the do you relate" cards, one at a time, only for the Yes ones).
    /// Then meds for an ADHD brain and bed for slow mornings, from the quiz (owner, 2026-12-19,
    /// sent those two pictures again: they should show too).
    static func cards(relateYes: [String], answers: [String: String] = [:], blockers: Set<String> = []) -> [StarterFix] {
        var out = relateYes.compactMap { yes in ready.first { $0.answers == yes } }
        func add(_ name: String) { if let f = ready.first(where: { $0.image == name }), !out.contains(f) { out.append(f) } }
        if blockers.contains("adhd") { add("fix_meds") }
        if ["20to30", "gt30"].contains(answers["wakeup"] ?? "") { add("fix_bed") }
        return out
    }

    /// What the card says, handwritten under the picture.
    var line: String {
        switch image {
        case "fix_chair": return "Put 5 things away each evening."
        case "fix_tabs": return "One tab, one task."
        case "fix_coffee": return "Drink my coffee while it's warm."
        case "fix_doorway": return "Say it out loud first."
        case "fix_phone": return "Phone face down for 10 minutes."
        case "fix_water": return "A glass of water first."
        case "fix_meds": return "Take my meds in the morning."
        default: return "Sit up and stretch."
        }
    }

    var statement: RelateStatement {
        RelateStatement(image: image, text: line, scene: "The same woman doing it: \(habit).", short: habit)
    }

    /// Home's first habits: the Yes cards, then the quiz's own plan without the ones answered No.
    static func plan(picked: [String], declined: [String], answers: [String: String], blockers: Set<String>) -> [Habit] {
        let fixes = picked.compactMap { name in all.first { $0.image == name } }
        let skip = Set((fixes + declined.compactMap { name in all.first { $0.image == name } }).map(\.habit))
        let rest = HabitStore.starterPlan(answers: answers, blockers: blockers).filter { !skip.contains($0.title) }
        return (fixes.map(\.asHabit) + rest).prefix(6).map { $0 }
    }
}

/// The cards one after another, each with Yes and No, like "Do you relate?".
struct FirstHabitsScreen: View {
    var cards: [StarterFix]
    var onAnswer: (StarterFix, Bool) -> Void
    var onDone: () -> Void
    @State private var at = 0

    var body: some View {
        if at < cards.count {
            let fix = cards[at]
            RelateCardScreen(statement: fix.statement, title: "Want to start\nwith this one?") { yes in
                onAnswer(fix, yes)
                if at + 1 < cards.count {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { at += 1 }
                } else {
                    onDone()
                }
            }
            .id(fix.id)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
        }
    }
}
