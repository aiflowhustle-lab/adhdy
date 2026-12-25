import SwiftUI

// Mei on her own feet (owner, 2026-12-25: on the map she "seems like flying instead of walking or running").
// Her feet were painted onto the body, so a hop moved the whole cat as one stiff picture. Here she has legs:
// a foot on the ground stays where it is while the body passes over it, the body dips and lifts with every
// step, and she turns her head and body into the way she goes. She always keeps her face: from behind she was
// only a blank shape. Everything is in the pixels of Home's parts (510 x 540, the ground at 512, her middle at 209).

private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
private func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { QE.inOutCubic(QE.seg(t, a, b)) }

/// How her feet move. All a function of `phase` (one whole turn is two steps) and speed, so it can be tested.
struct MeiGait {
    /// Where one foot is: along the way she goes and above the ground (map pixels), and how far the toes tip (degrees).
    struct Foot: Equatable { var along = 0.0, lift = 0.0, tip = 0.0 }
    static let run = 640.0

    /// 0 standing, 1 a full run.
    static func pace(_ speed: Double) -> Double { clamp(speed / run) }
    /// Map pixels for one step. Past a full run the steps get longer, or the legs would only flicker.
    static func stride(_ speed: Double) -> Double { speed <= run ? 40 + 58 * pace(speed) : 98 * speed / run * max(0.62, 1 - 0.11 * (speed / run - 1)) }
    /// The part of a turn a foot is on the ground: walking always has one down, running has moments with none.
    static func duty(_ speed: Double) -> Double { max(0.2, min(mix(0.60, 0.30, pace(speed)), reach(speed) / (2 * stride(speed)))) }
    /// How far a foot may go from front to back while it is down: more, and her short legs look like stilts (owner).
    static func reach(_ speed: Double) -> Double { mix(54, 39, pace(speed)) }

    static func foot(_ phase: Double, _ speed: Double) -> Foot {
        let p = phase - phase.rounded(.down), d = duty(speed), r = pace(speed), long = min(2 * stride(speed) * d, reach(speed))
        if p < d { return Foot(along: long * (0.5 - p / d), lift: 0, tip: 0) }
        let u = (p - d) / (1 - d), k = u * u * (3 - 2 * u)
        // It kicks up behind first, then reaches forward low, toes up.
        let up = sin(.pi * pow(u, 0.8))
        return Foot(along: long * (k - 0.5), lift: (7 + 5 * r) * up, tip: (-52 * r - 12) * sin(.pi * clamp(u / 0.62)) + 22 * sin(.pi * clamp((u - 0.6) / 0.4)))
    }
    /// How high the body is over its lowest point: lowest as it passes over a foot, highest between two.
    static func rise(_ phase: Double, _ speed: Double) -> Double {
        (3 + 5 * pace(speed)) * 0.5 * (1 - cos(4 * .pi * (phase - duty(speed) / 2)))
    }
}

/// Mei as she runs, on top of the pose for her face, arms and squash.
struct MeiRunPose {
    var turn = 0.0                        // degrees: 0 looks at you, up to 70 to the right, -70 to the left
    var legs = false                      // off: she stands on her painted feet
    var left = CGPoint.zero, right = CGPoint.zero            // the feet from their resting place, in her own pixels (y up is less)
    var tipL = 0.0, tipR = 0.0
    var armL = 0.0, armR = 0.0
    var up = 0.0                          // 1: the way leads away from us, she looks up along it
    var side = 1.0                        // the tail: 1 at her right as drawn, -1 on the other side
}

