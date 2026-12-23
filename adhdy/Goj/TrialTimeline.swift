import SwiftUI

/// The free days as a small story (owner, 2026-12-22: "a cool animation, detailed, like the one after we
/// choose our cat, showing an animating timeline of things until the trial ends"), on the paywall's
/// reminder page. A line is drawn with three stops. Mei hops in on Today, hops on to the reminder day
/// with the line filling behind, the bell rings and Mei's message drops in above, then a light runs on
/// to the day the free days end. About 5.5 seconds, then a nine second round of small things.
/// Every piece is a pure function of the time, on one `Beat`. Reduce Motion: the finished picture.
struct TrialTimeline: View {
    struct Stop: Equatable { var day: String; var note: String }

    var stops: [Stop]                 // three
    /// What the message says, and whether it is a real one to come (a bell) or only a kind word (a heart).
    var message: String
    var bell: Bool
    /// Bigger words at the big text sizes (1 to 1.25).
    var grow: CGFloat = 1

    /// Air between Mei's message and the line below (owner, 2026-12-22: "push the timeline a little down
    /// and the notification up"). None on the smallest phones, where there is no room for it.
    static let air = Phone.small ? 0.0 : 48.0
    static let size = CGSize(width: 362, height: 336 + air)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.distantFuture
    @State private var petted = Date.distantPast
    @State private var hearts = 0

    var body: some View {
        GeometryReader { g in
            let k = min(g.size.width / Self.size.width, g.size.height / Self.size.height, 1.12)
            Group {
                if reduceMotion {
                    TimelineScene(t: Story.settled, pet: 9, stops: stops, message: message, bell: bell, grow: grow)
                } else {
                    TimelineView(Beat(fps: 60)) { c in
                        TimelineScene(t: held ?? max(0, c.date.timeIntervalSince(start)), pet: c.date.timeIntervalSince(petted),
                                      stops: stops, message: message, bell: bell, grow: grow)
                    }
                }
            }
            .overlay { RisingHearts(trigger: hearts).position(x: Story.stop[1], y: 118 + Self.air) }
            .frame(width: Self.size.width, height: Self.size.height)
            .scaleEffect(k)
            .frame(width: g.size.width, height: g.size.height)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: pet)
        .task { await play() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stops.map { "\($0.day): \($0.note)." }.joined(separator: " "))
    }

    /// `-debug.timelineAt 2.8` holds one instant.
    private var held: Double? {
        #if DEBUG
        let at = UserDefaults.standard.double(forKey: "debug.timelineAt")
        return at > 0 ? at : nil
        #else
        return nil
        #endif
    }

    private func pet() {
        guard reduceMotion || Date().timeIntervalSince(start) > Story.settled else { return }
        petted = Date()
        hearts += 1
        Haptics.purr()
    }

    /// Starts once the page has slid in; a tap of vibration on each beat, stopped when the page goes.
    private func play() async {
        guard !reduceMotion else { return }
        // Not before the page draws freely: a phone still loading pictures would skip the first hop.
        for _ in 0..<12 {
            let before = Date()
            try? await Task.sleep(for: .seconds(0.05))
            if Date().timeIntervalSince(before) < 0.09 { break }
        }
        guard !Task.isCancelled else { return }
        start = Date().addingTimeInterval(0.25)
        Haptics.prepareType()
        for at in Story.taps {
            let left = start.addingTimeInterval(at).timeIntervalSinceNow
            if left > 0 { try? await Task.sleep(for: .seconds(left)) }
            guard !Task.isCancelled else { return }
            Haptics.typeTick()
        }
    }
}

