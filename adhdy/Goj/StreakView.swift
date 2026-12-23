import SwiftUI

/// Goj's streak screen: the number above Mei (as the streak celebration ends), Mei's line in a bubble,
/// two chips (best, rest day) and a white sheet with the month, where kept days join into pills.
/// Rebuilt 2026-12-18 so it no longer follows Finch's layout (badge beside number, card, peeking hill).
/// Opens from Home's streak label and week strip.
struct StreakView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var monthOffset = 0
    @Environment(\.scenePhase) private var scenePhase
    // The motion (2026-12-22): the number counts up and lands, Mei hops, the bubble opens, then every
    // few seconds one small thing moves. All still with Reduce Motion.
    @State private var ready = false
    @State private var landed = 0               // the number arrived, or was tapped
    @State private var greet = 0
    @State private var steps: [(GojPet.Face, Double)] = []
    @State private var bubble = false
    @State private var beats = [0, 0, 0]        // star, moon, light over the kept days
    @State private var passed = false           // Mei is scrolled away
    @State private var showKeepsakes = false
    /// From Home: the day Home shows, and what a tap on a day does (go there). Nil from Me.
    var shownDay: Date? = nil
    var onPickDay: ((Date) -> Void)? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                if store.streak > 0 {
                    hero.padding(.top, 2)
                } else {
                    // No big zero: Mei, and how it begins.
                    Text("One tick starts it")
                        .font(Theme.font(32, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                        .padding(.top, 18)
                        .accessibilityAddTraits(.isHeader)
                }
                meiOnStage
                    .padding(.top, 12)
                chips
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                Color.clear.frame(height: 44)
                MonthCalendar(monthOffset: $monthOffset, ready: ready, shine: beats[2], shownDay: shownDay, pick: onPickDay.map { pick in
                    { d in
                        Haptics.tap()
                        pick(d)
                        dismiss()
                    }
                }) { showKeepsakes = true }
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                    .background(
                        // A white sheet whose top edge is a soft wave, like surf on a beach (owner, 2026-12-18).
                        VStack(spacing: 0) {
                            Surf(still: reduceMotion || passed || showKeepsakes).frame(height: 40)
                            Color.white
                        }
                        .padding(.top, -30)
                        .padding(.bottom, -600)
                    )
            }
            .frame(maxWidth: 560)
            .containerRelativeFrame(.horizontal)        // exactly as wide as the screen, whatever is in it
            .background { UpAndDownOnly() }
            .background(alignment: .top) {
                VStack(spacing: 0) {
                    LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                        .frame(height: 420)
                    Theme.peri
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .background {
            // Only seen when the page is pulled past its ends: periwinkle above, white below.
            VStack(spacing: 0) { Theme.periLight; Color.white }
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showKeepsakes) { SouvenirShelfView(keepsakesFirst: true).environmentObject(store) }
        .overlay(alignment: .top) {
            // Keeps the page from scrolling under the clock.
            Color.clear.frame(height: 0)
                .background(Theme.periLight.ignoresSafeArea(edges: .top))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .task(id: "\(showKeepsakes)\(passed)\(scenePhase == .active)\(reduceMotion)") { await smallMoves() }
        .onAppear(perform: arrive)
        #if DEBUG
        .onAppear(perform: film)
        #endif
    }

    // MARK: Motion

    private func arrive() {
        guard !ready else { return }
        #if DEBUG
        guard FilmCue.name != "streak" || filming else { return }
        #endif
        ready = true
        if reduceMotion { bubble = true; play([(.wave, 1.6), (.proud, 2.4)]) }
        // With no streak there is no number to run up.
        else if store.streak == 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { greeting() } }
    }

    /// The number is up: it lands, Mei hops and says the line.
    private func greeting() {
        guard ready, !bubble else { return }
        if store.streak > 0 { landed += 1; Haptics.typeTick() }
        play(store.streak > 0 ? [(.happy, 0.9), (.wave, 1.4), (.proud, 2.2)] : [(.wave, 1.6)])
        withAnimation(.spring(response: 0.42, dampingFraction: 0.62).delay(0.25)) { bubble = true }
    }

    private func play(_ faces: [(GojPet.Face, Double)]) {
        steps = faces
        greet += 1
    }

    /// Every few seconds one thing moves, never two at once.
    private func smallMoves() async {
        guard !reduceMotion, !showKeepsakes, scenePhase == .active else { return }
        try? await Task.sleep(nanoseconds: 3_400_000_000)
        var i = 0
        while !Task.isCancelled {
            beats[passed ? 2 : i % 3] += 1
            i += 1
            try? await Task.sleep(nanoseconds: 3_000_000_000)
        }
    }

    private func tapNumber() {
        Haptics.tap()
        landed += 1
        play([(.cheer2, 1.4)])
    }
    private func tapBest() {
        Haptics.tap()
        beats[0] += 1
        play([(.streak, 1.9)])
    }
    private func tapRest() {
        Haptics.tap()
        beats[1] += 1
        play([(.yawn, 1.3), (.rest, 2.0)])
    }

    #if DEBUG
    /// `-debug.open streak -debug.play streak`: each cue is the next thing a person could do.
    @State private var filming = false
    private func film() {
        guard FilmCue.name == "streak" else { return }
        var n = 0
        FilmCue.wait {
            n += 1
            switch n {
            case 1: filming = true; arrive()
            case 2: tapBest()
            case 3: tapRest()
            case 4: monthOffset -= 1
            default: monthOffset = min(0, monthOffset + 1)
            }
        }
    }
    #endif

    // MARK: Top bar

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.pill))
            }
            .accessibilityLabel("Close")
            Spacer()
            if store.streak > 0 {
              ShareLink(item: store.streak == 1 ? "I'm on a 1 day streak with Mei." : "I'm on a \(store.streak) day streak with Mei.") {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 48, height: 44)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.pill))
            }
            .accessibilityLabel("Share your streak")
            }
        }
    }

    // MARK: Hero: the number above Mei, as the streak celebration ends

    private var hero: some View {
        VStack(spacing: -22) {
            CountingText(value: ready ? store.streak : 0, arrived: { if ready, store.streak > 0 { greeting() } }) { "\($0)" }
                .font(Theme.font(92, .black, scales: false))
                .foregroundStyle(Theme.ink)
                .keyframeAnimator(initialValue: 1.0, trigger: landed) { number, size in
                    number.scaleEffect(size, anchor: .bottom)
                } keyframes: { _ in
                    CubicKeyframe(1.16, duration: 0.12)
                    SpringKeyframe(1, duration: 0.6, spring: .init(response: 0.32, dampingRatio: 0.42))
                }
                .background { LandingSparks(trigger: landed) }
            Text(store.streak == 1 ? "day in a row" : "days in a row")
                .font(Theme.font(20, .heavy, scales: false))
                .foregroundStyle(Theme.ink)
        }
        .shadow(color: Theme.periShadow, radius: 8, y: 4)
        .contentShape(Rectangle())
        .onTapGesture { if store.streak > 0, !reduceMotion { tapNumber() } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.streak == 1 ? "1 day in a row" : "\(store.streak) days in a row")
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Mei, whole, with the welcome's bubble (owner, 2026-12-18)

    private var line: String {
        store.streak > 0 ? "Small steps every day.\nI'm proud of you."
                         : "One tiny thing today.\nNo rush."
    }

    private var meiOnStage: some View {
        VStack(spacing: 0) {
            // The welcome's speech bubble, smaller, up at Mei's right with its tail to the left.
            Text(line)
                .font(Theme.font(15, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .frame(width: 200, height: 60)
                .padding(.bottom, QuizLayout.tail)
                .background(
                    QuizBubbleShape(tail: QuizLayout.tail, tailAt: 0.2, corner: 22)
                        .fill(Color.white)
                        .shadow(color: Theme.periShadow, radius: 12, y: 6)
                )
                .scaleEffect(bubble ? 1 : 0.2, anchor: UnitPoint(x: 0.2, y: 1))      // opens from its tail
                .opacity(bubble ? 1 : 0)
                .offset(x: 74, y: 12)
                .accessibilityLabel(line.replacingOccurrences(of: "\n", with: " "))
            ZStack(alignment: .bottom) {
                Ellipse()
                    .fill(.white.opacity(0.22))
                    .frame(width: 148, height: 24)
                    .offset(y: 4)
                GojPet(cheering: false, playID: greet, playSteps: steps, playHop: true,
                       wearing: store.worn)
                    .frame(width: 160, height: 170)
            }
            .frame(height: 178, alignment: .bottom)
        }
        .stageStops(covered: showKeepsakes, passed: passed)
        .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY < 40 } action: { passed = $0 }
    }

    // MARK: Two small facts

    private var chips: some View {
        let left = store.restDaysLeftThisWeek
        return HStack(spacing: 10) {
            if store.longestStreak > 0 {
                Button(action: tapBest) {
                    chip(icon: "glossy-star", title: "Best",
                         value: store.longestStreak == 1 ? "1 day" : "\(store.longestStreak) days", move: .turn, beat: beats[0])
                }
                    .buttonStyle(PressScale())
                    .arrives(1, after: 0.1)
                    .accessibilityLabel("Longest: \(store.longestStreak) days")
            }
            Button(action: tapRest) {
                chip(icon: "glossy-moon", title: "Rest day", value: left > 0 ? "1 left this week" : "Used this week",
                     faded: left == 0, move: .sway, beat: beats[1])
            }
                .buttonStyle(PressScale())
                .arrives(2, after: 0.1)
                .frame(maxWidth: store.longestStreak > 0 ? .infinity : 230)
                .accessibilityLabel(left > 0 ? "Rest day: one left this week. Miss one day a week and your streak stays."
                                             : "Rest day used this week. Miss one day a week and your streak stays.")
        }
    }

    private func chip(icon: String, title: String, value: String, faded: Bool = false,
                      move: IconMove.Kind, beat: Int) -> some View {
        HStack(spacing: 10) {
            Image(icon)
                .resizable().scaledToFit()
                .frame(width: 30, height: 30)
                .opacity(faded ? 0.5 : 1)
                .iconMove(move, beat)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(Theme.font(12, .bold))
                    .foregroundStyle(Theme.ink)
                Text(value)
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity)
        .background(Capsule().fill(Theme.pill))
        .accessibilityElement(children: .ignore)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// Put in the content of a page that scrolls up and down: the page can then never be dragged sideways
/// (owner's iPhone, 2026-12-22: the streak screen slid left and right).
struct UpAndDownOnly: UIViewRepresentable {
    func makeUIView(context: Context) -> Lock { Lock() }
    func updateUIView(_ view: Lock, context: Context) {}

    final class Lock: UIView {
        private var watch: NSKeyValueObservation?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            isUserInteractionEnabled = false
            watch = nil
            guard window != nil else { return }
            var up = superview
            while let v = up, !(v is UIScrollView) { up = v.superview }
            guard let page = up as? UIScrollView else { return }
            page.alwaysBounceHorizontal = false
            page.isDirectionalLockEnabled = true
            watch = page.observe(\.contentOffset) { page, _ in
                if page.contentOffset.x != 0 { page.contentOffset.x = 0 }
            }
        }
    }
}

/// The app's one cat paw (from the streak film, 2026-12-16): a three-lobed pad and plump toes.
struct SoftPaw: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height), ox = rect.midX - s / 2, oy = rect.midY - s / 2
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
        var p = Path()
        p.move(to: q(0.50, 0.47))
        p.addCurve(to: q(0.785, 0.77), control1: q(0.655, 0.47), control2: q(0.725, 0.615))
        p.addCurve(to: q(0.635, 0.905), control1: q(0.86, 0.88), control2: q(0.75, 0.955))
        p.addCurve(to: q(0.365, 0.905), control1: q(0.55, 0.87), control2: q(0.45, 0.87))
        p.addCurve(to: q(0.215, 0.77), control1: q(0.25, 0.955), control2: q(0.14, 0.88))
        p.addCurve(to: q(0.50, 0.47), control1: q(0.275, 0.615), control2: q(0.345, 0.47))
        p.closeSubpath()
        let toes: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (0.135, 0.475, 0.20, 0.27, -24), (0.36, 0.225, 0.215, 0.30, -7),
            (0.64, 0.225, 0.215, 0.30, 7), (0.865, 0.475, 0.20, 0.27, 24)]
        for t in toes {
            let at = q(t.0, t.1)
            p.addPath(Path(ellipseIn: CGRect(x: -t.2 * s / 2, y: -t.3 * s / 2, width: t.2 * s, height: t.3 * s)),
                      transform: CGAffineTransform(translationX: at.x, y: at.y).rotated(by: t.4 * .pi / 180))
        }
        return p
    }
}

