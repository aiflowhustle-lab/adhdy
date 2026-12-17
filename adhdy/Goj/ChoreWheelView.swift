import Combine
import SwiftUI

// The Chore Wheel tab, built from the owner's design files (design/chore-wheel/Main.dc.html and
// Action.dc.html, 2026-12-07). Spin for a small chore, then do it now or later.
// 3 spins per window; the window's 30-minute countdown starts at its first spin.

/// Colours from the Chore Wheel design (owner's pick; outside the app's usual sky-blue family).
enum WheelColors {
    static let ink = Color(hex: 0x1A1A1A)
    static let button = Color(hex: 0x1C1C1E)
    static let buttonOff = Color(hex: 0x8A8A92)
    static let caption = Color(hex: 0x6E6E78)
    static let badgeOuter = Color(hex: 0x3D5AD6)
    static let badgeInner = Color(hex: 0x5873E3)
    static let resultBand = Color(hex: 0xE8EDFE)
    static let resultIcon = Color(hex: 0x3D5AD6)
    static let card = Color.white
    static let cardIcon = Color(hex: 0x7F4AF5)

    static func sky(_ stops: [(UInt32, CGFloat)]) -> LinearGradient {
        LinearGradient(stops: stops.map { .init(color: Color(hex: $0.0), location: $0.1) },
                       startPoint: .top, endPoint: .bottom)
    }
}

/// The white 4-point sparkle used across both screens.
let sparklePath = "M12 1c.7 6 2 8.6 11 11-9 2.4-10.3 5-11 11-.7-6-2-8.6-11-11 9-2.4 10.3-5 11-11z"

/// White 44 pt Nunito Black title, lines set tight like the design (line-height 1.02).
struct BigTitle: View {
    let lines: [String]
    var body: some View {
        VStack(spacing: -8) {
            ForEach(lines, id: \.self) { Text($0) }
        }
        .font(Theme.font(44, .black, scales: false))
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }
}

