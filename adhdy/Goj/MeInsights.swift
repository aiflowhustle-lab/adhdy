import SwiftUI

/// Insights (owner, 2026-12-19, after Finch's Insights page; the idea only, our look and words; the
/// first try, rows of paws on Me, was "slop" and the owner wanted its own screen). Me shows one card,
/// `MeInsightsEntry`, with this week's ticks and a small bar chart; a tap opens `InsightsView`.
/// Finch lists the goals most missed with "0%". Mei never shows what was missed: only what was kept.
enum InsightSpan: Int, CaseIterable, Identifiable {
    case week = 7, month = 30
    var id: Int { rawValue }
    var label: String { self == .week ? "Week" : "Month" }
}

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
            for d in days where d >= start {
                if h.repeatRule == .weekdays && cal.isDateInWeekend(d) { continue }
                due += 1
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

struct MeInsightsEntry: View {
    var open: () -> Void
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        let data = InsightData(store: store, span: 7)
        Button {
            Haptics.tap()
            open()
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Insights")
                        .font(Theme.font(20, .black))
                        .foregroundStyle(Theme.ink)
                    Text(data.ticks == 0 ? "See your week" : "\(data.ticks) \(data.ticks == 1 ? "tick" : "ticks") this week")
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 8)
                InsightBars(values: data.perDay, height: 40, barWidth: 9, gap: 5, labels: false)
                MeArrow()
            }
            .padding(.horizontal, 22)
            .frame(height: 92)
            .meSoftCard(radius: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Insights")
        .accessibilityValue("\(data.ticks) ticks this week")
        .accessibilityHint("Opens your insights")
    }
}

// MARK: - The screen