/// The white edge behind a `SoftPaw`.
struct PawEdge: View {
    var width: CGFloat

    var body: some View {
        ZStack {
            SoftPaw().stroke(.white, style: StrokeStyle(lineWidth: width * 2, lineJoin: .round))
            SoftPaw().fill(.white)
            // Closes the small gaps between the toes and the pad.
            GeometryReader { box in
                Ellipse().fill(.white)
                    .frame(width: box.size.width * 0.5, height: box.size.height * 0.24)
                    .position(x: box.size.width * 0.5, y: box.size.height * 0.45)
            }
        }
        .compositingGroup()
    }
}

/// A circle with soft round bumps around its edge.
struct Scallop: Shape {
    var bumps: Int
    var depth: CGFloat   // fraction of the radius

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        let steps = 360
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let rr = r * (1 - depth * (0.5 - 0.5 * cos(Double(bumps) * t)))
            let pt = CGPoint(x: c.x + rr * cos(t - .pi / 2), y: c.y + rr * sin(t - .pi / 2))
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }
}

/// The sheet's top edge: a gentle wave that rises on the left, dips, rises again at the right, and
/// slowly breathes like water on a beach.
private struct Surf: View {
    var still: Bool
    @Environment(\.scenePhase) private var phase
    var body: some View {
        TimelineView(Beat(fps: 15, paused: still || phase != .active)) { line in
            SurfShape(t: still ? 0 : line.date.timeIntervalSinceReferenceDate).fill(.white)
        }
        .accessibilityHidden(true)
    }
}

