import SwiftUI

/// "Day done" (owner, 2026-12-18, from the video and beat-by-beat spec made in Claude Duet,
/// `design/day-done/`): the tick that finishes the day's three. The three cards stack and fold into an
/// envelope, Mei hops over and stamps it with a paw, posts it in a little blue mailbox, the flag flips
/// up, Mei turns to you, "Day done." and a wink. About 3.5 s, then it fades back to Home by itself.
///
/// Every piece is a pure function of time, drawn on one `Beat` at 60 fps. Positions are in points on
/// a 402 x 874 stage (the spec's pixels / 3), scaled to fit the screen. Mei is Home's parts in the
/// coat; the envelope, stamp, mailbox and flag are drawn in code in the video's look. A tap ends it.
struct DayDoneView: View {
    var habits: [Habit]
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var leaving = false
    @State private var shown = false
    @State private var played: Set<Int> = []

    static let length = 3.5
    /// Debug builds: `-debug.dayDoneAt 1.3` holds one instant, for stills.
    private static var heldAt: Double? {
        #if DEBUG
        let v = UserDefaults.standard.double(forKey: "debug.dayDoneAt")
        return v > 0 ? v : nil
        #else
        return nil
        #endif
    }
    private static let hold = 0.9          // the last picture stays this long before it fades

    var body: some View {
        GeometryReader { geo in
            let k = min(geo.size.width / 402, geo.size.height / 874)
            TimelineView(Beat(fps: 60, paused: reduceMotion || leaving)) { tl in
                let t = Self.heldAt ?? (reduceMotion ? Self.length : min(Self.length, tl.date.timeIntervalSince(start)))
                DayDoneStage(t: t, habits: habits, coat: GojCoat.current)
                    .frame(width: 402, height: 874)
                    .scaleEffect(k)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .onChange(of: Int(t * 60)) { _, _ in haptics(t) }
            }
        }
        .background(
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .opacity(shown && !leaving ? 1 : 0)
        .contentShape(Rectangle())
        .onTapGesture { leave() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Day done. \(MeiName.shown) posted today's three.")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Closes")
        .onAppear {
            start = Date()
            Haptics.prepareType()
            withAnimation(.easeOut(duration: 0.25)) { shown = true }
            UIAccessibility.post(notification: .announcement, argument: "Day done.")
            if Self.heldAt == nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + Self.length + Self.hold) { leave() }
            }
        }
    }

    private func leave() {
        guard !leaving else { return }
        withAnimation(.easeInOut(duration: 0.35)) { leaving = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) { onDone() }
    }

    /// The touches you feel: Mei landing, the stamp, the flag, the wink's hop. All as strong as the
    /// other celebrations (a medium impact at full strength).
    private func haptics(_ t: Double) {
        func once(_ id: Int, _ at: Double) {
            guard t >= at, t < at + 0.25, !played.contains(id) else { return }
            played.insert(id)
            Haptics.typeTick()
            Haptics.prepareType()
        }
        once(1, 0.42)     // the three cards land in one pile
        once(2, 0.86)     // the card becomes the envelope
        once(3, 0.98)     // the flap folds shut, the mailbox lands
        once(4, 1.04)     // Mei pushes off
        once(5, 1.26)     // hop lands by the envelope
        once(6, 1.36)     // the paw stamp (a beat after the landing, so the two are felt apart)
        once(7, 1.56)     // Mei lifts the envelope
        once(8, 1.86)     // the toss reaches the slot
        once(9, 1.98)     // posted, the flag flips
        once(10, 2.14)    // the flag settles, sparkles
        once(11, 2.40)    // "Day done."
        once(12, 2.74)    // the wink's little hop lands
        once(13, 2.80)    // wave
        once(14, 2.96)    // wave
    }
}

// MARK: - The stage

private struct DayDoneStage: View {
    var t: Double
    var habits: [Habit]
    var coat: GojCoat

