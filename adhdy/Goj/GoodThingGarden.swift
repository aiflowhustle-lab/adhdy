import SwiftUI

// "Keep it" on Good things (owner's Claude Duet animation, 2026-12-23, `design/good-thing/`, spec v4).
// The card rolls up into a paper bud with the words on it, the button drops as its seed and grows the
// stem, Mei hops in and reads it. "Tap to help it bloom": Mei boops it, it opens, Mei smells it and
// sneezes, and the camera pulls back on a garden with a flower for every good thing kept before.
// Then today's flower and three others come back up with Mei and stay on the screen.
//
// Everything is worked out from the seconds since "Keep it" and the seconds since the tap, on the
// 402 x 874 stage. The numbers are the spec's. Flowers are printed by `PaperFlower.swift`.

// MARK: - Numbers

private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
private func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func turn(_ x: Double) -> Double { sin(2 * .pi * x) }                       // one round for 1
/// Soft in and out between two moments.
private func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { QE.inOutCubic(QE.seg(t, a, b)) }
/// 0 to 1 with a swing past it.
private func spring(_ d: Double, _ f: Double, _ z: Double) -> Double {
    guard d > 0 else { return 0 }
    let w = 2 * .pi * f
    return 1 - exp(-z * d) * (cos(w * d) + z / w * sin(w * d))
}
private func wobble(_ d: Double, _ f: Double, _ z: Double, _ a: Double = 1) -> Double { d > 0 ? a * exp(-z * d) * sin(2 * .pi * f * d) : 0 }
private func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { t <= a || t >= b ? 0 : sin(.pi * (t - a) / (b - a)) }
private func keys(_ t: Double, _ k: [(Double, Double)]) -> Double {
    if t <= k[0].0 { return k[0].1 }
    for n in 1..<k.count where t <= k[n].0 { return mix(k[n - 1].1, k[n].1, soft(t, k[n - 1].0, k[n].0)) }
    return k[k.count - 1].1
}

typealias RGB = SIMD3<Double>
private func rgb(_ h: UInt32) -> RGB { RGB(Double(h >> 16 & 255), Double(h >> 8 & 255), Double(h & 255)) / 255 }
private func blend(_ a: RGB, _ b: RGB, _ k: Double) -> RGB { a + (b - a) * k }
private extension Color {
    init(_ c: RGB, _ a: Double = 1) { self.init(.sRGB, red: c.x, green: c.y, blue: c.z, opacity: a) }
}
/// The art's own colours (paper, leaves, evening). The screen's words and buttons use `Theme`.
private enum Ink {
    static let navy = Color(hex: 0x1E2147), leaf = Color(hex: 0x4DB795), leafLight = Color(hex: 0x9BE3C4)
    static let haze = Color(hex: 0x86A2F8), shade = Color(hex: 0x2A3A8C)
}

// MARK: - What it starts from

/// Where the real screen's pieces are, in stage points, and what is written.
struct GardenStart {
    var card = CGRect(x: 18, y: 342, width: 366, height: 204)
    var field = CGRect(x: 39.3, y: 404.3, width: 323, height: 55.7)
    var button = CGRect(x: 39.3, y: 472.7, width: 323, height: 53)
    var question = P(38, 362)
    /// Points on the screen for one on the stage: the card's own words are drawn at their screen size.
    var zoom = 1.0
    var onCard: [FlowerWord] = []
    /// Mei's feet on the finished screen and how big she is there (stage points for one pixel of her pictures).
    var meiEnd = P(186.6, 280.4), meiEndSize = 0.3148
    /// What is seen of the stage's plane on this screen.
    var seen = CGRect(x: 0, y: 0, width: 402, height: 874)
}

/// The stage on a screen: the spec's size on a 402 x 874 phone, whole on a small one.
struct GardenStage {
    let scale: Double, x: Double, y: Double
    init(_ size: CGSize) {
        scale = max(0.1, min(size.width / 402, size.height / 800))
        x = (size.width - 402 * scale) / 2
        y = (size.height - 874 * scale) / 2
    }
    func rect(_ r: CGRect) -> CGRect { CGRect(x: (r.minX - x) / scale, y: (r.minY - y) / scale, width: r.width / scale, height: r.height / scale) }
    func point(_ p: CGPoint) -> CGPoint { P((p.x - x) / scale, (p.y - y) / scale) }
}

// MARK: - The clock

/// Seconds since "Keep it". It goes with the frames: when the phone is busy for a moment (the keyboard
/// leaving, another app in front) the story waits instead of jumping ahead, and so do its taps of vibration.
final class GardenClock {
    private(set) var time = 0.0
    private var last: Date?
    private var waiting: [(at: Double, run: () -> Void)] = []

    func time(at now: Date) -> Double {
        if let last { time += min(max(0, now.timeIntervalSince(last)), 0.05) }
        last = max(last ?? now, now)
        return time
    }
    func at(_ t: Double, _ run: @escaping () -> Void) { waiting.append((t, run)) }
    func clear() { waiting = [] }
    /// Runs what is due by now.
    func ring() {
        let due = waiting.filter { $0.at <= time }.sorted { $0.at < $1.at }
        waiting.removeAll { $0.at <= time }
        due.forEach { $0.run() }
    }
}

// MARK: - The show

/// One playing of it. Holds the printed words and the pictures that can be used again.
final class GardenShow {
    /// Seconds since "Keep it".
    static let ask = 2.6                // the pill is there, a tap makes it bloom
    static let length = 6.45            // from the tap to the finished screen
    /// The strong taps, as in First tick: since "Keep it", then since the tap.
    static let firstBeats = [0.0, 0.78, 1.20, 1.72]
    static func bloomBeats(garden: Bool) -> [Double] { [0.22, 0.58, 1.97] + (garden ? [3.64, 3.90] : []) + [6.45] }

    let start: GardenStart
    let coat: GojCoat
    let wear: [String]
    let old: [String]                   // before today, newest first
    private let before: Int             // how many there were, for the flowers' colours
    let press: FlowerPress
    /// When the flower was tapped, in seconds since "Keep it".
    var bloomAt: Double?

    fileprivate let onBud: [FlowerWord], cardInk: FlowerInk?, cardArea: CGSize
    fileprivate let slots: [Slot]
    /// The garden's flowers at every step of their opening: the readable ones each have their own, the
    /// others share one set. They are printed ahead on another thread while Mei reads the bud.
    private var printed: [Int: FlowerPress.Print] = [:]
    private let lock = NSLock()
    private static let steps = 38, rate = 30.0
    private var inks: [Int: FlowerInk] = [:]        // the words on a bud: today's is -1