struct InsightsView: View {
    var openGoals: () -> Void = {}
    var openWeek: () -> Void = {}
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var span: InsightSpan = .week
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let data = InsightData(store: store, span: span.rawValue)
        VStack(spacing: 0) {
            ZStack {
                Text("Insights")
                    .font(Theme.font(22, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Button { Haptics.tap(); dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.white))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Close")
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    spanPicker.padding(.top, 6).padding(.bottom, 4)
                    ticksCard(data)
                    keptCard(data)
                    moodCard(data)
                    MeNumberTiles(openWeek: openWeek)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
        }
        .background(MeSky().ignoresSafeArea())
        .onAppear {
            if reduceMotion { grown = true; return }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.15)) { grown = true }
        }
    }

    private var spanPicker: some View {
        HStack(spacing: 4) {
            ForEach(InsightSpan.allCases) { s in
                let on = s == span
                Button {
                    guard !on else { return }
                    Haptics.tap()
                    grown = reduceMotion
                    span = s
                    if !reduceMotion { withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.05)) { grown = true } }
                } label: {
                    Text(s.label)
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(on ? .white : Theme.muted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(Capsule().fill(on ? AnyShapeStyle(Theme.action) : AnyShapeStyle(Color.clear)))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Capsule().fill(.white))
        .frame(width: 230)
    }

    private func ticksCard(_ data: InsightData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(span == .week ? "This week" : "Last 30 days")
                .font(Theme.font(14, .heavy))
                .foregroundStyle(Theme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(data.ticks)")
                    .font(Theme.font(46, .black))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                Text(data.ticks == 1 ? "tick" : "ticks")
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.ink)
                Spacer()
                if data.keptDays > 0 {
                    Text("on \(data.keptDays) \(data.keptDays == 1 ? "day" : "days")")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Capsule().fill(Theme.periWash))
                }
            }
            InsightBars(values: data.perDay, height: 130,
                        barWidth: span == .week ? 26 : 7, gap: span == .week ? 0 : 0,
                        labels: true, days: data.days, grown: grown)
                .padding(.top, 18)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .meSoftCard(radius: 34)
        .accessibilityElement(children: .combine)
    }

    private func keptCard(_ data: InsightData) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Kept most")
                .font(Theme.font(20, .black))
                .foregroundStyle(Theme.ink)
            if data.kept.isEmpty {
                Text("Tick a goal and it will show up here.")
                    .font(Theme.font(15, .semibold))
                    .foregroundStyle(Theme.muted)
            } else {
                ForEach(data.kept.prefix(3)) { k in
                    HStack(spacing: 14) {
                        Image(k.habit.icon)
                            .resizable().scaledToFit()
                            .frame(width: 28, height: 28)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(k.habit.tile))
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(k.habit.title)
                                    .font(Theme.font(16, .heavy))
                                    .foregroundStyle(Theme.ink)
                                    .lineLimit(1)
                                Spacer(minLength: 6)
                                Text("\(k.days) \(k.days == 1 ? "day" : "days")")
                                    .font(Theme.font(14, .heavy))
                                    .foregroundStyle(Theme.action)
                                    .fixedSize()
                            }
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Theme.periWash)
                                    Capsule()
                                        .fill(LinearGradient(colors: [Theme.periLight, Theme.action], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: max(10, g.size.width * CGFloat(k.days) / CGFloat(max(1, k.due))) * (grown ? 1 : 0.05))
                                }
                            }
                            .frame(height: 9)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(k.habit.title), ticked on \(k.days) \(k.days == 1 ? "day" : "days")")
                }
            }
            Button { Haptics.tap(); openGoals() } label: {
                HStack(spacing: 6) {
                    Text("See all goals")
                    MeArrow(colour: Theme.action)
                }
                .font(Theme.font(15, .heavy))
                .foregroundStyle(Theme.action)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
            }
            .buttonStyle(PressScale())
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .meSoftCard(radius: 34)
    }

    private func moodCard(_ data: InsightData) -> some View {
        let top = data.moods.max { $0.value < $1.value }?.key
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Your mood")
                    .font(Theme.font(20, .black))
                    .foregroundStyle(Theme.ink)
                Spacer()
                if let top {
                    Text("Mostly \(top.label)")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.action)
                }
            }
            HStack(spacing: 0) {
                ForEach(Mood.allCases) { m in
                    let n = data.moods[m] ?? 0
                    VStack(spacing: 6) {
                        MoodFace(mood: m, size: 40)
                            .opacity(n == 0 ? 0.35 : 1)
                            .scaleEffect(m == top ? 1.12 : 1)
                        Text("\(n)")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(n == 0 ? Theme.muted.opacity(0.6) : Theme.ink)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(m.label): \(n)")
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .meSoftCard(radius: 34)
    }
}

/// Rounded bars, one a day, filled on our blue; a day with no tick is a short pale stub.
struct InsightBars: View {
    let values: [Int]
    var height: CGFloat
    var barWidth: CGFloat
    var gap: CGFloat
    var labels: Bool
    var days: [Date] = []
    var grown = true

    var body: some View {
        let top = max(1, values.max() ?? 1)
        let last = values.count - 1
        VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: gap) {
                ForEach(values.indices, id: \.self) { i in
                    let v = values[i]
                    let h = v == 0 ? 6 : max(10, height * CGFloat(v) / CGFloat(top))
                    Capsule()
                        .fill(v == 0 ? AnyShapeStyle(Theme.periWash)
                                     : AnyShapeStyle(LinearGradient(colors: [Theme.periLight, Theme.action], startPoint: .top, endPoint: .bottom)))
                        .frame(width: barWidth, height: v == 0 ? 6 : max(6, h * (grown ? 1 : 0.04)))
                        .overlay(alignment: .top) {
                            if labels && v > 0 && values.count <= 7 {
                                Text("\(v)")
                                    .font(Theme.font(12, .heavy, scales: false))
                                    .foregroundStyle(Theme.action)
                                    .fixedSize()
                                    .offset(y: -18)
                                    .opacity(grown ? 1 : 0)
                            }
                        }
                        .frame(maxWidth: gap == 0 ? .infinity : nil)
                        .opacity(i == last || v == 0 ? 1 : 0.92)
                }
            }
            .frame(height: height, alignment: .bottom)
            if labels && !days.isEmpty {
                HStack(spacing: gap) {
                    ForEach(days.indices, id: \.self) { i in
                        Text(label(i))
                            .font(Theme.font(12, i == last ? .black : .bold, scales: false))
                            .foregroundStyle(i == last ? Theme.action : Theme.muted)
                            .fixedSize()
                            .frame(maxWidth: gap == 0 ? .infinity : nil)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func label(_ i: Int) -> String {
        let cal = Calendar.current
        if days.count <= 7 {
            return String(cal.veryShortWeekdaySymbols[cal.component(.weekday, from: days[i]) - 1])
        }
        let last = days.count - 1
        guard i % 7 == last % 7 else { return " " }
        return i == last ? "Today" : "\(cal.component(.day, from: days[i]))"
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
                tile("glossy-heart", "\(facts.daysWithGoj)", "Days with \(MeiName.shown)")
                tile("glossy-clock", facts.bestTime ?? "Not yet", "Best time")
            }
        }
    }

    private func tile(_ icon: String, _ value: String, _ label: String) -> some View {
        HStack(spacing: 12) {
            Image(icon).resizable().scaledToFit().frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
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
