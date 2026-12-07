import SwiftUI

/// Home: the status card and Goj's sky scene on top (streak, today's count, level bar with paws,
/// gifts), then the owner's "chore chain" (design/chore-wheel/Home.dc.html): today's tiny things as
/// tilted pink cards hanging from each other by white chains, which swing and jiggle when tapped,
/// with a cat peeking up from the tab bar. A round + button adds a habit.
struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false
    @State private var showMore = false
    @State private var shortcut: HomeShortcut?
    @State private var tabSize: CGSize = CGSize(width: 170, height: 46)
    /// The red dot on the Calendar chip shows until it's opened once.
    @AppStorage("goj.calendarSeen") private var calendarSeen = false

    // Goj and the celebration
    @State private var breathing = false
    @State private var cheering = false
    @State private var bounce = false
    @State private var cheer: String?
    @State private var confetti = 0
    @State private var shownPaws: Int?           // holds the old number until the "+5" lands
    @State private var flyers: [Flyer] = []
    @State private var buttonFrames: [UUID: CGRect] = [:]
    @State private var counterFrame: CGRect = .zero
    @State private var celebrationID = 0
    @State private var showGift = false

    // Swing and jiggle: one start time per card / chain, so a new tap restarts instead of queueing.
    @State private var cardKicks: [UUID: Kick] = [:]
    @State private var chainKicks: [UUID: Kick] = [:]     // keyed by the card above the chain
    @State private var kickCounts: [String: Int] = [:]    // flips the direction on each trigger

    static let space = "home"
    static let blue = Theme.accentBottom                 // the reference's solid blue

    private var cal: Calendar { Calendar.current }
    private var isToday: Bool { cal.isDateInToday(day) }
    private var isPast: Bool { day < cal.startOfDay(for: Date()) }

    var body: some View {
        GeometryReader { geo in
            let catWidth = min(240, geo.size.width * 0.6)
            ZStack(alignment: .bottomLeading) {
                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            topSection
                                .zIndex(1)          // its sky fades out over the top of the chain's sky
                            VStack(spacing: 0) {
                                header
                                chain(width: min(340, geo.size.width - 50))
                            }
                            .padding(.bottom, 44)   // room for the sparkles under the last card
                            .background(alignment: .top) {
                                ChainSky()
                                    .frame(height: max(900, geo.size.height))
                                    .offset(y: -90)
                            }
                        }
                    }
                    // The list ends above the cat and fades out there, so cards never sit behind it.
                    .mask(VStack(spacing: 0) {
                        Color.black.padding(.top, -300)     // the top scrolls up under the status bar
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 28)
                    })
                    Color.clear.frame(height: catWidth * Self.catAspect - Self.catTuck)
                }
                catPeek(width: catWidth)
                    .padding(.leading, 14)          // left of centre: the raised Chores button stays off his face
            }
        }
        .coordinateSpace(name: Self.space)
        .background(
            VStack(spacing: 0) {
                GojPageBackground().frame(height: 520)
                LinearGradient(colors: [Theme.pageBottom, .white], startPoint: .top, endPoint: .bottom)
            }
            .ignoresSafeArea()
        )
        .overlay(alignment: .bottomTrailing) { addButton }
        .overlay { flyerLayer }
        .onPreferenceChange(PawButtonFrames.self) { buttonFrames = $0 }
        .onPreferenceChange(CounterFrame.self) { counterFrame = $0 }
        .sheet(isPresented: $showAdd) { AddHabitView().environmentObject(store) }
        .sheet(item: $shortcut) { item in
            switch item {
            case .calendar:
                DayPickerSheet(day: $day)
                    .presentationDetents([.large])
                    .presentationCornerRadius(34)
            case .closet: ClosetView().environmentObject(store)
            case .mood: MoodCheckInView().environmentObject(store)
            case .breathe: BreatheView()
            }
        }
        .alert("Goj brought you a gift!", isPresented: $showGift) {
            Button("Open") { store.openGifts() }
        } message: {
            Text("You finished a trip. Gifts go in Goj's closet.")
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { breathing = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            day = cal.startOfDay(for: Date())     // midnight: back to the new today
        }
        .onChange(of: store.currentBatch.map(\.id)) { _ in showMore = false }
    }

    // MARK: Top: status card, scene

    private var topSection: some View {
        VStack(spacing: 0) {
            statusCard
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .zIndex(1)
            scene
                .frame(height: 214)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            Text(cheer ?? line)
                .font(Theme.font(15, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .id(cheer ?? line)
                .transition(.opacity)
                .accessibilityLabel("Goj says: \(cheer ?? line)")
                .padding(.bottom, 14)
        }
        .background(alignment: .top) { SkyBackdrop() }
        .overlay {
            ConfettiBurst(trigger: confetti)
                .allowsHitTesting(false)
        }
    }

    /// The tabbed status card: Goj + streak on the left tab, today's count on the right,
    /// then the level bar (paws toward the next trip) and the gift button.
    private var statusCard: some View {
        let batch = store.currentBatch
        let done = batch.filter(\.isDoneToday).count
        let level = store.tripIndex + 1
        let value = shownPaws ?? store.paws
        return VStack(spacing: 0) {
            HStack(alignment: .bottom) {
                HStack(spacing: 8) {
                    Image("GojHead")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 26)
                        .offset(y: 4)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Theme.tabTile))
                        .clipShape(Circle())
                    Text("GOJ")
                        .font(Theme.font(16, .black))
                        .foregroundStyle(Theme.ink)
                    Text(store.streak == 1 ? "1 day" : "\(store.streak) days")
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.leading, 14)
                .padding(.trailing, 16)
                .padding(.top, 10)
                .padding(.bottom, 6)
                .background(GeometryReader { g in
                    Color.clear
                        .onAppear { tabSize = g.size }
                        .onChange(of: g.size) { tabSize = $0 }
                })
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Image("glossy-bell").renderingMode(.template).resizable().scaledToFit()
                        .frame(width: 18, height: 18)
                    Text("\(done) / \(batch.count)")
                        .font(Theme.font(16, .black))
                        .monospacedDigit()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 38)
                .background(Capsule().fill(Self.blue))
                .padding(.bottom, 8)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(done) of \(batch.count) tiny things done today")
            }

            HStack(spacing: 8) {
                levelBar(level: level, value: value)
                Button {
                    Haptics.tap()
                    if store.giftsReady > 0 { showGift = true } else { shortcut = .closet }
                } label: {
                    Image("icon-gift")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .frame(width: 38, height: 31)
                        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.tabTile))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(Self.blue, lineWidth: 2)
                        )
                        .overlay(alignment: .topTrailing) {
                            if store.giftsReady > 0 {
                                Circle().fill(Theme.badge).frame(width: 10, height: 10).offset(x: 3, y: -3)
                            }
                        }
                        .padding(7)                 // 44 pt touch target around the 31 pt tile
                        .contentShape(Rectangle())
                        .padding(-7)
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(store.giftsReady > 0 ? "Open your gift" : "Rewards: Goj's closet")
            }
            .padding(8)
        }
        .background(
            StatusCardShape(tabWidth: tabSize.width, tabHeight: tabSize.height)
                .fill(Color.white)
                .shadow(color: Theme.softShadow, radius: 15, x: 0, y: 10)
        )
    }

    private func levelBar(level: Int, value: Int) -> some View {
        let fraction = CGFloat(value) / CGFloat(store.pawsPerTrip)
        return GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Self.blue.opacity(0.7))
                Capsule().fill(Self.blue)
                    .frame(width: max(31, g.size.width * fraction))
                    .opacity(fraction > 0 ? 1 : 0)
                HStack {
                    Text("Lv.\(level)")
                    Spacer(minLength: 6)
                    HStack(spacing: 4) {
                        Text("\(value) / \(store.pawsPerTrip)")
                            .monospacedDigit()
                            .contentTransition(.numericText(value: Double(value)))
                        Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                            .frame(width: 18, height: 18)
                            .background(GeometryReader { p in
                                Color.clear.preference(key: CounterFrame.self, value: p.frame(in: .named(Self.space)))
                            })
                    }
                }
                .font(Theme.font(14, .black, scales: false))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
            }
        }
        .frame(height: 31)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level). \(store.paws) of \(store.pawsPerTrip) paws to the next trip")
    }

    // MARK: Scene

    private var scene: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let sx = w / 390
            ZStack(alignment: .topLeading) {
                EllipticalGradient(colors: [Color.white.opacity(0.85), Color.white.opacity(0)],
                                   center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
                    .frame(width: w * 1.4, height: 280)
                    .position(x: w / 2, y: 120)

                SkyDrift(width: w, scaleX: sx, animate: !reduceMotion)

                EllipticalGradient(stops: [
                    .init(color: .white, location: 0),
                    .init(color: Color(hex: 0xF1F9FF), location: 0.55),
                    .init(color: Color(hex: 0xF1F9FF).opacity(0), location: 0.72),
                ], center: .init(x: 0.5, y: 0.4))
                    .frame(width: w - 60, height: 64)
                    .position(x: w / 2, y: 192)

                Image("HomePlant")
                    .resizable()
                    .frame(width: 70, height: 96)
                    .position(x: 30 * sx + 35, y: 138)
                    .accessibilityHidden(true)

                gojImage
                    .frame(width: 175, height: 185)
                    .position(x: w / 2, y: 8 + 92)
            }
        }
    }

    private var gojImage: some View {
        Image(cheering ? "GojHomeCheer" : "GojHomeIdle")
            .resizable()
            .scaledToFit()
            .shadow(color: Theme.accentBottom.opacity(0.18), radius: 10, x: 0, y: 8)
            .scaleEffect(x: 1, y: breathing && !cheering ? 1.02 : 1, anchor: .bottom)
            .offset(y: bounce ? -18 : 0)
            .accessibilityLabel(cheering ? "Goj cheering" : "Goj, chilling in the clouds")
    }

    // MARK: The cat

    /// cat_peek.png is 700 x 407.
    static let catAspect: CGFloat = 407.0 / 700.0
    /// How far the cat's cut-off bottom edge tucks behind the tab bar (8 pt gap + 14 pt hidden).
    static let catTuck: CGFloat = 22

    private func catPeek(width: CGFloat) -> some View {
        Image("CatPeek")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .scaleEffect(x: 1, y: breathing && !cheering ? 1.015 : 1, anchor: .bottom)
            .offset(y: Self.catTuck + (bounce ? -16 : 0))
            .allowsHitTesting(false)
            .accessibilityLabel(cheering ? "Goj cheering" : "Goj peeking up")
    }

    // MARK: Goj's line

    private var line: String {
        if isToday { return store.idleLine }
        let list = store.habits(on: day)
        if isPast {
            if store.status(of: day) == .rest { return "Rest day. That still counts." }
            if list.contains(where: { store.isDone($0, on: day) }) { return "Look at that day. You showed up." }
            return "That day's done. No need to fix it."
        }
        return list.isEmpty ? "Nothing planned. Nice and open." : "Here's what's planned. No rush."
    }

    // MARK: The Today board

    private var dayTitle: String {
        if cal.isDateInToday(day) { return "Today" }
        if cal.isDateInYesterday(day) { return "Yesterday" }
        if cal.isDateInTomorrow(day) { return "Tomorrow" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f.string(from: day)
    }

    private var rows: [Habit] {
        if isToday { return store.currentBatch + (showMore ? store.waitingForLater : []) }
        return store.habits(on: day)
    }

    // MARK: Title

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Button {
                    guard !isToday else { return }
                    Haptics.tap()
                    withAnimation(.easeInOut(duration: 0.25)) { day = cal.startOfDay(for: Date()) }
                } label: {
                    Text(dayTitle)
                        .font(Theme.font(40, .black))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .shadow(color: Self.blue.opacity(0.3), radius: 8, x: 0, y: 3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isToday ? "Today" : "\(dayTitle). Back to today")
                .accessibilityAddTraits(.isHeader)

                Spacer(minLength: 8)

                Button {
                    Haptics.tap()
                    calendarSeen = true
                    shortcut = .calendar
                } label: {
                    HStack(spacing: 6) {
                        CalendarGlyph()
                            .stroke(ChainCard.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                            .frame(width: 17, height: 17)
                        Text("Calendar")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(ChainCard.ink)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(Color.white.opacity(0.9)))
                    .overlay(alignment: .topTrailing) {
                        if !calendarSeen {
                            Circle().fill(Theme.badge).frame(width: 8, height: 8).offset(x: -2, y: 1)
                        }
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("Calendar. Pick a day")
            }

        }
        .padding(.horizontal, 25)
        .padding(.top, 18)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: The chore chain

    /// The tilt pattern from the design: -2°, 1.5°, -1.5°, 2°, then repeat.
    static let tilts: [Double] = [-2, 1.5, -1.5, 2]

    private func chain(width: CGFloat) -> some View {
        let list = rows
        let later = isToday ? store.waitingForLater.count : 0

        return VStack(spacing: 0) {
            if list.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { i, habit in
                        ChainCard(habit: habit,
                                  done: store.isDone(habit, on: day),
                                  editable: isToday,
                                  tilt: Self.tilts[i % Self.tilts.count],
                                  kick: cardKicks[habit.id]) {
                            kick(card: habit.id)
                            if i > 0 { kick(chain: list[i - 1].id) }
                            if i < list.count - 1 { kick(chain: habit.id) }
                            if isToday { tick(habit) } else { Haptics.tap() }
                        }
                        .zIndex(2)
                        if i < list.count - 1 {
                            ChainLinks(kick: chainKicks[habit.id],
                                       label: "Shake the chain under \(habit.title)") {
                                Haptics.tap()
                                kick(chain: habit.id)
                                kick(card: habit.id)
                                kick(card: list[i + 1].id)
                            }
                            .zIndex(1)
                        }
                    }
                }
                .overlay(alignment: .topLeading) {
                    ChainSparkle(size: 26).offset(x: -10, y: -14)
                }
                .overlay(alignment: .bottomTrailing) {
                    ZStack(alignment: .bottomTrailing) {
                        ChainSparkle(size: 34).offset(x: 8, y: 30)
                        ChainSparkle(size: 18).offset(x: -30, y: 36)
                    }
                }
            }

            if later > 0 {
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showMore.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Text(showMore ? "Show less" : "\(later) more later")
                            .font(Theme.font(14, .heavy))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .heavy))
                            .rotationEffect(.degrees(showMore ? 180 : 0))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(ChainCard.ink)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 40)
                    .background(Capsule().fill(Color.white))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .padding(.top, 36)
            }
        }
        .frame(width: width)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: list.map(\.id))
    }

    private func kick(card id: UUID) {
        guard !reduceMotion else { return }
        let k = nextKick("card-\(id)")
        cardKicks[id] = k
        DispatchQueue.main.asyncAfter(deadline: .now() + ChainMotion.swingDuration + 0.05) {
            if cardKicks[id] == k { cardKicks[id] = nil }
        }
    }

    private func kick(chain id: UUID) {
        guard !reduceMotion else { return }
        let k = nextKick("chain-\(id)")
        chainKicks[id] = k
        DispatchQueue.main.asyncAfter(deadline: .now() + ChainMotion.jiggleDuration + 0.05) {
            if chainKicks[id] == k { chainKicks[id] = nil }
        }
    }

    private func nextKick(_ key: String) -> Kick {
        let n = (kickCounts[key] ?? 0) + 1
        kickCounts[key] = n
        return Kick(start: Date(), sign: n % 2 == 1 ? 1 : -1)
    }

    @ViewBuilder
    private var emptyState: some View {
        Group {
            if isPast {
                Text("Nothing was planned. That's fine.")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(ChainCard.ink)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                VStack(spacing: 12) {
                    Text("What's one tiny thing?")
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(ChainCard.ink)
                    Button("Add a habit") { showAdd = true }
                        .buttonStyle(PrimaryPill())
                }
                .padding(.vertical, 12)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(ChainCard.pink))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Color.white, lineWidth: 6))
        .shadow(color: Color.white.opacity(0.85), radius: 14, x: 0, y: 8)
    }

    private var addButton: some View {
        Button {
            Haptics.tap()
            showAdd = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(Circle().fill(Self.blue))
                .shadow(color: Self.blue.opacity(0.35), radius: 12, x: 0, y: 8)
        }
        .buttonStyle(PressScale())
        .padding(.trailing, 20)
        .padding(.bottom, 14)           // bottom right, clear of the cat and the raised Chores button
        .accessibilityLabel("Add a habit")
    }

    // MARK: Ticking + celebration

    private func tick(_ habit: Habit) {
        let wasDone = habit.isDoneToday
        let before = store.paws
        var finishedTrip = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            finishedTrip = store.toggle(habit)
        }
        if wasDone {
            Haptics.tap()        // un-ticked: no party
            return
        }
        celebrate(from: habit.id, pawsBefore: before, bigger: finishedTrip)
    }

    private func celebrate(from id: UUID, pawsBefore: Int, bigger: Bool) {
        celebrationID += 1
        let cid = celebrationID

        Haptics.success()
        Chime.shared.play()
        confetti += 1
        withAnimation(.easeInOut(duration: 0.25)) {
            cheer = bigger ? "Trip done. Gift's waiting. So cool." : store.cheerLine()
        }
        cheering = true
        if !reduceMotion {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { bounce = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) { bounce = false }
            }
        }

        // "+5" floats from the check button up to the level bar, then the number counts up.
        let flight = reduceMotion ? 0.0 : 0.8
        shownPaws = pawsBefore
        if let from = buttonFrames[id], counterFrame != .zero {
            let f = Flyer(from: CGPoint(x: from.midX, y: from.midY),
                          to: CGPoint(x: counterFrame.midX, y: counterFrame.midY))
            flyers.append(f)
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: max(flight, 0.01))) {
                    if let i = flyers.firstIndex(where: { $0.id == f.id }) { flyers[i].landed = true }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.05) {
                flyers.removeAll { $0.id == f.id }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.05) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { cheering = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            guard cid == celebrationID else { return }
            withAnimation(.easeInOut) { cheer = nil }
            if bigger { showGift = true }
        }
    }

    private var flyerLayer: some View {
        ZStack {
            ForEach(flyers) { f in
                HStack(spacing: 3) {
                    GlossyIcon(name: "glossy-paw", size: 16)
                    Text("+\(store.pawsPerHabit)").font(Theme.font(17, .heavy, scales: false))
                }
                .foregroundStyle(Theme.link)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Capsule().fill(Color.white).shadow(color: Theme.accentBottom.opacity(0.2), radius: 8, x: 0, y: 4))
                .scaleEffect(f.landed ? 0.7 : 1.1)
                .position(f.landed ? f.to : f.from)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    struct Flyer: Identifiable {
        let id = UUID()
        var from: CGPoint
        var to: CGPoint
        var landed = false
    }
}

// MARK: - Shortcuts

enum HomeShortcut: String, CaseIterable, Identifiable {
    case calendar, closet, mood, breathe
    var id: String { rawValue }

    var title: String {
        switch self {
        case .calendar: return "Calendar"
        case .closet: return "Closet"
        case .mood: return "Mood"
        case .breathe: return "Breathe"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .calendar: return "Pick a day"
        case .closet: return "Goj's closet"
        case .mood: return "Mood check-in"
        case .breathe: return "Breathe with Goj"
        }
    }
}

// MARK: - Chore chain pieces

/// One tiny thing as a card in the chain: pink, thick white border, soft white glow, a slight tilt.
/// The whole card is the button. Icon in a white circle, the name in heavy rounded text, and a
/// check circle that fills black (the check pops in). Each tap swings the card from just above it.
struct ChainCard: View {
    let habit: Habit
    let done: Bool
    let editable: Bool
    let tilt: Double
    let kick: Kick?
    let onTap: () -> Void

    static let pink = Color(hex: 0xFBD8F6)
    static let ink = Color(hex: 0x1A1A1A)
    static let checkFill = Color(hex: 0x1C1C1E)

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popStart: Date?

    var body: some View {
        Button(action: onTap) { face }
            .buttonStyle(CardPress(animate: !reduceMotion))
            .modifier(KickRotation(kick: kick, keys: ChainMotion.swing,
                                   duration: ChainMotion.swingDuration, pivotY: -24))
            .accessibilityLabel(editable ? (done ? "Mark not done: \(habit.title)" : "Mark done: \(habit.title)")
                                         : "\(habit.title), \(done ? "done" : "not done")")
            .onChange(of: done) { now in
                guard now, !reduceMotion else { return }
                let start = Date()
                popStart = start
                DispatchQueue.main.asyncAfter(deadline: .now() + ChainMotion.popDuration + 0.05) {
                    if popStart == start { popStart = nil }
                }
            }
    }

    private var face: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(habit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Color.white))
            }
            Text(habit.title)
                .font(Theme.font(18, .heavy))
                .strikethrough(done, color: Self.ink)
                .foregroundStyle(Self.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            check
        }
        .padding(.leading, 18)          // 12 pt padding + the 6 pt border, as in the design
        .padding(.trailing, 22)
        .padding(.vertical, 18)
        .frame(minHeight: 44)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Self.pink))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Color.white, lineWidth: 6))
        .shadow(color: Color.white.opacity(0.85), radius: 14, x: 0, y: 8)
        .rotationEffect(.degrees(tilt))
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var check: some View {
        TimelineView(.animation(paused: popStart == nil)) { tl in
            ZStack {
                if done {
                    Circle().fill(Self.checkFill)
                    SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 2.3, lineCap: .round, lineJoin: .round))
                        .frame(width: 16, height: 16)
                } else {
                    Circle().strokeBorder(Self.ink, lineWidth: 2)
                }
            }
            .frame(width: 30, height: 30)
            .scaleEffect(popScale(at: tl.date))
        }
        .frame(width: 34, height: 34)
        .background(GeometryReader { g in
            Color.clear.preference(key: PawButtonFrames.self,
                                   value: [habit.id: g.frame(in: .named(HomeView.space))])
        })
    }

    private func popScale(at date: Date) -> CGFloat {
        guard let start = popStart else { return 1 }
        let t = date.timeIntervalSince(start) / ChainMotion.popDuration
        return CGFloat(ChainMotion.value(t, ChainMotion.pop))
    }
}

