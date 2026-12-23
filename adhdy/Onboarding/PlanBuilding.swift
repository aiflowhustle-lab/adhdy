import SwiftUI

/// "Mei is making your plan" (owner, 2026-12-19: after the first-habit cards, "just a loading animation
/// with animated text that shows a personalized experience is made", as good as the streak's moment;
/// no habits shown, no cloud). Mei thinks inside a glowing ring that fills with stalls like real work,
/// orbited by three paws, on our blue with drifting light; the percent counts up and the
/// person's own answers land one by one (2026-12-23). At 100% they go up into the ring, which flashes and bursts
/// into paws and stars, "Made just for you.", Mei cheers, the sunglasses come down, a wink.
///
/// Every frame is drawn from Mei's parts (`Rig...`) in the coat and the time since the start.
struct PlanBuildingScreen: View {
    /// What they said, a few words each (`StarterPlan.said`).
    var answers: [String] = []
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// Not before the page draws freely (`play`): the first frames were lost while Mei's pictures loaded.
    @State private var start = Date.distantFuture
    @State private var settled = false
    @State private var buttonIn = false

    private var still: Bool { reduceMotion || voiceOver }
    private var scene: PlanScene { PlanScene(coat: .current, said: answers) }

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
            .accessibilityLabel("Made just for you.")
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

