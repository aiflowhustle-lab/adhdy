import CoreText
import SwiftUI

/// The streak celebration (owner's pick, 2026-12-16; the film it comes from is in design/streak-film):
/// yesterday's number stands on a cloud, Mei comes up behind it, nudges it twice and pushes it off the
/// edge, as a cat does with a cup. Today's number drops onto Mei's ears, bounces up and stays above.
///
/// Nothing here is a video: every frame is drawn from the streak's number, Mei's parts (`Rig...`) in
/// the picked coat and the time since the start, so it works for any number and any coat.
struct StreakPushView: View {
    let days: Int
    let line: String            // read by VoiceOver with the number
    /// Fresh start (owner, 2026-12-18): the first tick after a lost streak. A grey 0 on the cloud,
    /// one paw tap, it flips up into a 1 that lands on Mei's ears; a shake, the sunglasses, a nod.
    var fresh = false
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var start = Date()
    @State private var settled = false
    @State private var buttonIn = false

    private var still: Bool { reduceMotion || voiceOver }

    /// Fresh start runs its first part faster (owner, 2026-12-18: "make the flow short"): scene time
    /// before the landing goes 1.4 times as fast, after it at normal speed.
    private var pace: Double { fresh ? 1.4 : 1 }
    private func sceneTime(_ real: Double) -> Double {
        let l = StreakScene.land / pace
        return real < l ? real * pace : StreakScene.land + (real - l)
    }
    private func real(_ scene: Double) -> Double {
        scene < StreakScene.land ? scene / pace : StreakScene.land / pace + (scene - StreakScene.land)
    }

    /// Debug builds: `-debug.streakAt 5.2` holds one instant, to look at it.
    private static let held: Double? = {
        #if DEBUG
        return UserDefaults.standard.object(forKey: "debug.streakAt") == nil ? nil : UserDefaults.standard.double(forKey: "debug.streakAt")
        #else
        return nil
        #endif
    }()

    var body: some View {
        let scene = StreakScene(days: fresh ? 1 : days, coat: .current, fresh: fresh)
        ZStack(alignment: .bottom) {
            Group {
                if still || Self.held != nil {
                    Canvas { g, size in scene.draw(g, size, Self.held ?? StreakScene.restful) }
                } else {
                    TimelineView(Beat(fps: settled ? 30 : 60)) { context in
                        Canvas { g, size in scene.draw(g, size, sceneTime(max(0, context.date.timeIntervalSince(start)))) }
                    }
                }
            }
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture(perform: skip)
            .accessibilityElement()
            .accessibilityLabel(fresh ? "Day 1. Here we go." : "\(days) days in a row. \(line)")
            .accessibilityAddTraits(.isHeader)

            Button {
                Haptics.typeTick()
                done()
            } label: {
                Text(fresh ? "Let's go" : "Keep it going")
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background {
                        RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(hex: 0x3F59C9)).offset(y: 4)
                        RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white)
                    }
            }
            .buttonStyle(PressScale())
            .padding(.horizontal, 44)
            .padding(.bottom, 28)
            .scaleEffect(buttonIn ? 1 : 0.9)
            .offset(y: buttonIn ? 0 : 60)
            .opacity(buttonIn ? 1 : 0)
            .allowsHitTesting(buttonIn)
        }
        .task(id: start) { await play() }
    }

    /// A tap while Mei is still busy with the old number goes straight to the new one.
    private func skip() {
        guard !still, Date().timeIntervalSince(start) < real(StreakScene.land - 0.35) else { return }
        start = Date().addingTimeInterval(-real(StreakScene.land - 0.3))
    }

    /// What is felt and heard, each at its moment.
    private func play() async {
        Haptics.prepareType()
        guard !still else {
            buttonIn = true
            Haptics.typeTick()
            GojSounds.shared.play(.streakLand)
            return
        }
        typealias S = StreakScene
        let beats: [(Double, () -> Void)] = fresh ? [
            (S.ears, { Haptics.typeTick(); GojSounds.shared.play(.peep) }),
            (S.n1, { Haptics.typeTick(); GojSounds.shared.play(.nudge) }),
            (S.flip, { Haptics.typeTick() }),
            (S.land, { Haptics.typeTick(); GojSounds.shared.play(.streakLand) }),
            (S.land + 0.5, { Haptics.typeTick() }),
            (S.shake, { Haptics.typeTick() }),
            (S.shades, { Haptics.typeTick(); GojSounds.shared.play(.shades) }),
            (S.nod + 0.1, { Haptics.typeTick() }),
            (S.button, { withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { buttonIn = true } }),
            (S.land + 4, { settled = true }),
        ] : [
            (S.ears, { Haptics.typeTick(); GojSounds.shared.play(.peep) }),
            (S.n1, { Haptics.typeTick(); GojSounds.shared.play(.nudge) }),
            (S.n2, { Haptics.typeTick(); GojSounds.shared.play(.nudge) }),
            (S.shove + 0.1, { Haptics.typeTick() }),
            (S.tip, { GojSounds.shared.play(.fall) }),
            (S.land, { Haptics.typeTick(); GojSounds.shared.play(.streakLand) }),
            (S.land + 0.5, { Haptics.typeTick() }),
            (S.shades, { Haptics.typeTick(); GojSounds.shared.play(.shades) }),
            (S.button, { withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { buttonIn = true } }),
            (S.land + 4, { settled = true }),
        ]
        for (at, act) in beats {
            let wait = real(at) - Date().timeIntervalSince(start)
            if wait < -0.1 { continue }             // skipped past
            if wait > 0 { try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000)) }
            guard !Task.isCancelled else { return }
            act()
        }
    }
}

