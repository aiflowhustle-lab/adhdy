import SwiftUI
import UIKit

/// Where the picker's pieces were when "That's my Mei" was tapped, in screen points, so the
/// celebration starts from exactly that picture and lets them leave.
struct ChosenStart: Equatable {
    var title: CGRect = .zero
    var board: CGPoint = .zero          // the middle card's centre
    var boardScale: CGFloat = 1         // 0.78 on small phones
    var button: CGRect = .zero
}

/// Reads a view's frame on the screen.
extension View {
    func readFrame(_ set: @escaping (CGRect) -> Void) -> some View {
        background(GeometryReader { g in
            Color.clear
                .onAppear { set(g.frame(in: .global)) }
                .onChange(of: g.frame(in: .global)) { set(g.frame(in: .global)) }
        })
    }
}

/// "First tick" (owner, 2026-12-17, with a video and a beat-by-beat spec, `design/mei-chosen/`):
/// the moment after "That's my Mei". The card lifts in a dimmed room, turns over, blooms into
/// Mei's world, and Mei pops out and lands. Then Mei shows the app's loop: a "one tiny thing" card
/// floats in, Mei boops it, the box ticks, a paw stamp lands, the card bursts into 12 paws that fly
/// into a "done today" counter (0 to 1), Mei hops, says hi and waves; "Let's go" goes on.
///
/// Everything is a function of time since the tap, on one `Beat` at 60 fps, so it plays the same
/// every time and for every coat (only the art, the card's frame, the world's tint and the confetti
/// tints change). Ears, tail and a little body jelly follow the body's moves through damped springs,
/// worked out once for the whole timeline (`Springs`). No rays and no rings. A tap skips to the end;
/// Reduce Motion fades straight to the final picture.
struct MeiChosenView: View {
    var coat: GojCoat = GojCoat.current
    var start: ChosenStart? = nil
    /// Seconds to wait before it starts (debug: the opening logo is still up).
    var delay: Double = 0
    var onDone: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date()
    @State private var skip = 0.0
    @State private var cued: Set<Int> = []
    @State private var shown = false
    /// The person ticks the card themselves (review, 2026-12-19): the clock waits at `holdAt`,
    /// with the card floating in front of Mei, until they tap; then it goes on from the boop.
    @State private var ticked = false
    /// How long it waited, kept from the tap on.
    @State private var waited = 0.0

    static let end = 8.8
    static let holdAt = 3.38
    static let tickAt = 3.62
    private static let buzz = UIImpactFeedbackGenerator(style: .medium)
    static let ctaAt = 6.62

