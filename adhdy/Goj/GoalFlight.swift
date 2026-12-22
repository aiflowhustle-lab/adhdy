import SwiftUI

// A new goal on its way home (2026-12-22): on "Add" the New goal page clears around its white card, the
// card gathers itself into the card Home will show, and that card flies into its place in the list (or
// into "N more later" / "All goals" when it isn't for now). Reduce Motion: the page just closes.

/// Where things are on the screen, remembered without drawing anything again.
final class FrameBox {
    var frames: [String: CGRect] = [:]
    subscript(_ key: String) -> CGRect? {
        get { frames[key] }
        set { frames[key] = newValue }
    }
}

extension View {
    /// Keeps this view's place on the screen in `box`.
    func remembers(_ key: String, in box: FrameBox) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { box[key] = $0 }
    }
}

/// Where a new goal is shown once it has landed.
enum GoalSpot: Equatable {
    case card, later, all
    var key: String { self == .later ? "later" : "all" }

    var words: String {
        switch self {
        case .card: return "Got it. It's on your list."
        case .later: return "Got it. It comes a bit later today."
        case .all: return "Got it. I'll show it on its day."
        }
    }
}

struct GoalFlight: Identifiable {
    let habit: Habit
    var from: CGPoint              // the card's middle, on the screen
    var to: CGPoint
    var spot: GoalSpot
    var gone = false               // on its way
    var id: UUID { habit.id }
}

/// The card Home shows, as wide as it is there.
struct GoalFlightCard: View {
    let habit: Habit
    var body: some View {
        GeometryReader { g in
            ChainCard(habit: habit, done: false, editable: true, tilt: 0, kick: nil, onTap: {})
                .frame(width: min(g.size.width, 560) - 48)
                .fixedSize(horizontal: false, vertical: true)
                .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct GoalFlightView: View {
    let flight: GoalFlight
    static let seconds = 0.56

    var body: some View {
        GeometryReader { g in
            let zero = g.frame(in: .global).origin
            GoalFlightCard(habit: flight.habit)
                .modifier(Path(t: flight.gone ? 1 : 0, into: flight.spot == .card ? 1 : 0.22,
                               from: CGPoint(x: flight.from.x - zero.x, y: flight.from.y - zero.y),
                               to: CGPoint(x: flight.to.x - zero.x, y: flight.to.y - zero.y),
                               middle: CGPoint(x: g.size.width / 2, y: g.size.height / 2)))
        }
        .allowsHitTesting(false)
    }

    /// Lifts off with a small hop toward you, then drops into place.
    private struct Path: ViewModifier, Animatable {
        var t: CGFloat
        var into: CGFloat           // how small it ends
        var from: CGPoint
        var to: CGPoint
        var middle: CGPoint
        var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
            get { .init(t, .init(to.x, to.y)) }
            set { t = newValue.first; to = CGPoint(x: newValue.second.first, y: newValue.second.second) }
        }

        func body(content: Content) -> some View {
            let u = t * t * (3 - 2 * t), v = 1 - u
            let bend = CGPoint(x: (from.x + to.x) / 2, y: min(from.y, to.y) - 70)
            let p = CGPoint(x: v * v * from.x + 2 * v * u * bend.x + u * u * to.x,
                            y: v * v * from.y + 2 * v * u * bend.y + u * u * to.y)
            content
                .scaleEffect((1 + (into - 1) * u) * (1 + 0.07 * sin(.pi * u)))
                .rotationEffect(.degrees(-4 * Double(sin(.pi * u))))
                .opacity(into < 1 && t > 0.85 ? Double(1 - t) / 0.15 : 1)
                .offset(x: p.x - middle.x, y: p.y - middle.y)
        }
    }
}

/// The New goal page on "Add": the white card gathers itself into Home's card.
struct GoalGather: View {
    let habit: Habit
    let from: CGRect
    static let seconds = 0.36
    @State private var small = false

    var body: some View {
        GeometryReader { g in
            let zero = g.frame(in: .global).origin
            let at = CGPoint(x: from.midX - zero.x, y: from.midY - zero.y)
            ZStack {
                RoundedRectangle(cornerRadius: small ? 26 : 32, style: .continuous)
                    .fill(.white)
                    .frame(width: small ? min(g.size.width, 560) - 48 : from.width, height: small ? 60 : from.height)
                    .position(at)
                GoalFlightCard(habit: habit)
                    .offset(x: at.x - g.size.width / 2, y: at.y - g.size.height / 2)
            }
        }
        .allowsHitTesting(false)
        .onAppear { withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) { small = true } }
    }
}