/// The Chores page background: periwinkle fading to white, with twinkling sparkles and two soft
/// white strokes. Shared by the wheel and the Lucky Paw card.
struct ChoreBackground: View {
    /// Small sparkles around the title (offsets from the top centre).
    private static let bgSparkles: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
        (-150, 90, 16), (150, 150, 20), (-120, 230, 12), (160, 60, 12),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            WheelColors.sky([(0x86A2F8, 0), (0x6C8CF5, 0.24), (0x93ABF9, 0.42), (0xD3DDFD, 0.56), (0xFFFFFF, 0.68)])
            SVGShape(d: sparklePath, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                .stroke(.white, style: StrokeStyle(lineWidth: 2.2 * 70 / 24, lineJoin: .round))
                .frame(width: 70, height: 70)
                .twinkle(delay: 0)
                .opacity(0.35)
                .offset(x: 36, y: 60)
            ForEach(Array(Self.bgSparkles.enumerated()), id: \.offset) { i, sp in
                SVGShape(d: sparklePath, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                    .fill(.white)
                    .frame(width: sp.size, height: sp.size)
                    .twinkle(delay: 0.4 + Double(i) * 0.55)
                    .opacity(0.7)
                    .offset(x: sp.x, y: sp.y)
            }
            ZStack {
                SVGShape(d: "M-10 70 C 30 140, 70 170, 120 180 M100 168 l22 12 -14 20",
                         viewBox: CGRect(x: 0, y: 0, width: 390, height: 260))
                    .stroke(.white, style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                SVGShape(d: "M400 210 C 340 190, 300 120, 330 80 C 350 60, 375 90, 360 140 C 350 180, 330 220, 320 260",
                         viewBox: CGRect(x: 0, y: 0, width: 390, height: 260))
                    .stroke(.white, style: StrokeStyle(lineWidth: 12, lineCap: .round))
            }
            .frame(height: 260)
            .opacity(0.3)
            .padding(.top, 140)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// The pale band under the wheel or the card: a line icon and a name.
struct ChoreResultBar: View {
    let icon: String        // SVG path, 24x24
    let text: String
    let label: String       // what VoiceOver reads

    var body: some View {
        HStack(spacing: 10) {
            SVGShape(d: icon, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                .stroke(WheelColors.resultIcon, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
            Text(text)
                .font(Theme.font(22, .heavy, scales: false))
                .foregroundStyle(WheelColors.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .frame(height: 54)
        .background(
            LinearGradient(stops: [
                .init(color: WheelColors.resultBand.opacity(0), location: 0),
                .init(color: WheelColors.resultBand, location: 0.2),
                .init(color: WheelColors.resultBand, location: 0.8),
                .init(color: WheelColors.resultBand.opacity(0), location: 1),
            ], startPoint: .leading, endPoint: .trailing)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

// MARK: - Wheel screen

struct ChoreWheelView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var rotation: Double = 0          // resting angle
    @State private var spin: SpinMotion? = nil       // the spin in progress
    @State private var spinning = false
    @State private var index = 0
    @State private var action: WaitingQuest? = nil
    @State private var now = Date()
    @State private var wheelImage: UIImage? = nil    // the slices, drawn once
    @State private var tickGate = TickGate()
    @State private var catPose: WheelCatPose = .idle  // the cat beside the wheel
    @State private var zoomed = false                 // wheel zoomed in, cat off to the left
    @Environment(\.displayScale) private var displayScale

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var chores = Chore.wheel()         // today's ten
    @State private var mineShown: [MineTask] = []     // your own things on it now
    @State private var mixDay = Calendar.current.startOfDay(for: Date())

    /// Where this game sits in the Quests pager (ChoresView). Alone it is simply in place.
    var page = ChorePage()

    var body: some View {
        GeometryReader { geo in
            // The cat + wheel stage is laid out on 390 x 310 pt and scaled to the screen.
            let stage = ChorePage.stageScale(in: geo.size)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    BigTitle(lines: ["Quest", "Wheel"])
                        .shadow(color: Color(hex: 0x2F45A8).opacity(0.3), radius: 6, x: 0, y: 2)
                        .padding(.top, 12)
                        .accessibilityAddTraits(.isHeader)
                        .opacity(page.chrome)

                    // The spare height of a tall screen goes above and below the stage, so the result
                    // bar, button and countdown sit at the bottom of the screen (owner, 2026-12-09).
                    Spacer(minLength: 0)
                    // The wheel turns as a Core Animation layer (see SpinningWheel), so nothing here is
                    // redrawn while it spins and a busy main thread can't make it stutter.
                    wheelStage
                        .scaleEffect(stage)
                        .frame(width: 390 * stage, height: 310 * stage)
                        .modifier(page.stage)
                        .padding(.top, 14)

                    Spacer(minLength: 0)
                    // Only the result bar follows the spin, 30 times a second.
                    TimelineView(Beat(fps: 30, paused: spin == nil)) { context in
                        let live = sliceUnderPointer(spin?.angle(at: context.date) ?? rotation)
                        resultBar(spinning ? live : index)
                            .onChange(of: live) {
                                // One soft tick and bump per slice, but never more than about 16 a second:
                                // at full speed several slices pass per frame.
                                if spinning, tickGate.pass() {
                                    Haptics.slice()
                                    WheelSounds.shared.tick()
                                }
                            }
                    }
                    .padding(.top, 10)
                    .opacity(page.chrome)
                    spinButton.padding(.top, 20).opacity(page.chrome)
                    Text(refreshText)
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(WheelColors.caption)
                        .monospacedDigit()
                        .padding(.top, 12)
                        .padding(.bottom, 20)
                        .opacity(page.chrome)
                        // Testing builds only (debug and TestFlight): hold the countdown to refill the
                        // spins. The reset arrow that floated at the top right is gone (owner, 2026-12-08).
                        .onLongPressGesture(minimumDuration: 0.8) {
                            guard BuildInfo.isTesting, !busy else { return }
                            Haptics.success()
                            store.resetWheel()
                        }
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: geo.size.height, alignment: .top)
            }
        }
        .background(alignment: .top) { if page.ownBackground { background } }
        .onAppear {
            store.refreshWheelIfNeeded()
            WheelSounds.shared.warmUp()
            Haptics.prepareSlice()
            store.pruneMine()
            newMixIfNeeded(Date())
            refreshMine()
            if wheelImage == nil { drawWheel() }
        }
        // A habit ticked, added or a note dropped in the jar: the wheel follows, never mid-spin.
        .onChange(of: store.mineForWheel) { refreshMine() }
        .onChange(of: action) { if action == nil { store.pruneMine(); refreshMine() } }
        .onReceive(NotificationCenter.default.publisher(for: ChoresView.resetAsked)) { note in
            guard BuildInfo.isTesting, note.object as? String == ChoresView.Mode.wheel.rawValue, !busy else { return }
            Haptics.success()
            store.resetWheel()
        }
        .onReceive(tick) { date in
            now = date
            store.refreshWheelIfNeeded(now: date)
            newMixIfNeeded(date)
        }
        .fullScreenCover(item: $action) { quest in
            ChoreActionView(quest: quest) { action = nil }
        }
    }

    /// A new day: ten other quests. Never in the middle of a spin.
    private func newMixIfNeeded(_ date: Date) {
        guard !busy, action == nil, !Calendar.current.isDate(date, inSameDayAs: mixDay) else { return }
        mixDay = Calendar.current.startOfDay(for: date)
        mineShown = store.mineForWheel
        chores = Chore.wheel(on: date, mine: mineShown)
        rotation = 0
        index = 0
        drawWheel()
    }

    /// Puts your own things on the wheel when they changed. Never in the middle of a spin.
    private func refreshMine() {
        let now = store.mineForWheel
        guard !busy, action == nil, now != mineShown else { return }
        mineShown = now
        chores = Chore.wheel(on: mixDay, mine: now)
        index = min(index, chores.count - 1)
        drawWheel()
    }

    private func drawWheel() {
        let renderer = ImageRenderer(content: WheelSlices(chores: chores).frame(width: 310, height: 310))
        renderer.scale = displayScale
        wheelImage = renderer.uiImage
    }

    /// The cat on the left with its paw on the rim, the wheel on the right, centred as a pair
    /// (design/chore-wheel/Spin.dc.html: wheel at 66% with its centre at 259, 165). While the wheel
    /// spins the stage zooms to 1.2x with the wheel in the middle; it stays inside its 310 pt, so
    /// it never covers the result bar.
    private var wheelStage: some View {
        let zoom = zoomed && !reduceMotion
        return ZStack(alignment: .topLeading) {
            WheelStack(chores: chores, image: wheelImage, rotation: rotation, spin: spin)
                .frame(width: 380, height: 380)
                .scaleEffect(0.66, anchor: .topLeading)
                .frame(width: 380 * 0.66, height: 380 * 0.66, alignment: .topLeading)
                .offset(x: 134, y: 40)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Quest wheel with ten quests")
            WheelCat(pose: catPose, away: zoomed, paused: action != nil || page.presence < 0.01)
        }
        .frame(width: 390, height: 310, alignment: .topLeading)
        .scaleEffect(zoom ? 1.2 : 1, anchor: UnitPoint(x: 259.0 / 390, y: 165.0 / 310))
        .offset(x: zoom ? -64 : 0, y: zoom ? -10 : 0)
        .animation(.timingCurve(0.3, 0.7, 0.2, 1, duration: 0.9), value: zoomed)
    }

    private var background: some View { ChoreBackground() }

    /// The slice under the pointer for a wheel angle.
    private func sliceUnderPointer(_ angle: Double) -> Int {
        let slice = 360.0 / Double(chores.count)
        let a = ((-angle).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        return Int((a / slice).rounded()) % chores.count
    }

    private func resultBar(_ shown: Int) -> some View {
        let chore = chores[shown]
        let words = chore.mine?.text ?? chore.label       // your own words whole, not shortened
        return ChoreResultBar(icon: chore.icon, text: words,
                              label: spinning ? "Spinning" : "Current quest: \(words)")
    }

    private var spinsLeft: Int { store.wheelSpinsLeft }
    /// Spinning, or the cat is still winding up or cheering.
    private var busy: Bool { spinning || catPose != .idle || zoomed }
    private var canSpin: Bool { spinsLeft > 0 && !busy }

    private var spinButton: some View {
        Button(action: startSpin) {
            Text(busy ? "Good luck!" : (spinsLeft > 0 ? "Let's Spin (\(spinsLeft)/3)" : "No spins left"))
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(.white)
                .frame(maxWidth: 342)
                .frame(height: 60)
                .background(Capsule().fill(!canSpin && !busy ? WheelColors.buttonOff : WheelColors.button))
                .shadow(color: .black.opacity(0.12), radius: 0, x: 0, y: 6)
        }
        .buttonStyle(PressScale())
        .disabled(!canSpin)
        .padding(.horizontal, 24)
    }

    private var refreshText: String {
        guard let at = store.wheelRefreshAt else { return "3 spins ready" }
        let secs = max(0, Int(at.timeIntervalSince(now).rounded(.up)))
        return "Chances Refresh in \(secs / 60):" + String(format: "%02d", secs % 60)
    }

    private func startSpin() {
        guard canSpin, store.useWheelSpin() else { return }
        Haptics.tap()
        Haptics.prepareSlice()
        tickGate = TickGate()
        let waiting = Set(store.waitingQuests.compactMap(\.mine?.ref))
        let skip = Set(chores.filter { $0.mine.map { waiting.contains($0.ref) } ?? false }.map(\.id))
        let quest = store.pickWheelChore(from: chores.map(\.id), skip: skip)
        let pick = chores.firstIndex { $0.id == quest } ?? 0
        let cur = rotation
        let slice = 360.0 / Double(chores.count)
        let target = ((-Double(pick) * slice - cur).truncatingRemainder(dividingBy: 360) + 360)
            .truncatingRemainder(dividingBy: 360)
        let duration = reduceMotion ? 1.2 : 4.2
        let end = cur + (reduceMotion ? 360 : 1800) + target
        catPose = .reach                                  // the cat winds up ("Wheee!")
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 380_000_000)
            // The push: the spin itself starts here, exactly as before.
            catPose = .push
            spinning = true
            spin = SpinMotion(from: cur, to: end, start: Date(), duration: duration)
            // 0.3 s in, the wheel zooms and the cat slides away; once it's gone it stands again.
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 320_000_000)
                zoomed = true
                try? await Task.sleep(nanoseconds: 280_000_000)
                if spinning, !reduceMotion { catPose = .idle }   // with Reduce Motion it stays, mid-push
            }
            try? await Task.sleep(nanoseconds: UInt64((duration + 0.1) * 1_000_000_000))
            rotation = end
            spin = nil
            index = pick
            spinning = false
            Haptics.success()
            WheelSounds.shared.landed()
            // The cat comes back cheering ("Yay!"), then the action screen opens.
            try? await Task.sleep(nanoseconds: 600_000_000)
            catPose = .cheer
            zoomed = false
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            catPose = .idle
            if let task = chores[pick].mine {
                action = store.keepMine(task)
            } else {
                action = store.keepQuest(chore: chores[pick].id, prize: HabitStore.wheelPrize)
            }
        }
    }
}

/// The badge, rim, spinning slices, pointer and hub, laid out on the design's 380 pt square.
private struct WheelStack: View {
    let chores: [Chore]
    let image: UIImage?
    let rotation: Double        // resting angle
    let spin: SpinMotion?       // the spin in progress

    static let outer = "M190 -2L203 -0L216 5L228 12L239 19L250 25L262 28L275 30L289 32L302 36L313 43L322 53L329 65L333 78L337 91L342 102L350 112L358 122L367 132L375 144L379 157L379 170L376 183L371 196L367 209L363 221L362 233L363 246L363 260L361 273L356 286L348 297L337 305L325 311L313 318L303 325L294 334L286 344L278 355L267 364L256 370L243 373L229 372L215 370L202 367L190 366L178 367L165 370L151 372L137 373L124 370L113 364L102 355L94 344L86 334L77 325L67 318L55 311L43 305L32 297L24 286L19 273L17 260L17 246L18 233L17 221L13 209L9 196L4 183L1 170L1 157L5 144L13 132L22 122L30 112L38 102L43 91L47 78L51 65L58 53L67 43L78 36L91 32L105 30L118 28L130 25L141 19L152 12L164 5L177 -0Z"
    static let inner = "M190 15L202 17L214 21L224 28L235 34L245 39L256 42L268 44L280 46L292 50L302 56L311 65L316 76L321 88L325 99L329 109L336 119L344 128L352 137L359 148L362 160L363 172L360 184L356 196L351 207L349 218L348 229L348 241L348 254L346 266L342 277L334 287L324 295L313 301L303 307L293 313L285 321L278 331L270 340L261 349L250 354L238 357L225 356L213 354L201 352L190 351L179 352L167 354L155 356L142 357L130 354L119 349L110 340L102 331L95 321L87 313L77 307L67 301L56 295L46 287L38 278L34 266L32 254L32 241L32 229L31 218L29 207L24 196L20 184L17 172L18 160L21 148L28 137L36 128L44 119L51 109L55 99L59 88L64 76L69 65L78 56L88 50L100 46L112 44L124 42L135 39L145 34L156 28L166 21L178 17Z"

    var body: some View {
        ZStack(alignment: .topLeading) {
            ZStack {
                SVGShape(d: Self.outer, viewBox: CGRect(x: -6, y: -6, width: 392, height: 392)).fill(WheelColors.badgeOuter)
                SVGShape(d: Self.inner, viewBox: CGRect(x: -6, y: -6, width: 392, height: 392)).fill(WheelColors.badgeInner)
            }
            .frame(width: 380, height: 380)
            .shadow(color: Color(red: 70 / 255, green: 110 / 255, blue: 240 / 255).opacity(0.35), radius: 12, x: 0, y: 10)
            // Room for the shadow: without it the drawing's edge cut it off in a straight line.
            .padding(40)
            .drawingGroup()
            .padding(-40)

            // White rim with a thin grey line inside it.
            Circle().fill(.white)
                .overlay(Circle().inset(by: 7.5).stroke(Color(hex: 0xECECEC), lineWidth: 3))
                .frame(width: 330, height: 330)
                .offset(x: 25, y: 25)

            Group {
                if let image {
                    SpinningWheel(image: image, rotation: rotation, spin: spin)
                } else {
                    // The picture couldn't be made: show the slices at rest.
                    WheelSlices(chores: chores)
                        .equatable()
                        .drawingGroup()
                        .rotationEffect(.degrees(rotation))
                }
            }
            .frame(width: 310, height: 310)
            .offset(x: 35, y: 35)

            WheelHub()
                .offset(x: 190 - WheelHub.size / 2, y: 190 - WheelHub.size / 2)
        }
        .frame(width: 380, height: 380, alignment: .topLeading)
    }
}

/// The wheel's centre (owner, 2026-12-16, after a game wheel they sent; the idea only; in our blue and
/// white since the same day, it was gold first): a periwinkle ring whose tip is the pointer, a white
/// middle and Mei's glossy blue paw. It stands still while the slices turn under it.
private struct WheelHub: View {
    static let size: CGFloat = 130                  // the drawing's square, the ring in its middle

    var body: some View {
        ZStack {
            HubRing(radius: 44, tip: 12)
                .fill(LinearGradient(colors: [Color(hex: 0x8FA8FA), Color(hex: 0x6C8CF5), Color(hex: 0x4562DE)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(HubRing(radius: 44, tip: 12)
                    .stroke(Color(hex: 0x2C409F), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round)))
                .shadow(color: Color(hex: 0x1E2F80).opacity(0.32), radius: 5, x: 0, y: 4)
            // A light line just inside the ring's edge.
            Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1.6).frame(width: 83, height: 83)

            // The white middle, set into the ring.
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xE3EAFF), .white], startPoint: .top, endPoint: .bottom))
                .frame(width: 70, height: 70)
                .overlay(Circle().strokeBorder(Color(hex: 0x3D5AD6), lineWidth: 1.6))

            GlossyPaw().frame(width: 50, height: 50)
        }
        .frame(width: Self.size, height: Self.size)
        .drawingGroup()
        .accessibilityHidden(true)
    }
}

/// Mei's paw as in the streak film: five glossy blue beans, darker at their feet.
struct GlossyPaw: View {
    /// Deeper blue, for when something white sits on the pad.
    var deep = false

    var body: some View {
        ZStack {
            SoftPaw().stroke(Color(hex: 0x2C409F), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
            SoftPaw().fill(Color(hex: 0x3D5AD6))
            SoftPaw()
                .fill(LinearGradient(colors: deep ? [Color(hex: 0x88A2FB), Color(hex: 0x5F7CEC), Color(hex: 0x4763DD)]
                                                    : [Color(hex: 0xA9BDFF), Color(hex: 0x7F9CFA), Color(hex: 0x5F7EEF)], startPoint: .top, endPoint: .bottom))
                .offset(y: -1.2)
                .mask(SoftPaw())
            GeometryReader { box in
                let s = box.size.width
                ForEach(Array([(0.105, 0.415, 0.075), (0.325, 0.155, 0.08), (0.605, 0.155, 0.08), (0.835, 0.415, 0.075), (0.43, 0.575, 0.15)].enumerated()), id: \.offset) { _, g in
                    Ellipse().fill(.white.opacity(0.85))
                        .frame(width: s * g.2, height: s * 0.07)
                        .rotationEffect(.degrees(-26))
                        .position(x: s * g.0, y: s * g.1)
                }
            }
        }
    }
}

/// A circle with a tip at the top that grows out of it in two soft curves.
private struct HubRing: Shape {
    var radius: CGFloat
    var tip: CGFloat

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        func at(_ degrees: Double) -> CGPoint {     // degrees from straight up
            let a = degrees * .pi / 180
            return CGPoint(x: c.x + radius * sin(a), y: c.y - radius * cos(a))
        }
        let top = CGPoint(x: c.x, y: c.y - radius - tip)
        var p = Path()
        p.move(to: top)
        p.addQuadCurve(to: at(27), control: CGPoint(x: c.x + 5, y: c.y - radius - 1))
        p.addArc(center: c, radius: radius, startAngle: .degrees(-63), endAngle: .degrees(-117), clockwise: false)
        p.addQuadCurve(to: top, control: CGPoint(x: c.x - 5, y: c.y - radius - 1))
        p.closeSubpath()
        return p
    }
}

/// Ten pastel slices with their names and icons, drawn in the design's 300-unit viewBox (20…320).
/// Equatable so SwiftUI keeps the drawn slices while the wheel turns: during a spin only the
/// rotation changes, so the Canvas (text, icons) is drawn once instead of 60 times a second.
private struct WheelSlices: View, Equatable {
    let chores: [Chore]
    static func == (a: Self, b: Self) -> Bool { a.chores.map(\.wheelLines) == b.chores.map(\.wheelLines) && a.chores.map(\.id) == b.chores.map(\.id) }
    private static let slice = "M170 170 L123.6 27.3 A150 150 0 0 1 216.4 27.3 Z"

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / 300
            ctx.scaleBy(x: k, y: k)
            ctx.translateBy(x: -20, y: -20)
            let step = 360.0 / Double(chores.count)
            for (i, chore) in chores.enumerated() {
                var c = ctx
                c.translateBy(x: 170, y: 170)
                c.rotate(by: .degrees(Double(i) * step))
                c.translateBy(x: -170, y: -170)

                let wedge = SVGPath.path(Self.slice)
                c.fill(wedge, with: .color(chore.fill))
                c.stroke(wedge, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineJoin: .round))

                var t = c
                t.translateBy(x: 170, y: 44.5)          // the names end before the hub's tip
                t.rotate(by: .degrees(-90))
                let lines = chore.wheelLines
                t.draw(Text(lines.joined(separator: "\n"))
                        .font(Theme.font(lines.count > 1 ? 10 : 10.8, .heavy, scales: false))
                        .foregroundColor(Color(hex: 0x1D1D1F)),
                       at: .zero, anchor: .trailing)

                var ic = c
                ic.translateBy(x: 162.6, y: 24.6)
                ic.scaleBy(x: 0.62, y: 0.62)
                ic.stroke(SVGPath.path(chore.icon), with: .color(chore.ink),
                          style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

// MARK: - "Time to take action!"

/// What a quest pays: a small gold pill, or a quiet line once today's paid quests are done.
struct QuestPrize: View {
    var pays: Bool
    var words: String

    var body: some View {
        if pays {
            Text(words)
                .font(Theme.font(14, .black))
                .foregroundStyle(Color(hex: 0x6B4F00))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(hex: 0xFFF3C4)))
        } else {
            Text(words)
                .font(Theme.font(14, .bold))
                .foregroundStyle(WheelColors.caption)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct ChoreActionView: View {
    /// Already on the waiting list: closing this screen any way but "Mark as Done" leaves it there.
    let quest: WaitingQuest
    let onClose: () -> Void

    @EnvironmentObject private var store: HabitStore
    @State private var checked = false
    @State private var earned = 0
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var chore: Chore { quest.mine.map { Chore(mine: $0, number: 0) } ?? Chore.at(quest.chore) }
    /// A habit from your list always pays its own paws; quests and jar notes only the first three a day.
    private var pays: Bool { checked ? earned > 0 : (quest.mine?.kind == .habit || store.questPays()) }
    private var from: String? {
        switch quest.mine?.kind {
        case .habit: return "From your habits"
        case .note: return "From Mei's jar"
        case nil: return nil
        }
    }
    private var prizeWords: String { pays ? "+\(checked ? earned : quest.prize) paws" : "Just for fun. Paws are back tomorrow." }

    // Our own quest screen (owner, 2026-12-17: the old one was too close to another app's):
    // Mei stands on the quest card and talks, the card shows how long and what it pays, one blue
    // "I did it" button, a two-minute timer to help you start, and a quiet "Save for later".
    @State private var timerEnd: Date?
    @State private var now = Date()
    @State private var timeUp = false
    private let small = Phone.small

    private var meiLine: String {
        if checked { return earned > 0 ? "Nice! That counts." : "Nice! Done is done." }
        if timeUp { return "Time! Did you do it?" }
        if timerEnd != nil { return "Go. I'll keep time." }
        switch quest.mine?.kind {
        case .habit: return "One from your list. You got this."
        case .note: return "From the jar. Let's clear it."
        case nil: return "This one. Two minutes, tops."
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { onClose() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.22)))
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("Close")
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)

            Spacer(minLength: 0)
            bubble
                .opacity(shown ? 1 : 0)
                .animation(.easeOut(duration: 0.3).delay(0.5), value: shown)
            // Mei stands on the card: the card's top edge covers her feet.
            ZStack(alignment: .top) {
                GojHomeRig(act: checked ? .cheer(1) : (timerEnd != nil ? .point : .wave), moving: true, autoBlink: true)
                    .frame(width: small ? 120 : 160, height: small ? 127 : 169)
                    .id(checked)
                    .offset(y: shown || reduceMotion ? 0 : 40)
                    .accessibilityHidden(true)
                card
                    .padding(.top, small ? 108 : 144)
            }
            .padding(.horizontal, 20)
            .dynamicTypeSize(...(small ? DynamicTypeSize.large : .xxLarge))
            .scaleEffect(shown || reduceMotion ? 1 : 0.85)
            .opacity(shown ? 1 : 0)

            Spacer(minLength: 0)
            VStack(spacing: 6) {
                Button(action: markDone) {
                    Text(checked ? (earned > 0 ? "Nice work! +\(earned) paws" : "Nice work!") : "I did it")
                        .font(Theme.font(20, .heavy, scales: false))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x7C95F6), Theme.action], startPoint: .top, endPoint: .bottom)))
                        .shadow(color: Theme.action.opacity(0.3), radius: 12, y: 6)
                }
                .buttonStyle(PressScale())
                Button { onClose() } label: {
                    Text("Save for later")
                        .font(Theme.font(17, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .frame(minWidth: 160, minHeight: 48)
                }
                .disabled(checked)
                .opacity(checked ? 0 : 1)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, small ? 8 : 16)
            .opacity(shown ? 1 : 0)
            .animation(.easeOut(duration: 0.35).delay(0.6), value: shown)
        }
        .background { background }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(response: 0.55, dampingFraction: 0.7).delay(0.15)) {
                shown = true
            }
        }
        .task(id: timerEnd) {
            guard let end = timerEnd else { return }
            while !Task.isCancelled, Date() < end {
                now = Date()
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            guard !Task.isCancelled, timerEnd != nil, !checked else { return }
            timerEnd = nil
            timeUp = true
            Haptics.success()
        }
    }

    private var background: some View {
        LinearGradient(stops: [.init(color: Theme.periLight, location: 0), .init(color: Theme.peri, location: 0.35),
                               .init(color: Color(hex: 0xC9D4FC), location: 0.62), .init(color: Color(hex: 0xF4F6FD), location: 0.85)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }

    private var bubble: some View {
        Text(meiLine)
            .font(Theme.font(17, .heavy, scales: false))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Capsule().fill(.white))
            .overlay(alignment: .bottom) {
                Triangle().fill(.white).frame(width: 18, height: 10).offset(y: 9)
            }
            .padding(.bottom, 14)
            .animation(.easeOut(duration: 0.2), value: meiLine)
            .accessibilityLabel("Mei says: \(meiLine)")
    }

    private var timerWords: String {
        guard let end = timerEnd else { return timeUp ? "Again, 2 min" : "Start 2 min" }
        let left = max(0, Int(end.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d", left / 60, left % 60)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                SVGShape(d: chore.icon, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                    .stroke(chore.ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                    .frame(width: 30, height: 30)
                    .frame(width: 58, height: 58)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(chore.fill))
                VStack(alignment: .leading, spacing: 4) {
                    if let from {
                        Text(from.uppercased())
                            .font(Theme.font(12, .black))
                            .foregroundStyle(Theme.muted)
                    }
                    Text(chore.sentence)
                        .font(Theme.font(22, .black))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if checked {
                    ZStack {
                        Circle().fill(Color(hex: 0x2FBF71))
                        SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                            .stroke(.white, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                            .frame(width: 18, height: 18)
                    }
                    .frame(width: 36, height: 36)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityHidden(true)
                }
            }
            HStack(spacing: 8) {
                QuestPrize(pays: pays, words: prizeWords)
                Spacer(minLength: 0)
                if !checked {
                    Button {
                        Haptics.tap()
                        timeUp = false
                        timerEnd = timerEnd == nil ? Date().addingTimeInterval(120) : nil
                        now = Date()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: timerEnd == nil ? "timer" : "stop.fill")
                                .font(.system(size: 13, weight: .heavy))
                            Text(timerWords)
                                .font(Theme.font(15, .heavy, scales: false))
                                .monospacedDigit()
                        }
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(Capsule().fill(Theme.periWash))
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel(timerEnd == nil ? "Start a two minute timer" : "Stop the timer, \(timerWords) left")
                }
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white)
            .shadow(color: Color(hex: 0x2F8FE0).opacity(0.12), radius: 18, y: 10))
        .accessibilityElement(children: .contain)
    }

    private func markDone() {
        guard !checked else { return }
        // Saved at the tap, not when the screen closes a second later.
        earned = quest.mine == nil ? store.finishQuest(quest, name: chore.sentence) : store.finishMine(quest)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { checked = true }
        Haptics.success()
        Chime.shared.play()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            onClose()
        }
    }
}

