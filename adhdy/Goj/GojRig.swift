import SwiftUI

/// Goj built from separate parts (owner's 17 pictures, 2026-12-09, design/goj-rig): shadow, tail,
/// body, three mouths, paws, the gift in pieces, badge, coin, heart, sparkle; then his face without
/// sunglasses: a bare body and six pairs of eyes (the owner liked him better without). Every part is a
/// 650 x 700 px picture with the part in its place, so stacking them rebuilds the scene pictures.
/// Here each part moves on its own: the tail wags, he breathes and blinks, his eyes, paws and mouth
/// change, the gift shakes and its lid flies off. Used by the big moments (GojMoment.swift).
///
/// All motion is a plain function of time (`RigFrame`), drawn by one TimelineView, so nothing
/// depends on SwiftUI animations finishing. Reduce Motion: the settled pose, nothing moving.
struct GojRig: View {
    enum Pose: Equatable {
        case gift(opened: Bool)     // holding the gift; opened = lid off, glow rising
        case cheer(coin: Bool)      // both paws up under the streak badge (or the gold coin)
        case highFive               // the big paw comes up and slaps
        case hug                    // arms open, hearts rising
    }

    var pose: Pose
    /// Seconds after it appears before the action starts (while it is still sliding in).
    var delay: Double = 0
    /// His sunglasses pushed up on his head. Off: the owner wanted him without them (2026-12-09).
    var glassesUp = GojRig.glassesPreview

    /// Debug builds: `-debug.rigGlasses YES` shows the sunglasses on his head, to compare.
    static let glassesPreview: Bool = {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "debug.rigGlasses")
        #else
        return false
        #endif
    }()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var openedAt: Date?

    static let canvas = CGSize(width: 650, height: 700)

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width / Self.canvas.width, geo.size.height / Self.canvas.height)
            Group {
                if reduceMotion {
                    RigFigure(frame: RigFrame(pose: pose, t: 0, a: 100, u: isOpen ? 100 : nil, still: true, glasses: glassesUp), s: s)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 60)) { context in
                        let t = context.date.timeIntervalSince(start)
                        let u = openedAt.map { max(0, context.date.timeIntervalSince($0)) }
                        RigFigure(frame: RigFrame(pose: pose, t: t, a: max(0, t - delay), u: u, still: false, glasses: glassesUp), s: s)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(Self.canvas.width / Self.canvas.height, contentMode: .fit)
        .onAppear { start = Date() }
        .onChange(of: pose) { _, new in
            if case .gift(true) = new, openedAt == nil { openedAt = Date() }
        }
        .accessibilityHidden(true)
    }

    private var isOpen: Bool {
        if case .gift(true) = pose { return true }
        return false
    }
}

// MARK: - The numbers for one instant

/// Where every part is at one moment. Distances are in the pictures' pixels (650 x 700), angles in
/// degrees (clockwise).
struct RigFrame {
    struct Move { var dx = 0.0, dy = 0.0, rot = 0.0, scale = 1.0, opacity = 1.0 }
    enum Gift { case none, closed, open }
    enum Prop { case none, badge, coin }

    var tail = 0.0
    var breath = 0.0            // added to the body's height
    var lean = 0.0
    var hop = 0.0               // up is negative
    var squash = 1.0            // height; width goes the other way
    var mouth = "RigMouthSmall"
    var eyes = "RigEyesOpen"
    var glasses: Move? = nil    // the sunglasses pushed up on his head
    var pawsBehind = false
    var pawL: Move? = nil
    var pawR: Move? = nil
    var gift = Gift.none
    var hands = Move()          // the gift and the paws on it, shaking together
    var lid: Move? = nil
    var glow: Move? = nil
    var pawHigh: Move? = nil
    var prop = Prop.none
    var propMove = Move()
    var propSpin = 0.0          // the coin turning around its upright axis
    var hearts: [Move] = []
    var sparks: [Move] = []     // dx, dy from the middle of the canvas