    init?(text: String, old: [String], start: GardenStart, coat: GojCoat = .current, wear: [String]) {
        guard let press = FlowerPress.shared else { return nil }
        self.press = press; self.start = start; self.coat = coat; self.wear = wear
        self.old = Array(old.prefix(12)); before = old.count
        onBud = FlowerWords.bud(text)
        cardArea = CGSize(width: max(start.card.width, 366), height: start.card.height + 30)
        cardInk = press.ink(start.onCard, area: cardArea, sharp: 3.4, halo: false)
        slots = Slot.garden(count: self.old.count)
        DispatchQueue.global(qos: .userInteractive).async { [weak self] in _ = self?.ink(-1) }
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.printAhead() }
    }

    private func ink(_ n: Int) -> FlowerInk? {
        lock.lock(); let ready = inks[n]; lock.unlock()
        if let ready { return ready }
        let new = press.ink(n < 0 ? onBud : FlowerWords.bud(old[n]), area: Self.budArea, sharp: n < 0 ? 6 : 3, halo: true)
        lock.lock(); inks[n] = new; lock.unlock()
        return new
    }

    private func printAhead() {
        let bench = FlowerPress.Bench()
        let all = (slots.contains { !$0.readable } ? [-1] : []) + slots.indices.filter { slots[$0].readable }
        for step in 0..<Self.steps { for n in all { autoreleasepool { _ = oldHead(n, step, on: bench) } } }
    }
    static let budArea = CGSize(width: 132, height: 84)

    /// The waiting round goes on for as long as nobody taps; a second playing starts here.
    fileprivate func lam(_ t: Double) -> Double { bloomAt.map { t - $0 } ?? -1 }

    // MARK: The camera

    private var wide: (d: Double, x: Double, y: Double) { old.isEmpty ? (1.75, 205, 60) : (2.3, 209, -63) }
    fileprivate func camera(_ lam: Double) -> (d: Double, x: Double, y: Double) {
        let w = wide
        if lam < 2.55 { return (1, 201, 290) }
        if lam < 3.55 {
            let k = QE.inOutSine(QE.seg(lam, 2.55, 3.55))
            return (mix(1, w.d, k), mix(201, w.x, k), mix(290, w.y, k))
        }
        if lam < 4.55 {
            let k = QE.inOutSine(QE.seg(lam, 3.55, 4.55))
            return (w.d - 0.12 * k, w.x, w.y + 6 * k)
        }
        let k = soft(lam, 4.55, 5.25)
        return (mix(w.d - 0.12, 1, k), mix(w.x, 201, k), mix(w.y + 6, 290, k))
    }
    /// How big something `depth` away is drawn.
    fileprivate static func size(_ camera: Double, _ depth: Double) -> Double {
        let q = camera + depth - 1
        return q > 0.05 ? 1 / q : 20
    }

    fileprivate func evening(_ t: Double) -> Double {
        let lam = lam(t)
        if lam > 5.70 { return 0.58 * (1 - soft(lam, 5.80, 6.40)) }
        if lam > 3.5 { return 1 - 0.42 * QE.inOutSine(QE.seg(lam, 3.5, 4.9)) }
        return soft(t, 0, 0.9)
    }

    // MARK: Today's flower

    fileprivate static let floor = 650.0, base = P(140, 650), stem = 90.0

    struct Plant {
        var head = PaperFlower()
        var words = RGB(47, 53, 80) / 255
        var seed: (x: Double, y: Double, a: Double)?
        var mound = 0.0, grow = 0.0, tufts = 0.0, calyx = 0.0
        var bend = 0.0, extra = 0.0, stretch = 0.0
        var leafL = 0.0, leafR = 0.0, flapL = 0.0, flapR = 0.0
        var glow = 0.0
        /// The stem's end, for a stem that starts at `base`.
        func top(_ base: CGPoint) -> CGPoint {
            let a = bend * .pi / 180, l = GardenShow.stem + stretch
            return P(base.x + l * sin(a), base.y - l * cos(a))
        }
        var roll: Double { bend * 1.5 + extra }
    }

    func plant(_ t: Double) -> Plant {
        let lam = lam(t), tau = t - Self.ask, e = evening(t)
        var p = Plant(), f = PaperFlower()
        f.cool = 0.6 * e
        let middle = P(start.card.midX, start.card.midY)
        if t < 1.30 {
            let lift = QE.outCubic(QE.seg(t, 0.06, 0.50))
            f.scale = 1 + 0.05 * lift * (1 - soft(t, 0.80, 1.18)) - 0.035 * bump(t, 0.50, 0.80) + (PaperFlower.headScale - 1) * soft(t, 0.80, 1.18) + 0.04 * bump(t, 0.82, 1.22)
            let breath = soft(t, 0.50, 0.74)
            f.sheetH = mix(start.card.height, PaperFlower.sheetHeight, breath)
            f.sheetW = mix(start.card.width, PaperFlower.round, breath)
            f.curl = soft(t, 0.60, 0.98)
            f.swell = spring(t - 0.80, 2.1, 6.5)
            f.corner = mix(30 / start.zoom, 0, soft(t, 0.55, 0.90))
            f.cut = soft(t, 0.62, 0.95)
            f.tint = soft(t, 0.70, 1.05)
            f.veins = soft(t, 0.78, 1.10)
            f.rx = keys(t, [(0.06, 0), (0.50, 8), (0.95, 2), (1.25, -4)])
            f.ry = keys(t, [(0.06, 0), (0.50, -11), (0.80, -5), (1.05, 0)])
            f.rz = keys(t, [(0.06, 0), (0.50, -1.5), (1.0, 0)])
            f.outline = soft(t, 0.66, 0.90)
            f.cream = soft(t, 0.60, 0.92)
            f.field = 1 - soft(t, 0.14, 0.46)
            f.fieldRect = start.field.offsetBy(dx: -middle.x, dy: -middle.y)
            var there = f
            there.place(on: P(Self.base.x, Self.base.y - Self.stem))
            let k = soft(t, 0.55, 1.20)
            f.cx = mix(middle.x, there.cx, k)
            f.cy = mix(middle.y - 12 * lift, there.cy, k)
        } else {
            f.swell = spring(t - 0.80, 2.1, 6.5)
        }
        f.shimmer = bump(t, 0.76, 1.40)

        // The seed: out of the button, down into the ground.
        if t >= 0.42, t < 0.95 {
            let lf = QE.outCubic(QE.seg(0.42, 0.06, 0.50))
            let from = middle.y - 12 * lf + (start.button.midY - 4 - middle.y) * (1 + 0.05 * lf)
            let q = QE.seg(t, 0.42, 0.78)
            var y = mix(from, Self.base.y - 6, q * q) - 10.8 * sin(.pi * q)
            if t >= 0.78 { y = Self.base.y - 6 + 9 * QE.outCubic(QE.seg(t, 0.80, 0.92)) }
            p.seed = (mix(start.button.midX, Self.base.x, QE.inOutSine(q)), y, 1 - QE.seg(t, 0.86, 0.94))
        }
        p.mound = spring(t - 0.78, 2.6, 7)
        p.tufts = spring(t - 1.00, 2.4, 6.5)
        p.grow = QE.outCubic(QE.seg(t, 0.92, 1.20))
        p.calyx = spring(t - 1.12, 3, 7)
        p.leafL = spring(t - 1.30, 2.4, 6)
        p.leafR = spring(t - 1.20, 2.4, 6)
        p.stretch = -4 * wobble(t - 1.20, 2.2, 6.5)

        // It sways while it waits.
        let env = soft(t, 1.40, 2.10)
        p.bend = env * 2.2 * turn(tau / 6)
        p.extra = env * 2 * sin(2 * .pi * tau / 3 + 0.7)
        f.spin = env * 4 * sin(2 * .pi * tau / 6 + 1)
        p.flapL = env * 3 * sin(2 * .pi * tau / 3 + 0.3)
        p.flapR = env * 3 * sin(2 * .pi * tau / 3 + 1.6)
        // Mei's pat on the leaf, still dying out if the tap came just after it.
        if tau >= 0, lam < 1.2 {
            let tapped = bloomAt.map { $0 - Self.ask }
            let round = ((tapped ?? tau) / 6).rounded(.down) * 6, at = tau - round
            if tapped.map({ $0 - round > 3.52 }) ?? true {
                let w = wobble(at - 3.52, 1.6, 3.2) * (1 - QE.seg(lam, 0.6, 1.2))
                p.flapR -= 18 * w; p.bend += 3 * w; f.spin += 6 * w
            }
        }

        if lam >= 0 {
            // The boop, then it gathers itself.
            var w = wobble(lam - 0.22, 1.4, 3.2)
            p.bend -= 3.5 * w; p.extra -= 5 * w; f.spin += 8 * w
            let g = bump(lam, 0.30, 0.62)
            f.sx = 1 + 0.06 * g; f.sy = 1 - 0.08 * g
            p.extra += 1.6 * turn(13 * lam) * bump(lam, 0.36, 0.60)
            f.shimmer = 0.9 * bump(lam, 0.30, 0.75)
            // The bloom, one petal after another.
            f.petals = [3.0, 1, 4, 0, 2].map { spring(lam - 0.58 - 0.03 * $0, 1.7, 5) }
            f.rx = mix(-4, -24, soft(lam, 0.58, 0.98))
            f.warm = soft(lam, 0.60, 1.00)
            f.heart = soft(lam, 0.66, 1.05)
            f.wordGlow = soft(lam, 0.62, 0.95)
            p.words = blend(p.words, rgb(0x2C3D88), f.wordGlow)
            p.glow = f.warm
            p.stretch += 9 * bump(lam, 0.58, 0.86)
            w = wobble(lam - 0.60, 2, 4.5)
            p.flapL += 16 * w; p.flapR -= 16 * w
            // It bows to Mei, and is blown back by the sneeze.
            let bow = soft(lam, 1.05, 1.42) - soft(lam, 1.93, 1.99), d = lam - 2.06
            let sneeze = lam < 1.93 ? 0 : d < 0 ? -24 * QE.outCubic(QE.seg(lam, 1.95, 2.06)) : -24 * exp(-3.6 * d) * cos(2 * .pi * 1.35 * d)
            p.bend += 3 * bow + sneeze
            p.extra += 10 * bow + 0.7 * sneeze
            f.spin -= 6 * bow
            if lam >= 1.95 {
                let d = lam - 1.95
                f.flutter = 20 * exp(-3 * d) * QE.seg(lam, 1.95, 1.99); f.flutterT = d
                p.flapL -= 22 * exp(-3.4 * d) * turn(2.4 * d)
                p.flapR -= 26 * exp(-3.4 * d) * sin(2 * .pi * 2.4 * d + 0.4)
                for n in 0..<5 { f.petals[n] += 0.10 * exp(-4 * d) * sin(2 * .pi * 3 * d + Double(n)) }
            }
            f.cool = 0.6 * e * (1 - 0.7 * f.warm)
        }
        if t >= 1.20 {
            f.rz += p.roll
            f.place(on: p.top(Self.base))
        }
        p.head = f
        return p
    }

    /// The words on their way from the card's lines to the bud's.
    private func words(_ t: Double) -> [FlowerWord] {
        zip(start.onCard, onBud).enumerated().map { n, q in
            let s = 0.48 + 0.03 * Double(min(n, 6)), x = soft(t, 0.53, 0.82), y = QE.outCubic(QE.seg(t, s, s + 0.24))
            return FlowerWord(text: q.0.text, x: mix(q.0.x, q.1.x, x), y: mix(q.0.y, q.1.y, y), size: mix(q.0.size, q.1.size, soft(t, s - 0.02, s + 0.22)))
        }
    }

    fileprivate func printHead(_ p: Plant, _ t: Double, sharp: Double) -> FlowerPress.Print? {
        let ink = t < 0.45 ? cardInk : t < 0.92 ? press.ink(words(t), area: cardArea, sharp: 3.4, halo: false) : ink(-1)
        var head = p.head
        head.dye = .of(before)
        return press.print(head, ink: ink, wordColour: p.words, sharp: sharp)
    }

    // MARK: The garden

    fileprivate struct Slot {
        var x: Double, depth: Double, size: Double, readable: Bool
        var opens: Double               // seconds after the tap
        /// (across the widest shot, how far, how big, near enough to read). The readable ones come first.
        private static let places: [(Double, Double, Double, Bool)] = [
            (52, 0.35, 1.00, true), (352, 0.12, 1.00, true), (300, 1.7, 1.00, true), (380, 0.62, 0.95, true),
            (150, 2.6, 1.05, false), (70, 4.2, 1.00, false), (262, 2.6, 0.95, false), (345, 4.2, 1.10, false),
            (30, 1.7, 0.95, false), (200, 7.0, 1.00, false), (120, 7.0, 0.90, false), (390, 2.6, 1.00, false),
        ]
        static func garden(count: Int) -> [Slot] {
            func shown(_ p: CGPoint, _ depth: Double) -> CGPoint {
                let s = GardenShow.size(2.3, depth)
                return P(201 + (p.x - 209) * s, 290 + (p.y + 63) * s)
            }
            let mine = shown(P(140, 505), 1)
            return places.prefix(count).map { across, depth, size, near in
                let x = 209 + (across - 201) / GardenShow.size(2.3, depth), q = shown(P(x, 650 - 120 * size), depth)
                return Slot(x: x, depth: depth, size: size, readable: near, opens: 3.45 + hypot(q.x - mine.x, q.y - mine.y) / 540)
            }
        }
    }

    /// A flower from before: closed, opening, open. Printed standing straight, on a stem that ends at zero.
    fileprivate func oldHead(_ n: Int, _ lam: Double) -> FlowerPress.Print? {
        let step = min(Self.steps - 1, Int(max(0, lam - slots[n].opens) * Self.rate))
        return oldHead(slots[n].readable ? n : -1, step, on: nil)
    }

    /// Those too far to read share one set of white pictures, coloured as they are drawn.
    fileprivate func wash(_ n: Int) -> UInt32? { slots[n].readable ? nil : PaperFlower.Paper.of(before - 1 - n).wash }

    private func oldHead(_ n: Int, _ step: Int, on bench: FlowerPress.Bench?) -> FlowerPress.Print? {
        let key = (n + 1) * 100 + step
        lock.lock(); let ready = printed[key]; lock.unlock()
        if let ready { return ready }
        let d = Double(step) / Self.rate
        var f = PaperFlower()
        f.petals = Array(repeating: spring(d, 1.8, 5.2), count: 5)
        f.rx = mix(-4, -20, soft(d, 0, 0.4))
        f.warm = soft(d, 0.02, 0.42); f.heart = soft(d, 0.08, 0.45); f.wordGlow = f.warm
        f.cool = 0.5 * (1 - 0.7 * f.warm)
        f.dye = n < 0 ? .plain : .of(before - 1 - n)
        f.place(on: .zero)
        // As many pixels as it is ever shown with.
        let sharp = n < 0 ? 1.1 : min(2.1, 3 * Self.size(2.18, slots[n].depth) * slots[n].size)
        guard let print = press.print(f, ink: n < 0 ? nil : ink(n), wordColour: rgb(0x2C3D88), sharp: sharp, on: bench) else { return nil }
        lock.lock(); printed[key] = print; lock.unlock()
        return print
    }

    fileprivate func oldPlant(_ n: Int, _ lam: Double) -> Plant {
        let slot = slots[n], ph = 1.3 * Double(n), w = wobble(lam - slot.opens, 1.6, 4)
        var p = Plant()
        p.grow = 1; p.calyx = 1; p.leafL = 1; p.leafR = 1; p.tufts = 1
        p.bend = 2 * sin(2 * .pi * 0.22 * lam + ph) + 4 * w
        p.extra = 2 * sin(2 * .pi * 0.33 * lam + ph + 1)
        p.stretch = 6 * bump(lam, slot.opens, slot.opens + 0.35)
        p.flapL = 3 * sin(2 * .pi * 0.4 * lam + ph) + 14 * w
        p.flapR = 3 * sin(2 * .pi * 0.4 * lam + ph + 1.3) - 14 * w
        p.glow = soft(lam, slot.opens + 0.02, slot.opens + 0.42)
        return p
    }

    // MARK: Mei

    struct Pose {
        var x = 282.0, y = 650.0, size = 0.40, sx = 1.0, sy = 1.0, rot = 0.0     // rot: counter-clockwise, as in the spec
        var earL = 0.0, earR = 0.0, tail = 0.0, sun = 0.0
        var arm = "Down", armRot = 0.0                                          // at rest: Home's small arm, never the longer one on her hip
        var paw = 0.0, pawRot = 0.0                                              // the paw at her mouth, fading in
        var eyes = "Open", mouth = "Small"
        var blush = 0.0, light = 0.0, shadow = 1.0, shadowY = 650.0
        var down = 0.0                                                          // the finished screen's hanging arm, fading in
    }
    /// Where each arm turns and where its paw is. The raised ones are drawn a little closer to the body
    /// (`tuck`), so no arm looks longer than the one at rest (owner, 2026-12-25).
    static let arms: [String: (pivot: CGPoint, paw: CGPoint)] = [
        "Up": (P(160, 345), tucked(P(160, 345), P(74, 297))), "Out": (P(165, 345), tucked(P(165, 345), P(61, 339))),
        "Yawn": (P(165, 345), P(177, 305)), "Down": (P(150, 330), P(80, 393)),
    ]
    static func pivot(_ arm: String) -> CGPoint { arms[arm]?.pivot ?? .zero }
    static let armLength = 86.0
    private static func tucked(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        let k = armLength / hypot(b.x - a.x, b.y - a.y)
        return P(a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k)
    }
    /// How far the picture of a raised arm moves in.
    static let tuck: [String: CGPoint] = [
        "Up": P(arms["Up"]!.paw.x - 74, arms["Up"]!.paw.y - 297), "Out": P(arms["Out"]!.paw.x - 61, arms["Out"]!.paw.y - 339),
    ]
    /// The turn that puts another arm's paw where this one's is, so the pictures can be swapped unseen.
    private static func match(_ a: String, _ r: Double, _ b: String) -> Double {
        guard let from = arms[a], let to = arms[b] else { return 0 }
        let c = cos(-r * .pi / 180), s = sin(-r * .pi / 180), dx = from.paw.x - from.pivot.x, dy = from.paw.y - from.pivot.y
        let x = from.pivot.x + dx * c - dy * s - to.pivot.x, y = from.pivot.y + dx * s + dy * c - to.pivot.y
        var d = (atan2(to.paw.y - to.pivot.y, to.paw.x - to.pivot.x) - atan2(y, x)) * 180 / .pi
        if d > 180 { d -= 360 } else if d < -180 { d += 360 }
        return d
    }
    static let upFromRest = match("Down", 0, "Up"), outFromRest = match("Down", 0, "Out"), asking = 14.0
    static let outFromUp = match("Up", asking, "Out")

    private func core(_ t: Double) -> Pose {
        var m = Pose()
        let lam = lam(t)
        if lam >= 0 { bloomPose(lam, &m) } else if t < Self.ask { arrive(t, &m) } else { wait((t - Self.ask).truncatingRemainder(dividingBy: 6), &m) }
        let b = soft(t, 1.95, 2.45) * 0.010 * turn((t - Self.ask) / 1.5)
        m.sy *= 1 + b; m.sx *= 1 - b / 2
        return m
    }

    private static func land(_ m: inout Pose, _ d: Double, _ y: Double, _ x: Double, _ f: Double, _ z: Double, _ a: Double = 1) {
        let w = wobble(d, f, z, a)
        m.sy *= 1 - y * w; m.sx *= 1 + x * w
    }

    private func arrive(_ t: Double, _ m: inout Pose) {
        let far = max(480, start.seen.maxX + 110)
        func hop(_ a: Double, _ b: Double, _ from: Double, _ to: Double, _ high: Double) -> Double {
            let k = QE.seg(t, a, b), s = sin(.pi * k)
            m.x = mix(from, to, QE.inOutSine(k)); m.y = Self.floor - high * s
            return s
        }
        if t < 1.18 { m.x = far } else if t < 1.40 {
            let s = hop(1.18, 1.40, far, 392, 30)
            m.sy = 1 + 0.06 * s; m.sx = 1 - 0.03 * s
        } else if t < 1.47 {
            m.x = 392; Self.land(&m, t - 1.40, 0.10, 0.06, 3.4, 9)
        } else if t < 1.72 {
            let s = hop(1.47, 1.72, 392, 282, 38)
            m.sy = 1 + 0.07 * s; m.sx = 1 - 0.035 * s
            Self.land(&m, t - 1.40, 0.10, 0.06, 3.4, 9)
        } else {
            Self.land(&m, t - 1.72, 0.11, 0.065, 2.8, 7, 1.2)
            let w = wobble(t - 1.72, 2.8, 7, 1.2)
            m.armRot = 6 * w; m.sun = -3 * w
        }
        m.shadow = 1 - 0.35 * (Self.floor - m.y) / 40
        m.rot = keys(t, [(1.76, 0), (1.96, 7), (2.14, 4), (2.40, 2)])
        m.x -= 6 * keys(t, [(1.76, 0), (1.96, 1), (2.14, 0.7), (2.40, 0)])
        switch t {
        case 1.72..<1.78: m.eyes = "Closed"
        case 1.78..<2.02: m.eyes = "LookL"
        case 2.02..<2.22: m.eyes = "Happy"; m.mouth = "W"
        default: break
        }
        m.blush = keys(t, [(2.0, 0), (2.2, 1), (2.35, 1), (2.6, 0.55)])
        if t >= 2.26 {
            m.arm = "Up"
            m.armRot = mix(Self.upFromRest, Self.asking, soft(t, 2.26, 2.52)) + 4 * wobble(t - 2.52, 2.4, 6)
        }
    }

    private func wait(_ u: Double, _ m: inout Pose) {
        m.blush = 0.55 + 0.45 * bump(u, 2.10, 3.10)
        switch u {
        case ..<0.45: m.arm = "Up"; m.armRot = mix(Self.asking, Self.upFromRest, soft(u, 0, 0.45))
        case ..<3.22: m.armRot = 4 * wobble(u - 0.45, 2.2, 6)
        case ..<3.86:
            m.arm = "Out"
            m.armRot = keys(u, [(3.22, Self.outFromRest), (3.42, -5), (3.52, 1), (3.62, -3), (3.86, Self.outFromRest)])
        case ..<5.30: m.armRot = 3 * wobble(u - 3.86, 2.2, 6)
        default: m.arm = "Up"; m.armRot = mix(Self.upFromRest, Self.asking, soft(u, 5.30, 5.90))
        }
        m.rot = keys(u, [(0, 2), (0.30, 2), (0.80, 4), (1.30, 4), (1.60, 0), (3.20, 0), (3.45, 8), (3.62, 8), (3.95, 0), (5.30, 0), (5.90, 2)])
            + 3.5 * turn((u - 2.15) / 0.95) * bump(u, 2.15, 3.05)
        m.x -= 12 * keys(u, [(3.20, 0), (3.45, 1), (3.62, 1), (3.95, 0)])
        switch u {
        case 0.30..<1.30, 3.05..<3.52: m.eyes = "LookL"
        case 1.30..<1.38, 4.70..<4.78: m.eyes = "Closed"
        case 2.15..<3.05: m.eyes = "Happy"; m.mouth = "W"
        case 3.52..<4.05: m.eyes = "Sparkle"; m.mouth = u < 3.74 ? "O" : "Open"
        default: break
        }
        m.earR = 15 * turn((u - 5.0) / 0.17) * bump(u, 5.0, 5.34)
        m.earL = 9 * turn((u - 1.85) / 0.2) * bump(u, 1.85, 2.05)
    }

    private func bloomPose(_ lam: Double, _ m: inout Pose) {
        // The tap can come at any moment of the round: the wind-up starts from wherever Mei is.
        if lam < 0.14, let at = bloomAt {
            var was = Pose()
            if at < Self.ask { arrive(at, &was) } else { wait((at - Self.ask).truncatingRemainder(dividingBy: 6), &was) }
            let k = soft(lam, 0, 0.14)
            m.rot = mix(was.rot, -6, k); m.x = mix(was.x, 286, k); m.blush = mix(was.blush, 0.55, k)
            m.arm = "Out"; m.armRot = mix(Self.match(was.arm, was.armRot, "Out"), Self.outFromUp + 30, k)
        } else {
            m.rot = keys(lam, [(0.14, -6), (0.22, 3), (0.30, 2.5), (0.50, 0)])
            m.x = 282 + keys(lam, [(0.14, 4), (0.22, -6), (0.30, -6), (0.55, 0)])
            m.blush = 0.55 + 0.45 * QE.seg(lam, 0.6, 0.9)
            if lam < 0.46 {
                m.arm = "Out"
                m.armRot = keys(lam, [(0.14, Self.outFromUp + 30), (0.22, -36), (0.30, -34), (0.46, Self.outFromUp)])
            } else if lam < 0.64 {
                m.arm = "Up"; m.armRot = mix(Self.asking, Self.upFromRest, soft(lam, 0.46, 0.64))
            } else { m.armRot = 4 * wobble(lam - 0.64, 2.2, 6) }
        }
        switch lam {
        case 0.04..<0.22: m.eyes = "Squint"; m.mouth = "W"
        case 0.22..<0.36, 0.58..<0.72: m.eyes = "Wide"; m.mouth = "O"
        case 0.36..<0.58: m.eyes = "Sparkle"
        case 0.72..<1.22: m.eyes = "Sparkle"; m.mouth = "Open"
        case 1.22..<1.55: m.eyes = "Closed"
        case 1.55..<1.93: m.eyes = "Half"; m.mouth = "O"
        case 1.93..<2.14: m.eyes = "Squint"; m.mouth = "Yawn"
        case 2.14..<2.95: m.eyes = "Happy"; m.mouth = "W"
        case 2.95..<4.70: m.eyes = "Sparkle"; m.mouth = "Open"
        case 5.07..<5.40, 5.73..<6.15: m.eyes = "Happy"; m.mouth = "W"
        case 5.40..<5.73: m.eyes = "Wink"; m.mouth = "W"
        default: break
        }
        // A happy hop as it opens.
        if lam >= 0.74, lam < 0.96 {
            let s = sin(.pi * QE.seg(lam, 0.74, 0.96))
            m.y -= 13 * s; m.sy *= 1 + 0.05 * s; m.sx *= 1 - 0.025 * s
        } else if lam >= 0.96 { Self.land(&m, lam - 0.96, 0.10, 0.06, 3, 8) }
        // Smells it...
        if lam >= 1.05 {
            let lean = soft(lam, 1.05, 1.38), breath = bump(lam, 1.25, 1.55)
            m.rot = 7 * lean; m.x = 282 - 5 * lean
            m.sy *= 1 + 0.03 * breath; m.sx *= 1 - 0.015 * breath
        }
        // ...ah... ah...
        if lam >= 1.55 {
            m.rot = keys(lam, [(1.55, 7), (1.68, 0), (1.76, 2), (1.93, -5)])
            m.x = keys(lam, [(1.55, 277), (1.68, 279), (1.93, 280)])
            m.sy = keys(lam, [(1.55, 1), (1.68, 1.05), (1.76, 1.03), (1.93, 1.08)])
            m.sx = 2 - m.sy.squareRoot()
            m.earL = -6 * QE.seg(lam, 1.6, 1.9); m.earR = -m.earL
        }
        // ...choo!
        if lam >= 1.93 {
            m.rot = keys(lam, [(1.93, -5), (1.99, 15), (2.12, 9), (2.35, 3), (2.62, 0)]) + 2.2 * turn(6 * (lam - 2.14)) * bump(lam, 2.14, 2.56)
            m.x = keys(lam, [(1.93, 280), (1.99, 270), (2.30, 276), (2.62, 282)])
            m.sy = keys(lam, [(1.93, 1.08), (1.99, 0.84), (2.12, 0.96), (2.30, 1)])
            m.sx = keys(lam, [(1.93, 0.96), (1.99, 1.09), (2.12, 1.02), (2.30, 1)])
            m.earL = -6 + 14 * QE.outCubic(QE.seg(lam, 1.93, 2.0)) - 8 * QE.seg(lam, 2.0, 2.3); m.earR = -m.earL
            m.blush = mix(1, 0.8, QE.seg(lam, 2.6, 3.0))
            m.armRot = lam < 2.66 ? 0 : 4 * wobble(lam - 2.66, 2.2, 6)
            m.paw = QE.seg(lam, 1.95, 2.02) * (1 - QE.seg(lam, 2.58, 2.66))
            m.pawRot = -6 * (1 - QE.outCubic(QE.seg(lam, 1.97, 2.12))) + 5 * turn(5 * (lam - 2.14)) * bump(lam, 2.14, 2.56)
        }
        m.light = 0.48 * soft(lam, 0.60, 1.00) * (1 - 0.30 * QE.seg(lam, 1.3, 2.0))
        // Up to Mei's place on the finished screen.
        if lam >= 5.75 {
            let k = QE.seg(lam, 5.77, 6.25), ke = QE.inOutCubic(k), s = sin(.pi * k)
            m.x = mix(282, start.meiEnd.x, ke); m.y = mix(Self.floor, start.meiEnd.y, ke) - 34 * s
            m.size = mix(0.40, start.meiEndSize, ke)
            m.sy = 1 + 0.05 * s; m.sx = 1 - 0.025 * s
            if lam >= 6.25 { Self.land(&m, lam - 6.25, 0.05, 0.03, 3, 9) }
            m.shadowY = lam >= 6.25 ? m.y : mix(Self.floor, start.meiEnd.y, ke)
            m.rot = 0; m.light *= 1 - ke; m.blush *= 1 - ke
            m.down = QE.seg(lam, 6.25, 6.38)
        }
    }

    /// Mei with her ears and tail a moment behind her.
    func mei(_ t: Double) -> Pose {
        var m = core(t)
        let d = 1.0 / 60
        guard t > 0.2 else { return m }
        let up = clamp((core(t - 0.07).y - core(t - 0.07 - d).y) / d, -600, 600)
        let side = clamp((core(t - 0.12).x - core(t - 0.12 - d).x) / d, -900, 900)
        let e = 0.9 * (core(t - 0.09).rot - m.rot), ear = clamp(-0.022 * up, -12, 12), tau = t - Self.ask, idle = soft(t, 2.0, 2.4)
        let calm = 1 - QE.seg(lam(t), 6.2, 6.4)        // the finished screen's Mei starts from rest
        m.earL = (m.earL + ear + e + idle * 1.5 * turn(tau / 3)) * calm
        m.earR = (m.earR - ear + e + idle * 1.5 * sin(2 * .pi * tau / 3 + 1.3)) * calm
        m.tail = (clamp(0.012 * side, -12, 12) + 1.2 * (core(t - 0.15).rot - m.rot) + idle * 3.5 * turn(tau / 2)) * calm
        return m
    }
}