    var body: some View {
        let mei = MeiDD(t: t)
        let cam = Camera(t: t)
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                cards
                floorShadows(mei)
                Mailbox(t: t)
                    .frame(width: Mailbox.size.width, height: Mailbox.size.height)
                    .scaleEffect(Mailbox.appear(t), anchor: UnitPoint(x: 106.0 / 231, y: 355.0 / 369))
                    .opacity(Ease.seg(t, 0.70, 0.88))
                    .position(x: Mailbox.foot.x - Mailbox.footIn.x + Mailbox.size.width / 2,
                              y: Mailbox.foot.y - Mailbox.footIn.y + Mailbox.size.height / 2)
                MeiBody(coat: coat, m: mei, front: false)
                envelope(mei)
                MeiBody(coat: coat, m: mei, front: true)
                Mailbox.Flag(t: t)
                sparkles
            }
            .frame(width: 402, height: 874, alignment: .topLeading)
            .scaleEffect(cam.zoom, anchor: UnitPoint(x: 157.0 / 402, y: 473.0 / 874))
            .offset(y: cam.drift)
            title
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
    }

    // MARK: Cards: three rows that pile up, the top one turning into the envelope

    private static let cardTops: [Double] = [537, 618, 698]
    private static let cardSize = CGSize(width: 358, height: 58)
    private static let pileOffsets: [Double] = [-4.7, -1.3, 2.7]

    @ViewBuilder private var cards: some View {
        let slide = Ease.inOutCubic(Ease.seg(t, 0, 0.42))
        let mid = Self.cardTops[1] + Self.cardSize.height / 2
        // The two lower cards shrink and fade under the top one.
        let under = Ease.inOutCubic(Ease.seg(t, 0.40, 0.75))
        ForEach([2, 1], id: \.self) { i in
            if under < 1 {
                let from = Self.cardTops[i] + Self.cardSize.height / 2
                let y = from + (mid + Self.pileOffsets[i] - from) * Ease.inOutCubic(Ease.seg(t, Double(i) * 0.04, 0.42))
                HabitRow(habit: row(i), alpha: 1)
                    .frame(width: Self.cardSize.width, height: Self.cardSize.height)
                    .scaleEffect(1 - 0.4 * under)
                    .opacity(1 - under)
                    .position(x: 201, y: y)
            }
        }
        // The top card: slides in, then shrinks into the envelope.
        if t < 0.86 {
            let from = Self.cardTops[0] + Self.cardSize.height / 2
            let y0 = from + (mid + Self.pileOffsets[0] - from) * slide
            let m = Ease.inOutCubic(Ease.seg(t, 0.40, 0.86))
            let w = Self.cardSize.width + (Env.size.width * 0.77 - Self.cardSize.width) * m
            let h = Self.cardSize.height + (Env.size.height * 0.77 - Self.cardSize.height) * m
            let x = 201 + (Env.floor.x - 201) * m
            let y = y0 + (Env.floor.y - y0) * m - 20 * sin(m * .pi)
            let r = 24 + (6 - 24) * m
            ZStack {
                RoundedRectangle(cornerRadius: r, style: .continuous).fill(Color.white)
                    .shadow(color: Theme.periShadow, radius: 10, y: 5)
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .strokeBorder(Color(hex: 0x101010), lineWidth: 1.9 * Ease.inOutCubic(Ease.seg(t, 0.52, 0.80)))
                HabitRow(habit: row(0), alpha: 1 - Ease.inOutCubic(Ease.seg(t, 0.40, 0.58)))
            }
            .frame(width: w, height: h)
            .position(x: x, y: y)
        }
    }

    private func row(_ i: Int) -> Habit? { i < habits.count ? habits[i] : nil }

    // MARK: Envelope: on the floor, then on Mei's paw, then into the slot

    @ViewBuilder private func envelope(_ mei: MeiDD) -> some View {
        if t >= 0.86 && t < 1.98 {
            let e = Env.state(t, paw: mei.paw)
            ZStack {
                Env(t: t)
                    .frame(width: Env.size.width, height: Env.size.height)
                    .scaleEffect(x: e.scale * (1 + e.squash * 0.5), y: e.scale * (1 - e.squash))
                    .rotationEffect(.degrees(-e.turn))
                    .position(e.at)
            }
            .frame(width: 402, height: 874)
            // Once it goes into the slot, only what is above the slot's line shows.
            .mask(alignment: .top) { Rectangle().frame(height: t >= 1.86 ? Mailbox.slotY : 874) }
        }
    }

    private func floorShadows(_ mei: MeiDD) -> some View {
        ZStack {
            Ellipse().fill(Color(hex: 0x2F45A8).opacity(0.16))
                .frame(width: 92 * (1 - mei.lift / 60), height: 12)
                .position(x: mei.feet.x, y: mei.floorY + 2)
            Ellipse().fill(Color(hex: 0x2F45A8).opacity(0.14 * Ease.seg(t, 0.70, 0.9)))
                .frame(width: 40, height: 7)
                .position(x: Mailbox.foot.x, y: Mailbox.foot.y + 1)
            if t >= 0.86 && t < 1.44 {
                Ellipse().fill(Color(hex: 0x2F45A8).opacity(0.12))
                    .frame(width: 60, height: 8)
                    .position(x: Env.floor.x, y: Env.floor.y + 24)
            }
        }
    }

    // MARK: Sparkles at the flag's tip

    private var sparkles: some View {
        let tip = Mailbox.Flag.tip
        let spots: [(CGFloat, CGFloat, Double, Double)] = [(14, -10, 0.9, 0), (24, 6, 0.62, 0.07), (2, -22, 0.5, 0.14)]
        return ZStack {
            ForEach(0..<3, id: \.self) { i in
                let s = spots[i]
                let a = 2.04 + s.3
                let pop = Ease.outBack(Ease.seg(t, a, a + 0.18), 2.2)
                let fade = 1 - Ease.seg(t, a + 0.18, 2.40 + s.3)
                Sparkle().fill(.white)
                    .frame(width: 15 * s.2, height: 15 * s.2)
                    .scaleEffect(pop)
                    .rotationEffect(.degrees(20 * Ease.seg(t, a, 2.40 + s.3)))
                    .opacity(t < a ? 0 : fade)
                    .position(x: tip.x + s.0, y: tip.y + s.1 - 14 * Ease.seg(t, a, 2.40 + s.3))
            }
        }
    }

    // MARK: "Day done."

    private var title: some View {
        let a = Ease.seg(t, 2.36, 2.66)
        let rise = Ease.outCubic(Ease.seg(t, 2.36, 2.78))
        let s = 0.94 + 0.06 * Ease.spring(t, 2.36, hz: 1.8, decay: 7)
        return Text("Day done.")
            .font(Theme.font(37, .black, scales: false))
            .foregroundStyle(.white)
            .shadow(color: Color(hex: 0x142B4D).opacity(0.18), radius: 8, y: 3)
            .scaleEffect(s)
            .opacity(Ease.inOutCubic(a))
            .position(x: 201, y: 300 + 9 * (1 - rise))
    }
}

