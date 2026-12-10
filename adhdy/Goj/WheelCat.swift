import SwiftUI

/// What the Chore Wheel asks of the cat beside it.
enum WheelCatPose {
    case idle      // standing by the wheel, paw on the rim
    case reach     // winding up, just before the spin
    case push      // giving the wheel its push
    case cheer     // the spin landed
    case wow       // a big Lucky Paw prize (20 paws)
}

/// The cat standing at the wheel's lower left with its speech bubble (owner, 2026-12-08; behaviour
/// from design/chore-wheel/Spin.dc.html, art in design/chore-wheel/spin-cat). Laid out on the
/// wheel stage's 390 x 310 pt square. Ten frames of the same size sit on top of each other and
/// only their opacity changes, so every frame is loaded up front.
/// Idle: gentle sway, and now and then a blink, a glance at the wheel, a look away or an ear twitch.
/// Tap ("Pet the cat"): shy faces, a wiggle, three hearts. `away` slides it off to the left.
struct WheelCat: View {
    var pose: WheelCatPose
    /// Slid off to the left and faded, while the wheel is zoomed.
    var away: Bool
    /// Stops the idle timers while something covers the wheel (the action screen).
    var paused: Bool
    // Used by the Lucky Paw card; the wheel leaves these alone.
    /// What the bubble says while idle (nil: "Let's spin!").
    var line: String? = nil
    /// Looking at the card: shows the glance frame while idle.
    var watching = false
    var catWidth: CGFloat = 160
    var catOrigin = CGPoint(x: 4, y: 138)
    var bubbleOrigin = CGPoint(x: 22, y: 82)
    var bubbleSize: CGFloat = 17
    var stageHeight: CGFloat = 310

    private var catHeight: CGFloat { catWidth * 159 / 160 }

    enum Face: String, CaseIterable {
        case stand = "Stand", blink = "Blink", lookW = "LookW", lookU = "LookU", ear = "Ear",
             shy = "Shy", shy2 = "Shy2", reach = "Reach", push = "Push", cheer = "Cheer", wow = "Wow"
        var asset: String { "SpinCat" + rawValue }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var face: Face = .stand
    @State private var faceTask: Task<Void, Never>?
    @State private var onScreen = false
    @State private var pets = 0
    @State private var ears = 0
    @State private var petStart: Date?       // drives the wiggle and the hearts
    @State private var hopStart: Date?       // drives the cheer hop
    @State private var swayStart = Date()

    private var active: Bool { onScreen && !paused && scenePhase == .active }
    private var isShy: Bool { face == .shy || face == .shy2 }

    private var shown: Face {
        switch pose {
        case .idle: return watching && !isShy ? .lookW : face
        case .reach: return .reach
        case .push: return .push
        case .cheer: return .cheer
        case .wow: return .wow
        }
    }

    private var bubble: String {
        switch pose {
        case .cheer: return "Yay!"
        case .wow: return "Whoa!"
        case .idle: return isShy ? "Hehe~ stop it!" : (line ?? "Let's spin!")
        case .reach, .push: return "Wheee!"
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Button(action: pet) {
                // Sway, wiggle, hop and hearts need frames; with Reduce Motion nothing moves.
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !active || reduceMotion || away)) { tl in
                    let m = motion(at: tl.date)
                    ZStack(alignment: .topLeading) {
                        frames
                            .rotationEffect(.degrees(m.rotation), anchor: .bottom)
                            .scaleEffect(x: m.scaleX, y: m.scaleY, anchor: .bottom)
                            .offset(y: m.lift)
                        hearts(at: tl.date)
                    }
                }
                .frame(width: catWidth, height: catHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(NoPressDim())
            .accessibilityLabel("Pet the cat")
            .opacity(away && !reduceMotion ? 0 : 1)
            .animation(.easeInOut(duration: 0.45), value: away)
            .offset(x: away && !reduceMotion ? -240 : 0)
            .animation(.timingCurve(0.5, 0, 0.3, 1, duration: 0.7), value: away)
            .offset(x: catOrigin.x, y: catOrigin.y)

            speechBubble
                .offset(x: bubbleOrigin.x, y: bubbleOrigin.y)
        }
        .frame(width: 390, height: stageHeight, alignment: .topLeading)
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false; faceTask?.cancel(); face = .stand }
        .onChange(of: pose) { _, new in
            if new != .idle { faceTask?.cancel(); face = .stand }
            if new == .cheer || new == .wow, !reduceMotion { hopStart = Date() }
        }
        // The idle loop runs only while the wheel is on screen and the app is in front.
        .task(id: active) {
            guard active else { return }
            await idleLoop()
        }
    }

    // MARK: Faces

