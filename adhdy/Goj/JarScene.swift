import SwiftUI

// Mei's jar, alive (owner: "yes", 2026-12-22). The jar stands beside Mei with a paper in it for every
// note. "Drop it in" folds what was typed into a small paper that arcs over and falls onto the others;
// "Let it go" folds the note and lets it drift away. Drawn like the owner's jar icon (its shapes and
// colours, 96 x 96). Reduce Motion: the papers are simply there or gone.

private let ink = Color(hex: 0x1B1F33)

/// One folded note as it lies in the jar: 22 x 15 of the jar's units.
struct JarPaper: View {
    var unit: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: 3 * unit, style: .continuous)
            .fill(.white)
            .overlay(alignment: .topTrailing) {
                UnevenRoundedRectangle(bottomLeadingRadius: 1.5 * unit, topTrailingRadius: 2.5 * unit)
                    .fill(Color(hex: 0xFFD978))
                    .frame(width: 6 * unit, height: 6 * unit)
            }
            .overlay { RoundedRectangle(cornerRadius: 3 * unit, style: .continuous).stroke(ink, lineWidth: 1.6 * unit) }
            .frame(width: 22 * unit, height: 15 * unit)
    }
}

struct JarView: View {
    /// The notes in it, oldest first. The jar draws ten at most.
    var notes: [UUID]
    var open: Bool
    /// Goes up by one when it is touched, or when a paper lands.
    var rock = 0
    var land = 0
    /// The papers have tumbled in (when the screen opens).
    var here: Bool
    var width: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Where each paper lies: the bottom row first.
    private static let places: [(x: Double, y: Double, turn: Double)] = [
        (36, 71, -9), (60, 71, 8), (47, 63, 3), (33, 58, 14), (62, 58, -12),
        (48, 50, -6), (34, 45, -16), (62, 45, 15), (47, 38, 5), (59, 33, -8),
    ]
    static func turn(_ i: Int) -> Double { places[min(i, places.count - 1)].turn }

    private static let glass = "M36,22 H60 A16,16 0 0 1 76,38 V68 A16,16 0 0 1 60,84 H36 A16,16 0 0 1 20,68 V38 A16,16 0 0 1 36,22 Z"
    private static let box = CGRect(x: 0, y: 0, width: 96, height: 96)
    private var u: CGFloat { width / 96 }

    var body: some View {
        let shape = SVGShape(d: Self.glass, viewBox: Self.box)
        ZStack {
            Ellipse().fill(Color(hex: 0x2F45A8).opacity(0.16)).frame(width: 60 * u, height: 7 * u).position(x: 48 * u, y: 86 * u)
            shape.fill(Color(hex: 0xC9D5FF))
            shape.fill(Color(hex: 0xE4EBFF)).offset(x: -3 * u, y: -3 * u).mask(shape)
            pile
                .keyframeAnimator(initialValue: 1.0, trigger: reduceMotion ? 0 : land) { view, tall in
                    view.scaleEffect(x: 2 - tall, y: tall, anchor: UnitPoint(x: 0.5, y: 84.0 / 96))
                } keyframes: { _ in
                    CubicKeyframe(0.9, duration: 0.07)
                    SpringKeyframe(1, duration: 0.45, spring: .init(response: 0.24, dampingRatio: 0.4))
                }
                .mask(shape)
            Capsule().fill(.white.opacity(0.85)).frame(width: 4 * u, height: 24 * u).position(x: 27 * u, y: 42 * u)
            shape.stroke(ink, style: StrokeStyle(lineWidth: 2.5 * u, lineJoin: .round))
            lid
        }
        .frame(width: width, height: width)
        .modifier(Rock(beat: rock))
        .accessibilityHidden(true)
    }

