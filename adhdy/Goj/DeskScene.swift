import SwiftUI

// Sit with Mei, alive (owner: "yes", 2026-12-22). One stage stays on screen through the whole round, so
// Mei is the same cat all the way: waiting beside the desk, hopping over it and settling down on Start,
// typing, looking up when you pause, stretching and leaping back over to celebrate with you, then a
// break together. Every move is worked out from the seconds since the last change (`u`), on the
// 510 x 540 canvas of Mei's parts. Reduce Motion: each settled picture, nothing moving.

/// What is happening on the stage.
enum DeskMoment: Equatable {
    case waiting, working, paused
    /// The round is over; `glad` is false when it was stopped early (no confetti, a calm wave).
    case done(glad: Bool)
    case resting, rested

    var seated: Bool { self == .working || self == .paused }
}

/// The break's small guide: Mei does each one, the words say it.
enum BreakStep: Int, CaseIterable {
    case stretch, sip, look, shoulders
    static let seconds = 7.0

    static func at(_ u: Double) -> (step: BreakStep, into: Double) {
        let t = max(0, u)
        return (allCases[Int(t / seconds) % allCases.count], t.truncatingRemainder(dividingBy: seconds))
    }
    var words: String {
        switch self {
        case .stretch: return "Stretch your arms up high."
        case .sip: return "Have a sip of your drink."
        case .look: return "Look at something far away."
        case .shoulders: return "Let your shoulders drop."
        }
    }
}