    /// Home's Goj from parts, in his coat (owner said yes, 2026-12-10), in place of the ten
    /// `SpinCat*` pictures: each of their faces becomes eyes and an act.
    private var frames: some View {
        let look: (GojHomeRig.Eyes, GojHomeRig.Act) = {
            switch shown {
            case .stand, .ear: return (.open, .stand)
            case .blink: return (.closed, .stand)
            case .lookW: return (.lookR, .stand)
            case .lookU: return (.lookL, .stand)
            case .shy: return (.happy, .stand)
            case .shy2: return (.wink, .stand)
            case .reach: return (.wide, .stretch)
            case .push: return (.happy, .cheer(1))
            case .cheer: return (.happy, .cheer(0))
            case .wow: return (.sparkle, .surprised)
            }
        }()
        return GojHomeRig(eyes: look.0, act: look.1, happy: isShy, earTwitch: ears, moving: active && !away)
            .frame(width: catWidth, height: catHeight)
            .onChange(of: face) { _, new in if new == .ear { ears += 1 } }
    }

    /// Every 2–4.2 s, if the cat is just standing there, play one small action.
    private func idleLoop() async {
        while !Task.isCancelled {
            let wait = Double.random(in: 2.0...4.2)
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            guard !Task.isCancelled, pose == .idle, face == .stand, !away else { continue }
            switch Double.random(in: 0..<1) {
            case ..<0.50: show([(.blink, 0.14)])
            case ..<0.62: show([(.blink, 0.12), (.stand, 0.16), (.blink, 0.12)])
            case ..<0.78: show([(.lookW, 1.3)])
            case ..<0.90: show([(.lookU, 1.1)])
            default:      show([(.ear, 0.32)])
            }
        }
    }

    /// Plays faces in order, each for its time, then goes back to standing. A new call replaces the old one.
    private func show(_ steps: [(Face, Double)]) {
        faceTask?.cancel()
        faceTask = Task { @MainActor in
            for (f, seconds) in steps {
                face = f
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                if Task.isCancelled { return }
            }
            face = .stand
        }
    }

    // MARK: Petting

