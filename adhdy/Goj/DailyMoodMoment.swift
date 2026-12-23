import SwiftUI
import UIKit

/// The day's first mood check-in as a whole moment (2026-12-23). When it opens is decided in `DailyMood`.
///
/// 1. The opening logo ducks and Mei springs out of it (or Mei comes up from Home), lands with dust, and
///    yawns or waves while "How do you feel today?" pops in letter by letter.
/// 2. Six faces spring up one after another. Each has its own small life; Mei looks at them, gets shy,
///    waves. A finger sliding over them: the face swells, its neighbours lean away, the sky takes its
///    colour and Mei copies it.
/// 3. The pick: the face is pressed flat, bursts, and that mood's own world opens out of it. Mei answers
///    with moves and one short line, different for every mood. Great is the only one with confetti;
///    Stressed and Sad are slow, soft and close.
/// 4. The world gathers itself back into the face, which flies to its place beside "Today" while Mei
///    hops back to Home. Nothing fades away: what you picked is what you see on Home.
///
/// Drawn like "First tick": one `Beat` at 60 fps, every piece a function of time, plus real springs for
/// what follows a finger (`MoodSprings`). Vibration only, no sounds (owner's rule for touching Mei).
/// A tap hurries it along, "Not now" is there from the start. Reduce Motion: still pictures that fade.
struct DailyMoodView: View {
    var show: DailyMoodShow
    /// Clothes, so Mei is the same Mei when Home takes over.
    var worn: [OutfitID] = []
    /// The picture of the one small thing left at the end of Distracted: the next habit's.
    var nextIcon: String? = nil
    /// Saves the pick at once, so closing the app right after is fine.
    var save: (Mood) -> Void
    /// The end, with what was picked (nil = "Not now").
    var onDone: (Mood?) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title3) private var type: CGFloat = 1
    @State private var began = Date()
    @State private var hurried = 0.0             // seconds jumped over before the pick
    @State private var hover: Mood?
    @State private var hoverAt = Date.distantPast
    @State private var restAt = Date()           // when Mei was last left alone
    @State private var pettedAt: Date?
    @State private var hearts = 0
    @State private var picked: Mood?
    @State private var pickedAt = Date.distantPast
    @State private var hurriedPick = 0.0
    @State private var held = 0.0
    @State private var skippedAt: Date?
    @State private var over = false
    @State private var felt: Set<Int> = []
    @State private var springs = MoodSprings()
    @State private var veil = 0.0                // Reduce Motion fades by it

    var body: some View {
        GeometryReader { geo in
            let full = CGSize(width: geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing,
                              height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
            let plan = MoodLayout(size: full, top: geo.safeAreaInsets.top, bottom: geo.safeAreaInsets.bottom, type: type)
            TimelineView(Beat(fps: 60, paused: over || reduceMotion)) { tl in
                let clock = moment(at: tl.date)
                let _ = springs.step(to: tl.date, clock: clock, plan: plan, show: show, still: reduceMotion)
                MoodScene(plan: plan, c: clock, springs: springs, show: show, worn: worn,
                          nextIcon: nextIcon ?? "icon-checklist", hearts: hearts)
                    .onChange(of: tl.date) { tick(clock) }
            }
            .frame(width: full.width, height: full.height)
            .contentShape(Rectangle())
            .gesture(touch(plan))
            .overlay(alignment: .topTrailing) { notNow(plan) }
            .overlay(alignment: .topLeading) { spoken(plan) }
            .offset(x: -geo.safeAreaInsets.leading, y: -geo.safeAreaInsets.top)
        }
        // Empty the moment Home takes over: a closing cover slides down with whatever is still in it.
        .opacity(over ? 0 : reduceMotion ? veil : 1)
        .onAppear(perform: start)
        .onDisappear { over = true }
        #if DEBUG
        .onReceive(NotificationCenter.default.publisher(for: Self.filmTap)) { _ in
            aim(filmMood)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { pick(filmMood) }
        }
        #endif
    }

    // MARK: The clock

    private func moment(at now: Date) -> MoodClock {
        if reduceMotion {
            return MoodClock(t: 3, wait: 0, hover: picked == nil ? hover : nil, hoverFor: 1, pet: nil, pick: picked,
                             r: picked?.settled ?? 0, q: 0, skipping: false, still: true, morning: false)
        }
        let t = max(0, now.timeIntervalSince(began) + hurried)
        let r = picked == nil ? 0 : max(0, now.timeIntervalSince(pickedAt) + hurriedPick)
        var q = 0.0
        if let picked { q = max(0, min(1, (r - picked.leaves) / MoodClock.leaving)) }
        if let skippedAt { q = max(0, min(1, now.timeIntervalSince(skippedAt) / MoodClock.skipping)) }
        return MoodClock(t: t, wait: max(0, min(t - MoodClock.ready, now.timeIntervalSince(restAt))),
                         hover: hover, hoverFor: now.timeIntervalSince(hoverAt), held: held,
                         pet: pettedAt.map { now.timeIntervalSince($0) }.flatMap { $0 < 1.5 ? $0 : nil },
                         pick: picked, r: r, q: q, skipping: skippedAt != nil, still: false, morning: Self.morning)
    }

    private static let morning = Calendar.current.component(.hour, from: Date()) < 11

    private func start() {
        began = Date()
        restAt = began.addingTimeInterval(MoodClock.ready)
        Haptics.prepareType()
        UIAccessibility.post(notification: .screenChanged, argument: nil)
        if reduceMotion { withAnimation(.easeOut(duration: 0.35)) { veil = 1 } }
        #if DEBUG
        film()
        #endif
    }

    /// Vibration at each touch, and the end.
    private func tick(_ c: MoodClock) {
        guard !over, !reduceMotion else { return }
        for (i, cue) in c.cues.enumerated() where cue.now >= cue.at && cue.now < cue.at + 0.3 {
            let id = (c.pick == nil ? 0 : 100) + i
            guard felt.insert(id).inserted else { continue }
            switch cue.feel {
            case .firm: Haptics.typeTick(); Haptics.prepareType()
            case .soft: Haptics.slice()
            case .purr: Haptics.purr()
            }
        }
        if c.q >= 1 { finish() }
    }

    private func finish() {
        guard !over else { return }
        over = true
        onDone(picked)
    }

    // MARK: Touch

    /// One finger for everything: slide over the faces and let go, tap a face, pet Mei, or hurry it along.
    private func touch(_ plan: MoodLayout) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { drag in
                guard picked == nil, skippedAt == nil, isReady else { return }
                aim(plan.face(at: drag.location))
            }
            .onEnded { drag in
                guard skippedAt == nil else { return }
                if let picked {                                      // hurries Mei's answer
                    let r = Date().timeIntervalSince(pickedAt) + hurriedPick
                    if !reduceMotion, r > 0.7, r < picked.leaves { hurriedPick += picked.leaves - r }
                } else if !isReady {
                    let t = Date().timeIntervalSince(began) + hurried
                    if t > 0.25 { hurried += MoodClock.ready - t; restAt = Date() }
                } else if let hover {
                    pick(hover)
                } else if plan.meiBox.contains(drag.location), abs(drag.translation.width) < 20 {
                    pet()
                }
            }
    }

    private var isReady: Bool { reduceMotion || Date().timeIntervalSince(began) + hurried >= MoodClock.ready }

    private func aim(_ m: Mood?) {
        guard m != hover else { return }
        let change = {
            hover = m
            hoverAt = Date()
            restAt = Date()
            pettedAt = nil
        }
        if reduceMotion { withAnimation(.easeInOut(duration: 0.2), change) } else { change() }
        if m != nil { Haptics.typeTick(); Haptics.prepareType(); springs.nudge() }
    }

    private func pet() {
        Haptics.purr()
        hearts += 1
        pettedAt = Date()
        restAt = Date().addingTimeInterval(1.5)
        springs.nudge()
    }

    private func pick(_ m: Mood) {
        guard picked == nil, skippedAt == nil else { return }
        save(m)
        UIAccessibility.post(notification: .announcement, argument: "\(m.label). \(m.line)")
        guard !reduceMotion else {
            Haptics.typeTick()
            withAnimation(.easeInOut(duration: 0.45)) { picked = m; hover = nil }
            leaveStill(after: 2.8)
            return
        }
        // The finger's own touch is the press; the burst comes a moment later (`cues`).
        held = hover == m ? min(5, Date().timeIntervalSince(hoverAt)) : 0
        picked = m
        pickedAt = Date()
        pettedAt = nil
        hover = nil
    }

    private func leaveStill(after wait: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            withAnimation(.easeInOut(duration: 0.4)) { veil = 0 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { finish() }
        }
    }

    // MARK: "Not now", and what VoiceOver reads

    private func notNow(_ plan: MoodLayout) -> some View {
        Button {
            guard picked == nil, skippedAt == nil else { return }
            Haptics.tap()
            hover = nil
            if reduceMotion { leaveStill(after: 0) } else { skippedAt = Date() }
        } label: {
            Text("Not now")
                .font(Theme.font(16, .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(Capsule().fill(.white.opacity(0.22)))
        }
        .buttonStyle(PressScale())
        .padding(.top, plan.top + 8)
        .padding(.trailing, 18)
        .opacity(picked == nil && skippedAt == nil ? 1 : 0)
        .animation(.easeOut(duration: 0.18), value: picked)
        .animation(.easeOut(duration: 0.18), value: skippedAt)
        .allowsHitTesting(picked == nil && skippedAt == nil)
        .accessibilityHidden(picked != nil || skippedAt != nil)
        .accessibilityHint("Closes. You can check in later from the face beside Today")
    }

    private func spoken(_ plan: MoodLayout) -> some View {
        ZStack(alignment: .topLeading) {
            if picked == nil && skippedAt == nil {
                Color.clear
                    .frame(width: plan.size.width - 40, height: plan.titleHeight)
                    .accessibilityElement()
                    .accessibilityLabel("How do you feel today?")
                    .accessibilityAddTraits(.isHeader)
                    .accessibilitySortPriority(2)
                    .position(x: plan.size.width / 2, y: plan.titleY)
                ForEach(Mood.allCases) { m in
                    Color.clear
                        .frame(width: plan.cell, height: plan.rowHeight)
                        .accessibilityElement()
                        .accessibilityLabel(m.label)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { pick(m) }
                        .accessibilitySortPriority(1)
                        .position(x: plan.spot(m).x, y: plan.spot(m).y + plan.rowHeight / 2 - plan.face / 2)
                }
            } else if let picked {
                Color.clear
                    .accessibilityElement()
                    .accessibilityLabel(picked.line)
            }
        }
        .frame(width: plan.size.width, height: plan.size.height)
        .allowsHitTesting(false)
    }

    #if DEBUG
    /// `-debug.play mood`, then cues: slide over all six, pick `-debug.moodPick Sad` (default Sparky).
    /// `-debug.play moodskip`: the cue is "Not now".
    static let filmTap = Notification.Name("debug.dailyMoodTap")
    private var filmMood: Mood { Mood(rawValue: UserDefaults.standard.string(forKey: "debug.moodPick") ?? "") ?? .sparky }
    private func film() {
        guard let name = FilmCue.name, name == "mood" || name == "moodskip" || name == "moodtap" else { return }
        let want = filmMood
        FilmCue.wait {
            if name == "moodskip" { skippedAt = Date(); return }
            if name == "moodtap" { aim(want); DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { pick(want) }; return }
            let round = Mood.allCases.filter { $0 != want } + [want]
            for (i, m) in round.enumerated() { DispatchQueue.main.asyncAfter(deadline: .now() + 0.42 * Double(i)) { aim(m) } }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42 * Double(round.count) + 0.2) { pick(want) }
        }
    }
    #endif
}

