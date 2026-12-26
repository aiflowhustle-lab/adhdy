import SwiftUI

// What happens when the Quest Wheel stops (owner, 2026-12-23: "change the animation after the spin
// ends"). Before, Mei came back with "Yay!" and another screen slid up. Now it is one move: the
// winning slice lights up and lifts off the wheel, Mei leaps up from below and snatches it, the quest
// screen opens out of the gap, Mei lands with the slice, tosses it, and it turns over in the air into
// the quest card. Then Mei hops down and peeks up under the buttons. About three seconds, as long as
// the old way took. Every piece is a pure function of the time, on the 402 x 874 stage of
// `QuestDone.swift`. A tap skips to the card. Reduce Motion and VoiceOver never play it.

/// The winning slice and where the wheel is on the screen as it stops.
struct SliceStart {
    var chore: Chore
    /// The whole wheel's drawing (380 units wide), in screen points.
    var wheel: CGRect
}

/// One instant of it. Points are on the stage; `t` is seconds since the wheel stopped.
struct SliceFX {
    static let rise = 0.44              // Mei leaps
    static let grab = 0.84
    static let fall = 0.92
    static let land = 1.26
    static let saved = 1.50             // the wheel has saved the quest by now
    static let toss = 1.58
    static let card = 2.14              // the card is in its place
    static let sink = 2.50              // Mei hops down
    static let ready = 2.66             // the buttons can be tapped
    static let length = 3.20
    static let haptics = [0.12, grab, land, toss, card]

    static let floor = 650.0            // where Mei stands, as in All quests done
    static let bite = 56.0              // the slice's inner edge: outside the wheel's middle

    var t: Double
    var skipAt: Double?
    /// The wheel's centre, and how big one unit of the slices is.
    var centre: CGPoint
    var unit: Double

    /// 0 to 1 after a tap: everything goes to its end while the scene fades.
    var skipped: Double { skipAt.map { Ease.outCubic(Ease.seg(t, $0, $0 + 0.26)) } ?? 0 }
    var over: Bool { t >= (skipAt.map { max(Self.saved, $0 + 0.5) } ?? Self.length) }
    var canTap: Bool { t >= (skipAt.map { max(Self.saved, $0 + 0.2) } ?? Self.ready) }
    var sceneAlpha: Double { 1 - skipped }
    private func ends(_ x: Double) -> Double { max(x, skipped) }

    private static func damped(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        t < at ? 0 : exp(-decay * (t - at)) * sin(2 * .pi * hz * (t - at))
    }

    // MARK: The screen around it

    /// The rest of the page steps back while the slice shines.
    var dim: Double { 0.34 * Ease.outCubic(Ease.seg(t, 0.02, 0.30)) }
    /// The quest screen's sky, opening out of the gap.
    var worldRadius: Double { max(980 * Ease.inOutCubic(Ease.seg(t, Self.grab - 0.02, Self.land + 0.02)), 980 * skipped) }
    var worldFull: Bool { worldRadius >= 979 }
    var topRow: Double { ends(Ease.seg(t, 1.24, 1.52)) }
    func title() -> (alpha: Double, y: Double, scale: Double) {
        let p = Ease.seg(t, Self.card - 0.10, Self.card + 0.28)
        return (ends(Ease.seg(p, 0, 0.5)), 16 * (1 - ends(Ease.outBack(p))), 0.94 + 0.06 * ends(Ease.outCubic(p)))
    }
    func button(_ n: Int) -> (alpha: Double, y: Double) {
        let from = Self.sink + 0.10 + 0.08 * Double(n), p = Ease.seg(t, from, from + 0.34)
        return (ends(Ease.seg(p, 0, 0.6)), 26 * (1 - ends(Ease.outBack(p, 1.3))))
    }
    /// 160 is out of sight, 0 is up (`catPeek`). Never past it: the picture ends at the screen's edge.
    var peekSink: Double { 160 * (1 - ends(Ease.outCubic(Ease.seg(t, 2.85, 3.20)))) }