    private var pile: some View {
        let shown = Array(notes.prefix(Self.places.count).enumerated())
        return ForEach(shown, id: \.element) { i, id in
            let p = Self.places[i]
            JarPaper(unit: u)
                .rotationEffect(.degrees(p.turn))
                .modifier(Tumble(here: here, n: i, unit: u))
                .position(x: p.x * u, y: p.y * u)
                .transition(.asymmetric(insertion: reduceMotion ? .opacity : .modifier(active: Fall(up: p.y - 14, unit: u), identity: Fall(up: 0, unit: u)),
                                        removal: .scale(scale: 0.4).combined(with: .opacity)))
        }
    }

    private var lid: some View {
        let shape = RoundedRectangle(cornerRadius: 6 * u, style: .continuous)
        return shape.fill(Color(hex: 0x6C8CF5))
            .overlay { shape.fill(Color(hex: 0x8FA4F7)).offset(x: -2.5 * u, y: -3 * u).mask(shape) }
            .overlay { shape.stroke(ink, lineWidth: 2.5 * u) }
            .frame(width: 44 * u, height: 14 * u)
            .rotationEffect(.degrees(open && !reduceMotion ? 38 : 0), anchor: .bottomTrailing)
            .offset(x: open && !reduceMotion ? 8 * u : 0, y: open && !reduceMotion ? -5 * u : 0)
            .position(x: 48 * u, y: 18 * u)
    }

    /// Straight down from the opening.
    private struct Fall: ViewModifier {
        var up: Double
        var unit: CGFloat
        func body(content: Content) -> some View { content.offset(y: -up * unit) }
    }

    /// When the screen opens the papers drop in one after another.
    private struct Tumble: ViewModifier {
        var here: Bool
        var n: Int
        var unit: CGFloat
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var down = false
        func body(content: Content) -> some View {
            content
                .offset(y: down || reduceMotion ? 0 : -30 * unit)
                .opacity(down || reduceMotion ? 1 : 0)
                .onAppear {
                    guard !here else { down = true; return }        // a new one falls by its own transition
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.58).delay(0.35 + Double(n) * 0.06)) { down = true }
                }
        }
    }

    private struct Rock: ViewModifier {
        var beat: Int
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        func body(content: Content) -> some View {
            content.keyframeAnimator(initialValue: 0.0, trigger: reduceMotion ? 0 : beat) { view, a in
                view.rotationEffect(.degrees(a), anchor: UnitPoint(x: 0.5, y: 86.0 / 96))
            } keyframes: { _ in
                CubicKeyframe(8, duration: 0.12)
                CubicKeyframe(-6, duration: 0.16)
                CubicKeyframe(3.5, duration: 0.16)
                CubicKeyframe(-1.5, duration: 0.16)
                CubicKeyframe(0, duration: 0.16)
            }
        }
    }
}

/// A sheet with your words on its way: folded twice, then into the jar or away.
struct NoteFlight: Identifiable, Equatable {
    enum Way: Equatable { case jar(CGPoint, unit: CGFloat, turn: Double), away }
    let id = UUID()
    var text: String
    var from: CGRect            // on the screen
    var way: Way

    static let folded = 0.42
    /// The paper is at the jar's opening.
    static let mouth = 0.98
    static let gone = 2.3
}

struct NoteFlightView: View {
    let flight: NoteFlight
    @State private var start = Date()

    private func ease(_ u: Double, _ a: Double, _ b: Double) -> Double {
        let p = min(1, max(0, (u - a) / (b - a)))
        return p * p * (3 - 2 * p)
    }