    var body: some View {
        GeometryReader { geo in
            let size = CGSize(width: geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing,
                              height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
            TimelineView(Beat(fps: 60, paused: reduceMotion)) { tl in
                let raw = max(0, tl.date.timeIntervalSince(began) + skip)
                let t = reduceMotion ? Self.end : (ticked ? raw : min(raw, Self.holdAt))
                let wait = reduceMotion ? 0 : ticked ? waited : max(0, raw - Self.holdAt)
                FirstTickScene(t: t, waiting: Waiting(for: wait, ticked: ticked, t: t), coat: coat, size: size, top: geo.safeAreaInsets.top,
                               bottom: geo.safeAreaInsets.bottom, start: start ?? guess(size),
                               onDone: onDone)
                    .onChange(of: Int(t * 60)) { cue(t) }
                    .overlay(alignment: .bottom) {
                        if !reduceMotion && !ticked && raw >= Self.holdAt {
                            TapHint(t: raw - Self.holdAt)
                                .padding(.bottom, geo.safeAreaInsets.bottom + size.height * 0.2)
                        }
                    }
            }
            .frame(width: size.width, height: size.height)
            .offset(x: -geo.safeAreaInsets.leading, y: -geo.safeAreaInsets.top)
        }
        .opacity(reduceMotion && !shown ? 0 : 1)
        .contentShape(Rectangle())
        .onTapGesture(perform: tap)
        .onAppear {
            began = Date().addingTimeInterval(delay)
            Self.buzz.prepare()
            if reduceMotion { withAnimation(.easeOut(duration: 0.4)) { shown = true } }
            #if DEBUG
            if FilmCue.name == "chosen" { FilmCue.wait { tap() } }       // the tap, to film what follows
            #endif
        }
        .accessibilityElement(children: .contain)
    }

    private func tap() {
        let now = Date().timeIntervalSince(began) + skip
        if !ticked {
            // Before the card is there a tap brings it; once it waits, a tap ticks it.
            if now < Self.holdAt - 0.05 { if now > 0.4 { skip += Self.holdAt - now } ; return }
            waited = max(0, now - Self.holdAt)
            ticked = true
            skip += Self.tickAt - now
            Self.buzz.impactOccurred(intensity: 1.0)
            return
        }
        if now > Self.tickAt + 0.3 && now < Self.ctaAt { skip += Self.ctaAt + 0.3 - now }
    }

    /// Without a measured start (debug), where the picker's pieces usually are.
    private func guess(_ s: CGSize) -> ChosenStart {
        ChosenStart(title: CGRect(x: 28, y: 115, width: s.width - 56, height: 70),
                    board: CGPoint(x: s.width / 2, y: s.height * 0.5),
                    boardScale: Phone.small ? 0.78 : 1,
                    button: CGRect(x: 24, y: s.height - 120, width: s.width - 48, height: 61))
    }

    /// Haptics, each once, all medium at full strength: the bloom, every landing, the boop, the hops,
    /// the stamp, and a tick as each paw reaches the counter.
    private func cue(_ t: Double) {
        guard !reduceMotion, GojPrefs.hapticsOn else { return }
        func once(_ id: Int, _ at: Double, _ style: UIImpactFeedbackGenerator.FeedbackStyle, _ k: CGFloat = 1) {
            guard t >= at, t < at + 0.5, !cued.contains(id) else { return }
            cued.insert(id)
            // As strong as the quiz intro's typing (owner, 2026-12-17): medium at full strength.
            Self.buzz.impactOccurred(intensity: 1.0)
            Self.buzz.prepare()
        }
        once(1, 2.10, .soft, 0.8)            // bloom
        once(2, 2.74, .soft, 1)              // first landing
        once(3, 3.64, .light, 0.8)           // boop
        once(4, 4.12, .soft, 1)              // the stamp lands
        once(5, 4.94, .soft, 0.9)            // cheer hop lands
        once(6, 5.32, .light, 0.5)           // small hop lands
        for i in 0..<12 { once(10 + i, PawFlight.arrival(i), .soft, 0.35) }
    }
}

/// "Tap to tick it", breathing under the waiting card.
private struct TapHint: View {
    var t: Double
    var body: some View {
        let fade = min(1, t / 0.4)
        let pulse = 1 + 0.04 * sin(t * 2 * .pi * 0.9)
        HStack(spacing: 8) {
            Image(systemName: "hand.tap.fill").font(.system(size: 17, weight: .bold))
            Text("Tap the card to tick it")
                .font(Theme.font(17, .heavy, scales: false))
        }
        .foregroundStyle(Theme.action)
        .padding(.horizontal, 20)
        .frame(height: 46)
        .background(Capsule().fill(.white))
        .shadow(color: Theme.action.opacity(0.18), radius: 12, y: 6)
        .scaleEffect(pulse)
        .opacity(fade)
        .accessibilityLabel("Tap the card to tick it")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Timing helpers

private enum Ease {
    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func inCubic(_ x: Double) -> Double { x * x * x }
    static func inOutCubic(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func outQuart(_ x: Double) -> Double { 1 - pow(1 - x, 4) }
    static func outQuad(_ x: Double) -> Double { 1 - (1 - x) * (1 - x) }
    static func inQuad(_ x: Double) -> Double { x * x }
    static func outBack(_ x: Double, _ c: Double = 1.70158) -> Double {
        guard x > 0 else { return 0 }
        return 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
    /// A bump that rises and falls back over [a, b].
    static func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { sin(seg(t, a, b) * .pi) }
    /// A spring settling from 1 to 0 after time `at`: frequency in Hz, decay per second.
    static func ring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let u = t - at
        guard u >= 0 else { return 0 }
        return exp(-decay * u) * cos(2 * .pi * hz * u)
    }
    /// A spring rising from 0 to 1 after `at` with a little overshoot.
    static func spring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let u = t - at
        guard u >= 0 else { return 0 }
        return 1 - exp(-decay * u) * cos(2 * .pi * hz * u)
    }
    /// A sine that eases in and out over [a, b].
    static func envelope(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let p = seg(t, a, b)
        return p <= 0 || p >= 1 ? 0 : sin(p * .pi)
    }
}

// MARK: - Waiting for the tap

/// What Mei does while the card waits (owner, 2026-12-22: "should not stay still, should blush or
/// interact until the user taps"). A nine second round, again and again: a look at the card and at
/// you, a shy blush with a paw at the mouth, a peek and two careful pats on the card, two excited
/// bounces with a wave at the card, a look around. Every move fades out in the first tenth of a second
/// after the tap (`k`), so the boop starts cleanly whatever Mei was doing.
private struct Waiting {
    /// Seconds waited; the air (light spots, confetti, breathing) goes on by it, so nothing freezes.
    var drift = 0.0
    var on = false                  // still waiting: only then the faces and paws are this one's
    var k = 0.0                     // how much of the moves shows, 0...1
    var height = 0.0, tilt = 0.0, squash = 0.0, breath = 0.0
    var tail = 0.0, earL = 0.0, earR = 0.0
    var blush = 0.0, nudge = 0.0
    var arm = "Down", armTurn = 0.0
    var eyes = "LookL", mouth = "Small"
    static let round = 9.0

    init(for wait: Double, ticked: Bool, t: Double) {
        // The tap jumps the story ahead a little; the air does not jump with it.
        drift = ticked ? max(0, wait - (MeiChosenView.tickAt - MeiChosenView.holdAt)) : wait
        on = !ticked && wait > 0
        k = ticked ? 1 - Ease.seg(t, MeiChosenView.tickAt, MeiChosenView.tickAt + 0.12) : Ease.seg(wait, 0, 0.35)
        guard wait > 0, k > 0 else { k = 0; return }
        let u = wait.truncatingRemainder(dividingBy: Self.round)
        let again = wait > Self.round

        /// In over 0.3 s after `a`, out over 0.3 s before `b`.
        func hold(_ a: Double, _ b: Double, _ ease: Double = 0.3) -> Double {
            Ease.inOutCubic(Ease.seg(u, a, a + ease)) * (1 - Ease.inOutCubic(Ease.seg(u, b - ease, b)))
        }
        /// A paw swings up from hanging at `a` and is back down by `b`.
        func lift(_ a: Double, _ b: Double, from: Double) -> Double {
            let up = Keyframes.value(Ease.seg(u, a, a + 0.32), [(0, 0), (0.6, 1.1), (0.82, 0.97), (1, 1)])
            return from * (1 - up + Ease.inQuad(Ease.seg(u, b - 0.18, b)))
        }

        let shy = hold(1.0, 3.5, 0.45), peek = hold(3.8, 5.45, 0.35), keen = hold(5.7, 7.2, 0.25)
        breath = 0.013 * sin(wait * 2 * .pi * 0.5)

        // Shy: rocking a little, chin down. Peek: leaning to the card. Keen: upright and bouncing.
        tilt = shy * (2.5 + 3 * sin((u - 1.0) * 2 * .pi * 0.85)) - 5 * peek + keen * 2.5 * sin((u - 5.7) * 2 * .pi * 1.6)
        squash = 0.035 * shy
        for (a, high) in [(5.85, 26.0), (6.33, 17.0)] {
            let p = Ease.seg(u, a, a + 0.36)
            height += high * 4 * p * (1 - p)
            squash += 0.05 * Ease.bump(u, a - 0.14, a) + (u > a + 0.36 ? 0.07 * Ease.ring(u, a + 0.36, hz: 2.8, decay: 9) : 0)
        }

        // The pat: the paw stands over the card's top edge (behind the card it could not be seen) and
        // comes down twice; the card feels it the second time.
        let poke = Ease.bump(u, 4.35, 4.65) * 0.6 + Ease.bump(u, 4.75, 5.05)
        tilt -= 2.5 * poke
        nudge = u > 4.9 ? Ease.ring(u, 4.9, hz: 2.4, decay: 4.5) * (1 - Ease.seg(u, 6.4, 6.9)) * Ease.seg(u, 4.9, 4.96) : 0

        blush = max(again ? 0.35 : 0.35 * Ease.seg(u, 1.0, 1.4), Ease.inOutCubic(Ease.seg(u, 0.85, 1.5)) * (1 - Ease.seg(u, 3.5, 4.6)), 0.7 * keen)
        blush *= 1 + 0.08 * sin(wait * 2 * .pi * 1.1)

        tail = 5 * shy * sin((u - 1) * 2 * .pi * 1.1) + 9 * keen * sin((u - 5.7) * 2 * .pi * 2.2) + 4 * peek * sin((u - 3.8) * 2 * .pi * 0.8)
        earL = 7 * shy - 5 * peek - 4 * keen
        earR = -7 * shy + 5 * peek + 4 * keen
        for (a, left) in [(0.45, true), (7.75, false), (7.93, false), (8.45, true)] {
            let f = 11 * Ease.bump(u, a, a + 0.13)
            if left { earL += f } else { earR += f }
        }

        if u >= 1.15 && u < 3.45 { arm = "Yawn"; armTurn = lift(1.15, 3.45, from: -38) + 2 * sin(u * 2 * .pi * 1.7) * shy }
        else if u >= 3.95 && u < 5.35 { arm = "Up"; armTurn = lift(3.95, 5.35, from: -60) + 12 * (1 - poke) - 34 * poke }
        else if u >= 5.75 && u < 7.15 { arm = "Up"; armTurn = lift(5.75, 7.15, from: -60) + 14 * keen * sin((u - 5.75) * 2 * .pi * 2.4) }

        switch u {
        case ..<0.55: eyes = "LookL"
        case ..<1.05: eyes = "Open"
        case ..<3.30: eyes = "Happy"; mouth = "W"
        case ..<3.75: eyes = "Open"; mouth = "W"
        case ..<4.80: eyes = "LookL"
        case ..<5.55: eyes = "Wide"; mouth = "O"
        case ..<7.20: eyes = "Sparkle"; mouth = "Open"
        case ..<7.65: eyes = "Open"
        case ..<8.40: eyes = "LookR"
        default: eyes = "Open"
        }
        for a in [0.52, 3.32, 3.72, 7.62, 8.36, 8.88] where u >= a && u < a + 0.16 {
            eyes = u < a + 0.04 || u >= a + 0.12 ? "Half" : "Closed"
        }
    }
}

// MARK: - The body's moves, and the springs that follow them

/// Mei's feet above the stage (points) and squash, as functions of time. The springs read these.
private enum Leap {
    static let popStart = 2.18, popLand = 2.74
    static let apex = 210.0

    /// Height of the feet above the stage once Mei is out (pop arc, two hops).
    static func height(_ t: Double, popFrom h0: Double) -> Double {
        if t < popStart { return h0 }
        if t < popLand {
            let p = Ease.seg(t, popStart, popLand)
            if p < 0.45 { return h0 + (apex - h0) * Ease.outQuad(p / 0.45) }
            return apex * (1 - Ease.inQuad((p - 0.45) / 0.55))
        }
        if t > 4.50 && t < 4.94 { let p = Ease.seg(t, 4.50, 4.94); return 150 * 4 * p * (1 - p) }
        if t > 5.08 && t < 5.32 { let p = Ease.seg(t, 5.08, 5.32); return 46 * 4 * p * (1 - p) }
        return 0
    }

    /// Squash (positive = shorter and wider): crouches before jumps and springy landings.
    static func squash(_ t: Double) -> Double {
        var s = 0.0
        s += 0.18 * Ease.ring(t, popLand, hz: 2.4, decay: 7)
        s += 0.05 * Ease.bump(t, 3.40, 3.70)                       // wind-up crouch
        s += 0.08 * Ease.ring(t, 4.12, hz: 2.6, decay: 8)          // thump under the stamp
        if t > 4.36 && t < 4.50 { s += 0.14 * sin(Ease.seg(t, 4.36, 4.50) * .pi / 2) }   // crouch, released at take-off
        s += 0.22 * Ease.ring(t, 4.94, hz: 2.4, decay: 7)
        s += 0.10 * Ease.ring(t, 5.32, hz: 2.6, decay: 8)
        return s
    }
}

/// Ears, tail and body jelly as damped springs driven by the body's vertical speed changes,
/// simulated once at 600 Hz for the whole timeline (they are the same every time).
private struct Springs {
    var ear: [Float] = [], tail: [Float] = [], jelly: [Float] = []
    static let rate = 600.0

    static let shared: Springs = {
        var s = Springs()
        let n = Int(MeiChosenView.end * rate) + 2, dt = 1 / rate
        s.ear.reserveCapacity(n); s.tail.reserveCapacity(n); s.jelly.reserveCapacity(n)
        // (value, speed) for each; frequency in Hz and damping ratio from the spec.
        var e = (0.0, 0.0), ta = (0.0, 0.0), j = (0.0, 0.0)
        func step(_ x: inout (Double, Double), hz: Double, zeta: Double, push: Double) {
            let w = 2 * .pi * hz
            x.1 += (-w * w * x.0 - 2 * zeta * w * x.1) * dt + push
            x.0 += x.1 * dt
        }
        var lastV = 0.0, lastH = Leap.height(0, popFrom: 0)
        for i in 0..<n {
            let t = Double(i) * dt
            let h = Leap.height(t, popFrom: 0) + 40 * Leap.squash(t)
            let v = (h - lastH) / dt
            let dv = i < 2 ? 0 : v - lastV          // a change of speed: take-offs and landings
            lastV = v; lastH = h
            step(&e, hz: 3.1, zeta: 0.22, push: -dv * 0.33)
            step(&ta, hz: 1.7, zeta: 0.18, push: dv * 0.10)
            step(&j, hz: 3.6, zeta: 0.25, push: -dv * 0.00075)
            s.ear.append(Float(max(-16, min(34, e.0))))
            s.tail.append(Float(max(-22, min(22, ta.0))))
            s.jelly.append(Float(max(-0.06, min(0.06, j.0))))
        }
        return s
    }()

    func at(_ t: Double) -> (ear: Double, tail: Double, jelly: Double) {
        let i = max(0, min(ear.count - 1, Int(t * Self.rate)))
        return (Double(ear[i]), Double(tail[i]), Double(jelly[i]))
    }
}

// MARK: - The scene at time t

private struct FirstTickScene: View {
    var t: Double
    var waiting: Waiting
    var coat: GojCoat
    var size: CGSize
    var top: CGFloat
    var bottom: CGFloat
    var start: ChosenStart
    var onDone: () -> Void

    /// The time of everything that never stops, waiting or not.
    private var air: Double { t + waiting.drift }
    private var w: Double { size.width }
    private var h: Double { size.height }
    private var look: MeiCard.Look { MeiCard.Look.of(coat) }
    static let blue = Color(red: 100 / 255, green: 126 / 255, blue: 240 / 255)

    /// Where the card lifts to, Mei's stage, the task card, the counter.
    private var liftPoint: CGPoint { CGPoint(x: w / 2, y: h * 0.44) }
    private var stage: CGPoint { CGPoint(x: w / 2, y: h * 0.575) }
    private var taskHome: CGPoint { CGPoint(x: w / 2 - 126, y: stage.y - 50) }
    private var counter: CGPoint { CGPoint(x: w / 2, y: top + 34) }
    /// Mei's size on the stage.
    static let meiWidth = 212.0

    var body: some View {
        ZStack {
            background
            // Everything that the camera moves.
            ZStack {
                Bokeh(t: air, size: size, tint: worldTint)
                halo
                ConfettiLayer(t: air, layer: 0, origin: liftPoint, size: size, colours: confetti).blur(radius: 3)
                ConfettiLayer(t: air, layer: 1, origin: liftPoint, size: size, colours: confetti)
                theCard
                groundShadow
                dust
                mei
                taskCard
                stamp
                PawFlight(t: t, from: taskHome, to: counter)
                ConfettiLayer(t: air, layer: 2, origin: liftPoint, size: size, colours: confetti).blur(radius: 7)
                    .opacity(1 - Ease.seg(waiting.drift, 0, 0.8))       // big blurred pieces would keep crossing Mei's face
            }
            .scaleEffect(camera.scale, anchor: UnitPoint(x: 0.5, y: 0.47))
            .offset(y: camera.bump)
            pickerLeaving
            counterPill
            words
            letsGo
            Color.white.opacity(flash).allowsHitTesting(false)
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: World

    /// The world's three colours after the bloom: white Mei's pale periwinkle, the other coats
    /// the same lightness in their own colour.
    private var world: [Color] {
        if coat == .white {
            return [Color(red: 246 / 255, green: 247 / 255, blue: 1), Color(red: 214 / 255, green: 221 / 255, blue: 1),
                    Color(red: 160 / 255, green: 174 / 255, blue: 250 / 255)]
        }
        let top = Color(hex: look.top), pale = Color(hex: look.bottom)
        return [Color.white.mix(pale, 0.25), pale.mix(.white, 0.25), top.mix(.white, 0.55)]
    }
    private var worldTint: Color { coat == .white ? Color(hex: 0x8EA5FA) : Color(hex: look.top) }
    private var confetti: [Color] {
        // One colour family on screen (owner, 2026-12-18: "not multiple colours in one screen"):
        // blues and white only, for every coat.
        [Color(hex: 0x8EA5FA), Self.blue, Theme.action, .white, Color(hex: 0xB9C6FC), Color(hex: 0xDDE3FE)]
    }

    @ViewBuilder private var background: some View {
        let dim = Ease.inOutCubic(Ease.seg(t, 0.40, 1.10))
        let bloom = Ease.outQuart(Ease.seg(t, 2.10, 2.72))
        ZStack {
            Color.white
            LinearGradient(colors: [Color(hex: 0x4E56C4), Color(hex: 0x5C66D6), Color(hex: 0xA0ACF6)],
                           startPoint: .top, endPoint: .bottom)
                .opacity(dim)
            if t >= 2.10 {
                let r = h * 0.95 * bloom + 1
                ZStack {
                    LinearGradient(colors: world, startPoint: .top, endPoint: .bottom)
                    // A pool of light behind Mei, and a gentle vignette.
                    RadialGradient(colors: [.white.opacity(0.75), .white.opacity(0)], center: UnitPoint(x: 0.5, y: 0.5),
                                   startRadius: 0, endRadius: w * 0.75)
                        .offset(y: stage.y - h * 0.5 - 70)
                    RadialGradient(colors: [.clear, .black.opacity(0.06)], center: .center, startRadius: h * 0.45, endRadius: h * 0.85)
                }
                .mask(Circle().frame(width: r * 2, height: r * 2).position(liftPoint))
                // One soft bright rim on the opening edge.
                Circle()
                    .stroke(Color.white.opacity(0.7 * (1 - bloom)), lineWidth: 26)
                    .blur(radius: 14)
                    .frame(width: r * 2, height: r * 2)
                    .position(liftPoint)
            }
        }
        .allowsHitTesting(false)
    }

    private var flash: Double {
        if t > 1.98 && t < 2.10 { return 0.25 * Ease.seg(t, 1.98, 2.10) }
        if t >= 2.10 && t < 2.45 { return 0.55 * (1 - Ease.seg(t, 2.10, 2.45)) }
        return 0
    }

    /// Push in, the kick back at the bloom, a creep in at the end; bumps on landings and hits.
    private var camera: (scale: Double, bump: Double) {
        var s = 1 + 0.06 * Ease.inOutCubic(Ease.seg(t, 0.55, 1.90))
        if t >= 2.10 { s = 1 + 0.06 * Ease.ring(t, 2.10, hz: 1.4, decay: 5.5) }
        if t >= 3.6 { s += 0.025 * Ease.inOutCubic(Ease.seg(t, 3.6, MeiChosenView.end)) }
        func bump(_ at: Double, _ a: Double) -> Double {
            let u = max(0, t - at)
            return t < at ? 0 : a * exp(-9 * u) * sin(2 * .pi * 5 * u)
        }
        return (s, bump(2.74, 10) + bump(3.64, 5) + bump(4.12, 11) + bump(4.94, 7))
    }

    @ViewBuilder private var halo: some View {
        let behindCard = Ease.seg(t, 0.6, 1.3) * (t < 2.1 ? 1 : 0)
        let behindMei = Ease.seg(t, 2.3, 3.0) * (1 + 0.04 * sin(air * 2 * .pi * 0.5))
        Circle()
            .fill(RadialGradient(colors: [Color.white.opacity(0.55), .white.opacity(0)], center: .center,
                                 startRadius: 0, endRadius: 210))
            .frame(width: 420, height: 420)
            .position(liftPoint)
            .opacity(behindCard)
        Circle()
            .fill(RadialGradient(colors: [Color.white.opacity(0.8), .white.opacity(0)], center: .center,
                                 startRadius: 0, endRadius: 190))
            .frame(width: 380, height: 380)
            .scaleEffect(behindMei)
            .position(x: stage.x, y: stage.y - 110)
    }

    // MARK: The picker leaving

    @ViewBuilder private var pickerLeaving: some View {
        let press = Ease.bump(t, 0.08, 0.32)
        let leave = Ease.inCubic(Ease.seg(t, 0.34, 0.72))
        if t < 0.75 {
            MeetTitle(title: "Pick your Mei", line: "Tap a card. You can change it later.")
                .frame(width: max(1, start.title.width), height: max(1, start.title.height))
                .position(x: start.title.midX, y: start.title.midY - 80 * leave)
                .opacity(1 - leave)
            PrimaryButton(title: "That's my Mei") {}
                .allowsHitTesting(false)
                .frame(width: max(1, start.button.width))
                .scaleEffect(1 - 0.05 * press)
                .position(x: start.button.midX, y: start.button.midY + 6 * press + 320 * leave)
                .opacity(1 - leave)
            // The four other cards slide out past their corners and fade.
            let others = GojCoat.allCases.filter { $0 != coat }
            let corners: [(Double, Double, Double)] = [(-124, -170, -5), (124, -170, 4), (-124, 170, 4), (124, 170, -5)]
            ForEach(Array(others.enumerated()), id: \.offset) { i, c in
                let k = start.boardScale, slot = corners[min(i, 3)]
                MeiCard(coat: c, live: false)
                    .scaleEffect(0.4 * k * (1 - 0.2 * leave))
                    .rotationEffect(.degrees(slot.2 * (1 + 2 * leave)))
                    .position(x: start.board.x + slot.0 * k * (1 + 0.9 * leave),
                              y: start.board.y + slot.1 * k * (1 + 0.6 * leave))
                    .opacity(1 - Ease.seg(t, 0.30, 0.62))
            }
        }
    }

    // MARK: The card

    @ViewBuilder private var theCard: some View {
        if t < 2.22 {
            let k = start.boardScale
            let dip = Ease.bump(t, 0.36, 0.66)
            let lift = Ease.inOutCubic(Ease.seg(t, 0.60, 1.35))
            let turn = Ease.inOutCubic(Ease.seg(t, 1.38, 1.86))
            let inhale = Ease.inOutCubic(Ease.seg(t, 1.86, 2.10))
            let gone = Ease.seg(t, 2.10, 2.20)
            let floatOn = Ease.seg(t, 0.6, 1.2)
            let ry = floatOn * 10 * sin(t * 2 * .pi * 0.7) + 180 * turn
            let rx = floatOn * 5 * sin(t * 2 * .pi * 0.53 + 1) - 6 * dip
            let rz = floatOn * 2.5 * sin(t * 2 * .pi * 0.41 + 2)
            let s0 = 0.68 * k
            let scale = (s0 + (0.86 - s0) * lift) * (1 - 0.025 * dip) * (1 - 0.07 * inhale) * (1 + 0.5 * gone)
            let x = start.board.x + (liftPoint.x - start.board.x) * lift
            let y = start.board.y + (liftPoint.y - start.board.y) * lift + 26 * dip
            let back = ry > 90
            let edgeOn = turn > 0 && turn < 1 ? 0.35 * abs(sin(ry * .pi / 180)) : 0
            ZStack {
                // A soft shadow under the floating card, fainter and lower as it rises.
                Ellipse().fill(Color.black.opacity(0.18 * (1 - 0.6 * lift)))
                    .frame(width: 200, height: 26).blur(radius: 10)
                    .offset(y: 260 + 60 * lift)
                Group {
                    if back { CardBack(coat: coat).scaleEffect(x: -1) } else { MeiCard(coat: coat, live: false) }
                }
                .overlay { if !back { CardSheen(p: Ease.inOutCubic(Ease.seg(t, 0.85, 1.30))) } }
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.black.opacity(edgeOn)))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color(hex: 0xFFF6E8).opacity(0.85 * inhale)))
                .rotation3DEffect(.degrees(ry), axis: (x: 0, y: 1, z: 0), perspective: 0.3)
                .rotation3DEffect(.degrees(rx), axis: (x: 1, y: 0, z: 0), perspective: 0.3)
                .rotationEffect(.degrees(rz))
            }
            .scaleEffect(scale)
            .position(x: x, y: y)
            .opacity(1 - gone)
        }
    }