// MARK: - Drawing

/// Draws one instant. `back` is the sky and the garden behind the screen's own cards, `front` the rest.
struct GardenArt {
    let show: GardenShow
    let t: Double
    /// Pixels for one stage point.
    let sharp: Double
    /// 1 while a tap skips to the finished screen: everything here fades.
    var leaving = 0.0

    private var lam: Double { show.lam(t) }
    private var seen: CGRect { show.start.seen }

    static func stage(_ g: GraphicsContext, _ size: CGSize) -> GraphicsContext {
        let s = GardenStage(size)
        var g = g
        g.translateBy(x: s.x, y: s.y)
        g.scaleBy(x: s.scale, y: s.scale)
        return g
    }

    func back(_ g: GraphicsContext) {
        let cam = show.camera(lam), e = show.evening(t) * (1 - leaving)
        sky(g, cam, e)
        var g = g
        g.opacity = 1 - leaving
        clouds(g, cam, e)
        horizon(g, cam)
        for depth in [11, 7, 4.2, 2.6, 1.7, 1.0] {
            hill(g, cam, depth, e)
            guard depth > 1 else { continue }
            for n in show.slots.indices where show.slots[n].depth == depth { flower(g, cam, n) }
        }
    }

    func front(_ g0: GraphicsContext) {
        let cam = show.camera(lam), e = show.evening(t)
        var g = g0
        g.opacity = 1 - leaving
        let p = show.plant(t), m = show.mei(t)
        let s = GardenShow.size(cam.d, 1)
        var c = g
        c.translateBy(x: 201 - cam.x * s, y: 290 - cam.y * s)
        c.scaleBy(x: s, y: s)
        if t < 1.2 {
            let all = GardenWarmUp.names(show.coat) + show.wear
            GardenWarmUp.draw(c, all.prefix(Int(t * 60)), at: P(p.head.cx, p.head.cy))
        }
        today(c, p, s)
        if t > 1.1 { mei(c, m, light: P(p.head.core.x, p.head.core.y), cool: e * (1 - 0.55 * clamp(m.light / 0.48))) }
        for depth in [0.75, 0.62, 0.35, 0.12] {
            hill(g, cam, depth, e)
            for n in show.slots.indices where show.slots[n].depth == depth { flower(g, cam, n) }
        }
        if e > 0.01 {
            g.fill(Path(seen), with: .radialGradient(Gradient(stops: [.init(color: Ink.navy.opacity(0), location: 0.55), .init(color: Ink.navy.opacity(0.16 * e), location: 1)]),
                                                     center: P(201, 470), startRadius: 0, endRadius: 560))
        }
        if t < 0.45 { cardWords(g, p.head) }
        love(c, p)
        pill(g)
        line(g)
    }

