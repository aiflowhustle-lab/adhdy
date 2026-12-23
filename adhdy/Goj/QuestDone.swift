import SwiftUI

/// "Quest done" and "All quests done" (owner, 2026-12-18, from the videos and beat-by-beat specs made in
/// Claude Duet, `design/quest-done/`). Both play on the quest screen (`ChoreActionView`).
///
/// Quest done, every "I did it!": the tick fills, the card turns over into a blue paw stamp, the stamp
/// flies to the "Today's quests" pill and the next paw turns gold. With all three already gold (or a
/// habit from your list, which never counts as one of the three) the stamp pops softly in place.
///
/// All quests done, once a day, when the third paw lands: the screen steps aside, the three gold paws
/// float down, Mei hops in and catches them as one badge, "Three quests. Nice work.", then it all fades
/// back by itself. A tap ends it sooner.
///
/// Every piece is a pure function of time. Times in seconds and positions in points on the specs'
/// 402 x 874 stage, scaled to the screen; the card, the pill and its paws are the screen's own and are
/// measured where they are. Rotations in the specs are counter-clockwise, so they are negated here.

// MARK: - Quest done

struct QuestFX {
    var t: Double
    var fun: Bool                       // the soft pop in place, no paw to land on

    static let land = 0.76
    var length: Double { fun ? 0.80 : 1.00 }
    var haptics: [Double] { fun ? [0.10, 0.58] : [0.10, 0.76] }

    // The tick.
    var tickFill: Double { QE.outCubic(QE.seg(t, 0, 0.12)) }
    var tickCheck: Double { QE.inOutCubic(QE.seg(t, 0.06, 0.20)) }
    var tickPop: Double { 1 + 0.16 * sin(.pi * QE.seg(t, 0, 0.24)) }

    // The card shrinks, rises and turns edge-on; it is gone from 0.32.
    var cardShown: Bool { t < 0.32 }
    var cardScale: Double { 1 - 0.58 * QE.inCubic(QE.seg(t, 0.14, 0.32)) }
    var cardFlip: Double { cos(.pi / 2 * QE.inCubic(QE.seg(t, 0.18, 0.32))) }
    var rise: Double { -14 * QE.inOutSine(QE.seg(t, 0.14, 0.46)) }

    // The stamp.
    var stampShown: Bool { t >= 0.32 && t < (fun ? 0.80 : Self.land) }
    var stampFlip: Double { sin(.pi / 2 * QE.outCubic(QE.seg(t, 0.32, 0.46))) }
    /// Progress along the flight.
    var fly: Double { QE.inOutCubic(QE.seg(t, 0.46, 0.76)) }

    /// Where the stamp is, its size (stage points), turn (ccw) and stretch, its opacity.
    func stamp(from: CGPoint, to: CGPoint, k: Double, pawSize: Double) -> (p: CGPoint, size: Double, rot: Double, sx: Double, sy: Double, alpha: Double) {
        let swell = 1 + 0.06 * sin(.pi * QE.seg(t, 0.32, 0.46))
        let start = CGPoint(x: from.x, y: from.y + rise * k)
        if fun {
            var size = 72 * k * swell, rot = -10.0, alpha = 1.0, y = start.y
            if t >= 0.46 {
                let a = QE.outCubic(QE.seg(t, 0.46, 0.58))
                size = 72 * k * (1 + 0.12 * a)
                rot = -10 + 6 * a
            }
            if t >= 0.58 {
                let b = QE.inOutCubic(QE.seg(t, 0.58, 0.76))
                size = 72 * k * (1.12 + (0.69 - 1.12) * b)
                alpha = 1 - b
                y = start.y - 10 * k * b
            }
            return (CGPoint(x: start.x, y: y), size, rot, 1, 1, alpha)
        }
        guard t >= 0.46 else { return (start, 72 * k * swell, -10, 1, 1, 1) }
        let u = fly
        let c = CGPoint(x: start.x + 125 * k, y: start.y - 65.9 * k)
        let a = (1 - u) * (1 - u), b = 2 * (1 - u) * u, d = u * u
        let p = CGPoint(x: a * start.x + b * c.x + d * to.x, y: a * start.y + b * c.y + d * to.y)
        let stretch = sin(.pi * QE.seg(t, 0.46, 0.76))
        return (p, 72 * k + (pawSize - 72 * k) * u, -10 * (1 - u), 1 - 0.06 * stretch, 1 + 0.08 * stretch, 1)
    }