// MARK: - The camera

private struct Camera {
    var drift: Double, zoom: Double
    init(t: Double) {
        drift = 110 * Ease.inOutSine(Ease.seg(t, 0.45, 2.85))
        zoom = 1 + 0.12 * Ease.inOutSine(Ease.seg(t, 0.70, 2.90))
    }
}

// MARK: - A habit row (the cards Home showed, all ticked)

private struct HabitRow: View {
    var habit: Habit?
    var alpha: Double
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white)
                .shadow(color: Theme.periShadow, radius: 10, y: 5)
                .opacity(alpha >= 1 ? 1 : 0)
            HStack(spacing: 10) {
                if let habit {
                    Image(habit.icon).resizable().scaledToFit()
                        .frame(width: 18, height: 18)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(habit.tile))
                        .opacity(0.6)
                    Text(habit.title)
                        .font(Theme.font(14, .heavy, scales: false))
                        .strikethrough(true, color: Theme.muted)
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ZStack {
                    Circle().fill(Color(hex: 0x2FBF71))
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(.white)
                }
                .frame(width: 30, height: 30)
            }
            .padding(.horizontal, 12)
            .opacity(alpha)
        }
    }
}

// MARK: - The envelope

private struct Env: View {
    var t: Double
    static let size = CGSize(width: 84, height: 60)       // 253 x 179 px
    static let floor = CGPoint(x: 154, y: 469)             // its centre on the floor

    struct State { var at: CGPoint; var scale: Double; var turn: Double; var squash: Double }