/// Every picture of Mei the timeline uses, drawn unseen on the page before, so the first hop does not
/// wait for them to load.
struct TrialTimelineWarmUp: View {
    var body: some View {
        let coat = GojCoat.current, fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        let names = ["Tail", "BodyNoArm", "EarL", "EarR", "Arm", "ArmLDown", "ArmLUp", "ArmLYawn"].map { "HomeRig" + $0 + fur }
            + ["EyesOpen", "EyesHalf", "EyesClosed", "EyesLookR", "EyesDown", "EyesHappy", "EyesWide", "EyesWink",
               "MouthSmall", "MouthOpen", "MouthW", "MouthO"].map { "HomeRig" + $0 + face }
        ZStack { ForEach(names, id: \.self) { Image(decorative: $0).resizable().scaledToFit() } }
            .frame(width: 36, height: 38)        // put it behind something solid: together they show a little
            .opacity(0.02)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - The beats

private enum Story {
    static let stop: [Double] = [58, 181, 304]
    static let line = 244.0 + TrialTimeline.air                    // where the line runs; Mei's feet are just above it
    static let feet = 226.0 + TrialTimeline.air

    struct Hop { var from, to, x0, x1, up: Double }
    static let hops = [Hop(from: 0.55, to: 0.95, x0: -95, x1: 58, up: 58),
                       Hop(from: 1.72, to: 2.04, x0: 58, x1: 116, up: 32),
                       Hop(from: 2.14, to: 2.54, x0: 116, x1: 181, up: 50)]
    static let drop = 2.86                     // the message comes down
    static let lands = 3.12
    static let run = 3.95                      // the light leaves for the last day
    static let arrives = 4.50
    static let settled = 5.6
    static let round = 9.0
    /// Each landing, the message, the bell's second ring, the last day.
    static let taps = [0.95, 2.04, 2.54, lands, lands + 0.16, arrives]

    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    static func smooth(_ x: Double) -> Double { x * x * (3 - 2 * x) }
    static func out(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func back(_ x: Double, _ c: Double = 1.9) -> Double {
        x <= 0 ? 0 : 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
    static func ring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        t < at ? 0 : exp(-decay * (t - at)) * cos(2 * .pi * hz * (t - at))
    }
    /// In over `edge` seconds, held, and out again.
    static func hold(_ t: Double, _ a: Double, _ b: Double, _ edge: Double = 0.22) -> Double {
        smooth(seg(t, a, a + edge)) * (1 - smooth(seg(t, b - edge, b)))
    }

    /// Seconds into the current round once the story is over, or nil.
    static func idle(_ t: Double) -> Double? { t > settled ? (t - settled).truncatingRemainder(dividingBy: round) : nil }

    static func place(_ t: Double) -> (x: Double, up: Double, stretch: Double) {
        var x = hops[0].x0
        for h in hops where t >= h.from {
            let p = seg(t, h.from, h.to)
            x = h.x0 + (h.x1 - h.x0) * p
            if p < 1 { return (x, h.up * 4 * p * (1 - p), 0.10 * abs(1 - 2 * p)) }
        }
        return (x, 0, 0)
    }

    /// Positive is shorter and wider: a crouch before each hop, a springy landing after it.
    static func squash(_ t: Double) -> Double {
        var s = 0.0
        for (i, h) in hops.enumerated() {
            if i > 0, t > h.from - 0.16, t < h.from { s += 0.13 * sin(seg(t, h.from - 0.16, h.from) * .pi / 2) }
            if t >= h.to, i == hops.count - 1 || t < hops[i + 1].from { s += (i == 1 ? 0.08 : 0.13) * ring(t, h.to, hz: 2.6, decay: 7.5) }
        }
        return s
    }

    /// How far the line is filled, as an x.
    static func filled(_ t: Double) -> Double {
        if t < 0.95 { return stop[0] }
        if t < hops[2].to { return max(stop[0], min(stop[1], place(t).x)) }
        return stop[1]
    }
}

/// Ears and tail as damped springs pushed by the body's changes of speed, worked out once.
private struct TrialSprings {
    private var ear: [Float] = [], tail: [Float] = []
    private static let rate = 300.0
    static let shared = TrialSprings()

    private init() {
        let n = Int(Story.settled * Self.rate), dt = 1 / Self.rate
        var e = (0.0, 0.0), ta = (0.0, 0.0), lastH = 0.0, lastV = 0.0
        func step(_ x: inout (Double, Double), hz: Double, zeta: Double, push: Double) {
            let w = 2 * .pi * hz
            x.1 += (-w * w * x.0 - 2 * zeta * w * x.1) * dt + push
            x.0 += x.1 * dt
        }
        for i in 0..<n {
            let t = Double(i) * dt, h = Story.place(t).up - 30 * Story.squash(t), v = (h - lastH) / dt
            let dv = i < 2 ? 0 : v - lastV
            lastV = v; lastH = h
            step(&e, hz: 3.1, zeta: 0.24, push: -dv * 0.5)
            step(&ta, hz: 1.8, zeta: 0.2, push: dv * 0.22)
            ear.append(Float(max(-14, min(24, e.0))))
            tail.append(Float(max(-20, min(20, ta.0))))
        }
    }

    func at(_ t: Double) -> (ear: Double, tail: Double) {
        let i = Int(t * Self.rate)
        guard i < ear.count else { return (0, 0) }
        return (Double(ear[max(0, i)]), Double(tail[max(0, i)]))
    }
}

// MARK: - One instant

private struct TimelineScene: View {
    var t: Double
    var pet: Double                    // seconds since the last tap
    var stops: [TrialTimeline.Stop]
    var message: String
    var bell: Bool
    var grow: CGFloat = 1

    /// The bell's swing in degrees: at the message, and once in every round.
    private var swing: Double {
        var d = 0.0
        if t > Story.lands { d += 26 * exp(-2.6 * (t - Story.lands)) * sin((t - Story.lands) * 2 * .pi * 3.4) }
        if let u = Story.idle(t), u > 5.2 { d += 20 * exp(-2.8 * (u - 5.2)) * sin((u - 5.2) * 2 * .pi * 3.4) }
        return bell ? d : 0
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { g, _ in track(g) }
            ForEach(0..<3, id: \.self) { i in
                badge(i).position(x: Story.stop[i], y: Story.line)
                label(i).position(x: Story.stop[i], y: Story.line + 48)
            }
            note.position(x: 181, y: 34)
            if t > Story.hops[0].from { TrialMei(pose: .init(t: t, pet: pet)) }
        }
        .frame(width: TrialTimeline.size.width, height: TrialTimeline.size.height, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    // MARK: The line

    private func track(_ g: GraphicsContext) {
        let y = Story.line, a = Story.stop[0], b = Story.stop[2]
        let drawn = a + (b - a) * Story.smooth(Story.seg(t, 0, 0.6))
        func bar(_ from: Double, _ to: Double) -> Path {
            Path(roundedRect: CGRect(x: from, y: y - 4, width: max(0, to - from), height: 8), cornerRadius: 4)
        }
        guard drawn > a + 1 else { return }
        g.fill(bar(a, drawn), with: .color(.white))
        let blue = GraphicsContext.Shading.linearGradient(Gradient(colors: [Theme.peri, Theme.action]),
                                                          startPoint: CGPoint(x: a, y: y), endPoint: CGPoint(x: Story.stop[1], y: y))
        let x = Story.filled(t)
        if x > a + 1 { g.fill(bar(a, x), with: blue) }
        // The rest of the way is only a paler blue: those days have not come, and need not.
        let run = Story.smooth(Story.seg(t, Story.run, Story.arrives))
        if run > 0 { g.fill(bar(Story.stop[1], Story.stop[1] + (Story.stop[2] - Story.stop[1]) * run), with: .color(Theme.peri.opacity(0.4))) }

        // The light that runs on, once in the story and once a round.
        func light(_ p: Double) {
            guard p > 0, p < 1 else { return }
            let at = Story.stop[1] + (Story.stop[2] - Story.stop[1]) * Story.smooth(p), k = sin(p * .pi)
            for (r, o) in [(13.0, 0.16), (8.5, 0.3), (4.5, 1.0)] {
                g.fill(Path(ellipseIn: CGRect(x: at - r, y: y - r, width: 2 * r, height: 2 * r)),
                       with: .color((r < 5 ? Color.white : Theme.action).opacity(o * min(1, k * 2))))
            }
        }
        light(Story.seg(t, Story.run, Story.arrives))
        if let u = Story.idle(t) { light(Story.seg(u, 5.9, 6.6)) }

        // Dust where Mei lands.
        for h in Story.hops where t > h.to && t < h.to + 0.45 {
            let p = Story.seg(t, h.to, h.to + 0.45)
            for side in [-1.0, 1.0] {
                for j in 0..<3 {
                    let d = (26 + 11 * Double(j)) * Story.out(p) + 10, r = (4.6 - Double(j)) * (1 - p)
                    let c = CGPoint(x: h.x1 + side * d, y: Story.feet - 3 - 9 * Double(j % 2 + 1) * sin(p * .pi) * 0.7)
                    g.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(Theme.peri.opacity(0.45)))
                }
            }
        }
        // A ring and small sparks from a stop as it lights up.
        for (i, at) in lit.enumerated() where t > at && t < at + 0.6 {
            let p = Story.seg(t, at, at + 0.6), c = CGPoint(x: Story.stop[i], y: y), r = 18 + 22 * Story.out(p)
            g.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                     with: .color(Theme.action.opacity(0.5 * (1 - p))), lineWidth: 3 * (1 - p) + 0.5)
            for j in 0..<8 {
                let turn = Double(j) / 8 * 2 * .pi + 0.4, d = 20 + 24 * Story.out(p), s = 2.8 * (1 - p)
                let q = CGPoint(x: c.x + cos(turn) * d, y: c.y + sin(turn) * d)
                g.fill(Path(ellipseIn: CGRect(x: q.x - s, y: q.y - s, width: 2 * s, height: 2 * s)),
                       with: .color(j % 2 == 0 ? Theme.action : Theme.peri))
            }
        }
        // The bell's sound, two small arcs on each side.
        guard bell else { return }
        for from in [Story.lands, Story.lands + 0.4] {
            let p = Story.seg(t, from, from + 0.5)
            guard p > 0, p < 1 else { continue }
            for side in [0.0, 180.0] {
                var arc = Path()
                arc.addArc(center: CGPoint(x: Story.stop[1], y: y), radius: 23 + 12 * Story.out(p),
                           startAngle: .degrees(side - 30), endAngle: .degrees(side + 30), clockwise: false)
                g.stroke(arc, with: .color(Theme.action.opacity(0.75 * (1 - p))), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
    }

    // MARK: The stops

    /// When each stop lights up.
    private var lit: [Double] { [Story.hops[0].to, Story.hops[2].to, Story.arrives] }

    private func badge(_ i: Int) -> some View {
        let born = Story.back(Story.seg(t, 0.08 + 0.2 * Double(i), 0.42 + 0.2 * Double(i)))
        let on = Story.smooth(Story.seg(t, lit[i], lit[i] + 0.12))
        let thump = 0.24 * Story.ring(t, lit[i], hz: 2.8, decay: 7)
        return ZStack {
            Circle().fill(.white).shadow(color: Theme.action.opacity(0.18), radius: 5, y: 3)
            if i < 2 {
                Circle().fill(Theme.periSoft).scaleEffect(on)
            } else {
                Circle().strokeBorder(Theme.action, lineWidth: 3).opacity(on)      // open: nothing is paid yet
            }
            Group {
                switch i {
                case 0: SoftPaw().frame(width: 19, height: 19)
                case 1: Image(systemName: bell ? "bell.fill" : "heart.fill").font(.system(size: 16, weight: .black))
                        .rotationEffect(.degrees(swing), anchor: .top)
                default: Image(systemName: "creditcard.fill").font(.system(size: 13, weight: .black))
                }
            }
            .foregroundStyle(i < 2 ? Color.white : Theme.action)
            .opacity(on)
            Circle().fill(Theme.quietIcon.opacity(0.55)).frame(width: 9, height: 9).opacity(1 - on)
        }
        .frame(width: 36, height: 36)
        .scaleEffect(max(0, born) * (1 + thump * 0.6))
    }

    private func label(_ i: Int) -> some View {
        let p = Story.seg(t, lit[i] + 0.06, lit[i] + 0.42)
        return VStack(spacing: 1) {
            Text(stops[i].day)
                .font(Theme.font(16 * min(grow, 1.08), .black, scales: false))
                .foregroundStyle(Theme.ink)
            Text(stops[i].note)
                .font(Theme.font(13 * min(grow, 1.16), .heavy, scales: false))
                .foregroundStyle(i == 1 ? Theme.action : Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(width: 118)
        .opacity(Story.smooth(p))
        .offset(y: 12 * (1 - Story.back(p)))
    }

    // MARK: Mei's message

    /// Looks like the message that will really come.
    private var note: some View {
        let p = Story.seg(t, Story.drop, Story.lands)
        let settle = Story.ring(t, Story.lands, hz: 2.3, decay: 6)
        var nudge = 0.0
        if let u = Story.idle(t), u > 5.2 { nudge = 4 * exp(-5 * (u - 5.2)) * sin((u - 5.2) * 2 * .pi * 2.6) }
        return HStack(spacing: 11) {
            Image("AppIconPicture")                  // the app's icon, as iOS puts it on a message
                .resizable().scaledToFit()
                .frame(width: 42, height: 42)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Mei").font(Theme.font(15 * grow, .black, scales: false)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text(stops[1].day).font(Theme.font(12 * grow, .heavy, scales: false)).foregroundStyle(Theme.muted)
                }
                Text(message)
                    .font(Theme.font(14 * grow, .heavy, scales: false))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .padding(.horizontal, 12)
        .frame(width: 304 + (grow - 1) * 120, height: 64)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white)
            .shadow(color: Theme.periShadow, radius: 12, y: 7))
        .scaleEffect(x: 1 + 0.05 * settle, y: 1 - 0.09 * settle)
        .rotationEffect(.degrees(nudge * 0.5))
        .offset(y: -70 * (1 - Story.out(p)) + nudge)
        .scaleEffect(0.8 + 0.2 * Story.out(p))
        .opacity(Story.seg(p, 0, 0.5))
    }
}

// MARK: - Mei

/// Everything Mei's parts need at one instant.
private struct TrialPose {
    var x = 0.0, up = 0.0, sx = 1.0, sy = 1.0, tilt = 0.0
    var arm = "Down", armTurn = 0.0, sun = 0.0
    var ears = 0.0, flick = 0.0, tail = 0.0
    var eyes = "Open", mouth = "Small", blush = 0.0

    init(t: Double, pet: Double) {
        let at = Story.place(t), spring = TrialSprings.shared.at(t)
        x = at.x; up = at.up
        var squash = Story.squash(t)
        tilt = at.up > 0 ? 5 * sin(Story.seg(at.up, 0, 40) * .pi / 2) : 0
        ears = spring.ear
        tail = spring.tail + 3.5 * sin(t * 2 * .pi / 2.6)
        sun = 3 * sin(t * 2 * .pi / 3.3) + 0.2 * spring.tail
        squash -= 0.012 * sin(t * 2 * .pi * 0.5)                    // breath

        func raise(_ a: Double, _ b: Double, _ now: Double, _ name: String = "Up", from: Double = -60) -> Bool {
            guard now > a, now < b else { return false }
            let k = Story.back(Story.seg(now, a, a + 0.26), 1.4) * (1 - Story.smooth(Story.seg(now, b - 0.2, b)))
            arm = name; armTurn = from * (1 - k)
            return true
        }

        // Hopping: happy in the air, eyes on the way ahead before each hop.
        if at.up > 6 { eyes = "Happy"; mouth = "Open" }
        else if t > 0.95 && t < 1.30 { eyes = "Happy"; mouth = "W" }
        else if t > 1.34 && t < 1.72 { eyes = "LookR" }
        else if t > 2.54 && t < Story.drop - 0.06 { eyes = "Down" }                  // the bell under the paws
        // The message drops in: a start, a raised paw, then pleased with the plan.
        else if t >= Story.drop - 0.06 && t < Story.lands + 0.22 { eyes = "Wide"; mouth = "O" }
        else if t >= Story.lands + 0.22 && t < Story.run { eyes = "Happy"; mouth = "Open"; blush = Story.hold(t, Story.lands + 0.22, Story.run, 0.2) }
        else if t >= Story.run && t < Story.arrives + 0.2 { eyes = "LookR" }         // follows the light
        else if t >= Story.arrives + 0.3 && t < Story.settled - 0.1 { eyes = "Wink"; mouth = "Open"; blush = Story.hold(t, Story.arrives + 0.3, Story.settled - 0.1) }
        squash += 0.09 * Story.ring(t, Story.lands, hz: 2.8, decay: 7)
        ears += 12 * Story.ring(t, Story.lands, hz: 3.1, decay: 5)
        _ = raise(Story.lands + 0.1, Story.run, t)
        if t > Story.lands + 0.1 && t < Story.run { armTurn += 8 * sin((t - Story.lands) * 2 * .pi * 2.6) * Story.hold(t, Story.lands + 0.3, Story.run) }
        _ = raise(Story.arrives + 0.25, Story.settled - 0.05, t)
        tilt -= 3 * Story.hold(t, Story.arrives + 0.25, Story.settled - 0.05)

        // The round: a look along the line, a shy moment, the bell again, a wave.
        if let u = Story.idle(t) {
            if u > 1.0 && u < 1.9 { eyes = "LookR" }
            if u > 2.9 && u < 4.6 {
                let k = Story.hold(u, 2.9, 4.6)
                blush = k; eyes = "Happy"; tilt += 3 * k * sin((u - 2.9) * 2 * .pi * 0.9)
                arm = "Yawn"; armTurn = -24 * (1 - k)
            }
            if u > 5.2 && u < 5.55 { eyes = "Wide"; mouth = "O" }
            if u > 5.2 { squash += 0.06 * Story.ring(u, 5.2, hz: 2.8, decay: 7); ears += 10 * Story.ring(u, 5.2, hz: 3.1, decay: 5) }
            if u > 5.9 && u < 6.6 { eyes = "LookR" }
            if raise(6.9, 8.5, u) {
                let k = Story.hold(u, 7.0, 8.4)
                armTurn += 20 * k * sin((u - 6.9) * 2 * .pi * 2.4)
                tilt += 3 * k * sin((u - 6.9) * 2 * .pi * 1.2)
                eyes = u > 7.5 && u < 8.0 ? "Wink" : "Open"; mouth = "Open"
            }
            for (from, side) in [(0.4, 1.0), (2.3, -1.0), (4.9, 1.0)] where u > from && u < from + 0.14 {
                flick = side * 11 * sin(Story.seg(u, from, from + 0.14) * .pi)
            }
        }
        // Blinks, never over a happy or startled face.
        for b in [1.40, 4.44, 0.6, 2.2, 4.8, 8.7] {
            let now = b < 1.4 || t > Story.settled ? (Story.idle(t) ?? -1) : t
            guard ["Open", "LookR"].contains(eyes), now > b, now < b + 0.16 else { continue }
            eyes = now - b < 0.04 || now - b > 0.12 ? "Half" : "Closed"
        }
        // A tap: a hop with happy eyes.
        if pet >= 0 && pet < 1.4 {
            eyes = "Happy"; mouth = "Open"; arm = "Down"; armTurn = 0
            blush = Story.hold(pet, 0, 1.4)
            let p = Story.seg(pet, 0.08, 0.40)
            up += 24 * 4 * p * (1 - p)
            squash += pet < 0.08 ? 0.1 * pet / 0.08 : 0.13 * Story.ring(pet, 0.40, hz: 2.6, decay: 7.5)
        }
        sy = (1 + at.stretch) * (1 - squash)
        sx = (1 - at.stretch * 0.55) * (1 + squash * 0.85)
        if arm == "Up" { armTurn += 0.3 * spring.ear }
    }
}

/// Mei from Home's parts in the coat, standing on the line.
private struct TrialMei: View {
    var pose: TrialPose
    private let wide = 138.0

    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 510, y: y / 540) }
    private func part(_ name: String) -> some View { Image(name).resizable().scaledToFit() }

    var body: some View {
        let coat = GojCoat.current, fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        let high = wide * 540 / 510, u = wide / 510
        ZStack(alignment: .topLeading) {
            Ellipse()
                .fill(Theme.action.opacity(0.16))
                .frame(width: 84, height: 9)
                .scaleEffect(1 - min(0.5, pose.up / 110))
                .position(x: pose.x, y: Story.feet - 1)
            ZStack {
                part("HomeRigTail" + fur).rotationEffect(.degrees(pose.tail), anchor: at(345, 440))
                part("HomeRigBodyNoArm" + fur)
                if pose.arm != "Yawn" { arm(fur) }
                part("HomeRigEarL" + fur).rotationEffect(.degrees(-pose.ears + max(0, pose.flick)), anchor: at(140, 172))
                part("HomeRigEarR" + fur).rotationEffect(.degrees(pose.ears * 0.8 + min(0, pose.flick)), anchor: at(305, 174))
                if pose.blush > 0 { MeiBlush(k: pose.blush) }
                part("HomeRigEyes" + pose.eyes + face)
                part("HomeRigMouth" + pose.mouth + face)
                if pose.arm == "Yawn" { arm(fur) }
                part("HomeRigArm" + fur).rotationEffect(.degrees(pose.sun), anchor: at(368, 322))
            }
            .frame(width: wide, height: high)
            .scaleEffect(x: pose.sx, y: pose.sy, anchor: at(209, 512))
            .rotationEffect(.degrees(pose.tilt), anchor: at(209, 512))
            .position(x: pose.x + (255 - 209) * u, y: Story.feet - pose.up + (270 - 512) * u)
        }
    }

    private func arm(_ fur: String) -> some View {
        part("HomeRigArmL" + pose.arm + fur).rotationEffect(.degrees(pose.armTurn), anchor: at(88, 338))
    }
}