/// The card shrinks to 95% while pressed and springs back on release (no scaling with Reduce Motion).
private struct CardPress: ButtonStyle {
    var animate: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(animate && configuration.isPressed ? 0.95 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.12)
                                               : .spring(response: 0.3, dampingFraction: 0.55),
                       value: configuration.isPressed)
    }
}

/// Two white chains (one near each side) joining a card to the next, pinned at the top.
/// The gap between the cards is a button that shakes them. 64 pt tall and tucked 10 pt behind
/// each card, so the part you can tap is 44 pt.
private struct ChainLinks: View {
    let kick: Kick?
    let label: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                link(sign: 1)
                Spacer(minLength: 0)
                link(sign: -1)          // the right chain swings the other way
            }
            .padding(.horizontal, 56)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, -10)
        .accessibilityLabel(label)
    }

    private func link(sign: Double) -> some View {
        ZStack {
            Path { p in
                p.addEllipse(in: CGRect(x: 3.5, y: 0.5, width: 11, height: 17))
                p.addEllipse(in: CGRect(x: 3.5, y: 24.5, width: 11, height: 17))
            }
            .stroke(Color.white, lineWidth: 3.4)
            Path { p in
                p.move(to: CGPoint(x: 9, y: 16)); p.addLine(to: CGPoint(x: 9, y: 26))
                p.move(to: CGPoint(x: 9, y: 40)); p.addLine(to: CGPoint(x: 9, y: 62))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
        }
        .frame(width: 18, height: 64)
        .modifier(KickRotation(kick: kick.map { Kick(start: $0.start, sign: $0.sign * sign) },
                               keys: ChainMotion.jiggle, duration: ChainMotion.jiggleDuration, pivotY: 0))
    }
}

