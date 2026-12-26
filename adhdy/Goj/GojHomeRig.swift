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
///
/// Since the arm parts (owner's 7 pictures, 2026-12-09: the body without the small arm, that arm
/// down / raised / on his hip, the other arm holding the sunglasses up high, a "w" smile, the gold
/// coin) he also acts from parts: `act` is what he is doing. The arms swing up from the shoulder,
/// he waves, dances (tilts and hops), stands proud, and holds up the coin. Body and outfit layers
/// (`wear`) move together. Reduce Motion: the settled pose of each act, nothing moving.
struct GojHomeRig: View {
    enum Eyes: String {
        case open = "Open", half = "Half", closed = "Closed", lookL = "LookL", lookR = "LookR",
             down = "Down", happy = "Happy", wink = "Wink",
             squint = "Squint", wide = "Wide", sparkle = "Sparkle"
    }

    /// What he is doing. `cheer` has three kinds: 0 one paw up, 1 sunglasses in the air, 2 a wink.
    enum Act: Equatable {
        case stand, cheer(Int), dance, proud, streak, wave
        /// Pack 8 (owner's 12 parts, 2026-12-09): the poses that were whole pictures until then.
        case yawn, stretch, sleep, rest, surprised, point, miss
        /// A paw at the mouth and a small rock (the welcome, 2026-12-22); goes with `blush`.
        case shy
        /// The small arm is up; the sunglasses are up.
        var up: Bool {
            switch self {
            case .cheer, .dance, .streak, .wave, .stretch: return true
            default: return false
            }
        }
        var high: Bool { self == .cheer(1) || self == .dance }
        var glad: Bool {
            switch self {
            case .cheer, .dance, .streak, .wave, .miss: return true
            default: return false
            }
        }
    }

