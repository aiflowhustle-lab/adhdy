import SwiftUI

/// "Mei is making your plan" (owner, 2026-12-19: after the first-habit cards, a moment as good as the
/// streak's cloud, "so they feel the app is making a personalized experience for them"). Our own story
/// in the streak's world: Mei peeks up behind the cloud, a blank card floats down above her, the
/// person's own habits fly in from the sky one by one and write themselves onto it with a tick, Mei
/// nods at each. Then she jumps and boops the card: a blue paw stamp lands on it, our blue spreads
/// from the stamp, "Made just for you.", the sunglasses come down, a wink.
///
/// Every frame is drawn from the habits, Mei's parts (`Rig...`) in the coat and the time since the start.
struct PlanBuildingScreen: View {
    /// Home's first habits, as the welcome will set them.
    var habits: [Habit]
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var start = Date()
    @State private var settled = false
    @State private var buttonIn = false

    private var still: Bool { reduceMotion || voiceOver }
    private var scene: PlanScene { PlanScene(habits: Array(habits.prefix(6)), coat: .current, name: MeiName.shown) }

    /// Debug builds: `-debug.planAt 3.2` holds one instant, to look at it.
    private static let held: Double? = {
        #if DEBUG
        return UserDefaults.standard.object(forKey: "debug.planAt") == nil ? nil : UserDefaults.standard.double(forKey: "debug.planAt")
        #else
        return nil
        #endif
    }()