/// One swing or jiggle: when it started and which way it goes first.
struct Kick: Equatable {
    let start: Date
    let sign: Double
}

/// The chore chain's keyframes, from the design's CSS.
enum ChainMotion {
    static let swing: [(Double, Double)] = [(0, 0), (0.2, 4), (0.45, -3), (0.7, 1.5), (1, 0)]
    static let swingDuration = 0.8
    static let jiggle: [(Double, Double)] = [(0, 0), (0.15, 10), (0.35, -8), (0.55, 5), (0.75, -2), (1, 0)]
    static let jiggleDuration = 0.9
    static let pop: [(Double, Double)] = [(0, 0.4), (0.6, 1.25), (1, 1)]
    static let popDuration = 0.35

    /// The value at progress t (0...1), eased out between keyframes like CSS keyframes with ease-out.
    static func value(_ t: Double, _ keys: [(Double, Double)]) -> Double {
        guard t > 0 else { return keys[0].1 }
        guard t < 1 else { return keys[keys.count - 1].1 }
        for i in 1..<keys.count where t <= keys[i].0 {
            let a = keys[i - 1], b = keys[i]
            let u = (t - a.0) / (b.0 - a.0)
            let eased = 1 - (1 - u) * (1 - u)
            return a.1 + (b.1 - a.1) * eased
        }
        return keys[keys.count - 1].1
    }
}

