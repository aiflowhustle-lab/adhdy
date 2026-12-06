import SwiftUI

/// Progress: this week's wins, the streak with rest days, mood this month, and two stats.
struct ProgressTab: View {
    @EnvironmentObject private var store: HabitStore
    @State private var showMood = false
    var onSettings: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: "Me", subtitle: "Your wins, no pressure", pose: "PoseCheer",
                             trailingWidth: onSettings == nil ? 0 : 52) {
                    if let onSettings {
                        Button {
                            Haptics.tap()
                            onSettings()
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(Theme.muted)
                                .frame(width: 46, height: 46)
                                .outlinedRound()
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Settings")
                    }
                }
                .padding(.top, 8)

                winsCard
                    .padding(.horizontal, 16)

                SectionHeading(title: "This week")

                StreakCard()
                    .padding(.horizontal, 16)

                Group {
                    if typeSize.isAccessibilitySize {
                        VStack(spacing: 16) { tiles }
                    } else {
                        HStack(alignment: .top, spacing: 16) { tiles }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                SectionHeading(title: "Mood")

                MoodMonthCard { showMood = true }
                    .padding(.horizontal, 16)
            }
            .padding(.bottom, 30)
        }
        .background(GojPageBackground())
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
    }

    /// Like a profile card: Goj's face, then this week's wins in big type.
    private var winsCard: some View {
        let wins = store.winsThisWeek
        return HStack(spacing: 18) {
            Image("GojHead")
                .resizable()
                .scaledToFit()
                .frame(width: 66)
                .offset(y: 10)
                .frame(width: 76, height: 76)
                .background(Circle().fill(Theme.skyWash))
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(wins) \(wins == 1 ? "win" : "wins")")
                    .font(Theme.font(36, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(wins == 0 ? "Fresh week. One tiny tick starts it." : "Every tick counts. Even tiny ones.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(22)
        .card(radius: 32)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var tiles: some View {
        StatTile(icon: bestTime?.icon ?? "icon-cloudsun",
                 tile: Theme.tileButter,
                 label: "Best time",
                 value: bestTime.map { $0 == .anytime ? "Anytime" : "\($0.rawValue)s" } ?? "Not sure yet",
                 note: bestTime == nil ? "Tick a few things and Goj will spot it" : "When you tick the most")
        StatTile(icon: "icon-clock",
                 tile: Theme.tileCoral,
                 label: "Focus",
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
                VStack(alignment: .leading, spacing: 6) {
                    CardLabel(icon: "icon-star", title: "Streak")
                    Text(store.streak > 0 ? "\(store.streak) \(store.streak == 1 ? "day" : "days")" : "Start one")
                        .font(Theme.font(30, .heavy))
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
        .padding(22)
        .card(radius: 30)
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
                CardLabel(icon: "icon-heart", title: Date().formatted(.dateTime.month(.wide)))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                MiniPlusButton(label: store.moodToday == nil ? "Check in with your mood" : "Change today's mood") {
                    Haptics.tap()
                    onCheckIn()
                }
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
        .padding(22)
        .card(radius: 30)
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
            CardLabel(icon: icon, title: label)
            Text(value)
                .font(Theme.font(26, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(note)
                .font(Theme.font(13, .bold))
                .foregroundStyle(Theme.doneText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .padding(20)
        .card(radius: 30)
        .accessibilityElement(children: .combine)
    }
}
