import SwiftUI

/// The cat peeking up from behind the tab bar on Home (owner's design, design/chore-wheel/Home.dc.html).
/// Seven face frames of the same size sit on top of each other and only their opacity changes, so
/// every frame is loaded up front and a swap never flickers.
/// Idle: breathes and now and then blinks, looks around, twitches an ear or gets sleepy.
/// Tap ("Pet the cat"): happy face, a hop and three floating hearts.
struct HomeCat: View {
    var width: CGFloat

    enum Face: String, CaseIterable {
        case idle, blink, sleepy, lookL, lookR, ear, happy
        var asset: String { "Cat" + rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
    }

    /// The frames are 700 x 436.
    static let aspect: CGFloat = 436.0 / 700.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var face: Face = .idle
    @State private var faceTask: Task<Void, Never>?
    @State private var onScreen = false
    @State private var petStart: Date?       // drives the hop and the hearts
    @State private var pets = 0

    private var active: Bool { onScreen && scenePhase == .active }
    private var scale: CGFloat { width / 300 }      // the design draws the cat 300 pt wide

    var body: some View {
        Button(action: pet) {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !active || reduceMotion)) { tl in
                let now = tl.date
                ZStack(alignment: .topLeading) {
                    frames
                        .scaleEffect(x: bodyScale(at: now).width, y: bodyScale(at: now).height, anchor: .bottom)
                        .offset(y: hopLift(at: now))
                    hearts(at: now)
                }
            }
            .frame(width: width, height: width * Self.aspect)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Pet the cat")
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false; faceTask?.cancel(); face = .idle }
        // The idle loop runs only while Home is on screen and the app is in front.
        .task(id: active) {
            guard active else { return }
            await idleLoop()
        }
    }

    // MARK: Faces

    private var frames: some View {
        ZStack {
            ForEach(Face.allCases, id: \.self) { f in
                Image(f.asset)
                    .resizable()
                    .scaledToFit()
                    .opacity(f == face ? 1 : 0)
            }
        }
        .frame(width: width, height: width * Self.aspect)
    }

    /// Every 2.2–4.4 s, if the cat is idle, play one action.
    private func idleLoop() async {
        while !Task.isCancelled {
            let wait = Double.random(in: 2.2...4.4)
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            guard !Task.isCancelled, face == .idle else { continue }
            let r = Double.random(in: 0..<1)
            switch r {
            case ..<0.55: show([(.blink, 0.14)])
            case ..<0.68: show([(.blink, 0.12), (.idle, 0.16), (.blink, 0.12)])
            case ..<0.79: show([(.lookL, 1.4)])
            case ..<0.90: show([(.lookR, 1.4)])
            case ..<0.96: show([(.ear, 0.32)])
            default:      show([(.sleepy, 1.8)])
            }
        }
    }

    /// Plays faces in order, each for its time, then goes back to idle. A new call replaces the old one.
    private func show(_ steps: [(Face, Double)]) {
        faceTask?.cancel()
        faceTask = Task { @MainActor in
            for (f, seconds) in steps {
                face = f
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                if Task.isCancelled { return }
            }
            face = .idle
        }
    }

    // MARK: Petting

    private func pet() {
        Haptics.tap()
        show([(.happy, 1.5)])
        guard !reduceMotion else { return }
        pets += 1
        petStart = Date()          // restarts the hop and the hearts
        let start = petStart
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if petStart == start { petStart = nil }
        }
    }

    private func elapsed(_ now: Date) -> Double? {
        petStart.map { now.timeIntervalSince($0) }
    }

    /// Breathing (101% wide, 102.5% tall every 3.2 s), or the hop's squash and stretch.
    private func bodyScale(at now: Date) -> CGSize {
        if reduceMotion { return CGSize(width: 1, height: 1) }
        if let t = elapsed(now), t < Self.hopDuration {
            let p = t / Self.hopDuration
            return CGSize(width: ChainMotion.value(p, Self.hopScaleX), height: ChainMotion.value(p, Self.hopScaleY))
        }
        let phase = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.2) / 3.2
        let s = (1 - cos(2 * .pi * phase)) / 2          // ease in and out, there and back
        return CGSize(width: 1 + 0.01 * s, height: 1 + 0.025 * s)
    }

    private func hopLift(at now: Date) -> CGFloat {
        guard !reduceMotion, let t = elapsed(now), t < Self.hopDuration else { return 0 }
        return CGFloat(ChainMotion.value(t / Self.hopDuration, Self.hopY))
    }

    // Hop keyframes from the design (0.6 s, from the bottom centre).
    static let hopDuration = 0.6
    static let hopY: [(Double, Double)] = [(0, 0), (0.25, 0), (0.55, -22), (0.8, 0), (1, 0)]
    static let hopScaleX: [(Double, Double)] = [(0, 1), (0.25, 1.06), (0.55, 0.97), (0.8, 1.04), (1, 1)]
    static let hopScaleY: [(Double, Double)] = [(0, 1), (0.25, 0.92), (0.55, 1.04), (0.8, 0.96), (1, 1)]

    // MARK: Hearts

    // x, size, delay (design units, cat 300 pt wide)
    private static let heartSpots: [(CGFloat, CGFloat, Double)] = [(96, 26, 0), (140, 34, 0.12), (190, 24, 0.24)]
    private static let floatY: [(Double, Double)] = [(0, 10), (0.2, -10), (1, -90)]
    private static let floatScale: [(Double, Double)] = [(0, 0.5), (0.2, 1.1), (1, 0.9)]
    private static let floatOpacity: [(Double, Double)] = [(0, 0), (0.2, 1), (1, 0)]

    @ViewBuilder
    private func hearts(at now: Date) -> some View {
        if let t = elapsed(now) {
            ForEach(Self.heartSpots.indices, id: \.self) { i in
                let spot = Self.heartSpots[i]
                let p = (t - spot.2) / 1.3
                if p > 0, p < 1 {
                    Heart()
                        .frame(width: spot.1 * scale, height: spot.1 * scale * 50 / 64)
                        .scaleEffect(ChainMotion.value(p, Self.floatScale))
                        .opacity(ChainMotion.value(p, Self.floatOpacity))
                        .offset(x: spot.0 * scale, y: 6 * scale + CGFloat(ChainMotion.value(p, Self.floatY)))
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// The design's pink heart (#ffb3c6 with a #a8546f outline).
private struct Heart: View {
    private static let d = "M0,14 C-26,-4 -30,-22 -16,-30 C-8,-35 0,-30 0,-22 C0,-30 8,-35 16,-30 C30,-22 26,-4 0,14 Z"
    private static let box = CGRect(x: -32, y: -32, width: 64, height: 50)

    var body: some View {
        GeometryReader { g in
            let line = 4 * g.size.width / 64
            ZStack {
                SVGShape(d: Self.d, viewBox: Self.box).fill(Color(hex: 0xFFB3C6))
                SVGShape(d: Self.d, viewBox: Self.box)
                    .stroke(Color(hex: 0xA8546F), style: StrokeStyle(lineWidth: line, lineJoin: .round))
            }
        }
    }
}