    // MARK: Sky

    private func sky(_ g: GraphicsContext, _ cam: (d: Double, x: Double, y: Double), _ e: Double) {
        let slide = 0.25 * (cam.y - 290), day = (rgb(0x6C8CF5), rgb(0x6480F2))
        let evening = [(0.0, rgb(0x4F66D8)), (520, rgb(0x5D78E6)), (874, rgb(0x7894F4))]
        let stops = (0...12).map { n -> Gradient.Stop in
            let q = Double(n) / 12, y = seen.minY + q * seen.height + slide
            let night = y <= 520 ? blend(evening[0].1, evening[1].1, clamp(y / 520)) : blend(evening[1].1, evening[2].1, clamp((y - 520) / 354))
            return .init(color: Color(blend(blend(day.0, day.1, q), night, e)), location: q)
        }
        g.fill(Path(seen), with: .linearGradient(Gradient(stops: stops), startPoint: P(0, seen.minY), endPoint: P(0, seen.maxY)))
        guard e > 0.01 else { return }
        for (x, y, r, a, ph) in [(60.0, 150.0, 90.0, 0.22, 0.0), (330, 240, 70, 0.18, 1), (300, 520, 110, 0.12, 2), (40, 430, 60, 0.14, 3),
                                 (210, 70, 80, 0.14, 4), (150, 300, 46, 0.12, 1.5), (380, 400, 40, 0.14, 2.5)] {
            let w = 2 * .pi * (t - GardenShow.ask) / 6 + ph
            glow(g, P(x + 7 * sin(w + 1.3), y - 0.12 * (cam.y - 290) + 9 * sin(w)), r, [(Ink.haze.opacity(a * e), 0), (Ink.haze.opacity(0), 1)])
        }
    }