// MARK: - The maths

private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
/// 0 at a, 1 at b.
private func part(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp((t - a) / (b - a)) }
private func easeOut(_ x: Double) -> Double { 1 - pow(1 - clamp(x), 3) }
private func easeInOut(_ x: Double) -> Double { let x = clamp(x); return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
private func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
/// 0 to 1 with a little overshoot; t in seconds.
private func spring(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
/// A wobble around 0 that dies out.
private func wobble(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
/// A fixed "random" number from 0 to 1.
private func noise(_ i: Int, _ s: Int) -> Double { let v = sin(Double(i) * 127.1 + Double(s) * 311.7) * 43758.5453; return v - floor(v) }
private func circle(_ c: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)) }
private func star(_ c: CGPoint, _ r: Double, _ turn: Double = 0) -> Path {
    var p = Path()
    for i in 0..<4 {
        let a = turn + Double(i) * .pi / 2, b = a + .pi / 4, n = a + .pi / 2
        let waist = P(c.x + cos(b) * r * 0.16, c.y + sin(b) * r * 0.16)
        if i == 0 { p.move(to: P(c.x + cos(a) * r, c.y + sin(a) * r)) }
        p.addCurve(to: P(c.x + cos(n) * r, c.y + sin(n) * r),
                   control1: P(waist.x + cos(a) * r * 0.1, waist.y + sin(a) * r * 0.1),
                   control2: P(waist.x + cos(n) * r * 0.1, waist.y + sin(n) * r * 0.1))
    }
    p.closeSubpath()
    return p
}

// MARK: - The scene

/// One instant of the celebration, drawn for a page 402 pt wide and scaled to the screen.
struct StreakScene {
    // The beats, in seconds.
    static let ears = 0.30, look = 0.70, side = 1.15
    static let n1 = 1.58, n2 = 2.02, shove = 2.42, tip = 2.66, back = 2.98, land = 3.40
    static let hug = land + 0.70, shades = land + 1.20, button = land + 1.35, peek = land + 2.1
    /// Fresh start: the 0 leaves the cloud flipping, Mei shakes off the dust, nods after the sunglasses.
    static let flip = n1 + 0.10, shake = land + 0.74, nod = shades + 0.32
    /// A quiet moment near the end: what Reduce Motion shows.
    static let restful = land + 5

    let days: Int
    let coat: GojCoat
    var fresh = false

    private let new: [String], old: [String]
    private let newHalf: Double, oldHalf: Double        // half the width of each number
    private let oldSize: Double

    private static let digit = 54.5                     // the width of one digit
    private static let ledge = 490.0, edge = 361.0      // the cloud's top, and its right end
    private static let ears0 = 324.0, hover = 246.0     // the ears' height, and the foot of the number above them
    private static let k = 0.3185                       // points per pixel of Mei's parts

    init(days: Int, coat: GojCoat, fresh: Bool = false) {
        self.days = days
        self.coat = coat
        self.fresh = fresh
        new = String(days).map(String.init)
        old = String(max(0, days - 1)).map(String.init)
        // Three digits or more are a little smaller on the cloud, so Mei still fits beside them.
        oldSize = old.count > 2 ? 2.2 / Double(old.count) : 1
        newHalf = Double(new.count) * Self.digit / 2
        oldHalf = Double(old.count) * Self.digit / 2 * oldSize
    }

    func draw(_ g0: GraphicsContext, _ size: CGSize, _ t: Double) {
        guard size.width > 0, size.height > 0 else { return }
        var g = g0
        let s = min(size.width / 402, size.height / 690)
        let w = size.width / s, h = size.height / s
        g.scaleBy(x: s, y: s)
        page(g, w, h, t)
        // On a shorter screen everything stands a little higher.
        g.translateBy(x: w / 2 - 201, y: (h - 874) * 0.56 + 5 * wobble(t - Self.land, 55, 12))
        sky(g, w, h, t)
        var c = g
        c.translateBy(x: pan(t), y: dip(t))
        let beside = t > Self.side + 0.12
        let onTop = t > Self.land + 0.28                // the jump brings Mei from behind the cloud onto it
        if !onTop { mei(c, t, front: false, paws: !beside) }
        cloud(c, t)
        if onTop {
            if fresh { dust(c, P(201, Self.ledge - 2), t - Self.shake, spread: 2.3) }  // off Mei's shake, behind
            shadow(c, 201, 62, 0.9 * easeInOut(part(t, Self.land + 0.36, Self.land + 0.52)))
            mei(c, t, front: false, paws: false)
        }
        yesterday(c, t)
        if beside { mei(c, t, front: true, paws: true) }
        today(g, t)
        sparks(g, t)
    }

    // MARK: Where things are

    /// The old number: two small nudges, then the push.
    private func oldX(_ t: Double) -> Double {
        if fresh { return 201 + 8 * easeOut(part(t, Self.n1, Self.n1 + 0.12)) }
        return 201 + 17 * easeOut(part(t, Self.n1, Self.n1 + 0.2)) + 25 * easeOut(part(t, Self.n2, Self.n2 + 0.2))
            + 124 * easeInOut(part(t, Self.shove, Self.tip + 0.04))
    }
    private func meiX(_ t: Double) -> Double {
        let gap = oldHalf + 53.5
        if t < Self.side { return 201 }
        if t < Self.back {
            let ready = 6 * (1 - part(t, Self.n1 - 0.2, Self.n1))
            return mix(201, min(oldX(t), 336) - gap + ready, easeInOut(part(t, Self.side, Self.side + 0.4)))
        }
        return mix(336 - gap, 201, easeInOut(part(t, Self.back, Self.back + 0.36)))
    }
    private func pan(_ t: Double) -> Double {
        if fresh { return 0 }
        return -62 * easeInOut(part(t, Self.shove - 0.25, Self.tip + 0.06)) * (1 - easeInOut(part(t, Self.back - 0.12, Self.back + 0.38)))
    }
    private func dip(_ t: Double) -> Double {
        13 * wobble(t - Self.land, 15, 6) + 2 * sin(t * 1.5) - (fresh ? 0 : 5 * wobble(t - Self.tip - 0.15, 14, 7))
    }

    // MARK: The page: a pale sky, then our blue spreads from where the number lands

    private func page(_ g: GraphicsContext, _ w: Double, _ h: Double, _ t: Double) {
        g.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
               with: .linearGradient(Gradient(colors: [Color(hex: 0xCDDBFF), Color(hex: 0xE9EFFF)]), startPoint: .zero, endPoint: P(0, h)))
    }

    private func sky(_ g: GraphicsContext, _ w: Double, _ h: Double, _ t: Double) {
        let b = t - Self.land, centre = P(201, Self.ears0), slide = pan(t) * 0.35
        let top = -(h - 874) * 0.56
        let all = Path(CGRect(x: 201 - w / 2 - 20, y: top - 20, width: w + 40, height: h + 40))
        let reach = hypot(w / 2 + 20, max(centre.y - top, top + h - centre.y) + 20)
        func spread(_ late: Double) -> Double { reach * 1.02 * easeOut((b - late) / 0.6) }

        if spread(0.1) < reach { clouds(g, t, slide, 0.72) }
        guard b > 0 else { return }
        for (late, colour) in [(0.0, Color.white), (0.05, Color(hex: 0xA9BCFF))] {
            let r = spread(late)
            if r > 0, r < reach { g.fill(circle(centre, r), with: .color(colour)) }
        }
        let r = spread(0.1)
        guard r > 0 else { return }
        var i = g
        if r < reach { i.clip(to: circle(centre, r)) }
        i.fill(all, with: .linearGradient(Gradient(stops: [.init(color: Theme.periLight, location: 0), .init(color: Theme.peri, location: 0.5),
                                                           .init(color: Color(hex: 0x5F7EEF), location: 1)]), startPoint: P(0, top), endPoint: P(0, top + h)))
        i.fill(circle(P(201, 330), 300), with: .radialGradient(Gradient(colors: [.white.opacity(0.32), .white.opacity(0)]),
                                                               center: P(201, 330), startRadius: 0, endRadius: 300))
        clouds(i, t, slide, 0.17)
        for n in 0..<30 {
            let s = easeOut(part(b, 0.35 + 0.9 * noise(n, 3), 0.85 + 0.9 * noise(n, 3)))
            let at = P(12 + 378 * noise(n, 1), n < 22 ? 24 + 290 * noise(n, 2) : 620 + 220 * noise(n, 2))
            // None behind the number.
            guard s > 0, abs(at.x - 201) > newHalf + 34 || at.y < 150 || at.y > 300 else { continue }
            let twinkle = 0.55 + 0.45 * sin(t * (1.6 + 1.6 * noise(n, 4)) + Double(n) * 1.9)
            if n % 3 == 0 {
                i.fill(star(at, (6 + 7 * noise(n, 5)) * s * (0.7 + 0.3 * twinkle)), with: .color(.white.opacity(0.85 * twinkle * s)))
            } else {
                i.fill(circle(at, 1.2 + 1.3 * noise(n, 5)), with: .color(.white.opacity(0.75 * twinkle * s)))
            }
        }
    }

    /// A small cloud, one point from its middle to its end.
    private static let puff: Path = {
        var p = Path(roundedRect: CGRect(x: -1, y: -0.16, width: 2, height: 0.46), cornerRadius: 0.23)
        for q in [(-0.48, -0.10, 0.30), (-0.02, -0.28, 0.44), (0.48, -0.10, 0.31)] { p = p.union(circle(P(q.0, q.1), q.2)) }
        return p
    }()
    private func clouds(_ g: GraphicsContext, _ t: Double, _ slide: Double, _ opacity: Double) {
        for (n, q) in [(48.0, 112.0, 0.85), (350, 82, 0.7), (352, 262, 0.55), (34, 300, 0.5), (60, 716, 0.75), (364, 660, 0.6)].enumerated() {
            let place = CGAffineTransform(translationX: q.0 + slide * q.2 + 8 * sin(t * 0.45 + Double(n) * 2), y: q.1).scaledBy(x: 62 * q.2, y: 62 * q.2)
            g.fill(Self.puff.applying(place), with: .color(.white.opacity(opacity)))
        }
    }

    // MARK: The cloud everything stands on

    private static let stand: Path = {
        var p = Path(roundedRect: CGRect(x: 402 - edge, y: ledge, width: 2 * (edge - 201), height: 66), cornerRadius: 33, style: .continuous)
        for q in [(106.0, 48.0, 38.0), (176, 58, 46), (252, 54, 43), (312, 42, 31)] { p = p.union(circle(P(q.0, ledge + q.1), q.2)) }
        return p
    }()
    private func cloud(_ g: GraphicsContext, _ t: Double) {
        let under = Self.stand.offsetBy(dx: 0, dy: 8), blue = easeInOut(part(t, Self.land, Self.land + 0.35))
        g.fill(under, with: .color(Color(hex: 0xA9BCFF).opacity(0.75)))
        if blue > 0 { g.fill(under, with: .color(Theme.action.opacity(0.45 * blue))) }
        g.fill(Self.stand, with: .linearGradient(Gradient(colors: [.white, .white, Color(hex: 0xE6EDFF)]),
                                                 startPoint: P(0, Self.ledge), endPoint: P(0, Self.ledge + 104)))
    }
    private func shadow(_ g: GraphicsContext, _ x: Double, _ r: Double, _ opacity: Double) {
        guard opacity > 0 else { return }
        var c = g
        c.translateBy(x: x, y: Self.ledge + 5)
        c.scaleBy(x: 1, y: 0.10)
        c.fill(circle(.zero, r), with: .radialGradient(Gradient(colors: [Theme.action.opacity(0.34 * opacity), Theme.action.opacity(0)]),
                                                       center: .zero, startRadius: r * 0.39, endRadius: r))
    }

    // MARK: The numbers

    private static let face = Font.custom("Nunito-Black", fixedSize: 94)

    /// A number with a thick edge under it. Its foot's middle is at the origin.
    private func digits(_ g: GraphicsContext, _ s: [String], _ top: Color, _ low: Color, _ side: Color, depth: Int) {
        for (n, d) in s.enumerated() {
            let x = (Double(n) - Double(s.count - 1) / 2) * Self.digit
            var r = g.resolve(Text(d).font(Self.face))
            r.shading = .color(side)
            for q in 0..<depth { g.draw(r, at: P(x, -33.5 - Double(q))) }
            r.shading = .linearGradient(Gradient(colors: [top, low]), startPoint: P(0, -67), endPoint: P(0, 0))
            g.draw(r, at: P(x, -33.5 - Double(depth)))
        }
    }

    private func yesterday(_ g: GraphicsContext, _ t: Double) {
        if fresh { return zero(g, t) }
        guard t < Self.back + 0.2 else { return }
        let a = t - Self.tip, x = oldX(t), foot = Self.ledge + 4
        var c = g
        if a <= 0 {                                     // it stands, and rocks a little with each nudge
            let rock = -5 * wobble(t - Self.n1, 20, 8) - 6 * wobble(t - Self.n2, 20, 8) - 3 * sin(part(t, Self.shove, Self.tip) * .pi)
            shadow(g, x, oldHalf + 7.5, 1 - part(x, 285, 335))
            c.translateBy(x: x - oldHalf + 8, y: foot)
            c.rotate(by: .degrees(max(-5, min(0, rock))))
            c.translateBy(x: oldHalf - 8, y: 0)
        } else {                                        // over the edge: it tips, slides, drops
            let turn = 78 * pow(min(a, 0.3) / 0.3, 2) + 280 * max(0, a - 0.3), fall = max(0, a - 0.15)
            c.translateBy(x: x - 12 + 90 * a + 50 * fall, y: foot + 1250 * fall * fall)
            c.rotate(by: .degrees(turn))
            c.translateBy(x: 12, y: 0)
        }
        c.scaleBy(x: oldSize, y: oldSize)
        digits(c, old, Color(hex: 0xC3CDE8), Color(hex: 0xA9B6DA), Color(hex: 0x8795C4), depth: 4)
    }

    /// Fresh start: the grey 0 rocks at the tap, then hops off the cloud and flies up out of sight,
    /// turning on itself; at its first edge-on turn it is the white 1 that later drops onto Mei.
    private func zero(_ g: GraphicsContext, _ t: Double) {
        let a = t - Self.flip, foot = Self.ledge + 4
        guard a < 1.3 else { return }
        let x = oldX(t)
        if a <= 0 {
            let rock = -6 * wobble(t - Self.n1, 20, 8)
            shadow(g, x, oldHalf + 7.5, 1)
            var c = g
            c.translateBy(x: x - oldHalf + 8, y: foot)
            c.rotate(by: .degrees(max(-6, min(0, rock))))
            c.translateBy(x: oldHalf - 8, y: 0)
            digits(c, old, Color(hex: 0xC3CDE8), Color(hex: 0xA9B6DA), Color(hex: 0x8795C4), depth: 4)
            return
        }
        shadow(g, x, (oldHalf + 7.5) * (1 - part(a, 0, 0.3)), 1 - part(a, 0, 0.3))
        dust(g, P(x, foot - 4), a)
        // Up off the cloud turning twice, a short float as the 1, then up and away.
        let turn = 2 * .pi * 2 * easeOut(part(a, 0, 0.55)), sx = cos(turn)
        let away = max(0, a - 0.85)
        var c = g
        c.translateBy(x: mix(x, 201, easeInOut(part(a, 0, 0.55))),
                      y: foot - 150 * easeOut(part(a, 0, 0.5)) + 6 * sin(max(0, a - 0.5) * 9) - 2600 * away * away)
        c.scaleBy(x: max(0.04, abs(sx)) * (sx < 0 ? -1 : 1), y: 1 + 0.06 * sin(part(a, 0, 0.14) * .pi))
        if turn < .pi / 2 {
            digits(c, old, Color(hex: 0xC3CDE8), Color(hex: 0xA9B6DA), Color(hex: 0x8795C4), depth: 4)
        } else {
            digits(c, new, .white, Color(hex: 0xD5E0FF), Theme.action, depth: 5)
        }
    }

    /// Soft puffs of pale blue dust where something leaves the cloud, or off Mei's shake.
    private func dust(_ g: GraphicsContext, _ at: CGPoint, _ a: Double, spread: Double = 1) {
        guard a > 0, a < 0.9 else { return }
        for n in 0..<7 {
            let side = Double(n) / 6 * 2 - 1, far = (24 + 30 * noise(n, 61)) * spread * easeOut(a / 0.6)
            var c = g
            c.opacity = 0.85 * (1 - part(a, 0.35, 0.9))
            let place = CGAffineTransform(translationX: at.x + side * far * 1.6, y: at.y - 6 - 18 * noise(n, 62) * easeOut(a / 0.5) - 10 * a)
                .scaledBy(x: (9 + 7 * noise(n, 63)) * (0.6 + 0.6 * easeOut(a / 0.4)), y: (9 + 7 * noise(n, 63)) * (0.6 + 0.6 * easeOut(a / 0.4)))
            c.fill(Self.puff.applying(place), with: .color(Color(hex: 0xC9D6FF)))
        }
    }

    /// It drops onto Mei's ears, bounces up and stays above.
    private func today(_ g: GraphicsContext, _ t: Double) {
        let l = t - Self.land
        guard l > -0.30 else { return }
        let drop = part(t, Self.land - 0.30, Self.land), up = spring(l - 0.09, 9.5, 5.5)
        let y = l < 0 ? Self.ears0 - 440 * (1 - drop * drop)
            : mix(Self.ears0 + 38 * sin(part(l, 0, 0.16) * .pi), Self.hover, up) + 3.5 * sin((l - 1) * 1.9) * part(l, 0.8, 1.6)
        let w = l > 0 ? exp(-7 * l) * cos(21 * l) : 0, glow = easeOut(part(l, 0.25, 0.7))
        if glow > 0 {
            g.fill(circle(P(201, y - 34), 120), with: .radialGradient(Gradient(colors: [.white.opacity(0.30 * glow), .white.opacity(0)]),
                                                                      center: P(201, y - 34), startRadius: 20, endRadius: 120))
        }
        var c = g
        c.translateBy(x: 201, y: y)
        c.rotate(by: .degrees(7 * wobble(l, 9, 3.2)))
        c.scaleBy(x: 1 + 0.18 * w - (l < 0 ? 0.05 : 0), y: 1 - 0.24 * w + (l < 0 ? 0.10 : 0))
        // Blue on the pale page, white on the blue one.
        let white = part(l, 0.10, 0.16)
        if white < 1 { digits(c, new, Color(hex: 0x8FA8FA), Color(hex: 0x4B69E4), Color(hex: 0x2C409F), depth: 5) }
        if white > 0 {
            var b = c
            b.opacity = white
            digits(b, new, .white, Color(hex: 0xD5E0FF), Theme.action, depth: 5)
        }
        // Light runs over it once.
        let q = part(t, Self.land + 0.9, Self.land + 1.5)
        if q > 0, q < 1 {
            let x = mix(-newHalf - 45, newHalf + 45, easeInOut(q)), shine = Color(hex: 0x9FB4FF)
            for (n, d) in new.enumerated() {
                var r = c.resolve(Text(d).font(Self.face))
                r.shading = .linearGradient(Gradient(stops: [.init(color: shine.opacity(0), location: 0.3), .init(color: shine.opacity(0.75), location: 0.5),
                                                             .init(color: shine.opacity(0), location: 0.7)]), startPoint: P(x - 45, -55), endPoint: P(x + 45, -15))
                c.draw(r, at: P((Double(n) - Double(new.count - 1) / 2) * Self.digit, -38.5))
            }
        }
        // "days in a row", letter by letter.
        for (n, letter) in (fresh ? Self.freshLabel : Self.label).enumerated() {
            let a = l - 0.50 - Double(n) * 0.025, s = spring(a, 13, 8)
            guard a > 0 else { break }
            var c = g
            c.opacity = min(1, a * 9)
            c.translateBy(x: 201 + letter.x, y: y + 25 + 12 * (1 - s))
            c.scaleBy(x: 0.7 + 0.3 * s, y: 0.7 + 0.3 * s)
            c.draw(Text(letter.text).font(.custom("Nunito-ExtraBold", fixedSize: 21)).foregroundColor(.white), at: .zero, anchor: .leading)
        }
    }

    /// The letters of "days in a row" and where each starts, measured once.
    private static let label = letters("days in a row")
    private static let freshLabel = letters("Here we go.")
    private static func letters(_ words: String) -> [(text: String, x: Double)] {
        let font = CTFontCreateWithName("Nunito-ExtraBold" as CFString, 21, nil)
        func width(_ s: String) -> Double {
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.init(kCTFontAttributeName as String): font]))
            return CTLineGetTypographicBounds(line, nil, nil, nil)
        }
        let all = width(words)
        return words.indices.map { (String(words[$0]), width(String(words[..<$0])) - all / 2) }
    }

    /// A small splash where the number lands: paws, stars and dots.
    private func sparks(_ g: GraphicsContext, _ t: Double) {
        let b = t - Self.land
        guard b > 0, b < 2.6 else { return }
        for n in 0..<30 {
            let left = n % 2 == 0, way = left ? -1.0 : 1.0
            let a = (left ? Double.pi : 0) - way * (0.12 + 1.15 * noise(n, 41))
            let far = 620 * (0.4 + 0.6 * noise(n, 42)) * (1 - exp(-3.4 * b)) / 3.4, life = 1.5 + noise(n, 43)
            var c = g
            c.opacity = min(1, b * 20) * (1 - part(b, life - 0.5, life))
            guard c.opacity > 0 else { continue }
            c.translateBy(x: 201 + way * (newHalf - 4.5) + cos(a) * far, y: Self.ears0 - 20 + sin(a) * far + 42 * b * b)
            c.rotate(by: .degrees(Double(n * 53) + (noise(n, 44) - 0.5) * 260 * b))
            let z = 7 + 6 * noise(n, 45)
            switch n % 3 {
            case 0: c.fill(SoftPaw().path(in: CGRect(x: -z * 0.95, y: -z * 0.95, width: z * 1.9, height: z * 1.9)), with: .color(Color(hex: 0xCBD8FF)))
            case 1: c.fill(star(.zero, z * 1.15), with: .color(.white))
            default: c.fill(circle(.zero, z * 0.36), with: .color(.white))
            }
        }
    }

    // MARK: Mei. `front`: only the paws, over the number

    private func mei(_ g0: GraphicsContext, _ t: Double, front: Bool, paws: Bool) {
        let l = t - Self.land, sh = t - Self.shades
        let up = min(1.06, 0.69 * spring(t - Self.ears, 12, 9) + 0.31 * spring(t - Self.look, 12, 9))
        guard up > 0.01 else { return }
        var eyes = "RigEyesOpen", mouth = "RigMouthSmall", sx = 1.0, sy = 1.0, turn = 0.0, lift = 0.0, wag = 3.4

        // Behind the number: the eyes come up, look at it, then at you.
        if t > Self.look + 0.12, t < Self.look + 0.42 { eyes = "RigEyesDown" }
        let blink = t - Self.look - 0.56
        if blink > 0, blink < 0.16 { eyes = blink > 0.05 && blink < 0.11 ? "RigEyesClosed" : "RigEyesHalf" }
        sy += 0.07 * wobble(t - Self.ears, 14, 7) + 0.06 * wobble(t - Self.look, 14, 7)

        // To the side in small steps, and back.
        for (q, lean) in [(part(t, Self.side, Self.side + 0.4), -5.0), (part(t, Self.back, Self.back + 0.36), -4.0)] where q > 0 && q < 1 {
            lift += 5 * abs(sin(q * 3 * .pi))
            turn += lean * sin(q * .pi)
        }

        // The paw goes out, touches, and each time Mei checks whether you are watching.
        var out = easeInOut(part(t, Self.side + 0.20, Self.n1)) * 0.8
        for n in fresh ? [Self.n1] : [Self.n1, Self.n2] {
            out += 0.35 * sin(part(t - n, -0.06, 0.30) * .pi)
            turn += 3.5 * sin(part(t - n, -0.1, 0.36) * .pi)
        }
        if t > Self.side + 0.28 { eyes = "RigEyesDown" }
        if t > Self.n1 + 0.14 { eyes = "RigEyesOpen" }
        if fresh {
            if t > Self.flip + 0.08 { eyes = "RigEyesWow"; mouth = "RigMouthOpen" }       // it flips away
            if t > Self.flip + 0.75 { eyes = "RigEyesOpen"; mouth = "RigMouthSmall" }   // waits for it
        } else {
        if t > Self.n2 - 0.08 { eyes = "RigEyesDown" }
        if t > Self.n2 + 0.17 { eyes = "RigEyesHalf"; mouth = "RigMouthSmile" }
        }
        if !fresh, t > Self.shove - 0.06 {
            let p = sin(part(t, Self.shove - 0.04, Self.tip + 0.3) * .pi)
            eyes = "RigEyesHalf"
            turn += 9 * p
            out += 0.5 * p
            wag = 9
        }
        if !fresh, t > Self.tip + 0.12 { eyes = "RigEyesDown" }                         // watches it go
        if !fresh, t > Self.tip + 0.30 { eyes = "RigEyesHappy"; mouth = "RigMouthSmile" } // very pleased
        out *= 1 - easeInOut(part(t, Self.back - 0.1, Self.back + 0.13))

        // The new one lands on the ears; Mei jumps up onto the cloud.
        var cheer = 0.0
        if l > -0.02 {
            eyes = l < 0.16 ? "RigEyesClosed" : "RigEyesWow"
            mouth = l < 0.16 ? "RigMouthSmall" : "RigMouthOpen"
            wag = 11
            let bonk = sin(part(l, -0.01, 0.17) * .pi)
            sy -= 0.24 * bonk
            sx += 0.17 * bonk
            lift += 40 * sin(part(l, 0.14, 0.50) * .pi)
            let a = l - 0.50, air = sin(part(l, 0.14, 0.42) * .pi)
            let w = a > 0 ? exp(-9 * a) * cos(22 * max(0, a - 0.04)) * (1 - exp(-42 * a)) : 0
            sy += 0.10 * air - 0.18 * w
            sx += 0.14 * w - 0.06 * air
            cheer = easeOut(part(l, 0.13, 0.26)) * (1 - easeInOut(part(t, Self.hug - 0.12, Self.hug + 0.14)))
            if l > 0.46 { eyes = "RigEyesHappy" }
            if t > Self.hug + 0.22 { eyes = "RigEyesOpen"; mouth = "RigMouthSmile"; wag = 3.4 }
            let calm = part(t, Self.hug + 0.3, Self.hug + 0.8)
            sy += 0.010 * sin(t * 2.3) * calm
            turn += 1.2 * sin(t * 1.7) * calm
        }

        // The sunglasses come down, and now and then Mei winks over them.
        let on = sh < -0.16 ? 0 : sh < 0 ? pow(part(sh, -0.16, 0), 3) : 1
        let p = t < Self.peek ? t - Self.peek : (t - Self.peek).truncatingRemainder(dividingBy: 7)
        let over = easeInOut(part(p, 0, 0.3)) * (1 - easeInOut(part(p, 1.0, 1.22)))
        if sh > 0 {
            let w = exp(-10 * sh) * sin(26 * sh)
            sy -= 0.07 * w
            sx += 0.05 * w
        }
        turn += 3.5 * over
        // Fresh start: a quick shake off the dust, and a cool nod after the sunglasses.
        if fresh {
            let k = part(t, Self.shake, Self.shake + 0.36)
            if k > 0, k < 1 { turn += 7 * sin(k * 5 * .pi) * sin(k * .pi); eyes = "RigEyesClosed" }
            let nod = sin(part(t, Self.nod, Self.nod + 0.42) * .pi)
            lift -= 7 * nod
            sy -= 0.03 * nod
        }
        let reach = easeInOut(part(sh, -0.42, -0.18)) * (1 - easeInOut(part(sh, 0.04, 0.34)))
        let push = sin(part(p, 0.92, 1.5) * .pi)

        var g = g0
        if !front, l < 0.28 { g.clip(to: Path(CGRect(x: -200, y: -200, width: 1000, height: Self.ledge + 218))) }
        g.translateBy(x: meiX(t), y: Self.ledge + (l > 0.28 ? 15 : 18) + 186 * (1 - up) - lift)
        g.rotate(by: .degrees(turn))
        g.scaleBy(x: Self.k * sx, y: Self.k * sy)
        g.translateBy(x: -258, y: -667)

        let canvas = CGRect(origin: .zero, size: GojRig.canvas)
        /// One of Mei's parts, turned around a point and moved. Fur once per coat, light lines on dark fur.
        func draw(_ name: String, in g: GraphicsContext, dx: Double = 0, dy: Double = 0, turn: Double = 0, at: CGPoint = .zero) {
            let fur = name.hasPrefix("RigBody") || name.hasPrefix("RigTail") || name.hasPrefix("RigPaw")
            let face = name.hasPrefix("RigEyes") || name.hasPrefix("RigMouth")
            var c = g
            c.translateBy(x: at.x + dx, y: at.y + dy)
            c.rotate(by: .degrees(turn))
            c.translateBy(x: -at.x, y: -at.y)
            if name == "RigGlasses" { c.clip(to: Self.lenses) }     // the picture also holds lashes
            c.draw(Image(fur ? name + coat.suffix : face && coat.lightFace ? name + "Light" : name), in: canvas)
        }

        if !front {
            draw("RigTail", in: g, turn: (wag > 8 ? 12 : 7) * sin(t * wag), at: P(415, 588))
            draw("RigBodyBare", in: g)
            if on < 1 || over > 0 {
                var c = g
                c.opacity = on < 1 ? 1 : clamp(over * 2.5)
                if over > 0.5, p > 0.52, p < 0.86 {                 // a wink: one eye of each pair
                    var l = c, r = c
                    l.clip(to: Path(CGRect(x: 0, y: 0, width: 262, height: 700)))
                    r.clip(to: Path(CGRect(x: 262, y: 0, width: 388, height: 700)))
                    draw("RigEyesOpen", in: l)
                    draw("RigEyesHappy", in: r)
                } else {
                    draw(eyes, in: c)
                }
            }
            draw(mouth, in: g)
            let dy = -112 * (1 - on) + (sh > 0 ? -16 * abs(sin(sh * 13)) * exp(-8 * sh) : 0) + 72 * over
            draw("RigGlasses", in: g, dx: -3 * over, dy: dy, turn: 6 * wobble(sh, 22, 7) - 5 * over, at: P(260, 327))
            glint(g, -3 * over, dy, part(sh, 0.2, 0.6))
            glint(g, -3 * over, dy, part(p, 1.2, 1.6))
            let q = part(sh, 0.42, 0.97)
            if q > 0, q < 1 { g.fill(star(P(341, 309 + dy), 40 * sin(q * .pi), q * 1.2), with: .color(.white)) }
        }
        guard paws else { return }
        let pump = 7 * sin(t * 14) * cheer, high = 1.3 * cheer
        let l0 = max(high, 2.5 * reach * (1 - 0.35 * on), 1.5 * push), h = min(l0, 1.5), more = max(0, l0 - 1.5)
        draw("RigPawL", in: g, dx: 11 * h + 34 * more, dy: -45 * h - 120 * more + pump, turn: 55 * h + 10 * more, at: P(97, 465))
        draw("RigPawR", in: g, dx: -11 * high + 36 * out, dy: -45 * high - pump - 22 * out, turn: -55 * high - 62 * out, at: P(413, 465))
    }

    /// The two lenses and the bridge between them.
    private static let lenses: Path = {
        var p = circle(P(200.5, 321), 58)
        p = p.union(circle(P(318.5, 333.5), 58))
        return p.union(Path(CGRect(x: 240, y: 300, width: 45, height: 50)))
    }()

    /// A band of light across the lenses.
    private func glint(_ g: GraphicsContext, _ dx: Double, _ dy: Double, _ q: Double) {
        guard q > 0, q < 1 else { return }
        var c = g
        c.translateBy(x: dx, y: dy)
        var both = circle(P(200.5, 321), 51)
        both.addPath(circle(P(318.5, 333.5), 51))
        c.clip(to: both)
        let x = mix(110, 440, easeInOut(q))
        var band = Path()
        band.addLines([P(x, 250), P(x + 34, 250), P(x - 26, 400), P(x - 60, 400)])
        band.closeSubpath()
        c.fill(band, with: .color(.white.opacity(0.6)))
    }
}
