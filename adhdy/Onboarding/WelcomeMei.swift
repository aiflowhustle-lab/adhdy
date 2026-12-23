import SwiftUI

/// Mei through the welcome (owner, 2026-12-22, after the first tap's waiting moves: "this kind of
/// animations" on the rest of it). Never a still picture and never one move on a loop: between things
/// Mei looks around, gets shy, waves. A `cue` (with `beat` going up by one) plays a short answer to
/// what the person just did, and a tap pets. Built on Home's Mei, in the picked coat.
/// Reduce Motion: only the faces change.
struct WelcomeMei: View {
    enum Cue { case hello, letter, erased, glad, love, shy, morning, afternoon, evening, watch
        /// Mei's jar: eyes follow a paper over to the jar; a wave to one that drifts away; a look at the jar.
        case toss, bye, jar }

    var width: CGFloat
    var cue: Cue = .hello
    var beat = 0
    /// How long `watch` looks down at what is landing under Mei.
    var watching = 0.8
    /// Clothes, in Mei's jar. In the welcome there are none yet.
    var wear: [String] = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var act: GojHomeRig.Act = .stand
    @State private var eyes: GojHomeRig.Eyes = .open
    @State private var blush = false
    @State private var ear = 0
    @State private var hearts = 0
    @State private var hops = 0             // a real hop
    @State private var nods = 0             // a small dip, one per letter
    @State private var pets = 0
    @State private var playing: Task<Void, Never>?

    private struct Step {
        var act: GojHomeRig.Act = .stand
        var eyes: GojHomeRig.Eyes = .open
        var blush = false
        var seconds: Double
    }

    private struct Hop { var up = 0.0; var tall = 1.0 }

    var body: some View {
        GojHomeRig(eyes: eyes, act: act, wear: wear, happy: blush, earTwitch: ear, autoBlink: true, blush: blush)
            .frame(width: width, height: width * 540 / 510)
            .keyframeAnimator(initialValue: Hop(), trigger: hops) { view, h in
                view.scaleEffect(x: 2 - h.tall, y: h.tall, anchor: .bottom).offset(y: -h.up * width)
            } keyframes: { _ in
                KeyframeTrack(\.up) {
                    LinearKeyframe(0, duration: 0.09)
                    CubicKeyframe(0.10, duration: 0.15)
                    CubicKeyframe(0, duration: 0.15)
                }
                KeyframeTrack(\.tall) {
                    CubicKeyframe(0.93, duration: 0.09)
                    CubicKeyframe(1.05, duration: 0.13)
                    CubicKeyframe(1, duration: 0.17)
                    CubicKeyframe(0.94, duration: 0.09)
                    SpringKeyframe(1, duration: 0.4, spring: .init(response: 0.26, dampingRatio: 0.45))
                }
            }
            .keyframeAnimator(initialValue: 1.0, trigger: nods) { view, tall in
                view.scaleEffect(x: 2 - tall, y: tall, anchor: .bottom)
            } keyframes: { _ in
                CubicKeyframe(0.965, duration: 0.06)
                SpringKeyframe(1, duration: 0.3, spring: .init(response: 0.2, dampingRatio: 0.5))
            }
            .overlay { RisingHearts(trigger: hearts).offset(y: -width * 0.36) }       // from over the head, not the face
            .contentShape(Rectangle())
            .onTapGesture(perform: pet)
            .onChange(of: beat) { answer(cue) }
            .onAppear { answer(cue) }
            .onDisappear { playing?.cancel() }
            .accessibilityHidden(true)
    }

    private func pet() {
        pets += 1
        Haptics.purr()
        hearts += 1
        run([Step(act: pets % 3 == 0 ? .shy : .stand, eyes: pets % 3 == 2 ? .wink : .happy, blush: true, seconds: 1.5)])
        if !reduceMotion { hops += 1 }
    }

    private func answer(_ cue: Cue) {
        var hop = false
        switch cue {
        case .hello:
            run([Step(seconds: 0.35), Step(act: .wave, seconds: 1.5), Step(act: .wave, eyes: .happy, blush: true, seconds: 0.9)])
        case .letter:
            // Eyes on the words; a moment after the last letter Mei looks up, pleased.
            if !reduceMotion { nods += 1 }
            run([Step(eyes: .down, seconds: 1.0), Step(eyes: .open, seconds: 0.35), Step(eyes: .happy, blush: true, seconds: 1.2)])
        case .erased:
            run([Step(eyes: .down, seconds: 0.8)])
        case .glad:
            hop = true
            run([Step(act: .surprised, eyes: .wide, seconds: 0.3), Step(act: .cheer(0), eyes: .happy, blush: true, seconds: 1.5)])
        case .love:
            hop = true; hearts += 1
            run([Step(act: .cheer(0), eyes: .sparkle, blush: true, seconds: 0.7), Step(act: .shy, eyes: .happy, blush: true, seconds: 1.6)])
        case .shy:
            run([Step(act: .shy, eyes: .happy, blush: true, seconds: 1.9)])
        case .morning:
            run([Step(act: .yawn, eyes: .squint, seconds: 0.9), Step(act: .stretch, eyes: .closed, seconds: 0.8),
                 Step(act: .wave, eyes: .happy, blush: true, seconds: 1.0)])
        case .afternoon:
            hop = true
            run([Step(act: .cheer(2), eyes: .wink, blush: true, seconds: 0.8), Step(act: .wave, eyes: .open, seconds: 1.0)])
        case .evening:
            run([Step(act: .rest, eyes: .half, seconds: 1.0), Step(act: .rest, eyes: .closed, seconds: 1.0),
                 Step(eyes: .half, seconds: 0.3)])
        case .toss:
            run([Step(eyes: .down, seconds: 0.45), Step(act: .point, eyes: .lookR, seconds: 0.72),
                 Step(act: .cheer(0), eyes: .happy, blush: true, seconds: 1.5)])
        case .bye:
            run([Step(act: .surprised, eyes: .wide, seconds: 0.4), Step(act: .wave, eyes: .open, seconds: 1.1),
                 Step(act: .wave, eyes: .happy, blush: true, seconds: 1.0)])
        case .jar:
            run([Step(act: .surprised, eyes: .lookR, seconds: 0.6), Step(act: .shy, eyes: .happy, blush: true, seconds: 1.3)])
        case .watch:
            run([Step(eyes: .down, seconds: watching), Step(act: .surprised, eyes: .sparkle, seconds: 0.45),
                 Step(act: .cheer(1), eyes: .happy, blush: true, seconds: 1.6)])
        }
        if hop && !reduceMotion { hops += 1 }
    }