// MARK: - Time

/// Where the moment is: `t` since it opened, `r` since the pick, `q` 0 to 1 while it goes home.
struct MoodClock {
    var t: Double
    var wait: Double            // how long Mei has been left alone
    var hover: Mood?
    var hoverFor: Double
    var held = 0.0              // how long the finger was on the picked face
    var pet: Double?
    var pick: Mood?
    var r: Double
    var q: Double
    var skipping: Bool
    var still: Bool
    var morning: Bool

    static let land = 0.70          // Mei's feet touch down
    static let title = 0.74
    static let faces = 0.98, step = 0.07
    static let ready = 1.5          // the faces take a finger
    static let leaving = 0.86, skipping = 0.70

    enum Feel { case firm, soft, purr }
    struct Cue { var now: Double; var at: Double; var feel: Feel }

    /// Everything that is felt, in order.
    var cues: [Cue] {
        guard let pick else {
            return [Cue(now: t, at: Self.land, feel: .firm)]
                + (0..<6).map { Cue(now: t, at: Self.faces + 0.13 + Self.step * Double($0), feel: .soft) }
        }
        let own: [(Double, Feel)]
        switch pick {
        case .sparky: own = [(0.12, .firm), (0.36, .firm), (0.82, .firm), (1.22, .firm)]
        case .okay: own = [(0.12, .firm), (0.58, .soft), (1.0, .soft)]
        case .foggy: own = [(0.12, .firm), (0.86, .soft), (1.5, .soft)]
        case .scattered: own = [(0.12, .firm), (0.40, .soft), (0.60, .soft), (0.80, .soft), (1.34, .firm)]
        case .stressed: own = [(0.12, .soft), (1.02, .purr)]
        case .sad: own = [(0.12, .soft), (1.0, .purr)]
        }
        return own.map { Cue(now: r, at: $0.0, feel: $0.1) }
            + [Cue(now: r, at: pick.leaves + Self.leaving * 0.97, feel: pick.isHard ? .soft : .firm)]
    }
}

extension Mood {
    /// Stressed and Sad: nothing loud, no paws in the words.
    var isHard: Bool { self == .stressed || self == .sad }
    /// Seconds after the pick when the moment starts to go home.
    var leaves: Double {
        switch self {
        case .sparky: return 1.95
        case .okay: return 1.85
        case .foggy: return 2.2
        case .scattered: return 2.15
        case .stressed: return 2.3
        case .sad: return 2.35
        }
    }
    /// What Mei does on Home right after.
    var homeFace: GojPet.Face {
        switch self {
        case .sparky, .scattered: return .happy
        case .okay: return .wink
        case .foggy: return .rest
        case .stressed: return .happy
        case .sad: return .miss
        }
    }
    /// The instant Reduce Motion shows.
    var settled: Double {
        switch self {
        case .sparky: return 1.5
        case .okay: return 1.2
        case .foggy, .scattered: return 1.7
        case .stressed: return 1.9
        case .sad: return 1.5
        }
    }
    /// Its colour in the blue sky. Distracted's own yellow turns grey on blue, so it is a pale light.
    fileprivate var sky: Color { self == .scattered ? Color(hex: 0xD6E4FF) : color }
    /// The world that opens out of the face: pale, so the words read dark on it.
    fileprivate var world: [Color] {
        let c: [UInt32]
        switch self {
        case .sparky: c = [0xF3FAFF, 0xC9E6FF, 0x8DC3FF]
        case .okay: c = [0xF1FCF7, 0xCBF0E1, 0x97D9CF]
        case .foggy: c = [0xD9D3F7, 0xC3BDF2, 0xA6A2EA]
        case .scattered: c = [0xFFFDF6, 0xFFF3D6, 0xD9E1FE]
        case .stressed: c = [0xFFF2EE, 0xFFDDD5, 0xF3C1BC]
        case .sad: c = [0xD3DDF8, 0xB9C8F1, 0x97ABE2]
        }
        return c.map { Color(hex: $0) }
    }
}

// MARK: - Places

/// Where everything stands, for any phone and text size.
struct MoodLayout: Equatable {
    var size: CGSize
    var top: CGFloat
    var bottom: CGFloat
    /// How much bigger the person's text is.
    var type: CGFloat = 1

    var small: Bool { size.height < 700 }
    private var w: CGFloat { size.width }
    private var h: CGFloat { size.height }

    static let title = ["How do you", "feel today?"]
    var titleSize: CGFloat { (small ? 29 : 36) * min(type, 1.3) }
    var titleHeight: CGFloat { titleSize * 1.16 * 2 }
    /// On a small phone the words start beside "Not now", not under it.
    var titleY: CGFloat { top + (small ? 50 : 66) + titleHeight / 2 }

    /// Six faces, two rows of three.
    var gridWidth: CGFloat { min(w - 24, 440) }
    var cell: CGFloat { gridWidth / 3 }
    var face: CGFloat { min(94, cell * 0.76, h * 0.108) }
    var labelSize: CGFloat { 16 * min(type, 1.35) }
    var rowHeight: CGFloat { face * 338 / 330 + labelSize * 1.3 + (small ? 12 : 24) }
    var gridTop: CGFloat { h - bottom - (small ? 4 : 14) - rowHeight * 2 }
    func spot(_ m: Mood) -> CGPoint {
        let i = Mood.allCases.firstIndex(of: m) ?? 0
        return CGPoint(x: (w - gridWidth) / 2 + cell * (CGFloat(i % 3) + 0.5), y: gridTop + rowHeight * CGFloat(i / 3) + face / 2)
    }
    /// The face under a finger; nothing well outside them.
    func face(at p: CGPoint) -> Mood? {
        guard p.y > gridTop - 16 else { return nil }
        let near = Mood.allCases.min { dist(p, $0) < dist(p, $1) }
        return near.flatMap { dist(p, $0) < max(cell * 0.72, rowHeight * 0.72) ? $0 : nil }
    }
    private func dist(_ p: CGPoint, _ m: Mood) -> CGFloat {
        let s = spot(m)
        return hypot(p.x - s.x, p.y - s.y - labelSize * 0.6)
    }

    /// Mei's feet and width while asking, and while answering.
    var feet: CGPoint { CGPoint(x: w / 2, y: gridTop - (small ? 12 : 30)) }
    var meiWidth: CGFloat { min(272, max(90, (feet.y - titleY - titleHeight / 2 - 8) / 0.93 * 510 / 540)) }
    var meiBox: CGRect { CGRect(x: feet.x - meiWidth * 0.4, y: feet.y - meiWidth, width: meiWidth * 0.8, height: meiWidth * 1.04) }
    var answerFeet: CGPoint { CGPoint(x: w / 2, y: h * (small ? 0.56 : 0.57)) }
    var answerWidth: CGFloat { min(286, (answerFeet.y - top - (small ? 60 : 96)) / 1.0 * 510 / 540) }

    var lineSize: CGFloat { min((small ? 24 : 28) * min(type, 1.3), w * 0.092) }
    func lineHeight(_ rows: Int) -> CGFloat { lineSize * 1.24 * CGFloat(rows) }
    /// Mei's words under the feet, the picked face under them.
    func lineY(_ rows: Int) -> CGFloat { answerFeet.y + (small ? 22 : 40) + lineHeight(rows) / 2 }
    func badge(_ rows: Int) -> CGPoint {
        CGPoint(x: w / 2, y: min(lineY(rows) + lineHeight(rows) / 2 + (small ? 16 : 34) + face * 0.62, h - bottom - face * 0.66))
    }

    /// "I'm sorry. I'm here with you." is two short lines, not one long one.
    static func rows(_ line: String) -> [String] {
        guard line.count > 18 else { return [line] }
        if let cut = line.range(of: ". ") ?? line.range(of: "! ") {
            return [String(line[..<cut.upperBound]).trimmingCharacters(in: .whitespaces), String(line[cut.upperBound...])]
        }
        return BalancedLines.split(line, maxPerLine: max(12, line.count * 6 / 10)).components(separatedBy: "\n")
    }
}

// MARK: - Curves

private enum E {
    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func inCubic(_ x: Double) -> Double { x * x * x }
    static func inOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func outQuart(_ x: Double) -> Double { 1 - pow(1 - x, 4) }
    static func outBack(_ x: Double, _ c: Double = 1.70158) -> Double { x <= 0 ? 0 : 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2) }
    static func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { sin(seg(t, a, b) * .pi) }
    /// Rings from 1 to 0 after `at`.
    static func ring(_ t: Double, _ at: Double, _ hz: Double, _ decay: Double) -> Double {
        t < at ? 0 : exp(-decay * (t - at)) * cos(2 * .pi * hz * (t - at))
    }
    /// Springs from 0 to 1 after `at`.
    static func spring(_ t: Double, _ at: Double, _ hz: Double, _ decay: Double) -> Double {
        t < at ? 0 : 1 - exp(-decay * (t - at)) * cos(2 * .pi * hz * (t - at))
    }
    /// 1 between `a` and `b`, easing in and out.
    static func hold(_ t: Double, _ a: Double, _ b: Double, _ ease: Double = 0.3) -> Double {
        inOut(seg(t, a, a + ease)) * (1 - inOut(seg(t, b - ease, b)))
    }
    static func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
    /// A jump of `high` from `a` to `b`.
    static func jump(_ t: Double, _ a: Double, _ b: Double, _ high: Double) -> Double {
        let p = seg(t, a, b)
        return high * 4 * p * (1 - p)
    }
    /// A paw swinging up from hanging at `a` (a little too far, then back) and down again before `b`.
    static func swing(_ t: Double, _ a: Double, _ b: Double, from: Double) -> Double {
        let up = Keyframes.value(seg(t, a, a + 0.3), [(0, 0), (0.6, 1.1), (0.82, 0.97), (1, 1)])
        return from * (1 - up + pow(seg(t, b - 0.18, b), 2))
    }
    static func rand(_ i: Int) -> (Double, Double, Double) {
        func h(_ n: Int) -> Double { let x = sin(Double(n) * 12.9898) * 43758.5453; return x - floor(x) }
        return (h(i * 3 + 1), h(i * 3 + 2), h(i * 3 + 3))
    }
}

