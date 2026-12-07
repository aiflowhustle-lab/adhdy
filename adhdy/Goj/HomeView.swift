import SwiftUI

/// Home, laid out like the owner's 2026-12-07 reference: a sky scene with Goj, a status card on top
/// (streak, today's count, level bar with paws, gifts), shortcut buttons on the right, and a white
/// "Today" board with milestones and the tiny things. A round + button adds a habit.
struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false
    @State private var showMore = false
    @State private var shortcut: HomeShortcut?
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
    static let chipGrey = Color(hex: 0xE6ECF3)           // track, meta chips, empty check

    private var cal: Calendar { Calendar.current }
    private var isToday: Bool { cal.isDateInToday(day) }
    private var isPast: Bool { day < cal.startOfDay(for: Date()) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topSection
                board
            }
        }
        .coordinateSpace(name: Self.space)
        .background(
            VStack(spacing: 0) {
                GojPageBackground().frame(height: 520)
                Theme.pageBottom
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

    // MARK: Top: brand pill, status card, scene

    private var topSection: some View {
        VStack(spacing: 0) {
            brandPill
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

    private var brandPill: some View {
        HStack(spacing: 6) {
            GlossyIcon(name: "glossy-spark", size: 18)
            Text("Goj")
                .font(Theme.font(18, .black, scales: false))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(Capsule().fill(Color.white.opacity(0.9)).shadow(color: Theme.softShadow, radius: 4, x: 0, y: 2))
        .accessibilityHidden(true)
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
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
                        .fill(Color.white)
                )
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
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.tabTile))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Self.blue, lineWidth: 2)
                        )
                        .overlay(alignment: .topTrailing) {
                            if store.giftsReady > 0 {
                                Circle().fill(Theme.badge).frame(width: 10, height: 10).offset(x: 3, y: -3)
                            }
                        }
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(store.giftsReady > 0 ? "Open your gift" : "Rewards: Goj's closet")
            }
            .padding(8)
            .background(
                UnevenRoundedRectangle(bottomLeadingRadius: 24, bottomTrailingRadius: 24, topTrailingRadius: 24,
                                       style: .continuous)
                    .fill(Color.white)
            )
        }
        .shadow(color: Theme.softShadow, radius: 15, x: 0, y: 10)
    }

    private func levelBar(level: Int, value: Int) -> some View {
        let fraction = CGFloat(value) / CGFloat(store.pawsPerTrip)
        return GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Self.blue.opacity(0.7))
                Capsule().fill(Self.blue)
                    .frame(width: max(44, g.size.width * fraction))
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
                .font(Theme.font(16, .black, scales: false))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
            }
        }
        .frame(height: 44)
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

                shortcutColumn
                    .position(x: w - 44, y: 104)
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

    // MARK: Shortcuts (right side of the scene)

    private var shortcutColumn: some View {
        VStack(spacing: 2) {
            ForEach([HomeShortcut.closet, .mood, .breathe]) { item in
                Button {
                    Haptics.tap()
                    shortcut = item
                } label: {
                    VStack(spacing: 2) {
                        icon(for: item)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(Color.white.opacity(0.92))
                                .shadow(color: Theme.softShadow, radius: 6, x: 0, y: 4))
                        Text(item.title)
                            .font(Theme.font(11, .heavy, scales: false))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    .frame(width: 64)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(item.accessibilityLabel)
                .accessibilityAddTraits(.isButton)
            }
        }
    }

    @ViewBuilder
    private func icon(for item: HomeShortcut) -> some View {
        switch item {
        case .calendar:
            CalendarGlyph()
                .stroke(Theme.ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
        case .closet:
            Image("icon-scarf").resizable().scaledToFit().frame(width: 28, height: 28)
        case .mood:
            GlossyIcon(name: "glossy-heart", size: 26)
        case .breathe:
            GlossyIcon(name: "glossy-wind", size: 26)
        }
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

    private var board: some View {
        let list = rows
        let later = isToday ? store.waitingForLater.count : 0

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    guard !isToday else { return }
                    Haptics.tap()
                    withAnimation(.easeInOut(duration: 0.25)) { day = cal.startOfDay(for: Date()) }
                } label: {
                    HStack(spacing: 8) {
                        Text(dayTitle)
                            .font(Theme.font(26, .black))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        GlossyIcon(name: "glossy-note", size: 24)
                    }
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
                            .stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                            .frame(width: 17, height: 17)
                        Text("Calendar")
                            .font(Theme.font(14, .bold))
                            .foregroundStyle(Theme.ink)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(Theme.rowFill))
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

            if isToday && !store.currentBatch.isEmpty {
                milestones.padding(.top, 12)
            }

            VStack(spacing: 12) {
                if list.isEmpty {
                    emptyState
                } else {
                    ForEach(list) { habit in
                        HomeHabitRow(habit: habit,
                                     done: store.isDone(habit, on: day),
                                     editable: isToday) { tick(habit) }
                    }
                    if later > 0 {
                        Button {
                            Haptics.tap()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showMore.toggle() }
                        } label: {
                            HStack(spacing: 6) {
                                Text(showMore ? "Show less" : "\(later) more later")
                                    .font(Theme.font(13, .bold))
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 11, weight: .heavy))
                                    .rotationEffect(.degrees(showMore ? 180 : 0))
                                    .accessibilityHidden(true)
                            }
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.top, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: list.map(\.id))
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 110)          // room for the + button
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 420, alignment: .top)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)
                .fill(Color.white)
                .shadow(color: Theme.softShadow, radius: 15, x: 0, y: -4)
        )
        .padding(.horizontal, 16)
    }

    /// One step per tiny thing in today's batch (+5 paws each), then "All done".
    private var milestones: some View {
        let batch = store.currentBatch
        let done = batch.filter(\.isDoneToday).count
        return HStack(spacing: 6) {
            ForEach(Array(batch.enumerated()), id: \.element.id) { i, _ in
                milestone(label: "+\(store.pawsPerHabit)", reached: i < done) {
                    GlossyIcon(name: "glossy-paw", size: 18)
                }
            }
            milestone(label: "All done", reached: done == batch.count) {
                GlossyIcon(name: "glossy-star", size: 18)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(done) of \(batch.count) steps reached today")
    }

    private func milestone<I: View>(label: String, reached: Bool, @ViewBuilder icon: () -> I) -> some View {
        VStack(spacing: 4) {
            icon()
                .opacity(reached ? 1 : 0.55)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(Capsule().fill(reached ? Theme.tileButter : Theme.rowFill))
                .overlay(Capsule().strokeBorder(reached ? Color(hex: 0xF2C14E) : Self.chipGrey, lineWidth: 2))
            Text(label)
                .font(Theme.font(11, .bold, scales: false))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: reached)
    }

    @ViewBuilder
    private var emptyState: some View {
        if isPast {
            Text("Nothing was planned. That's fine.")
                .font(Theme.font(15, .semibold))
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, minHeight: 60)
        } else {
            VStack(spacing: 12) {
                Text("What's one tiny thing?")
                    .font(Theme.font(15, .semibold))
                    .foregroundStyle(Theme.muted)
                Button("Add a habit") { showAdd = true }
                    .buttonStyle(PrimaryPill())
            }
            .padding(.vertical, 12)
        }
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
        .padding(.trailing, 28)
        .padding(.bottom, 20)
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

// MARK: - Habit row

/// A task row like the reference: pale rounded row, round tinted icon, title, a small grey
/// chip with the length, and a round check button.
struct HomeHabitRow: View {
    let habit: Habit
    let done: Bool
    let editable: Bool
    let onTick: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var meta: String {
        if done { return "Done" }
        return habit.duration.isEmpty ? habit.time.rawValue : habit.duration
    }

    var body: some View {
        HStack(spacing: 14) {
            if !typeSize.isAccessibilitySize {
                Image(habit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(habit.tile))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(habit.title)
                    .strikethrough(done, color: Theme.doneText)
                    .font(Theme.font(16, .black))
                    .foregroundStyle(done ? Theme.doneText : Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(meta)
                    .font(Theme.font(12, .bold))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, minHeight: 22)
                    .background(Capsule().fill(HomeView.chipGrey))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            checkButton
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Theme.rowFill))
        .accessibilityElement(children: .contain)
    }

    private var checkButton: some View {
        Button {
            onTick()
        } label: {
            Image(systemName: "checkmark")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(done ? Color.white : Theme.muted)
                .frame(width: 50, height: 50)
                .background(Circle().fill(done ? HomeView.blue : HomeView.chipGrey))
                .shadow(color: done ? HomeView.blue.opacity(0.3) : .clear, radius: 8, x: 0, y: 5)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: done)
                .background(GeometryReader { g in
                    Color.clear.preference(key: PawButtonFrames.self,
                                           value: [habit.id: g.frame(in: .named(HomeView.space))])
                })
        }
        .buttonStyle(PressScale())
        .disabled(!editable)
        .accessibilityLabel(editable ? (done ? "Undo \(habit.title)" : "Mark \(habit.title) done")
                                     : "\(habit.title), \(done ? "done" : "not done")")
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
        .frame(height: 200 + 450)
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
