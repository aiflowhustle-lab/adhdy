import SwiftUI

/// Progress: this week's wins, the streak with rest days, mood this month, and two stats.
struct ProgressTab: View {
    @EnvironmentObject private var store: HabitStore
    @State private var showMood = false

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header(width: geo.size.width, topInset: geo.safeAreaInsets.top)

                    StreakCard()
                        .padding(.horizontal, 16)
                        .offset(y: -36)
                        .padding(.bottom, -36)

                    MoodMonthCard { showMood = true }
                        .padding(.horizontal, 16)

                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 12) { tiles }
                        VStack(spacing: 12) { tiles }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 30)
            }
            .ignoresSafeArea(edges: .top)
            .background(Theme.background.ignoresSafeArea())
        }
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
    }

    private func header(width: CGFloat, topInset: CGFloat) -> some View {
        let wins = store.winsThisWeek
        return SceneImage(name: "SceneProgress", aspect: 720 / 1170, width: width)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This week")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.muted)
                    Text("\(wins) \(wins == 1 ? "win" : "wins")")
                        .font(Theme.font(50, .heavy))
                        .foregroundStyle(Theme.link)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                    Text(wins == 0 ? "Fresh week.\nOne tiny tick starts it." : "Every tick counts.\nEven tiny ones.")
                        .font(Theme.font(16, .bold))
                        .foregroundStyle(Theme.ink)
                        .lineSpacing(4)
                }
                .frame(maxWidth: width * 0.5, alignment: .leading)
                .padding(.leading, 20)
                .padding(.top, topInset + 12)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            }
    }

    @ViewBuilder
    private var tiles: some View {
        StatTile(icon: bestTime?.icon ?? "icon-cloudsun",
                 tile: Theme.tileButter,
                 label: "Best time of day",
                 value: bestTime.map { $0 == .anytime ? "Anytime" : "\($0.rawValue)s" } ?? "Not sure yet",
                 note: bestTime == nil ? "Tick a few things and Goj will spot it" : "When you tick the most")
        StatTile(icon: "icon-clock",
                 tile: Theme.tileCoral,
                 label: "Focus this week",
                 value: Self.minutesText(store.focusMinutesThisWeek),
                 note: store.focusMinutesThisWeek == 0 ? "Try 2 minutes with Goj" : "Time with Goj")
    }

    /// The part of the day with the most ticks in the last 30 days.
    private var bestTime: TimeOfDay? {
        let cal = Calendar.current
        let since = cal.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        var counts: [TimeOfDay: Int] = [:]
        for c in store.completions where c.date >= since {
            let hour = cal.component(.hour, from: c.date)
            let slot: TimeOfDay = hour < 12 ? .morning : (hour < 17 ? .afternoon : .evening)
            counts[slot, default: 0] += 1
        }
        return counts.max { $0.value < $1.value }?.key
    }

    static func minutesText(_ m: Int) -> String {
        m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m) min"
    }
}

// MARK: - Streak

struct StreakCard: View {
    @EnvironmentObject private var store: HabitStore

    private let letters = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        let days = store.thisWeek
        let restDay = store.restDay(inWeekOf: Date())
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 8) {
                    Image("icon-star").resizable().frame(width: 28, height: 28).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 6 }
                    Text(store.streak > 0 ? "\(store.streak)-day streak" : "Start a streak")
                        .font(Theme.font(21, .heavy))
                        .foregroundStyle(Theme.ink)
                }
                Spacer(minLength: 6)
                Text(store.restDaysLeftThisWeek == 1 ? "1 rest day left" : "Rest day used")
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(Theme.muted)
            }

            HStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { i, day in
                    let isToday = Calendar.current.isDateInToday(day)
                    VStack(spacing: 8) {
                        Text(letters[i])
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(isToday ? Theme.link : Theme.muted)
                        DayDot(status: store.status(of: day))
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(label(for: day, status: store.status(of: day)))
                }
            }

            Text(restDay.map { "Missed \($0.formatted(.dateTime.weekday(.wide)))? Goj made it a rest day. Streak's safe." }
                 ?? "Miss a day? Goj turns one a week into a rest day. No stress.")
                .font(Theme.font(14, .bold))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .card(radius: 28)
    }

    private func label(for day: Date, status: DayStatus) -> String {
        let name = day.formatted(.dateTime.weekday(.wide))
        switch status {
        case .done: return "\(name), done"
        case .rest: return "\(name), rest day"
        case .missed: return "\(name), missed"
        case .today(let n): return "Today, \(n) \(n == 1 ? "win" : "wins")"
        case .future: return "\(name), coming up"
        }
    }
}