// MARK: - Mei at one instant

private let far = 1e6

private struct MoodMei {
    var height = 0.0, sx = 1.0, sy = 1.0, tilt = 0.0, x = 0.0, grow = 1.0
    var armL = "Down", armLTurn = 0.0, armR = "Arm", armRTurn = 0.0
    var over = false                        // the left paw is in front of the face
    var earL = 0.0, earR = 0.0, tail = 0.0
    var eyes = "Open", mouth = "Small"
    var blush = 0.0

    /// The numbers that must never jump from one frame to the next.
    var joints: [Double] {
        get { [height, sx, sy, tilt, x, grow, earL, earR, tail, blush] }
        set { height = newValue[0]; sx = newValue[1]; sy = newValue[2]; tilt = newValue[3]; x = newValue[4]; grow = newValue[5]
              earL = newValue[6]; earR = newValue[7]; tail = newValue[8]; blush = max(0, newValue[9]) }
    }

    init(_ c: MoodClock) {
        let t = c.t
        armRTurn = 2.5 * sin(t * 2 * .pi / 3.3)
        tail = 4 * sin(t * 2 * .pi / 2.6)
        if let pick = c.pick { answer(pick, c.r, c.held) } else if t < MoodClock.ready { arrive(t, c.morning) }
        else if let u = c.pet { petted(u) }
        else if let hover = c.hover { copy(hover, c.hoverFor, t) }
        else { alone(c.wait) }
        if c.still { height = 0; armRTurn = armR == "Arm" ? 0 : armRTurn; tail = 0 }
        if c.q > 0 { goHome(c.q, waved: c.skipping) }
    }

    private mutating func blink(_ t: Double, _ times: [Double]) {
        for a in times where t >= a && t < a + 0.16 { eyes = t < a + 0.04 || t >= a + 0.12 ? "Half" : "Closed" }
    }
    private mutating func squash(_ k: Double) { sy *= 1 - k; sx *= 1 + k * 0.85 }

    // Out of the logo, or up from Home; then a yawn before eleven, a wave after.
    private mutating func arrive(_ t: Double, _ morning: Bool) {
        let air = E.seg(t, 0.12, MoodClock.land)
        if t < MoodClock.land {
            let stretch = air < 0.45 ? 0.15 * sin(air / 0.45 * .pi / 2) : 0.09 * air
            sy *= 1 + stretch; sx *= 1 - stretch * 0.6
            tilt = -7 * sin(air * .pi)
            eyes = "Wide"; mouth = "O"
            if t > 0.2 { armL = "Up"; armLTurn = 8 * sin(t * 30) ; armR = "ArmHigh"; armRTurn = 6 * sin(t * 26) }
            return
        }
        squash(0.20 * E.ring(t, MoodClock.land, 2.4, 7))
        if morning {
            armL = "Yawn"; over = true; mouth = "Yawn"
            armLTurn = E.swing(t, 0.80, MoodClock.ready + 0.1, from: 38)
            eyes = "Squint"
            sy *= 1 + 0.045 * E.bump(t, 0.85, 1.45)
            tilt = -2.5 * E.bump(t, 0.85, 1.45)
        } else {
            eyes = "Happy"; mouth = "Open"
            armL = "Up"
            armLTurn = E.swing(t, 0.76, MoodClock.ready, from: -60) + 15 * E.bump(t, 0.95, 1.45) * sin((t - 0.95) * 2 * .pi * 2.6)
            tilt = 4 * E.bump(t, 0.85, 1.5) * sin((t - 0.85) * 2 * .pi * 1.4)
        }
    }

    /// Nobody touches: a ten second round. A look at the faces, at you, a shy blush, a look around, a
    /// bounce with a wave.
    private mutating func alone(_ wait: Double) {
        let u = wait.truncatingRemainder(dividingBy: 10)
        sy *= 1 + 0.013 * sin(wait * 2 * .pi * 0.45)
        let shy = E.hold(u, 3.1, 5.3, 0.4), keen = E.hold(u, 7.9, 9.4, 0.25), look = E.hold(u, 0.35, 1.75, 0.3)
        tilt = 2.5 * look * sin((u - 0.35) * 2 * .pi * 0.7) + shy * (2 + 3 * sin((u - 3.1) * 2 * .pi * 0.85)) + keen * 3 * sin((u - 7.9) * 2 * .pi * 1.6)
        squash(0.03 * shy)
        for (a, high) in [(8.05, 24.0), (8.53, 15.0)] {
            height += E.jump(u, a, a + 0.36, high)
            squash(0.05 * E.bump(u, a - 0.14, a) + 0.07 * E.ring(u, a + 0.36, 2.8, 9))
        }
        blush = shy + 0.6 * keen
        tail += 6 * shy * sin(u * 2 * .pi * 1.1) + 9 * keen * sin(u * 2 * .pi * 2.2)
        earL = 6 * shy; earR = -6 * shy
        for (a, left) in [(2.2, true), (6.1, false), (6.28, false), (9.6, true)] {
            let f = 11 * E.bump(u, a, a + 0.13)
            if left { earL += f } else { earR += f }
        }
        if u >= 3.2 && u < 5.2 { armL = "Yawn"; over = true; armLTurn = E.swing(u, 3.2, 5.2, from: -38) + 2 * sin(u * 2 * .pi * 1.7) }
        else if u >= 7.95 && u < 9.35 { armL = "Up"; armLTurn = E.swing(u, 7.95, 9.35, from: -60) + 14 * keen * sin((u - 7.95) * 2 * .pi * 2.4) }
        switch u {
        case ..<0.35: break
        case ..<1.75: eyes = "Down"
        case ..<3.25: eyes = "Open"
        case ..<5.05: eyes = "Happy"; mouth = "W"
        case ..<5.6: eyes = "Open"; mouth = "W"
        case ..<6.4: eyes = "LookL"
        case ..<7.2: eyes = "LookR"
        case ..<7.9: eyes = "Down"
        case ..<9.4: eyes = "Sparkle"; mouth = "Open"
        default: break
        }
        blink(u, [0.28, 1.72, 2.6, 5.55, 7.15, 9.42])
    }

    private mutating func petted(_ u: Double) {
        eyes = "Happy"; mouth = "W"; blush = E.hold(u, 0, 1.5, 0.2)
        height = E.jump(u, 0.05, 0.42, 20)
        squash(0.09 * E.ring(u, 0.42, 2.8, 8))
        tail += 9 * sin(u * 2 * .pi * 2.4)
        tilt = 3 * sin(u * 2 * .pi * 1.3)
    }

    /// Mei tries on the face under the finger. `u` seconds since it got there.
    private mutating func copy(_ m: Mood, _ u: Double, _ t: Double) {
        squash(0.07 * E.ring(u, 0, 3, 9))
        switch m {
        case .sparky:
            armL = "Up"; armLTurn = E.swing(u, 0, far, from: -60) + 12 * sin(u * 2 * .pi * 2.5)
            armR = "ArmHigh"; armRTurn = E.swing(u, 0, far, from: 34) + 9 * sin(u * 2 * .pi * 2.5 + 1)
            eyes = "Sparkle"; mouth = "Open"
            height = 16 * abs(sin(u * 2 * .pi * 1.25))
            tail += 10 * sin(u * 2 * .pi * 2.4)
        case .okay:
            armL = "Hip"; armLTurn = E.swing(u, 0, far, from: -22)
            eyes = "Happy"; mouth = "W"
            tilt = 3 * sin(u * 2 * .pi * 0.6)
        case .foggy:
            eyes = u < 0.12 ? "Half" : "Closed"; mouth = "W"
            tilt = 6 * E.outCubic(E.seg(u, 0, 0.9)) + 2 * sin(u * 2 * .pi * 0.35)
            squash(0.05 * E.outCubic(E.seg(u, 0, 0.6)) + 0.014 * sin(u * 2 * .pi * 0.4))
            earL = -7; earR = 7
        case .scattered:
            eyes = Int(u / 0.32) % 2 == 0 ? "LookR" : "LookL"; mouth = "O"
            tilt = 4 * sin(u * 2 * .pi * 0.78)
            earL = 6 * sin(u * 9); earR = 6 * sin(u * 11)
        case .stressed:
            eyes = "Squint"; mouth = "Sad"
            x = 1.4 * sin(u * 2 * .pi * 9)
            squash(0.045 * E.outCubic(E.seg(u, 0, 0.3)))
            earL = -12; earR = 12
        case .sad:
            eyes = "Down"; mouth = "Sad"
            tilt = -4 * E.outCubic(E.seg(u, 0, 0.6))
            squash(0.04 * E.outCubic(E.seg(u, 0, 0.6)) + 0.01 * sin(u * 2 * .pi * 0.4))
            earL = -14; earR = 14; tail *= 0.3
        }
    }