    init(pose: GojRig.Pose, t: Double, a: Double, u: Double?, still: Bool, glasses wearsGlasses: Bool = false) {
        let live = still ? 0.0 : 1.0
        func wave(_ period: Double, _ phase: Double = 0) -> Double { live * sin((t / period + phase) * 2 * .pi) }

        /// Open eyes that blink every few seconds, twice now and then.
        func blinking(_ open: String = "RigEyesOpen") -> String {
            guard !still else { return open }
            let period = 3.7
            let n = Int(t / period), c = t - Double(n) * period
            func lid(_ c: Double) -> String? {
                if c < 0 || c >= 0.18 { return nil }
                return c < 0.05 || c >= 0.13 ? "RigEyesHalf" : "RigEyesClosed"
            }
            if let e = lid(c - 2.9) { return e }
            if n % 3 == 1, let e = lid(c - 3.15) { return e }
            return open
        }

        breath = 0.012 * wave(3.4)
        var excited = 0.0
        if wearsGlasses { glasses = Move() }

        switch pose {
        case .gift:
            pawL = Move(); pawR = Move()
            if let u {
                // Squash, pop, settle.
                squash = 1 - 0.1 * exp(-3 * u) * sin(17 * u)
                excited = u < 3 ? 1 : max(0.45, 1 - (u - 3) * 0.3)
                let v = u - 0.09
                if v < 0 {
                    gift = .closed
                    eyes = "RigEyesClosed"      // squeezed shut as he pulls the lid
                } else {
                    gift = .open
                    mouth = "RigMouthOpen"
                    // Amazed, then smiling, then back to himself.
                    eyes = still ? "RigEyesHappy" : u < 1.8 ? "RigEyesWow" : u < 3.4 ? "RigEyesHappy" : blinking()
                    // The lid shoots up spinning and stays in the air above his head, as in the picture.
                    let rise = 1 - exp(-5 * v) * cos(7 * v)
                    lid = Move(dx: 2 * RigFrame.easeOut(v / 0.6),
                               dy: -342 * rise + 5 * wave(2.2),
                               rot: -372 * RigFrame.easeOut(v / 0.8) + 3 * wave(2.9),
                               scale: 1 - 0.55 * RigFrame.easeOut(v / 0.6))
                    let grow = RigFrame.springy(v * 0.9)
                    glow = Move(scale: (0.3 + 0.7 * grow) * (1 + 0.03 * wave(1.6)),
                                opacity: min(1, v / 0.15) * (0.9 + 0.1 * wave(1.6, 0.25)))
                    // The paws jump off the box and come back.
                    let kick = 10 * exp(-5 * v) * sin(12 * v)
                    pawL = Move(dx: -kick, dy: -kick * 0.5)
                    pawR = Move(dx: kick, dy: -kick * 0.5)
                    glasses?.dy = -kick * 1.4
                    // Sparkles thrown out of the box.
                    if !still, v < 1.0 {
                        for i in 0..<7 {
                            let angle = (-155.0 + 21.5 * Double(i)) * .pi / 180
                            let speed = 430.0 + Double((i * 37) % 5) * 45
                            let x = cos(angle) * speed * v
                            let y = sin(angle) * speed * v + 0.5 * 900 * v * v
                            sparks.append(Move(dx: 258 - 325 + x, dy: 470 - 350 + y, rot: 200 * v,
                                               scale: 0.3 + 0.05 * Double(i % 3), opacity: max(0, 1 - v / 1.0)))
                        }
                    }
                }
            } else {
                gift = .closed
                eyes = blinking()
                // Every few seconds he looks down at the box and gives it a shake.
                if !still, a > 0.5, a <= 0.75 { eyes = "RigEyesDown" }
                if !still, a > 0.75 {
                    let c = (a - 0.75).truncatingRemainder(dividingBy: 2.6)
                    if c < 0.85 || c > 2.35 { eyes = "RigEyesDown" }
                    if c < 0.6 {
                        let fade = 1 - c / 0.6
                        hands.rot = 8 * sin(c * 2 * .pi * 4.2) * fade
                        hands.dy = -9 * sin(c / 0.6 * .pi)
                        lean = -hands.rot * 0.2
                    }
                }
            }

        case .cheer(let coin):
            mouth = "RigMouthOpen"
            excited = a < 2.6 ? 1 : 0.5
            eyes = still || a < 1.4 ? "RigEyesHappy" : blinking()
            // Paws go up, then pump in turn.
            let up = min(1.15, RigFrame.springy(max(0, a - 0.1)))
            let pump = 7 * wave(0.45) * (a < 1.8 ? 1 : 0.3)
            pawL = Move(dx: 11 * up, dy: -45 * up + pump, rot: 55 * up)
            pawR = Move(dx: -11 * up, dy: -45 * up - pump, rot: -55 * up)
            // Two little jumps.
            if !still, a < 1.2 { hop = -18 * abs(sin(a / 0.4 * .pi)) * (1 - a / 1.2) }
            // The badge drops onto its place above his head.
            prop = coin ? .coin : .badge
            let d = a - 0.25
            if d < 0 {
                propMove.opacity = 0
            } else {
                propMove.opacity = min(1, d / 0.1)
                propMove.dy = -330 * (1 - RigFrame.bounce(d / 0.75)) + 5 * wave(2.0)
                if coin {
                    if !still, d > 1.1 {
                        let c = (d - 1.1).truncatingRemainder(dividingBy: 3.2)
                        if c < 0.7 { propSpin = 360 * RigFrame.easeInOut(c / 0.7) }
                        if c < 1.0 { eyes = "RigEyesWow" }
                    }
                } else {
                    propMove.rot = 7 * wave(1.8)
                }
            }
            propMove.dx = -57
            propMove.dy += coin ? -232 : -268
            if wearsGlasses { propMove.dy -= coin ? 58 : 36 }      // clear of the sunglasses

        case .highFive:
            mouth = "RigMouthOpen"
            excited = 0.6
            pawsBehind = true
            pawL = Move(dx: -14, dy: 12)
            eyes = still ? "RigEyesHappy" : blinking()
            let up = RigFrame.springy(max(0, a - 0.15))
            var paw = Move(rot: 62 * (1 - up) + 5 * wave(1.3), opacity: min(1, max(0, a - 0.1) / 0.12))
            // The slap, again every few seconds.
            if a > 0.75 {
                let c = still ? 9 : (a - 0.75).truncatingRemainder(dividingBy: 2.8)
                if c < 0.6 { eyes = "RigEyesHappy" }
                if c < 0.24 {
                    let punch = sin(c / 0.24 * .pi)
                    paw.scale = 1 + 0.3 * punch
                    lean = 2 * punch
                }
                if c < 0.45 {
                    let out = RigFrame.easeOut(c / 0.45)
                    for angle in [-158.0, -95.0, -28.0] {
                        let r = 78 + 62 * out
                        sparks.append(Move(dx: 492 - 325 + cos(angle * .pi / 180) * r,
                                           dy: 372 - 350 + sin(angle * .pi / 180) * r,
                                           rot: 90 * out, scale: 0.42 * (1 - 0.5 * out), opacity: 1 - out))
                    }
                }
            }
            pawHigh = paw

        case .hug:
            mouth = "RigMouthSmile"
            pawsBehind = true
            let open = RigFrame.springy(max(0, a - 0.1))
            let squeeze = still ? 0.6 : 0.5 + 0.5 * wave(2.6)
            let out = (24 + 24 * squeeze) * open
            eyes = still || squeeze < 0.62 ? "RigEyesHappy" : blinking()
            pawL = Move(dx: -out, dy: -20 * open, rot: -20 * open)
            pawR = Move(dx: out, dy: -20 * open, rot: 20 * open)
            lean = 1.6 * wave(2.6)
            // Hearts float up around his head.
            let spots: [(x: Double, y: Double)] = [(118, 150), (492, 196), (432, 96)]
            for (i, spot) in spots.enumerated() {
                if still {
                    hearts.append(Move(dx: spot.x - 325, dy: spot.y - 342, scale: i == 1 ? 0.75 : 0.55))
                } else {
                    let p = ((t + Double(i) * 0.93) / 2.8).truncatingRemainder(dividingBy: 1)
                    hearts.append(Move(dx: spot.x - 325 + 12 * sin(p * 2 * .pi + Double(i)),
                                       dy: spot.y - 342 + 70 - 150 * p,
                                       rot: 10 * sin(p * 2 * .pi),
                                       scale: (i == 1 ? 0.75 : 0.55) * (0.6 + 0.4 * min(1, p * 4)),
                                       opacity: sin(p * .pi)))
                }
            }
        }

        // The tail: a slow sway, or a quick happy wag.
        tail = (1 - excited) * 7 * wave(1.7) + excited * 11 * wave(0.5)
    }