/// Rotates a view through a keyframed kick, frame by frame, around (centre x, pivotY).
private struct KickRotation: ViewModifier {
    let kick: Kick?
    let keys: [(Double, Double)]
    let duration: Double
    let pivotY: CGFloat

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: kick == nil)) { tl in
            content.modifier(PivotRotation(degrees: angle(at: tl.date), pivotY: pivotY))
        }
    }

    private func angle(at date: Date) -> Double {
        guard let k = kick else { return 0 }
        let t = date.timeIntervalSince(k.start) / duration
        guard t > 0, t < 1 else { return 0 }
        return ChainMotion.value(t, keys) * k.sign
    }
}

/// Rotation around a point at the horizontal centre and `pivotY` from the top (negative = above).
private struct PivotRotation: GeometryEffect {
    var degrees: Double
    var pivotY: CGFloat

    var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let px = size.width / 2
        let t = CGAffineTransform(translationX: px, y: pivotY)
            .rotated(by: CGFloat(degrees * .pi / 180))
            .translatedBy(x: -px, y: -pivotY)
        return ProjectionTransform(t)
    }
}

/// The design's white four-point sparkle.
private struct ChainSparkle: View {
    var size: CGFloat
    var body: some View {
        SVGShape(d: "M12 1c.7 6 2 8.6 11 11-9 2.4-10.3 5-11 11-.7-6-2-8.6-11-11 9-2.4 10.3-5 11-11z",
                 viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .fill(Color.white)
            .frame(width: size, height: size)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The chore chain's sky: #4aa8f0 → #74bff5 → #a9d9fa → #d6effd → white, with two faint white
/// light beams in the top half.
private struct ChainSky: View {
    var body: some View {
        GeometryReader { g in
            let sx = g.size.width / 390
            ZStack(alignment: .topLeading) {
                LinearGradient(stops: [
                    .init(color: Color(hex: 0x4AA8F0), location: 0),
                    .init(color: Color(hex: 0x74BFF5), location: 0.22),
                    .init(color: Color(hex: 0xA9D9FA), location: 0.42),
                    .init(color: Color(hex: 0xD6EFFD), location: 0.62),
                    .init(color: .white, location: 0.80),
                ], startPoint: .top, endPoint: .bottom)
                Path { p in
                    // Beams from the design (390 x 520 box, 80 pt from the top), stretched to the width.
                    p.addLines([CGPoint(x: 0, y: 80), CGPoint(x: 150 * sx, y: 160),
                                CGPoint(x: 60 * sx, y: 520), CGPoint(x: 0, y: 520)])
                    p.closeSubpath()
                    p.addLines([CGPoint(x: 390 * sx, y: 0), CGPoint(x: 390 * sx, y: 160),
                                CGPoint(x: 300 * sx, y: 520), CGPoint(x: 230 * sx, y: 520)])
                    p.closeSubpath()
                }
                .offsetBy(dx: 0, dy: 80)
                .fill(Color.white.opacity(0.22))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Scene pieces

/// The sky behind the top of Home. Runs up under the status bar and fades into the page at the bottom.
private struct SkyBackdrop: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: [
                .init(color: Color(hex: 0xBCE5FF), location: 0),
                .init(color: Color(hex: 0xBCE5FF), location: 0.3),
                .init(color: Color(hex: 0xD6F0FF), location: 0.6),
                .init(color: Color(hex: 0xEAF6FD), location: 1),
            ], startPoint: .top, endPoint: .bottom)
            GeometryReader { g in
                RadialGradient(colors: [Color(hex: 0x8FD6FF).opacity(0.45), Color(hex: 0x8FD6FF).opacity(0)],
                               center: .init(x: 0.2, y: 0.5), startRadius: 0, endRadius: 180)
                    .frame(width: g.size.width, height: 380)
                    .offset(y: 200 + 94 - 190)
            }
        }
        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.88),
                                     .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .frame(height: 200 + 400)
        .offset(y: -200)
        .accessibilityHidden(true)
    }
}

/// Clouds, 4-point sparkles and small dots, drifting slowly (still with Reduce Motion).
private struct SkyDrift: View {
    var width: CGFloat
    var scaleX: CGFloat
    var animate: Bool

    // x, y (scene points, mockup layout), width, opacity
    private let clouds: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (-20, 46, 70, 0.8), (48, 78, 150, 0.85), (220, 28, 110, 0.8),
        (262, 66, 130, 0.75), (300, 102, 90, 0.7), (120, 110, 70, 0.6),
    ]
    // x, y (top-left), size, opacity, paler blue
    private let sparkles: [(CGFloat, CGFloat, CGFloat, Double, Bool)] = [
        (78, 10, 24, 0.9, false), (276, -8, 22, 0.8, false), (330, 132, 14, 0.7, false), (40, 162, 12, 0.6, true),
    ]
    // x, y (top-left), radius, opacity
    private let dots: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (130, -8, 4, 0.9), (240, -28, 3.5, 0.8), (360, 2, 3, 0.7), (18, 102, 3, 0.7), (290, 50, 4, 0.8),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animate)) { tl in
            let t = animate ? tl.date.timeIntervalSinceReferenceDate : 0
            ZStack(alignment: .topLeading) {
                ForEach(clouds.indices, id: \.self) { i in
                    let c = clouds[i]
                    Capsule()
                        .fill(Color.white.opacity(0.75 * c.3))
                        .frame(width: c.2 * scaleX, height: 30)
                        .blur(radius: 1.5)
                        .position(x: (c.0 + c.2 / 2) * scaleX + CGFloat(sin(t / 7 + Double(i))) * 6, y: c.1 + 15)
                }
                ForEach(sparkles.indices, id: \.self) { i in
                    let s = sparkles[i]
                    Sparkle()
                        .fill(Color(hex: s.4 ? 0xB9E2FF : 0x9FD2FF))
                        .frame(width: s.2, height: s.2)
                        .opacity(s.3 * (0.75 + 0.25 * sin(t * 1.3 + Double(i) * 2)))
                        .position(x: (s.0 + s.2 / 2) * scaleX,
                                  y: s.1 + s.2 / 2 + CGFloat(sin(t / 1.8 + Double(i) * 1.7)) * 4)
                }
                ForEach(dots.indices, id: \.self) { i in
                    let d = dots[i]
                    Circle()
                        .fill(Color.white.opacity(d.3))
                        .frame(width: d.2 * 2, height: d.2 * 2)
                        .position(x: (d.0 + d.2) * scaleX, y: d.1 + d.2 + CGFloat(sin(t / 2.3 + Double(i) * 1.1)) * 3)
                }
            }
            .frame(width: width, alignment: .topLeading)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A soft 4-point star.
struct Sparkle: Shape {
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height) / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var path = Path()
        path.move(to: p(12, 0))
        path.addCurve(to: p(24, 12), control1: p(13, 8), control2: p(16, 11))
        path.addCurve(to: p(12, 24), control1: p(16, 13), control2: p(13, 16))
        path.addCurve(to: p(0, 12), control1: p(11, 16), control2: p(8, 13))
        path.addCurve(to: p(12, 0), control1: p(8, 11), control2: p(11, 8))
        path.closeSubpath()
        return path
    }
}