// MARK: - Motion helpers

/// One spin: eases out like the design (cubic-bezier 0.15, 0.85, 0.2, 1) from one angle to another.
struct SpinMotion {
    var id = UUID()
    let from: Double
    let to: Double
    let start: Date
    let duration: Double

    func angle(at date: Date) -> Double {
        let t = min(1, max(0, date.timeIntervalSince(start) / duration))
        return from + (to - from) * Self.ease(t)
    }

    /// y for x on the bezier curve, found by bisection.
    static func ease(_ x: Double) -> Double {
        let (x1, y1, x2, y2) = (0.15, 0.85, 0.2, 1.0)
        func bez(_ t: Double, _ a: Double, _ b: Double) -> Double {
            let u = 1 - t
            return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
        }
        var lo = 0.0, hi = 1.0
        for _ in 0..<30 {
            let mid = (lo + hi) / 2
            if bez(mid, x1, x2) < x { lo = mid } else { hi = mid }
        }
        return bez((lo + hi) / 2, y1, y2)
    }
}

/// Lets a tick through only if the last one was at least 60 ms ago. A class so that noting the
/// time doesn't redraw the screen.
final class TickGate {
    private var last = Date.distantPast
    func pass() -> Bool {
        let now = Date()
        guard now.timeIntervalSince(last) >= 0.06 else { return false }
        last = now
        return true
    }
}