    var eyes: Eyes = .open
    var act: Act = .stand
    /// Outfit layer pictures drawn over him; they tilt and hop with his body.
    var wear: [String] = []
    var happy = false
    var earTwitch = 0
    var moving = true
    /// Blinks on its own (the closet, where nobody drives his face).
    var autoBlink = false
    /// Draws him in this coat, not the saved one (the welcome's cards show all five).
    var coat: GojCoat? = nil
    /// Draws no arms (and so no sunglasses): Sit with Mei puts its own typing paws on top (pack 24).
    var noArms = false
    /// In bed the tail is under the blanket.
    var noTail = false
    /// Home's slow breathing (2% taller every 4.8 s), drawn with the same frames as the rest of Mei.
    var breathes = false
    /// A small frown in place of the act's own mouth (the Stressed and Sad moods).
    var frown = false
    /// Warmer cheeks, fading in and out.
    var blush = false
    /// Off when Mei is moved around by a scene that draws the shadow on the floor itself.
    var shadow = true
    /// Off where the picture behind already has a moon (the hello card "Rest today").
    var ownMoon = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.stageCovered) private var covered
    @State private var start = Date()
    @State private var earAt: Date?
    @State private var happyAt: Date?       // when the happy wag began
    @State private var calmAt: Date?        // when it ended
    @State private var actAt: Date?         // when the act began
    @State private var before: Act = .stand // what it was before
    @State private var blushAt: Date?       // when the blush came or went

    private static let lower = 0.15

    private var live: Bool { moving && !reduceMotion && !covered }
    private var glad: Bool { happy || act.glad }

    var body: some View {
        TimelineView(Beat(fps: 30, paused: !live)) { timeline in
            // The parts change at once: inside an animation two pairs of sunglasses showed, one fading in.
            figure(at: timeline.date).transaction { $0.animation = nil }
        }
        // The sway always starts from the resting picture, so coming back from another pose is smooth.
        .onChange(of: moving) { _, on in if on { start = Date() } }
        .onChange(of: covered) { _, hidden in if !hidden { start = Date() } }
        .onChange(of: earTwitch) { _, _ in earAt = Date() }
        .onChange(of: glad) { _, on in
            if on { happyAt = Date(); calmAt = nil } else { calmAt = Date() }
        }
        .onChange(of: act) { old, _ in before = old; actAt = Date() }
        .onChange(of: blush) { _, _ in blushAt = Date() }
        .onAppear { start = Date(); if glad { happyAt = Date() } }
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
            if glad, let from = happyAt { joy = min(1, now.timeIntervalSince(from) / 0.15) }
            else if let until = calmAt { joy = max(0, 1 - now.timeIntervalSince(until) / 0.4) }
        }
        let wag = 9 * wave(t, 0.42) * joy
        let tail = ease * (1 - joy) * (4.5 * wave(t, 2.6) + 1.2 * wave(t, 1.1)) + wag
        let sway = ease * 1.8 * wave(t, 3.3) + 0.35 * wag

        var ear = 0.0
        if live, let from = earAt {
            let p = now.timeIntervalSince(from) / 0.5
            if p < 1 { ear = Keyframes.value(p, [(0, 0), (0.24, -11), (0.48, 3), (0.72, -6), (1, 0)]) }
        }

        // The act: seconds into it (`u`), how far the arms have swung up (`rise`, with a little
        // overshoot), and `k`, which switches every back-and-forth off when he must hold still.
        var u = live ? (actAt.map { now.timeIntervalSince($0) } ?? 10) : 10
        // Raised arms come down before the next pose's pictures take over (2026-12-26).
        var act = self.act, fall = 0.0
        if live, before.high && !act.high || before.up && !act.up {
            if u < Self.lower { act = before; fall = u / Self.lower; u = 1 } else { u -= Self.lower }
        }
        let k = live ? 1.0 : 0.0
        let rise = Keyframes.value(min(1, u / 0.3), [(0, 0), (0.6, 1.1), (0.82, 0.97), (1, 1)])
        var left = "Down", right = "Arm"           // which arm pictures
        var armOverFace = false                    // the yawning paw covers his mouth
        var bubble: Double?, moon: Double?
        var calm = 1.0                             // 0 stills the tail and the arm's sway
        var leftTurn = 0.0, rightTurn = sway
        var tilt = 0.0, hop = 0.0, tall = 1.0      // the body: degrees, px up, height
        var mouth = "Small"
        var coin: (scale: Double, flip: Double, bob: Double)?
        switch act {
        case .stand:
            break
        case .cheer(let kind):
            left = "Up"; mouth = "Open"
            leftTurn = (1 - rise) * -60 + k * 8 * wave(u, 0.36)
            if kind == 1 {
                right = "ArmHigh"
                rightTurn = (1 - rise) * 70 + k * 7 * wave(u, 0.3)
            } else {
                rightTurn = sway + k * 4 * wave(u, 0.36)
            }
            if kind == 2 { tilt = k * 3 * wave(u, 0.9) }
        case .dance:
            left = "Up"; right = "ArmHigh"; mouth = "Open"
            let beat = wave(u, 0.6)
            tilt = k * 7 * beat
            hop = k * 16 * abs(wave(u, 0.6))
            leftTurn = (1 - rise) * -60 + k * 14 * beat
            rightTurn = (1 - rise) * 70 + k * 12 * beat
        case .proud:
            left = "Hip"; mouth = "W"
            leftTurn = (1 - rise) * -22
            tall = 1 + 0.025 * rise
        case .streak:
            left = "Up"; mouth = "Open"
            leftTurn = (1 - rise) * -60 + k * 3 * wave(u, 1.2)
            let p = live ? max(0, min(1, (u - 0.18) / 0.55)) : 1
            coin = (Keyframes.value(p, [(0, 0), (0.5, 1.2), (0.8, 0.95), (1, 1)]),
                    abs(cos(p * 2 * .pi)), k * 4 * wave(u, 1.2))
        case .wave:
            left = "Up"
            leftTurn = (1 - rise) * -60 + k * 14 * wave(u, 0.45)
        case .yawn:
            // The paw comes up to his mouth, he grows a little as he breathes in, then lets it out.
            left = "Yawn"; mouth = "Yawn"; armOverFace = true
            leftTurn = (1 - rise) * 38 + k * 2 * wave(u, 0.8)
            tall = 1 + 0.03 * rise * (live ? max(0, 1 - max(0, u - 0.9) / 0.6) : 0)
        case .shy:
            left = "Yawn"; mouth = "W"; armOverFace = true
            leftTurn = (1 - rise) * -38 + k * 2 * wave(u, 0.6)
            tilt = k * (2 + 3 * wave(u, 1.2)) * min(1, u / 0.4)
            tall = 1 - 0.02 * rise
        case .stretch:
            left = "Up"; mouth = "O"
            leftTurn = (1 - rise) * -60 + k * 5 * wave(u, 0.7)
            tall = 1 + rise * (0.045 + k * 0.012 * wave(u, 0.7))
            tilt = k * -2.5 * rise
        case .sleep:
            mouth = "W"; calm = 0.25
            tall = 1 + k * 0.014 * wave(u, 3.6)
            bubble = live ? 0.95 + 0.22 * wave(u, 3.6) : 1
        case .rest:
            // Mei's own feet: the two big "feet out" blocks looked wrong beside the other poses (owner, 2026-12-15).
            mouth = "W"; calm = 0.5
            tilt = k * 1.6 * wave(u, 4.2)          // nodding off
            tall = 1 + k * 0.01 * wave(u, 3.2)
            moon = k * 5 * wave(u, 2.8)
        case .surprised:
            mouth = "O"
            let p = min(1, u / 0.35)
            hop = k * 12 * sin(p * .pi)
            tall = 1 + k * 0.04 * sin(p * .pi)
        case .point:
            left = "Point"
            leftTurn = (1 - rise) * 26 + k * 5 * wave(u, 0.7)
        case .miss:
            left = "Out"; right = "ArmOut"; mouth = "Open"
            leftTurn = (1 - rise) * 55 + k * 6 * wave(u, 0.5)
            rightTurn = (1 - rise) * -55 - k * 6 * wave(u, 0.5)
            hop = k * 8 * abs(wave(u, 0.5)) * max(0, 1 - u / 1.5)
        }
        if fall > 0 {
            if act.up { leftTurn += (-60 - leftTurn) * fall * fall }
            if act.high { rightTurn += (70 - rightTurn) * fall * fall }
        }
        if breathes { tall *= 1 + 0.01 * (1 - cos(t / 4.8 * 2 * .pi)) }
        let tailTurn = tail * calm
        let blushed = live ? min(1, (blushAt.map { now.timeIntervalSince($0) } ?? 10) / 0.35) : 1
        let pink = blush ? blushed : 1 - blushed
        if right == "Arm" { rightTurn *= calm }

        // His coat (owner's pictures, 2026-12-10): fur parts have one picture per coat, and the
        // dark coats use the light eyes and mouths.
        let coat = self.coat ?? GojCoat.current
        let fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        return ZStack {
            if shadow { part("HomeRigShadow").scaleEffect(1 - hop / 120, anchor: at(215, 520)) }
            ZStack {
                if !noTail { part("HomeRigTail" + fur).rotationEffect(.degrees(tailTurn), anchor: at(345, 440)) }
                if let coin {
                    // Above his raised paw and behind it, so the paw holds its lower edge.
                    part("HomeRigCoin")
                        .scaleEffect(x: coin.scale * coin.flip, y: coin.scale, anchor: at(39, 268))
                        .rotationEffect(.degrees(leftTurn), anchor: at(88, 338))
                        .modifier(Lift(px: 74 + coin.bob, dx: -26))      // clear of the head, over the paw
                }
                part("HomeRigBodyNoArm" + fur)
                if ownMoon, let moon { part("HomeRigMoon").rotationEffect(.degrees(moon), anchor: at(63, 80)) }
                if !armOverFace && !noArms {
                    part("HomeRigArmL" + left + fur)
                        .rotationEffect(.degrees(leftTurn), anchor: left == "Hip" ? at(78, 332) : at(88, 338))
                }
                part("HomeRigEarL" + fur).rotationEffect(.degrees(ear), anchor: at(140, 172))
                part("HomeRigEarR" + fur).rotationEffect(.degrees(-ear * 0.35), anchor: at(305, 174))
                if pink > 0 { MeiBlush(k: pink) }
                part("HomeRigEyes" + shownEyes(t).rawValue + face)
                part("HomeRigMouth" + (frown ? "Sad" : mouth) + face)
                if let bubble { part("HomeRigBubble").scaleEffect(bubble, anchor: at(232, 282)) }
                if !noArms {
                    part("HomeRig" + right + fur)
                        .rotationEffect(.degrees(rightTurn),
                                        anchor: right == "ArmHigh" ? at(352, 352) : right == "ArmOut" ? at(350, 335) : at(368, 322))
                }
                ForEach(wear, id: \.self) { part($0) }
                if armOverFace {
                    // In front of everything, a scarf included: the paw is at his mouth.
                    part("HomeRigArmL" + left + fur).rotationEffect(.degrees(leftTurn), anchor: at(88, 338))
                }
            }
            .scaleEffect(x: 1, y: tall, anchor: .bottom)
            .rotationEffect(.degrees(tilt), anchor: at(215, 515))
            .modifier(Lift(px: hop))
        }
    }

    /// Moves a part up by pixels of the 510 x 540 canvas, whatever size it is drawn at.
    private struct Lift: ViewModifier {
        var px: Double
        var dx = 0.0
        func body(content: Content) -> some View {
            content.visualEffect { view, proxy in view.offset(x: dx * proxy.size.height / 540, y: -px * proxy.size.height / 540) }
        }
    }

    private func shownEyes(_ t: Double) -> Eyes {
        guard autoBlink, live, eyes == .open else { return eyes }
        let c = t.truncatingRemainder(dividingBy: 3.7) - 2.9
        if c < 0 || c >= 0.18 { return .open }
        return c < 0.05 || c >= 0.13 ? .half : .closed
    }
}