    private func pet() {
        guard pose == .idle, !away else { return }      // ignored while spinning
        Haptics.tap()
        pets += 1
        show([(.shy, 0.9), (.shy2, 0.9)])
        guard !reduceMotion else { return }
        let start = Date()
        petStart = start                                 // restarts the wiggle and the hearts
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.65) {
            if petStart == start { petStart = nil }
        }
    }

    // MARK: Motion

    private struct Motion {
        var rotation = 0.0, scaleX = 1.0, scaleY = 1.0, lift = 0.0
    }

    private static let wiggleDuration = 0.7
    private static let wiggleRot: [(Double, Double)] = [(0, 0), (0.2, -5), (0.45, 4), (0.7, -2), (1, 0)]
    private static let wiggleX: [(Double, Double)] = [(0, 1), (0.2, 1.05), (0.45, 0.98), (0.7, 1.02), (1, 1)]
    private static let wiggleY: [(Double, Double)] = [(0, 1), (0.2, 0.94), (0.45, 1.03), (0.7, 0.98), (1, 1)]
    private static let hopDuration = 0.6
    private static let hopY: [(Double, Double)] = [(0, 0), (0.25, 0), (0.55, -26), (0.8, 0), (1, 0)]
    private static let hopX: [(Double, Double)] = [(0, 1), (0.25, 1.06), (0.55, 0.97), (0.8, 1.04), (1, 1)]
    private static let hopH: [(Double, Double)] = [(0, 1), (0.25, 0.92), (0.55, 1.04), (0.8, 0.96), (1, 1)]

    private func motion(at now: Date) -> Motion {
        guard !reduceMotion else { return Motion() }
        if pose == .cheer || pose == .wow, let hopStart {
            let p = now.timeIntervalSince(hopStart) / Self.hopDuration
            guard p < 1 else { return Motion() }
            return Motion(scaleX: Keyframes.value(p, Self.hopX), scaleY: Keyframes.value(p, Self.hopH),
                          lift: Keyframes.value(p, Self.hopY))
        }
        guard pose == .idle else { return Motion() }
        if isShy, let petStart {
            let p = now.timeIntervalSince(petStart) / Self.wiggleDuration
            guard p < 1 else { return Motion() }
            let side: Double = pets % 2 == 1 ? 1 : -1       // wiggles the other way every other pet
            return Motion(rotation: side * Keyframes.value(p, Self.wiggleRot),
                          scaleX: Keyframes.value(p, Self.wiggleX), scaleY: Keyframes.value(p, Self.wiggleY))
        }
        // Gentle sway: a 2.8 s breath with a 1° lean.
        let s = 0.5 - 0.5 * cos(now.timeIntervalSince(swayStart) / 2.8 * 2 * .pi)
        return Motion(rotation: -1 * s, scaleX: 1 + 0.015 * s, scaleY: 1 + 0.03 * s)
    }

    // MARK: Hearts

    // Left x in the cat's frame, size in pt, delay in s.
    private static let heartSpots: [(CGFloat, CGFloat, Double)] = [(28, 22, 0), (68, 30, 0.12), (112, 20, 0.24)]
    private static let floatY: [(Double, Double)] = [(0, 10), (0.2, -8), (1, -80)]
    private static let floatScale: [(Double, Double)] = [(0, 0.5), (0.2, 1.1), (1, 0.9)]
    private static let floatOpacity: [(Double, Double)] = [(0, 0), (0.2, 1), (1, 0)]

    @ViewBuilder
    private func hearts(at now: Date) -> some View {
        if !reduceMotion, let petStart {
            let t = now.timeIntervalSince(petStart)
            ForEach(Self.heartSpots.indices, id: \.self) { i in
                let spot = Self.heartSpots[i]
                let p = (t - spot.2) / 1.3
                if p > 0, p < 1 {
                    GojHeart()
                        .frame(width: spot.1, height: spot.1 * 50 / 64)
                        .scaleEffect(Keyframes.value(p, Self.floatScale))
                        .opacity(Keyframes.value(p, Self.floatOpacity))
                        .offset(x: spot.0 * catWidth / 160, y: 4 + CGFloat(Keyframes.value(p, Self.floatY)))
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    // MARK: Bubble

    private var speechBubble: some View {
        Text(bubble)
            .font(Theme.font(bubbleSize, .black, scales: false))
            .foregroundStyle(Color(hex: 0x1C1C1E))
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
            .overlay(alignment: .bottomLeading) {
                BubbleTail().fill(.white)
                    .frame(width: 18, height: 12)
                    .offset(x: 34, y: 10)
            }
            .shadow(color: Color(hex: 0x143C78, opacity: 0.18), radius: 6, x: 0, y: 4)
            .scaleEffect(away && !reduceMotion ? 0.6 : 1, anchor: UnitPoint(x: 0.3, y: 1))
            .opacity(away && !reduceMotion ? 0 : 1)
            .animation(.easeOut(duration: 0.22), value: away)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.6), value: bubble)
            .accessibilityLabel("The cat says: \(bubble)")
    }
}

/// The bubble's little tail, pointing down to the cat.
private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 4 / 18, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Action screen cat

/// The peeking cat on "Time to take action!": the owner's cat_peek.png, with a blink every few
/// seconds and a deep blush for 2 s when tapped (art in design/chore-wheel/cat-frames).
struct PeekCat: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var onScreen = false
    @State private var eyesShut = false
    @State private var blushing = false
    @State private var blushEnds = Date.distantPast

    private var active: Bool { onScreen && scenePhase == .active }

    private var shown: String {
        if blushing { return eyesShut ? "PeekBlushBlink" : "PeekBlush" }
        return eyesShut ? "PeekBlink" : "CatPeek"
    }

    private static let frames = ["CatPeek", "PeekBlink", "PeekBlush", "PeekBlushBlink"]

    var body: some View {
        Button(action: blush) {
            ZStack {
                ForEach(Self.frames, id: \.self) { name in
                    Image(name)
                        .resizable().gojCoat()
                        .scaledToFit()
                        .opacity(name == shown ? 1 : 0)
                }
            }
            // The ears stay out of the touch area so they can't take taps meant for the buttons above.
            .contentShape(Rectangle().inset(by: 20).offset(y: 20))
        }
        .buttonStyle(NoPressDim())
        .accessibilityLabel("Pet the cat")
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false }
        .task(id: active) {
            guard active else { return }
            await blinkLoop()
        }
    }

    /// Every 2.2–4.4 s a 0.14 s blink; 15% of the time two in a row.
    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(Double.random(in: 2.2...4.4) * 1_000_000_000))
            if Task.isCancelled { break }
            await blink()
            if Double.random(in: 0..<1) < 0.15 {
                try? await Task.sleep(nanoseconds: 160_000_000)
                if Task.isCancelled { break }
                await blink()
            }
        }
        eyesShut = false
    }

    private func blink() async {
        eyesShut = true
        try? await Task.sleep(nanoseconds: 140_000_000)
        eyesShut = false
    }

    /// Deep blush for 2 s; another tap starts the 2 s again.
    private func blush() {
        Haptics.tap()
        blushing = true
        let end = Date().addingTimeInterval(2)
        blushEnds = end
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if blushEnds == end { blushing = false }
        }
    }
}
