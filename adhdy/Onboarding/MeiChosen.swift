import SwiftUI

/// The moment after "That's my Mei" (owner, 2026-12-17: "a celebration that feels special, like the
/// streak one"). Our own story: the picked card rises to the middle and glows, turns over in a
/// flash of light, and Mei steps out of it onto a little stage; the page fills with the coat's
/// colour from where Mei lands, paws and stars rain down, Mei cheers and says hi with the name
/// the person will see in the app, then waves. Everything is a function of time since the start,
/// drawn on one `Beat`, so it plays the same every time. A tap before the end skips to it.
/// Reduce Motion: the finished picture at once.
struct MeiChosenView: View {
    var coat: GojCoat = GojCoat.current
    /// Seconds to wait before it starts (debug screenshots wait for the opening logo).
    var delay: Double = 0
    var onDone: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var skipped = false
    @State private var played: Set<Int> = []

    private var look: MeiCard.Look { MeiCard.Look.of(coat) }
    static let end = 4.6

    var body: some View {
        TimelineView(Beat(fps: 60, paused: reduceMotion || skipped)) { tl in
            let t = (reduceMotion || skipped) ? Self.end : max(0, tl.date.timeIntervalSince(start))
            scene(t)
                .onChange(of: Int(t * 20)) { cue(t) }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { if !skipped && Date().timeIntervalSince(start) < Self.end - 0.6 { skipped = true } }
        .onAppear { start = Date().addingTimeInterval(delay); Haptics.prepareSlice() }
        .accessibilityElement(children: .contain)
    }

    // MARK: The picture at time t

    @ViewBuilder
    private func scene(_ t: Double) -> some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let floor = h * 0.56                              // where Mei stands
            ZStack {
                Color.white
                // The coat's colour spreads from Mei's feet (1.25 s to 1.9 s).
                let spread = ease(seg(t, 1.25, 1.95))
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: look.top), Color(hex: look.top).opacity(0.85), Color(hex: look.bottom)],
                                         center: .center, startRadius: 0, endRadius: h * 0.9))
                    .frame(width: h * 2.4 * spread, height: h * 2.4 * spread)
                    .position(x: w / 2, y: floor - 60)

                // Our own background (owner, 2026-12-17: rays looked like another app's): soft
                // rings ripple out from Mei like a drop in still water, over a big faint paw
                // that breathes behind Mei.
                Ripples(t: t)
                    .opacity(seg(t, 1.5, 2.2))
                    .position(x: w / 2, y: floor + 40)
                SoftPaw()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 420, height: 420)
                    .scaleEffect(0.9 + 0.1 * back(seg(t, 1.4, 2.0)) + 0.025 * sin(t * 1.6))
                    .opacity(seg(t, 1.4, 2.0))
                    .position(x: w / 2, y: floor - 40)

                // A soft round stage under Mei.
                Ellipse()
                    .fill(Color.white.opacity(0.34))
                    .frame(width: 230, height: 46)
                    .scaleEffect(x: back(seg(t, 1.3, 1.75)), y: back(seg(t, 1.3, 1.75)))
                    .position(x: w / 2, y: floor + 92)

                // The burst ring when Mei appears.
                let ring = seg(t, 1.15, 1.85)
                Circle()
                    .strokeBorder(Color.white, lineWidth: 10 * (1 - ring))
                    .frame(width: 80 + 420 * ease(ring), height: 80 + 420 * ease(ring))
                    .opacity(ring > 0 && ring < 1 ? 1 - ring : 0)
                    .position(x: w / 2, y: floor - 20)

                Rain(t: t, coat: coat, width: w, height: h)

                card(t).position(x: w / 2, y: h * 0.47)

                mei(t).position(x: w / 2, y: floor)

                // White flash as the card turns into light.
                Color.white.opacity(flash(t))

                words(t)
                    .position(x: w / 2, y: floor + 170)

                Button {
                    Haptics.tap()
                    onDone()
                } label: {
                    HStack(spacing: 8) {
                        Text("Let's go")
                        Image(systemName: "arrow.right")
                    }
                    .font(Theme.font(19, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: 342)
                    .frame(height: 60)
                    .background(Capsule().fill(.white).shadow(color: .black.opacity(0.12), radius: 14, y: 6))
                }
                .buttonStyle(PressScale())
                .padding(.horizontal, 24)
                .opacity(seg(t, 3.9, 4.4))
                .offset(y: 16 * (1 - ease(seg(t, 3.9, 4.4))))
                .allowsHitTesting(t > 3.9)
                .position(x: w / 2, y: h - geo.safeAreaInsets.bottom - 62)
            }
        }
    }

    /// The picked card: rises and grows (0 to 0.7 s), glows, then turns over into light (0.7 to 1.2 s).
    @ViewBuilder
    private func card(_ t: Double) -> some View {
        let rise = ease(seg(t, 0, 0.7))
        let turn = seg(t, 0.72, 1.2)
        let shake = t > 0.45 && t < 0.72 ? sin(t * 90) * 1.6 * (t - 0.45) / 0.27 : 0
        ZStack {
            Circle()
                .fill(Color(hex: look.top).opacity(0.45))
                .frame(width: 360, height: 360)
                .blur(radius: 50)
                .scaleEffect(0.6 + 0.6 * rise)
            MeiCard(coat: coat, live: false)
                .rotation3DEffect(.degrees(180 * easeIn(turn)), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .rotationEffect(.degrees(shake))
        }
        .scaleEffect(0.68 + 0.14 * rise + 0.35 * easeIn(turn))
        .offset(y: 30 * (1 - rise))
        .opacity(t < 1.2 ? 1 : 0)
        .accessibilityHidden(true)
    }

    /// Mei, out of the card: pops up with a jump, cheers, then waves.
    @ViewBuilder
    private func mei(_ t: Double) -> some View {
        let pop = seg(t, 1.15, 1.6)
        let hop = t > 1.15 && t < 1.95 ? -sin(seg(t, 1.15, 1.95) * .pi) * 70 : 0
        let hop2 = t > 2.5 && t < 2.95 ? -sin(seg(t, 2.5, 2.95) * .pi) * 26 : 0
        let act: GojHomeRig.Act = t < 1.9 ? .surprised : t < 3.6 ? .cheer(1) : .wave
        GojHomeRig(act: act, moving: !reduceMotion, autoBlink: true, coat: coat)
            .frame(width: 230, height: 243)
            .compositingGroup()
            .shadow(color: .black.opacity(0.12), radius: 12, y: 10)
            .scaleEffect(back(pop))
            .offset(y: hop + hop2)
            .opacity(t > 1.15 ? 1 : 0)
            .id(act.debugName)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func words(_ t: Double) -> some View {
        let a = seg(t, 2.3, 2.8), b = seg(t, 2.95, 3.45)
        VStack(spacing: 8) {
            Text("Hi! I'm \(MeiName.shown).")
                .font(Theme.font(34, .black, scales: false))
                .foregroundStyle(.white)
                .opacity(a)
                .offset(y: 18 * (1 - ease(a)))
                .scaleEffect(0.9 + 0.1 * back(a))
            Text("Small things, together. No rush.")
                .font(Theme.font(18, .bold, scales: false))
                .foregroundStyle(.white.opacity(0.92))
                .opacity(b)
                .offset(y: 12 * (1 - ease(b)))
        }
        .multilineTextAlignment(.center)
        .shadow(color: .black.opacity(0.22), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
    }

    // MARK: Haptics and sounds, once each

    private func cue(_ t: Double) {
        func once(_ id: Int, at time: Double, _ run: () -> Void) {
            guard t >= time, !played.contains(id) else { return }
            played.insert(id); run()
        }
        guard !reduceMotion, !skipped else { return }
        once(1, at: 0.5) { Haptics.slice() }
        once(2, at: 0.75) { Haptics.tap() }
        once(3, at: 1.15) { Haptics.success(); GojSounds.shared.play(.moment) }
        once(4, at: 2.3) { Haptics.tap() }
    }

    // MARK: Curves

    private func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    private func ease(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    private func easeIn(_ x: Double) -> Double { x * x }
    /// Overshoots a little and settles: a pop.
    private func back(_ x: Double) -> Double {
        guard x > 0 else { return 0 }
        let c = 1.9
        return 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
    private func flash(_ t: Double) -> Double {
        if t < 1.0 || t > 1.6 { return 0 }
        return t < 1.15 ? (t - 1.0) / 0.15 : 1 - (t - 1.15) / 0.45
    }
}

extension GojHomeRig.Act {
    /// A stable id so the rig starts each act fresh.
    var debugName: String { String(describing: self) }
}

/// Soft rings that spread out from one point and fade, a new one every 1.6 s.
private struct Ripples: View {
    var t: Double

    var body: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { i in
                let p = ((t + Double(i) * 1.6) / 6.4).truncatingRemainder(dividingBy: 1)
                Ellipse()
                    .strokeBorder(Color.white.opacity(0.35 * (1 - p)), lineWidth: 3 + 10 * (1 - p))
                    .frame(width: 140 + 760 * p, height: (140 + 760 * p) * 0.42)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Paws, stars and dots falling in white and the coat's light colour from 1.3 s.
private struct Rain: View {
    var t: Double
    var coat: GojCoat
    var width: Double
    var height: Double

    var body: some View {
        let look = MeiCard.Look.of(coat)
        ZStack {
            ForEach(0..<34, id: \.self) { i in
                let r = Self.rand(i)
                let born = 1.25 + r.0 * 0.5
                let life = t - born
                if life > 0 && life < 3.6 {
                    let x = width * (0.04 + 0.92 * r.1) + sin(life * (1.5 + r.2 * 2) + r.0 * 6) * 18
                    let y = -30 + life * (height * (0.20 + 0.16 * r.2)) + (life < 0.4 ? 0 : 0)
                    let spin = life * (r.2 - 0.5) * 300
                    piece(i % 3, colour: i % 2 == 0 ? .white : Color(hex: look.wash), size: 10 + 12 * r.2)
                        .rotationEffect(.degrees(spin))
                        .position(x: x, y: y)
                        .opacity(life < 3 ? 1 : (3.6 - life) / 0.6)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func piece(_ kind: Int, colour: Color, size: Double) -> some View {
        switch kind {
        case 0: SoftPaw().fill(colour).frame(width: size * 1.3, height: size * 1.3)
        case 1: Image(systemName: "sparkle").font(.system(size: size, weight: .bold)).foregroundStyle(colour)
        default: Circle().fill(colour).frame(width: size * 0.6, height: size * 0.6)
        }
    }

    /// Three numbers in 0...1 that are the same for a piece every time.
    private static func rand(_ i: Int) -> (Double, Double, Double) {
        func h(_ n: Int) -> Double { let x = sin(Double(n) * 12.9898) * 43758.5453; return x - floor(x) }
        return (h(i * 3 + 1), h(i * 3 + 2), h(i * 3 + 3))
    }
}
