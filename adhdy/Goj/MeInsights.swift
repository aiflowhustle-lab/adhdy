import SwiftUI

/// Me's "Your insights" (owner, 2026-12-19, after Finch's Insights page; the idea only, our look and
/// words). Finch lists the goals most missed with "0%"; Mei never shows what was missed, so this card
/// shows what was kept: one row of paws per goal, filled on the days it was ticked, the goals kept most
/// first. A day with no tick is just an empty paw, never a number.
struct MeGoalsInsightCard: View {
    var openGoals: () -> Void = {}
    @EnvironmentObject private var store: HabitStore
    @State private var span: Span = .twoWeeks

    enum Span: Int, CaseIterable, Identifiable {
        case week = 7, twoWeeks = 14, month = 30
        var id: Int { rawValue }
        var label: String {
            switch self {
            case .week: return "1 week"
            case .twoWeeks: return "2 weeks"
            case .month: return "Month"
            }
        }
    }

    struct Row: Identifiable {
        let habit: Habit
        let days: [Day]
        var kept: Int { days.filter { $0 == .kept }.count }
        var id: UUID { habit.id }
    }
    enum Day { case kept, open, none }       // none: before the first day, or not due (weekends off)

    /// Each goal's days, oldest first, today last. Ticks are counted per day once (never a loop over
    /// every tick inside a loop over days).
    static func rows(store: HabitStore, span: Int, now: Date = Date()) -> [Row] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let days = (0..<span).compactMap { cal.date(byAdding: .day, value: $0 - span + 1, to: today) }
        let first = days.first ?? today
        var ticked: [UUID: Set<Date>] = [:]
        for c in store.completions where c.date >= first {
            ticked[c.habitID, default: []].insert(cal.startOfDay(for: c.date))
        }
        let start = cal.startOfDay(for: store.startDate)
        var rows: [(order: Int, row: Row)] = []
        for (i, h) in store.habits.enumerated() {
            var marks: [Day] = []
            for d in days {
                let done: Bool = cal.isDate(d, inSameDayAs: today) ? h.isDoneToday : (ticked[h.id]?.contains(d) ?? false)
                if done { marks.append(.kept) }
                else if d < start || h.repeatRule == .once || (h.repeatRule == .weekdays && cal.isDateInWeekend(d)) { marks.append(.none) }
                else { marks.append(.open) }
            }
            rows.append((i, Row(habit: h, days: marks)))
        }
        rows.sort { a, b in a.row.kept == b.row.kept ? a.order < b.order : a.row.kept > b.row.kept }
        return rows.map { $0.row }
    }

    var body: some View {
        let rows = Self.rows(store: store, span: span.rawValue)
        let shown = Array(rows.prefix(4))
        let ticks = rows.reduce(0) { $0 + $1.kept }
        let keptDays = Set(rows.flatMap { r in r.days.indices.filter { r.days[$0] == .kept } }).count
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your goals")
                    .font(Theme.font(22, .black))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Menu {
                    ForEach(Span.allCases) { s in
                        Button(s.label) { Haptics.tap(); withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { span = s } }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(span.label)
                        Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold))
                    }
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(Theme.action)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(Capsule().fill(Theme.periWash))
                }
                .accessibilityLabel("Time span: \(span.label)")
            }
            Text(ticks == 0 ? "Your ticks will show up here." :
                    "\(ticks) \(ticks == 1 ? "tick" : "ticks") on \(keptDays) \(keptDays == 1 ? "day" : "days")")
                .font(Theme.font(14, .semibold))
                .foregroundStyle(Theme.muted)
                .padding(.top, 2)

            if shown.isEmpty {
                Text("Add a goal and it will show up here.")
                    .font(Theme.font(15, .semibold))
                    .foregroundStyle(Theme.muted)
                    .padding(.vertical, 20)
            } else {
                VStack(spacing: 16) {
                    ForEach(shown) { row in GoalKeptRow(row: row) }
                }
                .padding(.top, 18)
            }

            Button {
                Haptics.tap()
                openGoals()
            } label: {
                HStack(spacing: 6) {
                    Text(rows.count > 4 ? "See all \(rows.count) goals" : "See all goals")
                    MeArrow(colour: Theme.action)
                }
                .font(Theme.font(15, .heavy))
                .foregroundStyle(Theme.action)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
            }
            .buttonStyle(PressScale())
            .padding(.top, 10)
        }
        .padding(.horizontal, 22)
        .padding(.top, 22)
        .padding(.bottom, 8)
        .meSoftCard(radius: 36)
    }
}

