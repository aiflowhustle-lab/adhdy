import SwiftUI

/// Me: who you are with Goj (name, place, streak, paws, outfits), this week, Goj's closet and the
/// mood month. In the app's periwinkle look, like Home and Quests (owner, 2026-12-08). Everything
/// on it works: the "coming soon" items (Goj Plus, widgets, the settings list) and the Focus
/// stat were removed the same day.
struct ProgressTab: View {
    @EnvironmentObject private var store: HabitStore
    @State private var showMood = false
    @State private var showName = false
    @State private var showStreak = false
    @State private var showWeek = false
    @State private var showInsights = false
    @State private var showGoals = false
    @State private var showCloset = false
    @State private var showRoom = false
    @State private var showGood = false
    @State private var showHello = false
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
        showMood || showCloset || showRoom || showGood || showHello || showStreak || showJourney || showGoals || showWeek || showInsights || showOnboarding
    }
    @EnvironmentObject private var nav: GojNav
    // Mei's part (`MeMotion.swift`): a wave on arrival, and a reaction to what changed while away.
    @State private var playID = 0
    @State private var steps: [(GojPet.Face, Double)] = []
    @State private var beats = [0, 0, 0, 0, 0]        // quests, trip, mood, streak, closet
    @State private var pulled = false
    @State private var wornBefore: [OutfitID] = []
    @State private var moodBefore: Mood?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func play(_ new: [(GojPet.Face, Double)]) {
        steps = new
        playID += 1
    }

    /// Back from another screen: Mei shows off a new look, or is glad about the check-in.
    private func cameBack() {
        if store.worn != wornBefore {
            if Set(store.worn).subtracting(wornBefore).isEmpty { play([(.surprised, 0.8), (.happy, 1.0)]) }
            else { play([(.dance1, 1.5), (.proud, 1.6)]) }
            beats[4] += 1
        } else if let mood = store.moodToday, mood != moodBefore {
            play(mood == .sad || mood == .stressed ? [(.miss, 2.0)] : [(.cheer, 1.5)])
            beats[2] += 1
        }
    }

    /// Every few seconds one thing on the page makes its small move, never two at once.
    private func smallMoves() async {
        guard !reduceMotion, !coverUp, !showName, scenePhase == .active else { return }
        let order = [3, 0, 4, 1, 2]
        var i = 0
        try? await Task.sleep(nanoseconds: 1_300_000_000)
        while !Task.isCancelled {
            beats[order[i % order.count]] += 1
            i += 1
            try? await Task.sleep(nanoseconds: 2_800_000_000)
        }
    }
    @AppStorage("goj.profileName") private var name = ""

    var body: some View {
        let facts = MeFacts(store: store)
        ScrollViewReader { page in
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Me")
                    .id("top")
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

                MeProfileCard(name: name, playID: playID, steps: steps) {
                    Haptics.tap()
                    showName = true
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)   // text sits beside art: capped so it fits
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .arrives(0, after: 0.02)

                Button {
                    Haptics.tap()
                    showStreak = true
                } label: {
                    MeStreakBanner(shine: beats[3])
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens your streak")
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .arrives(1, after: 0.02)

                Button {
                    Haptics.tap()
                    showCloset = true
                } label: {
                    MeClosetCard(beat: beats[4])
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens \(MeiName.shown)'s closet")
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .arrives(2, after: 0.02)

                // Decorate the room (pack 24, 2026-12-15).
                Button {
                    Haptics.tap()
                    showRoom = true
                } label: {
                    MeRow(icon: "tab-home-on", title: "\(MeiName.shown)'s room",
                          note: Decor.ofMonth().map { "New this month: \($0.name.lowercased())" } ?? "Put up a poster, lights, a plant") {
                        HStack(spacing: 6) {
                            Text("\(Decor.inShop.filter { store.owns($0) }.count) of \(Decor.inShop.count)")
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
                .arrives(3, after: 0.02)

                // One good thing a day (2026-12-18).
                VStack(spacing: 4) {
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
                    // A card from you and Mei (2026-12-22). Hidden for now (owner, 2026-12-23).
                    if FriendHello.isOn {
                        Button {
                            Haptics.tap()
                            showHello = true
                        } label: {
                            MeRow(icon: "icon-chat", title: "Say hello to a friend", note: "Send a small card from you and \(MeiName.shown)") { MeArrow(colour: Theme.muted) }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PressScale())
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .meSoftCard()
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .arrives(4, after: 0.02)

                HStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        nav.go(.wheel)
                    } label: {
                        MeTile(icon: "glossy-spark", title: "Quests", value: facts.quests, move: .turn, beat: beats[0])
                    }
                    Button {
                        Haptics.tap()
                        showJourney = true
                    } label: {
                        MeTile(icon: "glossy-paw", title: "Journey", value: "Map", move: .stamp, beat: beats[1])
                    }
                    Button {
                        Haptics.tap()
                        showMood = true
                    } label: {
                        MeTile(icon: "glossy-heart", title: "Mood",
                               value: store.moodToday?.label ?? "Check in", dot: store.moodToday == nil,
                               face: store.moodToday, move: .heart, beat: beats[2])
                    }
                }
                .buttonStyle(PressScale())
                .dynamicTypeSize(...DynamicTypeSize.xLarge)   // three tiles in a row
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .arrives(5, after: 0.02)

                MeSectionTitle(text: "Your numbers")
                MeInsightsEntry { showInsights = true }
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .padding(.horizontal, 18)

                MeSectionTitle(text: "Mood")
                MoodMonthCard { showMood = true }
                    .padding(.horizontal, 18)
                    .id("mood")

                // Settings and the version line live behind Home's menu button since 2026-12-11 (`SettingsView`).
            }
            .padding(.bottom, 28)
        }
        #if DEBUG
        .onAppear { film(page) }
        #endif
        }
        .coordinateSpace(name: "me")
        .onPreferenceChange(MeScrollKey.self) { y in
            let now = y < 8
            if now != scrolled { withAnimation(.easeOut(duration: 0.18)) { scrolled = now } }
            let passed = y < -150
            if passed != meiPassed { meiPassed = passed }
            // Pulled well past the top: Mei is surprised, once per pull.
            if y > 150, !pulled {
                pulled = true
                Haptics.tap()
                play([(.surprised, 0.9), (.happy, 1.1)])
            } else if y < 90, pulled { pulled = false }
        }
        .onAppear {
            wornBefore = store.worn
            moodBefore = store.moodToday
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { play([(.happy, 1.0), (.wave, 1.2), (.wink, 0.7)]) }
        }
        .onChange(of: coverUp) { _, up in
            if up { wornBefore = store.worn; moodBefore = store.moodToday; return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { cameBack() }
        }
        .onChange(of: name) { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { play([(.cheer2, 1.5)]) }
        }
        .task(id: "\(coverUp)\(showName)\(scenePhase == .active)\(reduceMotion)") { await smallMoves() }
        .stageStops(covered: coverUp, passed: meiPassed)
        .background(MeSky())
        .overlay(alignment: .top) { MeStickyHeader(shown: scrolled) }
        .fullScreenCover(isPresented: $showMood) { MoodCheckInView(go: { nav.go($0) }).environmentObject(store) }
        .sheet(isPresented: $showName) { NameSheet(name: $name) }
        .fullScreenCover(isPresented: $showCloset) { ClosetView().environmentObject(store) }
        .fullScreenCover(isPresented: $showRoom) { DecorateView().environmentObject(store) }
        .fullScreenCover(isPresented: $showGood) { GoodThingView().environmentObject(store) }
        .fullScreenCover(isPresented: $showHello) { FriendHelloView().environmentObject(store) }
        .fullScreenCover(isPresented: $showStreak) { StreakView().environmentObject(store) }
        .fullScreenCover(isPresented: $showJourney) { JourneyView().environmentObject(store) }
        .fullScreenCover(isPresented: $showGoals) { AllGoalsView().environmentObject(store) }
        .fullScreenCover(isPresented: $showInsights) {
            InsightsView(openGoals: { showInsights = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showGoals = true } }).environmentObject(store)
        }
        .fullScreenCover(isPresented: $showWeek) { WeekRecapView(recap: store.weekSoFar, soFar: true) }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingFlowView { showOnboarding = false }
        }
    }

    #if DEBUG
    /// `-debug.play me`: each cue is the next step, to film the page.
    private func film(_ page: ScrollViewProxy) {
        guard FilmCue.name == "me" else { return }
        var n = 0
        FilmCue.wait {
            n += 1
            switch n {
            case 1: withAnimation(.easeInOut(duration: 1.1)) { page.scrollTo("mood", anchor: .bottom) }
            case 2: withAnimation(.easeInOut(duration: 0.9)) { page.scrollTo("top", anchor: .top) }
            case 3:
                showCloset = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    store.wear(.strawHat); showCloset = false
                }
            case 4: name = "Samira"
            default: showInsights = true
            }
        }
    }
    #endif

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