    /// Mei's answer to the pick. `r` seconds since the tap.
    private mutating func answer(_ m: Mood, _ r: Double, _ held: Double) {
        let end = m.leaves, up = r + held        // arms already up under the finger stay up
        switch m {
        case .sparky:
            // Crouch, a leap with both paws up, a second hop, then a happy sway.
            squash(0.16 * sin(E.seg(r, 0.04, 0.22) * .pi / 2) * (r < 0.36 ? 1 - E.seg(r, 0.28, 0.36) : 0))
            height = E.jump(r, 0.34, 0.82, 128) + E.jump(r, 0.96, 1.22, 44)
            if r > 0.34 && r < 0.82 { let k = 0.13 * abs(1 - 2 * E.seg(r, 0.34, 0.82)); sy *= 1 + k; sx *= 1 - k * 0.6 }
            squash(0.22 * E.ring(r, 0.82, 2.4, 7) * (r < 0.96 ? 1 : 0.4) + 0.12 * E.ring(r, 1.22, 2.6, 8))
            armL = "Up"; armLTurn = E.swing(up, 0, far, from: -60) + 13 * E.hold(r, 0.5, end, 0.2) * sin(r * 2 * .pi * 2.4)
            armR = "ArmHigh"; armRTurn = E.swing(up, 0, far, from: 34) + 11 * E.hold(r, 0.5, end, 0.2) * sin(r * 2 * .pi * 2.4 + 0.8)
            tilt = 6 * E.hold(r, 1.25, end, 0.15) * sin((r - 1.25) * 2 * .pi * 1.5) - 5 * E.bump(r, 0.34, 0.82)
            eyes = r < 0.8 ? "Sparkle" : "Happy"; mouth = "Open"; blush = 0.7
            tail += 11 * sin(r * 2 * .pi * 2.4)
        case .okay:
            // One small contented hop, a paw on the hip, two slow nods, a wink.
            height = E.jump(r, 0.28, 0.58, 24)
            squash(0.09 * E.ring(r, 0.58, 2.6, 8) + 0.04 * E.bump(r, 0.9, 1.15) + 0.04 * E.bump(r, 1.2, 1.45))
            armL = "Hip"; armLTurn = E.swing(up, 0, far, from: -22)
            tilt = 4 * E.hold(r, 0.6, end, 0.3) * sin((r - 0.6) * 2 * .pi * 0.75)
            eyes = r > 1.3 && r < 1.66 ? "Wink" : "Happy"; mouth = "W"; blush = 0.45
            tail += 5 * sin(r * 2 * .pi * 0.9)
        case .foggy:
            // A yawn, then the head sinks towards the pillow.
            if r < 1.12 {
                armL = "Yawn"; over = true; armLTurn = E.swing(r, 0.14, 1.12, from: 38)
                mouth = r > 0.2 && r < 0.98 ? "Yawn" : "Small"
                eyes = r < 0.2 ? "Half" : "Squint"
                sy *= 1 + 0.06 * E.bump(r, 0.2, 1.05); tilt = -3 * E.bump(r, 0.2, 1.05)
            } else {
                mouth = "W"; eyes = r < 1.18 ? "Half" : "Closed"
                let sink = E.inOut(E.seg(r, 1.12, 1.6)) * (1 - E.inOut(E.seg(r, end - 0.2, end)))
                tilt = -9 * sink + 1.5 * sin((r - 1.12) * 2 * .pi * 0.5)
                squash(0.05 * sink + 0.014 * sin(r * 2 * .pi * 0.45))
                earL = -6 * sink; earR = 5 * sink
            }
            tail *= 0.4
        case .scattered:
            // Follows the things flying around, then catches the one that matters.
            if r < 1.16 {
                eyes = ["LookR", "LookL", "LookR", "Wide"][min(3, Int(max(0, r - 0.1) / 0.27))]; mouth = "O"
                tilt = 6 * sin(r * 2 * .pi * 1.5) * E.seg(r, 0.05, 0.3)
                earL = 8 * sin(r * 17); earR = 8 * sin(r * 14)
            } else { eyes = r < 1.45 ? "LookL" : "Happy"; mouth = "W" }
            if r > 1.0 { armL = "Up"; armLTurn = E.swing(r, 1.0, end, from: -60) }
            squash(0.09 * E.ring(r, 1.34, 2.8, 8))
            blush = 0.5 * E.seg(r, 1.4, 1.7)
        case .stressed:
            // Holds it all in, then one long breath out, and the shoulders come down.
            let tight = 1 - E.inOut(E.seg(r, 0.75, 1.2))
            x = 1.8 * tight * sin(r * 2 * .pi * 9) * E.seg(r, 0, 0.15)
            sy *= 1 + 0.05 * E.bump(r, 0.6, 1.1) - 0.05 * E.bump(r, 1.0, 1.9)
            sx *= 1 - 0.02 * E.bump(r, 0.6, 1.1) + 0.03 * E.bump(r, 1.0, 1.9)
            earL = -12 * tight; earR = 12 * tight
            if r < 0.95 { eyes = "Squint"; mouth = "Sad" }
            else if r < 1.72 { eyes = "Closed"; mouth = r < 1.45 ? "O" : "Small" }
            else { eyes = r < 1.78 ? "Half" : "Open"; mouth = "W" }
            tilt = 2 * E.seg(r, 1.6, 2) * sin((r - 1.6) * 2 * .pi * 0.5)
        case .sad:
            // Looks up, comes close, opens the arms, and holds you there.
            let near = E.inOut(E.seg(r, 0.35, 0.95)) * (1 - E.inOut(E.seg(r, end - 0.2, end)))
            grow = 1 + 0.13 * near; x = -9 * near
            if r > 0.45 {
                let close = E.inOut(E.seg(r, 0.9, 1.25))
                armL = "Out"; armLTurn = E.swing(r, 0.45, far, from: -55) + 9 * close * (1 + 0.6 * sin((r - 1.25) * 2 * .pi * 0.9))
                armR = "ArmOut"; armRTurn = E.swing(r, 0.45, far, from: 40) - 7 * close * (1 + 0.6 * sin((r - 1.25) * 2 * .pi * 0.9))
                squash(0.035 * close)
            }
            tilt = -4 * (1 - E.seg(r, 0.3, 0.6)) + 3 * near * sin((r - 0.95) * 2 * .pi * 0.55) * E.seg(r, 0.95, 1.3)
            earL = -14 * (1 - near); earR = 14 * (1 - near)
            if r < 0.4 { eyes = "Down"; mouth = "Sad" }
            else if r < 0.95 { eyes = "Open"; mouth = "Small" }
            else { eyes = "Happy"; mouth = "W" }
            blush = 0.8 * near
            tail *= 0.6
        }
    }

    /// Back to the place on Home: a duck, a hop, a landing that is over before Home's own Mei takes over.
    private mutating func goHome(_ q: Double, waved: Bool) {
        let rest = 1 - E.inOut(E.seg(q, 0, 0.3))
        tilt *= rest; x *= rest; height *= rest; blush *= 1 - q; grow = 1 + (grow - 1) * rest
        earL *= rest; earR *= rest
        if waved {
            armL = "Up"; armLTurn = E.swing(q, 0, 0.8, from: -60) + 16 * E.bump(q, 0.15, 0.75) * sin(q * 2 * .pi * 2.6)
            armR = "Arm"
        } else { armL = "Down"; armLTurn = 0; armR = "Arm" }
        over = false
        let calm = 1 - E.seg(q, 0.7, 1)
        armRTurn = 5 * E.bump(q, 0.1, 0.8); tail *= calm
        sy = 1 + (sy - 1) * rest; sx = 1 + (sx - 1) * rest
        squash(0.10 * E.bump(q, 0, 0.2))
        height += E.jump(q, 0.14, 0.80, 46)
        squash(0.11 * E.ring(q, 0.80, 3.2, 16) * calm)
        eyes = q > 0.9 ? "Open" : "Happy"; mouth = q > 0.9 ? "Small" : "W"
        if q > 0.86 && q < 0.93 { eyes = "Half" }
    }
}

// MARK: - Springs for what follows a finger

/// Real springs, stepped once a frame: they can be interrupted at any moment without a jump. Ears, tail
/// and body jelly are pushed by Mei's own jumps.
final class MoodSprings {
    struct One {
        var x = 0.0, v = 0.0
        mutating func step(_ target: Double, hz: Double, damp: Double, _ dt: Double) {
            let w = 2 * .pi * hz
            v += (w * w * (target - x) - 2 * damp * w * v) * dt
            x += v * dt
        }
    }
    private(set) var focus = [One](repeating: One(), count: 6)
    private(set) var tint = [One](repeating: One(), count: 6)
    private(set) var any = One(), lean = One(), jelly = One(), ear = One(), tail = One()
    /// What Mei was doing when something new began, fading out under it: no move ever starts with a jump.
    private(set) var carry = [Double](repeating: 0, count: 10)
    private var posed: [Double]?
    private var doing = ""
    private var last: Date?
    private var lastH = 0.0, lastV = 0.0

    func nudge() { jelly.v += 0.9; ear.v -= 60 }

    @MainActor
    func step(to now: Date, clock c: MoodClock, plan: MoodLayout, show: DailyMoodShow, still: Bool) {
        let all = Mood.allCases
        let on = c.pick == nil && !c.skipping ? c.hover : nil
        guard !still else {
            for i in 0..<6 { focus[i].x = on == all[i] ? 1 : 0; tint[i].x = focus[i].x }
            any.x = on == nil ? 0 : 1
            return
        }
        guard let before = last else { last = now; return }
        let gone = min(0.1, now.timeIntervalSince(before))
        guard gone > 0 else { return }
        last = now
        #if DEBUG
        let late = now.timeIntervalSince(before)
        if late > 0.08 { NSLog("GOJMOOD slow frame %.0f ms at t %.2f r %.2f q %.2f", late * 1000, c.t, c.r, c.q) }
        #endif
        // How fast Mei goes up or down: a change of speed swings the ears and the tail.
        let mei = MoodMei(c)
        let fresh = "\(c.pick?.rawValue ?? "")|\(c.hover?.rawValue ?? "")|\(c.pet != nil)|\(c.q > 0)|\(c.t < MoodClock.ready)"
        let fade = exp(-gone * 15)
        for i in carry.indices { carry[i] *= fade }
        if fresh != doing, let was = posed { for i in carry.indices { carry[i] = was[i] - mei.joints[i] } }
        doing = fresh
        posed = zip(mei.joints, carry).map(+)
        if c.q > 0 { let end = 1 - E.seg(c.q, 0.75, 1); for i in carry.indices { carry[i] *= end } }
        let h = mei.height
        let v = (h - lastH) / gone
        let push = max(-900, min(900, v - lastV))
        lastV = v; lastH = h
        ear.v -= push * 0.33; tail.v += push * 0.10; jelly.v -= push * 0.0006
        let side = on.map { Double((plan.spot($0).x - plan.size.width / 2) / plan.size.width) * 2 } ?? 0
        let n = max(1, Int((gone * 240).rounded(.up))), dt = gone / Double(n)
        for _ in 0..<n {
            for i in 0..<6 {
                focus[i].step(on == all[i] ? 1 : 0, hz: 3.1, damp: 0.5, dt)
                tint[i].step(on == all[i] ? 1 : 0, hz: 1.7, damp: 1, dt)
            }
            any.step(on == nil ? 0 : 1, hz: 4.5, damp: 1, dt)
            lean.step(side, hz: 1.8, damp: 0.55, dt)
            jelly.step(0, hz: 3.6, damp: 0.25, dt)
            ear.step(0, hz: 3.1, damp: 0.22, dt)
            tail.step(0, hz: 1.7, damp: 0.18, dt)
        }
    }
}

// MARK: - The scene