    // The paw it lands on, and the pill.
    var landed: Bool { !fun && t >= Self.land }
    var pawSquash: (sx: Double, sy: Double) {
        guard landed else { return (1, 1) }
        let d = t - Self.land, w = 0.30 * exp(-9 * d) * cos(2 * .pi * 3.2 * d)
        return (1 + w, 1 - w)
    }
    var pawHop: Double {
        let d = t - 0.79
        guard !fun, d > 0 else { return 0 }
        return -4.5 * exp(-7 * d) * sin(2 * .pi * 2.6 * d)
    }
    var pillBump: Double {
        guard landed else { return 1 }
        let d = t - Self.land
        return 1 + 0.035 * exp(-9 * d) * sin(2 * .pi * 3.0 * d)
    }
}

// MARK: - All quests done

struct AllDoneFX {
    /// Time since it started (Quest done's 1.00 s).
    var t: Double
    /// When a tap asked to end it: from there everything fades back in 0.25 s.
    var skipAt: Double?

    static let length = 3.15
    static let haptics = [1.06, 1.48]
    var end: Double { skipAt.map { $0 + 0.25 } ?? Self.length }
    var done: Bool { t >= end }

    /// The time the moving pieces are drawn at (held where the tap stopped them).
    var shownT: Double { min(t, skipAt ?? t) }
    /// 0 to 1 over the quick fade a tap starts.
    var skipFade: Double { skipAt.map { QE.seg(t, $0, $0 + 0.25) } ?? 0 }

    private static func chrome(_ t: Double) -> Double {
        t < 2.86 ? 1 - QE.inOutCubic(QE.seg(t, 0, 0.30)) : QE.inOutCubic(QE.seg(t, 2.86, 3.15))
    }
    private static func peek(_ t: Double) -> Double {
        t < 2.80 ? 160 * QE.inCubic(QE.seg(t, 0, 0.32)) : 160 * (1 - QE.outCubic(QE.seg(t, 2.80, 3.15)))
    }
    /// The title, buttons and sparkles.
    var chrome: Double { let c = Self.chrome(shownT); return c + (1 - c) * skipFade }
    /// How far the peeking Mei has sunk (stage points).
    var peek: Double { Self.peek(shownT) * (1 - skipFade) }

    static func t0(_ i: Int) -> Double { 0.08 + 0.07 * Double(i) }

    /// The empty slot left in the pill where paw i was.
    func slot(_ i: Int) -> Double {
        let u = shownT
        var o = 0.42 * QE.inOutCubic(QE.seg(u, Self.t0(i) + 0.06, Self.t0(i) + 0.22))
        if u >= 2.84 { o = 0.42 * (1 - QE.inOutCubic(QE.seg(u, 2.84, 3.15))) }
        return o * (1 - skipFade)
    }
    /// The gold paw in the pill: gone while it floats, back at the end.
    func pillPaw(_ i: Int) -> (scale: Double, alpha: Double) {
        if let s = skipAt, t >= s { return (1, max(shownGone(i) ? 0 : 1, skipFade)) }
        let u = t, back = 2.84 + 0.04 * Double(i)
        if u < Self.t0(i) { return (1, 1) }
        if u < back { return (1, 0) }
        let k = QE.seg(u, back, back + 0.22)
        return (0.6 + 0.4 * QE.outBack(k, 1.8), QE.seg(u, back, back + 0.12))
    }
    private func shownGone(_ i: Int) -> Bool { let u = shownT; return u >= Self.t0(i) && u < 2.84 + 0.04 * Double(i) }

