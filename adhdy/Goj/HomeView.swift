import SwiftUI

/// Home: the status card on top (streak, today's count, level bar with paws, gifts), then the
/// owner's "chore chain" (design/chore-wheel/Home.dc.html): today's tiny things as tilted pink cards
/// hanging from each other by white chains on a sky gradient, with the cat peeking up from the
/// tab bar. A round + button adds a habit.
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
                    statusCard
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .zIndex(1)
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            header
                            chain(width: min(340, geo.size.width - 50))
                        }
                        .padding(.bottom, 44)       // room for the sparkles under the last card
                    }
                    // The list ends above the cat and fades out there, so cards never sit behind it.
                    .mask(VStack(spacing: 0) {
                        Color.black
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
        .background(ChainSky().ignoresSafeArea())
        .overlay {
            ConfettiBurst(trigger: confetti)
                .allowsHitTesting(false)
        }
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

            Text(cheer ?? line)
                .font(Theme.font(15, .heavy))
                .foregroundStyle(ChainCard.ink)
                .fixedSize(horizontal: false, vertical: true)
                .id(cheer ?? line)
                .transition(.opacity)
                .accessibilityLabel("Goj says: \(cheer ?? line)")
        }
        .padding(.horizontal, 25)
        .padding(.top, 14)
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
                                  tilt: Self.tilts[i % Self.tilts.count]) { tick(habit) }
                            .zIndex(2)
                        if i < list.count - 1 {
                            ChainLinks().zIndex(1)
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
/// Icon in a white circle, the name in heavy rounded text, and a check circle that fills black.
struct ChainCard: View {
    let habit: Habit
    let done: Bool
    let editable: Bool
    let tilt: Double
    let onTick: () -> Void

    static let pink = Color(hex: 0xFBD8F6)
    static let ink = Color(hex: 0x1A1A1A)
    static let checkFill = Color(hex: 0x1C1C1E)

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(habit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Color.white))
                    .accessibilityHidden(true)
            }
            Text(habit.title)
                .font(Theme.font(18, .heavy))
                .strikethrough(done, color: Self.ink)
                .foregroundStyle(Self.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(.easeInOut(duration: 0.2), value: done)
            checkButton
        }
        .padding(.leading, 18)          // 12 pt padding + the 6 pt border, as in the design
        .padding(.trailing, 22)
        .padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Self.pink))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Color.white, lineWidth: 6))
        .shadow(color: Color.white.opacity(0.85), radius: 14, x: 0, y: 8)
        .rotationEffect(.degrees(tilt))
        .accessibilityElement(children: .contain)
    }

    private var checkButton: some View {
        Button {
            onTick()
        } label: {
            ZStack {
                if done {
                    Circle().fill(Self.checkFill)
                    SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 2.3, lineCap: .round, lineJoin: .round))
                        .frame(width: 16, height: 16)
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                } else {
                    Circle().strokeBorder(Self.ink, lineWidth: 2)
                }
            }
            .frame(width: 30, height: 30)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: done)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .background(GeometryReader { g in
                Color.clear.preference(key: PawButtonFrames.self,
                                       value: [habit.id: g.frame(in: .named(HomeView.space))])
            })
        }
        .buttonStyle(PressScale())
        .disabled(!editable)
        .padding(-5)
        .accessibilityLabel(editable ? (done ? "Mark not done: \(habit.title)" : "Mark done: \(habit.title)")
                                     : "\(habit.title), \(done ? "done" : "not done")")
    }
}

/// Two short white chains (one near each side) joining a card to the next. 54 pt tall, pulled
/// 12 pt into each card so they tuck behind both.
private struct ChainLinks: View {
    var body: some View {
        HStack {
            link
            Spacer(minLength: 0)
            link
        }
        .padding(.horizontal, 56)
        .frame(height: 54)
        .padding(.vertical, -12)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var link: some View {
        ZStack {
            Path { p in
                p.addEllipse(in: CGRect(x: 3.5, y: 0.5, width: 11, height: 17))
                p.addEllipse(in: CGRect(x: 3.5, y: 24.5, width: 11, height: 17))
            }
            .stroke(Color.white, lineWidth: 3.4)
            Path { p in
                p.move(to: CGPoint(x: 9, y: 16)); p.addLine(to: CGPoint(x: 9, y: 26))
                p.move(to: CGPoint(x: 9, y: 40)); p.addLine(to: CGPoint(x: 9, y: 52))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
        }
        .frame(width: 18, height: 54)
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