struct MoodScene: View {
    var plan: MoodLayout
    var c: MoodClock
    var springs: MoodSprings
    var show: DailyMoodShow
    var worn: [OutfitID]
    var nextIcon: String
    var hearts: Int

    private var w: Double { plan.size.width }
    private var h: Double { plan.size.height }
    private var rows: [String] { c.pick.map { MoodLayout.rows($0.line) } ?? [] }

    var body: some View {
        let mei = posed
        let hole = opening
        ZStack {
            ZStack {
                // Once the picked world covers everything, what is under it is not drawn any more.
                if c.pick == nil || c.r < 1.1 {
                    if c.pick == nil, c.t > MoodClock.ready { MoodWarmUp(icon: nextIcon) }
                    sky
                    Specks(t: c.t, size: plan.size).opacity(E.seg(c.t, 0.2, 0.9))
                    glow
                }
                if let pick = c.pick {
                    world(pick)
                    MoodStage(mood: pick, r: c.r, size: plan.size, feet: plan.answerFeet, mei: plan.answerWidth, still: c.still, icon: nextIcon, front: false)
                }
            }
            .mask { Circle().frame(width: hole.r * 2, height: hole.r * 2).position(hole.at) }
            // A bright rim where the world closes, like the edge of a bubble.
            Circle().strokeBorder(.white.opacity(0.75 * hole.rim), lineWidth: 5).blur(radius: 2)
                .frame(width: hole.r * 2, height: hole.r * 2).position(hole.at)
            title
            logo
            groundShadow(mei)
            dust
            figure(mei)
            if let pick = c.pick {
                MoodStage(mood: pick, r: c.r, size: plan.size, feet: plan.answerFeet, mei: plan.answerWidth, still: c.still, icon: nextIcon, front: true)
                    .opacity(1 - E.seg(c.q, 0, 0.22))
                answerLine(pick)
            }
            faces
            quietFace
            if let pick = c.pick, !pick.isHard, !c.still { burst(pick) }
        }
        .frame(width: plan.size.width, height: plan.size.height)
        .accessibilityHidden(true)
    }

    private var posed: MoodMei {
        var m = MoodMei(c)
        if !c.still { m.joints = zip(m.joints, springs.carry).map(+) }
        return m
    }

    // MARK: Sky, tint, world

    private var sky: some View {
        ZStack {
            Theme.peri          // the launch screen's own colour, so the opening has no seam
            LinearGradient(colors: [Theme.periLight, Theme.peri, Color(hex: 0x5F7FEF)], startPoint: .top, endPoint: .bottom)
                .opacity(E.seg(c.t, 0, 0.4))
            ForEach(Array(Mood.allCases.enumerated()), id: \.offset) { i, m in
                let k = max(0, min(1, springs.tint[i].x))
                if k > 0.004 {
                    LinearGradient(colors: [m.sky.opacity(0.62), m.sky.opacity(0.30), m.sky.opacity(0.10)], startPoint: .top, endPoint: .bottom)
                        .opacity(k * (m.isHard || m == .foggy ? 0.75 : 0.9))
                }
            }
        }
    }

    private var glow: some View {
        let on = E.seg(c.t, 0.5, 1.1) * (1 + 0.05 * sin(c.t * 2 * .pi * 0.4)) * (1 + 0.25 * springs.any.x)
        return Circle()
            .fill(RadialGradient(colors: [.white.opacity(0.5), .white.opacity(0)], center: .center, startRadius: 0, endRadius: plan.meiWidth * 0.86))
            .frame(width: plan.meiWidth * 1.72, height: plan.meiWidth * 1.72)
            .scaleEffect(max(0.01, on))
            .position(x: plan.feet.x, y: plan.feet.y - plan.meiWidth * 0.5)
    }

    /// The picked mood's world, opening out of its face.
    private func world(_ m: Mood) -> some View {
        let open = c.still ? 1 : E.outQuart(E.seg(c.r, 0.12, m.isHard ? 0.95 : 0.72))
        let at = plan.spot(m)
        let r = hypot(max(at.x, w - at.x), at.y) * 1.04 * open + 1
        return ZStack {
            LinearGradient(colors: m.world, startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [.white.opacity(m == .foggy ? 0.35 : m == .sad ? 0.6 * E.seg(c.r, 0.5, 1.3) : 0.8), .white.opacity(0)],
                           center: UnitPoint(x: 0.5, y: (plan.answerFeet.y - plan.answerWidth * 0.5) / h), startRadius: 0, endRadius: w * 0.72)
        }
        .mask { Circle().frame(width: r * 2, height: r * 2).position(at) }
        .overlay {
            Circle().strokeBorder(.white.opacity(0.8 * (1 - open)), lineWidth: 22).blur(radius: 12)
                .frame(width: r * 2, height: r * 2).position(at)
        }
        .opacity(c.r > 0.12 ? 1 : 0)
    }

    /// The round window everything is seen through: it opens from Home's face and closes into it again.
    private var opening: (at: CGPoint, r: Double, rim: Double) {
        let whole = hypot(w, h) * 1.05
        let button = homeFace
        if c.q > 0 {
            let p = E.inOut(E.seg(c.q, 0.04, 0.90))
            let small = 15.0
            let at = c.skipping ? mix(CGPoint(x: w / 2, y: h * 0.5), button, E.inOut(E.seg(c.q, 0, 0.7))) : badgePlace.at
            let reach = max(hypot(at.x, at.y), hypot(w - at.x, at.y), hypot(at.x, h - at.y), hypot(w - at.x, h - at.y)) * 1.02
            return (at, small + (reach - small) * pow(1 - p, 1.35), E.seg(p, 0.02, 0.2))
        }
        if show.start == .home, c.t < 0.62, !c.still {
            let p = E.outCubic(E.seg(c.t, 0, 0.6))
            return (button, 17 + whole * p, 1 - p)
        }
        return (CGPoint(x: w / 2, y: h / 2), whole, 0)
    }

    /// The middle of the small face beside "Today" (its picture sits a point above the button's middle).
    private var homeFace: CGPoint { show.button.map { CGPoint(x: $0.midX, y: $0.midY - 1) } ?? CGPoint(x: w - 94, y: h * 0.62) }
    private func mix(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }

    // MARK: Words

    @ViewBuilder private var title: some View {
        let away = c.pick == nil ? E.seg(c.q, 0, 0.25) : E.seg(c.r, 0.02, 0.2)
        let slid = c.pick != nil && c.held > 0.08          // the face's own word was up there, not the question
        let asks = slid ? 0 : max(0, 1 - springs.any.x * 1.6) * (1 - away)
        VStack(spacing: 0) {
            ForEach(Array(MoodLayout.title.enumerated()), id: \.offset) { i, row in
                PopLetters(text: row, t: c.t - MoodClock.title - Double(i) * 0.2, size: plan.titleSize, colour: .white)
                    .frame(height: plan.titleHeight / 2)
            }
        }
        .shadow(color: Color(hex: 0x2F45A8, opacity: 0.25), radius: 6, y: 3)
        .scaleEffect(1 - 0.08 * (1 - asks))
        .opacity(asks)
        .position(x: w / 2, y: plan.titleY - 30 * away)
        // The finger hides the name under the face, so it stands up here, big.
        if let m = c.pick ?? c.hover, c.pick == nil || slid {
            PopLetters(text: m.label, t: c.still ? 9 : c.pick == nil ? c.hoverFor - 0.05 : c.held + c.r, size: plan.titleSize * 1.16, colour: .white, step: 0.018)
                .shadow(color: Color(hex: 0x2F45A8, opacity: 0.35), radius: 6, y: 3)
                .opacity(1 - away)
                .position(x: w / 2, y: plan.titleY - 30 * away)
        } else if c.pick == nil {
            // Only for someone who waits.
            Text("Tap a face, or slide across them.")
                .font(Theme.font(15 * min(plan.type, 1.3), .heavy, scales: false))
                .foregroundStyle(.white)
                .opacity(asks * E.seg(c.wait, 5, 5.6) * (plan.small ? 0 : 1))
                .position(x: w / 2, y: h - plan.bottom - 8)
        }
    }