    private func glow(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ stops: [(Color, Double)], flat: Double = 1) { Self.glow(g, c, r, stops, flat: flat) }
    static func glow(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ stops: [(Color, Double)], flat: Double = 1) {
        var g = g
        g.translateBy(x: c.x, y: c.y)
        g.scaleBy(x: 1, y: flat)
        g.fill(Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)),
               with: .radialGradient(Gradient(stops: stops.map { .init(color: $0.0, location: $0.1) }), center: .zero, startRadius: 0, endRadius: r))
    }
    private func warmth(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ a: Double) { Self.warmth(g, c, r, a) }
    static func warmth(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ a: Double) {
        guard a > 0.002 else { return }
        glow(g, c, r, [(Color(hex: 0xFFF1DC).opacity(0.62 * clamp(a)), 0), (Color(hex: 0xFFE9C9).opacity(0.26 * clamp(a)), 0.42), (Color(hex: 0xFFE9C9).opacity(0), 1)])
    }
    private func pool(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ a: Double) { Self.pool(g, c, r, a) }
    static func pool(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ a: Double) {
        guard a > 0.002 else { return }
        glow(g, c, r, [(Color(hex: 0xFFEBD0).opacity(0.55 * clamp(a)), 0), (Color(hex: 0xFFE9C9).opacity(0.18 * clamp(a)), 0.5), (Color(hex: 0xFFE9C9).opacity(0), 1)], flat: 0.22)
    }

    /// A long paper cloud, 300 across: a few wide bumps on a flat base.
    /// One outline point by point: joining the bumps with `Path.union` gave a plain box on iOS 26.5.
    static let cloud: Path = {
        let bumps = [(-90.0, 48.0), (-30, 72), (36, 60), (90, 39)]
        func top(_ x: Double) -> Double {
            var y = abs(x) <= 135 ? -21.0 + (abs(x) > 124.5 ? 10.5 - sqrt(max(0, 110.25 - pow(abs(x) - 124.5, 2))) : 0) : -10.5
            for (c, r) in bumps where abs(x - c) < r { y = min(y, -21 - 0.2 * r - 0.7 * r * sqrt(1 - pow((x - c) / r, 2))) }
            return y
        }
        var p = Path()
        p.move(to: P(-124.5, 0))
        p.addQuadCurve(to: P(-138, -30.6), control: P(-137, -4))
        for x in stride(from: -137.5, through: 135, by: 1.25) { p.addLine(to: P(x, top(x))) }
        p.addQuadCurve(to: P(124.5, 0), control: P(135, 0))
        p.closeSubpath()
        return p
    }()

    private func clouds(_ g: GraphicsContext, _ cam: (d: Double, x: Double, y: Double), _ e: Double) {
        guard e > 0.01 else { return }
        for (d, x, y, w, v) in [(26.0, -2900.0, -3150.0, 2600.0, 2.2), (26, 1700, -3600, 2200, 2.2), (18, -700, -2450, 1700, 3.4), (18, 2600, -2150, 1500, 3.4), (12, 300, -1700, 1150, 5)] {
            let s = GardenShow.size(cam.d, d), k = w * s / 300
            let at = x + 10 * d * sin(2 * .pi * (t - GardenShow.ask) / 6 + d) + v * max(0, lam) * d * 0.6
            var c = g
            c.opacity *= 0.85 * e
            c.translateBy(x: 201 + (at - cam.x) * s, y: 290 + (y - cam.y) * s)
            c.scaleBy(x: k, y: k)
            let far = clamp((d - 12) / 14)
            c.fill(Self.cloud, with: .linearGradient(Gradient(colors: [Color(blend(rgb(0x9AB0F7), rgb(0x86A0F4), far)), Color(blend(rgb(0x7F98F2), rgb(0x6D87EE), far))]),
                                                     startPoint: P(0, -105), endPoint: .zero))
            c.stroke(Self.cloud, with: .color(Color(hex: 0xBDCBFA).opacity(0.5)), lineWidth: 1 / k)
        }
    }

    private func horizon(_ g: GraphicsContext, _ cam: (d: Double, x: Double, y: Double)) {
        let a = hillAlpha(11) * QE.inOutSine(QE.seg(lam, 3.55, 4.75)) * (1 - soft(lam, 4.62, 5.10))
        guard a > 0.01 else { return }
        glow(g, P(201, 290 + (590 - cam.y) * GardenShow.size(cam.d, 11)), 330,
             [(Color(hex: 0xFFF1DF).opacity(0.30 * a), 0), (Color(hex: 0xF4ECFF).opacity(0.12 * a), 0.5), (Color(hex: 0xF4ECFF).opacity(0), 1)], flat: 0.30)
    }

    // MARK: Hills

    private static let hills: [Double: (high: Double, long: Double, ph: Double, colour: RGB)] = [
        // Lilac far away, mint close by, as in Mei's garden.
        11: (70, 260, 0.3, rgb(0x9C96F0)), 7: (60, 230, 1.7, rgb(0x8E9BEE)), 4.2: (56, 210, 2.9, rgb(0x7FA6E6)), 2.6: (50, 190, 0.9, rgb(0x74B4D8)),
        1.7: (44, 170, 4.1, rgb(0x6CBDC2)), 1.0: (38, 160, 5.2, rgb(0x63BDAA)), 0.75: (34, 150, 2.4, rgb(0x57AF99)),
    ]
    private func hillAlpha(_ depth: Double) -> Double {
        guard lam > 2.55 else { return 0 }
        var a = soft(lam, 2.55 + 0.05 * min(depth, 11) / 11, 3.20)
        if depth > 3 { a *= 1 - soft(lam, 4.62, 5.05) }
        return a * (1 - soft(lam, 5.75, 6.10))
    }

    private func hill(_ g: GraphicsContext, _ cam: (d: Double, x: Double, y: Double), _ depth: Double, _ e: Double) {
        guard let q = Self.hills[depth] else { return }
        let a = hillAlpha(depth), s = GardenShow.size(cam.d, depth)
        guard a > 0.003, s <= 3 else { return }
        let count = depth < 3 ? 130 : 60, left = seen.minX - 20, wide = seen.width + 40
        var edge = Path(), top = 1e9
        for n in 0...count {
            let sx = left + wide * Double(n) / Double(count), x = cam.x + (sx - 201) / s
            var y = GardenShow.floor - q.high * (0.55 + 0.30 * sin(x / q.long + q.ph) + 0.15 * sin(x / (q.long * 0.43) + 2 * q.ph))
            if depth < 3 {
                // A few tufts of grass cut into the edge.
                var k = (x / 9 + q.ph * 7).truncatingRemainder(dividingBy: 31); if k < 0 { k += 31 }
                if k < 3 { y -= 6 * sin(.pi * k / 3) * (0.6 + 0.4 * sin(x * 0.37 + q.ph)) }
            }
            let sy = 290 + (y - cam.y) * s
            top = min(top, sy)
            if n == 0 { edge.move(to: P(sx, sy)) } else { edge.addLine(to: P(sx, sy)) }
        }
        guard top < seen.maxY else { return }
        var body = edge
        body.addLine(to: P(left + wide, seen.maxY + 12)); body.addLine(to: P(left, seen.maxY + 12)); body.closeSubpath()
        // Its shadow on the paper behind it, in three soft steps.
        let near = min(s, 1.2)
        for w in [12.0, 7, 3] { g.stroke(edge, with: .color(Ink.navy.opacity(0.045 * a * (0.5 + 0.5 * e))), style: StrokeStyle(lineWidth: w * near + 2, lineJoin: .round)) }
        let c = blend(blend(rgb(0x8FA6F6), q.colour, 0.85), q.colour, e)
        var f = g
        f.opacity *= a
        f.fill(body, with: .linearGradient(Gradient(stops: [.init(color: Color(blend(c, rgb(0xE6EDFF), 0.24)), location: 0), .init(color: Color(c), location: 0.35),
                                                            .init(color: Color(blend(c, rgb(0x3F55C4), 0.22)), location: 1)]),
                                           startPoint: P(0, top), endPoint: P(0, top + 140 * s + 30)))
        var grain = f
        grain.blendMode = .multiply
        grain.opacity *= 0.5
        grain.fill(body, with: .tiledImage(Image("FlowerGrain"), origin: .zero, scale: 0.35))
        f.stroke(edge, with: .color(Color(hex: 0xE3EEFF).opacity(0.60)), lineWidth: max(0.8, 2 * min(s, 1)))
    }

    // MARK: Flowers

    /// Stem, leaves, calyx and grass. The head goes on top of it.
    static func green(_ g: GraphicsContext, _ p: GardenShow.Plant, _ base: CGPoint, bottom: CGPoint, roll: Double, size: Double) {
        let top = p.top(base), l = hypot(top.x - base.x, top.y - base.y), a = p.roll * .pi / 180
        let c1 = P(base.x, base.y - 0.42 * l), c2 = P(top.x - 0.36 * l * sin(a), top.y + 0.36 * l * cos(a))
        func at(_ q: Double) -> (CGPoint, Double) {
            let m = 1 - q, w = [m * m * m, 3 * m * m * q, 3 * m * q * q, q * q * q], d = [3 * m * m, 6 * m * q, 3 * q * q]
            let x = w[0] * base.x + w[1] * c1.x + w[2] * c2.x + w[3] * top.x, y = w[0] * base.y + w[1] * c1.y + w[2] * c2.y + w[3] * top.y
            let dx = d[0] * (c1.x - base.x) + d[1] * (c2.x - c1.x) + d[2] * (top.x - c2.x), dy = d[0] * (c1.y - base.y) + d[1] * (c2.y - c1.y) + d[2] * (top.y - c2.y)
            return (P(x, y), atan2(dx, -dy) * 180 / .pi)
        }
        for (q, side, angle, k, flap, name) in [(0.40, 1.0, 64.0, p.leafR, p.flapR, "FlowerLeafR"), (0.62, -1, -50, p.leafL, p.flapL, "FlowerLeafL")] where k > 0.01 && p.grow >= q {
            let (o, lean) = at(q)
            var c = g
            c.translateBy(x: o.x, y: o.y)
            c.rotate(by: .degrees(lean + angle - flap * side))
            c.scaleBy(x: clamp(0.35 + 0.65 * k, 0, 1.3), y: k)
            c.draw(Image(name), in: CGRect(x: -20, y: -60, width: 40, height: 64))
        }
        if p.grow > 0.002 {
            var stem = Path(), shine = Path()
            for n in 0...20 {
                let q = at(p.grow * Double(n) / 20).0
                if n == 0 { stem.move(to: q) } else { stem.addLine(to: q) }
                if n == 2 { shine.move(to: P(q.x - 1.3, q.y)) } else if n > 2, n < 19 { shine.addLine(to: P(q.x - 1.3, q.y)) }
            }
            g.stroke(stem, with: .color(Ink.navy), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
            g.stroke(stem, with: .color(Ink.leaf), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            g.stroke(shine, with: .color(Ink.leafLight), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
        }
        if p.calyx > 0.01 {
            var c = g
            c.translateBy(x: bottom.x, y: bottom.y)
            c.rotate(by: .degrees(roll))
            c.scaleBy(x: p.calyx * size, y: p.calyx * size)
            c.draw(Image("FlowerCalyx"), in: CGRect(x: -25, y: -28, width: 50, height: 40))
        }
    }
    static func tufts(_ g: GraphicsContext, _ base: CGPoint, _ k: Double) {
        guard k > 0.01 else { return }
        var c = g
        c.translateBy(x: base.x, y: base.y + 2)
        c.scaleBy(x: 1, y: k)
        c.draw(Image("FlowerTufts"), in: CGRect(x: -36, y: -28, width: 80, height: 30))
    }

    private func today(_ g0: GraphicsContext, _ p: GardenShow.Plant, _ zoom: Double) {
        let base = GardenShow.base, f = p.head, e = show.evening(t)
        // The soft floor they stand on.
        let a = lam < 5.75 ? e * (1 - 0.7 * hillAlpha(1)) : e
        if a > 0.01 { glow(g0, P(205, 656), 250, [(Ink.haze.opacity(0.5 * a), 0), (Ink.haze.opacity(0), 1)], flat: 0.16) }
        if t > 0.62, lam < 5.8 {
            let k = soft(t, 0.9, 1.3) * (1 - 0.6 * p.glow) * (1 - QE.seg(lam, 5.7, 5.8))
            glow(g0, P(base.x, 653), 36, [(Ink.shade.opacity(0.30 * k), 0), (Ink.shade.opacity(0), 1)], flat: 0.18)
            pool(g0, P(base.x + 30, 654), 150, 0.8 * p.glow * (1 - 0.4 * QE.seg(lam, 1.5, 2.5)) * (1 - QE.seg(lam, 5.6, 5.8)))
        }
        // The card's shadow while it lifts.
        let lift = QE.outCubic(QE.seg(t, 0.06, 0.50)), under = (1 - soft(t, 0.62, 1.0)) * lift
        if under > 0.002 {
            let w = f.sheetW * f.scale * (1 - 0.6 * f.curl), h = f.sheetH * f.scale
            var c = g0
            c.addFilter(.blur(radius: 6 + 10 * lift))
            c.fill(Path(roundedRect: CGRect(x: f.cx - w / 2, y: f.cy - h / 2 + 8 + 16 * lift, width: w, height: h), cornerRadius: 32), with: .color(Ink.shade.opacity(0.30 * under)))
        }
        warmth(g0, P(f.cx, f.cy), 140 * f.scale, 0.6 * bump(t, 0.76, 1.40))

        var g = g0
        var zoom = zoom
        let k = QE.seg(lam, 5.77, 6.25)
        if k > 0 {
            // Up with Mei to its place beside her.
            let kk = QE.inOutCubic(k), end = KeptFlowers.places[0], m = show.start.meiEndSize / 0.3148
            let s = mix(1, end.size * m, kk)
            g.translateBy(x: mix(base.x, show.start.meiEnd.x + end.x * m, kk), y: mix(base.y, show.start.meiEnd.y + end.y * m, kk) - 30 * sin(.pi * k))
            g.scaleBy(x: s, y: s)
            g.translateBy(x: -base.x, y: -base.y)
            zoom *= s
        }
        let core = P(f.core.x, f.core.y)
        warmth(g, core, 125 * f.scale, 0.75 * p.glow)
        warmth(g, core, 210 * f.scale, 0.95 * p.glow * bump(lam, 0.58, 1.3))
        if show.old.isEmpty {
            // The first one ever: its light reaches further while the camera looks.
            warmth(g, core, 330 * f.scale, 0.85 * p.glow * bump(lam, 3.3, 4.9))
            pool(g, P(base.x + 40, 654), 260, 0.9 * bump(lam, 3.3, 4.9))
        }
        if p.mound > 0.01 {
            var c = g
            c.translateBy(x: base.x, y: base.y)
            c.scaleBy(x: clamp(p.mound, 0, 1.2), y: p.mound)
            c.draw(Image("FlowerMound"), in: CGRect(x: -45, y: -18, width: 90, height: 24))
        }
        if p.grow > 0.001 { Self.green(g, p, base, bottom: f.bottom, roll: f.rz, size: 1) }
        if let head = show.printHead(p, t, sharp: min(4, max(1, sharp * zoom))) { g.draw(head.picture, in: head.frame) }
        Self.tufts(g, base, p.tufts)
        if let s = p.seed {
            var c = g
            c.opacity *= s.a
            c.draw(Image("FlowerSeed"), in: CGRect(x: s.x - 12, y: s.y - 12, width: 24, height: 24))
        }
    }

    private func flower(_ g: GraphicsContext, _ cam: (d: Double, x: Double, y: Double), _ n: Int) {
        let slot = show.slots[n], far = min(slot.depth, 7) / 7
        guard lam > 2.55, lam < 5.2 else { return }
        let a = slot.depth < 1 ? 1 : soft(lam, 2.62 + 0.10 * far, 3.25 + 0.15 * far) * (1 - soft(lam, 4.62, 5.05))
        let s = GardenShow.size(cam.d, slot.depth), k = s * slot.size
        guard a > 0.003, s <= 3 else { return }
        let x = 201 + (slot.x - cam.x) * s, y = 290 + (GardenShow.floor - cam.y) * s
        guard x > seen.minX - 160 * k, x < seen.maxX + 160 * k, y - 240 * k < seen.maxY, y > seen.minY - 20, let head = show.oldHead(n, lam) else { return }
        let p = show.oldPlant(n, lam), top = p.top(.zero), haze = (0.10 + 0.40 * clamp((slot.depth - 1.5) / 6)) * (1 - 0.5 * p.glow)
        var c = g
        c.translateBy(x: x, y: y)
        c.scaleBy(x: k, y: k)
        c.opacity *= a
        warmth(c, P(top.x, top.y - 86), 110, 0.55 * p.glow)
        pool(c, P(10, 3), 120, 0.75 * p.glow)
        let blur = slot.depth < 1 ? clamp((k - 0.78) * 5, 0, 3) : 0
        if blur > 0.3 { c.addFilter(.blur(radius: blur / k)) }
        c.drawLayer { l in
            Self.green(l, p, .zero, bottom: top, roll: p.roll, size: 0.95)
            var h = l
            h.translateBy(x: top.x, y: top.y)
            h.rotate(by: .degrees(p.roll))
            if let wash = show.wash(n) { h.addFilter(.colorMultiply(Color(hex: wash))) }
            h.draw(head.picture, in: head.frame)
            Self.tufts(l, .zero, 1)
            l.blendMode = .sourceAtop
            l.fill(Path(CGRect(x: -140, y: -260, width: 280, height: 300)), with: .color(Color(hex: 0x7C95F0).opacity(haze)))
        }
    }

    // MARK: Mei

    private func mei(_ g0: GraphicsContext, _ m: GardenShow.Pose, light: CGPoint, cool: Double) {
        Self.mei(g0, m, coat: show.coat, wear: show.wear, light: light, cool: cool)
    }
    static func mei(_ g0: GraphicsContext, _ m: GardenShow.Pose, coat: GojCoat, wear: [String], light: CGPoint, cool: Double) {
        let fur = coat.suffix, face = coat.lightFace ? "Light" : "", art = CGRect(x: 0, y: 0, width: 510, height: 540)
        func draw(_ g: GraphicsContext, _ name: String, _ r: Double = 0, _ pivot: CGPoint = .zero, _ a: Double = 1, moved: CGPoint = .zero) {
            guard a > 0.001 else { return }
            var c = g
            c.opacity *= a
            if r != 0 {
                c.translateBy(x: pivot.x, y: pivot.y)
                c.rotate(by: .degrees(-r))
                c.translateBy(x: -pivot.x, y: -pivot.y)
            }
            c.draw(Image(name), in: art.offsetBy(dx: moved.x, dy: moved.y))
        }
        var s = g0
        s.translateBy(x: m.x, y: m.shadowY)
        s.scaleBy(x: m.size * max(m.sx, 0.8), y: m.size)
        s.translateBy(x: -209, y: -512)
        draw(s, "HomeRigShadow", 0, .zero, clamp(m.shadow))
        g0.drawLayer { l in
            var g = l
            g.translateBy(x: m.x, y: m.y)
            g.rotate(by: .degrees(-m.rot))
            g.scaleBy(x: m.size * m.sx, y: m.size * m.sy)
            g.translateBy(x: -209, y: -512)
            draw(g, "HomeRigTail" + fur, m.tail, P(352, 440))
            draw(g, "HomeRigEarL" + fur, m.earL, P(140, 172))
            draw(g, "HomeRigEarR" + fur, m.earR, P(300, 176))
            draw(g, "HomeRigBodyNoArm" + fur)
            draw(g, "HomeRigEyes" + m.eyes + face)
            draw(g, "HomeRigMouth" + m.mouth + face)
            if m.blush > 0.001 {
                for x in [132.0, 292] { glow(g, P(x, 268), 30, [(Color(hex: 0xFF8FB0).opacity(0.78 * clamp(m.blush)), 0), (Color(hex: 0xFF8FB0).opacity(0), 1)]) }
            }
            draw(g, "HomeRigArm" + fur, m.sun, P(340, 345))
            for piece in wear { draw(g, piece) }
            let rest = m.arm == "Down"
            // A raised arm's fur stops before the sunglasses.
            var side = g
            if !rest { side.clip(to: Path(CGRect(x: -200, y: -200, width: 372, height: 940))) }
            draw(side, "HomeRigArmL" + m.arm + fur, m.armRot * (rest ? 1 - m.down : 1), GardenShow.pivot(m.arm), (1 - m.paw) * (rest ? 1 : 1 - m.down),
                 moved: GardenShow.tuck[m.arm] ?? .zero)
            draw(g, "HomeRigArmLYawn" + fur, m.pawRot, GardenShow.pivot("Yawn"), m.paw)
            if !rest { draw(g, "HomeRigArmLDown" + fur, 0, .zero, m.down) }
            // The evening's shade on the fur, then the flower's light. Only where Mei is.
            l.blendMode = .sourceAtop
            let around = Path(CGRect(x: m.x - 180, y: m.y - 260, width: 360, height: 290))
            if cool > 0.001 { l.fill(around, with: .color(Color(hex: 0x4F66D8).opacity(0.09 * clamp(cool)))) }
            if m.light > 0.001 {
                let c = Color(hex: 0xFFE6C4)
                l.fill(around, with: .radialGradient(Gradient(stops: [.init(color: c.opacity(0.62 * m.light), location: 0), .init(color: c.opacity(0.40 * m.light), location: 0.40),
                                                                      .init(color: c.opacity(0.14 * m.light), location: 0.70), .init(color: c.opacity(0), location: 1)]),
                                                     center: light, startRadius: 0, endRadius: 240))
            }
        }
    }

    // MARK: Words and small things

    /// The question fades and the button pulls itself together into the seed, both on the lifting card.
    private func cardWords(_ g0: GraphicsContext, _ f: PaperFlower) {
        let q = show.start, z = 1 / q.zoom
        var g = g0
        g.translateBy(x: f.cx, y: f.cy)
        g.scaleBy(x: f.scale, y: f.scale)
        g.translateBy(x: -q.card.midX, y: -q.card.midY)
        func text(_ s: String, _ size: Double, _ weight: Font.Weight, _ c: Color) -> Text { Text(s).font(Theme.font(size * z, weight, scales: false)).foregroundColor(c) }
        var a = g
        a.opacity *= 1 - soft(t, 0.05, 0.28)
        a.draw(text("One good thing today?", 22, .black, Theme.ink), at: P(q.question.x, q.question.y - 6 * soft(t, 0.05, 0.32)), anchor: .topLeading)
        guard t < 0.42 else { return }
        let press = 0.06 * bump(t, 0, 0.22), k = soft(t, 0.12, 0.42)
        let w = mix(q.button.width, 14, k), h = mix(q.button.height, 14, soft(t, 0.20, 0.42))
        var b = g
        b.translateBy(x: q.button.midX, y: q.button.midY - 4 * k)
        b.scaleBy(x: 1 + 0.3 * press, y: 1 - press)
        let pill = Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: h / 2)
        b.fill(pill, with: .color(Theme.action))
        if k > 0.5 { b.stroke(pill, with: .color(Ink.navy.opacity(QE.seg(k, 0.5, 1))), lineWidth: 2) }
        let out = soft(t, 0.10, 0.22)
        b.opacity *= 1 - out
        b.scaleBy(x: 1 - 0.3 * out, y: 1 - 0.3 * out)
        b.draw(text("Keep it", 18, .heavy, .white), at: .zero)
    }

    /// The little heart that jumps from the paw into the bud.
    private func love(_ g: GraphicsContext, _ p: GardenShow.Plant) {
        guard lam >= 0.21, lam <= 0.40 else { return }
        let k = soft(lam, 0.22, 0.38), s = QE.outBack(QE.seg(lam, 0.21, 0.27), 2.5) * (1 - 0.55 * k)
        var c = g
        c.opacity *= 1 - soft(lam, 0.33, 0.40)
        c.translateBy(x: mix(186, p.head.cx, k), y: mix(534, p.head.cy + 6, k) - 16 * sin(.pi * k))
        c.scaleBy(x: s, y: s)
        c.draw(Image("FlowerLove"), in: CGRect(x: -24, y: -24, width: 48, height: 48))
    }

    private func pill(_ g: GraphicsContext) {
        guard t >= 2.30, lam < 0.3 else { return }
        var a = 1.0, s = 1.0, y = 0.0
        if lam >= 0 {
            a = 1 - soft(lam, 0.05, 0.24); s = 1 - 0.07 * QE.outCubic(QE.seg(lam, 0, 0.08))
        } else if t < GardenShow.ask {
            let k = QE.seg(t, 2.34, 2.62)
            a = soft(t, 2.34, 2.50); s = 0.86 + 0.14 * QE.outBack(k, 2.2); y = 6 * (1 - QE.outCubic(k))
        } else { s = 1 + 0.02 * turn((t - GardenShow.ask) / 2) }
        let words = g.resolve(Text("Tap to help it bloom").font(Theme.font(16, .heavy, scales: false)).foregroundColor(Theme.ink)), size = words.measure(in: CGSize(width: 380, height: 60))
        var c = g
        c.opacity *= a
        c.translateBy(x: 201, y: 748 + y)
        c.scaleBy(x: s, y: s)
        let box = CGRect(x: -size.width / 2 - 20, y: -19, width: size.width + 40, height: 38)
        var d = c
        d.addFilter(.shadow(color: Ink.shade.opacity(0.18), radius: 5, y: 3))
        d.fill(Path(roundedRect: box, cornerRadius: 19), with: .color(.white))
        c.draw(words, at: .zero)
    }

    /// "That's a good one.", written from left to right.
    private func line(_ g: GraphicsContext) {
        guard lam > 5.17, lam < 5.91 else { return }
        let words = g.resolve(Text("\u{00A0}That's a good one.\u{00A0}").font(.custom("Caveat-Bold", fixedSize: 38)).foregroundColor(.white)), size = words.measure(in: CGSize(width: 400, height: 90))
        let left = 201 - size.width / 2, y = 382 - 6 * QE.outCubic(QE.seg(lam, 5.20, 5.85))
        let edge = left - 10 + (size.width + 30) * QE.inOutSine(QE.seg(lam, 5.21, 5.75))
        var c = g
        c.opacity *= 1 - soft(lam, 5.71, 5.89)
        c.drawLayer { l in
            var d = l
            d.addFilter(.shadow(color: Ink.shade.opacity(0.25), radius: 3, y: 2))
            d.draw(words, at: P(201, y))
            l.blendMode = .destinationIn
            l.fill(Path(CGRect(x: left - 20, y: y - 50, width: size.width + 60, height: 100)),
                   with: .linearGradient(Gradient(colors: [.black, .black.opacity(0)]), startPoint: P(edge - 18, 0), endPoint: P(edge + 2, 0)))
        }
    }

    // MARK: Standing still

    /// An open flower with its words, as it stays on the finished screen. The stem starts at the origin.
    static func open(_ g: GraphicsContext, _ head: FlowerPress.Print, glow a: Double = 0.6) {
        var p = GardenShow.Plant()
        p.grow = 1; p.calyx = 1; p.leafL = 1; p.leafR = 1
        let top = p.top(.zero), r = 110.0
        g.fill(Path(ellipseIn: CGRect(x: -r, y: top.y - 86 - r, width: 2 * r, height: 2 * r)),
               with: .radialGradient(Gradient(stops: [.init(color: Color(hex: 0xFFF1DC).opacity(0.62 * a), location: 0), .init(color: Color(hex: 0xFFE9C9).opacity(0.26 * a), location: 0.42),
                                                      .init(color: Color(hex: 0xFFE9C9).opacity(0), location: 1)]), center: P(0, top.y - 86), startRadius: 0, endRadius: r))
        green(g, p, .zero, bottom: top, roll: 0, size: 0.95)
        var h = g
        h.translateBy(x: top.x, y: top.y)
        h.draw(head.picture, in: head.frame)
        tufts(g, .zero, 1)
    }
}

// MARK: - The flowers that stay

/// Today's flower beside Mei and up to three from before, on the Good things screen.
struct KeptFlowers: View {
    /// From Mei's feet, for a Mei 170 points tall: across, down, how big.
    static let places: [(x: Double, y: Double, size: Double)] = [(-82.6, 2.6, 0.34), (-140.6, 5.6, 0.22), (139.4, 4.6, 0.26), (181.4, 6.6, 0.19)]

    let text: String
    let before: Int
    /// Mei's height on this phone against 170.
    let size: Double
    /// The first one is carried here by the animation; the others grow up when this turns true.
    var grown: Bool
    var first: Bool

    @State private var heads: [FlowerPress.Print] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<min(4, 1 + before), id: \.self) { n in
                let q = Self.places[n], up = n == 0 ? first : grown
                Canvas { g, box in
                    guard heads.indices.contains(n) else { return }
                    let head = heads[n]
                    var g = g
                    g.translateBy(x: box.width / 2, y: box.height - 8)
                    g.scaleBy(x: q.size * size, y: q.size * size)
                    GardenArt.open(g, head)
                }
                .frame(width: 96, height: 104)
                .scaleEffect(x: up ? 1 : 0.6, y: up ? 1 : 0.02, anchor: .bottom)
                .opacity(up ? 1 : 0)
                .animation(reduceMotion || n == 0 ? nil : .spring(response: 0.45, dampingFraction: 0.45).delay(0.07 * Double(n)), value: up)
                .offset(x: q.x * size, y: q.y * size - 44)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: text) { print() }
    }

    private func print() {
        guard let press = FlowerPress.shared else { return }
        func open(_ words: String?, _ n: Int) -> FlowerPress.Print? {
            var f = PaperFlower()
            f.dye = .of(before - n)
            f.petals = [1, 1, 1, 1, 1]; f.warm = 1; f.heart = 1; f.wordGlow = 1
            f.rx = words == nil ? -20 : -24
            f.place(on: .zero)
            return press.print(f, ink: words.flatMap { press.ink(FlowerWords.bud($0), area: GardenShow.budArea, sharp: 3, halo: true) },
                               wordColour: rgb(0x2C3D88), sharp: 1.6)
        }
        heads = (0..<min(4, 1 + before)).compactMap { open($0 == 0 ? text : nil, $0) }
    }
}