    // MARK: Mei

    private var popFrom: Double { stage.y - liftPoint.y - Self.meiWidth * 540 / 510 * 0.25 * 0.5 }

    @ViewBuilder private var mei: some View {
        if t >= Leap.popStart {
            let p = MeiMotion(t: t, popFrom: popFrom, waiting: waiting)
            let k = Self.meiWidth / 510
            let feet = UnitPoint(x: 215 / 510, y: 515 / 540)
            MeiPuppet(coat: coat, pose: p)
                .frame(width: Self.meiWidth, height: Self.meiWidth * 540 / 510)
                .compositingGroup()
                .scaleEffect(x: p.scale * p.sx, y: p.scale * p.sy, anchor: feet)
                .rotationEffect(.degrees(p.tilt), anchor: feet)
                .position(x: stage.x + (255 - 215) * k, y: stage.y - p.height + (270 - 515) * k)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var groundShadow: some View {
        if t >= Leap.popStart {
            let up = Leap.height(t, popFrom: popFrom) + waiting.height * waiting.k
            let k = max(0.25, 1 - up / 300)
            Ellipse().fill(Color(hex: 0x3A4790).opacity(0.16 * k))
                .frame(width: 150 * k, height: 20 * k).blur(radius: 4)
                .position(x: stage.x, y: stage.y + 2)
                .opacity(Ease.seg(t, 2.3, 2.6))
        }
    }

    /// Cream puffs that slide out from Mei's feet on the two big landings.
    @ViewBuilder private var dust: some View {
        ForEach([2.74, 4.94], id: \.self) { at in
            let p = Ease.seg(t, at, at + 0.7)
            if p > 0 && p < 1 {
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Ellipse().fill(Color(hex: 0xFFF6E8))
                        .frame(width: 26 + 18 * p, height: 18 + 12 * p).blur(radius: 3)
                        .position(x: stage.x + side * (60 + 70 * Ease.outCubic(p)), y: stage.y - 6 - 10 * p)
                        .opacity(0.9 * (1 - p))
                }
            }
        }
    }

    // MARK: The task card, the stamp

    @ViewBuilder private var taskCard: some View {
        if t >= 2.92 && t < 4.50 {
            let inP = Ease.seg(t, 2.92, 3.47)
            let x = taskHome.x - (w * 0.7) * (1 - Ease.outBack(inP, 1.15))
            let tilt = -16 * (1 - Ease.spring(t, 2.92, hz: 1.6, decay: 5))
            let bob = Ease.seg(t, 3.3, 3.5) * 7 * sin((air - 3.3) * 2 * .pi * 0.9)
            let boop = t >= 3.64 ? 16 * Ease.ring(t, 3.64, hz: 3, decay: 6) : 0
            let nudge = waiting.nudge * waiting.k            // Mei's careful pat while waiting
            let hit = 0.14 * Ease.ring(t, 4.12, hz: 3, decay: 7)
            let swell = Ease.seg(t, 4.28, 4.44)
            let burst = Ease.seg(t, 4.44, 4.50)
            TaskCard(t: t, stamped: t >= 4.12)
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white.opacity(0.8 * swell)))
                .shadow(color: .white.opacity(swell), radius: 18 * swell)
                .scaleEffect(x: (1 + 0.07 * swell) * (1 + hit * 0.6) * (1 - burst),
                             y: (1 + 0.07 * swell) * (1 - hit) * (1 - burst))
                .rotationEffect(.degrees(tilt - 5 * nudge))
                .position(x: x, y: taskHome.y + bob + max(0, boop) + 7 * nudge)
        }
    }