    /// A floating paw on the stage: from its spot in the pill (stage points) to the row, then into the
    /// badge. Size in stage points.
    func paw(_ i: Int, from: CGPoint, size s0: Double) -> (p: CGPoint, size: Double, rot: Double, alpha: Double)? {
        let u = shownT, t0 = Self.t0(i)
        guard u >= t0, u < 1.10 else { return nil }
        let row = CGPoint(x: [155.0, 201, 247][i], y: 372)
        let lifted = CGPoint(x: from.x, y: from.y - 10)
        var p = from, size = s0, rot = 0.0
        if u < t0 + 0.12 {
            let k = QE.outCubic(QE.seg(u, t0, t0 + 0.14))
            p = CGPoint(x: from.x, y: from.y - 10 * k)
            size = s0 + (17.6 - s0) * k
        } else if u < t0 + 0.62 {
            let k0 = QE.seg(u, t0 + 0.12, t0 + 0.62), k = QE.inOutSine(k0)
            p = CGPoint(x: lifted.x + (row.x - lifted.x) * k, y: lifted.y + (row.y - lifted.y) * k)
            p.x += (16 + 10 * Double(i)) * sin(.pi * k0) * [-1.0, -0.4, 0.8][i]
            size = 17.6 + (34 - 17.6) * k
            rot = 7 * sin(.pi * k0) * (i == 1 ? -1 : 1)
        } else if u < 0.80 {
            p = CGPoint(x: row.x, y: row.y + 2 * sin(2 * .pi * 1.1 * (u - t0 - 0.62)))
            size = 34
        } else {
            let k0 = QE.seg(u, 0.80, 1.06), k = QE.inOutCubic(k0)
            p = CGPoint(x: row.x + (201 - row.x) * k, y: row.y - (i == 1 ? 14 : 20) * sin(.pi * k0))
            size = 34 + (26.5 - 34) * k
        }
        let alpha = (1 - QE.seg(u, 1.04, 1.10)) * (1 - skipFade)
        return (p, size, rot, alpha)
    }

    /// The badge: where (stage points), its scale (of 60 pt), turn (ccw), opacity, and whether Mei holds it
    /// (then it is drawn between her body and her arm).
    func badge(_ mei: MeiAQ) -> (p: CGPoint, scale: Double, rot: Double, alpha: Double, held: Bool)? {
        let u = shownT
        guard u >= 1.04 else { return nil }
        let fade = (1 - skipFade)
        let d = u - 1.04, w = 2 * .pi * 2.6
        let pop = 0.62 + 0.38 * (1 - exp(-8 * d) * (cos(w * d) + 8 / w * sin(w * d)))
        if u < 1.22 {
            let y = 372 - 6 * QE.inOutSine(QE.seg(u, 1.06, 1.22))
            return (CGPoint(x: 201, y: y), pop, 0, QE.seg(u, 1.04, 1.08) * fade, false)
        }
        if u < 1.48 {
            let k0 = QE.seg(u, 1.22, 1.48), k = QE.inOutCubic(k0)
            let to = MeiAQ(t: 1.48).grip
            let p = CGPoint(x: 201 + (to.x - 201) * k, y: 366 + (to.y - 366) * k - 34 * sin(.pi * k0))
            return (p, pop + (0.72 - pop) * k, -16 * k, fade, false)
        }
        return (mei.grip, 0.72, -14 + mei.tilt + 0.35 * mei.armTurn, 1, true)   // fades with Mei's group
    }

    /// Mei and the badge leave together.
    var groupFade: Double { QE.inOutCubic(QE.seg(shownT, 2.62, 2.92)) }
    var groupAlpha: Double { (1 - groupFade) * (1 - skipFade) }

    var lineAlpha: Double {
        let u = shownT
        return QE.inOutCubic(QE.seg(u, 1.72, 1.98)) * (1 - QE.inOutCubic(QE.seg(u, 2.62, 2.90))) * (1 - skipFade)
    }
    var lineY: Double { 704 - 10 * QE.outCubic(QE.seg(shownT, 1.72, 2.06)) }
}