/// The calendar outline from the mockup (rounded box, header line, two rings).
private struct CalendarGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 24
        var path = Path()
        path.addRoundedRect(in: CGRect(x: r.minX + 3.5 * s, y: r.minY + 5 * s, width: 17 * s, height: 15.5 * s),
                            cornerSize: CGSize(width: 4 * s, height: 4 * s))
        path.move(to: CGPoint(x: r.minX + 3.5 * s, y: r.minY + 10 * s))
        path.addLine(to: CGPoint(x: r.minX + 20.5 * s, y: r.minY + 10 * s))
        for x in [8.0, 16.0] as [CGFloat] {
            path.move(to: CGPoint(x: r.minX + x * s, y: r.minY + 3 * s))
            path.addLine(to: CGPoint(x: r.minX + x * s, y: r.minY + 7 * s))
        }
        return path
    }
}

// MARK: - Frames for the "+5" flight

private struct PawButtonFrames: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct CounterFrame: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let n = nextValue()
        if n != .zero { value = n }
    }
}

// MARK: - Calendar sheet

/// A simple month picker. Picking a day takes Home there.
struct DayPickerSheet: View {
    @Binding var day: Date
    @Environment(\.dismiss) private var dismiss
    @State private var pick: Date

    init(day: Binding<Date>) {
        _day = day
        _pick = State(initialValue: day.wrappedValue)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Pick a day")
                        .font(Theme.font(26, .heavy))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    CloseButton { dismiss() }
                }
                DatePicker("Day", selection: $pick, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(Theme.link)
                    .padding(12)
                    .rowFill()
                HStack(spacing: 12) {
                    Button("Today") {
                        day = Calendar.current.startOfDay(for: Date())
                        dismiss()
                    }
                    .buttonStyle(SecondaryPill())
                    Button("Go to day") {
                        day = Calendar.current.startOfDay(for: pick)
                        dismiss()
                    }
                    .buttonStyle(PrimaryPill())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 30)
        }
        .background(Color.white.ignoresSafeArea())
    }
}