// MARK: - Ready in time

/// Mei's pictures are big, and handing them all to the screen at once held the story for half a second as
/// she hopped in. So they are drawn once while the person writes, too faint to see, and again one by one
/// under the lifting card.
struct GardenWarmUp: View {
    static func names(_ coat: GojCoat) -> [String] {
        let fur = coat.suffix, face = coat.lightFace ? "Light" : ""
        return ["Tail", "EarL", "EarR", "BodyNoArm", "Arm", "ArmLUp", "ArmLOut", "ArmLYawn", "ArmLDown"].map { "HomeRig" + $0 + fur }
            + ["EyesOpen", "EyesClosed", "EyesLookL", "EyesHappy", "EyesSparkle", "EyesWide", "EyesSquint", "EyesHalf", "EyesWink",
               "MouthSmall", "MouthW", "MouthO", "MouthOpen", "MouthYawn"].map { "HomeRig" + $0 + face }
            + ["HomeRigShadow", "FlowerGrain", "FlowerCalyx", "FlowerLeafL", "FlowerLeafR", "FlowerSeed", "FlowerMound", "FlowerTufts", "FlowerLove"]
    }
    static func draw(_ g: GraphicsContext, _ names: ArraySlice<String>, at c: CGPoint) {
        var g = g
        g.opacity = 0.006
        for n in names { g.draw(Image(n), in: CGRect(x: c.x - 102, y: c.y - 108, width: 204, height: 216)) }
    }