/// The slices as one picture in a layer that Core Animation rotates. The spin runs in the system's
/// render server, not in the app, so it stays smooth while the app plays ticks and haptics.
private struct SpinningWheel: UIViewRepresentable {
    let image: UIImage
    let rotation: Double
    let spin: SpinMotion?

    final class Host: UIView {
        let wheel = UIImageView()
        var running: UUID?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            wheel.contentMode = .scaleAspectFit
            addSubview(wheel)
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func layoutSubviews() {
            super.layoutSubviews()
            wheel.bounds = CGRect(origin: .zero, size: bounds.size)   // bounds and centre, never frame:
            wheel.center = CGPoint(x: bounds.midX, y: bounds.midY)    // the wheel is rotated
        }

        func rest(at degrees: Double) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            wheel.layer.setValue(degrees.truncatingRemainder(dividingBy: 360) * .pi / 180, forKeyPath: "transform.rotation.z")
            CATransaction.commit()
        }
    }

    func makeUIView(context: Context) -> Host {
        let host = Host()
        host.wheel.image = image
        host.rest(at: rotation)
        return host
    }

    func updateUIView(_ host: Host, context: Context) {
        if host.wheel.image !== image { host.wheel.image = image }
        guard let spin else {
            if host.running != nil {
                host.running = nil
                host.wheel.layer.removeAnimation(forKey: "spin")
            }
            host.rest(at: rotation)
            return
        }
        guard host.running != spin.id else { return }
        host.running = spin.id
        let turn = CABasicAnimation(keyPath: "transform.rotation.z")
        turn.fromValue = spin.from * .pi / 180
        turn.toValue = spin.to * .pi / 180
        turn.duration = spin.duration
        turn.timingFunction = CAMediaTimingFunction(controlPoints: 0.15, 0.85, 0.2, 1)   // same curve as SpinMotion
        host.rest(at: spin.to)                      // where it stays when the animation ends
        host.wheel.layer.add(turn, forKey: "spin")
    }
}