    static func easeOut(_ x: Double) -> Double { 1 - pow(1 - min(1, max(0, x)), 3) }
    static func easeInOut(_ x: Double) -> Double {
        let x = min(1, max(0, x))
        return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }
    /// 0 to 1 with a little overshoot.
    static func springy(_ x: Double) -> Double { 1 - exp(-7 * x) * cos(11 * x) }
    /// 0 to 1, landing with two small bounces.
    static func bounce(_ x: Double) -> Double {
        let x = min(1, max(0, x)), n = 7.5625, d = 2.75
        if x < 1 / d { return n * x * x }
        if x < 2 / d { let y = x - 1.5 / d; return n * y * y + 0.75 }
        if x < 2.5 / d { let y = x - 2.25 / d; return n * y * y + 0.9375 }
        let y = x - 2.625 / d
        return n * y * y + 0.984375
    }
}

// MARK: - Drawing one instant

private struct RigFigure: View {
    let frame: RigFrame
    let s: CGFloat

    private var w: CGFloat { GojRig.canvas.width * s }
    private var h: CGFloat { GojRig.canvas.height * s }
    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 650, y: y / 700) }
    private func part(_ name: String) -> some View {
        // His coat (owner's second set, 2026-12-10): fur parts once per coat, light lines on dark fur.
        let coat = GojCoat.current
        let fur = name.hasPrefix("RigBodyBare") || name.hasPrefix("RigTail") || name.hasPrefix("RigPaw")
        let face = name.hasPrefix("RigEyes") || name.hasPrefix("RigMouth")
        let picture = fur ? name + coat.suffix : face && coat.lightFace ? name + "Light" : name
        return Image(picture).resizable().frame(width: w, height: h)
    }

    /// A part turned and scaled around its own middle, then moved.
    private func moved(_ name: String, _ m: RigFrame.Move, around x: CGFloat, _ y: CGFloat) -> some View {
        part(name)
            .scaleEffect(m.scale, anchor: at(x, y))
            .rotationEffect(.degrees(m.rot), anchor: at(x, y))
            .offset(x: m.dx * s, y: m.dy * s)
            .opacity(m.opacity)
    }

    var body: some View {
        ZStack {
            part("RigShadow")
                .scaleEffect(1 + frame.hop / 130, anchor: at(278, 671))
                .opacity(1 + frame.hop / 60)
            character
                .scaleEffect(x: 1 - (frame.squash - 1) * 0.6, y: frame.squash * (1 + frame.breath), anchor: at(258, 668))
                .rotationEffect(.degrees(frame.lean), anchor: at(258, 668))
                .offset(y: frame.hop * s)
            ForEach(frame.hearts.indices, id: \.self) { i in
                moved("RigHeart", frame.hearts[i], around: 325, 342)
            }
            ForEach(frame.sparks.indices, id: \.self) { i in
                moved("RigSparkle", frame.sparks[i], around: 325, 350)
            }
        }
        .frame(width: w, height: h)
    }

    private var character: some View {
        ZStack {
            part("RigTail").rotationEffect(.degrees(frame.tail), anchor: at(415, 588))
            if frame.pawsBehind { paws }
            part("RigBodyBare")
            part(frame.eyes)
            part(frame.mouth)
            if let glasses = frame.glasses { sunglasses(glasses) }
            hands
            if let paw = frame.pawHigh { moved("RigPawHigh", paw, around: 436, 452) }
            prop
        }
    }

    @ViewBuilder private var paws: some View {
        if let l = frame.pawL { moved("RigPawL", l, around: 97, 465) }
        if let r = frame.pawR { moved("RigPawR", r, around: 413, 465) }
    }

    /// The gift and the paws holding it.
    private var hands: some View {
        ZStack {
            if let glow = frame.glow { moved("RigGiftGlow", glow, around: 258, 478) }
            switch frame.gift {
            case .closed: part("RigGiftClosed")
            case .open: part("RigGiftOpen")
            case .none: EmptyView()
            }
            if let lid = frame.lid { moved("RigGiftLid", lid, around: 258, 460) }
            if !frame.pawsBehind { paws }
        }
        .rotationEffect(.degrees(frame.hands.rot), anchor: at(258, 525))
        .offset(y: frame.hands.dy * s)
    }

    @ViewBuilder private var prop: some View {
        switch frame.prop {
        case .none:
            EmptyView()
        case .badge:
            moved("RigBadge", frame.propMove, around: 325, 330)
        case .coin:
            part("RigCoin")
                .rotation3DEffect(.degrees(frame.propSpin), axis: (x: 0, y: 1, z: 0), anchor: at(325, 350), perspective: 0.3)
                .offset(x: frame.propMove.dx * s, y: frame.propMove.dy * s)
                .opacity(frame.propMove.opacity)
        }
    }

    /// The sunglasses resting on top of his head. The picture also holds the eyelashes that sat
    /// beside the lenses, so only the lenses and the bridge are let through.
    private func sunglasses(_ m: RigFrame.Move) -> some View {
        part("RigGlasses")
            .mask {
                ZStack {
                    Circle().frame(width: 116 * s, height: 116 * s).position(x: 200.5 * s, y: 321 * s)
                    Circle().frame(width: 116 * s, height: 116 * s).position(x: 318.5 * s, y: 333.5 * s)
                    Rectangle().frame(width: 45 * s, height: 50 * s).position(x: 262.5 * s, y: 325 * s)
                }
                .frame(width: w, height: h)
            }
            .scaleEffect(0.9, anchor: at(260, 327))
            .offset(x: m.dx * s, y: (m.dy - 108) * s)
    }
}