    /// Plays the steps, then goes on by itself: a glance around, a wave, a shy moment, in turn.
    private func run(_ steps: [Step]) {
        playing?.cancel()
        playing = Task { @MainActor in
            for s in steps { guard await show(s) else { return } }
            let little: [[Step]] = [
                [Step(eyes: .lookL, seconds: 0.9), Step(eyes: .lookR, seconds: 0.9)],
                [Step(act: .shy, eyes: .happy, blush: true, seconds: 1.8)],
                [Step(eyes: .down, seconds: 1.0)],
                [Step(act: .wave, eyes: .open, seconds: 1.4)],
            ]
            var n = 0
            while !Task.isCancelled {
                guard await show(Step(seconds: 1.2)) else { return }
                ear += 1
                guard await show(Step(seconds: 0.5)) else { return }
                for s in little[n % little.count] { guard await show(s) else { return } }
                n += 1
            }
        }
    }

    private func show(_ s: Step) async -> Bool {
        guard !Task.isCancelled else { return false }
        act = reduceMotion ? .stand : s.act
        eyes = s.eyes
        blush = s.blush
        try? await Task.sleep(nanoseconds: UInt64(s.seconds * 1_000_000_000))
        return !Task.isCancelled
    }
}

/// A warmer pink over the cheeks that are already drawn on the body (510 x 540 canvas).
struct MeiBlush: View {
    var k: Double
    var body: some View {
        GeometryReader { g in
            let u = g.size.width / 510
            ForEach([CGPoint(x: 137, y: 273), CGPoint(x: 297, y: 282)], id: \.x) { c in
                Ellipse()
                    .fill(RadialGradient(colors: [Color(hex: 0xFF6F91).opacity(0.75), Color(hex: 0xFF8FA8).opacity(0.45), Color(hex: 0xFF8FA8).opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 44 * u))
                    .frame(width: 88 * u, height: 88 * u)
                    .scaleEffect(x: 0.85 + 0.15 * k, y: (0.85 + 0.15 * k) * 0.62)
                    .position(x: c.x * u, y: c.y * u)
            }
        }
        .opacity(min(1, k))
    }
}

/// Rows and cards of the welcome rise into place one after another when their page comes in.
private struct Arrives: ViewModifier {
    var n: Int
    var after: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var here = false
    func body(content: Content) -> some View {
        content
            .offset(y: here || reduceMotion ? 0 : 26)
            .opacity(here || reduceMotion ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.46, dampingFraction: 0.76).delay(after + Double(n) * 0.065)) { here = true }
            }
    }
}

extension View {
    func arrives(_ n: Int, after: Double = 0.12) -> some View { modifier(Arrives(n: n, after: after)) }
}

/// A card that turns over: `front` until it is edge on, then `back`.
struct TurningCard<Front: View, Back: View>: View, Animatable {
    /// 0 shows the front, 1 the back.
    var turn: Double
    @ViewBuilder var front: Front
    @ViewBuilder var back: Back
    var animatableData: Double { get { turn } set { turn = newValue } }

    var body: some View {
        let over = turn > 0.5
        ZStack {
            front.opacity(over ? 0 : 1)
            back.scaleEffect(x: -1).opacity(over ? 1 : 0)
        }
        .rotation3DEffect(.degrees(180 * turn), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
        .scaleEffect(1 + 0.05 * sin(min(1, max(0, turn)) * .pi))
    }
}

extension View {
    /// Debug builds: the welcome played by itself for filming (`-debug.play welcome`, then one
    /// `goj.play` cue for each step). `run` gets how many cues this screen has had, from 1.
    @ViewBuilder func filmed(_ run: @escaping (Int) -> Void) -> some View {
        #if DEBUG
        if FilmCue.name == "welcome" { modifier(Filmed(run: run)) } else { self }
        #else
        self
        #endif
    }
}

#if DEBUG
private struct Filmed: ViewModifier {
    var run: (Int) -> Void
    @State private var n = 0
    func body(content: Content) -> some View {
        content
            .onAppear { FilmCue.wait { NotificationCenter.default.post(name: .init("goj.film"), object: nil) } }
            .onReceive(NotificationCenter.default.publisher(for: .init("goj.film"))) { _ in n += 1; run(n) }
    }
}
#endif