/// Mei's pose in All quests done, on the stage.
struct MeiAQ {
    static let s = 0.35                          // points per art pixel
    static let feetIn = CGPoint(x: 209, y: 512)  // in the 510 x 540 art

    var feet = CGPoint(x: -110, y: 650)
    var lift = 0.0
    var sx = 1.0, sy = 1.0
    var tilt = 0.0                               // ccw, about the feet
    var arm = "Hip", armTurn = 0.0               // left arm picture and its turn (ccw)
    var sunTurn = 0.0                            // the arm with the sunglasses
    var eyes = "Open", mouth = "Small"
    var ears = 0.0, tail = 0.0
    var shadowScale = 1.0, shadowAlpha = 1.0

    private static func hop(_ t: Double) -> (x: Double, lift: Double, stretch: Double, arc: Double) {
        switch t {
        case ..<0.30: return (-110, 0, 0, 21.3)
        case ..<0.60:
            let k = QE.seg(t, 0.30, 0.60)
            return (-110 + 178.3 * QE.inOutSine(k), 21.3 * sin(.pi * k), sin(.pi * k), 21.3)
        case ..<0.62: return (68.3, 0, 0, 15.3)
        case ..<0.92:
            let k = QE.seg(t, 0.62, 0.92)
            return (68.3 + 121.7 * QE.inOutCubic(k), 15.3 * sin(.pi * k), sin(.pi * k), 15.3)
        default: return (190, 0, 0, 15.3)
        }
    }
    private static func wiggle(_ t: Double) -> Double {
        guard t > 1.58, t < 2.22 else { return 0 }
        return 4 * sin(2 * .pi * 2.5 * (t - 1.58)) * sin(.pi * QE.seg(t, 1.58, 2.22))
    }
    private static func damped(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let d = t - at
        guard d >= 0 else { return 0 }
        return exp(-decay * d) * sin(2 * .pi * hz * d)
    }

    /// Standing, for a scene that sets the pose itself (`SliceCatch.swift`).
    init() {}

    init(t: Double) {
        let h = Self.hop(t)
        feet = CGPoint(x: h.x, y: 650)
        lift = h.lift
        let w1 = t < 0.62 ? 1.6 * Self.damped(t, 0.60, hz: 2.8, decay: 8) : 0
        let w2 = 1.6 * Self.damped(t, 0.92, hz: 2.8, decay: 8)
        let wc = Self.damped(t, 1.48, hz: 3.0, decay: 8)
        let breath = t > 1.90 ? sin(2 * .pi * 0.62 * (t - 1.90)) * QE.seg(t, 1.90, 2.30) : 0
        sy = (1 + 0.05 * h.stretch) * (1 - 0.07 * w1) * (1 - 0.06 * w2) * (1 - 0.035 * wc) * (1 + 0.01 * breath)
        sx = (1 - 0.025 * h.stretch) * (1 + 0.042 * w1) * (1 + 0.036 * w2) * (1 + 0.021 * wc) * (1 - 0.005 * breath)
        tilt = Self.wiggle(t)

        // The left arm: at the hip, then up to catch, then holding the badge high.
        if t < 1.12 {
            arm = "Hip"; armTurn = 6 * Self.damped(t, 0.92, hz: 2.4, decay: 6)
        } else {
            arm = "Up"
            armTurn = t < 1.44 ? 67.5 + (-6 - 67.5) * QE.inOutCubic(QE.seg(t, 1.12, 1.44)) : -6
            armTurn += -8 * QE.inOutCubic(QE.seg(t, 1.56, 1.86))
            armTurn += 12 * Self.damped(t, 1.48, hz: 3.0, decay: 8)
            if t > 1.58, t < 2.22 {
                armTurn += 3 * sin(2 * .pi * 2.5 * (t - 1.58) + 0.9) * sin(.pi * QE.seg(t, 1.58, 2.22))
            }
        }
        sunTurn = -3 * Self.damped(t, 0.92, hz: 2.2, decay: 6)

        switch t {
        case ..<0.86: eyes = "Open"
        case ..<0.94: eyes = "Closed"
        case ..<1.08: eyes = "Open"
        case ..<1.48: eyes = "Sparkle"
        default: eyes = "Happy"
        }
        switch t {
        case ..<1.08: mouth = "Small"
        case ..<1.48: mouth = "W"
        case ..<2.10: mouth = "Open"
        default: mouth = "W"
        }

        // Ears and tail follow the body late; idle sway once it settles.
        func vy(_ u: Double) -> Double { (Self.hop(u + 0.005).lift - Self.hop(u - 0.005).lift) / 0.01 }
        let idle = t > 1.9 ? QE.seg(t, 1.9, 2.3) : 0
        ears = max(-10, min(10, -0.045 * vy(t - 0.07))) + 0.9 * (Self.wiggle(t) - Self.wiggle(t - 0.09))
            + 1.5 * idle * sin(2 * .pi * 0.5 * (t - 1.9))
        tail = max(-12, min(12, 0.054 * vy(t - 0.12))) + 1.2 * (Self.wiggle(t) - Self.wiggle(t - 0.15))
            + 8 * Self.hop(t).stretch + 3.5 * idle * sin(2 * .pi * 0.5 * (t - 1.9) + 1)

        let up = h.arc > 0 ? h.lift / h.arc : 0
        shadowScale = 1 - 0.25 * up
        shadowAlpha = 1 - 0.4 * up
    }