struct DayDot: View {
    var status: DayStatus

    var body: some View {
        ZStack {
            switch status {
            case .done:
                Circle().fill(Theme.sky)
                Image("icon-paw")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(.white)
            case .rest:
                Circle().strokeBorder(Theme.skySoft, style: StrokeStyle(lineWidth: 2.5, dash: [5, 4]))
                Image("icon-moon").resizable().frame(width: 22, height: 22)
            case .today(let n):
                Circle().fill(Theme.skyWash)
                Circle().strokeBorder(Theme.sky, lineWidth: 3)
                Text("\(n)")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.link)
            case .missed, .future:
                Circle().fill(Color(hex: 0xEEF4F8))
            }
        }
        .frame(width: 40, height: 40)
    }
}

// MARK: - Mood this month

struct MoodMonthCard: View {
    @EnvironmentObject private var store: HabitStore
    var onCheckIn: () -> Void

    private var days: [Date] {
        let cal = Calendar.current
        guard let month = cal.dateInterval(of: .month, for: Date()) else { return [] }
        let count = cal.range(of: .day, in: .month, for: Date())?.count ?? 30
        return (0..<count).compactMap { cal.date(byAdding: .day, value: $0, to: month.start) }
    }

    var body: some View {
        let list = days
        let cells = Int((Double(list.count) / 7).rounded(.up)) * 7
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Mood in \(Date().formatted(.dateTime.month(.wide)))")
                    .font(Theme.font(21, .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    Haptics.tap()
                    onCheckIn()
                } label: {
                    Image("icon-heart")
                        .resizable()
                        .frame(width: 30, height: 30)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.moodToday == nil ? "Check in with your mood" : "Change today's mood")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(0..<cells, id: \.self) { i in
                    if i < list.count {
                        let day = list[i]
                        let mood = store.mood(on: day)
                        let isToday = Calendar.current.isDateInToday(day)
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(mood?.color ?? Color(hex: 0xEEF4F8))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(isToday && mood == nil ? Theme.skySoft : .clear,
                                                  style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                            )
                            .accessibilityLabel("\(day.formatted(.dateTime.month(.wide).day())): \(mood?.rawValue ?? "no check-in")")
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                            .accessibilityHidden(true)
                    }
                }
            }

            FlowLayout(spacing: 12) {
                ForEach(Mood.allCases) { mood in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4).fill(mood.color).frame(width: 16, height: 16)
                        Text(mood.rawValue).font(Theme.font(14, .bold)).foregroundStyle(Theme.muted)
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            if store.moodToday == nil {
                Button("Check in for today", action: onCheckIn)
                    .buttonStyle(OutlinePill())
            }
        }
        .padding(20)
        .card(radius: 28)
    }
}

// MARK: - Stat tile

struct StatTile: View {
    var icon: String
    var tile: Color
    var label: String
    var value: String
    var note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            IconTile(icon: icon, tile: tile, size: 48)
            Text(label)
                .font(Theme.font(13, .bold))
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(Theme.font(22, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(note)
                .font(Theme.font(12, .semibold))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card(radius: 24)
        .accessibilityElement(children: .combine)
    }
}
