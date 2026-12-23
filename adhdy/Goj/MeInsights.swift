import SwiftUI

/// Insights (owner, 2026-12-19, after Finch's Insights page; the idea only, our look and words). Me shows one
/// row, `MeInsightsEntry`; a tap opens `InsightsView`. Finch lists the goals most missed with "0%".
/// Mei never shows what was missed: only what was kept.
/// What the screen shows, worked out once from the store. Ticks are counted per day once.
struct InsightData {
    struct Kept: Identifiable { let habit: Habit; let days: Int; let due: Int; var id: UUID { habit.id } }
    let days: [Date]            // oldest first, today last
    let perDay: [Int]           // ticks on each day
    let kept: [Kept]            // goals with a tick, kept most first
    let moods: [Mood: Int]

    var ticks: Int { perDay.reduce(0, +) }
    var keptDays: Int { perDay.filter { $0 > 0 }.count }

    init(store: HabitStore, span: Int, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        days = (0..<span).compactMap { cal.date(byAdding: .day, value: $0 - span + 1, to: today) }
        let first = days.first ?? today
        var count: [Date: Int] = [:]
        var byHabit: [UUID: Set<Date>] = [:]
        for c in store.completions where c.date >= first {
            let d = cal.startOfDay(for: c.date)
            count[d, default: 0] += 1
            byHabit[c.habitID, default: []].insert(d)
        }
        perDay = days.map { count[$0] ?? 0 }
        let start = cal.startOfDay(for: store.startDate)
        var list: [(Int, Kept)] = []
        for (i, h) in store.habits.enumerated() {
            let n = byHabit[h.id]?.count ?? 0
            guard n > 0 else { continue }
            var due = 0
            let open = days.filter { $0 >= start }
            if h.repeatRule == .perWeek {
                due = Int((Double(open.count * h.weeklyGoal) / 7).rounded(.up))
            } else {
                due = open.filter { h.ownWeekdays?.contains(cal.component(.weekday, from: $0)) ?? true }.count
            }
            list.append((i, Kept(habit: h, days: n, due: max(n, due))))
        }
        list.sort { a, b in a.1.days == b.1.days ? a.0 < b.0 : a.1.days > b.1.days }
        kept = list.map(\.1)
        var m: [Mood: Int] = [:]
        for e in store.moods where e.date >= first { m[e.mood, default: 0] += 1 }
        moods = m
    }
}

// MARK: - The card on Me

/// A calm white row on Me: "Insights", one line, a chevron.
struct MeInsightsEntry: View {
    var open: () -> Void
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        // Monday to Sunday, the same count as "Your week" (the screen inside has its own ranges).
        let done = MeFacts(store: store).tickedThisWeek
        Button {
            Haptics.tap()
            open()
        } label: {
            HStack(spacing: 14) {
                Image("icon-calendar").resizable().scaledToFit().frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Insights")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text(done == 0 ? "Your mood and goals" : "\(done) \(done == 1 ? "goal" : "goals") done this week")
                        .font(Theme.font(14, .semibold))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 8)
                MeArrow()
            }
            .padding(.horizontal, 20)
            .frame(minHeight: 76)
            .meSoftCard(radius: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Insights")
        .accessibilityHint("Opens your mood and goals")
    }
}

// MARK: - The screen

/// Calm and plain (owner, 2026-12-19: the blue bars looked "slopy" beside Finch): a light grey page,
/// navy text, one white card, colour only in the mood dots and the goal icons.
struct InsightsView: View {
    var openGoals: () -> Void = {}
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var span: Int = 14

    static let page = Color(hex: 0xF5F6FA)
    static let dot = Color(hex: 0xDDE1EA)
    static let faint = Color(hex: 0x54718C)     // small grey words, still 4.5:1 on the page