    /// Where it is, how big and how turned (degrees, counter-clockwise), at time t.
    static func state(_ t: Double, paw: CGPoint) -> State {
        let press = 0.06 * Ease.ring(t, 1.30, hz: 3.2, decay: 9) * (t >= 1.30 ? 1 : 0)
        if t < 1.44 { return State(at: floor, scale: 0.77, turn: 0, squash: max(0, press)) }
        let held = CGPoint(x: paw.x + 6, y: paw.y + 10)
        if t < 1.66 {
            let p = Ease.inOutCubic(Ease.seg(t, 1.44, 1.56))
            return State(at: held, scale: 0.77 - 0.17 * p, turn: 8 * p, squash: 0)
        }
        let above = CGPoint(x: Mailbox.foot.x, y: Mailbox.slotY - 31)
        if t < 1.86 {
            let p = Ease.inOutCubic(Ease.seg(t, 1.66, 1.86))
            let x = held.x + (above.x - held.x) * p
            let y = held.y + (above.y - held.y) * p - 23 * sin(p * .pi)
            return State(at: CGPoint(x: x, y: y), scale: 0.60 - 0.08 * p, turn: 8 + 82 * p, squash: 0)
        }
        let p = Ease.inCubic(Ease.seg(t, 1.86, 1.98))
        return State(at: CGPoint(x: above.x, y: above.y + 67 * p), scale: 0.52, turn: 90, squash: 0)
    }

    var body: some View {
        let ink = Color(hex: 0x101010)
        // The flap folds down 0.80 to 0.98, then turns into a soft fold line.
        let fold = Ease.inOutCubic(Ease.seg(t, 0.80, 0.98))
        let flapGone = Ease.inOutCubic(Ease.seg(t, 0.95, 1.06))
        let stamp = Ease.seg(t, 1.30, 1.36)
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white)
                Path { p in
                    p.move(to: CGPoint(x: 4, y: 5)); p.addLine(to: CGPoint(x: w / 2, y: h * 0.56)); p.addLine(to: CGPoint(x: w - 4, y: 5))
                }
                .stroke(ink.opacity(0.20 * flapGone), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                // The flap: a triangle hinged on the top edge, pointing up, then folded down.
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: w / 2, y: 36)); p.addLine(to: CGPoint(x: w, y: 0)); p.closeSubpath()
                }
                .fill(Color(hex: 0xF4F6FD))
                .overlay(Path { p in
                    p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: w / 2, y: 36)); p.addLine(to: CGPoint(x: w, y: 0))
                }.stroke(ink, style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round)))
                .scaleEffect(x: 1, y: -1 + 2 * fold, anchor: .top)
                .opacity(t >= 0.80 ? 1 - flapGone : 0)
                RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(ink, lineWidth: 1.9)
                SoftPaw().fill(Theme.action)
                    .frame(width: 22, height: 22)
                    .rotationEffect(.degrees(8))
                    .scaleEffect(1.18 - 0.18 * Ease.outBack(stamp, 2))
                    .opacity(t >= 1.30 ? 1 : 0)
                    .position(x: w * 0.70, y: h * 0.62)
            }
        }
    }
}

// MARK: - The mailbox

private struct Mailbox: View {
    var t: Double
    /// Drawn in the spec's pixels (231 x 369) at 0.85 / 3 points a pixel.
    static let k = 0.85 / 3
    static let size = CGSize(width: 231 * k, height: 369 * k)
    static let footIn = CGPoint(x: 106 * k, y: 355 * k)
    static let foot = CGPoint(x: 71.7, y: 490.7)
    static var slotY: Double { foot.y + (99 - 355) * k }

    /// It pops in beside Mei with a little overshoot, and swells once when the envelope goes in.
    static func appear(_ t: Double) -> Double {
        let s = 0.72 + 0.28 * Ease.spring(t, 0.70, hz: 2.0, decay: 6.5)
        let take = 0.04 * Ease.ring(t, 1.98, hz: 3.2, decay: 8) * (t >= 1.98 ? 1 : 0)
        return s * (1 + max(0, take))
    }