/// A slow twinkle: the sparkle grows, shrinks and dims on a loop. Still with Reduce Motion.
private struct Twinkle: ViewModifier {
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    // Read from the clock 15 times a second (2026-12-15): an endless animation redrew the whole
    // screen at the display's full speed for a few slow sparkles.
    func body(content: Content) -> some View {
        TimelineView(Beat(fps: 15, paused: reduceMotion || phase != .active)) { line in
            let t = line.date.timeIntervalSinceReferenceDate - delay
            let on = reduceMotion ? 1 : 0.5 - 0.5 * cos(t / 2.8 * 2 * .pi)
            content
                .scaleEffect(0.75 + 0.4 * on)
                .opacity(0.45 + 0.55 * on)
                .rotationEffect(.degrees(12 * on))
        }
    }
}

extension View {
    func twinkle(delay: Double) -> some View { modifier(Twinkle(delay: delay)) }
}

// MARK: - Tab icon

/// A wheel: circle, 10 slice lines and a small pointer on top. Drawn in a 28 pt box.
struct WheelGlyph: Shape {
    var slices = 10

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let s = min(rect.width, rect.height)
        let c = CGPoint(x: rect.midX, y: rect.midY + s * 0.06)
        let r = s * 0.40
        p.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        for i in 0..<slices {
            let a = Double(i) / Double(slices) * 2 * .pi
            p.move(to: CGPoint(x: c.x + 0.18 * r * cos(a), y: c.y + 0.18 * r * sin(a)))
            p.addLine(to: CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a)))
        }
        // Pointer: a small triangle above the rim, tip pointing down into the wheel.
        let top = c.y - r
        p.move(to: CGPoint(x: c.x - s * 0.09, y: top - s * 0.13))
        p.addLine(to: CGPoint(x: c.x + s * 0.09, y: top - s * 0.13))
        p.addLine(to: CGPoint(x: c.x, y: top + s * 0.04))
        p.closeSubpath()
        return p
    }
}

/// Only debug builds count as testing. TestFlight used to count too (sandbox receipt), but App
/// Review runs in the same sandbox, so reviewers would have seen the testing tools.
enum BuildInfo {
    /// The owner's own switch for TestFlight builds (2026-12-09): seven taps on Me's version line.
    /// Nothing on screen points to it, so reviewers and users never meet the testing tools.
    static let ownerKey = "goj.testing.on"

    /// True for an install from TestFlight: its receipt is the sandbox one.
    static let isTestFlight: Bool = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"

    static var isTesting: Bool {
        #if DEBUG
        // Store screenshots: `-debug.noTestingTools YES` hides the testing tools in a debug build.
        return !UserDefaults.standard.bool(forKey: "debug.noTestingTools")
        #else
        // TestFlight builds show the testing tools by themselves (owner asked five times for the
        // Quests reset arrow on their phone, 2026-12-09). App Store installs never do.
        return isTestFlight || UserDefaults.standard.bool(forKey: ownerKey)
        #endif
    }
}

/// The little point under Mei's speech bubble.
private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