    var body: some View {
        GeometryReader { g in
            let zero = g.frame(in: .global).origin
            TimelineView(Beat(fps: 60)) { line in
                sheet(line.date.timeIntervalSince(start), CGPoint(x: flight.from.midX - zero.x, y: flight.from.midY - zero.y), zero)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func sheet(_ u: Double, _ at: CGPoint, _ zero: CGPoint) -> some View {
        // Gathers to a small sheet, the top half folds down, then the left half over.
        let gather = ease(u, 0, 0.17), down = ease(u, 0.15, 0.3), over = ease(u, 0.28, NoteFlight.folded)
        let w = flight.from.width + (124 - flight.from.width) * gather
        let h = flight.from.height + (76 - flight.from.height) * gather
        var p = at, size = 1.0, turn = 0.0, fade = 1.0
        switch flight.way {
        case .jar(let mouth, let unit, let last):
            // An arc over to the jar, getting as small as the papers in it.
            let t = ease(u, NoteFlight.folded - 0.06, NoteFlight.mouth), v = 1 - t
            let to = CGPoint(x: mouth.x - zero.x, y: mouth.y - zero.y + 34)
            let bend = CGPoint(x: (at.x * 0.6 + to.x * 0.4), y: min(at.y, to.y) - 90)
            p = CGPoint(x: v * v * at.x + 2 * v * t * bend.x + t * t * to.x, y: v * v * at.y + 2 * v * t * bend.y + t * t * to.y)
            size = 1 + (22 * unit / 62 - 1) * t
            turn = -14 * sin(t * .pi) + last * t
            fade = u < NoteFlight.mouth ? 1 : 0
        case .away:
            // Up on the air: slow, swaying from side to side, smaller and paler.
            let t = max(0, u - NoteFlight.folded + 0.1)
            p = CGPoint(x: at.x + 34 * sin(t * 2.7) + 14 * t, y: at.y - 60 * t - 95 * t * t)
            size = 1 - 0.16 * min(2, t)
            turn = 17 * cos(t * 2.7) * min(1, t / 0.3)
            fade = 1 - ease(u, 1.45, NoteFlight.gone)
        }
        let paper = Color.white
        return ZStack {
            // What is left of the sheet after each fold, and the part that is turning.
            let shownH = down < 1 ? h : h / 2, shownW = over < 1 ? w : w / 2
            ZStack {
                if over < 1 {
                    // The left half turns over onto the right one.
                    if over == 0 { half(paper, corner: 8).frame(width: w, height: down > 0 ? h / 2 : h).offset(y: down > 0 ? h / 4 : 0) } else { HStack(spacing: 0) {
                        half(paper, corner: 8).scaleEffect(x: over < 0.5 ? 1 - 2 * over : 0, anchor: .trailing)
                        half(paper, corner: 8)
                    }
                    .overlay(alignment: .trailing) {
                        half(Color(hex: 0xDDE5FF), corner: 8).frame(width: w / 2)
                            .scaleEffect(x: over > 0.5 ? 2 * over - 1 : 0, anchor: .leading)
                    }
                    .frame(width: w, height: down > 0 ? h / 2 : h)
                    .offset(y: down > 0 ? h / 4 : 0) }
                    if down > 0, down < 1 {
                        half(down < 0.5 ? paper : Color(hex: 0xDDE5FF), corner: 8)
                            .frame(width: w, height: h / 2)
                            .scaleEffect(y: abs(1 - 2 * down), anchor: down < 0.5 ? .bottom : .top)
                            .offset(y: down < 0.5 ? -h / 4 : h / 4)
                    } else if down == 0 {
                        Text(flight.text)
                            .font(Theme.font(17, .bold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                            .padding(12)
                            .frame(width: w, height: h, alignment: .topLeading)
                            .opacity(1 - gather * 0.6)
                    }
                } else {
                    JarPaper(unit: w / 44).offset(x: w / 4, y: h / 4)
                }
            }
            .frame(width: shownW, height: shownH)
            .offset(x: -w / 4 * over, y: -h / 4 * down)      // folded, it still turns about its own middle
        }
        .shadow(color: Color(hex: 0x2F45A8, opacity: 0.2), radius: 8, y: 6)
        .scaleEffect(size)
        .rotationEffect(.degrees(turn))
        .opacity(fade)
        .position(x: p.x, y: p.y - 34 * ease(u, 0.02, 0.24))         // picked up off the page before it is folded
    }

    private func half(_ colour: Color, corner: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous).fill(colour)
            .overlay { RoundedRectangle(cornerRadius: corner, style: .continuous).strokeBorder(ink, lineWidth: 2.5) }
    }
}