    @ViewBuilder private var stamp: some View {
        if t >= 3.98 && t < 4.34 {
            let drop = Ease.inCubic(Ease.seg(t, 3.98, 4.12))
            let away = Ease.inCubic(Ease.seg(t, 4.19, 4.34))
            let target = CGPoint(x: taskHome.x + 40, y: taskHome.y - 4)
            let from = CGPoint(x: target.x - 150, y: target.y - 230)
            let s = (1.6 - 0.6 * drop) * (1 - away)
            let landed = Ease.bump(t, 4.12, 4.22)
            ZStack {
                SoftPaw().fill(Color.black.opacity(0.15 * drop * (1 - away))).frame(width: 74, height: 74)
                    .blur(radius: 6 * (1 - drop) + 1)
                    .position(x: target.x + 4, y: target.y + 6)
                SoftPaw().fill(LinearGradient(colors: [Self.blue.mix(.white, 0.25), Self.blue], startPoint: .top, endPoint: .bottom))
                    .overlay(SoftPaw().stroke(Color.white, lineWidth: 3))
                    .frame(width: 74, height: 74)
                    .scaleEffect(x: s * (1 + 0.18 * Ease.bump(t, 4.19, 4.34)), y: s * (1 - 0.3 * landed))
                    .rotationEffect(.degrees(-40 + 26 * drop))
                    .position(x: from.x + (target.x - from.x) * drop, y: from.y + (target.y - from.y) * drop)
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: Counter, words, button

    @ViewBuilder private var counterPill: some View {
        if t >= 4.28 {
            let drop = Ease.spring(t, 4.28, hz: 1.4, decay: 6.5)
            let pump = (0..<12).reduce(0.0) { $0 + 0.06 * max(0, Ease.ring(t, PawFlight.arrival($1), hz: 3, decay: 10)) }
            let first = PawFlight.arrival(0)
            let roll = Ease.outBack(Ease.seg(t, first, first + 0.32), 1.6)
            HStack(spacing: 7) {
                SoftPaw().fill(Self.blue).frame(width: 20, height: 20)
                ZStack {
                    Text("0").offset(y: -26 * roll).opacity(1 - min(1, roll))
                    Text("1").offset(y: 26 * (1 - roll)).opacity(min(1, roll))
                }
                .font(Theme.font(22, .black, scales: false))
                .foregroundStyle(Theme.action)
                .frame(width: 16, height: 28)
                .clipped()
                Text("done today")
                    .font(Theme.font(14, .bold, scales: false))
                    .foregroundStyle(GojoColor.inkSoft)
            }
            .padding(.horizontal, 16)
            .frame(height: 42)
            .background(Capsule().fill(.white).shadow(color: Color(hex: 0x2F3E9E).opacity(0.14), radius: 12, y: 5))
            .scaleEffect(1 + min(0.12, pump))
            .position(x: counter.x, y: counter.y - 120 * (1 - drop))
            .accessibilityLabel(t > first ? "1 done today" : "0 done today")
        }
    }

    @ViewBuilder private var words: some View {
        VStack(spacing: 10) {
            LetterTitle(text: "Hi! I'm \(MeiName.shown).", t: t - 5.22)
            VStack(spacing: 0) {
                WrittenLine(text: "Less pressure, more done.", p: Ease.inOutCubic(Ease.seg(t, 5.82, 6.42)))
                WrittenLine(text: "One tick at a time.", p: Ease.inOutCubic(Ease.seg(t, 6.44, 7.04)))
            }
        }
        .position(x: w / 2, y: stage.y + 120)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hi! I'm \(MeiName.shown). Less pressure, more done. One tick at a time.")
    }

    @ViewBuilder private var letsGo: some View {
        let at = MeiChosenView.ctaAt
        let rise = Ease.spring(t, at, hz: 1.5, decay: 7.5)
        let shine = Ease.inOutCubic(Ease.seg(t, at + 0.7, at + 1.4))
        let pulse = t > at + 1.5 ? 0.015 * sin((t - at) * 2 * .pi * 0.6) : 0
        Button {
            Haptics.typeTick()
            onDone()
        } label: {
            HStack(spacing: 8) {
                Text("Let's go")
                Image(systemName: "arrow.right")
            }
            .font(Theme.font(19, .black, scales: false))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(Capsule().fill(Self.blue).shadow(color: Self.blue.opacity(0.4), radius: 14, y: 6))
            .overlay { ButtonShine(p: shine) }
        }
        .buttonStyle(PressScale())
        .padding(.horizontal, 24)
        .scaleEffect(1 + pulse)
        .position(x: w / 2, y: h - bottom - 40 + 220 * (1 - rise))
        .opacity(t >= at ? 1 : 0)
        .allowsHitTesting(t > at + 0.2)
    }
}

// MARK: - Mei's moves at time t

/// Everything Mei's puppet and its placement need at one instant.
private struct MeiMotion {
    var height = 0.0, scale = 1.0, sx = 1.0, sy = 1.0, tilt = 0.0
    var armL = "Down", armLTurn = 0.0, armR = "Arm", armRTurn = 0.0
    var earL = 0.0, earR = 0.0, tail = 0.0
    var eyes = "Open", mouth = "Small"

    var blush = 0.0

    init(t: Double, popFrom: Double, waiting: Waiting) {
        let air = t + waiting.drift
        let spr = Springs.shared.at(t)
        height = Leap.height(t, popFrom: popFrom)

        // Pop in from a quarter size, stretched going up, then on the stage.
        let pop = Ease.seg(t, Leap.popStart, Leap.popLand)
        scale = 0.25 + 0.75 * min(1.08, Ease.outBack(pop, 1.4))
        var stretch = 0.0
        if t < Leap.popLand { stretch = pop < 0.45 ? 0.16 * sin(pop / 0.45 * .pi / 2) : 0.10 * Ease.seg(pop, 0.45, 1) }
        if t > 4.50 && t < 4.94 { stretch = 0.12 * abs(1 - 2 * Ease.seg(t, 4.50, 4.94)) }
        let sq = Leap.squash(t) + spr.jelly
        sy = (1 + stretch) * (1 - sq)
        sx = (1 - stretch * 0.6) * (1 + sq * 0.9)

        // Lean: mid-air, toward the card, wind-up, the boop, the wave's rock, an idle sway.
        tilt = -6 * Ease.bump(t, Leap.popStart, Leap.popLand)
        tilt += -3.5 * Ease.seg(t, 2.92, 3.30) * (1 - Ease.seg(t, 3.40, 3.55))
        if t < 3.64 { tilt += 6 * Ease.bump(t, 3.40, 3.68) }
        if t >= 3.64 { tilt += -10 * Ease.outCubic(Ease.seg(t, 3.64, 3.72)) * (1 - Ease.inOutCubic(Ease.seg(t, 3.80, 4.20))) }
        tilt += 5 * Ease.envelope(t, 6.15, 7.50) * sin((t - 6.15) * 2 * .pi * 1.3)
        if t > 4.2 { tilt += 1.6 * Ease.seg(t, 4.2, 4.8) * sin((t - 4.2) * 2 * .pi * 0.42) }
        if t > 5.9 { sy *= 1 + 0.014 * Ease.seg(t, 5.9, 6.3) * sin((t - 5.9) * 2 * .pi * 0.55) }

        // The free paw (viewer's left) and the paw holding the glasses.
        func rise(_ from: Double) -> Double {   // swings up from hanging, with a little overshoot
            Keyframes.value(min(1, max(0, (t - from) / 0.3)), [(0, 0), (0.6, 1.1), (0.82, 0.97), (1, 1)])
        }
        if t >= 2.76 && t < 3.10 {
            armL = "Up"; armLTurn = (1 - rise(2.76)) * -60
        } else if t >= 3.40 && t < 3.64 {
            armL = "Up"; armLTurn = (1 - rise(3.40)) * -60 - 8                    // cocked up
        } else if t >= 3.64 && t < 4.05 {
            armL = "Out"; armLTurn = 34 * Ease.outCubic(Ease.seg(t, 3.64, 3.72)) - 10 * Ease.seg(t, 3.85, 4.05)
        } else if t >= 4.36 && t < 5.0 {
            armL = "Up"; armLTurn = (1 - rise(4.36)) * -60
            armR = "ArmHigh"; armRTurn = (1 - rise(4.36)) * 14
        } else if t >= 6.15 && t < 7.50 {
            let env = Ease.envelope(t, 6.15, 7.50)
            armL = "Up"; armLTurn = (1 - rise(6.15)) * -60 + 28 * env * sin((t - 6.15) * 2 * .pi * 2.5)
        }
        if armL != "Down" { armLTurn += 0.25 * spr.ear }
        if armR == "Arm" { armRTurn = 3 * sin(air * 2 * .pi / 3.3) + 0.15 * spr.tail }

        // Ears follow the springs; fold back on the wind-up, perk toward the card, flop at the
        // stamp; three quick flicks near the end.
        var ear = spr.ear
        ear += 9 * Ease.bump(t, 3.36, 3.70)
        ear -= 6 * Ease.bump(t, 2.92, 3.40)
        ear += 10 * Ease.ring(t, 4.12, hz: 3.1, decay: 5)
        earL = -ear
        earR = ear * 0.8
        for (at, left) in [(7.55, true), (7.72, false), (8.40, true)] where t >= at && t < at + 0.12 {
            let f = -11 * sin(Ease.seg(t, at, at + 0.12) * .pi)
            if left { earL += f } else { earR -= f }
        }

        // Tail: the springs, a curious swish, lifted on the wind-up, swishing with the wave, idle.
        tail = spr.tail
        tail += 7 * Ease.envelope(t, 2.92, 3.47) * sin((t - 2.92) * 2 * .pi * 2)
        tail -= 8 * Ease.bump(t, 3.40, 3.70)
        tail += 9 * Ease.envelope(t, 6.15, 7.50) * sin((t - 6.15) * 2 * .pi * 1.3 + .pi)
        tail += 3 * sin(air * 2 * .pi / 2.6)

        // Face.
        if t < Leap.popLand { eyes = "Wide"; mouth = "O" }
        else if t < 3.10 { eyes = "Happy"; mouth = "Open" }
        else if t < 3.64 { eyes = t >= 3.25 ? "LookL" : "Open" }
        else if t < 3.98 { eyes = "Wide"; mouth = "O" }
        else if t >= 4.12 && t < 5.05 { eyes = "Happy"; mouth = "Open" }
        else if t >= 6.15 && t < 7.50 { mouth = "Open" }
        for at in [3.18, 6.95, 8.15] where t >= at && t < at + 0.16 {
            let u = t - at
            eyes = u < 0.04 || u >= 0.12 ? "Half" : "Closed"
        }

        // The little act while the card waits, on top.
        let k = waiting.k
        guard k > 0 else { return }
        height += waiting.height * k
        tilt += waiting.tilt * k
        sy *= 1 - (waiting.squash - waiting.breath) * k
        sx *= 1 + waiting.squash * 0.9 * k
        tail += waiting.tail * k
        earL += waiting.earL * k
        earR += waiting.earR * k
        blush = waiting.blush * k
        if waiting.on {
            armL = waiting.arm; armLTurn = waiting.armTurn
            eyes = waiting.eyes; mouth = waiting.mouth
        }
    }
}

/// Mei from Home's own parts (every coat), each part turned around its joint.
private struct MeiPuppet: View {
    var coat: GojCoat
    var pose: MeiMotion

    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 510, y: y / 540) }
    private func part(_ name: String) -> some View { Image(name).resizable().scaledToFit() }

    var body: some View {
        let fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        ZStack {
            part("HomeRigTail" + fur).rotationEffect(.degrees(pose.tail), anchor: at(345, 440))
            part("HomeRigBodyNoArm" + fur)
            part("HomeRigArmL" + pose.armL + fur).rotationEffect(.degrees(pose.armLTurn), anchor: at(88, 338))
            part("HomeRigEarL" + fur).rotationEffect(.degrees(pose.earL), anchor: at(140, 172))
            part("HomeRigEarR" + fur).rotationEffect(.degrees(pose.earR), anchor: at(305, 174))
            if pose.blush > 0 { Blush(k: pose.blush) }
            part("HomeRigEyes" + pose.eyes + face)
            part("HomeRigMouth" + pose.mouth + face)
            part("HomeRig" + pose.armR + fur)
                .rotationEffect(.degrees(pose.armRTurn), anchor: pose.armR == "ArmHigh" ? at(352, 352) : at(368, 322))
        }
    }
}

/// A warmer pink over the cheeks that are already drawn on the body.
private struct Blush: View {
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

// MARK: - Pieces

/// The back of Mei's card: the frame's colours, a soft dot pattern, a cream paw and "Mei".
private struct CardBack: View {
    var coat: GojCoat
    var body: some View {
        let look = MeiCard.Look.of(coat)
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: look.top), Color(hex: look.bottom)], startPoint: .top, endPoint: .bottom))
            Canvas { g, s in
                for row in 0..<14 {
                    for col in 0..<9 {
                        let x = Double(col) * s.width / 8.5 + (row % 2 == 0 ? 8 : 24)
                        let y = Double(row) * s.height / 13 + 14
                        g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 4, height: 4)), with: .color(.white.opacity(0.22)))
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.7), lineWidth: 3)
                .padding(12)
            VStack(spacing: 10) {
                SoftPaw().fill(Color(hex: 0xFFF8EE)).frame(width: 120, height: 120)
                Text("Mei").font(Theme.hand(48)).foregroundStyle(Color(hex: 0xFFF8EE))
            }
        }
        .frame(width: 300, height: 486)
    }
}