private struct SurfShape: Shape {
    var t: Double
    func path(in rect: CGRect) -> Path {
        let a = sin(t / 7 * 2 * .pi) * 6, b = sin(t / 5.2 * 2 * .pi) * 5
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + 22 + b * 0.5))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY + 14 + a * 0.5),
                   control1: CGPoint(x: rect.width * 0.35, y: rect.minY - 10 + a),
                   control2: CGPoint(x: rect.width * 0.7, y: rect.minY + 30 - a))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY + 1))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY + 1))
        p.closeSubpath()
        return p
    }
}

/// A few white sparks thrown out from behind the number as it lands.
private struct LandingSparks: View {
    var trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { i in
                let a = Double(i) / 10 * 2 * .pi + 0.3, far = i % 2 == 0 ? 96.0 : 74.0
                Circle().fill(.white)
                    .frame(width: i % 2 == 0 ? 7 : 5, height: i % 2 == 0 ? 7 : 5)
                    .keyframeAnimator(initialValue: Spark(), trigger: reduceMotion ? 0 : trigger) { dot, p in
                        dot.scaleEffect(p.size).offset(x: cos(a) * far * p.out * 1.15, y: sin(a) * far * p.out * 0.8)
                    } keyframes: { _ in
                        KeyframeTrack(\.out) { MoveKeyframe(0.35); CubicKeyframe(1, duration: 0.55); MoveKeyframe(0) }
                        KeyframeTrack(\.size) { MoveKeyframe(1); LinearKeyframe(1, duration: 0.2); CubicKeyframe(0, duration: 0.35) }
                    }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
    private struct Spark { var out = 0.0; var size = 0.0 }
}

// MARK: - Month calendar

/// A month of days, Monday first. Kept days (ticked, or the week's rest day) next to each other in a
/// week join into one blue pill; today wears the badge.
private struct MonthCalendar: View {
    @EnvironmentObject private var store: HabitStore
    @Binding var monthOffset: Int
    var ready = true
    var shine = 0                               // light over this week's kept days
    @State private var seen = false             // the days fill in once the month is on screen
    var shownDay: Date? = nil
    var pick: ((Date) -> Void)? = nil
    var openKeepsakes: () -> Void