    private func answerLine(_ m: Mood) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                PopWords(text: row, t: c.still ? 9 : c.r - (m.isHard ? 0.55 : 0.42) - Double(i) * 0.26, size: plan.lineSize,
                         colour: Theme.inkSlate, soft: m.isHard || m == .foggy)
                    .frame(height: plan.lineHeight(1))
            }
        }
        .fixedSize()
        .opacity(1 - E.seg(c.q, 0, 0.2))
        .offset(y: -14 * E.inCubic(E.seg(c.q, 0, 0.2)))
        .position(x: w / 2, y: plan.lineY(rows.count))
    }

    // MARK: Mei

    /// Mei's feet and width: from Home or the logo, on the stage, in the answer, and home again.
    private func place() -> (feet: CGPoint, width: Double, lift: Double) {
        var feet = plan.feet, width = Double(plan.meiWidth), lift = 0.0
        let home = homeMei
        if c.pick == nil, c.t < MoodClock.land {
            if show.start == .home {
                let p = E.inOut(E.seg(c.t, 0.04, 0.66))
                feet = mix(home.feet, feet, p)
                width = E.mix(home.width, width, p)
                lift = 46 * sin(E.seg(c.t, 0.08, MoodClock.land) * .pi)
            } else {
                // Out of the logo in the middle: up over the stage, then down onto it.
                let air = E.seg(c.t, 0.12, MoodClock.land), from = plan.feet.y - h / 2 - 40, high = max(from + 60, 150)
                width *= 0.2 + 0.8 * min(1.06, E.outBack(air, 1.4))
                lift = air < 0.42 ? from + (high - from) * (1 - pow(1 - air / 0.42, 2)) : high * (1 - pow((air - 0.42) / 0.58, 2))
            }
        }
        if c.pick != nil {
            let p = c.still ? 1 : E.inOut(E.seg(c.r, 0.10, 0.52))
            feet = mix(feet, plan.answerFeet, p)
            width = E.mix(width, plan.answerWidth, p)
        }
        if c.q > 0 {
            let p = E.inOut(E.seg(c.q, 0.12, 0.80))
            feet = mix(feet, home.feet, p)
            width = E.mix(width, home.width, p)
        }
        return (feet, width, lift)
    }

    private var homeMei: (feet: CGPoint, width: Double) {
        guard let f = show.mei else { return (CGPoint(x: w / 2, y: h * 0.45), 140) }
        let width = min(f.width, f.height * 510 / 540)
        return (CGPoint(x: f.midX + (215.0 - 255) / 510 * width, y: f.midY + (515.0 - 270) / 510 * width), width)
    }

    private func figure(_ m: MoodMei) -> some View {
        let p = place(), k = p.width / 510
        // Mei's middle is a little right of the feet's anchor in the pictures; on the stage the body is centred.
        let centred = c.q > 0 ? 1 - E.inOut(E.seg(c.q, 0.12, 0.80)) : show.start == .home && c.pick == nil ? E.inOut(E.seg(c.t, 0.04, 0.66)) : 1
        let jelly = max(-0.07, min(0.07, springs.jelly.x))
        let feet = UnitPoint(x: 215.0 / 510, y: 515.0 / 540)
        let jump = m.height * p.width / 236
        return ZStack {
            ForEach(worn.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit() }
                .offset(y: jump + p.lift)
                .opacity(c.t < MoodClock.land && show.start == .splash ? 0 : 1)
            MoodPuppet(m: m, wear: worn.filter { $0.slot != .floor }.map(\.layer),
                       ear: max(-16, min(34, springs.ear.x)), tail: max(-22, min(22, springs.tail.x)))
                .compositingGroup()
                .scaleEffect(x: m.sx * m.grow * (1 + jelly * 0.9), y: m.sy * m.grow * (1 - jelly), anchor: feet)
                .rotationEffect(.degrees(m.tilt + springs.lean.x * 4), anchor: feet)
        }
        .frame(width: p.width, height: p.width * 540 / 510)
        .compositingGroup()
        .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
        .overlay(alignment: .top) { if hearts > 0 { RisingHearts(trigger: hearts).offset(y: p.width * 0.16) } }
        .position(x: p.feet.x + (255 - 215) * k + m.x + 4 * centred, y: p.feet.y - p.lift - jump + (270 - 515) * k)
        .opacity(show.start == .splash && c.t < 0.12 && !c.still ? 0 : show.demo ? 1 - E.seg(c.q, 0.75, 1) : 1)
    }

    private func groundShadow(_ m: MoodMei) -> some View {
        let p = place()
        let k = max(0.3, 1 - (p.lift + m.height) / 300)
        return Ellipse().fill(Color(hex: 0x2F45A8).opacity(0.20 * k))
            .frame(width: p.width * 0.62 * k * m.grow, height: p.width * 0.075 * k).blur(radius: 3)
            .position(x: p.feet.x + 2, y: p.feet.y + 1)
            .opacity(min(E.seg(c.t, 0.3, 0.6), 1 - E.seg(c.q, 0.6, 1)))
    }

    /// Puffs from Mei's feet on the landings.
    @ViewBuilder private var dust: some View {
        let stops: [(Double, Double, CGPoint)] = [(c.t, MoodClock.land, plan.feet)] + (c.pick == .sparky ? [(c.r, 0.82, plan.answerFeet)] : [])
        ForEach(stops.indices, id: \.self) { i in
            let s = stops[i], p = E.seg(s.0, s.1, s.1 + 0.6)
            if p > 0 && p < 1 && !c.still {
                ForEach([-1.0, -0.55, 0.55, 1.0], id: \.self) { side in
                    let big = abs(side)
                    Circle().fill(.white)
                        .frame(width: (14 + 16 * p) * big, height: (14 + 16 * p) * big).blur(radius: 2)
                        .position(x: s.2.x + side * (plan.meiWidth * 0.24 + 64 * E.outCubic(p)), y: s.2.y - 5 - 16 * p * (1.4 - big))
                        .opacity(0.85 * (1 - p))
                }
            }
        }
    }

    /// The opening's own logo, where it stood, ducking as Mei springs out of it.
    @ViewBuilder private var logo: some View {
        if show.start == .splash, c.t < 0.26, !c.still {
            let duck = E.bump(c.t, 0, 0.24), gone = E.inCubic(E.seg(c.t, 0.12, 0.26))
            Image("SplashCat").resizable().frame(width: 80, height: 80)
                .scaleEffect(x: 1.12 * (1 + 0.16 * duck) * (1 - gone), y: 1.12 * (1 - 0.22 * duck) * (1 - gone), anchor: .bottom)
                .position(x: w / 2, y: h / 2)
        }
    }

    /// Home's own face, still waiting: the window opens from it, and after "Not now" it closes into it.
    @ViewBuilder private var quietFace: some View {
        let on = c.skipping ? E.seg(c.q, 0.55, 0.85) : show.start == .home && !c.still ? 1 - E.seg(c.t, 0.02, 0.16) : 0
        if on > 0 {
            MoodFace(mood: .okay, size: 34).saturation(0.15).opacity(on).position(homeFace)
        }
    }

    // MARK: The six faces

    private var faces: some View {
        ForEach(Array(Mood.allCases.enumerated()), id: \.offset) { i, m in
            if c.pick == m { badge(m) } else { waitingFace(m, i) }
        }
    }

    private func waitingFace(_ m: Mood, _ i: Int) -> some View {
        let home = plan.spot(m), d = Double(plan.face)
        let at = MoodClock.faces + MoodClock.step * Double(i)
        let up = c.still ? 1 : E.spring(c.t, at, 1.7, 8)
        let f = springs.focus[i].x
        let life = c.still ? Life() : Life(m, c.t)
        // Neighbours lean away from the face under the finger.
        var push = CGPoint.zero
        for (j, other) in Mood.allCases.enumerated() where j != i {
            let k = springs.focus[j].x, o = plan.spot(other)
            let dx = home.x - o.x, dy = home.y - o.y, far = max(1, hypot(dx, dy))
            push.x += dx / far * 11 * k * (110 / far); push.y += dy / far * 8 * k * (110 / far)
        }
        // After a pick the others drop out of the way, the nearest last. On "Not now" too.
        let gone: Double
        if let pick = c.pick {
            let p = plan.spot(pick), far = hypot(home.x - p.x, home.y - p.y)
            gone = c.still ? 1 : E.seg(c.r, 0.08 + 0.10 * (1 - far / 300), 0.42)
        } else { gone = c.skipping ? E.seg(c.q, 0.02 * Double(i), 0.34 + 0.02 * Double(i)) : 0 }
        let drop = c.still ? 0 : E.inCubic(gone)            // Reduce Motion: they only fade
        let others = max(0, min(1, springs.any.x)) * (1 - max(0, min(1, f)))
        return VStack(spacing: 5) {
            MoodFace(mood: m, size: d)
                .scaleEffect(x: life.sx, y: life.sy, anchor: .bottom)
                .rotationEffect(.degrees(life.turn), anchor: .bottom)
                .offset(x: life.x, y: life.y - 7 * f)
                .scaleEffect(1 + 0.24 * f, anchor: .bottom)
                .shadow(color: Color(hex: 0x2F45A8, opacity: 0.20 + 0.14 * max(0, min(1, f))), radius: 9, y: 6)
            Text(m.label)
                .font(Theme.font(plan.labelSize, .black, scales: false))
                .foregroundStyle(.white)
                .shadow(color: Color(hex: 0x2F45A8, opacity: 0.4), radius: 3, y: 1)
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(width: plan.cell - 6)
                .opacity(E.seg(c.t, at + 0.2, at + 0.4) * (1 - E.seg(gone, 0, 0.4)) * (1 - 0.7 * others))
        }
        .scaleEffect(max(0.01, min(1.2, 0.3 + 0.7 * up)) * (1 - 0.07 * others) * (1 - 0.5 * drop))
        .rotationEffect(.degrees((i % 2 == 0 ? -16 : 16) * (1 - up) + (i % 3 == 0 ? -20 : 20) * drop))
        .opacity(min(E.seg(c.t, at, at + 0.10), 1 - E.seg(gone, 0.55, 1)))
        .position(x: home.x + push.x, y: home.y + (plan.labelSize * 1.3 + 5) / 2 + push.y + 96 * (1 - up) - 16 * (c.still ? 0 : E.bump(gone, 0, 0.3)) + 170 * drop)
    }

    /// The picked face: pressed flat, springs back, glides under Mei's words, then flies home.
    private var badgePlace: (at: CGPoint, scale: Double) {
        guard let pick = c.pick else { return (homeFace, 34 / plan.face) }
        let from = plan.spot(pick), rest = plan.badge(rows.count)
        if c.still { return (rest, 1) }
        let glide = E.inOut(E.seg(c.r, 0.26, 0.72))
        var at = mix(from, rest, glide)
        at.y -= 26 * sin(glide * .pi)
        at.y += 3 * sin(c.r * 2 * .pi * 0.6) * E.seg(c.r, 0.8, 1.2) * (1 - E.seg(c.q, 0, 0.2))
        var scale = 1.24 + (1.06 - 1.24) * glide
        if c.q > 0 {
            // A small duck, then up and over into its place.
            let p = E.inOut(E.seg(c.q, 0.10, 0.97)), b = homeFace
            let bend = CGPoint(x: at.x + (b.x - at.x) * 0.35, y: min(at.y, b.y) - 90)
            let s = at
            at = CGPoint(x: (1 - p) * (1 - p) * s.x + 2 * (1 - p) * p * bend.x + p * p * b.x,
                         y: (1 - p) * (1 - p) * s.y + 2 * (1 - p) * p * bend.y + p * p * b.y + 9 * E.bump(c.q, 0, 0.18))
            scale = E.mix(scale, 34 / plan.face, p)
        }
        return (at, scale)
    }

    private func badge(_ m: Mood) -> some View {
        let p = badgePlace, d = Double(plan.face)
        let life = c.still ? Life() : Life(m, c.t)
        let press = c.still ? 0 : E.outCubic(E.seg(c.r, 0, 0.09)) * (1 - E.seg(c.r, 0.12, 0.15))
        let back = c.r > 0.12 && !c.still ? (m.isHard ? 0.10 : 0.26) * E.ring(c.r, 0.12, 2.6, 6.5) * -1 : 0
        let calm = 1 - E.seg(c.q, 0, 0.3)
        return MoodFace(mood: m, size: d)
            .scaleEffect(x: 1 + (life.sx - 1) * calm, y: 1 + (life.sy - 1) * calm, anchor: .bottom)
            .rotationEffect(.degrees(life.turn * calm + (m.isHard ? 0 : 14 * E.bump(c.q, 0.1, 0.9))))
            .scaleEffect(x: 1 + 0.12 * press - back * 0.5, y: 1 - 0.24 * press - back * 0.9)
            .scaleEffect(p.scale)
            .shadow(color: Color(hex: 0x2F45A8, opacity: 0.28 * (1 - 0.9 * E.seg(c.q, 0.7, 1))), radius: 12, y: 7)
            .position(p.at)
    }

    /// Two rounds of dots and small paws thrown from the pressed face.
    private func burst(_ m: Mood) -> some View {
        Canvas { g, _ in
            let from = plan.spot(m)
            for i in 0..<22 {
                let r = E.rand(i + 40), u = c.r - 0.12 - (i % 2 == 0 ? 0 : 0.03)
                let life = 0.5 + 0.22 * r.2
                guard u > 0, u < life else { continue }
                let p = u / life, a = (Double(i) + 0.4 * r.0) / 22 * 2 * .pi
                let far = plan.face * 0.5 + (46 + 66 * r.1) * E.outCubic(p)
                let s = (i % 3 == 0 ? 15 : 8) * (1 - p * p) * (m == .foggy ? 0.8 : 1)
                let at = CGPoint(x: from.x + cos(a) * far, y: from.y + sin(a) * far + 24 * p * p)
                let box = CGRect(x: at.x - s / 2, y: at.y - s / 2, width: s, height: s)
                let colour = i % 2 == 0 ? Color.white : m.color
                g.fill(i % 3 == 0 ? SoftPaw().path(in: box) : Path(ellipseIn: box), with: .color(colour))
            }
        }
        .allowsHitTesting(false)
    }
}

