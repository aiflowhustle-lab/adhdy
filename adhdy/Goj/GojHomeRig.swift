import SwiftUI

/// Home's Goj built from separate parts (owner's 15 pictures, 2026-12-09, design/goj-home-rig):
/// shadow, tail, body, two ears, the arm holding his sunglasses, seven pairs of eyes, two mouths.
/// Each is a 510 x 540 px picture with the part in its place; stacked they are GojHomeIdle to the
/// pixel (and Blink, LookL, LookR, Sleepy, Happy with the other eyes), so GojPet can swap between
/// this and the whole-picture poses without a jump, and the outfit layers still fit.
///
/// What moves by itself: the tail sways (and wags fast while he is happy), the arm with the
/// sunglasses swings a little, an ear flicks when `earTwitch` changes. GojPet picks the eyes.
/// Standing still (`moving` false, or Reduce Motion) it is exactly the idle picture.
struct GojHomeRig: View {
    enum Eyes: String {
        case open = "Open", half = "Half", closed = "Closed", lookL = "LookL", lookR = "LookR",
             down = "Down", happy = "Happy"
    }

    var eyes: Eyes = .open
    var happy = false
    var earTwitch = 0
    var moving = true
    /// Blinks on its own (the closet, where nobody drives his face).
    var autoBlink = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var earAt: Date?
    @State private var happyAt: Date?       // when the happy wag began
    @State private var calmAt: Date?        // when it ended

    private var live: Bool { moving && !reduceMotion }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !live)) { timeline in
            figure(at: timeline.date)
        }
        // The sway always starts from the resting picture, so coming back from another pose is smooth.
        .onChange(of: moving) { _, on in if on { start = Date() } }
        .onChange(of: earTwitch) { _, _ in earAt = Date() }
        .onChange(of: happy) { _, on in
            if on { happyAt = Date(); calmAt = nil } else { calmAt = Date() }
        }
        .onAppear { start = Date() }
    }

    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 510, y: y / 540) }
    private func part(_ name: String) -> some View { Image(name).resizable().scaledToFit() }
    private func wave(_ t: Double, _ period: Double) -> Double { sin(t / period * 2 * .pi) }

    private func figure(at now: Date) -> some View {
        let t = live ? now.timeIntervalSince(start) : 0
        let ease = live ? min(1, t / 0.6) : 0

        // How happy the wag is right now: in fast, out slowly.
        var joy = 0.0
        if live {
            if happy, let from = happyAt { joy = min(1, now.timeIntervalSince(from) / 0.15) }
            else if let until = calmAt { joy = max(0, 1 - now.timeIntervalSince(until) / 0.4) }
        }
        let wag = 9 * wave(t, 0.42) * joy
        let tail = ease * (1 - joy) * (4.5 * wave(t, 2.6) + 1.2 * wave(t, 1.1)) + wag
        let arm = ease * 1.8 * wave(t, 3.3) + 0.35 * wag

        var ear = 0.0
        if live, let from = earAt {
            let p = now.timeIntervalSince(from) / 0.5
            if p < 1 { ear = Keyframes.value(p, [(0, 0), (0.24, -11), (0.48, 3), (0.72, -6), (1, 0)]) }
        }

        return ZStack {
            part("HomeRigShadow")
            part("HomeRigTail").rotationEffect(.degrees(tail), anchor: at(345, 440))
            part("HomeRigBody")
            part("HomeRigEarL").rotationEffect(.degrees(ear), anchor: at(140, 172))
            part("HomeRigEarR").rotationEffect(.degrees(-ear * 0.35), anchor: at(305, 174))
            part("HomeRigEyes" + shownEyes(t).rawValue)
            part("HomeRigMouthSmall")
            part("HomeRigArm").rotationEffect(.degrees(arm), anchor: at(368, 322))
        }
    }

    private func shownEyes(_ t: Double) -> Eyes {
        guard autoBlink, live, eyes == .open else { return eyes }
        let c = t.truncatingRemainder(dividingBy: 3.7) - 2.9
        if c < 0 || c >= 0.18 { return .open }
        return c < 0.05 || c >= 0.13 ? .half : .closed
    }
}
