import SwiftUI

// Mei on her way (the map and Home). On 2026-12-25 she got drawn legs, because hops from print to print looked
// like flying; the owner found the legs ugly the next day: they "take off the cuteness". So she keeps her own
// painted feet and waddles like a soft toy: she lands on one foot, stays put there for a moment, rocks over to
// the other one with a very low hop and a small step. While she is down nothing slides. Never draw legs again.
// Everything is in the pixels of Home's parts (510 x 540, the ground at 512, her middle at 209).

private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
private func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { QE.inOutCubic(QE.seg(t, a, b)) }

/// How she waddles. All a function of `phase` (one whole turn is two steps, one on each foot), so it can be tested.
struct MeiGait {
    /// One instant: how far she is ahead of an even glide (in steps), how high in the small hop (0 to 1), which
    /// foot she leans on (-1 to 1) and how much she gives as she lands (0 to 1).
    struct Step: Equatable { var ahead = 0.0, lift = 0.0, lean = 1.0, give = 0.0 }
    static let run = 460.0
    /// The part of a step she stands still on her foot.
    static let down = 0.30

    /// 0 standing, 1 a full run.
    static func pace(_ speed: Double) -> Double { clamp(speed / run) }
    /// Map pixels for one step. Past a full run the steps get longer, or she would only shiver.
    static func stride(_ speed: Double) -> Double { speed <= run ? 32 + 48 * pace(speed) : 80 * (1 + 0.85 * (speed / run - 1)) }

    static func step(_ phase: Double) -> Step {
        let n = (2 * phase).rounded(.down), u = 2 * phase - n, side = n.truncatingRemainder(dividingBy: 2) == 0 ? 1.0 : -1
        if u < down { return Step(ahead: -u, lift: 0, lean: side, give: sin(.pi * u / down)) }
        let k = (u - down) / (1 - down), s = k * k * (3 - 2 * k)
        return Step(ahead: s - u, lift: sin(.pi * k), lean: side * (1 - 2 * s), give: 0)
    }
    /// How far she leans, in degrees, and how high that lifts her middle: the foot she leans on stays on the ground.
    static let angle = 6.5
    static func raise(_ lean: Double) -> Double { 122 * sin(abs(lean) * angle * .pi / 180) }
}

/// Mei as she runs, on top of the pose for her face, arms and squash.
struct MeiRunPose {
    var turn = 0.0                        // degrees: 0 looks at you, up to 70 to the right, -70 to the left
    var armL = 0.0, armR = 0.0
    var up = 0.0                          // 1: the way leads away from us, she looks up along it
    var side = 1.0                        // the tail: 1 at her right as drawn, -1 on the other side
}

enum MeiRunner {
    private static let art = CGRect(x: 0, y: 0, width: 510, height: 540)
    private static func fur(_ c: GojCoat) -> Color {
        switch c.suffix {
        case "Black": return Color(hex: 0x3A3D4A)
        case "Orange": return Color(hex: 0xF6A85A)
        case "Grey": return Color(hex: 0xA9B1C4)
        case "Pink": return Color(hex: 0xFFD3E1)
        default: return .white
        }
    }
    /// The body's inside, a little in from its line.
    private static let whole: Path = {
        var p = Path()
        p.move(to: P(73, 466))
        for q in [P(64, 440), P(61, 400), P(59, 340), P(61, 304), P(65, 240), P(71, 210), P(80, 180), P(96, 150), P(117, 130), P(142, 117), P(172, 107), P(209, 104),
                  P(250, 105), P(290, 113), P(321, 130), P(337, 150), P(353, 180), P(362, 212), P(363, 240), P(362, 300), P(364, 340), P(365, 400), P(363, 440), P(359, 466)] { p.addLine(to: q) }
        p.addLine(to: P(352, 494)); p.addLine(to: P(80, 494)); p.closeSubpath()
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

        let sx = m.sx * (1 - 0.06 * s * s), sy = m.sy
        g0.drawLayer { l in
            var g = l
            g.translateBy(x: m.x, y: m.y); g.rotate(by: .degrees(-m.rot)); g.scaleBy(x: m.size * sx, y: m.size * sy); g.translateBy(x: -209, y: -512)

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

            for (name, turn, at) in [("HomeRigEarL", m.earL, P(140, 172)), ("HomeRigEarR", m.earR, P(300, 176))] {
                var c = g
                c.translateBy(x: at.x + 3 * s, y: at.y); c.rotate(by: .degrees(-turn)); c.translateBy(x: -at.x, y: -at.y)
                c.draw(Image(name + tail), in: art)
            }

            pic(g, "HomeRigBodyNoArm" + tail)

            // The face slides round the side of her head and is cut off by it.
            var c = g
            c.clip(to: whole)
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
}