/// How each face moves by itself: Great bounces, Tired sinks and breathes, Distracted looks about,
/// Stressed shivers, Sad droops.
private struct Life {
    var x = 0.0, y = 0.0, sx = 1.0, sy = 1.0, turn = 0.0
    init() {}
    init(_ m: Mood, _ t: Double) {
        let s = { (hz: Double, ph: Double) in sin((t * hz + ph) * 2 * .pi) }
        switch m {
        case .sparky:
            let up = abs(s(0.8, 0))
            y = -6 * up; sy = 1 + 0.05 * up - 0.035 * (1 - up); sx = 1 - 0.03 * up + 0.03 * (1 - up)
            turn = 3 * s(0.4, 0.1)
        case .okay:
            turn = 4 * s(0.35, 0.3); y = -1.5 * (1 + s(0.7, 0))
        case .foggy:
            let nod = pow(max(0, s(0.22, 0)), 2)            // sinks slowly, catches itself
            turn = 7 * nod; sy = 1 - 0.035 * nod + 0.012 * s(0.4, 0)
        case .scattered:
            let step = (t * 0.9).rounded(.down), k = E.inOut(min(1, (t * 0.9 - step) * 4))
            let a = (E.rand(Int(step) &+ 7).0 - 0.5) * 2, b = (E.rand(Int(step) &+ 8).0 - 0.5) * 2
            x = 4 * E.mix(a, b, k); turn = 6 * E.mix(a, b, k)
        case .stressed:
            let fit = pow(max(0, s(0.45, 0.2)), 0.5)
            x = 1.1 * fit * s(8, 0); sx = 1 + 0.02 * fit; sy = 1 - 0.02 * fit
        case .sad:
            y = 1.6 * s(0.3, 0); sy = 1 - 0.018 * (1 + s(0.3, 0.1)); turn = -2.5
        }
    }
}

// MARK: - Mei's parts

/// Home's own parts in Home's own order, so Home's Mei takes over without a change.
private struct MoodPuppet: View {
    var m: MoodMei
    var wear: [String]
    var ear: Double
    var tail: Double

    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 510, y: y / 540) }
    private func part(_ name: String) -> some View { Image(name).resizable().scaledToFit() }

    var body: some View {
        let coat = GojCoat.current, fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        ZStack {
            part("HomeRigTail" + fur).rotationEffect(.degrees(m.tail + tail), anchor: at(345, 440))
            part("HomeRigBodyNoArm" + fur)
            if !m.over { leftArm(fur) }
            part("HomeRigEarL" + fur).rotationEffect(.degrees(m.earL - ear), anchor: at(140, 172))
            part("HomeRigEarR" + fur).rotationEffect(.degrees(m.earR + ear * 0.8), anchor: at(305, 174))
            if m.blush > 0 { MeiBlush(k: m.blush) }
            part("HomeRigEyes" + m.eyes + face)
            part("HomeRigMouth" + m.mouth + face)
            part("HomeRig" + m.armR + fur)
                .rotationEffect(.degrees(m.armRTurn), anchor: m.armR == "ArmHigh" ? at(352, 352) : m.armR == "ArmOut" ? at(350, 335) : at(368, 322))
            ForEach(wear, id: \.self) { part($0) }
            if m.over { leftArm(fur) }
        }
    }

    private func leftArm(_ fur: String) -> some View {
        part("HomeRigArmL" + m.armL + fur).rotationEffect(.degrees(m.armLTurn), anchor: m.armL == "Hip" ? at(78, 332) : at(88, 338))
    }
}

/// The pictures Mei's answers need, drawn behind the solid sky while the question waits, so the first
/// frames after a pick do not stop to load them.
private struct MoodWarmUp: View, Equatable {
    var icon: String

    var body: some View {
        let coat = GojCoat.current, fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        let eyes = ["Happy", "Sparkle", "Wink", "Squint", "Half", "Closed", "Down", "Wide", "LookL", "LookR"].map { "HomeRigEyes" + $0 + face }
        let mouths = ["Open", "O", "W", "Yawn", "Sad"].map { "HomeRigMouth" + $0 + face }
        let arms = ["ArmLUp", "ArmLHip", "ArmLYawn", "ArmLOut", "ArmHigh", "ArmOut"].map { "HomeRig" + $0 + fur }
        ZStack {
            ForEach(eyes + mouths + arms + MoodStage.loose + ["MoodPillow", "icon-moon", icon], id: \.self) {
                Image($0).resizable().scaledToFit().frame(width: 60, height: 60)
            }
        }
    }
}

// MARK: - Letters and words

private struct PopLetters: View {
    var text: String
    var t: Double
    var size: CGFloat
    var colour: Color
    var step = 0.028

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { i, ch in
                let u = t - Double(i) * step, rise = E.outCubic(E.seg(u, 0, 0.36))
                Text(String(ch))
                    .font(Theme.font(size, .black, scales: false))
                    .foregroundStyle(colour)
                    .scaleEffect(max(0.01, E.spring(u, 0, 1.9, 8)))
                    .offset(y: 34 * (1 - rise))
                    .rotationEffect(.degrees((i % 2 == 0 ? 13 : -13) * (1 - rise)))
                    .opacity(E.seg(u, 0, 0.1))
            }
        }
        .fixedSize()
    }
}

/// Word by word; `soft` ones only rise and appear, without a bounce.
private struct PopWords: View {
    var text: String
    var t: Double
    var size: CGFloat
    var colour: Color
    var soft: Bool

    var body: some View {
        HStack(spacing: size * 0.25) {
            ForEach(Array(text.split(separator: " ").enumerated()), id: \.offset) { i, word in
                let u = t - Double(i) * (soft ? 0.085 : 0.06), rise = E.outCubic(E.seg(u, 0, soft ? 0.5 : 0.34))
                Text(String(word))
                    .font(Theme.font(size, .black, scales: false))
                    .foregroundStyle(colour)
                    .scaleEffect(soft ? 0.94 + 0.06 * rise : max(0.01, E.spring(u, 0, 1.9, 8.5)))
                    .offset(y: (soft ? 10 : 24) * (1 - rise))
                    .opacity(soft ? rise : E.seg(u, 0, 0.1))
            }
        }
        .fixedSize()
        .minimumScaleFactor(0.6)
    }
}

/// Soft lights drifting up behind everything.
private struct Specks: View {
    var t: Double
    var size: CGSize
    var body: some View {
        Canvas { g, s in
            for i in 0..<20 {
                let r = E.rand(i), depth = 0.35 + 0.5 * r.2, rad = 7 + 28 * r.2, span = s.height + 90
                var y = (r.1 * span - t * 20 * depth).truncatingRemainder(dividingBy: span)
                if y < -45 { y += span }
                let x = r.0 * s.width + 12 * sin(t * 0.4 + r.0 * 9)
                g.fill(Path(ellipseIn: CGRect(x: x - rad, y: y - rad, width: rad * 2, height: rad * 2)), with: .color(.white.opacity(0.05 + 0.09 * r.0)))
            }
        }
        .blur(radius: 5)
    }
}

// MARK: - Each mood's own world

/// What happens around Mei. `front` is what passes before Mei, the rest is behind.
private struct MoodStage: View {
    var mood: Mood
    var r: Double
    var size: CGSize
    var feet: CGPoint
    var mei: Double             // Mei's width
    var still: Bool
    var icon: String
    var front: Bool

    private var head: CGPoint { CGPoint(x: feet.x, y: feet.y - mei * 0.92) }
    private var middle: CGPoint { CGPoint(x: feet.x, y: feet.y - mei * 0.5) }