enum MeiRunner {
    private static let ink = Color(hex: 0x111111), pink = Color(hex: 0xFFBACC), art = CGRect(x: 0, y: 0, width: 510, height: 540)
    private static func fur(_ c: GojCoat) -> Color {
        switch c.suffix {
        case "Black": return Color(hex: 0x3A3D4A)
        case "Orange": return Color(hex: 0xF6A85A)
        case "Grey": return Color(hex: 0xA9B1C4)
        case "Pink": return Color(hex: 0xFFD3E1)
        default: return .white
        }
    }
    /// The body's inside, a little in from its line, down to the new hem.
    private static func inside(_ hem: Bool) -> Path {
        var p = Path()
        p.move(to: P(73, 466))
        for q in [P(64, 440), P(61, 400), P(59, 340), P(61, 304), P(65, 240), P(71, 210), P(80, 180), P(96, 150), P(117, 130), P(142, 117), P(172, 107), P(209, 104),
                  P(250, 105), P(290, 113), P(321, 130), P(337, 150), P(353, 180), P(362, 212), P(363, 240), P(362, 300), P(364, 340), P(365, 400), P(363, 440), P(359, 466)] { p.addLine(to: q) }
        if hem { p.addCurve(to: P(73, 466), control1: P(350, 505), control2: P(82, 505)) } else { p.addLine(to: P(352, 494)); p.addLine(to: P(80, 494)); p.closeSubpath() }
        return p
    }
    private static let body = inside(true), whole = inside(false)
    private static let hem: Path = {
        var p = Path()
        p.move(to: P(72, 464)); p.addCurve(to: P(360, 464), control1: P(82, 507), control2: P(350, 507))
        return p
    }()
    /// Neck pieces that hang in front: they go round with the face.
    private static let front = ["BowTie", "Necktie", "Medal", "HeartLocket", "Star", "Bell", "LetterBow", "HoneyCharm", "ShellString", "SprinkleBow", "LanternCharm", "PencilTie", "CandyBow", "AcornCharm", "CaneBow", "Charm", "Tie"]

    /// How far the face has gone round the side of her head: its shift in pixels and its width.
    static func face(_ turn: Double) -> (shift: Double, wide: Double) {
        let k = clamp(abs(turn) / 70)
        return ((turn < 0 ? -1 : 1) * 66 * sin(.pi / 2 * k), 1 - 0.14 * k * k)
    }