/// One goal: its icon, its name, a row of paws (dots for a month), and how many days it was kept.
private struct GoalKeptRow: View {
    let row: MeGoalsInsightCard.Row

    var body: some View {
        HStack(spacing: 12) {
            Image(row.habit.icon)
                .resizable().scaledToFit()
                .frame(width: 26, height: 26)
                .frame(width: 42, height: 42)
                .background(Circle().fill(row.habit.tile))
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(row.habit.title)
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    if row.kept > 0 {
                        Text("\(row.kept) \(row.kept == 1 ? "day" : "days")")
                            .font(Theme.font(13, .bold))
                            .foregroundStyle(Theme.action)
                            .fixedSize()
                    }
                }
                marks
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.kept == 0 ? row.habit.title : "\(row.habit.title), ticked on \(row.kept) \(row.kept == 1 ? "day" : "days")")
    }

    private var marks: some View {
        GeometryReader { g in
            let n = CGFloat(row.days.count)
            let gap: CGFloat = n > 20 ? 2 : 3
            let size = min(16, (g.size.width - gap * (n - 1)) / n)
            HStack(spacing: gap) {
                ForEach(Array(row.days.enumerated()), id: \.offset) { _, d in
                    mark(d, size: size, paw: n <= 20)
                }
            }
        }
        .frame(height: 16)
    }

    @ViewBuilder private func mark(_ d: MeGoalsInsightCard.Day, size: CGFloat, paw: Bool) -> some View {
        let fill: AnyShapeStyle = d == .kept
            ? AnyShapeStyle(LinearGradient(colors: [Theme.periLight, Theme.action], startPoint: .top, endPoint: .bottom))
            : AnyShapeStyle(Color(hex: d == .open ? 0xE4E8F4 : 0xF1F3F9))
        if paw {
            SoftPaw().fill(fill).frame(width: size, height: size)
        } else {
            Circle().fill(fill).frame(width: size * 0.8, height: size * 0.8).frame(width: size, height: 16)
        }
    }
}

/// Mei's numbers as four tiles and a line for the days together.
struct MeNumberTiles: View {
    var openWeek: () -> Void = {}
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        let facts = MeFacts(store: store)
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                tile("glossy-paw", "\(facts.pawsEarned)", "Paws earned")
                tile("glossy-star", "\(store.stars)", "Stars to spend")
            }
            HStack(spacing: 12) {
                Button { Haptics.tap(); openWeek() } label: {
                    tile("glossy-timer", "\(facts.tickedThisWeek)", "Ticked this week", arrow: true)
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens your week so far")
                tile("glossy-clock", facts.bestTime ?? "Not yet", "Best time")
            }
            HStack(spacing: 10) {
                Image("glossy-heart").resizable().scaledToFit().frame(width: 24, height: 24)
                Text("\(facts.daysWithGoj) \(facts.daysWithGoj == 1 ? "day" : "days") with \(MeiName.shown)")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.ink)
                Spacer()
            }
            .padding(.horizontal, 18)
            .frame(height: 54)
            .meSoftCard(radius: 27)
            .accessibilityElement(children: .combine)
        }
    }

    private func tile(_ icon: String, _ value: String, _ label: String, arrow: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(icon).resizable().scaledToFit().frame(width: 28, height: 28)
                Spacer()
                if arrow { MeArrow() }
            }
            Spacer(minLength: 6)
            Text(value)
                .font(Theme.font(value.count > 6 ? 21 : 26, .black))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(Theme.font(13, .bold))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
        .meSoftCard(radius: 28)
        .accessibilityElement(children: .combine)
    }
}