    // MARK: The slice

    private var lift: Double { 11 * Ease.outBack(Ease.seg(t, 0.02, 0.34), 2.2) }
    /// The middle of the slice's inner edge, where Mei's paw takes it.
    private var waiting: CGPoint { CGPoint(x: centre.x, y: centre.y - (Self.bite + lift) * unit) }

    /// Where the paw holds it, how big and how it leans. The turn is a turn over (0 to 360).
    func slice(_ mei: MeiAQ) -> (hold: CGPoint, scale: Double, rot: Double, turn: Double) {
        let swell = unit * (1 + 0.10 * Ease.outBack(Ease.seg(t, 0.02, 0.34), 2.2))
        guard t >= Self.grab else {
            // Trembling a little by the time Mei comes for it.
            return (waiting, swell, 2.6 * sin(t * 2 * .pi * 5) * Ease.seg(t, 0.40, 0.80), 0)
        }
        let held = swell + (0.92 - swell) * Ease.inOutSine(Ease.seg(t, Self.grab, Self.land))
        let lean = 13 * Self.damped(t, Self.grab, hz: 2.6, decay: 5) - 15 * Self.damped(t, Self.land, hz: 2.6, decay: 6)
            - mei.armTurn * 0.6 * Ease.seg(t, Self.land, Self.land + 0.1)
            - 15 * Ease.inOutSine(Ease.seg(t, Self.grab, Self.land))          // off Mei's face
        return (mei.grip, held, lean, 0)
    }

    /// The toss, 0 to 1.
    private var fly: Double { Ease.seg(t, Self.toss, Self.card) }
    var turn: Double { 360 * Ease.outCubic(fly) }
    var tossed: Bool { t >= Self.toss }
    /// The card takes over while it is edge-on.
    var isCard: Bool { turn >= 270 || skipped > 0 }

    /// The middle of what flies, from the paw to the card's place.
    func flight(from a: CGPoint, to b: CGPoint) -> CGPoint {
        let x = Ease.inOutSine(fly), y = Ease.outBack(fly, 1.35)
        return CGPoint(x: a.x + (b.x - a.x) * x, y: a.y + (b.y - a.y) * y)
    }
    func cardLook() -> (x: Double, y: Double, rot: Double, alpha: Double) {
        guard isCard else { return (1, 1, 0, 0) }
        if skipped > 0, t < Self.card { return (0.94 + 0.06 * skipped, 0.94 + 0.06 * skipped, 0, skipped) }
        let p = Ease.seg(turn, 270, 360), grow = 0.52 + 0.48 * Ease.outCubic(p)
        let hit = 0.075 * Self.damped(t, Self.card, hz: 3, decay: 8)
        return (cos((turn - 360) * .pi / 180) * grow * (1 + hit), grow * (1 - hit), -7 * (1 - p), 1)
    }

    // MARK: Mei

