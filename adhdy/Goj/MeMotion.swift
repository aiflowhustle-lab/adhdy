import SwiftUI

// Me's motion (owner, 2026-12-22): the page arrives card by card, Mei greets you and notices what you
// changed, numbers count up once, and one small thing on the page moves every few seconds.
// Nothing here runs by itself with Reduce Motion or while another screen is over the page.

/// Runs once, the first time a view low on the page really comes on screen.
private struct WhenSeen: ViewModifier {
    var run: () -> Void
    @State private var seen = false
    func body(content: Content) -> some View {
        content.background {
            if !seen {
                GeometryReader { g in
                    let y = g.frame(in: .global).minY
                    Color.clear.onChange(of: y < UIScreen.main.bounds.height - 190, initial: true) { _, now in
                        guard now, !seen else { return }
                        seen = true
                        run()
                    }
                }
            }
        }
    }
}

extension View {
    func whenSeen(_ run: @escaping () -> Void) -> some View { modifier(WhenSeen(run: run)) }

    /// Grows into place with a small bounce, `n` steps after the first.
    func pops(_ here: Bool, _ n: Int, step: Double = 0.03) -> some View { modifier(Pops(here: here, n: n, step: step)) }
}

private struct Pops: ViewModifier {
    var here: Bool
    var n: Int
    var step: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var out = false      // its own, so a row a lazy grid makes late still pops
    func body(content: Content) -> some View {
        let on = out || reduceMotion
        content
            .scaleEffect(on ? 1 : 0.3)
            .opacity(on ? 1 : 0)
            .onChange(of: here, initial: true) { _, now in
                guard now else { out = false; return }      // at once, so the next month starts from nothing
                withAnimation(.spring(response: 0.36, dampingFraction: 0.62).delay(Double(n) * step)) { out = true }
            }
    }
}

/// Text with a whole number in it that runs from the last value it showed to the real one.
struct CountingText: View {
    var value: Int
    var from: Int = 0
    var delay = 0.0
    var arrived: () -> Void = {}        // each time it reaches the value
    var words: (Int) -> String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Double?

    var body: some View {
        Rolling(value: reduceMotion ? Double(value) : (shown ?? Double(from)), words: words)
            .onAppear { roll(after: delay) }
            .onChange(of: value) { _, _ in roll(after: 0.1) }
    }

    private func roll(after: Double) {
        withAnimation(.easeOut(duration: min(0.9, 0.35 + 0.03 * abs(Double(value) - (shown ?? Double(from))))).delay(after), completionCriteria: .logicallyComplete) {
            shown = Double(value)
        } completion: { arrived() }
    }

    private struct Rolling: View, Animatable {
        var value: Double
        var words: (Int) -> String
        var animatableData: Double { get { value } set { value = newValue } }
        var body: some View { Text(words(Int(value.rounded()))).monospacedDigit() }
    }
}

/// The small move each icon on Me knows. `beat` going up plays it once.
struct IconMove: ViewModifier {
    enum Kind { case turn, stamp, heart, sway }
    var kind: Kind
    var beat: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Pose { var size = 1.0; var angle = 0.0; var up = 0.0 }

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: Pose(), trigger: reduceMotion ? 0 : beat) { view, p in
            view.scaleEffect(p.size).rotationEffect(.degrees(p.angle)).offset(y: p.up)
        } keyframes: { _ in
            KeyframeTrack(\.size) {
                CubicKeyframe(kind == .stamp ? 1.18 : kind == .heart ? 1.24 : kind == .turn ? 0.86 : 1.08, duration: 0.16)
                CubicKeyframe(kind == .stamp ? 0.84 : kind == .heart ? 0.96 : 1.16, duration: 0.14)
                CubicKeyframe(kind == .heart ? 1.18 : 1.05, duration: 0.14)
                SpringKeyframe(1, duration: 0.4, spring: .bouncy)
            }
            KeyframeTrack(\.angle) {
                CubicKeyframe(kind == .turn ? -20 : kind == .sway ? -12 : kind == .stamp ? -10 : 0, duration: 0.16)
                CubicKeyframe(kind == .turn ? 24 : kind == .sway ? 10 : 0, duration: 0.18)
                CubicKeyframe(kind == .turn || kind == .sway ? -6 : 0, duration: 0.14)
                SpringKeyframe(0, duration: 0.36)
            }
            KeyframeTrack(\.up) {
                CubicKeyframe(kind == .stamp ? -7 : 0, duration: 0.16)
                CubicKeyframe(0, duration: 0.12)
                LinearKeyframe(0, duration: 0.5)
            }
        }
    }
}

extension View {
    func iconMove(_ kind: IconMove.Kind, _ beat: Int) -> some View { modifier(IconMove(kind: kind, beat: beat)) }
}

/// One soft band of light across a card each time `beat` goes up.
struct CardShine: View {
    var beat: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        GeometryReader { g in
            LinearGradient(colors: [.white.opacity(0), .white.opacity(0.26), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 90, height: g.size.height * 2)
                .rotationEffect(.degrees(18))
                .offset(y: -g.size.height / 2)
                .keyframeAnimator(initialValue: -160.0, trigger: reduceMotion ? 0 : beat) { band, x in
                    band.offset(x: x)
                } keyframes: { _ in
                    KeyframeTrack {
                        MoveKeyframe(-160)
                        CubicKeyframe(g.size.width + 80, duration: 0.95)
                        MoveKeyframe(-160)
                    }
                }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