/// One soft diagonal band of light across the card's face.
private struct CardSheen: View {
    var p: Double
    var body: some View {
        if p > 0 && p < 1 {
            GeometryReader { g in
                LinearGradient(colors: [.white.opacity(0), .white.opacity(0.5), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                    .frame(width: g.size.width * 0.4, height: g.size.height * 1.6)
                    .rotationEffect(.degrees(22))
                    .offset(x: -g.size.width * 0.6 + g.size.width * 1.7 * p, y: -g.size.height * 0.3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
        }
    }
}

/// A warm sheen across the button.
private struct ButtonShine: View {
    var p: Double
    var body: some View {
        if p > 0 && p < 1 {
            GeometryReader { g in
                LinearGradient(colors: [.white.opacity(0), .white.opacity(0.45), .white.opacity(0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: 70)
                    .rotationEffect(.degrees(18))
                    .offset(x: -70 + (g.size.width + 140) * p)
            }
            .clipShape(Capsule())
            .allowsHitTesting(false)
        }
    }
}

/// The "one tiny thing" card: a ring that fills blue and ticks, the label calming to grey-blue,
/// and the ink paw the stamp leaves.
private struct TaskCard: View {
    var t: Double
    var stamped: Bool

    var body: some View {
        let fill = Ease.outBack(Ease.seg(t, 3.69, 3.86), 2.0)
        let check = Ease.outCubic(Ease.seg(t, 3.75, 3.93))
        let calm = Ease.seg(t, 3.75, 3.93)
        HStack(spacing: 10) {
            ZStack {
                Circle().strokeBorder(Color(hex: 0xC9D2E8), lineWidth: 2.5)
                Circle().fill(FirstTickScene.blue).scaleEffect(fill)
                CheckMark().trim(from: 0, to: check)
                    .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .padding(7)
            }
            .frame(width: 26, height: 26)
            Text("one tiny thing")
                .font(Theme.font(16, .heavy, scales: false))
                .foregroundStyle(GojoColor.ink.mix(Color(hex: 0x8A9BC0), calm))
        }
        .padding(.leading, 12).padding(.trailing, 18)
        .frame(height: 48)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white)
            .shadow(color: Color(hex: 0x2F3E9E).opacity(0.16), radius: 14, y: 7))
        .overlay(alignment: .trailing) {
            if stamped {
                SoftPaw().fill(FirstTickScene.blue.opacity(0.55)).frame(width: 26, height: 26)
                    .rotationEffect(.degrees(-14)).offset(x: -2, y: 2)
            }
        }
    }
}

private struct CheckMark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY + r.height * 0.05))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.38, y: r.maxY - r.height * 0.08))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.12))
        return p
    }
}