    var body: some View {
        Canvas { g, size in Self.draw(g, Self.names(.current)[...], at: CGPoint(x: size.width / 2, y: size.height / 2)) }
            .frame(width: 204, height: 216)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { FlowerPress.warmUp() }
    }
}

#if DEBUG
/// Debug builds only: draws the garden's instants into a folder, to lay them beside the artist's video.
/// `-debug.goodFrames <folder> -debug.goodTimes 0.3,0.84,9.18` (seconds as in the video: the tap is at
/// 8.6), `-debug.goodTap 4.1` for another moment, `-debug.goodText`, `-debug.goodOld 0...12`,
/// `-debug.goodSize 375x667`, `-debug.goodWear beanie,scarf`. Writes how long a frame took to work out.
enum GardenFilm {
    static var folder: String? { UserDefaults.standard.string(forKey: "debug.goodFrames") }

    @MainActor static func run() {
        guard let folder else { return }
        let d = UserDefaults.standard
        let side = (d.string(forKey: "debug.goodSize") ?? "402x874").split(separator: "x").compactMap { Double($0) }
        let size = CGSize(width: side[0], height: side[1]), stage = GardenStage(size)
        let text = d.string(forKey: "debug.goodText") ?? "The sun came out"
        let lines = ["Ate a real breakfast", "My sister called", "A long hot shower", "Finished the laundry"]
        let count = d.object(forKey: "debug.goodOld") == nil ? 12 : d.integer(forKey: "debug.goodOld")
        let wear = (d.string(forKey: "debug.goodWear") ?? "").split(separator: ",").compactMap { OutfitID(rawValue: String($0)) }.clothes
        var start = GardenStart()
        start.zoom = stage.scale
        start.seen = stage.rect(CGRect(origin: .zero, size: size))
        start.onCard = FlowerWords.card(text, size: 28, left: 52.5 - 201, top: 414.3 - 444, width: 295)
        let begin = CACurrentMediaTime()
        guard let show = GardenShow(text: text, old: (0..<count).map { lines[$0 % 4] }, start: start, wear: wear) else { return }
        let ready = CACurrentMediaTime() - begin
        let tap = d.object(forKey: "debug.goodTap") == nil ? 8.6 : d.double(forKey: "debug.goodTap")
        let times = (d.string(forKey: "debug.goodTimes") ?? "0").split(separator: ",").compactMap { Double($0) }
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        var log = String(format: "ready in %.0f ms\n", ready * 1000)
        for t in times {
            autoreleasepool {
                show.bloomAt = t >= tap ? tap : nil
                let from = CACurrentMediaTime()
                _ = show.printHead(show.plant(t), t, sharp: 3)
                let print = CACurrentMediaTime() - from
                let art = GardenArt(show: show, t: t, sharp: 3)
                let page = ZStack {
                    Canvas { g, s in art.back(GardenArt.stage(g, s)) }
                    Canvas { g, s in art.front(GardenArt.stage(g, s)) }
                }.frame(width: size.width, height: size.height)
                let draw = ImageRenderer(content: page)
                draw.scale = d.object(forKey: "debug.goodScale") == nil ? 1.5 : d.double(forKey: "debug.goodScale")
                let image = draw.uiImage
                log += String(format: "%.3f flower %.1f ms, picture %.1f ms\n", t, print * 1000, (CACurrentMediaTime() - from - print) * 1000)
                try? image?.pngData()?.write(to: URL(fileURLWithPath: String(format: "%@/f%06.3f.png", folder, t)))
            }
        }
        try? log.write(toFile: folder + "/done.txt", atomically: true, encoding: .utf8)
        exit(0)
    }
}
#endif