    private var cal: Calendar { store.weekCalendar }

    private var monthStart: Date {
        let thisMonth = cal.dateInterval(of: .month, for: Date())?.start ?? Date()
        return cal.date(byAdding: .month, value: monthOffset, to: thisMonth) ?? thisMonth
    }

    private var earliestOffset: Int {
        let first = cal.dateInterval(of: .month, for: store.startDate)?.start ?? Date()
        let now = cal.dateInterval(of: .month, for: Date())?.start ?? Date()
        return -max(0, cal.dateComponents([.month], from: first, to: now).month ?? 0)
    }

    /// Rows of 7, with nil for the blank cells before the 1st and after the last day.
    private var weeks: [[Date?]] {
        let days = cal.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        let weekday = cal.component(.weekday, from: monthStart)
        let lead = (weekday - cal.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: lead)
        for i in 0..<days { cells.append(cal.date(byAdding: .day, value: i, to: monthStart)) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    private var weekdayLetters: [String] {
        let symbols = cal.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[(cal.firstWeekday - 1 + $0) % 7] }
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                arrow("chevron.left", label: "Previous month", enabled: monthOffset > earliestOffset) { monthOffset -= 1 }
                Spacer()
                Text(monthStart.formatted(.dateTime.month(.abbreviated).year()))
                    .font(Theme.font(26, .black))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                arrow("chevron.right", label: "Next month", enabled: monthOffset < 0) { monthOffset += 1 }
            }
            .padding(.horizontal, 6)
            .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY < UIScreen.main.bounds.height - 30 } action: { if $0 { seen = true } }
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(weekdayLetters[i])
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 8)
            .accessibilityHidden(true)
            ZStack(alignment: .top) {               // the old month fades under the new one
                VStack(spacing: 10) {
                    let rows = weeks
                    ForEach(Array(rows.enumerated()), id: \.offset) { n, week in
                        let now = week.contains { $0.map(cal.isDateInToday) ?? false }
                        if let pick {
                            WeekRow(days: week, go: seen && ready, n: n, shine: now ? shine : 0)
                                .accessibilityHidden(true)
                                .overlay {
                                    HStack(spacing: 0) {
                                        ForEach(0..<7, id: \.self) { i in
                                            if let d = week[i] { cell(d, pick) } else { Color.clear }
                                        }
                                    }
                                }
                        } else {
                            WeekRow(days: week, go: seen && ready, n: n, shine: now ? shine : 0)
                        }
                    }
                }
                .id(monthOffset)
                .transition(.asymmetric(insertion: .opacity.animation(.easeIn(duration: 0.12).delay(0.1)),
                                        removal: .opacity.animation(.easeOut(duration: 0.1))))
            }
            KeepsakeCard(day: monthStart, action: openKeepsakes).padding(.top, 14)
        }
        .animation(.easeInOut(duration: 0.25), value: monthOffset)
    }

    /// A clear tap area over one day; the day Home shows (when it is not today) gets a ring.
    private func cell(_ d: Date, _ pick: @escaping (Date) -> Void) -> some View {
        let shown = shownDay.map { cal.isDate(d, inSameDayAs: $0) } ?? false
        let today = cal.isDateInToday(d)
        let early = cal.startOfDay(for: d) < cal.startOfDay(for: store.startDate) && !today
        let future = cal.startOfDay(for: d) > cal.startOfDay(for: Date())
        let onPill: Bool = { switch store.status(of: d) { case .done, .rest: return true; default: return false } }()
        return Button {
            pick(d)
        } label: {
            ZStack {
                if shown && !today {
                    Circle().strokeBorder(onPill ? Color.white : Theme.action, lineWidth: 2.5).frame(width: 42, height: 42)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(early || future)
        .accessibilityLabel(d.formatted(.dateTime.weekday(.wide).day().month(.wide))
                            + (today ? ", today" : "") + (onPill ? ", kept" : "") + ". Go to this day")
        .accessibilityAddTraits(shown ? .isSelected : [])
    }

    private func arrow(_ name: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: name)
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Theme.action)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.periWash))
                .frame(width: 44, height: 44)
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}