    func mei() -> MeiAQ? {
        guard t >= Self.rise, t < Self.sink + 0.36 else { return nil }
        var m = MeiAQ()
        m.arm = "Up"
        m.armTurn = -4
        // Where the feet have to be for the paw to be on the slice.
        m.feet = .zero
        let g = m.grip, from = CGPoint(x: waiting.x - g.x, y: waiting.y - g.y), stand = 226.0
        var y = Self.floor, x = stand, stretch = 0.0
        switch t {
        case ..<Self.grab:
            let p = Ease.seg(t, Self.rise, Self.grab)
            x = from.x; y = from.y + (1090 - from.y) * (1 - p) * (1 - p)
            stretch = 1 - p
            m.armTurn = -4 + 26 * (1 - p) * (1 - p)
        case ..<Self.fall:
            x = from.x; y = from.y - 6 * sin(.pi * Ease.seg(t, Self.grab, Self.fall))
        case ..<Self.land:
            let p = Ease.seg(t, Self.fall, Self.land)
            x = from.x + (stand - from.x) * Ease.inOutSine(p)
            y = from.y + (Self.floor - from.y) * p * p
            stretch = 0.7 * p
        default: break
        }
        var squash = 1.5 * Self.damped(t, Self.land, hz: 2.6, decay: 7)

        // The wind-up and the throw.
        let crouch = Ease.inOutSine(Ease.seg(t, 1.42, Self.toss - 0.03)) * (1 - Ease.seg(t, Self.toss - 0.03, Self.toss + 0.05))
        squash += 1.5 * crouch
        m.armTurn += 24 * crouch - 12 * Self.damped(t, Self.toss, hz: 1.9, decay: 5)
        squash -= 0.8 * Self.damped(t, Self.toss, hz: 2.4, decay: 7)

        // A small hop when the card lands, then down and away.
        let hop = Ease.seg(t, Self.card + 0.02, Self.card + 0.26)
        y -= 20 * sin(.pi * hop)
        squash += 0.9 * Self.damped(t, Self.card + 0.26, hz: 2.8, decay: 8)
        if t > Self.sink {
            let p = Ease.seg(t, Self.sink, Self.sink + 0.34)
            y += -64 * p + 470 * p * p
            stretch = 0.5 * p
        }

        m.feet = CGPoint(x: x, y: Self.floor)
        m.lift = Self.floor - y
        m.sy = (1 + 0.07 * stretch) * (1 - 0.075 * squash)
        m.sx = (1 - 0.035 * stretch) * (1 + 0.05 * squash)
        m.tilt = t < Self.land ? -5 * Ease.seg(t, Self.grab, Self.fall + 0.1) * (1 - Ease.seg(t, Self.land - 0.1, Self.land)) : 0

        // Ears and tail are late: down while going up, up while falling.
        let up = Ease.seg(t, Self.rise, Self.rise + 0.1) * (1 - Ease.seg(t, Self.grab - 0.12, Self.grab))
        let down = Ease.seg(t, Self.fall, Self.fall + 0.14) * (1 - Ease.seg(t, Self.land, Self.land + 0.08))
        m.ears = -9 * up + 9 * down + 8 * Self.damped(t, Self.land, hz: 3.1, decay: 5) + 6 * Self.damped(t, Self.card, hz: 3.1, decay: 5)
        m.tail = -11 * up + 12 * down - 10 * Self.damped(t, Self.land, hz: 1.9, decay: 3.6)
            + (t > Self.card ? 9 * sin((t - Self.card) * 2 * .pi / 0.42) : 0)
        m.sunTurn = 6 * up - 7 * down + 5 * Self.damped(t, Self.land, hz: 2.2, decay: 5)

        switch t {
        case ..<Self.grab: m.eyes = "Wide"; m.mouth = "O"
        case ..<(Self.land - 0.02): m.eyes = "Happy"; m.mouth = "Open"
        case ..<(Self.land + 0.10): m.eyes = "Squint"; m.mouth = "W"
        case ..<Self.toss: m.eyes = "Sparkle"; m.mouth = "W"
        case ..<Self.card: m.eyes = "Wide"; m.mouth = "O"
        case ..<(Self.card + 0.30): m.eyes = "Happy"; m.mouth = "Open"
        default: m.eyes = "Wink"; m.mouth = "Open"
        }
        let near = max(0, 1 - m.lift / 260)
        m.shadowScale = 0.5 + 0.5 * near
        m.shadowAlpha = t < Self.fall || t > Self.sink + 0.1 ? 0 : near
        return m
    }
}

// MARK: - The slice as a thing of its own

/// The winning slice cut off the wheel: the same drawing, without the part under the wheel's middle.
/// One unit is one point; its paw end is at the bottom centre. The back has a paw.
struct SliceTicket: View {
    static let size = CGSize(width: 120, height: 118)
    let chore: Chore
    var back = false