    /// A tap while it loads goes straight to the end of the loading.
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
        if start == .distantFuture {
            // Two short waits that take no longer than asked: nothing is holding the screen up.
            var free = 0
            for _ in 0..<40 where free < 2 {
                let asked = Date()
                try? await Task.sleep(nanoseconds: 30_000_000)
                guard !Task.isCancelled else { return }
                free = Date().timeIntervalSince(asked) < 0.06 ? free + 1 : 0
            }
            if start == .distantFuture { start = Date() }      // the task starts again with it
            return
        }
        let s = scene
        var beats: [(Double, () -> Void)] = [(PlanScene.peep, { Haptics.typeTick() })]
        for at in s.landAt { beats.append((at, { Haptics.typeTick() })) }
        beats += [
            (s.stamp, { Haptics.typeTick() }),
            (s.stamp + 0.12, { Haptics.success() }),
            (s.shades, { Haptics.typeTick() }),
            // No button here any more (review, 2026-12-19): one "Let's go", on the plan itself.
            // It moves on by itself a moment after the sunglasses come down.
            (s.shades + 1.1, { onDone() }),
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

/// The moment's pictures, drawn once and off the main thread while the cards are answered: without
/// it the page stood still for a second before the moment (2026-12-23). Put it behind something solid.
struct PlanWarmUp: View {
    var body: some View {
        let scene = PlanScene(coat: .current, said: ["Mei"])
        Canvas(rendersAsynchronously: true) { g, size in
            for t in [2.3, scene.stamp + 0.1, scene.land + 0.12, scene.shades + 0.1] { scene.draw(g, size, t) }
        }
        .frame(width: 30, height: 40)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
    let coat: GojCoat
    /// The person's own answers: each lands as a small pill and stays until 100% (2026-12-23; four
    /// general lines before).
    var said: [String] = []

    // The beats, in seconds.
    static let peep = 0.2
    var landAt: [Double] { said.indices.map { 0.6 + 3.0 * Double($0) / Double(max(1, said.count - 1)) } }
    /// The ring's fill over time: quick, a stall, quick, a stall, as real work looks.
    private static let fill: [(Double, Double)] = [(0.35, 0), (1.0, 0.21), (1.45, 0.27), (2.15, 0.55), (2.5, 0.6), (3.3, 0.84), (3.9, 0.95), (4.3, 1)]
    let stamp = 4.3                         // 100%
    var land: Double { stamp + 0.5 }
    var shades: Double { stamp + 1.2 }
    var button: Double { stamp + 1.3 }
    var peek: Double { stamp + 2.2 }
    var restful: Double { stamp + 5 }

    private static let centre = P(201, 392.0)
    private static let radius = 138.0
    private static let feet = 476.0
    private static let k = 0.3185           // points per pixel of Mei's parts

    static func progress(_ t: Double) -> Double {
        if t <= fill[0].0 { return 0 }
        for n in 1..<fill.count where t < fill[n].0 {
            let a = fill[n - 1], b = fill[n]
            return mix(a.1, b.1, easeInOut((t - a.0) / (b.0 - a.0)))
        }
        return 1
    }

    func draw(_ g0: GraphicsContext, _ size: CGSize, _ t: Double) {
        guard size.width > 0, size.height > 0 else { return }
        var g = g0
        let s = min(size.width / 402, size.height / 690)
        let w = size.width / s, h = size.height / s
        g.scaleBy(x: s, y: s)
        g.translateBy(x: w / 2 - 201, y: (h - 874) * 0.5)
        page(g, w, h, t)
        ring(g, t, back: true)
        mei(g, t)
        ring(g, t, back: false)
        burst(g, t)
        words(g, t)
    }

    // MARK: Our blue, with soft light drifting

    private func page(_ g: GraphicsContext, _ w: Double, _ h: Double, _ t: Double) {
        let top = -(h - 874) * 0.5
        let all = Path(CGRect(x: 201 - w / 2 - 20, y: top - 20, width: w + 40, height: h + 40))
        g.fill(all, with: .linearGradient(Gradient(stops: [.init(color: Theme.periLight, location: 0), .init(color: Theme.peri, location: 0.55),
                                                           .init(color: Color(hex: 0x5672EA), location: 1)]), startPoint: P(0, top), endPoint: P(0, top + h)))
        // Big soft lights that drift and breathe.
        for (n, q) in [(60.0, 150.0, 190.0), (360, 300, 160), (90, 700, 210), (330, 820, 170)].enumerated() {
            let at = P(q.0 + 26 * sin(t * 0.35 + Double(n) * 1.7), q.1 + 20 * cos(t * 0.3 + Double(n)))
            let r = q.2 * (1 + 0.06 * sin(t * 0.8 + Double(n)))
            g.fill(circle(at, r), with: .radialGradient(Gradient(colors: [.white.opacity(0.16), .white.opacity(0)]), center: at, startRadius: 0, endRadius: r))
        }
        // A glow behind Mei that grows with the ring and flashes at 100%.
        let p = Self.progress(t), f = t - stamp
        let flash = f > 0 ? exp(-3 * f) : 0
        let r = 170 + 30 * p + 140 * (1 - exp(-4 * max(0, f)))
        g.fill(circle(Self.centre, r), with: .radialGradient(Gradient(colors: [.white.opacity(0.22 + 0.1 * p + 0.35 * flash), .white.opacity(0)]),
                                                            center: Self.centre, startRadius: 0, endRadius: r))
        // Tiny dots rising slowly.
        for n in 0..<22 {
            let speed = 14 + 16 * noise(n, 2)
            let y = 900 - (t * speed + 900 * noise(n, 1)).truncatingRemainder(dividingBy: 900)
            let x = 20 + 362 * noise(n, 3) + 8 * sin(t + Double(n))
            g.fill(circle(P(x, y), 1 + 1.4 * noise(n, 4)), with: .color(.white.opacity(0.25 + 0.3 * noise(n, 5))))
        }
    }

    // MARK: The ring

    private func ring(_ g: GraphicsContext, _ t: Double, back: Bool) {
        let open = spring(t - Self.peep, 10, 7)
        guard open > 0.01 else { return }
        let f = t - stamp
        let gone = f > 0 ? easeOut(f / 0.7) : 0
        let p = Self.progress(t)
        let r = Self.radius * (0.6 + 0.4 * open) * (1 + 0.35 * gone)
        let c = Self.centre
        var k = g
        k.opacity = 1 - gone
        if back {
            // The track, and a soft floor under Mei inside it.
            k.stroke(circle(c, r), with: .color(.white.opacity(0.2)), lineWidth: 12)
            var e = g
            e.translateBy(x: 201, y: Self.feet + 4)
            e.scaleBy(x: 1, y: 0.16)
            e.fill(circle(.zero, 70), with: .radialGradient(Gradient(colors: [Color(hex: 0x2E46B8).opacity(0.3), .clear]), center: .zero, startRadius: 10, endRadius: 70))
            return
        }
        guard p > 0 else { return }
        // The fill: white, with a gentle shine running around it.
        var arc = Path()
        arc.addArc(center: c, radius: r, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * p), clockwise: false)
        k.stroke(arc, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 22, lineCap: .round))
        k.stroke(arc, with: .color(.white), style: StrokeStyle(lineWidth: 12, lineCap: .round))
        // The head of the fill glows and leaves sparkles.
        let a = (-90 + 360 * p) * .pi / 180
        let head = P(c.x + cos(a) * r, c.y + sin(a) * r)
        k.fill(circle(head, 18 + 3 * sin(t * 9)), with: .radialGradient(Gradient(colors: [.white.opacity(0.9), .white.opacity(0)]), center: head, startRadius: 0, endRadius: 21))
        k.fill(star(head, 11, t * 3), with: .color(.white))
        // Three paws go round the ring, slower than the fill, each bobbing.
        for n in 0..<3 {
            let b = t * 0.9 + Double(n) * 2.0944
            let at = P(c.x + cos(b) * (r + 30), c.y + sin(b) * (r + 30))
            let z = 9 + 1.5 * sin(t * 4 + Double(n))
            var q = k
            q.translateBy(x: at.x, y: at.y)
            q.rotate(by: .radians(b + .pi / 2))
            q.fill(SoftPaw().path(in: CGRect(x: -z, y: -z, width: 2 * z, height: 2 * z)), with: .color(.white.opacity(0.75)))
        }
    }

    /// At 100%: paws, stars and dots burst out of the ring.
    private func burst(_ g: GraphicsContext, _ t: Double) {
        let b = t - stamp
        guard b > 0, b < 2.6 else { return }
        for n in 0..<36 {
            let a = Double(n) / 36 * 2 * .pi + 0.3 * noise(n, 41)
            let far = Self.radius + 420 * (0.4 + 0.6 * noise(n, 42)) * (1 - exp(-3.2 * b)) / 3.2, life = 1.4 + noise(n, 43)
            var c = g
            c.opacity = min(1, b * 20) * (1 - part(b, life - 0.5, life))
            guard c.opacity > 0 else { continue }
            c.translateBy(x: Self.centre.x + cos(a) * far, y: Self.centre.y + sin(a) * far + 36 * b * b)
            c.rotate(by: .degrees(Double(n * 53) + (noise(n, 44) - 0.5) * 260 * b))
            let z = 7 + 6 * noise(n, 45)
            switch n % 3 {
            case 0: c.fill(SoftPaw().path(in: CGRect(x: -z * 0.95, y: -z * 0.95, width: z * 1.9, height: z * 1.9)), with: .color(Color(hex: 0xDCE5FF)))
            case 1: c.fill(star(.zero, z * 1.15), with: .color(.white))
            default: c.fill(circle(.zero, z * 0.36), with: .color(.white))
            }
        }
        // A thin ring of light that runs out.
        let q = easeOut(b / 0.8)
        if q < 1 { g.stroke(circle(Self.centre, Self.radius + 200 * q), with: .color(.white.opacity(0.6 * (1 - q))), lineWidth: 4 * (1 - q) + 1) }
    }

    // MARK: Words

    /// A line written on letter by letter: each letter rises out of a blur. `out` pushes it up and away.
    private func write(_ g: GraphicsContext, _ text: String, at: CGPoint, size: Double, weight: String, colour: Color, t: Double, out: Double, gap: Double = 0.022) {
        guard t > 0, out < 1 else { return }
        let font = Font.custom(weight, fixedSize: size)
        let letters = text.map { g.resolve(Text(String($0)).font(font).foregroundColor(colour)) }
        let widths = letters.map { $0.measure(in: CGSize(width: 400, height: 100)).width }
        var x = at.x - widths.reduce(0, +) / 2
        for (n, l) in letters.enumerated() {
            let q = easeOut((t - Double(n) * gap) / 0.32)
            if q > 0 {
                var c = g
                let o = easeInOut(out)
                c.opacity = q * (1 - o)
                let blur = 6 * (1 - q) + 6 * o
                if blur > 0.3 { c.addFilter(.blur(radius: blur)) }
                c.draw(l, at: P(x + widths[n] / 2, at.y + 14 * (1 - q) - 18 * o), anchor: .center)
            }
            x += widths[n]
        }
    }

    private func words(_ g: GraphicsContext, _ t: Double) {
        let f = t - stamp
        let white = Color.white, soft = Color.white.opacity(0.82)
        // The title at the top, then the last line.
        write(g, "Making your plan", at: P(201, 120), size: 30, weight: "Nunito-Black", colour: white, t: t - 0.25, out: part(f, 0.05, 0.4))
        write(g, "Made just for you.", at: P(201, 120), size: 32, weight: "Nunito-Black", colour: white, t: f - 0.3, out: 0)
        // The percent under Mei.
        let pct = Int((Self.progress(t) * 100).rounded())
        var c = g
        c.opacity = easeOut((t - 0.35) / 0.4) * (1 - part(f, 0.1, 0.4))
        if c.opacity > 0 {
            c.draw(Text("\(pct)%").font(.custom("Nunito-Black", fixedSize: 44)).foregroundColor(.white), at: P(201, 612))
        }
        pills(g, t)
        write(g, "Small steps, picked for you.", at: P(201, 640), size: 19, weight: "Nunito-ExtraBold", colour: soft, t: f - 0.55, out: 0, gap: 0.018)
    }

    /// Two in a row: each drops onto the page, and at 100% they all go up into the ring.
    private func pills(_ g: GraphicsContext, _ t: Double) {
        let rows = (said.count + 1) / 2, gap = 8.0, high = 34.0
        for r in 0..<rows {
            let row = Array(said[(2 * r)..<min(2 * r + 2, said.count)])
            let texts = row.map { g.resolve(Text($0).font(.custom("Nunito-ExtraBold", fixedSize: 15)).foregroundColor(Theme.ink)) }
            let wide = texts.map { $0.measure(in: CGSize(width: 400, height: 100)).width + 28 }
            var x = 201 - (wide.reduce(0, +) + gap * Double(row.count - 1)) / 2
            for n in row.indices {
                let i = 2 * r + n, a = t - landAt[i]
                let q = min(1.06, spring(a, 13, 10)), up = easeInOut(part(t, stamp - 0.12 + 0.03 * Double(i), stamp + 0.3 + 0.03 * Double(i)))
                let home = P(x + wide[n] / 2, 664 + Double(r) * (high + gap))
                x += wide[n] + gap
                guard a > 0, up < 1 else { continue }
                var c = g
                c.opacity = clamp(a / 0.12) * (1 - up)
                c.translateBy(x: mix(home.x, Self.centre.x, up), y: mix(home.y, Self.centre.y, up) + 26 * (1 - q))
                let z = (0.8 + 0.2 * q) * (1 - 0.6 * up)
                c.scaleBy(x: z, y: z)
                let box = CGRect(x: -wide[n] / 2, y: -high / 2, width: wide[n], height: high)
                c.fill(Path(roundedRect: box, cornerRadius: high / 2), with: .color(.white.opacity(0.92)))
                c.draw(texts[n], at: .zero, anchor: .center)
            }
        }
    }

    // MARK: Mei

    private func mei(_ g0: GraphicsContext, _ t: Double) {
        let up = min(1.06, spring(t - Self.peep, 12, 9))
        guard up > 0.01 else { return }
        var eyes = "RigEyesOpen", mouth = "RigMouthSmall", sx = 1.0, sy = 1.0, turn = 0.0, lift = 0.0, wag = 3.4
        sy += 0.08 * wobble(t - Self.peep, 14, 7)

        // Thinking: eyes down, a sway, a blink now and then, a happy squint at every new line.
        if t > Self.peep + 0.4 { eyes = "RigEyesDown" }
        turn += 2.2 * sin(t * 2.1) * part(t, 0.5, 1.0) * (1 - part(t, stamp - 0.3, stamp))
        let blink = (t - 1.1).truncatingRemainder(dividingBy: 1.9)
        if t > 1.1, blink < 0.16 { eyes = blink > 0.05 && blink < 0.11 ? "RigEyesClosed" : "RigEyesHalf" }
        for at in landAt {
            let a = t - at
            if a > 0, a < 0.3 { eyes = "RigEyesHappy" }
            sy -= 0.05 * sin(part(a, 0, 0.22) * .pi)
        }
        if t > 1.5 { mouth = "RigMouthSmile" }

        // At 100%: wide eyes, a little hop.
        let high = 0.0
        if t > stamp - 0.04, t < stamp + 0.2 { eyes = "RigEyesWow"; mouth = "RigMouthOpen" }
        let hop = part(t, stamp + 0.15, land)
        if hop > 0, hop < 1 { lift += 40 * sin(hop * .pi); wag = 11 }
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
        let bob = 2.5 * sin(t * 1.5)
        g.translateBy(x: 201, y: Self.feet + 60 * (1 - up) - lift + bob)
        g.opacity = clamp(up * 1.5)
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
