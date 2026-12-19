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

    static var ready: [StarterFix] { all.filter { UIImage(named: $0.image) != nil } }

    /// The cards to show, from the answers: the fixes for the Yes pictures first, then the ones the
    /// quiz points to (water always, meds for an ADHD brain, bed for slow mornings). At most six;
    /// if fewer than four fit, the rest of the list fills in.
    static func cards(relateYes: Set<String>, answers: [String: String], blockers: Set<String>) -> [StarterFix] {
        let have = ready
        var out = have.filter { $0.answers.map(relateYes.contains) ?? false }
        func add(_ name: String) {
            if let f = have.first(where: { $0.image == name }), !out.contains(f) { out.append(f) }
        }
        add("fix_water")
        if blockers.contains("adhd") { add("fix_meds") }
        if ["20to30", "gt30"].contains(answers["wakeup"] ?? "") { add("fix_bed") }
        for f in have where out.count < 4 && !out.contains(f) { out.append(f) }
        // Two to a row: an odd count gets one more card (unpicked lists look unfinished otherwise).
        if out.count % 2 == 1, out.count < 6, let more = have.first(where: { !out.contains($0) }) { out.append(more) }
        return Array(out.prefix(6))
    }

    /// Home's first habits: the picked cards, then the quiz's own plan for what the cards don't cover.
    static func plan(picked: [String], answers: [String: String], blockers: Set<String>) -> [Habit] {
        let fixes = picked.compactMap { name in all.first { $0.image == name } }
        let covered = Set(all.map(\.habit))
        let rest = HabitStore.starterPlan(answers: answers, blockers: blockers).filter { !covered.contains($0.title) }
        return (fixes.map(\.asHabit) + rest).prefix(6).map { $0 }
    }
}

struct FirstHabitsScreen: View {
    var cards: [StarterFix]
    @Binding var picked: Set<String>
    var onNext: () -> Void
    @State private var shown = false

    var body: some View {
        StoryLayout(title: "Here's where we start. Tap to change.", onNext: onNext) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 2), spacing: 14) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { n, fix in
                    card(fix)
                        .scaleEffect(shown ? 1 : 0.9)
                        .opacity(shown ? 1 : 0)
                        .animation(.spring(response: 0.45, dampingFraction: 0.75).delay(Double(n) * 0.1), value: shown)
                }
            }
        }
        .onAppear { shown = true }
    }

    private func card(_ fix: StarterFix) -> some View {
        let on = picked.contains(fix.id)
        return Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                if on { picked.remove(fix.id) } else { picked.insert(fix.id) }
            }
        } label: {
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: 130)
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .top) { Image(fix.image).resizable().scaledToFill() }
                    .clipped()
                Text(fix.habit)
                    .font(GojoFont.title(15))
                    .foregroundStyle(on ? .white : GojoColor.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
            }
            .background(on ? GojoColor.orange : GojoColor.option)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .topTrailing) {
                AnswerMark(on: on).frame(width: 28, height: 28).padding(8)
            }
            .opacity(on ? 1 : 0.7)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(fix.habit)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
