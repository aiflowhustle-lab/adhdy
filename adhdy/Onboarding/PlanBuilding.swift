import SwiftUI

/// "Mei is making your plan" (owner, 2026-12-19: after the first-habit cards, a moment like the
/// streak's "so they feel the app is making a personalized experience for them"). Mei types at her
/// desk while the person's own habits drop into a card one by one and tick, and three steps under
/// it tick off. Then "Made just for you." and it moves on by itself. About 5 s; a tap skips to the
/// end. Every piece is a function of time since it opened.
struct PlanBuildingScreen: View {
    /// Home's first habits, as the welcome will set them.
    var habits: [Habit]
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var skipped = false
    @State private var buzzed = Set<Int>()
    @State private var left = false

    private var rows: [Habit] { Array(habits.prefix(6)) }
    private func rowIn(_ i: Int) -> Double { 1.0 + Double(i) * 0.5 }
    private var listDone: Double { rowIn(rows.count - 1) + 0.4 }
    private var steps: [(String, Double)] {
        [("Reading your answers", 0.8), ("Picking your first habits", listDone), ("Setting a gentle pace", listDone + 0.6)]
    }
    private var finished: Double { listDone + 1.0 }
    private var total: Double { finished + 1.6 }

    var body: some View {
        TimelineView(Beat(fps: 30, paused: reduceMotion || left)) { line in
            let t = (reduceMotion || skipped) ? total : line.date.timeIntervalSince(start)
            let done = t >= finished
            VStack(spacing: 0) {
                title(t, done: done)
                    .font(Theme.font(26, .black, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .padding(.top, 56)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut(duration: 0.25), value: done)
                    .accessibilityAddTraits(.isHeader)

                ZStack(alignment: .top) {
                    MeiAtWork(working: !done, glad: done)
                        .frame(width: 210, height: 222)
                        .offset(y: -6)
                    card(t)
                        .padding(.top, 168)
                }
                .padding(.horizontal, 24)

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(steps.indices, id: \.self) { i in
                        stepRow(steps[i].0, on: t >= steps[i].1)
                    }
                }
                .padding(.top, 22)
                .padding(.horizontal, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            }
            .onChange(of: Int(t * 30)) { _ in beats(t) }
        }
        .contentShape(Rectangle())
        .onTapGesture { if !skipped { skipped = true; finish(after: 1.0) } }
        .onAppear {
            start = Date()
            if reduceMotion { finish(after: 1.6) }
        }
        .accessibilityElement(children: .contain)
    }

    /// The dots grow one by one; the hidden ones keep their room so the line never shifts.
    private func title(_ t: Double, done: Bool) -> Text {
        if done { return Text("Made just for you.") }
        let n = 1 + Int(t / 0.4) % 3
        return Text("\(MeiName.shown) is making your plan")
            + Text(String(repeating: ".", count: n))
            + Text(String(repeating: ".", count: 3 - n)).foregroundColor(.clear)
    }

    /// The card that fills with the person's habits.
    private func card(_ t: Double) -> some View {
        VStack(spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { i, habit in
                let p = min(1, max(0, (t - rowIn(i)) / 0.35))
                let ticked = t >= rowIn(i) + 0.35
                HStack(spacing: 12) {
                    Image(habit.icon).resizable().scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(hex: habit.tileHex)))
                    Text(habit.title)
                        .font(Theme.font(15, .heavy, scales: false))
                        .foregroundStyle(GojoColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    AnswerMark(on: ticked)
                        .frame(width: 24, height: 24)
                        .scaleEffect(ticked ? 1 + 0.25 * max(0, 1 - (t - rowIn(i) - 0.35) / 0.25) : 0.85)
                }
                .padding(.horizontal, 12)
                .frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(GojoColor.option))
                .opacity(p)
                .offset(y: (1 - ease(p)) * 18)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white)
            .shadow(color: Color(hex: 0x3D5AD6).opacity(0.14), radius: 18, y: 10))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Your first habits: " + rows.map(\.title).joined(separator: ", "))
    }

    private func stepRow(_ text: String, on: Bool) -> some View {
        HStack(spacing: 10) {
            AnswerMark(on: on).frame(width: 22, height: 22)
            Text(text)
                .font(Theme.font(16, .bold, scales: false))
                .foregroundStyle(on ? GojoColor.ink : GojoColor.inkSoft.opacity(0.7))
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: on)
    }

    private func ease(_ p: Double) -> Double { 1 - pow(1 - p, 3) }

    /// One strong tap for each tick and step, a success at the end (once each).
    private func beats(_ t: Double) {
        var marks: [(Int, Double)] = rows.indices.map { ($0, rowIn($0) + 0.35) }
        marks += steps.indices.map { (100 + $0, steps[$0].1) }
        for (id, at) in marks where t >= at && !buzzed.contains(id) {
            buzzed.insert(id)
            if !skipped { Haptics.typeTick() }
        }
        if t >= finished && !buzzed.contains(999) {
            buzzed.insert(999)
            Haptics.success()
            finish(after: 1.6)
        }
    }

    private func finish(after s: Double) {
        guard !left else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + s) {
            guard !left else { return }
            left = true
            onDone()
        }
    }
}
