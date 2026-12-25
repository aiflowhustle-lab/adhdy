import SwiftUI

// What moves into Mei's garden (owner, 2026-12-25: the garden should be special from the first flower).
// Each of the first seven good things brings one thing that stays beside its flower. Flat and soft, in
// the journey map's colours, drawn in code around the point where it stands.

private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }

enum GardenThing: Int, CaseIterable {
    case mushrooms, lantern, pond, picnic, birdhouse, bench, balloon

    /// Said once, when it arrives.
    var line: String {
        switch self {
        case .mushrooms: return "Mushrooms came with this one."
        case .lantern: return "A lantern came with this one."
        case .pond: return "A little pond came with this one."
        case .picnic: return "A picnic came with this one."
        case .birdhouse: return "A bird moved in with this one."
        case .bench: return "A bench came with this one."
        case .balloon: return "Seven good things! A balloon came."
        }
    }
    /// In front of Mei and the flower; the others stand at the flower's left.
    var low: Bool { self == .pond || self == .picnic }
    /// From the flower's foot.
    var place: CGPoint {
        switch self {
        case .mushrooms: return P(-112, 20)
        case .lantern: return P(-116, 14)
        case .pond: return P(74, 26)
        case .picnic: return P(74, 26)
        case .birdhouse: return P(-118, 14)
        case .bench: return P(-108, 18)
        case .balloon: return P(230, -330)
        }
    }
    /// Where a finger finds it, from where it stands.
    var box: CGRect {
        switch self {
        case .mushrooms: return CGRect(x: -48, y: -72, width: 96, height: 84)
        case .lantern: return CGRect(x: -40, y: -170, width: 84, height: 182)
        case .pond: return CGRect(x: -72, y: -34, width: 144, height: 60)
        case .picnic: return CGRect(x: -68, y: -40, width: 136, height: 62)
        case .birdhouse: return CGRect(x: -42, y: -168, width: 84, height: 180)
        case .bench: return CGRect(x: -62, y: -70, width: 124, height: 82)
        case .balloon: return CGRect(x: -34, y: -92, width: 68, height: 100)
        }
    }

