import SwiftUI

// Mei lives in her room (2026-12-26, after six reviews of Home: "between ticks she only stands"). Now and then,
// and as the thank you for the day's first tick, she walks somewhere on the map's legs and does one small
// thing there: looks out of the window, eats from the bowl, pounces on the yarn, looks at the souvenir.
// Everything follows from the seconds since she set off, in the pixels of her own pictures (510 x 540).

private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
private func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
private func soft(_ x: Double) -> Double { let u = clamp(x); return u * u * (3 - 2 * u) }

struct MeiStroll: Equatable {
    enum Kind: CaseIterable { case window, bowl, yarn, souvenir }
    var kind: Kind
    var start = Date()
    /// She is needed at her place (a goal was ticked): from where she runs back, and when that began.
    var hurry: Hurry?
    struct Hurry: Equatable { var from: Double, at: Date }

    /// How far she goes, right is more.
    static func way(_ kind: Kind) -> Double {
        switch kind { case .window: return -330; case .bowl: return 96; case .yarn: return 84; case .souvenir: return 262 }
    }
    static func stay(_ kind: Kind) -> Double {
        switch kind { case .window: return 3.0; case .bowl: return 2.9; case .yarn: return 2.4; case .souvenir: return 2.4 }
    }
    /// Seconds for a walk of that many pixels, slow at both ends.
    static func walk(_ long: Double) -> Double { 0.45 + abs(long) / 230 }
    static let settle = 0.3

    static func seconds(_ kind: Kind) -> Double { 2 * walk(way(kind)) + stay(kind) + settle }
    static func dash(_ from: Double) -> Double { 0.28 + abs(from) / 950 }

    /// One instant of a scene.
    struct Frame: Equatable {
        var x = 0.0, speed = 0.0, phase = 0.0       // px, px a second, turns of the legs
        var heading = 0.0                           // -1 left, 1 right, eased
        var acting: Double?                         // seconds into what she does there
        var over = false
    }

    /// The steps she has taken by then: the speed added up, so a foot on the ground never slides.
    private static func leg(_ t: Double, long: Double, time: Double) -> (x: Double, speed: Double, phase: Double) {
        func speed(_ t: Double) -> Double { let u = clamp(t / time); return abs(long) / time * 6 * u * (1 - u) }
        var phase = 0.0
        let n = 40, h = clamp(t, 0, time) / Double(n)
        for i in 0..<n { let v = speed((Double(i) + 0.5) * h) / 2; phase += v * h / (2 * MeiGait.stride(v)) }
        return (long * soft(t / time), speed(t), phase)
    }

    static func frame(_ kind: Kind, _ u: Double) -> Frame {
        let long = way(kind), t = walk(long), stay = stay(kind), d = long < 0 ? -1.0 : 1.0
        var f = Frame()
        if u < t {
            let l = leg(u, long: long, time: t)
            (f.x, f.speed, f.phase) = l
            f.heading = d * soft(u / 0.25)
        } else if u < t + stay {
            f.x = long
            f.acting = u - t
            // The last moment there she turns round for the way back.
            f.heading = d * mix(1, -1, soft((u - t - stay + 0.35) / 0.35))
        } else if u < 2 * t + stay {
            let l = leg(u - t - stay, long: -long, time: t)
            f.x = long + l.x; f.speed = l.speed; f.phase = l.phase
            f.heading = -d
        } else {
            f.heading = -d * (1 - soft((u - 2 * t - stay) / settle))
            f.over = u >= seconds(kind)
        }
        return f
    }

    static func frame(hurry from: Double, _ u: Double) -> Frame {
        let t = dash(from), d = from > 0 ? -1.0 : 1.0
        guard abs(from) > 1 else { return Frame(over: true) }
        guard u < t else { return Frame(heading: d * (1 - soft((u - t) / 0.18)), over: u >= t + 0.18) }
        let l = leg(u, long: -from, time: t)
        return Frame(x: from + l.x, speed: l.speed, phase: l.phase, heading: d)
    }

    func frame(at now: Date) -> Frame {
        if let hurry { return Self.frame(hurry: hurry.from, now.timeIntervalSince(hurry.at)) }
        return Self.frame(kind, now.timeIntervalSince(start))
    }
    var ends: Date { hurry.map { $0.at.addingTimeInterval(Self.dash($0.from) + 0.18) } ?? start.addingTimeInterval(Self.seconds(kind)) }
}

