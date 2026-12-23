import Combine
import SwiftUI

// The Chore Wheel tab, built from the owner's design files (design/chore-wheel/Main.dc.html and
// Action.dc.html, 2026-12-07). Spin for a small chore, then do it now or later.
// 3 spins per window; the window's 30-minute countdown starts at its first spin.

/// Colours from the Chore Wheel design (owner's pick; outside the app's usual sky-blue family).
enum WheelColors {
    static let ink = Color(hex: 0x1A1A1A)
    // Our blue, not black (owner, 2026-12-17: the design's black pills were another app's look).
    static let button = Theme.action
    static let buttonOff = Color(hex: 0xAEBDF2)
    static let caption = Color(hex: 0x6E6E78)
    static let badgeOuter = Theme.action
    static let badgeInner = Color(hex: 0x5873E3)
    static let resultBand = Color(hex: 0xE8EDFE)
    static let resultIcon = Theme.action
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
        .padding(.horizontal, 20)
        .frame(height: 54)
        .background(Capsule().fill(.white).shadow(color: Color(hex: 0x2F8FE0).opacity(0.12), radius: 12, y: 5))
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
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
    @State private var wheelFrame = CGRect.zero       // where the wheel is on the screen
    @State private var won: SliceStart?               // the slice Mei takes off the wheel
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
                    BigTitle(lines: ["Spin", "with \(MeiName.shown)"])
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
            ChoreActionView(quest: quest, slice: won) { action = nil }
                .presentationBackground(.clear)      // the wheel is seen until Mei has taken the slice
        }
        #if DEBUG
        .onAppear { if FilmCue.name == "spin" { FilmCue.wait { startSpin() } } }
        #endif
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
                .readFrame { wheelFrame = $0 }
                .background { if spinning && !reduceMotion { SliceCatchWarmUp() } }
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
            Text(busy ? "Good luck!" : (spinsLeft > 0 ? (spinsLeft == 1 ? "Spin (1 left)" : "Spin (\(spinsLeft) left)") : "No spins left"))
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(.white)
                .frame(maxWidth: 342)
                .frame(height: 60)
                .background(Capsule().fill(!canSpin && !busy ? WheelColors.buttonOff : WheelColors.button))
                .shadow(color: Theme.action.opacity(0.28), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressScale())
        .disabled(!canSpin)
        .padding(.horizontal, 24)
    }

    private var refreshText: String {
        guard let at = store.wheelRefreshAt else { return "3 spins ready" }
        let secs = max(0, Int(at.timeIntervalSince(now).rounded(.up)))
        return "New spins in \(secs / 60):" + String(format: "%02d", secs % 60)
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
            let chore = chores[pick]
            func keep() -> WaitingQuest {
                chore.mine.map { store.keepMine($0) } ?? store.keepQuest(chore: chore.id, prize: HabitStore.wheelPrize)
            }
            guard reduceMotion || UIAccessibility.isVoiceOverRunning else {
                // Mei takes the slice off the wheel and it becomes the quest card (SliceCatch.swift).
                // The quest screen starts out clear, right on top of the wheel.
                won = SliceStart(chore: chore, wheel: wheelFrame)
                // On its own, after the changes above, or it would slide up with their animation.
                try? await Task.sleep(nanoseconds: 30_000_000)
                let quest = chore.mine.map { WaitingQuest(chore: -1, prize: $0.kind == .habit ? store.pawsPerHabit : HabitStore.wheelPrize, mine: $0) }
                    ?? WaitingQuest(chore: chore.id, prize: HabitStore.wheelPrize)
                var still = Transaction()
                still.disablesAnimations = true
                withTransaction(still) { action = quest }
                // Saved once the wheel is covered, so "1 waiting" does not pop up behind Mei; the
                // buttons work only after that (`SliceFX.saved`).
                try? await Task.sleep(for: .seconds(SliceFX.saved - 0.2))
                _ = keep()
                try? await Task.sleep(for: .seconds(0.4))
                zoomed = false
                catPose = .idle
                return
            }
            // Reduce Motion and VoiceOver: the cat comes back cheering ("Yay!"), then the action screen opens.
            won = nil
            let quest = keep()
            try? await Task.sleep(nanoseconds: 600_000_000)
            catPose = .cheer
            zoomed = false
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            catPose = .idle
            action = quest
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
                .overlay(Circle().strokeBorder(Theme.action, lineWidth: 1.6))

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
            SoftPaw().fill(Theme.action)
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
struct WheelSlices: View, Equatable {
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
                Self.draw(chore, in: c)
            }
        }
    }

    /// One slice, pointing up from (170, 170).
    static func draw(_ chore: Chore, in c: GraphicsContext) {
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
    /// Test animations: plays Quest done with this many paws gold before, and saves nothing.
    var demo: Int? = nil
    /// From the wheel: Mei brings the winning slice, and it turns into the card (`SliceCatch.swift`).
    var slice: SliceStart? = nil
    let onClose: () -> Void

    @EnvironmentObject private var store: HabitStore
    @State private var checked = false
    @State private var earned = 0
    @State private var buttonsEnd: CGFloat = 0        // the bottom of the buttons on the screen
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // Quest done and All quests done (QuestDone.swift).
    @AppStorage("goj.questsDone.day") private var questsDoneDay = ""
    @State private var fxStart: Date?
    @State private var goldBefore = 0
    @State private var goldAfter = 0
    @State private var allDone = false
    @State private var skipAt: Double?
    @State private var cardFrame: CGRect = .zero
    @State private var paws: [Int: CGRect] = [:]
    @State private var played: Set<Int> = []
    @State private var closing = false
    @State private var catchStart: Date?
    @State private var catchSkip: Double?
    @State private var heldSteps = 0                  // debug stills
    @State private var caught = false                 // it is over: the screen stands by itself

    private var catching: Bool { slice != nil && !reduceMotion && !caught }

    private var chore: Chore { quest.mine.map { Chore(mine: $0, number: 0) } ?? Chore.at(quest.chore) }
    /// A habit from your list always pays its own paws; quests and jar notes only the first three a day.
    private var pays: Bool { checked ? earned > 0 : (quest.mine?.kind == .habit || store.questPays()) }
    private var from: String? {
        switch quest.mine?.kind {
        case .habit: return "From your habits"
        case .note: return "From \(MeiName.shown)'s jar"
        case nil: return nil
        }
    }
    private var prizeWords: String { pays ? "+\(checked ? earned : quest.prize) paws" : "Just for fun. Paws are back tomorrow." }

    var body: some View {
        TimelineView(Beat(fps: 60, paused: (fxStart == nil || closing) && !catching)) { tl in
            let t = fxStart.map { tl.date.timeIntervalSince($0) } ?? -1
            let c = catching ? held ?? max(0, tl.date.timeIntervalSince(catchStart ?? tl.date)) : -1
            screen(t, c)
                .onChange(of: Int(max(0, t) * 60)) { _, _ in tick(t) }
                .onChange(of: Int(max(0, c) * 60)) { _, _ in catchTick(c) }
        }
        .onAppear {
            if catching {
                Haptics.prepareType()
                catchStart = Date()
                shown = true
                #if DEBUG
                if FilmCue.name == "slice" { FilmCue.wait { heldSteps += 1 } }
                #endif
                return
            }
            withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(response: 0.55, dampingFraction: 0.58).delay(0.4)) {
                shown = true
            }
        }
    }

    private var liveGold: Int { demo ?? min(store.paidQuests(), HabitStore.paidQuestsPerDay) }

    /// `-debug.sliceAt 1.3` holds one instant of Mei's catch; with `-debug.play slice` each cue is 0.15 s later.
    private var held: Double? {
        #if DEBUG
        let at = UserDefaults.standard.double(forKey: "debug.sliceAt")
        return at > 0 ? at + 0.15 * Double(heldSteps) : nil
        #else
        return nil
        #endif
    }

    /// The touches you feel while Mei brings the slice, and its end.
    private func catchTick(_ t: Double) {
        guard catching, held == nil else { return }
        for (i, at) in SliceFX.haptics.enumerated() where t >= at && t < at + 0.25 && catchSkip == nil && !played.contains(100 + i) {
            played.insert(100 + i)
            Haptics.typeTick()
            Haptics.prepareType()
        }
        if t >= (catchSkip.map { max(SliceFX.saved, $0 + 0.5) } ?? SliceFX.length) { caught = true }
    }

    /// The stage of 402 x 874 on this screen: its scale and its corner, in screen points.
    private func stage(_ g: CGRect) -> (k: Double, x: Double, y: Double) {
        let k = min(g.width / 402, g.height / 874)
        return (k, g.minX + (g.width - 402 * k) / 2, g.minY + (g.height - 874 * k) / 2)
    }

    private func catchFX(_ t: Double, on s: (k: Double, x: Double, y: Double)) -> SliceFX? {
        guard let slice, catching, t >= 0 else { return nil }
        return SliceFX(t: t, skipAt: catchSkip,
                       centre: CGPoint(x: (slice.wheel.midX - s.x) / s.k, y: (slice.wheel.midY - s.y) / s.k),
                       unit: slice.wheel.width / 380 * 310 / 300 / s.k)
    }

    @ViewBuilder private func screen(_ t: Double, _ caughtAt: Double) -> some View {
        let q: QuestFX? = fxStart == nil ? nil : QuestFX(t: t, fun: goldAfter == goldBefore)
        let a: AllDoneFX? = allDone && t >= 1.0 ? AllDoneFX(t: t - 1.0, skipAt: skipAt) : nil
        let chrome = a?.chrome ?? 1
        GeometryReader { geo in
            let cardWidth = max(0, min(340, geo.size.width - 44))
            let f = geo.frame(in: .global), inset = geo.safeAreaInsets
            let s = stage(CGRect(x: f.minX - inset.leading, y: f.minY - inset.top, width: f.width + inset.leading + inset.trailing,
                                 height: f.height + inset.top + inset.bottom))
            let c = catchFX(caughtAt, on: s)
            let place = CGPoint(x: (cardFrame.midX - s.x) / s.k, y: (cardFrame.midY - s.y) / s.k)
            let look = c?.cardLook(), title = c?.title()
            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    HStack {
                        Button { onClose() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(WheelColors.ink)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Close")
                        Spacer()
                    }
                    .overlay {
                        QuestPill(gold: q.map { $0.landed ? goldAfter : goldBefore } ?? liveGold,
                                  landing: q?.landed == true ? goldAfter - 1 : nil, fx: q, all: a) { i, f in
                            if paws[i] != f { paws[i] = f }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                    .opacity(c?.topRow ?? 1)

                    BigTitle(lines: ["\(MeiName.shown) picked", "this one!"])
                        .shadow(color: Color(hex: 0x2F45A8).opacity(0.3), radius: 6, x: 0, y: 2)
                        .padding(.top, 4)
                        .opacity(chrome * (title?.alpha ?? 1))
                        .scaleEffect(title?.scale ?? 1)
                        .offset(y: title?.y ?? 0)
                        .accessibilityAddTraits(.isHeader)

                    card(q)
                        .dynamicTypeSize(...(geo.size.height < 700 ? DynamicTypeSize.large : .xxLarge))     // the buttons must stay on the screen
                        .frame(width: cardWidth)
                        // Pops in: drops from a bigger tilt and settles at -2°.
                        .scaleEffect(shown || reduceMotion ? 1 : 0.4)
                        .rotationEffect(.degrees(shown || reduceMotion ? 0 : -14))
                        .offset(y: shown || reduceMotion ? 0 : 40)
                        .opacity(shown ? 1 : 0)
                        // From the wheel: the slice Mei tossed turns over into it.
                        .scaleEffect(x: look?.x ?? 1, y: look?.y ?? 1)
                        .rotationEffect(.degrees(look?.rot ?? 0))
                        .offset(c.map { cardOffset($0, place, s.k) } ?? .zero)
                        .opacity(look?.alpha ?? 1)
                        .background(GeometryReader { g in
                            Color.clear
                                .onAppear { cardFrame = g.frame(in: .global) }
                                .onChange(of: g.frame(in: .global)) { _, f in if q == nil { cardFrame = f } }
                        })
                        // Quest done: the card shrinks, rises and turns edge-on, then the stamp takes over.
                        .scaleEffect(x: (q?.cardFlip ?? 1) * (q?.cardScale ?? 1), y: q?.cardScale ?? 1)
                        .offset(y: (q?.rise ?? 0) * geo.size.width / 402)
                        .opacity(q?.cardShown ?? true ? 1 : 0)
                        .padding(.top, geo.size.height < 700 ? 20 : 52)

                    VStack(spacing: 16) {
                        Button(action: markDone) {
                            Text(checked && fxStart == nil ? (earned > 0 ? "Nice work! +\(earned) paws" : "Nice work!") : "I did it!")
                                .font(Theme.font(20, .heavy, scales: false))
                                .foregroundStyle(.white)
                                .frame(width: 276, height: 60)
                                .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x7C95F6), Theme.action], startPoint: .top, endPoint: .bottom)))
                                .shadow(color: Theme.action.opacity(0.3), radius: 12, x: 0, y: 6)
                        }
                        .buttonStyle(PressScale())
                        .opacity(c?.button(0).alpha ?? 1)
                        .offset(y: c?.button(0).y ?? 0)
                        Button { onClose() } label: {
                            Text("Save for later")
                                .font(Theme.font(18, .heavy, scales: false))
                                .foregroundStyle(Theme.action)
                                .frame(width: 276, height: 56)
                                .background(Capsule().fill(.white))
                                .shadow(color: Color(hex: 0x2F8FE0).opacity(0.08), radius: 10, x: 0, y: 4)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(PressScale())
                        .disabled(checked)
                        .opacity(c?.button(1).alpha ?? 1)
                        .offset(y: c?.button(1).y ?? 0)
                    }
                    .padding(.top, geo.size.height < 700 ? 34 : 70)
                    .offset(y: shown || reduceMotion ? 0 : 30)
                    .opacity(shown ? 1 : 0)
                    .animation((reduceMotion ? Animation.easeOut(duration: 0.25) : .easeOut(duration: 0.4)).delay(0.7), value: shown)
                    .opacity(chrome)
                    .background {
                        GeometryReader { box in
                            Color.clear
                                .onAppear { buttonsEnd = box.frame(in: .global).maxY }
                                .onChange(of: box.frame(in: .global).maxY) { buttonsEnd = box.frame(in: .global).maxY }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .allowsHitTesting(c?.canTap ?? true)
        }
        .background { sky(caughtAt) }
        .overlay(alignment: .bottom) { catPeek(sink: catching ? catchFX(caughtAt, on: (1, 0, 0))?.peekSink ?? 160 : a?.peek ?? 0) }
        .overlay { if catching { catchLayer(caughtAt) } }
        .overlay { fxLayer(q, a) }
    }

    /// The flying card's way from its place on the page.
    private func cardOffset(_ c: SliceFX, _ place: CGPoint, _ k: Double) -> CGSize {
        guard c.tossed, c.skipped == 0, let mei = c.mei() else { return .zero }
        let s = c.slice(mei), p = c.flight(from: CGPoint(x: s.hold.x, y: s.hold.y - 47 * s.scale), to: place)
        return CGSize(width: (p.x - place.x) * k, height: (p.y - place.y) * k)
    }

    /// The page's sky. From the wheel it opens as a circle out of the gap the slice left; before that
    /// the wheel is seen through a little shade.
    private func sky(_ t: Double) -> some View {
        ZStack {
            if catching {
                GeometryReader { g in
                    let f = g.frame(in: .global), s = stage(f)
                    if let c = catchFX(t, on: s) {
                        ZStack {
                            Color(hex: 0x22337F).opacity(c.dim)
                            background.mask {
                                Circle()
                                    .frame(width: 2 * c.worldRadius * s.k, height: 2 * c.worldRadius * s.k)
                                    .position(x: c.centre.x * s.k + s.x - f.minX, y: (c.centre.y - 110 * c.unit) * s.k + s.y - f.minY)
                            }
                        }
                    }
                }
                .ignoresSafeArea()
            } else {
                background
            }
        }
        .accessibilityHidden(true)
    }

    /// Mei and the slice, over the page. A tap skips to the card.
    private func catchLayer(_ t: Double) -> some View {
        GeometryReader { g in
            let f = g.frame(in: .global), s = stage(f)
            if let c = catchFX(t, on: s) {
                SliceCatchScene(fx: c, chore: chore, card: CGPoint(x: (cardFrame.midX - s.x) / s.k, y: (cardFrame.midY - s.y) / s.k))
                    .scaleEffect(s.k, anchor: .topLeading)
                    .offset(x: s.x - f.minX, y: s.y - f.minY)
                    .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                    .contentShape(Rectangle())
                    .onTapGesture { if catchSkip == nil, c.t > 0.3 { catchSkip = c.t } }
                    .allowsHitTesting(!c.canTap)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// The stamp in flight, and All quests done on its 402 x 874 stage, over the whole screen.
    private func fxLayer(_ q: QuestFX?, _ a: AllDoneFX?) -> some View {
        GeometryReader { g in
            let o = g.frame(in: .global).origin
            let k = min(g.size.width / 402, g.size.height / 874)
            let ox = (g.size.width - 402 * k) / 2, oy = (g.size.height - 874 * k) / 2
            let local = { (r: CGRect) in CGPoint(x: r.midX - o.x, y: r.midY - o.y) }
            ZStack(alignment: .topLeading) {
                if let q, q.stampShown {
                    let from = local(cardFrame)
                    let to = paws[max(0, goldAfter - 1)].map(local) ?? from
                    let s = q.stamp(from: from, to: to, k: k, pawSize: QuestPill.paw)
                    Image("QuestStamp").resizable()
                        .frame(width: s.size, height: s.size)
                        .scaleEffect(x: q.stampFlip * s.sx, y: s.sy)
                        .rotationEffect(.degrees(-s.rot))
                        .shadow(color: Color(hex: 0x2A3A8C).opacity(s.size > 26 ? 0.22 : 0), radius: 4, x: 0, y: 3.3)
                        .opacity(s.alpha)
                        .position(s.p)
                }
                if let a {
                    let stage = { (r: CGRect) in CGPoint(x: (r.midX - o.x - ox) / k, y: (r.midY - o.y - oy) / k) }
                    let mei = MeiAQ(t: a.shownT)
                    let badge = a.badge(mei)
                    ZStack(alignment: .topLeading) {
                        MeiAQView(coat: GojCoat.current, m: mei, badge: badge)
                            .compositingGroup()
                            .scaleEffect(1 - 0.04 * a.groupFade, anchor: UnitPoint(x: mei.feet.x / 402, y: 650 / 874))
                            .offset(y: 3.3 * a.groupFade)
                            .opacity(a.groupAlpha)
                        ForEach(0..<3, id: \.self) { i in
                            if let r = paws[i], let p = a.paw(i, from: stage(r), size: QuestPill.paw / k) {
                                Image("QuestPawFloat").resizable()
                                    .frame(width: p.size, height: p.size)
                                    .rotationEffect(.degrees(-p.rot))
                                    .opacity(p.alpha)
                                    .position(p.p)
                            }
                        }
                        if let badge, !badge.held { QuestBadgeView(b: badge) }
                        Text("Three quests. Nice work.")
                            .font(Theme.font(24, .black, scales: false))
                            .foregroundStyle(Theme.inkSlate)
                            .fixedSize()
                            .opacity(a.lineAlpha)
                            .position(x: 201, y: a.lineY)
                    }
                    .frame(width: 402, height: 874, alignment: .topLeading)
                    .scaleEffect(k, anchor: .topLeading)
                    .offset(x: ox, y: oy)
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .onTapGesture {
                // A tap ends All quests done sooner.
                if let start = fxStart, allDone, skipAt == nil {
                    let u = Date().timeIntervalSince(start) - 1.0
                    if u >= 0, u < AllDoneFX.length { skipAt = u }
                }
            }
            .allowsHitTesting(a != nil)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// The touches you feel, and closing the screen when it is all over.
    private func tick(_ t: Double) {
        guard fxStart != nil, !closing else { return }
        func once(_ id: Int, _ at: Double, _ now: Double) {
            guard now >= at, now < at + 0.25, !played.contains(id) else { return }
            played.insert(id)
            Haptics.typeTick()
            Haptics.prepareType()
        }
        let q = QuestFX(t: t, fun: goldAfter == goldBefore)
        for (i, at) in q.haptics.enumerated() { once(i, at, t) }
        if allDone {
            let u = t - 1.0
            for (i, at) in AllDoneFX.haptics.enumerated() where skipAt.map({ at < $0 }) ?? true { once(10 + i, at, u) }
            if u >= AllDoneFX(t: u, skipAt: skipAt).end + 0.3 { close() }
        } else if t >= q.length + 0.25 {
            close()
        }
    }

    private func close() {
        guard !closing else { return }
        closing = true
        onClose()
    }

    private var background: some View {
        ZStack(alignment: .top) {
            WheelColors.sky([(0x86A2F8, 0), (0x6C8CF5, 0.22), (0x93ABF9, 0.42), (0xD3DDFD, 0.62), (0xFFFFFF, 0.80)])
            ZStack {
                SVGShape(d: "M0 80 L150 160 L60 520 L0 520 Z", viewBox: CGRect(x: 0, y: 0, width: 390, height: 520)).fill(.white)
                SVGShape(d: "M390 0 L390 160 L300 520 L230 520 Z", viewBox: CGRect(x: 0, y: 0, width: 390, height: 520)).fill(.white)
            }
            .frame(height: 520)
            .opacity(0.22)
            .padding(.top, 140)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func card(_ q: QuestFX?) -> some View {
        HStack(spacing: 14) {
            SVGShape(d: chore.icon, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                .stroke(chore.ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                .frame(width: 26, height: 26)
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(chore.fill))
            VStack(alignment: .leading, spacing: 5) {
                Text((from ?? "2 minute quest").uppercased())
                    .font(Theme.font(12, .black))
                    .foregroundStyle(Theme.muted)
                Text(chore.sentence)
                    .font(Theme.font(19, .heavy))
                    .foregroundStyle(WheelColors.ink)
                    .fixedSize(horizontal: false, vertical: true)
                QuestPrize(pays: pays, words: prizeWords)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ZStack {
                if let q {
                    // Quest done: the blue disc grows over the ring, the check draws on, a small pop.
                    Circle().strokeBorder(Color(hex: 0xD5DCEB), lineWidth: 2.5)
                    Circle().fill(Theme.action).scaleEffect(q.tickFill)
                    SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .trim(from: 0, to: q.tickCheck)
                        .stroke(.white, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 18)
                } else if checked {
                    Circle().fill(Color(hex: 0x2FBF71))
                    SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(.white, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 18)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Circle().strokeBorder(Color(hex: 0xD5DCEB), lineWidth: 2.5)
                }
            }
            .frame(width: 30, height: 30)
            .scaleEffect(q?.tickPop ?? 1)
            .accessibilityHidden(true)
        }
        .padding(.leading, 16)
        .padding(.trailing, 18)
        .padding(.vertical, 16)
        // A plain white card that stands straight (owner, 2026-12-17: a tilted pastel card with a thick
        // white edge was another app's look).
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white)
            .shadow(color: Color(hex: 0x2F8FE0).opacity(0.14), radius: 18, x: 0, y: 10))
        .overlay(alignment: .topLeading) { sparkle(30, delay: 0.5).offset(x: -6, y: -18) }
        .overlay(alignment: .bottomTrailing) {
            ZStack(alignment: .bottomTrailing) {
                sparkle(22, delay: 1.1).offset(x: -56, y: 44)
                sparkle(40, delay: 0.8).offset(x: -8, y: 40)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(from.map { "\($0). " } ?? "")\(chore.sentence). \(prizeWords) \(checked ? "Done" : "Not done yet")")
    }

    private func sparkle(_ size: CGFloat, delay: Double) -> some View {
        SVGShape(d: sparklePath, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .fill(.white)
            .frame(width: size, height: size)
            .twinkle(delay: delay)
            .scaleEffect(shown ? 1 : 0.01)
            .animation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.6 + delay * 0.4), value: shown)
            .accessibilityHidden(true)
    }

    /// The owner's cat_peek.png, peeking up from the bottom edge (design: 330 pt wide, 30 pt from the left).
    /// PeekCat adds the blink and the tap blush on top of the same picture.
    private func catPeek(sink: Double) -> some View {
        // He runs to the very bottom of the screen, under the home indicator (owner, 2026-12-11):
        // on a coloured coat the picture's straight bottom edge showed as a cut above a white band.
        // On a small phone, or with a long chore, the cat is smaller and sits lower, so the ears never
        // cover the buttons (2026-12-16).
        GeometryReader { box in
            let end = box.frame(in: .global).maxY
            let width: CGFloat = end < 700 ? 240 : 330
            let ears = end - width * 560 / 700
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                PeekCat()
                    .frame(width: width)
                    .offset(y: max(6, buttonsEnd + 14 - ears) + sink / 160 * (end - ears + 20))   // All quests done: out of view
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func markDone() {
        guard !checked else { return }
        let before = liveGold
        // Saved at the tap, not when the screen closes a second later.
        if demo != nil {
            earned = quest.prize
        } else {
            earned = quest.mine == nil ? store.finishQuest(quest, name: chore.sentence) : store.finishMine(quest)
        }
        let after = demo.map { min(HabitStore.paidQuestsPerDay, $0 + 1) } ?? min(store.paidQuests(), HabitStore.paidQuestsPerDay)
        goldBefore = before
        goldAfter = after
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.25)) { checked = true }
            Haptics.typeTick()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                onClose()
            }
            return
        }
        checked = true
        // All quests done once a day, when this quest lands the third paw.
        let today = HabitStore.dayKey(Date())
        if before == HabitStore.paidQuestsPerDay - 1, after == HabitStore.paidQuestsPerDay,
           demo != nil || questsDoneDay != today {
            allDone = true
            if demo == nil { questsDoneDay = today }
        }
        Haptics.prepareType()
        fxStart = Date()
    }
}

/// Test animations: the wheel standing still, then Mei takes its top slice. Nothing is saved.
struct SliceCatchDemo: View {
    var onClose: () -> Void
    @State private var wheel = CGRect.zero
    @State private var on = false
    private let chores = Chore.wheel()

    var body: some View {
        ZStack {
            ChoreBackground()
            WheelStack(chores: chores, image: nil, rotation: 0, spin: nil)
                .scaleEffect(0.86)
                .frame(width: 380 * 0.86, height: 380 * 0.86)
                .readFrame { wheel = $0 }
            if on {
                ChoreActionView(quest: WaitingQuest(chore: chores[0].id, prize: 5), demo: 1,
                                slice: SliceStart(chore: chores[0], wheel: wheel), onClose: onClose)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(0.8))
            on = true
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
