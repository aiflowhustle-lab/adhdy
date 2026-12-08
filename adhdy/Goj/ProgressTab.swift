import SwiftUI

/// Me: who you are with Goj (name, level, streak, paws, outfits), this week, Goj's closet and the
/// mood month. In the app's periwinkle look, like Home and Quests (owner, 2026-12-08). Everything
/// on it works: the "coming soon" items (Goj Plus, widgets, the settings list) and the Focus
/// stat were removed the same day.
struct ProgressTab: View {
    @EnvironmentObject private var store: HabitStore
    @State private var showMood = false
    @State private var showName = false
    @State private var showStreak = false
    @State private var showCloset = false
    @State private var showOnboarding = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("goj.profileName") private var name = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Me")
                    .font(Theme.font(38, .black))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 22)
                    .padding(.top, 14)

                profileCard
                    .padding(.horizontal, 20)
                    .padding(.top, typeSize.isAccessibilitySize ? 12 : 34)

                heading("Your week")

                Button {
                    Haptics.tap()
                    showStreak = true
                } label: {
                    StreakCard()
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens your streak")
                .padding(.horizontal, 20)

                Group {
                    if typeSize.isAccessibilitySize {
                        VStack(spacing: 14) { tiles }
                    } else {
                        HStack(alignment: .top, spacing: 14) { tiles }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                heading("Goj")
                closetRow
                    .padding(.horizontal, 20)

                heading("Mood")

                MoodMonthCard { showMood = true }
                    .padding(.horizontal, 20)

                // Testing builds only (debug and TestFlight): replay the welcome flow.
                if BuildInfo.isTesting {
                    Button {
                        Haptics.tap()
                        showOnboarding = true
                    } label: {
                        Text("Preview onboarding")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(
                                Capsule().fill(.white.opacity(0.18))
                                    .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
                            )
                    }
                    .buttonStyle(PressScale())
                    .frame(maxWidth: .infinity)
                    .padding(.top, 26)
                }

                Text(Self.version)
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
            }
            .padding(.bottom, 28)
        }
        .background(MePageBackground())
        .overlay(alignment: .top) { MeStatusBarCover() }
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
        .sheet(isPresented: $showName) { NameSheet(name: $name) }
        .sheet(isPresented: $showCloset) { ClosetView().environmentObject(store) }
        .fullScreenCover(isPresented: $showStreak) { StreakView().environmentObject(store) }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingFlowView { showOnboarding = false }
        }
    }

    static var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Goj v\(v) (\(b))"
    }

    /// A section title on the periwinkle page.
    private func heading(_ title: String) -> some View {
        Text(title)
            .font(Theme.font(24, .black))
            .foregroundStyle(.white)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 24)
            .padding(.top, 28)
            .padding(.bottom, 12)
    }

    // MARK: Profile

    private var level: Int { store.tripIndex + 1 }
    private var levelName: String {
        let names = ["New kitten", "Curious cat", "Cool cat", "Smooth cat", "Star cat", "Legend cat"]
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
                        .background(Circle().fill(LinearGradient(colors: [Theme.periLight, Theme.peri],
                                                                 startPoint: .top, endPoint: .bottom)))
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
                            .foregroundStyle(Theme.action)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .frame(minHeight: 24)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.periWash))
                    }
                    Spacer(minLength: 0)
                    MeChevron()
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
        .meCard()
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
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.periWash.opacity(0.6)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }

    // MARK: Goj's closet

    private var closetRow: some View {
        Button {
            Haptics.tap()
            showCloset = true
        } label: {
            HStack(spacing: 14) {
                Image("icon-gift")
                    .resizable().scaledToFit()
                    .frame(width: 30, height: 30)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.periWash))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Goj's closet")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text(store.stars == 1 ? "1 star to spend" : "\(store.stars) stars to spend")
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                MeChevron()
            }
            .padding(16)
            .meCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Goj's closet. \(store.stars) stars to spend")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: This week's two numbers

    @ViewBuilder
    private var tiles: some View {
        StatTile(icon: bestTime?.icon ?? "icon-cloudsun",
                 tile: Theme.tileButter,
                 label: "Best time",
                 value: bestTime.map { $0 == .anytime ? "Anytime" : "\($0.rawValue)s" } ?? "Not sure yet",
                 note: bestTime == nil ? "Tick a few things and Goj will spot it" : "When you tick the most")
        StatTile(icon: "icon-trophy",
                 tile: Theme.tileCoral,
                 label: "Quests",
                 value: "\(questsThisWeek) done",
                 note: questsThisWeek == 0 ? "Spin the wheel or scratch a card" : "Chores from the wheel and cards this week")
    }

    /// Chores marked done from the wheel or a Lucky Paw card since Monday.
    private var questsThisWeek: Int {
        guard let monday = store.thisWeek.first else { return 0 }
        let start = Calendar.current.startOfDay(for: monday)
        return store.choreLogs.filter { $0.date >= start }.count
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
}

// MARK: - Page pieces

/// Home's periwinkle, top to bottom.
private struct MePageBackground: View {
    var body: some View {
        LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.35))
            .ignoresSafeArea()
    }
}

/// Keeps the scrolling page from showing under the clock.
private struct MeStatusBarCover: View {
    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 0)
                .background(Theme.periLight.ignoresSafeArea(edges: .top))
            LinearGradient(colors: [Theme.periLight, Theme.periLight.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 14)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MeChevron: View {
    var body: some View {
        SVGShape(d: "M9 5l7 7-7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .stroke(Theme.muted, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
            .frame(width: 18, height: 18)
            .accessibilityHidden(true)
    }
}

extension View {
    /// A white card on the periwinkle page: radius 30, soft periwinkle shadow.
    func meCard(radius: CGFloat = 30) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.white)
                .shadow(color: Theme.periShadow, radius: 15, x: 0, y: 10)
        )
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
                MeChevron()
            }

            HStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { i, day in
                    let isToday = Calendar.current.isDateInToday(day)
                    VStack(spacing: 8) {
                        Text(letters[i])
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(isToday ? Theme.action : Theme.muted)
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
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(22)
        .meCard()
        .contentShape(Rectangle())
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
                Circle().fill(Theme.action)
                Image("icon-paw")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(.white)
            case .rest:
                Circle().strokeBorder(Theme.peri.opacity(0.55), style: StrokeStyle(lineWidth: 2.5, dash: [5, 4]))
                Image("icon-moon").resizable().frame(width: 22, height: 22)
            case .today(let n):
                Circle().fill(Theme.periWash)
                Circle().strokeBorder(Theme.action, lineWidth: 3)
                Text("\(n)")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.action)
            case .missed, .future:
                Circle().fill(Theme.periWash)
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
                Button {
                    Haptics.tap()
                    onCheckIn()
                } label: {
                    SVGShape(d: "M12 5v14M5 12h14", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(Theme.action, style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                        .frame(width: 18, height: 18)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Theme.periWash))
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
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
                            .fill(mood?.color ?? Theme.periWash)
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(isToday && mood == nil ? Theme.action.opacity(0.6) : .clear,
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
                    .buttonStyle(MePill())
            }
        }
        .padding(22)
        .meCard()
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
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .padding(20)
        .meCard()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Name

/// The app's main button on white: action blue capsule, white bold text.
struct MePill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(18, .heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 12)
            .background(Capsule().fill(Theme.action))
            .shadow(color: Theme.action.opacity(0.28), radius: 10, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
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
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.periWash.opacity(0.6)))
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(save)
            Button("Save", action: save)
                .buttonStyle(MePill())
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