    static let shape: Path = {
        // Same edges as the wheel's own slices: 36 degrees, 150 out, minus the middle.
        var p = Path()
        let c = CGPoint(x: 60, y: 118 + SliceFX.bite)
        p.addArc(center: c, radius: 150, startAngle: .degrees(-108), endAngle: .degrees(-72), clockwise: false)
        p.addArc(center: c, radius: SliceFX.bite, startAngle: .degrees(-72), endAngle: .degrees(-108), clockwise: true)
        p.closeSubpath()
        return p
    }()

    var body: some View {
        Canvas { g, _ in
            if back {
                g.fill(Self.shape, with: .linearGradient(Gradient(colors: [Theme.peri, Theme.action]),
                                                         startPoint: CGPoint(x: 60, y: 24), endPoint: CGPoint(x: 60, y: 118)))
                g.fill(SoftPaw().path(in: CGRect(x: 41, y: 42, width: 38, height: 38)), with: .color(.white))
            } else {
                var w = g
                w.clip(to: Self.shape)
                w.translateBy(x: 60 - 170, y: 118 + SliceFX.bite - 170)
                WheelSlices.draw(chore, in: w)
            }
            g.stroke(Self.shape, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineJoin: .round))
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

// MARK: - The scene

/// Everything of it that is above the quest screen, on its 402 x 874 stage.
struct SliceCatchScene: View {
    var fx: SliceFX
    var chore: Chore
    /// The card's middle on the stage.
    var card: CGPoint

    var body: some View {
        let mei = fx.mei(), resting = mei ?? MeiAQ()
        let s = fx.slice(resting)
        let fur = GojCoat.current.suffix, face = GojCoat.current.lightFace ? "Light" : ""
        ZStack(alignment: .topLeading) {
            gap
            if let mei {
                MeiAQView(coat: GojCoat.current, m: mei).figure(back: true, fur: fur, face: face)
                    .background { MeiAQView(coat: GojCoat.current, m: mei).floorShadow(fur) }
            }
            if !fx.tossed { ticket(s) } else if !fx.isCard { flying(s) }
            if let mei {
                MeiAQView(coat: GojCoat.current, m: mei).figure(back: false, fur: fur, face: face)
            }
            Canvas { g, _ in sparks(g) }
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .opacity(fx.sceneAlpha)
    }

    /// The empty place it leaves in the wheel, seen from the moment it lifts until the sky has covered the wheel.
    @ViewBuilder private var gap: some View {
        if !fx.worldFull {
            SliceTicket.shape.fill(WheelColors.badgeInner)
                .frame(width: SliceTicket.size.width, height: SliceTicket.size.height)
                .scaleEffect(fx.unit, anchor: .bottom)
                .position(x: fx.centre.x, y: fx.centre.y - SliceFX.bite * fx.unit - SliceTicket.size.height / 2)
                .opacity(Ease.seg(fx.t, 0.02, 0.12) * (1 - Ease.seg(fx.t, SliceFX.grab + 0.02, SliceFX.grab + 0.16)))
        }
    }

    private func ticket(_ s: (hold: CGPoint, scale: Double, rot: Double, turn: Double)) -> some View {
        SliceTicket(chore: chore)
            .shadow(color: .white.opacity(0.9 * Ease.seg(fx.t, 0.02, 0.2) * (1 - Ease.seg(fx.t, SliceFX.grab, SliceFX.land))), radius: 14)
            .shadow(color: Color(hex: 0x1E2F80).opacity(0.28 * Ease.seg(fx.t, 0.02, 0.3)), radius: 7, y: 6)
            .scaleEffect(s.scale, anchor: .bottom)
            .rotationEffect(.degrees(s.rot), anchor: .bottom)
            .position(x: s.hold.x, y: s.hold.y - SliceTicket.size.height / 2)
    }

    /// Turning over in the air: its front, its back with the paw, then edge-on, where the card takes over.
    private func flying(_ s: (hold: CGPoint, scale: Double, rot: Double, turn: Double)) -> some View {
        let from = CGPoint(x: s.hold.x, y: s.hold.y - 47 * s.scale), at = fx.flight(from: from, to: card)
        let back = fx.turn > 90
        return SliceTicket(chore: chore, back: back)
            .shadow(color: Color(hex: 0x1E2F80).opacity(0.24), radius: 7, y: 6)
            .scaleEffect(x: abs(cos(fx.turn * .pi / 180)) * s.scale, y: s.scale, anchor: UnitPoint(x: 0.5, y: 71 / 118))
            .rotationEffect(.degrees(s.rot * (1 - fx.turn / 270)))
            .position(x: at.x, y: at.y - 12)
    }

    /// Sparks where the slice comes loose and where the card lands, and dust under Mei's feet.
    private func sparks(_ g: GraphicsContext) {
        let shine = SVGPath.path(sparklePath)
        func star(_ c: CGPoint, _ size: Double, _ colour: Color, _ turn: Double) {
            var s = g
            s.translateBy(x: c.x, y: c.y)
            s.rotate(by: .degrees(turn))
            s.scaleBy(x: size / 24, y: size / 24)
            s.translateBy(x: -12, y: -12)
            s.fill(shine, with: .color(colour))
        }
        func burst(_ at: Double, _ c: CGPoint, wide: Double, high: Double, n: Int, size: Double) {
            let p = Ease.seg(fx.t, at, at + 0.55)
            guard p > 0, p < 1 else { return }
            for i in 0..<n {
                let a = Double(i) / Double(n) * 2 * .pi + 0.35, d = 0.45 + 0.55 * Ease.outCubic(p), far = i % 2 == 0 ? 1.0 : 0.8
                let q = CGPoint(x: c.x + cos(a) * wide * d * far, y: c.y + sin(a) * high * d * far)
                star(q, size * (i % 3 == 0 ? 1.3 : 0.9) * sin(.pi * min(1, p * 1.15 + 0.12)), i % 2 == 0 ? .white : Color(hex: 0xC9D6FF), 50 * p)
            }
        }
        let middle = CGPoint(x: fx.centre.x, y: fx.centre.y - 114 * fx.unit)
        burst(0.10, middle, wide: 92, high: 84, n: 9, size: 17)
        burst(SliceFX.grab, middle, wide: 84, high: 76, n: 8, size: 15)
        burst(SliceFX.card, card, wide: 196, high: 84, n: 12, size: 19)

        let p = Ease.seg(fx.t, SliceFX.land, SliceFX.land + 0.45)
        if p > 0, p < 1 {
            for side in [-1.0, 1.0] {
                for j in 0..<3 {
                    let d = 34 + (30 + 12 * Double(j)) * Ease.outCubic(p), r = (6 - 1.3 * Double(j)) * (1 - p)
                    let c = CGPoint(x: 226 + side * d, y: SliceFX.floor - 4 - 12 * Double(j % 2 + 1) * sin(.pi * p) * 0.7)
                    g.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.9)))
                }
            }
        }
    }
}

/// Mei's pictures for it, drawn unseen behind the wheel while it turns, so the leap waits for nothing.
struct SliceCatchWarmUp: View {
    var body: some View {
        let coat = GojCoat.current, fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        let names = ["Shadow", "Tail", "BodyNoArm", "EarL", "EarR", "Arm", "ArmLUp"].map { "HomeRig" + $0 + fur }
            + ["EyesWide", "EyesHappy", "EyesSquint", "EyesSparkle", "EyesWink", "MouthO", "MouthOpen", "MouthW"].map { "HomeRig" + $0 + face }
        ZStack { ForEach(names, id: \.self) { Image(decorative: $0).resizable().scaledToFit() } }
            .frame(width: 36, height: 38)
            .opacity(0.02)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