/// Draws her walk over Home's scene, in the place of `GojPet`, which stands still and unseen meanwhile.
struct MeiStrollView: View {
    var stroll: MeiStroll
    var wear: [String]
    /// What lies on the floor (a rug, a cloud) stays where it is.
    var floor: [String]
    /// The yarn moves with her play, so it is drawn here.
    var yarn: String?
    var size: CGSize                    // Mei's frame on Home
    var middle: CGPoint                 // its centre in this view
    @State private var petted: Date?

    var body: some View {
        TimelineView(Beat(fps: 60)) { line in
            let f = stroll.frame(at: line.date)
            Canvas { g, _ in draw(g, f, line.date) }
                .overlay {
                    Color.clear.frame(width: size.width * 0.8, height: size.height)
                        .contentShape(Rectangle())
                        .onTapGesture { Haptics.purr(); petted = Date() }
                        .position(x: middle.x + (f.x - 46) * k, y: middle.y)
                }
        }
        .accessibilityHidden(true)
    }

    private var k: Double { min(size.width / 510, size.height / 540) }

    private func draw(_ g: GraphicsContext, _ f: MeiStroll.Frame, _ now: Date) {
        let left = middle.x - 255 * k, top = middle.y - 270 * k, t = now.timeIntervalSinceReferenceDate
        func still(_ name: String, dx: Double = 0, turn: Double = 0, at: CGPoint = .zero) {
            var c = g
            c.translateBy(x: left + dx * k, y: top)
            c.scaleBy(x: k, y: k)
            c.translateBy(x: at.x, y: at.y); c.rotate(by: .degrees(turn)); c.translateBy(x: -at.x, y: -at.y)
            c.draw(Image(name), in: CGRect(x: 0, y: 0, width: 510, height: 540))
        }
        for name in floor { still(name) }

        var m = GardenShow.Pose(), r = MeiRunPose()
        let v = f.speed / 2, amp = min(1, f.speed / 150)
        m.size = k
        m.x = left + (209 + f.x) * k
        m.shadowY = top + 512 * k
        r.legs = f.speed > 4
        r.turn = 58 * f.heading
        r.side = f.heading > 0 ? 1 - 2 * soft(f.heading * 1.4) : 1
        func foot(_ shift: Double) -> (CGPoint, Double) {
            let s = MeiGait.foot(f.phase + shift, v)
            return (CGPoint(x: 2 * s.along * amp * (f.heading < 0 ? -1 : 1), y: -2 * s.lift * amp), s.tip * amp)
        }
        (r.left, r.tipL) = foot(0); (r.right, r.tipR) = foot(0.5)
        let swing = sin(2 * .pi * f.phase) * amp
        r.armL = 24 * swing; r.armR = 12 * swing
        var up = r.legs ? (2 * MeiGait.rise(f.phase, v) + 7) * amp : 0
        m.tail = 5 * sin(t * 2 * .pi / 1.6)
        m.rot = -4 * amp * f.heading
        // A small dip as she sets off and stops hides the change from painted feet to legs.
        m.sy = 1 - 0.035 * amp * (1 - amp) * 4; m.sx = 1 + 0.02 * amp * (1 - amp) * 4

        var roll = 0.0, crumbs = 0.0
        if let s = f.acting {
            let stay = MeiStroll.stay(stroll.kind), on = soft(s / 0.35) * (1 - soft((s - stay + 0.4) / 0.35))
            switch stroll.kind {
            case .window:
                r.up = on
                r.turn = mix(58 * f.heading, -38 * (f.heading < 0 ? 1 : -1), on)
                m.eyes = s > 1.1 && s < 1.22 || s > 2.3 && s < 2.42 ? "Closed" : s > 1.5 && s < 2.3 ? "Sparkle" : "Open"
                m.earL = 10 * sin(s * 30) * exp(-pow((s - 0.8) / 0.16, 2))
                m.rot = 1.6 * sin(s * 2.2) * on
            case .bowl:
                let bite = s > 0.45 && s < 2.1
                m.rot = -(9 + (bite ? 2.5 * sin(s * 2 * .pi * 2.6) : 0)) * on
                r.up = -1.5 * on
                m.eyes = bite ? "Down" : s >= 2.1 ? "Happy" : "Wide"
                m.mouth = bite ? (sin(s * 2 * .pi * 2.6) > 0 ? "O" : "W") : s >= 2.1 ? "Open" : "O"
                m.blush = 0.7 * soft((s - 1.6) / 0.5) * on
                crumbs = bite ? s : 0
            case .yarn:
                // A wiggle, one pounce, and the ball rolls off and comes back.
                let leap = clamp((s - 0.85) / 0.42)
                m.rot = s < 0.85 ? 4 * sin(s * 2 * .pi * 3.2) * on : -7 * sin(.pi * leap)
                m.sy *= s < 0.85 ? 1 - 0.07 * on : 1
                up = 46 * sin(.pi * leap)
                m.x += 26 * sin(.pi * clamp((s - 0.85) / 0.9)) * k
                m.eyes = s < 1.0 ? "Wide" : "Happy"; m.mouth = s < 1.0 ? "W" : "Open"
                let away = clamp((s - 1.1) / 1.2)
                roll = 74 * sin(.pi * away) * exp(-0.6 * away)
            case .souvenir:
                m.rot = -7 * on
                r.up = -0.8 * on
                m.eyes = s < 1.0 ? "Down" : s < 1.9 ? "Sparkle" : "Happy"
                m.mouth = s < 1.0 ? "Small" : "W"
                m.blush = 0.5 * on
            }
        }
        if let petted {
            let p = now.timeIntervalSince(petted)
            if p < 1.1 { up += 44 * sin(.pi * clamp(p / 0.4)); m.eyes = "Happy"; m.blush = 0.9 * (1 - soft((p - 0.6) / 0.5)) }
        }
        m.y = m.shadowY - up * k
        if let yarn { still(yarn, dx: 0.14 * 510 + roll, turn: roll * 2.4, at: CGPoint(x: 463, y: 446)) }

        // The same soft shadow behind her as Home's Mei has.
        g.drawLayer { l in
            l.addFilter(.shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8))
            MeiRunner.draw(l, m, r, coat: GojCoat.current, wear: wear, cool: 0)
        }
        // Crumbs hop out of the bowl while she eats.
        if crumbs > 0 {
            for i in 0..<4 {
                let p = (crumbs * 1.9 + Double(i) * 0.27).truncatingRemainder(dividingBy: 1)
                let x = left + (452 + Double(i * 17) + (Double(i) - 1.5) * 22 * p) * k, y = top + (420 - 58 * sin(.pi * p)) * k
                g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 3, height: 3)), with: .color(Color(hex: 0xFFB088).opacity(sin(.pi * p))))
            }
        }
    }
}