    static func draw(_ g0: GraphicsContext, _ m: GardenShow.Pose, _ r: MeiRunPose, coat: GojCoat, wear: [String], cool: Double) {
        let tail = coat.suffix, light = coat.lightFace ? "Light" : "", fur = fur(coat), f = face(r.turn), s = sin(r.turn * .pi / 180)
        func pic(_ g: GraphicsContext, _ name: String, _ turn: Double = 0, _ pivot: CGPoint = .zero, dx: Double = 0, dy: Double = 0) {
            var c = g
            c.translateBy(x: dx, y: dy)
            if turn != 0 { c.translateBy(x: pivot.x, y: pivot.y); c.rotate(by: .degrees(-turn)); c.translateBy(x: -pivot.x, y: -pivot.y) }
            c.draw(Image(name), in: art)
        }
        var sh = g0
        sh.translateBy(x: m.x, y: m.shadowY)
        sh.scaleBy(x: m.size * mix(0.86, 1, m.shadow), y: m.size)
        sh.translateBy(x: -209, y: -512)
        sh.opacity *= clamp(m.shadow)
        sh.draw(Image("HomeRigShadow"), in: art)

        // From the body's pixels to pixels round the spot on the ground she stands over.
        let lift = (m.shadowY - m.y) / m.size, a = -m.rot * .pi / 180, sx = m.sx * (1 - 0.06 * s * s), sy = m.sy
        func hip(_ x: Double, _ y: Double) -> CGPoint {
            let u = (x - 209) * sx, v = (y - 512) * sy
            return P(u * cos(a) - v * sin(a), u * sin(a) + v * cos(a) - lift)
        }
        g0.drawLayer { l in
            var g = l, floor = l
            g.translateBy(x: m.x, y: m.y); g.rotate(by: .degrees(-m.rot)); g.scaleBy(x: m.size * sx, y: m.size * sy); g.translateBy(x: -209, y: -512)
            floor.translateBy(x: m.x, y: m.shadowY); floor.scaleBy(x: m.size, y: m.size)

            func drawTail() {
                var c = g
                let px = 209 + 143 * r.side
                c.translateBy(x: px, y: 440)
                c.scaleBy(x: abs(r.side) < 0.06 ? 0.06 : r.side, y: 1)
                c.rotate(by: .degrees(-m.tail))
                c.translateBy(x: -352, y: -440)
                c.draw(Image("HomeRigTail" + tail), in: art)
            }
            drawTail()

            // Legs: the far one first. Seen from the side her hips are close together.
            if r.legs {
                let open = mix(108, 70, min(1, abs(s)))
                for (x, foot, tip) in (s > 0 ? [(-open, r.left, r.tipL), (open, r.right, r.tipR)] : [(open, r.right, r.tipR), (-open, r.left, r.tipL)]) {
                    leg(floor, from: hip(209 + x * 0.96, 462), to: P(x + foot.x, foot.y - 19), tip: tip, s: s, fur: fur)
                }
            }
            for (name, turn, at) in [("HomeRigEarL", m.earL, P(140, 172)), ("HomeRigEarR", m.earR, P(300, 176))] {
                var c = g
                c.translateBy(x: at.x + 3 * s, y: at.y); c.rotate(by: .degrees(-turn)); c.translateBy(x: -at.x, y: -at.y)
                c.draw(Image(name + tail), in: art)
            }

            if r.legs {
                // The painted feet stay out: the picture down to its sides, and a round hem of our own under it.
                var c = g
                var cut = Path(CGRect(x: 0, y: 0, width: 510, height: 465)); cut.addPath(body)
                c.clip(to: cut)
                pic(c, "HomeRigBodyNoArm" + tail)
                g.stroke(hem, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            } else { pic(g, "HomeRigBodyNoArm" + tail) }

            // The face slides round the side of her head and is cut off by it.
            var c = g
            c.clip(to: r.legs ? body : whole)
            if abs(f.shift) > 0.5 {
                for x in [138.0, 297] { c.fill(Path(ellipseIn: CGRect(x: x - 33, y: (x < 200 ? 271 : 279) - 21, width: 66, height: 42)), with: .color(fur)) }
            }
            c.translateBy(x: 212 + f.shift, y: -13 * r.up); c.scaleBy(x: f.wide, y: 1); c.translateBy(x: -212, y: 0)
            if abs(f.shift) > 0.5 {
                for (x, y) in [(138.0, 271.0), (297, 279)] {
                    var b = c
                    b.clip(to: Path(ellipseIn: CGRect(x: x - 32, y: y - 20, width: 64, height: 40)))
                    pic(b, "HomeRigBodyNoArm" + tail)
                }
            }
            pic(c, "HomeRigEyes" + m.eyes + light)
            pic(c, "HomeRigMouth" + m.mouth + light)
            if m.blush > 0.001 {
                for x in [132.0, 292] { GardenArt.glow(c, P(x, 268), 30, [(Color(hex: 0xFF8FB0).opacity(0.78 * clamp(m.blush)), 0), (Color(hex: 0xFF8FB0).opacity(0), 1)]) }
            }

            pic(g, "HomeRigArm" + tail, r.armR, P(340, 345), dx: 14 * s)
            for piece in wear { pic(g, piece, dx: front.contains { piece.hasSuffix($0) } ? 0.5 * f.shift : 8 * s) }
            pic(g, "HomeRigArmLDown" + tail, r.armL, GardenShow.pivot("Down"), dx: 14 * s)

            if cool > 0.001 {
                l.blendMode = .sourceAtop
                l.fill(Path(CGRect(x: m.x - 180, y: m.shadowY - 300, width: 360, height: 340)), with: .color(Color(hex: 0x4F66D8).opacity(0.09 * clamp(cool))))
            }
        }
    }

    /// One leg: a short soft stump and a round foot, in the line and pink of her painted ones.
    private static func leg(_ g: GraphicsContext, from: CGPoint, to: CGPoint, tip: Double, s: Double, fur: Color) {
        var f = g
        f.translateBy(x: to.x, y: to.y)
        f.rotate(by: .degrees(-tip * clamp(1.4 * s, -1, 1)))
        let long = 30 + 5 * abs(s), foot = Path(ellipseIn: CGRect(x: -long + 7 * s, y: -20, width: 2 * long, height: 39))
        var bone = Path(); bone.move(to: from); bone.addLine(to: P(to.x, to.y - 3))
        g.stroke(bone, with: .color(ink), style: StrokeStyle(lineWidth: 55, lineCap: .round))
        f.stroke(foot, with: .color(ink), lineWidth: 5)
        g.stroke(bone, with: .color(fur), style: StrokeStyle(lineWidth: 45, lineCap: .round))
        f.fill(foot, with: .color(fur))
        var c = f
        c.clip(to: foot)
        var toes = Path(); toes.move(to: P(-long + 12 * s, 7)); toes.addQuadCurve(to: P(long + 12 * s, 7), control: P(12 * s, 22))
        c.stroke(toes, with: .color(pink), lineWidth: 13)
        for x in [-6.0, 6] { var t = Path(); t.move(to: P(x + 13 * s, 10)); t.addLine(to: P(x + 13 * s, 19)); c.stroke(t, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round)) }
    }
}
