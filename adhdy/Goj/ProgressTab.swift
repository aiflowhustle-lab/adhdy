import SwiftUI

/// Progress: this week's wins, the streak with rest days, mood this month, and two stats.
struct ProgressTab: View {
    @EnvironmentObject private var store: HabitStore
    @State private var showMood = false
    @State private var showName = false
    @State private var showOnboarding = false
    @State private var comingSoon: ComingSoon? = nil
    /// Kept for older call sites; the settings list now lives on this screen.
    var onSettings: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("goj.profileName") private var name = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Me")
                    .font(Theme.font(40, .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 22)
                    .padding(.top, 14)

                profileCard
                    .padding(.horizontal, 20)
                    .padding(.top, typeSize.isAccessibilitySize ? 12 : 30)

                plusBanner
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                widgetRow
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                GroupHeading(title: "Settings")
                settingsList

                SectionHeading(title: "Your week")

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

                Text(Self.version)
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(Theme.tabOff)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 28)
            }
            .padding(.bottom, 130)
        }
        .background(GojPageBackground())
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
        .sheet(isPresented: $showName) { NameSheet(name: $name) }
        .sheet(item: $comingSoon) { ComingSoonSheet(item: $0) }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingFlowView { showOnboarding = false }
        }
    }

    static var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Goj v\(v) (\(b))"
    }

    // MARK: Profile

    private var level: Int { store.tripIndex + 1 }
    private var levelName: String {
        let names = ["Cloud newbie", "Cloud walker", "Cloud explorer", "Sky roamer", "Star chaser", "Moon friend"]
        return names[min(level - 1, names.count - 1)]
    }
    private var totalPaws: Int { store.tripIndex * store.pawsPerTrip + store.paws }

    private var profileCard: some View {
        VStack(spacing: 18) {
            Button {
                Haptics.tap()
                showName = true
            } label: {
                HStack(spacing: 14) {
                    Image("GojHead")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 58)
                        .offset(y: 8)
                        .frame(width: 64, height: 64)
                        .background(Circle().fill(RadialGradient(colors: [Color(hex: 0x8FD6FF), Theme.accentTop],
                                                                 center: .topLeading, startRadius: 4, endRadius: 70)))
                        .clipShape(Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(name.isEmpty ? "Add your name" : name)
                            .font(Theme.font(name.isEmpty ? 22 : 28, .heavy))
                            .foregroundStyle(name.isEmpty ? Theme.muted : Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text("Level \(level) · \(levelName)")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(Theme.link)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .frame(minHeight: 24)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.tabTile))
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Theme.tabOff)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name.isEmpty ? "No name yet" : name). Level \(level), \(levelName)")
            .accessibilityHint("Change your name")
            .accessibilityAddTraits(.isButton)

            let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                statChip(icon: "glossy-star", value: store.streak, label: "streak")
                statChip(icon: "glossy-paw", value: totalPaws, label: "paws")
                statChip(icon: "glossy-heart", value: store.ownedOutfits.count, label: store.ownedOutfits.count == 1 ? "outfit" : "outfits")
            }
        }
        .padding(18)
        .card(radius: 30)
        .background(alignment: .topTrailing) {
            if !typeSize.isAccessibilitySize {
                Image("GojPeek")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 118)
                    .offset(x: -22, y: -98)
                    .accessibilityHidden(true)
            }
        }
    }

    private func statChip(icon: String, value: Int, label: String) -> some View {
        HStack(spacing: 8) {
            GlossyIcon(name: icon, size: 24)
            VStack(alignment: .leading, spacing: -2) {
                Text("\(value)")
                    .font(Theme.font(20, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(label)
                    .font(Theme.font(13, .heavy))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 58)
        .rowFill(radius: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }

    // MARK: Goj Plus

    private var plusBanner: some View {
        Button {
            Haptics.tap()
            comingSoon = .plus
        } label: {
            HStack(spacing: 10) {
                Color.clear.frame(width: typeSize.isAccessibilitySize ? 0 : 112)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Goj Plus")
                        .font(Theme.font(26, .heavy))
                        .foregroundStyle(.white)
                    Text("Every room, every outfit, cozy sounds")
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.22)))
            }
            .padding(.leading, 6)
            .padding(.trailing, 16)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, minHeight: 116)
            .background(alignment: .bottomLeading) {
                ZStack(alignment: .topLeading) {
                    LinearGradient(colors: [Theme.accentBottom, Theme.accentTop, Color(hex: 0x8FD6FF)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    if !typeSize.isAccessibilitySize {
                        Image("GojPlus")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 118)
                            .offset(x: 4, y: 10)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: Theme.accentBottom.opacity(0.25), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Goj Plus. Every room, every outfit, cozy sounds. Coming soon")
    }

    // MARK: Widgets

    private var widgetRow: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            widgetTile(.homeWidget) { Image("GojHead").resizable().scaledToFit().frame(width: 30) }
            widgetTile(.lockWidget) {
                Text("9:41").font(Theme.font(13, .heavy)).foregroundStyle(.white)
            }
            widgetTile(.liveActivity) {
                Image(systemName: "timer").font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
            }
        }
    }

    private func widgetTile<Inner: View>(_ item: ComingSoon, @ViewBuilder inner: () -> Inner) -> some View {
        Button {
            Haptics.tap()
            comingSoon = item
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Text("SOON")
                        .font(Theme.font(10, .heavy, scales: false))
                        .fixedSize()
                        .tracking(0.8)
                        .foregroundStyle(Theme.link)
                        .padding(.horizontal, 7)
                        .frame(height: 18)
                        .background(Capsule().fill(Color.white.opacity(0.8)))
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.accent)
                        .frame(width: 38, height: 54)
                        .overlay(inner())
                        .rotationEffect(.degrees(6))
                        .shadow(color: Theme.accentBottom.opacity(0.25), radius: 6, x: 0, y: 4)
                }
                Spacer(minLength: 0)
                Text(item.title)
                    .font(Theme.font(14, .heavy))
                    .foregroundStyle(Theme.link)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(LinearGradient(colors: [Color.white.opacity(0.75), Theme.tabTile], startPoint: .top, endPoint: .bottom))
            )
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("\(item.title). Coming soon")
    }

    // MARK: Settings

    private var settingsList: some View {
        GroupedCard {
            GroupedRow(icon: "glossy-bell", title: "Notifications") { open(.notifications) }
            Rectangle().fill(Theme.secondaryFill).frame(height: 1.5).padding(.leading, 68)
            GroupedRow(icon: "glossy-clock", title: "Reminder times") { open(.reminders) }
            Rectangle().fill(Theme.secondaryFill).frame(height: 1.5).padding(.leading, 68)
            GroupedRow(icon: "glossy-sound", title: "Sounds and haptics") { open(.sounds) }
            Rectangle().fill(Theme.secondaryFill).frame(height: 1.5).padding(.leading, 68)
            GroupedRow(icon: "glossy-globe", title: "Language", value: "English") { open(.language) }
            Rectangle().fill(Theme.secondaryFill).frame(height: 1.5).padding(.leading, 68)
            GroupedRow(icon: "glossy-help", title: "Preview onboarding") {
                Haptics.tap()
                showOnboarding = true
            }
        }
    }

    private func open(_ item: ComingSoon) {
        Haptics.tap()
        comingSoon = item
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

// MARK: - Coming soon

enum ComingSoon: String, Identifiable {
    case plus, homeWidget, lockWidget, liveActivity, notifications, reminders, sounds, language
    var id: String { rawValue }

    var title: String {
        switch self {
        case .plus: return "Goj Plus"
        case .homeWidget: return "Home Screen widget"
        case .lockWidget: return "Lock Screen widget"
        case .liveActivity: return "Focus Live Activity"
        case .notifications: return "Notifications"
        case .reminders: return "Reminder times"
        case .sounds: return "Sounds and haptics"
        case .language: return "Language"
        }
    }

    var line: String {
        switch self {
        case .plus: return "Every room, every outfit, cozy sounds. Coming soon. No rush."
        case .homeWidget: return "Goj and your next tiny thing, right on your Home Screen. Coming soon."
        case .lockWidget: return "Your streak and paws on the Lock Screen. Coming soon."
        case .liveActivity: return "Your focus timer on the Lock Screen and Dynamic Island. Coming soon."
        case .notifications: return "Gentle nudges, never pushy. Coming soon."
        case .reminders: return "Pick when Goj checks in. Coming soon."
        case .sounds: return "Turn the chime and haptics on or off. Coming soon."
        case .language: return "More languages are on the way."
        }
    }

    var pose: String { self == .plus ? "GojPlus" : "GojPoint" }
}

struct ComingSoonSheet: View {
    var item: ComingSoon
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 14) {
            Image(item.pose)
                .resizable()
                .scaledToFit()
                .frame(width: 130, height: 140)
                .padding(.top, 28)
                .layoutPriority(1)
                .accessibilityHidden(true)
            Text(item.title)
                .font(Theme.font(26, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(item.line)
                .font(Theme.font(16, .bold))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28)
            Spacer(minLength: 16)
            Button("Cool") { dismiss() }
                .buttonStyle(PrimaryPill())
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(Color.white.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

struct NameSheet: View {
    @Binding var name: String
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("What should Goj call you?")
                .font(Theme.font(24, .heavy))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            TextField("Your name", text: $draft)
                .font(Theme.font(18, .bold))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 54)
                .rowFill(radius: 18)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(save)
            Button("Save", action: save)
                .buttonStyle(PrimaryPill())
        }
        .padding(24)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.white.ignoresSafeArea())
        .presentationDetents([.height(260)])
        .presentationDragIndicator(.visible)
        .onAppear {
            draft = name
            focused = true
        }
    }

    private func save() {
        name = String(draft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        dismiss()
    }
}