    var body: some View {
        let ink = Color(hex: 0x101010)
        let k = Self.k
        ZStack(alignment: .topLeading) {
            // Post.
            RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x1B2B4D))
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(ink, lineWidth: 1.6))
                .frame(width: 26 * k, height: 160 * k)
                .offset(x: 93 * k, y: 196 * k)
            // Box with a round top.
            UnevenRoundedRectangle(topLeadingRadius: 80 * k, bottomLeadingRadius: 10 * k,
                                   bottomTrailingRadius: 10 * k, topTrailingRadius: 80 * k, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x4A6AE0), Color(hex: 0x3D5AD6)], startPoint: .top, endPoint: .bottom))
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 80 * k, bottomLeadingRadius: 10 * k,
                                                bottomTrailingRadius: 10 * k, topTrailingRadius: 80 * k, style: .continuous)
                    .strokeBorder(ink, lineWidth: 1.9))
                .frame(width: 170 * k, height: 190 * k)
                .offset(x: 21 * k, y: 12 * k)
            // The slot and a little lock.
            Capsule().fill(Color(hex: 0x16244A))
                .frame(width: 109 * k, height: 12 * k)
                .offset(x: 51 * k, y: 93 * k)
            Circle().fill(Color(hex: 0x16244A))
                .frame(width: 12 * k, height: 12 * k)
                .offset(x: 100 * k, y: 148 * k)
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
    }

    /// The flag on the box's right side: lying flat, then flipping up with a spring at 1.98 s.
    struct Flag: View {
        var t: Double
        static var pivot: CGPoint {
            CGPoint(x: Mailbox.foot.x + (205 - 106) * Mailbox.k, y: Mailbox.foot.y + (134 - 355) * Mailbox.k)
        }
        static var tip: CGPoint { CGPoint(x: pivot.x + 12, y: pivot.y - 30) }

        var body: some View {
            let up = Ease.spring(t, 1.98, hz: 2.0, decay: 10) * (t >= 1.98 ? 1 : 0)
            let deg = -90 + 90 * up                  // counter-clockwise; -90 is flat
            let ink = Color(hex: 0x101010)
            let k = Mailbox.k
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 2).fill(Color(hex: 0x1B2B4D))
                    .frame(width: 10 * k, height: 100 * k)
                RoundedRectangle(cornerRadius: 3).fill(Color.white)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(ink, lineWidth: 1.5))
                    .frame(width: 58 * k, height: 40 * k)
                    .offset(x: 6 * k, y: -60 * k)
            }
            .frame(width: 70 * k, height: 100 * k, alignment: .bottomLeading)
            .rotationEffect(.degrees(-deg), anchor: UnitPoint(x: 5 * k / (70 * k), y: 1))
            .scaleEffect(Mailbox.appear(t), anchor: .bottomLeading)
            .opacity(Ease.seg(t, 0.70, 0.88))
            .position(x: Self.pivot.x + 35 * k - 5 * k, y: Self.pivot.y - 50 * k)
        }
    }
}

// MARK: - Mei

/// Mei's pose at time t: where the feet are, squash and lean, which arm and eyes.
private struct MeiDD {
    static let s = 1.25 / 3                     // points per art pixel
    static let feetIn = CGPoint(x: 209, y: 512) // in the 510 x 540 art

    var feet = CGPoint(x: 230, y: 473)
    var floorY = 473.0
    var lift = 0.0
    var sx = 1.0, sy = 1.0
    var lean = 0.0                              // degrees, counter-clockwise, from the feet
    var arm = "Hip", armTurn = 0.0              // left arm picture and its turn (ccw)
    var eyes = "Open", mouth = "Small"
    var lead = 0.0                              // ears and eyes ahead of the tilt (px)
    var ears = 0.0, tail = 0.0                  // degrees

