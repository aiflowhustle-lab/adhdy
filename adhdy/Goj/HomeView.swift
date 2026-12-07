import SwiftUI

/// Home: a calm day view. "◀ Today ▶", Add habit and the calendar, Goj in a sky scene with the paws counter,
/// his line, and the 3 tiny things. Past days are read-only; future days show what's planned.
struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false
    @State private var showMore = false
    @State private var shortcut: HomeShortcut?
    /// The red dot on the calendar button shows until it's opened once.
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
    private static let divider = Color(hex: 0xEEF2F6)

    private var cal: Calendar { Calendar.current }
    private var isToday: Bool { cal.isDateInToday(day) }
    private var isPast: Bool { day < cal.startOfDay(for: Date()) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topSection
                tasksCard
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
            }
            .padding(.bottom, 24)
        }
        .coordinateSpace(name: Self.space)
        .background(GojPageBackground())
        .overlay { flyerLayer }
        .onPreferenceChange(PawButtonFrames.self) { buttonFrames = $0 }
        .onPreferenceChange(CounterFrame.self) { counterFrame = $0 }
        .sheet(isPresented: $showAdd) { AddHabitView().environmentObject(store) }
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

    // MARK: Top: day switcher, actions, scene, Goj's line

    private var topSection: some View {
        VStack(spacing: 0) {
            dayHeader
                .padding(.leading, 20)
                .padding(.trailing, 84)
                .padding(.top, 6)
                .zIndex(1)
            actionsRow
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .zIndex(1)
            scene
                .frame(height: 278)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            Text(cheer ?? line)
                .font(Theme.font(15, .bold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .id(cheer ?? line)
                .transition(.opacity)
                .accessibilityLabel("Goj says: \(cheer ?? line)")
        }
        .background(alignment: .top) { SkyBackdrop() }
        .overlay {
            ConfettiBurst(trigger: confetti)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topTrailing) {
            shortcutColumn
                .padding(.trailing, 12)
                .padding(.top, 2)
        }
    }

    private var dayTitle: String {
        if cal.isDateInToday(day) { return "Today" }
        if cal.isDateInYesterday(day) { return "Yesterday" }
        if cal.isDateInTomorrow(day) { return "Tomorrow" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f.string(from: day)
    }

    private var dayHeader: some View {
        HStack(spacing: 14) {
            DayArrow(left: true, color: Theme.ink) { move(-1) }
                .accessibilityLabel("Previous day")
            Text(dayTitle)
                .font(Theme.font(44, .heavy))
                .tracking(-1)
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityAddTraits(.isHeader)
            DayArrow(left: false, color: isPast ? Theme.ink : Color(hex: 0x9FB3C8)) { move(1) }
                .accessibilityLabel("Next day")
            Spacer(minLength: 0)
        }
    }

    private func move(_ by: Int) {
        Haptics.tap()
        guard let next = cal.date(byAdding: .day, value: by, to: day) else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            day = next
            showMore = false
            cheer = nil
        }
    }

    private var actionsRow: some View {
        HStack(spacing: 10) {
            Button {
                Haptics.tap()
                showAdd = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Theme.accent))
                        .accessibilityHidden(true)
                    Text("Add habit")
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                }
                .padding(.leading, 12)
                .padding(.trailing, 16)
                .frame(minHeight: 44)
                .glassPill()
            }
            .buttonStyle(PressScale())
            Spacer(minLength: 84)
        }
    }

    // MARK: Shortcuts (top right)

    /// Round glass buttons with small labels down the top-right corner: the extras that aren't tabs.
    private var shortcutColumn: some View {
        VStack(spacing: 2) {
            ForEach(HomeShortcut.allCases) { item in
                Button {
                    Haptics.tap()
                    if item == .calendar { calendarSeen = true }
                    shortcut = item
                } label: {
                    VStack(spacing: 2) {
                        icon(for: item)
                            .frame(width: 46, height: 46)
                            .glass(Circle())
                            .overlay(alignment: .topTrailing) {
                                if item == .calendar && !calendarSeen {
                                    Circle().fill(Theme.badge).frame(width: 9, height: 9).offset(x: -4, y: 4)
                                }
                            }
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

    // MARK: Scene

    private var scene: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let sx = w / 390
            ZStack(alignment: .topLeading) {
                // soft glow where Goj stands
                EllipticalGradient(colors: [Color.white.opacity(0.85), Color.white.opacity(0)],
                                   center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
                    .frame(width: w * 1.4, height: 300)
                    .position(x: w / 2, y: 123)

                SkyDrift(width: w, scaleX: sx, animate: !reduceMotion)

                // the glowing cloud floor
                EllipticalGradient(stops: [
                    .init(color: .white, location: 0),
                    .init(color: Color(hex: 0xF1F9FF), location: 0.55),
                    .init(color: Color(hex: 0xF1F9FF).opacity(0), location: 0.72),
                ], center: .init(x: 0.5, y: 0.4))
                    .frame(width: w - 60, height: 70)
                    .position(x: w / 2, y: 204 + 35)

                Image("HomePlant")
                    .resizable()
                    .frame(width: 70, height: 96)
                    .position(x: 36 * sx + 35, y: 138 + 48)
                    .accessibilityHidden(true)

                gojImage
                    .frame(width: 150, height: 159)
                    .position(x: w / 2, y: 76 + 79.5)

                pawsCounter
                    .position(x: w - 22 * sx - 50, y: 182 + 25)
            }
        }
    }

    private var gojImage: some View {
        Image(cheering ? "GojHomeCheer" : "GojHomeIdle")
            .resizable()
            .scaledToFit()
            .scaleEffect(x: 1, y: breathing && !cheering ? 1.02 : 1, anchor: .bottom)
            .offset(y: bounce ? -18 : 0)
            .accessibilityLabel(cheering ? "Goj cheering" : "Goj, chilling in the clouds")
    }

    private var pawsCounter: some View {
        let value = shownPaws ?? store.paws
        return HStack(spacing: 4) {
            GlossyIcon(name: "glossy-paw", size: 28)
                .frame(width: 50, height: 50)
                .background(
                    Circle().fill(Color.white.opacity(0.8))
                        .shadow(color: Theme.accentBottom.opacity(0.15), radius: 7, x: 0, y: 6)
                )
                .background(GeometryReader { g in
                    Color.clear.preference(key: CounterFrame.self, value: g.frame(in: .named(Self.space)))
                })
            Text("\(value)")
                .font(Theme.font(28, .heavy, scales: false))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
        }
        .fixedSize()
        .frame(width: 100, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(store.paws) paws")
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

    // MARK: Tasks card

    private var rows: [Habit] {
        if isToday { return store.currentBatch + (showMore ? store.waitingForLater : []) }
        return store.habits(on: day)
    }

    private var tasksCard: some View {
        let list = rows
        let shown = isToday ? store.currentBatch : list
        let done = shown.filter { store.isDone($0, on: day) }.count
        let nextID = isToday ? store.currentBatch.first(where: { !$0.isDoneToday })?.id : nil
        let later = isToday ? store.waitingForLater.count : 0

        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                GlossyIcon(name: "glossy-paw", size: 22)
                Text(cardTitle(count: shown.count))
                    .font(Theme.font(16, .bold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if !shown.isEmpty {
                    Text("\(done) of \(shown.count)")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.bottom, 4)

            if list.isEmpty {
                emptyState
            } else {
                ForEach(Array(list.enumerated()), id: \.element.id) { i, habit in
                    if i > 0 { Self.divider.frame(height: 1) }
                    HomeHabitRow(habit: habit,
                                 done: store.isDone(habit, on: day),
                                 isNext: habit.id == nextID,
                                 editable: isToday) { tick(habit) }
                }
                if later > 0 {
                    Self.divider.frame(height: 1)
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
        .padding(EdgeInsets(top: 16, leading: 16, bottom: 8, trailing: 16))
        .card()
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: list.map(\.id))
    }

    private func cardTitle(count: Int) -> String {
        if count == 0 { return isPast ? "Nothing that day" : "Tiny things" }
        return "\(count) tiny \(count == 1 ? "thing" : "things")"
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

        // "+5" floats from the paw button up to the counter, then the number counts up.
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

/// One row of the tiny-things card: pastel icon tile, title and caption, and the round paw button.
struct HomeHabitRow: View {
    let habit: Habit
    let done: Bool
    let isNext: Bool
    let editable: Bool
    let onTick: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var caption: String {
        if done { return "Done" }
        let length = habit.duration.isEmpty ? habit.time.rawValue : habit.duration
        return isNext ? (habit.duration.isEmpty ? "Up next" : "Up next · \(habit.duration)") : length
    }

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(habit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
                    .frame(width: 48, height: 48)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(habit.tile))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.title)
                    .strikethrough(done, color: Theme.doneText)
                    .font(Theme.font(16, .bold))
                    .foregroundStyle(done ? Theme.doneText : Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(caption)
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(isNext ? Theme.link : Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            pawButton
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .contain)
    }

    private var pawButton: some View {
        Button {
            onTick()
        } label: {
            ZStack {
                if done || isNext {
                    Circle().fill(Theme.accent)
                        .shadow(color: Theme.accentBottom.opacity(0.28), radius: 8, x: 0, y: 5)
                } else {
                    Circle().fill(Color(hex: 0xF1F5F9))
                }
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else if isNext {
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                } else {
                    GlossyIcon(name: "glossy-paw", size: 22).saturation(0).opacity(0.4)
                }
            }
            .frame(width: 44, height: 44)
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

/// Filled rounded triangle for the day switcher, with a 44 pt touch area around the 22 x 26 arrow.
private struct DayArrow: View {
    var left: Bool
    var color: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ArrowShape(left: left)
                .fill(color)
                .frame(width: 22, height: 26)
                .padding(11)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .padding(-11)
    }
}

private struct ArrowShape: Shape {
    var left: Bool
    func path(in r: CGRect) -> Path {
        let sx = r.width / 22, sy = r.height / 26
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + (left ? x : 22 - x) * sx, y: r.minY + y * sy)
        }
        var path = Path()
        path.move(to: p(18, 3))
        path.addLine(to: p(4, 13))
        path.addLine(to: p(18, 23))
        path.addQuadCurve(to: p(20, 21), control: p(20, 24))
        path.addLine(to: p(20, 5))
        path.addQuadCurve(to: p(18, 3), control: p(20, 2))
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