/// One Monday-first week. The kept days fill in from the left (`n` weeks after the first), then
/// today's paw lands.
private struct WeekRow: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let days: [Date?]
    var go = true
    var n = 0
    var shine = 0
    @State private var filled = 0.0
    @State private var paw = false
    private let rowHeight: CGFloat = 50

    private func kept(_ day: Date?) -> Bool {
        guard let day else { return false }
        switch store.status(of: day) {
        case .done, .rest: return true
        case .today(let n): return n > 0
        default: return false
        }
    }

    /// Runs of kept days in this row, as (first index, last index).
    private var runs: [(Int, Int)] {
        var out: [(Int, Int)] = []
        var start: Int?
        for i in 0...7 {
            if i < 7 && kept(days[i]) {
                if start == nil { start = i }
            } else if let s = start {
                out.append((s, i - 1)); start = nil
            }
        }
        return out
    }

    var body: some View {
        let pills = GrownPills(runs: runs, front: reduceMotion ? 1 : filled)
        ZStack {
            row { date($0, .muted) }
            // The filled days, white on blue, shown as far as the blue has come.
            ZStack {
                LinearGradient(colors: [Color(hex: 0x8EA6FA), Theme.peri], startPoint: .top, endPoint: .bottom)
                    .padding(.vertical, 2)
                CardShine(beat: shine)
                row { date($0, .filled) }
            }
            .mask { pills }
            row { day in
                if case .today = store.status(of: day) { today(day) } else { Color.clear }
            }
        }
        .frame(height: rowHeight)
        .overlay {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    if let d = days[i] {
                        Color.clear
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(label(d, store.status(of: d)))
                    } else { Color.clear }
                }
            }
            .allowsHitTesting(false)
        }
        .onChange(of: go, initial: true) { _, now in
            guard now, filled == 0 else { return }
            let wait = 0.1 + Double(n) * 0.11
            withAnimation(.easeOut(duration: 0.42).delay(wait)) { filled = 1 }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.5).delay(wait + 0.3)) { paw = true }
        }
    }

    private func row<Cell: View>(@ViewBuilder _ cell: @escaping (Date) -> Cell) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                Group { if let d = days[i] { cell(d) } else { Color.clear } }
                    .frame(maxWidth: .infinity)
                    .frame(height: rowHeight)
            }
        }
        .accessibilityHidden(true)
    }

    private enum Ink { case muted, filled }

    @ViewBuilder
    private func date(_ day: Date, _ ink: Ink) -> some View {
        let status = store.status(of: day)
        if status.isToday { Color.clear } else {
            let white = ink == .filled
            ZStack {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(Theme.font(18, .heavy, scales: false))
                    .foregroundStyle(white ? .white : Theme.muted.opacity(status == .future ? 0.5 : 1))
                if white, status == .rest {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .offset(y: 15)
                }
            }
        }
    }

    /// The big pad (centred about 20% below the paw's middle) sits on the date, and the date stays on
    /// the row's line like every other day (owner, 2026-12-17: it was pushed down).
    private func today(_ day: Date) -> some View {
        let size: CGFloat = 50, on = kept(day), here = paw || reduceMotion
        return ZStack {
            Group {
                PawEdge(width: size * 0.07)
                    .shadow(color: Theme.periShadow, radius: 5, y: 3)
                SoftPaw().fill(on ? Theme.peri : Theme.periWash)
            }
            .frame(width: size, height: size)
            .offset(y: -size * 0.21)
            Text("\(Calendar.current.component(.day, from: day))")
                .font(Theme.font(16, .heavy, scales: false))
                .foregroundStyle(on ? .white : Theme.action)
        }
        .scaleEffect(here ? 1 : 1.7)            // comes down like a stamp
        .opacity(here ? 1 : 0)
    }

    private func label(_ day: Date, _ status: DayStatus) -> String {
        let date = day.formatted(.dateTime.weekday(.wide).month(.wide).day())
        switch status {
        case .today(let n): return "Today, \(date), \(n > 0 ? "kept" : "not yet")"
        case .done: return "\(date), kept"
        case .rest: return "\(date), rest day"
        case .missed: return "\(date), missed"
        case .future: return date
        }
    }
}

private extension DayStatus {
    var isToday: Bool { if case .today = self { return true } else { return false } }
}

/// The blue behind each run of kept days, grown from the left up to `front` (0 to 1 of the week).
private struct GrownPills: Shape {
    var runs: [(Int, Int)]
    var front: Double
    var animatableData: Double { get { front } set { front = newValue } }

    func path(in rect: CGRect) -> Path {
        let w = rect.width / 7, h = rect.height - 4, reach = front * 7 * w
        var p = Path()
        for run in runs {
            let x = CGFloat(run.0) * w + 2, full = CGFloat(run.1 - run.0 + 1) * w - 4
            let grown = min(full, reach - x)
            guard grown > 2 else { continue }
            p.addRoundedRect(in: CGRect(x: rect.minX + x, y: rect.minY + 2, width: grown, height: h),
                             cornerSize: CGSize(width: min(grown, h) / 2, height: min(grown, h) / 2))
        }
        return p
    }
}