    init(t: Double) {
        // Hop to the envelope.
        let hop = Ease.inOutCubic(Ease.seg(t, 1.04, 1.26))
        feet = CGPoint(x: 230 - 11.7 * hop, y: 473 + 8.7 * hop)
        floorY = feet.y
        lift = 15.3 * sin(hop * .pi) * (t > 1.04 && t < 1.26 ? 1 : 0)
        // The wink's small hop.
        let wh = Ease.seg(t, 2.56, 2.74)
        if wh > 0 && wh < 1 { lift += 4 * sin(wh * .pi) }

        // Squash and stretch.
        var squash = 0.06 * Ease.seg(t, 0.90, 1.04) * (t < 1.04 ? 1 : 0)
        if t >= 1.04 && t < 1.26 { squash = -0.05 * sin(hop * .pi) }
        if t >= 1.26 { squash += 0.06 * max(0, Ease.ring(t, 1.26, hz: 2.6, decay: 9)) }
        if t >= 1.30 { squash += 0.04 * max(0, Ease.ring(t, 1.30, hz: 3.0, decay: 9)) }
        if t >= 2.74 { squash += 0.03 * max(0, Ease.ring(t, 2.74, hz: 3.0, decay: 9)) }
        // The turn to you: a little narrower and taller, then back.
        let turn = pow(sin(Ease.seg(t, 2.18, 2.64) * .pi), 2)
        // Breathing once it all settles.
        let breath = t > 2.60 ? sin((t - 2.60) * 2 * .pi * 0.62) * Ease.seg(t, 2.60, 3.0) : 0
        sy = (1 - squash) * (1 + 0.012 * turn) * (1 + 0.011 * breath)
        sx = (1 + squash * 0.8) * (1 - 0.035 * turn) * (1 - 0.006 * breath)
        lift += 6 * turn

        // Lean toward the mailbox, then back; the wink's tilt to the right.
        lean = 7 * sin(Ease.seg(t, 1.50, 1.72) * .pi / 2) * (t < 1.86 ? 1 : 1 - Ease.inOutSine(Ease.seg(t, 1.86, 2.20)))
        let tiltIn = Ease.inOutCubic(Ease.seg(t, 2.56, 2.70))
        let tiltOut = Ease.inOutCubic(Ease.seg(t, 3.00, 3.20))
        lean += -6 * tiltIn * (1 - tiltOut)

        // Ears and eyes lead the tilt, settling late.
        let leadIn = Ease.inOutSine(Ease.seg(t, 2.56, 2.70)) * (1 - Ease.outBack(Ease.seg(t, 2.70, 2.86), 1.6))
        let leadBack = Ease.inOutSine(Ease.seg(t, 3.00, 3.20)) * (1 - Ease.outBack(Ease.seg(t, 3.20, 3.36), 1.6))
        lead = 3.5 * leadIn - 3.5 * leadBack

        // Ears and tail follow late, then sway idly.
        let lagLean = 7 * sin(Ease.seg(t, 1.58, 1.80) * .pi / 2) * (t < 1.94 ? 1 : 1 - Ease.inOutSine(Ease.seg(t, 1.94, 2.28)))
        ears = -lagLean * 0.4 + (t > 2.6 ? 1.5 * sin((t - 2.6) * 2 * .pi * 0.5) : 0)
        tail = lagLean * 0.8 + 4 * max(0, Ease.ring(t, 1.34, hz: 2.2, decay: 5)) + (t > 2.6 ? 3.5 * sin((t - 2.6) * 2 * .pi * 0.5) : 0)

        // The left arm.
        switch t {
        case ..<1.16: arm = "Hip"; armTurn = 0
        case ..<1.44: arm = "Down"; armTurn = 44 * Ease.inOutCubic(Ease.seg(t, 1.16, 1.30))
        case ..<1.56: arm = "Down"; armTurn = 44 - 74 * Ease.inOutCubic(Ease.seg(t, 1.44, 1.56))
        case ..<1.66: arm = "Up"; armTurn = 34.5 * (1 - Ease.outCubic(Ease.seg(t, 1.56, 1.68)))
        case ..<1.90:
            arm = "Up"; armTurn = 22 + 45.5 * Ease.inOutCubic(Ease.seg(t, 1.66, 1.90))
        case ..<2.48: arm = "Hip"; armTurn = 5 * Ease.ring(t, 1.90, hz: 3, decay: 8)
        case ..<2.64: arm = "Up"; armTurn = 67.5 - 79.5 * Ease.inOutCubic(Ease.seg(t, 2.48, 2.64))
        case ..<2.96:
            let w = Ease.envelope(t, 2.64, 2.96)
            arm = "Up"; armTurn = -12 + 12 * w * sin((t - 2.64) * 2 * .pi * 3.2)
        case ..<3.18: arm = "Up"; armTurn = -12 + 79.5 * Ease.inOutCubic(Ease.seg(t, 2.96, 3.18))
        default: arm = "Hip"; armTurn = 5 * Ease.ring(t, 3.18, hz: 3, decay: 8)
        }

        // Face.
        switch t {
        case ..<0.92: eyes = "Open"; mouth = "Small"
        case ..<1.44: eyes = "Down"; mouth = "Small"
        case ..<2.30: eyes = "Open"; mouth = t > 1.98 ? "W" : "Small"
        case ..<2.62: eyes = "Happy"; mouth = "Open"
        case ..<2.70: eyes = "Happy"; mouth = "W"
        case ..<3.00: eyes = "Wink"; mouth = "W"
        default: eyes = "Happy"; mouth = "W"
        }
    }