/// The 12 paws the card bursts into, each flying out and then curving up into the counter.
private struct PawFlight: View {
    var t: Double
    var from: CGPoint
    var to: CGPoint

    static let start = 4.44
    static func duration(_ i: Int) -> Double { 0.55 + 0.17 * Double((i * 7) % 12) / 11 }
    static func arrival(_ i: Int) -> Double { start + Double(i) * 0.022 + duration(i) }
    static let colours = [Color(hex: 0x647EF0), Color(hex: 0x8EA5FA), Theme.action, Color(hex: 0xB9C6FC)]

    var body: some View {
        Canvas { g, _ in
            for i in 0..<12 {
                let t0 = Self.start + Double(i) * 0.022, d = Self.duration(i)
                for ghost in 0..<4 {
                    let p = Ease.seg(t - Double(ghost) * 0.03, t0, t0 + d)
                    guard p > 0 && p < 1 else { continue }
                    let e = Ease.inOutCubic(p)
                    let a = Double(i) / 12 * 2 * .pi
                    let c = CGPoint(x: from.x + cos(a) * 130, y: from.y + sin(a) * 90 - 40)
                    let x = (1 - e) * (1 - e) * from.x + 2 * (1 - e) * e * c.x + e * e * to.x
                    let y = (1 - e) * (1 - e) * from.y + 2 * (1 - e) * e * c.y + e * e * to.y
                    let s = 18.0 * (1 - 0.35 * e) * (ghost == 0 ? 1 : 0.8)
                    let rect = CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)
                    let alpha = ghost == 0 ? 1 : 0.28 / Double(ghost)
                    g.fill(SoftPaw().path(in: rect), with: .color(Self.colours[i % 4].opacity(alpha)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// "Hi! I'm Mei." letter by letter: each springs in, rises and untwists, 32 ms apart.
private struct LetterTitle: View {
    var text: String
    var t: Double
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { i, ch in
                letter(String(ch), i)
            }
        }
        .shadow(color: .white.opacity(0.9), radius: 8)
    }

    private func letter(_ s: String, _ i: Int) -> some View {
        let u = t - Double(i) * 0.032
        let pop = Ease.spring(u, 0, hz: 1.6, decay: 7)
        let rise = Ease.outCubic(Ease.seg(u, 0, 0.45))
        return Text(s)
            .font(Theme.font(35, .black, scales: false))
            .foregroundStyle(Theme.inkSlate)
            .scaleEffect(max(0.01, pop))
            .offset(y: 60 * (1 - rise))
            .rotationEffect(.degrees((i % 2 == 0 ? 12 : -12) * (1 - rise)))
            .opacity(u > 0 ? min(1, u / 0.12) : 0)
    }
}

/// A Caveat line written on from left to right behind a 60 pt soft edge.
private struct WrittenLine: View {
    var text: String
    var p: Double
    var body: some View {
        Text(text)
            .font(Theme.hand(25))
            .foregroundStyle(Theme.inkSlate)
            .fixedSize()
            .mask(alignment: .leading) {
                GeometryReader { g in
                    LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.8),
                                           .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: max(1, (g.size.width + 60) * p))
                }
            }
    }
}

/// 22 soft out-of-focus discs drifting up at different depths.
private struct Bokeh: View {
    var t: Double
    var size: CGSize
    var tint: Color
    var body: some View {
        Canvas { g, s in
            for i in 0..<22 {
                let r = rand(i)
                let depth = 0.35 + 0.5 * r.2
                let rad = 10 + 34 * r.2
                let span = s.height + 100
                var y = (r.1 * span - t * 18 * depth).truncatingRemainder(dividingBy: span)
                if y < -50 { y += span }
                let x = r.0 * s.width + 12 * sin(t * 0.4 + r.0 * 9)
                g.fill(Path(ellipseIn: CGRect(x: x - rad, y: y - rad, width: rad * 2, height: rad * 2)),
                       with: .color((i % 3 == 0 ? tint : .white).opacity(0.05 + 0.11 * r.0)))
            }
        }
        .blur(radius: 6)
        .opacity(Ease.seg(t, 0.5, 1.2))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Confetti in three depths: 50 pieces burst from the bloom, 26 drift down from the top.
/// Closed-form drag and light gravity, so a piece is wherever time says it is.
private struct ConfettiLayer: View {
    var t: Double
    var layer: Int
    var origin: CGPoint
    var size: CGSize
    var colours: [Color]

    var body: some View {
        Canvas { g, s in
            for i in 0..<76 where i % 3 == layer {
                draw(i, in: g, size: s)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ i: Int, in g: GraphicsContext, size s: CGSize) {
        let r = rand(i + 100)
        let burst = i < 50
        let born = burst ? 2.10 : 2.70 + r.0 * 2.4
        let u = t - born
        guard u > 0 else { return }
        if burst && u > 3.4 { return }
        var x: Double, y: Double
        let scale = layer == 0 ? 0.65 : layer == 1 ? 1 : 1.5
        if burst {
            let a = r.0 * 2 * .pi, v = 700 + 900 * r.1, k = 2.6 + r.2, grav = 260.0
            let f = (1 - exp(-k * u)) / k
            x = origin.x + cos(a) * v * f + 14 * sin(u * (3 + r.2 * 3) + r.1 * 6)
            y = origin.y + (sin(a) * v - grav / k) * f + grav / k * u
        } else {
            let fall = 60 + 60 * r.2
            x = r.1 * s.width + 22 * sin(u * (1.2 + r.2) + r.0 * 8)
            y = -40 + (u * fall).truncatingRemainder(dividingBy: s.height + 80)
        }
        let fade = burst ? min(1, (3.4 - u) / 0.6) : min(1, u / 0.4)
        let colour = colours[i % colours.count].opacity(max(0, fade))
        var c = g
        c.translateBy(x: x, y: y)
        c.rotate(by: .degrees(u * (r.2 - 0.5) * 420))
        let sz = (6 + 7 * r.2) * scale
        switch i % 4 {
        case 0:     // a rounded strip that flips
            let flip = abs(cos(u * (5 + 4 * r.1)))
            let rect = CGRect(x: -sz * flip / 2, y: -sz * 0.9, width: max(1, sz * flip), height: sz * 1.8)
            c.fill(Path(roundedRect: rect, cornerRadius: sz * 0.3), with: .color(colour))
        case 1:
            c.fill(Path(ellipseIn: CGRect(x: -sz * 0.4, y: -sz * 0.4, width: sz * 0.8, height: sz * 0.8)), with: .color(colour))
        case 2:
            c.fill(sparkle(sz), with: .color(colour))
        default:
            c.fill(SoftPaw().path(in: CGRect(x: -sz * 0.7, y: -sz * 0.7, width: sz * 1.4, height: sz * 1.4)), with: .color(colour))
        }
    }

    private func sparkle(_ s: Double) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: -s))
        p.addQuadCurve(to: CGPoint(x: s, y: 0), control: .zero)
        p.addQuadCurve(to: CGPoint(x: 0, y: s), control: .zero)
        p.addQuadCurve(to: CGPoint(x: -s, y: 0), control: .zero)
        p.addQuadCurve(to: CGPoint(x: 0, y: -s), control: .zero)
        return p
    }
}

/// Three numbers in 0...1 that are the same for a piece every time.
private func rand(_ i: Int) -> (Double, Double, Double) {
    func h(_ n: Int) -> Double { let x = sin(Double(n) * 12.9898) * 43758.5453; return x - floor(x) }
    return (h(i * 3 + 1), h(i * 3 + 2), h(i * 3 + 3))
}

private extension Color {
    /// This colour mixed toward another (works on iOS 16).
    func mix(_ other: Color, _ k: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let k = CGFloat(max(0, min(1, k)))
        return Color(red: r1 + (r2 - r1) * k, green: g1 + (g2 - g1) * k, blue: b1 + (b2 - b1) * k, opacity: a1 + (a2 - a1) * k)
    }
}