/// The status card's outline: a tab on the top left that flows into the wider bar below
/// through a soft concave curve, like one piece of paper.
struct StatusCardShape: Shape {
    var tabWidth: CGFloat
    var tabHeight: CGFloat
    var radius: CGFloat = 24
    var fillet: CGFloat = 18

    func path(in rect: CGRect) -> Path {
        let r = radius
        let t = max(tabHeight, r + fillet)
        let tw = min(max(tabWidth, 2 * r), rect.width - 2 * r - fillet)
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r))
        p.addQuadCurve(to: CGPoint(x: r, y: 0), control: .zero)
        p.addLine(to: CGPoint(x: tw - r, y: 0))
        p.addQuadCurve(to: CGPoint(x: tw, y: r), control: CGPoint(x: tw, y: 0))
        p.addLine(to: CGPoint(x: tw, y: t - fillet))
        p.addQuadCurve(to: CGPoint(x: tw + fillet, y: t), control: CGPoint(x: tw, y: t))
        p.addLine(to: CGPoint(x: w - r, y: t))
        p.addQuadCurve(to: CGPoint(x: w, y: t + r), control: CGPoint(x: w, y: t))
        p.addLine(to: CGPoint(x: w, y: h - r))
        p.addQuadCurve(to: CGPoint(x: w - r, y: h), control: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: r, y: h))
        p.addQuadCurve(to: CGPoint(x: 0, y: h - r), control: CGPoint(x: 0, y: h))
        p.closeSubpath()
        return p
    }
}