    /// Where the left paw is on the stage (the envelope rides it).
    var paw: CGPoint {
        let (pivot, tip): (CGPoint, CGPoint) = arm == "Up" ? (CGPoint(x: 160, y: 345), CGPoint(x: 90, y: 292))
                                                            : (CGPoint(x: 152, y: 332), CGPoint(x: 82, y: 382))
        let a = armTurn * .pi / 180
        let vx = tip.x - pivot.x, vy = tip.y - pivot.y
        // Counter-clockwise on screen (y down).
        let rx = vx * cos(a) + vy * sin(a), ry = -vx * sin(a) + vy * cos(a)
        return stage(CGPoint(x: pivot.x + rx, y: pivot.y + ry))
    }

    /// An art pixel of Mei to a point on the stage, through the squash and the lean.
    func stage(_ p: CGPoint) -> CGPoint {
        let dx = (p.x - Self.feetIn.x) * Self.s * sx
        let dy = (p.y - Self.feetIn.y) * Self.s * sy
        let a = lean * .pi / 180
        let rx = dx * cos(a) + dy * sin(a), ry = -dx * sin(a) + dy * cos(a)
        return CGPoint(x: feet.x + rx, y: feet.y - lift + ry)
    }
}

/// Mei from Home's parts, in two layers: everything but the left arm (behind the envelope), and the
/// left arm (in front of it).
private struct MeiBody: View {
    var coat: GojCoat
    var m: MeiDD
    var front: Bool

    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: x / 510, y: y / 540) }
    private func part(_ name: String) -> some View { Image(name).resizable().frame(width: 510, height: 540) }

    var body: some View {
        let fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        let shift = m.lead / MeiDD.s / 3       // spec pixels to art pixels
        ZStack {
            if front {
                let pivot = m.arm == "Up" ? at(160, 345) : m.arm == "Down" ? at(152, 332) : at(150, 330)
                part("HomeRigArmL" + m.arm + fur).rotationEffect(.degrees(-m.armTurn), anchor: pivot)
            } else {
                part("HomeRigTail" + fur).rotationEffect(.degrees(-m.tail), anchor: at(352, 440))
                part("HomeRigEarL" + fur).rotationEffect(.degrees(-m.ears), anchor: at(140, 172)).offset(x: shift)
                part("HomeRigEarR" + fur).rotationEffect(.degrees(-m.ears), anchor: at(300, 176)).offset(x: shift)
                part("HomeRigBodyNoArm" + fur)
                part("HomeRigEyes" + m.eyes + face).offset(x: shift)
                part("HomeRigMouth" + m.mouth + face)
                part("HomeRigArm" + fur)
            }
        }
        .frame(width: 510, height: 540)
        .scaleEffect(x: m.sx * MeiDD.s, y: m.sy * MeiDD.s, anchor: at(209, 512))
        .rotationEffect(.degrees(-m.lean), anchor: at(209, 512))
        .position(x: m.feet.x - (209 - 255) * 1, y: m.feet.y - m.lift - (512 - 270))
        .allowsHitTesting(false)
    }
}

// MARK: - Timing helpers

private enum Ease {
    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func inCubic(_ x: Double) -> Double { x * x * x }
    static func inOutCubic(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func inOutSine(_ x: Double) -> Double { -(cos(.pi * x) - 1) / 2 }
    static func outBack(_ x: Double, _ c: Double = 1.70158) -> Double {
        guard x > 0 else { return 0 }
        return 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
    static func ring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let u = t - at
        guard u >= 0 else { return 0 }
        return exp(-decay * u) * cos(2 * .pi * hz * u)
    }
    static func spring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let u = t - at
        guard u >= 0 else { return 0 }
        return 1 - exp(-decay * u) * cos(2 * .pi * hz * u)
    }
    static func envelope(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let p = seg(t, a, b)
        return p <= 0 || p >= 1 ? 0 : sin(p * .pi)
    }
}