    var body: some View {
        let data = InsightData(store: store, span: span)
        VStack(spacing: 0) {
            ZStack {
                Text("Insights")
                    .font(Theme.font(20, .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Button { Haptics.tap(); dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Back")
                    Spacer()
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    TickDotCalendar()
                        .padding(.horizontal, 24)
                        .padding(.top, 18)
                    goalsCard(data)
                        .padding(.horizontal, 18)
                        .padding(.top, 34)
                    Text("Your numbers")
                        .font(Theme.font(22, .heavy))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 24)
                        .padding(.top, 30)
                        .padding(.bottom, 12)
                    MeNumberTiles()
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .padding(.horizontal, 18)
                }
                .padding(.bottom, 34)
            }
        }
        .background(Self.page.ignoresSafeArea())
    }

    private var spanName: String { span == 7 ? "1 week" : span == 14 ? "2 weeks" : "Month" }

    private func goalsCard(_ data: InsightData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Goals")
                    .font(Theme.font(22, .heavy))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Menu {
                    Picker("Span", selection: $span) {
                        Text("1 week").tag(7)
                        Text("2 weeks").tag(14)
                        Text("Month").tag(30)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(spanName)
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .heavy))
                    }
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.muted)
                    .frame(minHeight: 44)
                }
            }
            CountingText(value: data.ticks, delay: 0.35) { "\($0) \($0 == 1 ? "goal" : "goals") done" }
                .font(Theme.font(17, .semibold))
                .foregroundStyle(Theme.muted)

            if data.kept.isEmpty {
                Text("Finish a goal and it will show up here.")
                    .font(Theme.font(16, .semibold))
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 22)
            } else {
                Text("Kept most")
                    .font(Theme.font(16, .semibold))
                    .foregroundStyle(Self.faint)
                    .padding(.top, 22)
                    .padding(.bottom, 4)
                ForEach(Array(data.kept.prefix(3).enumerated()), id: \.element.id) { i, k in
                    HStack(spacing: 14) {
                        Image(k.habit.icon)
                            .resizable().scaledToFit()
                            .frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(k.habit.title)
                                .font(Theme.font(18, .heavy))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(2)
                            Text("Done on \(k.days) of \(k.due) days")
                                .font(Theme.font(15, .semibold))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 8)
                    .accessibilityElement(children: .combine)
                    .arrives(i, after: 0.4)
                }
            }
            Button { Haptics.tap(); openGoals() } label: {
                Text("See all goals")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(PressScale())
            .padding(.top, 8)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(.white))
    }
}

/// Thirteen weeks of ticks as a grid of dots, Monday on top, the week days on the right (owner,
/// 2026-12-19: Me already has a mood calendar, so this one shows the days goals were ticked).
/// A day with goals done is a circle: soft red for one, light green for two, the app's done green for three or more (owner's pick); a day with nothing done stays a grey dot, never red; any other day is a small grey dot.
struct TickDotCalendar: View {
    @EnvironmentObject private var store: HabitStore
    private let weeks = 13
    private let row: CGFloat = 26
    private let labelW: CGFloat = 42
    @State private var here = false

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let back = (cal.component(.weekday, from: today) + 5) % 7          // days since Monday
        let monday = cal.date(byAdding: .day, value: -back, to: today) ?? today
        let first = cal.date(byAdding: .day, value: -(weeks - 1) * 7, to: monday) ?? monday
        var cols: [[Date]] = []
        for w in 0..<weeks {
            var col: [Date] = []
            for r in 0..<7 { col.append(cal.date(byAdding: .day, value: w * 7 + r, to: first) ?? first) }
            cols.append(col)
        }
        var ticks: [Date: Int] = [:]
        for c in store.completions where c.date >= first { ticks[cal.startOfDay(for: c.date), default: 0] += 1 }