    var body: some View {
        let scene = self.scene
        ZStack(alignment: .bottom) {
            Group {
                if still || Self.held != nil {
                    Canvas { g, size in scene.draw(g, size, Self.held ?? scene.restful) }
                } else {
                    TimelineView(Beat(fps: settled ? 30 : 60)) { context in
                        Canvas { g, size in scene.draw(g, size, max(0, context.date.timeIntervalSince(start))) }
                    }
                }
            }
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture(perform: skip)
            .accessibilityElement()
            .accessibilityLabel("Made just for you. Your first habits: " + habits.prefix(6).map(\.title).joined(separator: ", "))
            .accessibilityAddTraits(.isHeader)

            Button {
                Haptics.typeTick()
                onDone()
            } label: {
                Text("Let's go")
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
        .background(Color(hex: 0xCDDBFF).ignoresSafeArea())
        .task(id: start) { await play() }
    }

    /// A tap while the habits are still flying in goes straight to the stamp.
    private func skip() {
        guard !still, Date().timeIntervalSince(start) < scene.stamp - 0.5 else { return }
        start = Date().addingTimeInterval(-(scene.stamp - 0.45))
    }

    /// What is felt, each at its moment (vibration only, no sounds).
    private func play() async {
        Haptics.prepareType()
        guard !still else {
            buttonIn = true
            Haptics.typeTick()
            return
        }
        let s = scene
        var beats: [(Double, () -> Void)] = [(PlanScene.peep, { Haptics.typeTick() }), (PlanScene.cardIn + 0.42, { Haptics.typeTick() })]
        for i in s.habits.indices { beats.append((s.rowAt(i), { Haptics.typeTick() })) }
        beats += [
            (s.jump, { Haptics.typeTick() }),
            (s.stamp, { Haptics.typeTick() }),
            (s.stamp + 0.45, { Haptics.typeTick() }),
            (s.shades, { Haptics.typeTick() }),
            (s.button, { withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { buttonIn = true } }),
            (s.stamp + 4, { settled = true }),
        ]
        for (at, act) in beats.sorted(by: { $0.0 < $1.0 }) {
            let wait = at - Date().timeIntervalSince(start)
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
private func part(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp((t - a) / (b - a)) }
private func easeOut(_ x: Double) -> Double { 1 - pow(1 - clamp(x), 3) }
private func easeInOut(_ x: Double) -> Double { let x = clamp(x); return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
private func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
private func spring(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
private func wobble(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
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

/// One instant, drawn for a page 402 pt wide and scaled to the screen (as the streak celebration).
struct PlanScene {
    let habits: [Habit]
    let coat: GojCoat
    let name: String

    // The beats, in seconds.
    static let peep = 0.25, cardIn = 0.55
    func rowAt(_ i: Int) -> Double { 1.35 + Double(i) * 0.42 }
    var lastRow: Double { rowAt(max(0, habits.count - 1)) }
    var jump: Double { lastRow + 0.55 }
    var stamp: Double { jump + 0.28 }
    var land: Double { stamp + 0.36 }
    var shades: Double { stamp + 1.15 }
    var button: Double { stamp + 1.3 }
    var peek: Double { stamp + 2.2 }
    var restful: Double { stamp + 5 }

    // Places.
    private static let ledge = 682.0, edge = 361.0
    private static let k = 0.3185                       // points per pixel of Mei's parts
    private static let cardW = 304.0, rowH = 30.0, gap = 5.0, pad = 13.0
    private var cardH: Double { Self.pad * 2 + Double(max(1, habits.count)) * Self.rowH + Double(max(0, habits.count - 1)) * Self.gap }
    private static let cardBottom = 404.0
    private var cardTop: Double { Self.cardBottom - cardH }
    private var stampAt: CGPoint { P(201 + Self.cardW / 2 - 30, Self.cardBottom - 18) }

    func draw(_ g0: GraphicsContext, _ size: CGSize, _ t: Double) {
        guard size.width > 0, size.height > 0 else { return }
        var g = g0
        let s = min(size.width / 402, size.height / 690)
        let w = size.width / s, h = size.height / s
        g.scaleBy(x: s, y: s)
        g.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
               with: .linearGradient(Gradient(colors: [Color(hex: 0xCDDBFF), Color(hex: 0xE9EFFF)]), startPoint: .zero, endPoint: P(0, h)))
        g.translateBy(x: w / 2 - 201, y: (h - 874) * 0.56 + 4 * wobble(t - stamp, 55, 12))
        sky(g, w, h, t)
        let onTop = t > land - 0.12
        if !onTop { mei(g, t, behind: true) }
        cloud(g, t)
        if onTop {
            shadow(g, 62, 0.9 * easeInOut(part(t, land - 0.1, land + 0.1)))
            mei(g, t, behind: false)
        }
        card(g, t)
        for i in habits.indices { flyer(g, t, i) }
        words(g, t)
        sparks(g, t)
    }

    // MARK: The page: pale, then our blue spreads from the stamp

    private func sky(_ g: GraphicsContext, _ w: Double, _ h: Double, _ t: Double) {
        let b = t - stamp, centre = stampAt
        let top = -(h - 874) * 0.56
        let all = Path(CGRect(x: 201 - w / 2 - 20, y: top - 20, width: w + 40, height: h + 40))
        let reach = hypot(w / 2 + 60, max(centre.y - top, top + h - centre.y) + 20)
        func spread(_ late: Double) -> Double { reach * 1.02 * easeOut((b - late) / 0.6) }

        if spread(0.1) < reach { clouds(g, t, 0.72) }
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
        i.fill(circle(P(201, 400), 300), with: .radialGradient(Gradient(colors: [.white.opacity(0.3), .white.opacity(0)]),
                                                               center: P(201, 400), startRadius: 0, endRadius: 300))
        clouds(i, t, 0.17)
        for n in 0..<26 {
            let s = easeOut(part(b, 0.35 + 0.9 * noise(n, 3), 0.85 + 0.9 * noise(n, 3)))
            let at = P(12 + 378 * noise(n, 1), n < 18 ? 420 + 200 * noise(n, 2) : 20 + 140 * noise(n, 2))
            guard s > 0, at.x < 40 || at.x > 362 || at.y > 430 || (at.y < 90 || at.y > 145) && at.y < 160 else { continue }
            let twinkle = 0.55 + 0.45 * sin(t * (1.6 + 1.6 * noise(n, 4)) + Double(n) * 1.9)
            if n % 3 == 0 {
                i.fill(star(at, (6 + 7 * noise(n, 5)) * s * (0.7 + 0.3 * twinkle)), with: .color(.white.opacity(0.85 * twinkle * s)))
            } else {
                i.fill(circle(at, 1.2 + 1.3 * noise(n, 5)), with: .color(.white.opacity(0.75 * twinkle * s)))
            }
        }
    }

    private static let puff: Path = {
        var p = Path(roundedRect: CGRect(x: -1, y: -0.16, width: 2, height: 0.46), cornerRadius: 0.23)
        for q in [(-0.48, -0.10, 0.30), (-0.02, -0.28, 0.44), (0.48, -0.10, 0.31)] { p = p.union(circle(P(q.0, q.1), q.2)) }
        return p
    }()
    private func clouds(_ g: GraphicsContext, _ t: Double, _ opacity: Double) {
        for (n, q) in [(44.0, 470.0, 0.6), (360, 440, 0.55), (52, 640, 0.7), (366, 600, 0.55), (60, 190, 0.45), (350, 70, 0.5)].enumerated() {
            let place = CGAffineTransform(translationX: q.0 + 8 * sin(t * 0.45 + Double(n) * 2), y: q.1).scaledBy(x: 62 * q.2, y: 62 * q.2)
            g.fill(Self.puff.applying(place), with: .color(.white.opacity(opacity)))
        }
    }

    private static let stand: Path = {
        var p = Path(roundedRect: CGRect(x: 402 - edge, y: ledge, width: 2 * (edge - 201), height: 66), cornerRadius: 33, style: .continuous)
        for q in [(106.0, 48.0, 38.0), (176, 58, 46), (252, 54, 43), (312, 42, 31)] { p = p.union(circle(P(q.0, ledge + q.1), q.2)) }
        return p
    }()
    private func cloud(_ g: GraphicsContext, _ t: Double) {
        var c = g
        c.translateBy(x: 0, y: 2 * sin(t * 1.5) + 9 * wobble(t - land, 15, 6))
        let under = Self.stand.offsetBy(dx: 0, dy: 8), blue = easeInOut(part(t, stamp, stamp + 0.35))
        c.fill(under, with: .color(Color(hex: 0xA9BCFF).opacity(0.75)))
        if blue > 0 { c.fill(under, with: .color(Theme.action.opacity(0.45 * blue))) }
        c.fill(Self.stand, with: .linearGradient(Gradient(colors: [.white, .white, Color(hex: 0xE6EDFF)]),
                                                 startPoint: P(0, Self.ledge), endPoint: P(0, Self.ledge + 104)))
    }
    private func shadow(_ g: GraphicsContext, _ r: Double, _ opacity: Double) {
        guard opacity > 0 else { return }
        var c = g
        c.translateBy(x: 201, y: Self.ledge + 5)
        c.scaleBy(x: 1, y: 0.10)
        c.fill(circle(.zero, r), with: .radialGradient(Gradient(colors: [Theme.action.opacity(0.34 * opacity), Theme.action.opacity(0)]),
                                                       center: .zero, startRadius: r * 0.39, endRadius: r))
    }

    // MARK: The card

    /// The card floats down, hovers, takes a little bump from each habit, and a big one from the boop.
    private func cardPlace(_ t: Double) -> (dy: Double, tilt: Double, scale: Double) {
        let fall = spring(t - Self.cardIn, 9, 6.5)
        var dy = -(cardTop + cardH + 60) * (1 - fall) + 3 * sin(t * 1.3)
        var tilt = 4 * (1 - fall) - 1.2 * sin(t * 0.9) * part(t, 1.2, 1.8)
        for i in habits.indices {
            dy += 3 * wobble(t - rowAt(i), 20, 9)
            tilt += (i % 2 == 0 ? 1.2 : -1.2) * wobble(t - rowAt(i), 18, 8)
        }
        dy -= 14 * wobble(t - stamp, 16, 6)
        let scale = 1 + 0.05 * wobble(t - stamp, 20, 7)
        tilt *= 1 - part(t, stamp, stamp + 0.6) * 0.6
        return (dy, tilt, scale)
    }

    private func onCard(_ g: GraphicsContext, _ t: Double) -> GraphicsContext {
        let p = cardPlace(t)
        var c = g
        c.translateBy(x: 201, y: Self.cardBottom - cardH / 2 + p.dy)
        c.rotate(by: .degrees(p.tilt))
        c.scaleBy(x: p.scale, y: p.scale)
        c.translateBy(x: -201, y: -(Self.cardBottom - cardH / 2))
        return c
    }

    private func rowY(_ i: Int) -> Double { cardTop + Self.pad + Double(i) * (Self.rowH + Self.gap) + Self.rowH / 2 }
    private static let left = 201 - cardW / 2, right = 201 + cardW / 2

    private func card(_ g: GraphicsContext, _ t: Double) {
        guard t > Self.cardIn - 0.05 else { return }
        let c = onCard(g, t)
        let box = CGRect(x: Self.left, y: cardTop, width: Self.cardW, height: cardH)
        let shape = Path(roundedRect: box, cornerRadius: 24, style: .continuous)
        c.fill(shape.offsetBy(dx: 0, dy: 7), with: .color(Color(hex: 0x3D5AD6).opacity(0.13)))
        c.fill(shape, with: .color(.white))
        let ink = Color(hex: 0x142B4D)
        for (i, habit) in habits.enumerated() {
            let y = rowY(i), a = t - rowAt(i)
            // The empty line waits; the habit writes itself on when its icon lands.
            let lane = Path(roundedRect: CGRect(x: Self.left + Self.pad, y: y - Self.rowH / 2, width: Self.cardW - 2 * Self.pad, height: Self.rowH),
                            cornerRadius: Self.rowH / 2, style: .continuous)
            c.fill(lane, with: .color(Color(hex: 0xF2F4FC)))
            guard a > 0 else { continue }
            let write = easeOut(part(a, 0.02, 0.32))
            var words = c
            words.clip(to: Path(CGRect(x: Self.left + 44, y: y - 15, width: (Self.cardW - 90) * write, height: 30)))
            let text = Text(habit.title).font(.custom("Nunito-ExtraBold", fixedSize: 13.5)).foregroundColor(ink)
            words.draw(text, at: P(Self.left + 46, y), anchor: .leading)
            // The tick pops in at the line's end.
            let tick = spring(a - 0.26, 18, 9)
            if tick > 0 {
                let at = P(Self.right - Self.pad - 15, y)
                var k = c
                k.translateBy(x: at.x, y: at.y)
                k.scaleBy(x: tick, y: tick)
                k.fill(circle(.zero, 10.5), with: .color(Theme.action))
                var m = Path()
                m.move(to: P(-4.6, 0.3)); m.addLine(to: P(-1.4, 3.5)); m.addLine(to: P(4.8, -3.4))
                k.stroke(m, with: .color(.white), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
            }
            // A little star where it lands.
            let q = part(a, 0, 0.45)
            if q > 0, q < 1 {
                c.fill(star(P(Self.left + Self.pad + 15 + 18, y - 12), 7 * sin(q * .pi), q * 1.4), with: .color(Color(hex: 0xFFC94D)))
            }
        }
        // The stamp: Mei's paw in our blue, pressed in at the corner.
        let st = t - stamp
        if st > 0 {
            let z = 1 + 0.9 * exp(-14 * st) * (st < 0.06 ? 1 : 0) + 0.25 * wobble(st, 22, 8)
            var p = c
            p.translateBy(x: stampAt.x, y: stampAt.y - 6)
            p.rotate(by: .degrees(-12))
            p.scaleBy(x: z, y: z)
            p.opacity = min(1, st * 12)
            p.fill(circle(.zero, 25), with: .color(Color(hex: 0xE8EDFE)))
            p.fill(SoftPaw().path(in: CGRect(x: -17, y: -17, width: 34, height: 34)), with: .color(Theme.action))
        }
    }

    /// A habit's icon flies in from the sky on an arc and lands at the start of its line.
    private func flyer(_ g: GraphicsContext, _ t: Double, _ i: Int) {
        let a = t - rowAt(i)
        guard a > -0.42 else { return }
        let c = onCard(g, t)
        let to = P(Self.left + Self.pad + 15, rowY(i))
        let fromLeft = i % 2 == 0
        let from = P(fromLeft ? -40 : 442, 560 + 90 * noise(i, 7))
        let p = easeInOut(part(a, -0.42, 0))
        let x = mix(from.x, to.x, p)
        let y = mix(from.y, to.y, p) - 120 * sin(p * .pi)
        let land = a > 0 ? 1 + 0.25 * wobble(a, 26, 9) : 0.9 + 0.1 * p
        var k = c
        k.translateBy(x: x, y: y)
        k.rotate(by: .degrees((fromLeft ? -1 : 1) * 260 * (1 - p)))
        k.scaleBy(x: land, y: land)
        let r = 13.5
        if a < 0 { k.fill(circle(P(0, 3), r), with: .color(Color(hex: 0x3D5AD6).opacity(0.15))) }
        k.fill(circle(.zero, r), with: .color(Color(hex: habits[i].tileHex)))
        k.draw(Image(habits[i].icon), in: CGRect(x: -9.5, y: -9.5, width: 19, height: 19))
        // A short trail of dots behind it.
        if a < 0 {
            for n in 1...3 {
                let q = max(0, p - Double(n) * 0.06)
                let tx = mix(from.x, to.x, q), ty = mix(from.y, to.y, q) - 120 * sin(q * .pi)
                c.fill(circle(P(tx, ty), 3.2 - Double(n) * 0.7), with: .color(.white.opacity(0.85 - Double(n) * 0.2)))
            }
        }
    }

    // MARK: The words under the cloud

    private func words(_ g: GraphicsContext, _ t: Double) {
        let swap = easeInOut(part(t, stamp + 0.15, stamp + 0.45))
        let y = 118.0
        if swap < 1 {
            var c = g
            c.opacity = (1 - swap) * easeOut(part(t, 0.6, 1.0))
            let n = 1 + Int(t / 0.4) % 3
            let text = Text("\(name) is making your plan").font(.custom("Nunito-Black", fixedSize: 23)).foregroundColor(Color(hex: 0x142B4D))
                + Text(String(repeating: ".", count: n)).font(.custom("Nunito-Black", fixedSize: 23)).foregroundColor(Color(hex: 0x142B4D))
                + Text(String(repeating: ".", count: 3 - n)).font(.custom("Nunito-Black", fixedSize: 23)).foregroundColor(.clear)
            c.draw(text, at: P(201, y))
        }
        if swap > 0 {
            var c = g
            c.opacity = swap
            c.translateBy(x: 201, y: y + 10 * (1 - swap))
            let z = 0.9 + 0.1 * spring(t - stamp - 0.15, 14, 8)
            c.scaleBy(x: z, y: z)
            c.draw(Text("Made just for you.").font(.custom("Nunito-Black", fixedSize: 30)).foregroundColor(.white), at: .zero)
        }
    }

    /// The burst off the stamp: paws, stars and dots.
    private func sparks(_ g: GraphicsContext, _ t: Double) {
        let b = t - stamp
        guard b > 0, b < 2.6 else { return }
        let at = P(stampAt.x, stampAt.y + cardPlace(t).dy)
        for n in 0..<28 {
            let a = Double(n) / 28 * 2 * .pi + noise(n, 41)
            let far = 560 * (0.4 + 0.6 * noise(n, 42)) * (1 - exp(-3.4 * b)) / 3.4, life = 1.4 + noise(n, 43)
            var c = g
            c.opacity = min(1, b * 20) * (1 - part(b, life - 0.5, life))
            guard c.opacity > 0 else { continue }
            c.translateBy(x: at.x + cos(a) * far, y: at.y + sin(a) * far + 40 * b * b)
            c.rotate(by: .degrees(Double(n * 53) + (noise(n, 44) - 0.5) * 260 * b))
            let z = 7 + 6 * noise(n, 45)
            switch n % 3 {
            case 0: c.fill(SoftPaw().path(in: CGRect(x: -z * 0.95, y: -z * 0.95, width: z * 1.9, height: z * 1.9)), with: .color(Color(hex: 0xCBD8FF)))
            case 1: c.fill(star(.zero, z * 1.15), with: .color(.white))
            default: c.fill(circle(.zero, z * 0.36), with: .color(.white))
            }
        }
    }

    // MARK: Mei

    private func mei(_ g0: GraphicsContext, _ t: Double, behind: Bool) {
        let up = min(1.06, spring(t - Self.peep, 12, 9))
        guard up > 0.01 else { return }
        var eyes = "RigEyesOpen", mouth = "RigMouthSmall", sx = 1.0, sy = 1.0, turn = 0.0, lift = 0.0, wag = 3.4
        sy += 0.08 * wobble(t - Self.peep, 14, 7)

        // The card comes: wide eyes, then a blink.
        if t > Self.cardIn + 0.1, t < Self.cardIn + 0.7 { eyes = "RigEyesWow"; mouth = "RigMouthOpen" }
        let blink = t - Self.cardIn - 0.8
        if blink > 0, blink < 0.16 { eyes = blink > 0.05 && blink < 0.11 ? "RigEyesClosed" : "RigEyesHalf" }

        // A small nod for every habit that lands, each one a little prouder.
        for i in habits.indices {
            let a = t - rowAt(i)
            sy -= 0.05 * sin(part(a, 0, 0.22) * .pi)
            turn += (i % 2 == 0 ? 2.5 : -2.5) * sin(part(a, 0, 0.3) * .pi)
            if a > 0, a < 0.18 { eyes = "RigEyesHappy" }
        }
        if t > rowAt(1) + 0.2 { mouth = "RigMouthSmile" }

        // Crouch, jump, the paw boops the card, and land on top of the cloud.
        var high = 0.0
        let crouch = sin(part(t, jump - 0.22, jump + 0.02) * .pi)
        sy -= 0.14 * crouch
        sx += 0.08 * crouch
        if t > jump - 0.22 { eyes = "RigEyesHappy" }
        let air = part(t, jump, land)
        if air > 0, air < 1 {
            lift += 128 * sin(air * .pi)
            sy += 0.08 * sin(air * .pi)
            sx -= 0.05 * sin(air * .pi)
            high = sin(part(t, jump, stamp + 0.12) * .pi / 2) * (1 - part(t, stamp + 0.1, land))
            wag = 11
        }
        if t > stamp - 0.04, t < stamp + 0.16 { eyes = "RigEyesClosed" }
        if t > stamp + 0.16 { eyes = "RigEyesWow"; mouth = "RigMouthOpen" }
        let l = t - land
        var cheer = 0.0
        if l > 0 {
            let w = exp(-9 * l) * cos(22 * l)
            sy -= 0.16 * w
            sx += 0.12 * w
            cheer = easeOut(part(l, 0.02, 0.15)) * (1 - easeInOut(part(t, shades - 0.4, shades - 0.15)))
            if l > 0.1 { eyes = "RigEyesHappy"; mouth = "RigMouthOpen" }
            if t > shades - 0.4 { eyes = "RigEyesOpen"; mouth = "RigMouthSmile"; wag = 3.4 }
            let calm = part(t, shades, shades + 0.6)
            sy += 0.010 * sin(t * 2.3) * calm
            turn += 1.2 * sin(t * 1.7) * calm
        }

        // The sunglasses come down, then a wink over them now and then.
        let sh = t - shades
        let on = sh < -0.16 ? 0 : sh < 0 ? pow(part(sh, -0.16, 0), 3) : 1
        let p = t < peek ? t - peek : (t - peek).truncatingRemainder(dividingBy: 7)
        let over = easeInOut(part(p, 0, 0.3)) * (1 - easeInOut(part(p, 1.0, 1.22)))
        if sh > 0 {
            let w = exp(-10 * sh) * sin(26 * sh)
            sy -= 0.07 * w
            sx += 0.05 * w
        }
        turn += 3.5 * over
        let reach = easeInOut(part(sh, -0.42, -0.18)) * (1 - easeInOut(part(sh, 0.04, 0.34)))

        var g = g0
        let bob = 2 * sin(t * 1.5) + 9 * wobble(t - land, 15, 6)
        if behind { g.clip(to: Path(CGRect(x: -200, y: -400, width: 1000, height: Self.ledge + 618))) }
        g.translateBy(x: 201, y: Self.ledge + (behind ? 18 : 15) + 186 * (1 - up) - lift + bob)
        g.rotate(by: .degrees(turn))
        g.scaleBy(x: Self.k * sx, y: Self.k * sy)
        g.translateBy(x: -258, y: -667)

        let canvas = CGRect(origin: .zero, size: GojRig.canvas)
        func draw(_ name: String, in g: GraphicsContext, dx: Double = 0, dy: Double = 0, turn: Double = 0, at: CGPoint = .zero) {
            let fur = name.hasPrefix("RigBody") || name.hasPrefix("RigTail") || name.hasPrefix("RigPaw")
            let face = name.hasPrefix("RigEyes") || name.hasPrefix("RigMouth")
            var c = g
            c.translateBy(x: at.x + dx, y: at.y + dy)
            c.rotate(by: .degrees(turn))
            c.translateBy(x: -at.x, y: -at.y)
            if name == "RigGlasses" { c.clip(to: Self.lenses) }
            c.draw(Image(fur ? name + coat.suffix : face && coat.lightFace ? name + "Light" : name), in: canvas)
        }

        draw("RigTail", in: g, turn: (wag > 8 ? 12 : 7) * sin(t * wag), at: P(415, 588))
        draw("RigBodyBare", in: g)
        if on < 1 || over > 0 {
            var c = g
            c.opacity = on < 1 ? 1 : clamp(over * 2.5)
            if over > 0.5, p > 0.52, p < 0.86 {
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
        if t > shades - 0.6 {
            draw("RigGlasses", in: g, dx: -3 * over, dy: dy, turn: 6 * wobble(sh, 22, 7) - 5 * over, at: P(260, 327))
        }
        let q = part(sh, 0.42, 0.97)
        if q > 0, q < 1 { g.fill(star(P(341, 309 + dy), 40 * sin(q * .pi), q * 1.2), with: .color(.white)) }

        // Paws: the right one goes up for the boop, both pump when Mei lands.
        let pump = 7 * sin(t * 14) * cheer
        let lp = max(1.3 * cheer, 2.5 * reach * (1 - 0.35 * on)), h = min(lp, 1.5), more = max(0, lp - 1.5)
        let rp = max(1.3 * cheer, 2.6 * high), rh = min(rp, 1.5), rmore = max(0, rp - 1.5)
        draw("RigPawL", in: g, dx: 11 * h + 34 * more, dy: -45 * h - 120 * more + pump, turn: 55 * h + 10 * more, at: P(97, 465))
        draw("RigPawR", in: g, dx: -11 * rh - 34 * rmore, dy: -45 * rh - 120 * rmore - pump, turn: -55 * rh - 10 * rmore, at: P(413, 465))
    }

    private static let lenses: Path = {
        var p = circle(P(200.5, 321), 58)
        p = p.union(circle(P(318.5, 333.5), 58))
        return p.union(Path(CGRect(x: 240, y: 300, width: 45, height: 50)))
    }()
}
