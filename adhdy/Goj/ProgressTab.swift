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
    @State private var showRoom = false
    @State private var showCalm = false
    @State private var showGood = false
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
    @State private var meiPassed = false        // the profile card, where Mei stands, is scrolled away
    private var coverUp: Bool {
        showMood || showCloset || showRoom || showCalm || showGood || showStreak || showJourney || showGoals || showWeek || showOnboarding
    }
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
                .accessibilityHint("Opens \(MeiName.shown)'s closet")
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)

                // Decorate the room (pack 24, 2026-12-15).
                Button {
                    Haptics.tap()
                    showRoom = true
                } label: {
                    MeRow(icon: "tab-home-on", title: "\(MeiName.shown)'s room",
                          note: "Put up a poster, lights, a plant") {
                        HStack(spacing: 6) {
                            Text("\(store.ownedDecor.count) of \(Decor.allCases.count)")
                                .font(Theme.font(16, .heavy))
                                .foregroundStyle(Theme.muted)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .meSoftCard()
                }
                .buttonStyle(PressScale())
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)

                // Care, not tasks (2026-12-18): a one-minute calm and one good thing a day, one card.
                VStack(spacing: 4) {
                    Button {
                        Haptics.tap()
                        showCalm = true
                    } label: {
                        MeRow(icon: "glossy-wind", title: "Breathe with \(MeiName.shown)", note: "One slow minute, any time") {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(Theme.muted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    Button {
                        Haptics.tap()
                        showGood = true
                    } label: {
                        MeRow(icon: "glossy-spark", title: "Good things", note: store.goodThingToday == nil ? "One line about today" : "Today's is kept") {
                            HStack(spacing: 6) {
                                if !store.goodThings.isEmpty {
                                    Text("\(store.goodThings.count)")
                                        .font(Theme.font(16, .heavy))
                                        .foregroundStyle(Theme.muted)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .meSoftCard()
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
                               value: store.moodToday?.label ?? "Check in", dot: store.moodToday == nil)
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

                // Settings and the version line live behind Home's menu button since 2026-12-11 (`SettingsView`).
            }
            .padding(.bottom, 28)
        }
        .coordinateSpace(name: "me")
        .onPreferenceChange(MeScrollKey.self) { y in
            let now = y < 8
            if now != scrolled { withAnimation(.easeOut(duration: 0.18)) { scrolled = now } }
            let passed = y < -150
            if passed != meiPassed { meiPassed = passed }
        }
        .stageStops(covered: coverUp, passed: meiPassed)
        .background(MeSky())
        .overlay(alignment: .top) { MeStickyHeader(shown: scrolled) }
        .fullScreenCover(isPresented: $showMood) { MoodCheckInView(go: { nav.go($0) }).environmentObject(store) }
        .sheet(isPresented: $showName) { NameSheet(name: $name) }
        .fullScreenCover(isPresented: $showCloset) { ClosetView().environmentObject(store) }
        .fullScreenCover(isPresented: $showRoom) { DecorateView().environmentObject(store) }
        .fullScreenCover(isPresented: $showCalm) { CalmWithMeiView().environmentObject(store) }
        .fullScreenCover(isPresented: $showGood) { GoodThingView().environmentObject(store) }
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
        return "Mei v\(v) (\(b))"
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
            Text("What should \(MeiName.shown) call you?")
                .font(Theme.font(24, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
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