        return VStack(alignment: .leading, spacing: 14) {
            Text("Your days")
                .font(Theme.font(22, .heavy))
                .foregroundStyle(Theme.ink)
            GeometryReader { g in
                let step = (g.size.width - labelW) / CGFloat(weeks)
                VStack(alignment: .leading, spacing: 0) {
                    ZStack(alignment: .topLeading) {
                        ForEach(0..<weeks, id: \.self) { w in
                            // The first column's month steps aside when the next one starts right after it.
                            if w == 0 ? (1...2).allSatisfy({ cal.component(.day, from: cols[$0][0]) > 7 }) || cal.component(.day, from: cols[0][0]) <= 7
                                      : cal.component(.day, from: cols[w][0]) <= 7 {
                                Text(cols[w][0].formatted(.dateTime.month(.abbreviated)))
                                    .font(Theme.font(15, .semibold, scales: false))
                                    .foregroundStyle(InsightsView.faint)
                                    .fixedSize()
                                    .offset(x: CGFloat(w) * step)
                            }
                        }
                    }
                    .frame(height: row, alignment: .topLeading)
                    HStack(spacing: 0) {
                        ForEach(0..<weeks, id: \.self) { w in
                            VStack(spacing: 0) {
                                ForEach(0..<7, id: \.self) { r in
                                    cell(cols[w][r], today: today, n: ticks[cols[w][r]] ?? 0, step: step)
                                        .pops(here || (ticks[cols[w][r]] ?? 0) == 0, w * 2 + r, step: 0.022)
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"], id: \.self) { day in
                                Text(day)
                                    .font(Theme.font(13, .semibold, scales: false))
                                    .foregroundStyle(InsightsView.faint)
                                    .padding(.leading, 6)
                                    .frame(width: labelW, height: row, alignment: .leading)
                            }
                        }
                    }
                }
            }
            .frame(height: row * 8)
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { here = true } }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Your days: goals done on \(ticks.count) days in the last three months")

            if ticks.isEmpty {
                Text("Finish a goal and your days fill with colour.")
                    .font(Theme.font(15, .semibold))
                    .foregroundStyle(Theme.muted)
            } else {
                HStack(spacing: 16) {
                    ForEach([1, 2, 3], id: \.self) { n in
                        HStack(spacing: 6) {
                            Circle().fill(Self.shade(n)).frame(width: 14, height: 14)
                            Text(n == 1 ? "1 done" : n == 2 ? "2 done" : "3 or more")
                                .font(Theme.font(15, .semibold))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    static func shade(_ n: Int) -> Color {
        n >= 3 ? Color(hex: 0x3CC47C) : n == 2 ? Color(hex: 0x9BE0B4) : Color(hex: 0xFF7A70)
    }

    private func cell(_ d: Date, today: Date, n: Int, step: CGFloat) -> some View {
        Group {
            if d > today {
                Color.clear.frame(width: 6, height: 6)
            } else if n > 0 {
                Circle().fill(Self.shade(n)).frame(width: min(18, step - 4), height: min(18, step - 4))
            } else {
                Circle().fill(InsightsView.dot).frame(width: 6, height: 6)
            }
        }
        .frame(width: step, height: row)
    }
}

/// Mei's numbers as four tiles and a line for the days together.
struct MeNumberTiles: View {
    var openWeek: () -> Void = {}
    @EnvironmentObject private var store: HabitStore
    @State private var seen = false

    var body: some View {
        let facts = MeFacts(store: store)
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                tile("glossy-paw", "", "Paws earned", number: facts.pawsEarned)
                tile("glossy-star", "", "Stars to spend", number: store.stars)
            }
            HStack(spacing: 12) {
                tile("glossy-heart", "", "Days with \(MeiName.shown)", number: facts.daysWithGoj)
                tile("glossy-clock", facts.bestTime ?? "Not yet", "Best time")
            }
            // Something to look back at, not to complete: no "of 30".
            if facts.questsFound > 0 { tile("glossy-spark", "", "Different quests tried", number: facts.questsFound) }
        }
        .whenSeen { seen = true }
    }

    private func tile(_ icon: String, _ value: String, _ label: String, number: Int? = nil) -> some View {
        HStack(spacing: 12) {
            Image(icon).resizable().scaledToFit().frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if let number { CountingText(value: seen ? number : 0) { "\($0)" } } else { Text(value) }
                }
                    .font(Theme.font(value.count > 6 ? 18 : 22, .black))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(label)
                    .font(Theme.font(12, .bold))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .meSoftCard(radius: 26)
        .accessibilityElement(children: .combine)
    }
}