    var body: some View {
        Group {
            switch mood {
            case .sparky: if !still { confetti }
            case .okay: if !front { bubbles }
            case .foggy: if front { sleepFront } else { dusk }
            case .scattered: things
            case .stressed: if front { tangle }
            case .sad: if front { warmth } else { rain }
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }

    // Great: blue and white confetti and paws thrown from behind Mei, coming down past the screen.
    private var confetti: some View {
        let colours: [Color] = [Theme.action, .white, Color(hex: 0x3FA9F5), Color(hex: 0x8EA5FA), Color(hex: 0xB9DEFF), .white]
        return Canvas { g, s in
            for i in 0..<84 where (i % 4 == 0) == front {
                let k = E.rand(i + 100), u = r - 0.36 - 0.05 * k.2
                guard u > 0 else { continue }
                let a = -.pi / 2 + (k.0 - 0.5) * 2.7, v = 620 + 760 * k.1, drag = 2.5 + k.2
                let f = (1 - exp(-drag * u)) / drag
                let x = middle.x + cos(a) * v * f + 14 * sin(u * (3 + 3 * k.2) + k.1 * 6)
                let y = middle.y + sin(a) * v * f + 130 * u * u
                var c = g
                c.opacity = min(1, u / 0.06)
                c.translateBy(x: x, y: y)
                c.rotate(by: .degrees(u * (k.2 - 0.5) * 520))
                let z = (7 + 7 * k.2) * (front ? 1.25 : 1)
                let colour = GraphicsContext.Shading.color(colours[i % colours.count])
                if i % 5 == 0 { c.fill(SoftPaw().path(in: CGRect(x: -z, y: -z, width: 2 * z, height: 2 * z)), with: colour) }
                else if i % 5 == 1 { c.fill(Path(ellipseIn: CGRect(x: -z * 0.45, y: -z * 0.45, width: z * 0.9, height: z * 0.9)), with: colour) }
                else {
                    let flip = max(0.12, abs(cos(u * (5 + 4 * k.1))))
                    c.fill(Path(roundedRect: CGRect(x: -z * flip / 2, y: -z * 0.8, width: z * flip, height: z * 1.6), cornerRadius: z * 0.3), with: colour)
                }
            }
        }
    }

    // Okay: clear bubbles rising slowly, each with its own light.
    private var bubbles: some View {
        Canvas { g, s in
            for i in 0..<16 {
                let k = E.rand(i + 300), u = r - 0.15 - 0.6 * k.0
                let grow = still ? 1 : E.outBack(E.seg(u, 0, 0.4))
                guard grow > 0 else { continue }
                let rad = (9 + 22 * k.2) * grow
                let x = k.1 * s.width + 9 * sin(r * 1.6 + k.0 * 8), y = s.height * (0.12 + 0.86 * k.0) - (still ? 0 : max(0, u)) * (34 + 30 * k.2)
                let box = CGRect(x: x - rad, y: y - rad, width: rad * 2, height: rad * 2)
                g.fill(Path(ellipseIn: box), with: .radialGradient(Gradient(colors: [.white.opacity(0.15), .white.opacity(0.6)]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: rad))
                g.stroke(Path(ellipseIn: box), with: .color(.white.opacity(0.9)), lineWidth: 1.6)
                g.fill(Path(ellipseIn: CGRect(x: x - rad * 0.5, y: y - rad * 0.58, width: rad * 0.42, height: rad * 0.28)), with: .color(.white))
            }
        }
    }

    // Tired: dusk, a moon that rises, slow stars. The pillow lands and the z's float.
    private var dusk: some View {
        let up = still ? 1 : E.outCubic(E.seg(r, 0.25, 1.15))
        return ZStack {
            Canvas { g, s in
                for i in 0..<26 {
                    let k = E.rand(i + 500), on = E.seg(r, 0.3 + 0.7 * k.0, 0.7 + 0.7 * k.0) * (0.65 + 0.35 * sin(r * 2 + k.1 * 9))
                    let z = 1.5 + 2.6 * k.2
                    g.fill(Sparkle().path(in: CGRect(x: k.0 * s.width - z * 1.6, y: k.1 * s.height * 0.62 - z * 1.6, width: z * 3.2, height: z * 3.2)), with: .color(.white.opacity(0.9 * on)))
                }
            }
            Circle().fill(RadialGradient(colors: [.white.opacity(0.7), .white.opacity(0)], center: .center, startRadius: 10, endRadius: 70))
                .frame(width: 140, height: 140).position(x: size.width * 0.80, y: head.y + 10 + 120 * (1 - up)).opacity(up)
            Image("icon-moon").resizable().scaledToFit().frame(width: 58, height: 58)
                .rotationEffect(.degrees(-20 + 20 * up + 3 * sin(r * 1.6)))
                .position(x: size.width * 0.80, y: head.y + 10 + 120 * (1 - up)).opacity(up)
        }
    }

    private var sleepFront: some View {
        let fall = still ? 1 : E.inCubic(E.seg(r, 0.55, 0.86)), k = mei / 510
        let sink = 0.24 * E.ring(r, 0.86, 2.4, 7) * (still ? 0 : 1)
        return ZStack {
            // The pillow is a small thing in the corner of its picture; it is drawn bigger here.
            Image("MoodPillow").resizable().scaledToFit().frame(width: mei * 1.7)
                .offset(x: (255 - 95) * k * 1.7, y: (270 - 481) * k * 1.7)       // its own bottom middle to the origin
                .scaleEffect(x: 1 + sink * 0.7, y: 1 - sink, anchor: .center)
                .position(x: feet.x - mei * 0.42, y: feet.y + 6 - (size.height * 0.62) * (1 - fall))
                .opacity(r > 0.5 || still ? 1 : 0)
            ForEach(0..<3, id: \.self) { i in
                let u = still ? 0.45 : (r - 1.3 - 0.32 * Double(i)) / 1.3
                if u > 0 && u < 1 {
                    Text("z").font(Theme.font(28 + 9 * CGFloat(i), .black, scales: false))
                        .foregroundStyle(Color(hex: 0x6F63C9))
                        .scaleEffect(0.5 + 0.6 * u)
                        .rotationEffect(.degrees(10 * sin(u * 6)))
                        .position(x: feet.x + mei * 0.20 + (still ? Double(i) * 22 : 0) + 44 * u + 6 * sin(u * 7), y: head.y + 26 - (still ? Double(i) * 24 : 0) - 74 * u)
                        .opacity(still ? 1 : min(1, u / 0.2) * (1 - E.seg(u, 0.7, 1)))
                }
            }
        }
    }

    // Distracted: everything at once flies around Mei, then only the next small thing is left, in the paw.
    static let loose = ["icon-phone", "icon-chat", "icon-tabs", "icon-coffee", "icon-laundry", "icon-alarm", "icon-calendar"]
    private var paw: CGPoint { CGPoint(x: feet.x - mei * 0.30, y: feet.y - mei * 0.66) }

    private var things: some View {
        ZStack {
            ForEach(Array(Self.loose.enumerated()), id: \.offset) { i, name in
                let k = E.rand(i + 700), turn = r * (0.62 + 0.18 * k.0) + Double(i) / 7
                let a = turn * 2 * .pi, before = sin(a) > 0
                let out = E.outBack(E.seg(r, 0.12 + 0.03 * Double(i), 0.5 + 0.03 * Double(i)), 1.2)
                let off = E.inCubic(E.seg(r, 0.86 + 0.035 * Double(i), 1.2 + 0.035 * Double(i)))      // blown away, one by one
                if before == front && off < 1 && out > 0 && !still {
                    let far = out * (1 + 1.5 * off)
                    Image(name).resizable().scaledToFit().frame(width: 56, height: 56)
                        .scaleEffect((0.82 + 0.26 * sin(a)) * out * (1 - 0.6 * off))
                        .rotationEffect(.degrees(24 * sin(a * 1.7 + k.1 * 5) + 160 * off))
                        .position(x: middle.x + cos(a) * mei * (0.60 + 0.08 * k.2) * far,
                                  y: middle.y - mei * 0.10 + (sin(a) * 0.20 + (k.1 - 0.5) * 0.5) * mei * far)
                        .opacity(1 - off)
                }
            }
            if front {
                let come = still ? 1 : E.inOut(E.seg(r, 0.95, 1.34))
                let land = still ? 0 : 0.2 * E.ring(r, 1.34, 2.8, 7)
                let from = CGPoint(x: size.width * 0.86, y: head.y - 60)
                if come > 0 {
                    ZStack {
                        Circle().fill(.white).frame(width: 66, height: 66).shadow(color: Color(hex: 0xB98A2F, opacity: 0.28), radius: 9, y: 5)
                        Image(icon).resizable().scaledToFit().frame(width: 38, height: 38)
                    }
                    .scaleEffect(x: 1 + land * 0.6, y: 1 - land)
                    .scaleEffect(0.5 + 0.5 * come)
                    .position(x: from.x + (paw.x - from.x) * come, y: from.y + (paw.y - from.y) * come - 70 * sin(come * .pi) + 2 * sin(r * 4))
                    .opacity(E.seg(come, 0, 0.2))
                }
            }
        }
    }

    // Stressed: a knot over Mei's head that comes undone into one calm line, and drifts off.
    private var tangle: some View {
        let undo = still ? 1 : r - 0.85, wide = min(size.width * 0.62, 250.0)
        let knot = CGPoint(x: size.width / 2, y: head.y - 46)
        return Canvas { g, _ in
            var path = Path()
            let n = 130, grown = still ? 1 : E.outCubic(E.seg(r, 0.12, 0.5))
            for i in 0...Int(Double(n) * grown) {
                let s = Double(i) / Double(n)
                // It loosens from one end to the other.
                let p = still ? 1 : E.inOut(E.seg(undo, 0.45 * s, 0.45 * s + 0.5))
                let a = s * 2 * .pi, shake = (1 - p) * 1.4
                let kx = 46 * sin(3 * a + 0.4) + 22 * cos(5 * a) + shake * sin(r * 61 + s * 40)
                let ky = 26 * sin(4 * a) + 13 * cos(7 * a + 1) + shake * cos(r * 57 + s * 33)
                let lx = (s - 0.5) * wide, ly = 7 * sin(s * 2 * .pi * 1.5 - r * 2.2)
                let q = CGPoint(x: knot.x + E.mix(kx, lx, p), y: knot.y + E.mix(ky, ly, p) - 26 * E.seg(undo, 0.8, 1.5))
                if i == 0 { path.move(to: q) } else { path.addLine(to: q) }
            }
            let calm = E.seg(undo, 0.2, 0.9)
            let style = StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
            g.opacity = 1 - (still ? 0 : E.seg(undo, 1.0, 1.45))
            g.stroke(path, with: .color(Color(hex: 0xE0705F).opacity(1 - calm)), style: style)
            g.stroke(path, with: .color(Color(hex: 0x8E9BE8).opacity(calm)), style: style)
        }
    }

    // Sad: quiet rain that thins out as Mei comes close; then warm light and three slow hearts.
    private var rain: some View {
        Canvas { g, s in
            guard !still else { return }
            for i in 0..<46 {
                let k = E.rand(i + 900)
                // Each drop is one of many that stop falling, one after another.
                let on = E.seg(r, 0.1 + 0.2 * k.2, 0.35 + 0.2 * k.2) * (1 - E.seg(r, 0.75 + 0.9 * k.0, 1.1 + 0.9 * k.0))
                guard on > 0 else { continue }
                let speed = 330 + 190 * k.2, span = s.height + 80
                let y = (k.1 * span + r * speed).truncatingRemainder(dividingBy: span) - 40, x = k.0 * s.width * 1.05 - 8
                var p = Path()
                p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x - 2, y: y + 12 + 10 * k.2))
                g.stroke(p, with: .color(.white.opacity((0.4 + 0.35 * k.2) * on)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            }
        }
    }

    private var warmth: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let u = still ? 0.4 : (r - 1.02 - 0.24 * Double(i)) / 1.5
                if u > 0 && u < 1 {
                    let x = [0.0, -0.17, 0.19][i] * mei, z = [46.0, 31, 35][i]
                    GojHeart().frame(width: z, height: z * 50 / 64)
                        .scaleEffect(E.outBack(min(1, u / 0.22)))
                        .rotationEffect(.degrees(8 * sin(u * 5 + Double(i))))
                        .position(x: feet.x + x + 7 * sin(u * 5 + Double(i) * 2), y: head.y - 20 - 86 * E.outCubic(u) + (i == 0 ? 0 : 14))
                        .opacity(still ? 1 : 1 - E.seg(u, 0.65, 1))
                }
            }
        }
    }
}
