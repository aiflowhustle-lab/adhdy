import SwiftUI

// The closet's and the room shop's motion beyond the flights in `ShopFX.swift` (2026-12-22): both
// screens build themselves up when they open, Mei looks around while you choose, things you take off
// fly back, and what lands in the room swings or squashes. Reduce Motion: only Mei's face changes.

/// The white panel springs up from the bottom when the shop opens.
private struct RisesUp: ViewModifier {
    var here: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content
            .offset(y: here || reduceMotion ? 0 : 130)
            .animation(.spring(response: 0.5, dampingFraction: 0.78), value: here)
    }
}

extension View {
    func risesUp(_ here: Bool) -> some View { modifier(RisesUp(here: here)) }

    /// The blue ring's tick on a tile: pops in and out.
    func tickPops() -> some View { transition(.scale(scale: 0.1).combined(with: .opacity)) }
}

/// A tile's place in the cascade: across the row, then down, and never a long wait for a row that
/// is only made when it is scrolled to.
func shopStep(_ i: Int) -> Int { i % 4 + min(i / 4, 3) * 2 }

extension AnyTransition {
    /// The buy bar comes up out of the panel and goes back down into it.
    static var shopBar: AnyTransition {
        .asymmetric(insertion: .offset(y: 46).combined(with: .scale(scale: 0.9)).combined(with: .opacity),
                    removal: .offset(y: 24).combined(with: .opacity))
    }
}

/// What Mei does alone in a shop, one small thing at a time.
enum ShopIdle {
    typealias Step = (GojHomeRig.Act, GojHomeRig.Eyes, Bool, Double)

    /// `choosing`: something is being tried on, so Mei keeps glancing at it.
    static func next(_ i: Int, choosing: Bool) -> [Step] {
        if choosing {
            return [[(.stand, .down, false, 1.1), (.stand, .sparkle, false, 0.9)],
                    [(.shy, .happy, true, 1.6)],
                    [(.stand, .lookL, false, 0.8), (.stand, .lookR, false, 0.8)]][i % 3]
        }
        return [[(.stand, .down, false, 1.3)],
                [(.stand, .lookR, false, 0.9), (.stand, .lookL, false, 0.9)],
                [(.stand, .wink, true, 0.9)],
                [(.stand, .down, false, 0.8), (.shy, .happy, true, 1.5)]][i % 4]
    }

    /// Runs until cancelled: every few seconds, if Mei is just standing there.
    @MainActor
    static func run(choosing: @escaping () -> Bool, resting: @escaping () -> Bool, play: @escaping ([Step]) -> Void) async {
        var i = 0
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(Double.random(in: 3.2...4.6) * 1_000_000_000))
            guard !Task.isCancelled else { return }
            guard resting() else { continue }
            play(next(i, choosing: choosing()))
            i += 1
        }
    }
}

/// How a piece moves in the room when it lands or is touched: what hangs swings from its top, what
/// stands squashes on the floor.
struct RoomJiggle: ViewModifier {
    var stands: Bool
    var beat: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private struct Pose { var angle = 0.0; var tall = 1.0; var wide = 1.0 }

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: Pose(), trigger: reduceMotion ? 0 : beat) { view, p in
            view.scaleEffect(x: p.wide, y: p.tall, anchor: .bottom)
                .rotationEffect(.degrees(p.angle), anchor: stands ? .bottom : .top)
        } keyframes: { _ in
            KeyframeTrack(\.angle) {
                CubicKeyframe(stands ? 3 : 10, duration: 0.14)
                CubicKeyframe(stands ? -2.5 : -7, duration: 0.22)
                CubicKeyframe(stands ? 1 : 4, duration: 0.22)
                CubicKeyframe(stands ? 0 : -2, duration: 0.22)
                CubicKeyframe(0, duration: 0.22)
            }
            KeyframeTrack(\.tall) {
                CubicKeyframe(stands ? 0.86 : 1, duration: 0.12)
                CubicKeyframe(stands ? 1.08 : 1, duration: 0.16)
                SpringKeyframe(1, duration: 0.5, spring: .bouncy)
            }
            KeyframeTrack(\.wide) {
                CubicKeyframe(stands ? 1.1 : 1, duration: 0.12)
                CubicKeyframe(stands ? 0.96 : 1, duration: 0.16)
                SpringKeyframe(1, duration: 0.5, spring: .bouncy)
            }
        }
    }
}