// MARK: - The night

/// Asleep under a blanket, a pillow behind her head, in place of sleeping on her feet with the sunglasses
/// in her paw (2026-12-26). The pillow and the blanket are the mood's own two, bigger, drawn in code.
struct MeiInBed: View {
    var moving: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.stageCovered) private var covered

    var body: some View {
        GeometryReader { g in
            let k = min(g.size.width / 510, g.size.height / 540)
            ZStack(alignment: .topLeading) {
                Canvas { c, _ in c.translateBy(x: Self.room, y: 0); c.scaleBy(x: k, y: k); Self.pillow(c) }.padding(.horizontal, -Self.room)
                GojHomeRig(eyes: .closed, act: .sleep, moving: moving, noArms: true, noTail: true, breathes: true, shadow: false)
                    .offset(y: 92 * k)
                    .mask(alignment: .topLeading) { Rectangle().frame(width: 510 * k, height: 470 * k) }
                TimelineView(Beat(fps: 15, paused: !moving || reduceMotion || covered)) { line in
                    let t = line.date.timeIntervalSinceReferenceDate
                    Canvas { c, _ in
                        c.translateBy(x: Self.room, y: 0)
                        c.scaleBy(x: k, y: k)
                        Self.blanket(c, rise: reduceMotion ? 0 : 5 * sin(t / 3.6 * 2 * .pi))
                    }
                    .padding(.horizontal, -Self.room)
                }
            }
        }
    }

    private static let ink = Color(hex: 0x111111)
    /// The bed is wider than her own picture.
    private static let room: CGFloat = 20

    private static func pillow(_ g: GraphicsContext) {
        g.fill(Path(ellipseIn: CGRect(x: -6, y: 498, width: 440, height: 34)), with: .color(.white.opacity(0.2)))
        var p = Path()
        p.move(to: CGPoint(x: 6, y: 236))
        p.addQuadCurve(to: CGPoint(x: 416, y: 236), control: CGPoint(x: 211, y: 206))
        p.addQuadCurve(to: CGPoint(x: 420, y: 430), control: CGPoint(x: 446, y: 330))
        p.addLine(to: CGPoint(x: 2, y: 430))
        p.addQuadCurve(to: CGPoint(x: 6, y: 236), control: CGPoint(x: -24, y: 330))
        p.closeSubpath()
        g.fill(p, with: .color(Color(hex: 0xC4DBFF)))
        g.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
    }

    private static func blanket(_ g: GraphicsContext, rise: Double) {
        let top = 372 - rise
        var p = Path()
        p.move(to: CGPoint(x: -8, y: top + 34))
        p.addQuadCurve(to: CGPoint(x: 209, y: top), control: CGPoint(x: 70, y: top))
        p.addQuadCurve(to: CGPoint(x: 426, y: top + 34), control: CGPoint(x: 350, y: top))
        p.addQuadCurve(to: CGPoint(x: 440, y: 516), control: CGPoint(x: 452, y: 470))
        p.addQuadCurve(to: CGPoint(x: -22, y: 516), control: CGPoint(x: 209, y: 532))
        p.addQuadCurve(to: CGPoint(x: -8, y: top + 34), control: CGPoint(x: -34, y: 470))
        p.closeSubpath()
        g.fill(p, with: .color(Color(hex: 0xFFE9A6)))
        var inside = g
        inside.clip(to: p)
        // The turned-over edge, soft dots, one heart.
        var edge = Path()
        edge.move(to: CGPoint(x: -20, y: top + 74)); edge.addQuadCurve(to: CGPoint(x: 440, y: top + 74), control: CGPoint(x: 209, y: top + 28))
        edge.addLine(to: CGPoint(x: 440, y: top - 20)); edge.addLine(to: CGPoint(x: -20, y: top - 20)); edge.closeSubpath()
        inside.fill(edge, with: .color(Color(hex: 0xFFF6D6)))
        for (x, y) in [(40.0, 470.0), (104, 492), (150, 456), (262, 486), (318, 458), (380, 490), (404, 450)] {
            inside.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 9, height: 9)), with: .color(.white.opacity(0.8)))
        }
        var heart = inside
        heart.translateBy(x: 212, y: 486)
        var h = Path()
        h.move(to: CGPoint(x: 0, y: 14)); h.addCurve(to: CGPoint(x: 0, y: -8), control1: CGPoint(x: -26, y: -4), control2: CGPoint(x: -14, y: -24))
        h.addCurve(to: CGPoint(x: 0, y: 14), control1: CGPoint(x: 14, y: -24), control2: CGPoint(x: 26, y: -4))
        heart.fill(h, with: .color(Color(hex: 0xFFB3C6)))
        g.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
        // Two paws over the edge.
        let fur = GojCoat.current
        let white: Color = fur.suffix == "Black" ? Color(hex: 0x3A3D4A) : fur.suffix == "Orange" ? Color(hex: 0xF6A85A)
            : fur.suffix == "Grey" ? Color(hex: 0xA9B1C4) : fur.suffix == "Pink" ? Color(hex: 0xFFD3E1) : .white
        for x in [112.0, 262] {
            let paw = Path(roundedRect: CGRect(x: x, y: top - 12, width: 50, height: 46), cornerRadius: 22)
            g.fill(paw, with: .color(white))
            g.stroke(paw, with: .color(ink), lineWidth: 5)
            for dx in [18.0, 32] {
                var toe = Path(); toe.move(to: CGPoint(x: x + dx, y: top + 20)); toe.addLine(to: CGPoint(x: x + dx, y: top + 30))
                g.stroke(toe, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
    }
}

// MARK: - Small pieces of Home

/// Mei's words: a bubble whose tail points up at her.
struct UpBubble: Shape {
    static let tail: CGFloat = 8
    func path(in r: CGRect) -> Path {
        let box = CGRect(x: r.minX, y: r.minY + Self.tail, width: r.width, height: r.height - Self.tail)
        var p = Path(roundedRect: box, cornerRadius: min(18, box.height / 2), style: .continuous)
        var t = Path()
        t.move(to: CGPoint(x: r.midX - 10, y: box.minY + 1))
        t.addQuadCurve(to: CGPoint(x: r.midX - 1, y: r.minY), control: CGPoint(x: r.midX - 3, y: box.minY - 2))
        t.addQuadCurve(to: CGPoint(x: r.midX + 10, y: box.minY + 1), control: CGPoint(x: r.midX + 2, y: box.minY - 2))
        t.closeSubpath()
        p = p.union(t)
        return p
    }
}

/// The owner's menu icon as three plain bars: white with one line round each, so it reads on every wall.
struct MenuBars: View {
    var body: some View {
        VStack(spacing: 3.5) {
            ForEach(0..<3, id: \.self) { _ in
                Capsule().fill(.white)
                    .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 1.6))
                    .frame(width: 27, height: 7)
            }
        }
        .accessibilityHidden(true)
    }
}