    /// `now` the garden's clock, `age` since it came, `touched` since a finger was on it.
    func draw(_ g0: GraphicsContext, now: Double, age: Double, touched: Double, dark: Double, still: Bool) {
        guard age > 0 else { return }
        let pop = still ? 1 : 1 - exp(-6.5 * age) * cos(13 * age), jelly = touched < 1.4 && !still ? exp(-4 * touched) * sin(17 * touched) : 0
        let play = touched < 1.8 && touched >= 0 ? sin(.pi * clamp(touched / 1.8)) : 0, t = still ? 0 : now
        func c(_ h: UInt32, _ a: Double = 1) -> Color {
            let k = 0.42 * dark, to = (54.0, 72.0, 172.0)
            return Color(.sRGB, red: (Double(h >> 16 & 255) * (1 - k) + to.0 * k) / 255, green: (Double(h >> 8 & 255) * (1 - k) + to.1 * k) / 255,
                         blue: (Double(h & 255) * (1 - k) + to.2 * k) / 255, opacity: a)
        }
        var g = g0
        func oval(_ g: GraphicsContext, _ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ colour: Color) {
            g.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry)), with: .color(colour))
        }
        func bar(_ g: GraphicsContext, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ colour: Color) {
            g.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(colour))
        }
        func shadow(_ w: Double) { oval(g0, 0, 2, w * clamp(pop), 6 * clamp(pop), Color(hex: 0x2A5F8C).opacity(0.20)) }

        switch self {
        case .mushrooms:
            shadow(46)
            func one(_ x: Double, _ size: Double, _ cap: UInt32, _ under: UInt32, _ lean: Double, _ late: Double) {
                let d = age - late, k = still ? 1 : d > 0 ? 1 - exp(-6.5 * d) * cos(13 * d) : 0, j = touched - late
                let squash = !still && j > 0 && j < 1.4 ? 0.30 * exp(-4 * j) * sin(17 * j) : 0
                var m = g
                m.translateBy(x: x, y: 0)
                m.rotate(by: .degrees(lean + 1.5 * sin(t * 1.3 + x)))
                m.scaleBy(x: size * k * (1 + 0.6 * squash), y: size * k * (1 - squash))
                bar(m, -9, -36, 18, 38, 8, c(0xFFF6EA)); bar(m, 2, -34, 7, 35, 4, c(0xE9DDEB))
                var top = Path()
                top.move(to: P(-32, -30)); top.addCurve(to: P(32, -30), control1: P(-32, -72), control2: P(32, -72)); top.addQuadCurve(to: P(-32, -30), control: P(0, -20)); top.closeSubpath()
                m.fill(top, with: .linearGradient(Gradient(colors: [c(cap), c(under)]), startPoint: P(-6, -62), endPoint: P(6, -24)))
                oval(m, -14, -44, 5, 4.4, .white.opacity(0.92)); oval(m, 5, -52, 6, 5, .white.opacity(0.92)); oval(m, 18, -39, 4, 3.4, .white.opacity(0.92))
            }
            one(24, 0.66, 0xD6C6FB, 0xB49CF0, 7, 0.12)
            one(-34, 0.48, 0xFFD3BF, 0xFFB08F, -9, 0.22)
            one(-6, 1.08, 0xFFB9D0, 0xF58BB0, -2, 0)

        case .lantern:
            shadow(22)
            g.scaleBy(x: 1, y: max(0, pop))
            bar(g, -4, -152, 8, 154, 4, c(0xA892DC)); bar(g, -11, -5, 22, 8, 4, c(0x937BCC))
            var arm = Path(); arm.move(to: P(0, -144)); arm.addQuadCurve(to: P(27, -143), control: P(16, -160))
            g.stroke(arm, with: .color(c(0xA892DC)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            let on = clamp(0.35 + dark + play)
            GardenArt.glow(g, P(27, -112), 90, [(Color(hex: 0xFFE9BE).opacity(0.75 * on), 0), (Color(hex: 0xFFE3B0).opacity(0.24 * on), 0.45), (Color(hex: 0xFFE3B0).opacity(0), 1)])
            // A cat's head of cream paper, like the lamp in Mei's room.
            g.translateBy(x: 27, y: -143)
            g.rotate(by: .degrees(3 * sin(t * 1.5) + 26 * jelly))
            var string = Path(); string.move(to: .zero); string.addLine(to: P(0, 12)); g.stroke(string, with: .color(c(0x937BCC)), lineWidth: 2)
            var head = Path()
            head.move(to: P(-20, 26)); head.addLine(to: P(-17, 8)); head.addLine(to: P(-7, 15)); head.addLine(to: P(7, 15)); head.addLine(to: P(17, 8)); head.addLine(to: P(20, 26))
            head.addCurve(to: P(0, 49), control1: P(23, 42), control2: P(12, 49)); head.addCurve(to: P(-20, 26), control1: P(-12, 49), control2: P(-23, 42)); head.closeSubpath()
            g.fill(head, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFFBF0), Color(hex: 0xFFE2B8)]), startPoint: P(0, 10), endPoint: P(0, 50)))
            for side in [-1.0, 1] {
                var eye = Path(); eye.move(to: P(side * 9 - 4, 30)); eye.addQuadCurve(to: P(side * 9 + 4, 30), control: P(side * 9, 25))
                g.stroke(eye, with: .color(Color(hex: 0x8E78C8)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                oval(g, side * 13, 36, 3.4, 2.2, Color(hex: 0xFFB9D0).opacity(0.9))
            }

        case .pond:
            let k = 0.82 * max(0, pop)
            g.scaleBy(x: k, y: k)
            oval(g, 0, 1, 84, 25, c(0x5FAE9C)); oval(g, 0, -2, 80, 22, c(0x8FB4F7)); oval(g, 0, -1, 73, 18.5, c(0xBFDBFF))
            for n in 0..<3 {
                // Rings run out from the boat, more of them after a touch.
                let u = (t * (0.22 + 0.5 * play) + Double(n) / 3).truncatingRemainder(dividingBy: 1)
                g.stroke(Path(ellipseIn: CGRect(x: -62 * u - 6, y: -1 - 15 * u - 1, width: 124 * u, height: 30 * u)), with: .color(.white.opacity((0.35 + 0.4 * play) * (1 - u))), lineWidth: 1.8)
            }
            for (x, y, r, pink) in [(48.0, 5.0, 11.0, true), (36, -9, 7.5, false)] {
                oval(g, x, y, r, r * 0.42, c(0x7FCFB2))
                if pink { oval(g, x - 3, y - 5, 3.4, 5, c(0xFFB9D0)); oval(g, x + 3, y - 5, 3.4, 5, c(0xFFB9D0)); oval(g, x, y - 6, 3.6, 6, c(0xFFD9E5)) }
            }
            var boat = g
            boat.translateBy(x: -14 + 9 * sin(t * 0.35) + 20 * jelly, y: -3 + 1.6 * sin(t * 1.7) - 8 * play)
            boat.rotate(by: .degrees(4 * sin(t * 1.7 + 1) + 22 * jelly))
            var hull = Path(); hull.move(to: P(-23, -10)); hull.addLine(to: P(23, -10)); hull.addLine(to: P(14, 4)); hull.addLine(to: P(-14, 4)); hull.closeSubpath()
            var sail = Path(); sail.move(to: P(0, -36)); sail.addLine(to: P(13, -10)); sail.addLine(to: P(-13, -10)); sail.closeSubpath()
            var fold = Path(); fold.move(to: P(0, -36)); fold.addLine(to: P(13, -10)); fold.addLine(to: P(0, -10)); fold.closeSubpath()
            boat.fill(sail, with: .color(c(0xFFFFFF))); boat.fill(fold, with: .color(c(0xE4E2F8))); boat.fill(hull, with: .color(c(0xFFB9D0)))

        case .picnic:
            let k = 0.84 * max(0, pop)
            g.scaleBy(x: k, y: k)
            func at(_ u: Double, _ v: Double) -> CGPoint { P((u - 0.5) * (118 + 30 * v), -14 + 30 * v + 1.5 * sin(u * 9)) }
            func patch(_ a: Double, _ b: Double, _ u: Double, _ v: Double) -> Path {
                var p = Path(); p.move(to: at(a, u)); p.addLine(to: at(b, u)); p.addLine(to: at(b, v)); p.addLine(to: at(a, v)); p.closeSubpath(); return p
            }
            g.fill(patch(0, 1, 0, 1), with: .color(c(0xFFF7F4)))
            for n in 0..<4 { g.fill(patch((2 * Double(n) + 0.5) / 8, (2 * Double(n) + 1.5) / 8, 0, 1), with: .color(c(0xFF9DBB, 0.45))) }
            for n in 0..<2 { g.fill(patch(0, 1, (2 * Double(n) + 0.5) / 4, (2 * Double(n) + 1.5) / 4), with: .color(c(0xFF9DBB, 0.45))) }
            var basket = g
            basket.translateBy(x: -34, y: 3)
            basket.scaleBy(x: 1 + 0.12 * jelly, y: 1 - 0.18 * jelly)
            var handle = Path(); handle.move(to: P(-17, -20)); handle.addCurve(to: P(17, -20), control1: P(-15, -46), control2: P(15, -46))
            basket.stroke(handle, with: .color(c(0xD9B48F)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            bar(basket, -21, -21, 42, 22, 7, c(0xF0D2AE)); bar(basket, -23, -24, 46, 8, 4, c(0xE3BC94)); bar(basket, -21, -10, 42, 3, 1.5, c(0xE3BC94))
            // Two cups, one for each of you. They steam.
            for (x, tone) in [(16.0, UInt32(0x9FBDFB)), (46, 0xC9B7F8)] {
                let y = 2 - 7 * play * (x < 20 ? 1 : 0.7)
                g.stroke(Path(ellipseIn: CGRect(x: x + 6, y: y - 12, width: 9, height: 8)), with: .color(c(tone)), lineWidth: 2.6)
                bar(g, x - 9, y - 15, 18, 15, 5, c(tone)); oval(g, x, y - 14.5, 8, 2.6, c(0xFFF3E4))
                let u = (t * 0.45 + x / 60).truncatingRemainder(dividingBy: 1)
                var steam = Path(); steam.move(to: P(x, y - 19 - 8 * u)); steam.addCurve(to: P(x + 1, y - 31 - 8 * u), control1: P(x - 5, y - 23 - 8 * u), control2: P(x + 6, y - 27 - 8 * u))
                g.stroke(steam, with: .color(.white.opacity(0.75 * sin(.pi * u))), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }

        case .birdhouse:
            shadow(20)
            g.scaleBy(x: 1, y: max(0, pop))
            bar(g, -4.5, -100, 9, 102, 4, c(0xA892DC))
            g.translateBy(x: 0, y: -96)
            g.rotate(by: .degrees(9 * jelly))
            bar(g, -25, -48, 50, 50, 9, c(0xFFD2BC)); bar(g, 8, -46, 17, 47, 8, c(0xFFBFA3, 0.7))
            // The bird looks out by itself now and then, and at once when you touch its house.
            let u = t.truncatingRemainder(dividingBy: 6.5), out = max(play, u > 3.4 && u < 5.6 ? clamp(min(u - 3.4, 5.6 - u) / 0.22) : 0)
            oval(g, 0, -24, 12.5, 12.5, c(0x6E62B8))
            if out > 0 {
                var b = g
                b.clip(to: Path(CGRect(x: -40, y: -60, width: 80, height: 49)))
                let y = -8 - 17 * out + (play > 0 ? 2 * sin(touched * 20) : 0)
                oval(b, 0, y, 10.5, 11, c(0x8DB4FC)); oval(b, 0, y + 5, 6.5, 6, c(0xEAF2FF))
                oval(b, -4, y - 3, 1.7, 1.9, c(0x2C3D88)); oval(b, 4, y - 3, 1.7, 1.9, c(0x2C3D88))
                var beak = Path(); beak.move(to: P(-3, y)); beak.addLine(to: P(3, y)); beak.addLine(to: P(0, y + 4.5)); beak.closeSubpath(); b.fill(beak, with: .color(c(0xFFB43C)))
            }
            bar(g, -10, -9, 20, 4.5, 2, c(0xA892DC))
            var roof = Path(); roof.move(to: P(-35, -41)); roof.addLine(to: P(0, -72)); roof.addLine(to: P(35, -41))
            g.fill(roof, with: .color(c(0xF58BB0)))
            g.stroke(roof, with: .color(c(0xF58BB0)), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))

        case .bench:
            shadow(58)
            g.scaleBy(x: 0.88 * (1 + 0.05 * jelly), y: 0.88 * max(0, pop) * (1 - 0.14 * jelly))
            for x in [-44.0, 36] { bar(g, x, -58, 8, 60, 4, c(0x937BCC)) }
            for y in [-60.0, -44] { bar(g, -56, y, 112, 12, 6, c(0xCDBBF8)); bar(g, -56, y + 8, 112, 4, 2, c(0xB49CF0)) }
            bar(g, -60, -27, 120, 12, 6, c(0xDDD0FF)); bar(g, -60, -18, 120, 5, 2.5, c(0xB49CF0))
            // A cushion, for sitting a while.
            bar(g, 12, -40, 30, 17, 7, c(0xFFC4D8)); oval(g, 27, -32, 2.2, 2.2, c(0xF58BB0))

        case .balloon:
            let up = still ? 1 : 1 - exp(-1.6 * age)
            g.opacity *= clamp(age / 0.3)
            g.translateBy(x: 5 * sin(t * 0.5), y: 90 * (1 - up) + 4 * sin(t * 0.8) - 26 * play)
            g.rotate(by: .degrees(2.5 * sin(t * 0.6) + 10 * jelly))
            for x in [-9.0, 9] { var rope = Path(); rope.move(to: P(x * 1.7, -34)); rope.addLine(to: P(x, -12)); g.stroke(rope, with: .color(c(0x937BCC)), lineWidth: 1.4) }
            var skin = Path()
            skin.move(to: P(-11, -29)); skin.addCurve(to: P(0, -88), control1: P(-42, -50), control2: P(-34, -88)); skin.addCurve(to: P(11, -29), control1: P(34, -88), control2: P(42, -50)); skin.closeSubpath()
            g.fill(skin, with: .color(c(0xFFB9D0)))
            var in1 = g; in1.clip(to: skin)
            oval(in1, 0, -58, 17, 34, c(0xFFF1EA)); oval(in1, 0, -58, 7, 34, c(0xFFB9D0)); oval(in1, 26, -52, 12, 40, c(0xF58BB0, 0.35))
            bar(g, -10, -13, 20, 14, 4, c(0xE3BC94)); bar(g, -11.5, -15, 23, 5, 2.5, c(0xD9B48F))
        }
    }

    /// Where a flower will grow one day: a little earth, two leaves and a glint.
    static func sprout(_ g: GraphicsContext, now: Double, phase: Double, touched: Double, dark: Double, still: Bool) {
        let t = still ? 0 : now, jelly = touched >= 0 && touched < 1.4 && !still ? exp(-4 * touched) * sin(17 * touched) : 0
        var g = g
        g.draw(Image("FlowerMound"), in: CGRect(x: -34, y: -11, width: 68, height: 18))
        GardenArt.glow(g, P(0, -18), 44, [(Color(hex: 0xFFF6E0).opacity(0.34 + 0.14 * sin(t * 1.8 + phase) + 0.2 * dark), 0), (Color(hex: 0xFFF6E0).opacity(0), 1)])
        g.rotate(by: .degrees(4 * sin(t * 1.4 + phase) + 26 * jelly))
        g.scaleBy(x: 1, y: 1 - 0.2 * jelly)
        var stem = Path(); stem.move(to: P(0, -6)); stem.addQuadCurve(to: P(1, -28), control: P(-3, -18))
        g.stroke(stem, with: .color(Color(hex: 0x1E2147)), style: StrokeStyle(lineWidth: 7.5, lineCap: .round))
        g.stroke(stem, with: .color(Color(hex: 0x4DB795)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        for (name, side) in [("FlowerLeafL", -1.0), ("FlowerLeafR", 1)] {
            var l = g
            l.translateBy(x: 1, y: -27)
            l.rotate(by: .degrees(side * (52 + 5 * sin(t * 1.4 + phase + 1))))
            l.draw(Image(name), in: CGRect(x: -11, y: -33, width: 22, height: 35))
        }
    }
}