    /// An art pixel of Mei to a point on the stage, through the squash, the tilt and the hop.
    func stage(_ p: CGPoint) -> CGPoint {
        let dx = (p.x - Self.feetIn.x) * Self.s * sx
        let dy = (p.y - Self.feetIn.y) * Self.s * sy
        let a = tilt * .pi / 180
        let rx = dx * cos(a) + dy * sin(a), ry = -dx * sin(a) + dy * cos(a)
        return CGPoint(x: feet.x + rx, y: feet.y - lift + ry)
    }

    /// Where the raised paw grips the badge (art point (52, 226) of ArmLUp).
    var grip: CGPoint {
        let pivot = CGPoint(x: 160, y: 345), tip = CGPoint(x: 52, y: 226)
        let a = armTurn * .pi / 180
        let vx = tip.x - pivot.x, vy = tip.y - pivot.y
        let rx = vx * cos(a) + vy * sin(a), ry = -vx * sin(a) + vy * cos(a)
        return stage(CGPoint(x: pivot.x + rx, y: pivot.y + ry))
    }
}

/// Mei from Home's parts in the coat, with the badge held between her body and her raised arm.
struct MeiAQView: View {
    var coat: GojCoat
    var m: MeiAQ
    var badge: (p: CGPoint, scale: Double, rot: Double, alpha: Double, held: Bool)?

    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 510, y: y / 540) }
    private func part(_ name: String) -> some View { Image(name).resizable().frame(width: 510, height: 540) }

    var body: some View {
        let fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        ZStack(alignment: .topLeading) {
            floorShadow(fur)
            figure(back: true, fur: fur, face: face)
            if let b = badge, b.held { QuestBadgeView(b: b) }
            figure(back: false, fur: fur, face: face)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
    }

    /// The shadow stays on the floor.
    func floorShadow(_ fur: String) -> some View {
        part("HomeRigShadow" + fur)
            .scaleEffect(x: m.shadowScale * MeiAQ.s, y: m.shadowScale * MeiAQ.s, anchor: at(209, 512))
            .opacity(m.shadowAlpha)
            .position(x: m.feet.x - (209 - 255), y: m.feet.y - (512 - 270))
    }

    func figure(back: Bool, fur: String, face: String) -> some View {
        ZStack {
            if back {
                part("HomeRigTail" + fur).rotationEffect(.degrees(-m.tail), anchor: at(352, 440))
                part("HomeRigEarL" + fur).rotationEffect(.degrees(-m.ears), anchor: at(140, 172))
                part("HomeRigEarR" + fur).rotationEffect(.degrees(-m.ears), anchor: at(300, 176))
                part("HomeRigBodyNoArm" + fur)
                part("HomeRigEyes" + m.eyes + face)
                part("HomeRigMouth" + m.mouth + face)
                part("HomeRigArm" + fur).rotationEffect(.degrees(-m.sunTurn), anchor: at(340, 345))
            } else {
                let pivot = m.arm == "Up" ? at(160, 345) : at(150, 330)
                part("HomeRigArmL" + m.arm + fur).rotationEffect(.degrees(-m.armTurn), anchor: pivot)
            }
        }
        .frame(width: 510, height: 540)
        .scaleEffect(x: m.sx * MeiAQ.s, y: m.sy * MeiAQ.s, anchor: at(209, 512))
        .rotationEffect(.degrees(-m.tilt), anchor: at(209, 512))
        .position(x: m.feet.x - (209 - 255), y: m.feet.y - m.lift - (512 - 270))
    }
}

