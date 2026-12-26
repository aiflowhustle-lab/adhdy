import SwiftUI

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