struct DeskScene: View {
    var moment: DeskMoment
    /// Happy eyes for a moment (petted, something picked, a step done).
    var glad = false
    /// Goes up by one for a small bounce: a pick, a pet, a step done.
    var bounce = 0
    /// Opened with a round already running: Mei is seated from the start.
    var alreadySeated = false
    /// What Mei wears on Home. Floor pieces stay there.
    var wear: [String] = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.stageCovered) private var covered
    @State private var from: DeskMoment = .waiting
    @State private var since = Date()
    @State private var lively = true            // 60 frames only while something big moves

    /// Seconds after a change until everything has settled.
    private static let settles = 3.4
    /// On Start: paws on the desk. On the end: Mei lands in front of it.
    static let paws = 1.24, landing = 1.12

    private var fps: Double { lively ? 60 : moment.seated ? 10 : 30 }

    var body: some View {
        TimelineView(Beat(fps: fps, paused: reduceMotion || covered)) { line in
            let u = reduceMotion ? 100 : max(0, line.date.timeIntervalSince(since))
            picture(pose(u), at: line.date.timeIntervalSinceReferenceDate)
        }
        .keyframeAnimator(initialValue: 1.0, trigger: reduceMotion ? 0 : bounce) { view, tall in
            view.scaleEffect(x: 2 - tall, y: tall, anchor: .bottom)
        } keyframes: { _ in
            CubicKeyframe(0.95, duration: 0.09)
            CubicKeyframe(1.04, duration: 0.13)
            SpringKeyframe(1, duration: 0.4, spring: .init(response: 0.26, dampingRatio: 0.45))
        }
        .onAppear { if alreadySeated { from = .working; since = .distantPast } }
        .onChange(of: moment) { old, _ in from = old; since = Date() }
        .task(id: moment) {
            lively = true
            try? await Task.sleep(for: .seconds(Self.settles))
            if !Task.isCancelled { lively = false }
        }
        .accessibilityHidden(true)
    }

    // MARK: Where everything is

    private struct Pose {
        var x = 0.0, up = 0.0, tall = 1.0, tilt = 0.0       // Mei, canvas pixels
        var front = true                                     // before the desk, or behind it
        var act: GojHomeRig.Act = .stand
        var eyes: GojHomeRig.Eyes = .open
        var blush = false, bare = false                      // bare: no arms, the paws are on the desk
        var paws: String?, pawsUp = 0.0
        var deskX = 0.0, deskDown = 0.0, desk = 1.0          // `desk`: how solid it is
        var size = 1.0                                       // of the whole scene, from the floor
        var deskHit = 0.0                                    // the desk dips when it is landed on
        var mug: (x: Double, y: Double, tilt: Double)?       // the break's cup
    }

    private func ease(_ u: Double, _ a: Double, _ b: Double) -> Double {
        let p = min(1, max(0, (u - a) / (b - a)))
        return p * p * (3 - 2 * p)
    }
    /// 0 to 1 with a small overshoot at the end.
    private func springy(_ u: Double, _ a: Double, _ b: Double) -> Double {
        Keyframes.value(min(1, max(0, (u - a) / (b - a))), [(0, 0), (0.5, 1.12), (0.75, 0.97), (1, 1)])
    }
    /// A jump: 0 at both ends, 1 in the middle.
    private func arc(_ u: Double, _ a: Double, _ b: Double) -> Double {
        let p = (u - a) / (b - a)
        return p > 0 && p < 1 ? 4 * p * (1 - p) : 0
    }

    private static let beside = -168.0, deskAside = 150.0
    private static let small = 0.85          // beside the desk, and without it

    private func pose(_ u: Double) -> Pose {
        var p: Pose
        switch moment {
        case .waiting: p = waiting(u)
        case .working: p = from.seated || alreadySeated && u > 90 ? typing(u + 10) : sittingDown(u)
        case .paused: p = paused(u)
        case .done(let glad): p = celebrating(u, glad: glad)
        case .resting: p = resting(u)
        case .rested: p = rested(u)
        }
        if glad, u > 2 || moment == .waiting || moment.seated { p.eyes = .happy; p.blush = true }
        return p
    }

    /// Mei hops in from the side while the desk comes up, waves, then looks at the desk, at you, around.
    private func waiting(_ u: Double) -> Pose {
        var p = Pose()
        p.size = Self.small
        p.x = Self.beside - 300 * (1 - ease(u, 0.1, 0.62))
        p.up = 46 * abs(sin(min(1, max(0, (u - 0.1) / 0.52)) * 2 * .pi))
        p.tilt = 5 * (1 - ease(u, 0.3, 0.7))
        p.deskX = Self.deskAside
        p.deskDown = 330 * (1 - springy(u, 0, 0.5))
        guard u > 0.7 else { return p }
        if glad { p.act = .cheer(0); return p }
        if u < 2.4 { p.act = .wave; p.eyes = u > 1.4 ? .happy : .open; return p }
        let c = (u - 2.4).truncatingRemainder(dividingBy: 9)
        switch c {
        case 1.2..<2.3: p.eyes = .lookR
        case 3.6..<4.6: p.act = .point
        case 6.0..<7.6: p.act = .shy; p.eyes = .happy; p.blush = true
        default: break
        }
        return p
    }

    /// Start: a skip, a leap over the desk, down behind it, up again, paws on the table.
    private func sittingDown(_ u: Double) -> Pose {
        if u > 2.3 { return typing(u - 2.3) }
        var p = Pose()
        let away = from == .waiting ? Self.beside : 0
        p.size = Self.small + (1 - Self.small) * ease(u, 0.3, 1.0)
        p.deskX = from == .waiting ? Self.deskAside * (1 - ease(u, 0.2, 0.75)) : 0
        if from != .waiting { p.deskDown = 420 * (1 - springy(u, 0.1, 0.62)) }
        p.x = away * (1 - 0.3 * ease(u, 0.14, 0.38) - 0.7 * ease(u, 0.46, 0.9))
        let mid = 0.69
        if u < mid {
            p.up = 40 * arc(u, 0.14, 0.38) + 300 * ease(u, 0.46, mid)
        } else {
            // Down behind the desk, then up into the chair.
            p.front = false
            p.up = u < 0.92 ? 300 - 420 * pow((u - mid) / (0.92 - mid), 1.8) : -120 * (1 - springy(u, 0.95, 1.3))
        }
        p.tall = Keyframes.value(u / 1.5, [(0, 1), (0.07, 0.9), (0.17, 1.05), (0.27, 0.86), (0.36, 1.1), (0.46, 1.04), (0.62, 0.9), (0.76, 1.05), (1, 1)])
        p.tilt = 7 * arc(u, 0.1, 0.9)
        p.eyes = u < 0.4 ? .sparkle : u < mid ? .wide : u < 0.98 ? .squint : u < 1.55 ? .open : u < 2.0 ? .happy : .down
        p.blush = u > 1.5
        if u < mid { p.act = u > 0.44 ? .surprised : .stand }
        p.bare = u > 0.9
        if u > 1.06 {
            p.paws = "FocusPawsRest"
            p.pawsUp = 60 * (1 - ease(u, 1.06, Self.paws))
        }
        p.deskHit = 9 * arc(u, Self.paws - 0.02, Self.paws + 0.2)
        return p
    }

    private func seat(_ u: Double) -> Pose {
        var p = Pose()
        p.front = false; p.bare = true; p.paws = "FocusPawsRest"
        return p
    }

    /// Bursts of typing with a look at the screen, a blink, and once in a while a smile over it.
    private func typing(_ u: Double) -> Pose {
        var p = seat(u)
        p.eyes = .down
        guard !reduceMotion else { return p }
        let c = u.truncatingRemainder(dividingBy: 24)
        let up = c > 20.5 && c < 23
        if up { p.eyes = c < 21.4 ? .open : .happy; p.blush = c > 21.3 }
        else if u.truncatingRemainder(dividingBy: 5.3) > 5.15 { p.eyes = .closed }
        else if c > 9.6 && c < 10.8 { p.eyes = .lookR }          // a thought
        if !up, u.truncatingRemainder(dividingBy: 4) < 2.4 {
            p.paws = Int(u / 0.2) % 2 == 0 ? "FocusPawsType1" : "FocusPawsType2"
        }
        return p
    }

    /// Paused: the paws rest, Mei looks up at you, then around, in no hurry.
    private func paused(_ u: Double) -> Pose {
        var p = seat(u)
        guard !reduceMotion else { return p }
        p.up = 10 * arc(u, 0, 0.34)
        let c = u.truncatingRemainder(dividingBy: 11)
        switch c {
        case 2.4..<3.4: p.eyes = .lookL
        case 3.4..<4.4: p.eyes = .lookR
        case 6.2..<7.8: p.eyes = .half
        case 7.8..<8.0, 10.6..<10.8: p.eyes = .closed
        default: break
        }
        return p
    }

    /// The end: a big stretch at the desk, a leap over it to you, then joy (or a calm wave).
    private func celebrating(_ u: Double, glad: Bool) -> Pose {
        var p = Pose()
        let mid = 0.88
        p.size = 1 - (1 - Self.small) * ease(u, 0.62, Self.landing)
        p.deskDown = 460 * ease(u, 0.74, 1.12)
        p.desk = 1 - ease(u, 0.86, 1.1)
        if u < 0.5 {
            p.front = false; p.act = .stretch; p.eyes = .squint
            p.tall = 1 + 0.05 * ease(u, 0, 0.3)
        } else if u < mid {
            p.front = false; p.act = .surprised; p.eyes = .wide
            p.tall = 1 - 0.14 * arc(u, 0.48, 0.72)
            p.up = 320 * ease(u, 0.64, mid)
        } else if u < Self.landing {
            p.act = .surprised; p.eyes = .happy
            p.up = 320 * (1 - pow((u - mid) / (Self.landing - mid), 1.8))
        } else {
            let v = u - Self.landing
            p.tall = Keyframes.value(v / 0.6, [(0, 0.8), (0.3, 1.08), (0.6, 0.97), (1, 1)])
            p.eyes = .happy; p.blush = true
            if !glad {
                p.act = v < 2.2 ? .wave : .stand
                p.eyes = v < 2.2 || v.truncatingRemainder(dividingBy: 6) > 4.8 ? .happy : .open
                p.blush = v < 2.2
            } else {
                switch v {
                case ..<0.42: p.act = .cheer(0)
                case ..<0.95: p.act = .stand; p.eyes = .down; p.blush = false       // at the card below
                case ..<3.0: p.act = .dance
                default:
                    let c = (v - 3.0).truncatingRemainder(dividingBy: 9)
                    p.act = c < 2.2 ? .proud : c < 4 ? .cheer(1) : c < 6.4 ? .stand : .shy
                    p.eyes = c < 4 ? .happy : c < 6.4 ? .open : .happy
                    p.blush = c >= 2.2 && c < 4 || c >= 6.4
                }
            }
        }
        return p
    }

    /// The break: a stretch, a sip from the cup, a look far away, shoulders down. Then again.
    private func resting(_ u: Double) -> Pose {
        var p = Pose()
        p.desk = 0
        p.size = Self.small
        let floor = (x: 420.0, y: 478.0)
        p.mug = (floor.x, floor.y - 300 * (1 - springy(u, 0.1, 0.5)), 0)
        guard !reduceMotion else { p.act = .stretch; return p }
        let (step, v) = BreakStep.at(u - 0.6)
        guard u > 0.6 else { p.eyes = .happy; return p }
        switch step {
        case .stretch:
            p.act = v < 6.2 ? .stretch : .stand
            p.eyes = v < 6.2 ? .squint : .open
            p.tilt = 7 * sin(v / 3.1 * .pi) * ease(v, 0.2, 0.9) * (1 - ease(v, 5.6, 6.2))
        case .sip:
            // The cup comes up to the mouth twice.
            let k = ease(v, 0.4, 1.0) * (1 - ease(v, 5.4, 6.0))
            let drink = ease(v, 1.2, 1.6) * (1 - ease(v, 2.7, 3.1)) + ease(v, 3.6, 4.0) * (1 - ease(v, 4.9, 5.3))
            p.act = v > 0.5 && v < 5.9 ? .shy : .stand
            p.eyes = drink > 0.5 ? .happy : v < 0.9 ? .down : .open
            p.blush = drink > 0.5
            p.mug = (floor.x + (228 - floor.x) * k, floor.y + (322 - 14 * drink - floor.y) * k - 60 * sin(k * .pi), -22 * drink)
        case .look:
            p.eyes = v < 3.4 ? .lookR : v < 6.4 ? .lookL : .open
            p.tilt = v < 3.4 ? 2.5 * ease(v, 0, 0.8) : 2.5 - 5 * ease(v, 3.4, 4.2) + 2.5 * ease(v, 6.2, 7)
        case .shoulders:
            let down = ease(v, 1.0, 2.6) * (1 - ease(v, 6.2, 6.9))
            p.tall = 1 + 0.035 * ease(v, 0, 1.0) * (1 - ease(v, 1.0, 2.6)) - 0.045 * down
            p.eyes = down > 0.6 ? .closed : .half
        }
        return p
    }

    /// The break is over: a small jump and a wave.
    private func rested(_ u: Double) -> Pose {
        var p = Pose()
        p.desk = 0
        p.size = Self.small
        p.mug = (420, 478, 0)
        p.up = 60 * arc(u, 0.05, 0.4)
        p.act = u < 0.45 ? .surprised : u < 2.6 ? .wave : .stand
        p.eyes = u < 0.45 ? .wide : u < 2.6 || u.truncatingRemainder(dividingBy: 5) > 4 ? .happy : .open
        p.blush = u > 0.45 && u < 2.6
        return p
    }

    // MARK: Drawing

    private func picture(_ p: Pose, at t: Double) -> some View {
        GeometryReader { g in
            let k = g.size.height / 540
            ZStack {
                if !p.front { mei(p, k) }
                if p.desk > 0 {
                    let steam = reduceMotion || Int(t / 0.7) % 2 == 0 ? "FocusSteam1" : "FocusSteam2"
                    ZStack {
                        layer("FocusDesk")
                        layer(steam).opacity(0.9)
                        if let paws = p.paws { layer(paws + GojCoat.current.suffix).offset(y: -p.pawsUp * k) }
                    }
                    .frame(width: 510 * k, height: 540 * k)
                    .offset(x: p.deskX * k, y: (p.deskDown + p.deskHit) * k)
                    .opacity(p.desk)
                }
                if p.front { mei(p, k) }
                if let mug = p.mug {
                    MeiMug()
                        .scaleEffect(k * 1.25)
                        .rotationEffect(.degrees(mug.tilt))
                        .position(x: g.size.width / 2 + (mug.x - 255) * k, y: mug.y * k)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
            .scaleEffect(p.size, anchor: .bottom)
        }
    }

    private func layer(_ name: String) -> some View { Image(name).resizable().scaledToFit() }

    @ViewBuilder private func mei(_ p: Pose, _ k: Double) -> some View {
        // The shadow stays on the floor and gets smaller as Mei goes up.
        if p.front {
            layer("HomeRigShadow")
                .frame(width: 510 * k, height: 540 * k)
                .scaleEffect(max(0.3, 1 - p.up / 420), anchor: UnitPoint(x: 215.0 / 510, y: 520.0 / 540))
                .offset(x: p.x * k)
        }
        GojHomeRig(eyes: p.eyes, act: p.act, wear: wear, happy: p.blush, moving: !reduceMotion, autoBlink: p.eyes == .open,
                   noArms: p.bare, blush: p.blush, shadow: false)
            .frame(width: 510 * k, height: 540 * k)
            .compositingGroup()
            .scaleEffect(x: 2 - p.tall, y: p.tall, anchor: .bottom)
            .rotationEffect(.degrees(p.tilt), anchor: UnitPoint(x: 215.0 / 510, y: 515.0 / 540))
            .offset(x: p.x * k, y: -p.up * k)
    }
}

/// The desk's cup on its own, in the same drawing: 80 x 80 canvas pixels.
struct MeiMug: View {
    private let ink = Color(hex: 0x111111)

    var body: some View {
        ZStack {
            Ellipse().stroke(ink, lineWidth: 9).frame(width: 26, height: 26).position(x: 63, y: 48)
            Ellipse().stroke(.white, lineWidth: 5).frame(width: 26, height: 26).position(x: 63, y: 48)
            UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 13, bottomTrailingRadius: 13, topTrailingRadius: 3)
                .fill(.white)
                .overlay(alignment: .top) { Color(hex: 0xA9BBF8).frame(height: 9).offset(y: 16) }
                .overlay(alignment: .trailing) { Capsule().fill(Color(hex: 0xE5E9F6)).frame(width: 5, height: 32).padding(.trailing, 6) }
                .overlay { Image(systemName: "heart.fill").font(.system(size: 14)).foregroundStyle(Color(hex: 0xFF9DBB)).offset(y: 12) }
                .overlay { UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 13, bottomTrailingRadius: 13, topTrailingRadius: 3).stroke(ink, lineWidth: 4) }
                .frame(width: 52, height: 54)
                .position(x: 37, y: 49)
            Ellipse().fill(.white).overlay(Ellipse().fill(Color(hex: 0xB98B62)).padding(.horizontal, 6).padding(.vertical, 3))
                .overlay(Ellipse().stroke(ink, lineWidth: 4))
                .frame(width: 52, height: 14)
                .position(x: 37, y: 22)
        }
        .frame(width: 80, height: 80)
    }
}