/// The badge: Duet's picture (a gold paw on a #7B93F5 disc with a white edge), 60 pt, with a soft shadow.
struct QuestBadgeView: View {
    var b: (p: CGPoint, scale: Double, rot: Double, alpha: Double, held: Bool)
    var body: some View {
        Image("QuestBadge").resizable()
            .frame(width: 60, height: 60)
            .shadow(color: Color(hex: 0x2A3A8C).opacity(0.25), radius: 3.3, x: 0, y: 2.7)
            .scaleEffect(b.scale)
            .rotationEffect(.degrees(-b.rot))
            .opacity(b.alpha)
            .position(b.p)
    }
}

// MARK: - The pill on the quest screen

/// "Today's quests" with three paws, on the quest screen's top row. Each paw reports where it is, so
/// the stamp and the floating paws know where to go.
struct QuestPill: View {
    var gold: Int
    var landing: Int?                       // the paw that just turned gold (it squashes and hops)
    var fx: QuestFX?
    var all: AllDoneFX?
    var onPaw: (Int, CGRect) -> Void

    static let paw: CGFloat = 14

    private func paw(_ i: Int) -> some View {
        let isGold = i < gold
        let pp: (scale: Double, alpha: Double) = all?.pillPaw(i) ?? (1, 1)
        let sq: (sx: Double, sy: Double) = i == landing ? (fx?.pawSquash ?? (1, 1)) : (1, 1)
        let hop: Double = i == landing ? (fx?.pawHop ?? 0) : 0
        let empty: Double = isGold ? (all?.slot(i) ?? 0) : 0.42
        return ZStack {
            Image("QuestPawEmpty").resizable().opacity(empty)
            if isGold {
                Image("QuestPawGold").resizable()
                    .scaleEffect(x: sq.sx * pp.scale, y: sq.sy * pp.scale, anchor: .bottom)
                    .offset(y: hop)
                    .opacity(pp.alpha)
            }
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Text("Today's quests")
                .font(Theme.font(14, .heavy, scales: false))
                .foregroundStyle(.white)
                .padding(.trailing, 2)
            ForEach(0..<3, id: \.self) { i in
                paw(i)
                .frame(width: Self.paw, height: Self.paw)
                .background(GeometryReader { g in
                    Color.clear
                        .onAppear { onPaw(i, g.frame(in: .global)) }
                        .onChange(of: g.frame(in: .global)) { _, f in onPaw(i, f) }
                })
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 32)
        .background(Capsule().fill(Color(hex: 0x5571E3)))
        .scaleEffect(fx?.pillBump ?? 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(gold) of 3 quests that give paws done today")
    }
}

// MARK: - Timing helpers

enum QE {
    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func inCubic(_ x: Double) -> Double { x * x * x }
    static func inOutCubic(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func inOutSine(_ x: Double) -> Double { -(cos(.pi * x) - 1) / 2 }
    static func outBack(_ x: Double, _ c: Double = 1.70158) -> Double {
        guard x > 0 else { return 0 }
        return 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
}
