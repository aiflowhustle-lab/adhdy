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
    @State private var showWeek = false
    @State private var showGoals = false
    @State private var showCloset = false
    @State private var showJourney = false
    @AppStorage(BuildInfo.ownerKey) private var testingOn = false
    @State private var switchTaps = 0
    @State private var lastSwitchTap = Date.distantPast

    private func flipTesting() {
        testingOn.toggle()
        Haptics.success()
    }
    @State private var showOnboarding = false
    @State private var scrolled = false
    @EnvironmentObject private var nav: GojNav
    @AppStorage("goj.profileName") private var name = ""

    var body: some View {
        let facts = MeFacts(store: store)
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Me")
                    .font(Theme.font(40, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 26)
                    .padding(.top, 14)
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(key: MeScrollKey.self, value: geo.frame(in: .named("me")).maxY)
                        }
                    )

                MeProfileCard(name: name) {
                    Haptics.tap()
                    showName = true
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)   // text sits beside art: capped so it fits
                .padding(.horizontal, 18)
                .padding(.top, 22)

                Button {
                    Haptics.tap()
                    showStreak = true
                } label: {
                    MeStreakBanner()
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens your streak")
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)

                Button {
                    Haptics.tap()
                    showCloset = true
                } label: {
                    MeClosetCard()
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens Goj's closet")
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)

                HStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        nav.go(.wheel)
                    } label: {
                        MeTile(icon: "glossy-spark", title: "Quests", value: "\(facts.questsFound) of \(Chore.all.count)")
                    }
                    Button {
                        Haptics.tap()
                        showJourney = true
                    } label: {
                        MeTile(icon: "glossy-paw", title: "Trip \(facts.level)", value: "\(store.paws)/\(store.pawsPerTrip)")
                    }
                    Button {
                        Haptics.tap()
                        showMood = true
                    } label: {
                        MeTile(icon: "glossy-heart", title: "Mood",
                               value: store.moodToday?.rawValue ?? "Check in", dot: store.moodToday == nil)
                    }
                }
                .buttonStyle(PressScale())
                .dynamicTypeSize(...DynamicTypeSize.xLarge)   // three tiles in a row
                .padding(.horizontal, 18)
                .padding(.top, 14)

                MeSectionTitle(text: "Your numbers")
                MeNumbersCard(openWeek: { showWeek = true }, openGoals: { showGoals = true })
                    .padding(.horizontal, 18)

                MeSectionTitle(text: "Mood")
                MoodMonthCard { showMood = true }
                    .padding(.horizontal, 18)

                // Testing builds only: a row that replays the welcome.
                MeSettingsCard(previewOnboarding: testingOn || BuildInfo.isTesting ? { showOnboarding = true } : nil)

                // Five taps or a 1.5 s hold here turn the owner's testing tools on or off (see `BuildInfo.ownerKey`).
                Text(Self.version + (testingOn ? " · testing tools on" : ""))
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(MeLook.section)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.top, 10)
                    .contentShape(Rectangle())
                    // The seven-tap gesture never fired on the owner's phone (2026-12-09), so the
                    // taps are counted by hand (five, each within 1.5 s of the last) and holding
                    // the line for 1.5 s does the same.
                    .onTapGesture {
                        let now = Date()
                        switchTaps = now.timeIntervalSince(lastSwitchTap) < 1.5 ? switchTaps + 1 : 1
                        lastSwitchTap = now
                        if switchTaps >= 5 { switchTaps = 0; flipTesting() }
                    }
                    .onLongPressGesture(minimumDuration: 1.5) { flipTesting() }
                    .accessibilityAddTraits(.isStaticText)
            }
            .padding(.bottom, 28)
        }
        .coordinateSpace(name: "me")
        .onPreferenceChange(MeScrollKey.self) { y in
            let now = y < 8
            if now != scrolled { withAnimation(.easeOut(duration: 0.18)) { scrolled = now } }
        }
        .background(MeSky())
        .overlay(alignment: .top) { MeStickyHeader(shown: scrolled) }
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
        .sheet(isPresented: $showName) { NameSheet(name: $name) }
        .fullScreenCover(isPresented: $showCloset) { ClosetView().environmentObject(store) }
        .fullScreenCover(isPresented: $showStreak) { StreakView().environmentObject(store) }
        .fullScreenCover(isPresented: $showJourney) { JourneyView().environmentObject(store) }
        .fullScreenCover(isPresented: $showGoals) { AllGoalsView().environmentObject(store) }
        .fullScreenCover(isPresented: $showWeek) { WeekRecapView(recap: store.weekSoFar, soFar: true) }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingFlowView { showOnboarding = false }
        }
    }

    static var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Goj v\(v) (\(b))"
    }
}

// MARK: - Page pieces

/// The bottom of the big "Me" title in the scroll view, so the header knows when it has gone.
private struct MeScrollKey: PreferenceKey {
    static var defaultValue: CGFloat = .infinity
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = min(value, nextValue()) }
}

/// Keeps the page from showing under the clock; once the big title has scrolled away it becomes
/// a frosted bar with "Me" in it.
private struct MeStickyHeader: View {
    var shown: Bool
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: 0)
                    .background(MeLook.pageTop.ignoresSafeArea(edges: .top))
                LinearGradient(colors: [MeLook.pageTop, MeLook.pageTop.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 14)
            }
            .opacity(shown ? 0 : 1)
            Text("Me")
                .font(Theme.font(18, .black, scales: false))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    Rectangle().fill(.ultraThinMaterial)
                        .overlay(MeLook.pageTop.opacity(0.55))
                        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.5)).frame(height: 1) }
                        .ignoresSafeArea(edges: .top)
                )
                .opacity(shown ? 1 : 0)
        }
        .allowsHitTesting(false)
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

/// This week's streak on Me, in the streak screen's own look (owner, 2026-12-08): the paw badge
/// beside the number, and the same week row as its calendar (kept days joined into a blue pill,
/// a moon on the rest day, today as a paw).
struct StreakCard: View {
    @EnvironmentObject private var store: HabitStore

    private let letters = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        let days = store.thisWeek
        let rest = store.restDaysLeftThisWeek == 1 ? "1 rest day left" : "Rest day used"
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                StreakBadge(size: 46)
                VStack(alignment: .leading, spacing: 1) {
                    Text(store.streak > 0 ? (store.streak == 1 ? "1 day streak" : "\(store.streak) day streak") : "Start a streak today")
                        .font(Theme.font(21, .black))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .contentTransition(.numericText())
                    Text("Longest \(store.longestStreak) · \(rest)")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                RoundChevron()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel((store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")
                                + ". Longest \(store.longestStreak) days. \(rest)")

            VStack(spacing: 10) {
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { i in
                        Text(letters[i])
                            .font(Theme.font(13, .heavy))
                            .foregroundStyle(i < days.count && Calendar.current.isDateInToday(days[i]) ? Theme.action : Theme.muted)
                            .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
                WeekRow(days: (0..<7).map { $0 < days.count ? days[$0] : nil }, inLine: true)
            }
        }
        .padding(18)
        .meCard()
        .contentShape(Rectangle())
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
        .meSoftCard(radius: 36)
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
