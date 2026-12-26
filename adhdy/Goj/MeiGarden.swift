import Combine
import SwiftUI

// Mei's garden (owner, 2026-12-25: "like a top tier studio game"): every good thing kept is a paper
// flower you can walk to. It is a small game world, not a film: `GardenWorld` moves everything with
// springs, `GardenScene` draws one instant of it. The same world lives in the card on Me and on the
// whole screen, so the card opens into the garden without a cut.
//
// Swiping is the wind: flowers bend with it and swing back, buds open as you pass, and where you stop
// the flower's words fly up into the sky. Flowers, hills and Mei are the ones of `GoodThingGarden.swift`.

private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
private func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func turn(_ x: Double) -> Double { sin(2 * .pi * x) }
private func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { QE.inOutCubic(QE.seg(t, a, b)) }
private func wobble(_ d: Double, _ f: Double, _ z: Double, _ a: Double = 1) -> Double { d > 0 ? a * exp(-z * d) * sin(2 * .pi * f * d) : 0 }
private func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { t <= a || t >= b ? 0 : sin(.pi * (t - a) / (b - a)) }
private func spring(_ d: Double, _ f: Double, _ z: Double) -> Double {
    guard d > 0 else { return 0 }
    let w = 2 * .pi * f
    return 1 - exp(-z * d) * (cos(w * d) + z / w * sin(w * d))
}
private func keys(_ t: Double, _ k: [(Double, Double)]) -> Double {
    if t <= k[0].0 { return k[0].1 }
    for n in 1..<k.count where t <= k[n].0 { return mix(k[n - 1].1, k[n].1, soft(t, k[n - 1].0, k[n].0)) }
    return k[k.count - 1].1
}
/// The same number for the same place, every time: 0 to 1.
private func dice(_ n: Int, _ salt: Double) -> Double {
    let x = sin(Double(n) * 12.9898 + salt * 78.233) * 43758.5453
    return x - x.rounded(.down)
}
private func rgb(_ h: UInt32) -> RGB { RGB(Double(h >> 16 & 255), Double(h >> 8 & 255), Double(h & 255)) / 255 }
private func blend(_ a: RGB, _ b: RGB, _ k: Double) -> RGB { a + (b - a) * k }
private extension Color {
    init(_ c: RGB, _ a: Double = 1) { self.init(.sRGB, red: c.x, green: c.y, blue: c.z, opacity: a) }
}

// MARK: - The flowers' pictures

/// Printed flowers of the garden, made on another thread. A bud hides its words, so all flowers share
/// one set of blank pictures while they open, and each has one picture of its own, open, with words.
final class GardenHeads {
    static let steps = 38, rate = 30.0
    private let press: FlowerPress
    private var blank: [Int: FlowerPress.Print] = [:], own: [String: FlowerPress.Print] = [:], asked: Set<String> = []
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "goj.garden", qos: .userInitiated)
    private lazy var bench = FlowerPress.Bench()

    init?() {
        guard let press = FlowerPress.shared else { return nil }
        self.press = press
    }

    static func shape(_ d: Double) -> PaperFlower {
        var f = PaperFlower()
        f.petals = Array(repeating: spring(d, 1.8, 5.2), count: 5)
        f.rx = mix(-4, -20, soft(d, 0, 0.4))
        f.warm = soft(d, 0.02, 0.42); f.heart = soft(d, 0.08, 0.45); f.wordGlow = f.warm
        f.place(on: .zero)
        return f
    }

    /// The first and the last picture at once; the ones between when the whole garden is open.
    func warmUp(all: Bool) {
        for n in [0, Self.steps - 1] + (all ? Array(1..<Self.steps - 1) : []) {
            queue.async { [weak self] in autoreleasepool { self?.printBlank(n) } }
        }
    }
    private func printBlank(_ n: Int) {
        lock.lock(); let ready = blank[n] != nil; lock.unlock()
        var f = Self.shape(Double(n) / Self.rate)
        f.dye = .plain
        guard !ready, let p = press.print(f, ink: nil, sharp: 1.7, on: bench) else { return }
        lock.lock(); blank[n] = p; lock.unlock()
    }
    /// Lets the pictures between go when only the card is left.
    func rest() {
        lock.lock()
        blank = blank.filter { $0.key == 0 || $0.key == Self.steps - 1 }
        lock.unlock()
    }

    func opening(_ d: Double) -> FlowerPress.Print? {
        let n = min(Self.steps - 1, max(0, Int(d * Self.rate)))
        lock.lock(); defer { lock.unlock() }
        if let p = blank[n] { return p }
        return n < 5 ? blank[0] : blank[Self.steps - 1] ?? blank[0]
    }
    /// The colour goes with the flower's place, so the same words may be there in two colours.
    private static func key(_ text: String, _ n: Int) -> String { "\(n % PaperFlower.Paper.all.count)" + text }
    func words(_ text: String, _ n: Int) -> FlowerPress.Print? {
        lock.lock(); defer { lock.unlock() }
        return own[Self.key(text, n)]
    }
    /// Prints these if they are missing and forgets the ones that are not near any more.
    func want(_ flowers: [(text: String, n: Int)]) {
        let near = Set(flowers.map { Self.key($0.text, $0.n) })
        lock.lock()
        if own.count > 40 { own = own.filter { near.contains($0.key) } ; asked = asked.intersection(near) }
        let new = flowers.filter { asked.insert(Self.key($0.text, $0.n)).inserted }
        lock.unlock()
        for (text, n) in new {
            queue.async { [weak self] in
                autoreleasepool {
                    var f = Self.shape(9)
                    f.dye = .of(n)
                    guard let self, let ink = self.ink(text, 3),
                          let p = self.press.print(f, ink: ink, wordColour: rgb(0x2C3D88), sharp: 2.4, on: self.bench) else { return }
                    self.lock.lock(); self.own[Self.key(text, n)] = p; self.lock.unlock()
                }
            }
        }
    }
    private func ink(_ text: String, _ sharp: Double) -> FlowerInk? {
        press.ink(FlowerWords.bud(text), area: GardenShow.budArea, sharp: sharp, halo: true)
    }

    // One flower may turn round by itself: printed for every frame, on the main thread.
    private var live: (text: String, ink: FlowerInk?)?
    func turning(_ text: String, _ f: PaperFlower) -> FlowerPress.Print? {
        if live?.text != text { live = (text, ink(text, 4)) }
        return press.print(f, ink: live?.ink, wordColour: rgb(0x2C3D88), sharp: 2.4)
    }
}

// MARK: - The world

final class GardenWorld: ObservableObject {
    struct Flower {
        let key: String
        let text: String, date: Date?          // no date: the bud that waits for today
        let x: Double, depth: Double, size: Double, phase: Double
        var bend = 0.0, speed = 0.0            // its stem, a spring in the wind
        var openedAt: Double?
        var turnedAt = -9.0
        var bud: Bool { date == nil }
    }
    struct Bit {                               // a petal, a spark, a heart or a puff of dust
        enum Kind { case petal, spark, heart, dust }
        var kind: Kind, x: Double, y: Double, depth: Double, vx: Double, vy: Double
        var size: Double, turn: Double, spin: Double, age = 0.0, life: Double
    }
    struct Line { let words: [FlowerWord], day: String?, from: CGPoint, at: Double; var goneAt: Double?; var blown = 0.0 }
    enum Feel { case bloom, firm, purr }
    private struct Flight { let from: Double, to: Double, target: Int, start: Double, seconds: Double, carries: Bool, meiFrom: Double; var ridden = 0.0 }

    // Where things stand. Stage points, as in the "Keep it" film: the ground is at 650.
    static let ground = 650.0, high = 150.0, close = 0.8, beside = 142.0, gap = 285.0
    private static let rows = [1.0, 1.45, 1.22, 1.0, 1.22, 1.45]

    private(set) var now = 0.0
    private(set) var flowers: [Flower] = []
    private(set) var bits: [Bit] = []
    private(set) var cam = 0.0, camSpeed = 0.0, depth = 1.0, back = 0.0
    /// How far the hills have moved. It never jumps, not even where a long flight takes a short cut.
    private(set) var ridden = 0.0
    private(set) var focus = 0
    private(set) var line: Line?, gone: Line?
    var coat = GojCoat.current, wear: [String] = []
    var part = DayPart.now
    var still = false
    /// The whole screen: words, buttons and vibration. The card is only alive.
    private(set) var visiting = false
    private(set) var door = 0.0                // 0 the card, 1 the whole screen
    private var doorAt = -9.0, doorTo = 0.0, doorFrom = 0.0
    var feel: (Feel) -> Void = { _ in }
    let heads = GardenHeads()

    // For the buttons.
    @Published private(set) var atBud = false
    @Published private(set) var flying = false
    @Published private(set) var here = (earlier: false, later: false)

    // The finger.
    private var dragFrom: Double?, pull = 0.0, began = 0, pulled = 0.0
    private var flight: Flight?
    private var widen = (at: -9.0, much: 0.0, seconds: 1.0)
    private var holding: Int?                  // stays a bud until Mei is there
    private var lastBloom = -9.0, recent: [Int] = []
    private var wantedAt = -9

    // Mei.
    struct Mei {
        var x = 0.0, depth = 1.0, y = 0.0
        var hop: (from: Double, to: Double, d0: Double, d1: Double, at: Double, seconds: Double, high: Double)?
        var landed = -9.0, hard = 1.0, booped = -9.0, patted = -9.0, rested = 0.0
        var greeted = -1                       // the flower she has already booped
        var way = 0.0
    }
    private(set) var mei = Mei()

    // What the first seven good things bring.
    /// The ones that were seen arriving before; they are simply there.
    var known: Set<Int> = []
    var brought: (Int) -> Void = { _ in }
    private(set) var came: [Double?] = Array(repeating: nil, count: GardenThing.allCases.count)
    private(set) var touched = Array(repeating: -9.0, count: GardenThing.allCases.count), sproutAt = -9.0
    private var newsAt = -9.0, newsFor = -1
    @Published private(set) var news: GardenThing?
    /// How many places for the flowers to come are shown.
    static let sprouts = 3
    static func row(_ n: Int) -> Double { rows[n % rows.count] }
    func thing(_ n: Int) -> CGPoint {
        let p = GardenThing(rawValue: n)?.place ?? .zero
        return P(flowers[n].x + p.x, 650 + p.y)
    }
    private func things(_ dt: Double) {
        if news != nil || newsFor >= 0, newsFor != focus || now - newsAt > 5 { newsFor = -1; tellNews(nil) }
        guard visiting, doorTo == 1, came.indices.contains(focus), came[focus] == nil, !flowers[focus].bud, let l = line, now - l.at > (still ? 0 : 1.15) else { return }
        let n = focus
        came[n] = now; newsAt = now; newsFor = n
        feel(.firm)
        if !still {
            mei.booped = now
            let at = thing(n)
            for k in 0..<12 {
                let a = Double.pi * (0.08 + 0.84 * Double(k) / 11)
                bits.append(Bit(kind: .spark, x: at.x, y: at.y - 20, depth: flowers[n].depth, vx: cos(a) * 190, vy: -sin(a) * 210, size: .random(in: 2.5...5), turn: 0, spin: 0, life: .random(in: 0.6...1.1)))
            }
            for k in 0..<6 { bits.append(Bit(kind: .dust, x: at.x + (k % 2 == 0 ? -26 : 26), y: at.y - 2, depth: flowers[n].depth, vx: (k % 2 == 0 ? -1 : 1) * .random(in: 40...130), vy: .random(in: -22 ... -4), size: .random(in: 7...14), turn: 0, spin: 0, life: 0.5)) }
        }
        later(0.3) { $0.feel(.purr) }
        tellNews(GardenThing(rawValue: n))
        brought(n)
    }
    private func tellNews(_ t: GardenThing?) { DispatchQueue.main.async { [weak self] in if let self, self.news != t { self.news = t } } }

    // MARK: Planting

    /// The good things, oldest first, and a bud at the end when today's is not written yet.
    func plant(_ things: [GoodThing], waiting: Bool, wear: [String], coat: GojCoat = .current) {
        self.wear = wear; self.coat = coat; part = .now
        let day = DateFormatter(); day.dateFormat = "yyyyMMdd"
        let old = Dictionary(flowers.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
        let first = flowers.isEmpty, wasBud = flowers.last?.bud == true, count = flowers.count
        var new = things.enumerated().map { n, t in Self.flower(n, key: day.string(from: t.date) + t.text, text: t.text, date: t.date) }
        if waiting { new.append(Self.flower(new.count, key: "bud", text: "", date: nil)) }
        for n in new.indices { if let was = old[new[n].key] { new[n].openedAt = was.openedAt; new[n].bend = was.bend } }
        flowers = new
        for n in came.indices { came[n] = n < things.count ? came[n] ?? (known.contains(n) ? now - 9 : nil) : nil }
        guard !new.isEmpty else { return }
        if first || !new.indices.contains(focus) || (!visiting && count != new.count) {
            stand(at: new.count - 1)
        } else if wasBud, !waiting {
            // Today's was just written: it opens as soon as Mei sees it.
            focus = new.count - 1
            if visiting { mei.greeted = -1; line = nil; holding = focus } else { flowers[focus].openedAt = now + 0.6 }     // in the card it simply opens
        }
        tell()
        heads?.warmUp(all: visiting)
        wantedAt = -9
    }
    private static func flower(_ n: Int, key: String, text: String, date: Date?) -> Flower {
        Flower(key: key, text: text, date: date, x: Double(n) * gap + 16 * (dice(n, 1) - 0.5), depth: rows[n % rows.count],
               size: 0.94 + 0.14 * dice(n, 2), phase: 6.28 * dice(n, 3))
    }
    private func place(_ n: Int) -> Double { flowers[n].x + 71 }
    private func stand(at n: Int) {
        focus = n; cam = place(n); depth = flowers[n].depth; camSpeed = 0
        mei = Mei(); mei.x = flowers[n].x + Self.beside; mei.depth = depth; mei.greeted = n; mei.rested = now
        for i in flowers.indices where abs(i - n) < 9 && !flowers[i].bud && flowers[i].openedAt == nil { flowers[i].openedAt = now - 9 }
    }

    // MARK: Coming and going

    /// The card grows into the whole screen. The camera draws back over a field of buds, they open in a
    /// ring around Mei, and it comes down again beside the last flower.
    func enter(from card: Bool, first: Bool) {
        visiting = true
        heads?.warmUp(all: true)
        doorFrom = card ? door : 1; doorTo = 1; doorAt = now; door = doorFrom
        guard !still else { door = 1; for n in flowers.indices where !flowers[n].bud { flowers[n].openedAt = now - 9 }; return }
        line = nil
        widen = (now, first ? 1.15 : 0.5, first ? 2.3 : 1.3)
        for n in flowers.indices where !flowers[n].bud { flowers[n].openedAt = nil }
        mei.greeted = -1
        let me = mei.x
        for n in flowers.indices where !flowers[n].bud {
            let away = abs(flowers[n].x - me) / 900 + (flowers[n].depth - 1) * 0.18
            if away < 1.6 { flowers[n].openedAt = now + (first ? 0.62 : 0.3) + away * 0.7 }
        }
        leap(to: mei.x, d: mei.depth, high: 60, seconds: 0.42)
        for _ in 0..<(first ? 26 : 12) { bits.append(petal(cam + 500 * (.random(in: -1...1)), 650 - .random(in: 60...420), depth: .random(in: 1...1.5), push: 120)) }
    }
    /// Back into the card, where the newest flower stands.
    func leave() {
        doorFrom = door; doorTo = 0; doorAt = now
        blowAway()
        guard !flowers.isEmpty else { return }
        dragFrom = nil
        go(to: flowers.count - 1, seconds: 0.5, carries: true)
        holding = nil
    }
    func left() {
        visiting = false; door = 0; doorTo = 0; flight = nil; tell(); gone = nil; line = nil; bits = []
        if !flowers.isEmpty { stand(at: flowers.count - 1) }
        heads?.rest()
    }

    // MARK: The finger

    var moving: Bool { dragFrom != nil || flight != nil || abs(camSpeed) > 8 || doorTo != door || now - widen.at < widen.seconds || !bits.isEmpty || now - mei.landed < 1 }
    private var last: Double { flowers.isEmpty ? 0 : place(flowers.count - 1) }
    private var start: Double { flowers.isEmpty ? 0 : place(0) }

    func drag(_ dx: Double) {
        guard !flowers.isEmpty, doorTo == 1 else { return }
        if dragFrom == nil { began = focus; dragFrom = cam; flight = nil; holding = nil; mei.y = 0; tell() }
        var to = (dragFrom ?? cam) - dx * 1.35 / Self.close
        if to < start { to = start - 90 * (1 - exp((to - start) / 260)) }
        if to > last { to = last + 90 * (1 - exp((last - to) / 260)) }
        pull = to; pulled = dx
    }
    /// Lets go: the garden runs on and stops beside a flower. Even a light swipe goes on to the next one
    /// (owner, 2026-12-25: it was "a little hard"), and a wild one passes four at most.
    func drop(_ ahead: Double) {
        guard dragFrom != nil, !flowers.isEmpty else { return }
        dragFrom = nil
        let to = cam - ahead * 1.7 / Self.close, here = nearest(cam)
        var n = min(max(nearest(to), here - 4), here + 4)
        let way = pulled + 0.4 * ahead
        if n == began, abs(way) > 20 { n = began + (way < 0 ? 1 : -1) }
        aim(min(max(n, 0), flowers.count - 1))
    }
    private func nearest(_ x: Double) -> Int { flowers.indices.min { abs(place($0) - x) < abs(place($1) - x) } ?? 0 }
    /// One flower on, or back: the arrows, and a tap beside the flower.
    func next(_ way: Int) {
        guard doorTo == 1, flight == nil, !flowers.isEmpty else { return }
        let n = focus + way
        guard flowers.indices.contains(n) else { camSpeed += Double(way) * 160; return }      // nothing there: a small nudge
        aim(n)
    }
    private func aim(_ n: Int) {
        guard flowers.indices.contains(n) else { return }
        if n != focus { blowAway(); mei.greeted = -1; if visiting { feel(.bloom) } }
        focus = n
        tell()
    }
    /// The buttons hear of it after the frame: this runs while the screen is being drawn.
    private func tell() {
        let bud = flowers.indices.contains(focus) && flowers[focus].bud, up = flight != nil
        let now = (earlier: focus > 0, later: focus < flowers.count - 1)
        guard bud != atBud || up != flying || now != here else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.here != now { self.here = now }
            if self.atBud != bud { self.atBud = bud }
            if self.flying != up { self.flying = up }
        }
    }

    enum Touch: Equatable { case mei, flower(Int), thing(Int), sprout, nothing }
    func touch(_ p: CGPoint) -> Touch {
        let m = Self.size(back, depth, mei.depth), at = spot(mei.x, 650 - mei.y, mei.depth)
        if CGRect(x: at.x - 80 * m, y: at.y - 200 * m, width: 160 * m, height: 215 * m).contains(p) { return .mei }
        for n in came.indices where came[n] != nil && flowers.indices.contains(n) {
            guard let t = GardenThing(rawValue: n) else { continue }
            let at = thingSpot(n)
            if at.size < 1.6, t.box.applying(CGAffineTransform(scaleX: at.size, y: at.size)).offsetBy(dx: at.at.x, dy: at.at.y).contains(p) { return .thing(n) }
        }
        for n in flowers.count..<(flowers.count + Self.sprouts) {
            let s = Self.size(back, depth, Self.row(n)), q = spot(Double(n) * Self.gap, 650, Self.row(n))
            if s < 2, abs(p.x - q.x) < max(34, 44 * s), p.y > q.y - 80 * s, p.y < q.y + 24 { return .sprout }
        }
        for n in near().sorted(by: { flowers[$0].depth < flowers[$1].depth }) {
            let s = Self.size(back, depth, flowers[n].depth) * flowers[n].size, q = spot(flowers[n].x, 650, flowers[n].depth)
            if s < 2, abs(p.x - q.x) < max(34, 78 * s), p.y > q.y - 230 * s, p.y < q.y + 26 { return .flower(n) }
        }
        return .nothing
    }
    /// True when the bud of today was tapped: the screen opens the page to write.
    func tap(_ p: CGPoint) -> Bool {
        guard doorTo == 1, flight == nil, !flowers.isEmpty else { return false }
        switch touch(p) {
        case .mei:
            mei.patted = now; feel(.purr)
            for n in 0..<4 { bits.append(Bit(kind: .heart, x: mei.x + Double(n - 1) * 34 - 20, y: 470, depth: mei.depth, vx: Double(n - 1) * 14 - 6, vy: -95 - 18 * Double(n % 2), size: 15 + 5 * Double(n % 3), turn: 0, spin: 0, life: 1.1)) }
        case .flower(let n):
            if n != focus { aim(n) } else if flowers[n].bud { shake(n, 14); feel(.firm); return true } else { twirl(n) }
        case .thing(let n):
            guard now - touched[n] > 0.5 else { break }
            touched[n] = now; feel(.firm)
            let at = thing(n)
            if !still, n != GardenThing.balloon.rawValue { for k in 0..<5 { bits.append(Bit(kind: .spark, x: at.x, y: at.y - 40, depth: flowers[n].depth, vx: Double(k - 2) * 46, vy: -120, size: 3, turn: 0, spin: 0, life: 0.7)) } }
        case .sprout: sproutAt = now; feel(.bloom)
        case .nothing:
            if line != nil, abs(p.y - 210) < 80 { if flowers[focus].bud { return true }; twirl(focus) }       // the words themselves
            else if p.y > 300, p.x < 134 { next(-1) } else if p.y > 300, p.x > 268 { next(1) }
        }
        return false
    }
    private func twirl(_ n: Int) {
        guard now - flowers[n].turnedAt > 1.0 else { return }
        mei.booped = now
        flowers[n].turnedAt = now + (still ? 9e9 : 0.20)
        later(0.20) { w in w.feel(.firm); w.burst(n, 9); w.shake(n, -9) }
    }

    // MARK: "Show me a good one"

    /// Mei jumps on the wind and it carries you to a good thing from before.
    func surprise() {
        guard flight == nil, doorTo == 1 else { return }
        let all = flowers.indices.filter { !flowers[$0].bud && $0 != focus }
        // Far enough to fly, when there are enough of them.
        let far = all.filter { !recent.contains($0) && abs($0 - focus) > 3 }, fresh = far.isEmpty ? all.filter { !recent.contains($0) } : far
        guard let n = (fresh.isEmpty ? all : fresh).randomElement() else { return }
        fly(to: n)
    }
    func fly(to n: Int) {
        recent = Array(([n] + recent).prefix(max(1, min(6, flowers.count / 2))))
        feel(.firm)
        go(to: n, seconds: still ? 0.35 : 1.45 + 0.45 * min(1, abs(place(n) - cam) / 2400), carries: true)
        if !still { holding = n; flowers[n].openedAt = nil }
    }
    private func go(to n: Int, seconds: Double, carries: Bool) {
        blowAway()
        flight = Flight(from: cam, to: place(n), target: n, start: now, seconds: seconds, carries: carries, meiFrom: mei.x - cam)
        focus = n
        mei.greeted = -1; mei.hop = nil
        tell()
    }
    /// How far of a longer way is really flown; the rest is skipped where everything is a blur.
    private static let longest = 2600.0

    private func flyOn(_ dt: Double) {
        guard var f = flight else { return }
        let q = clamp((now - f.start) / f.seconds), way = f.to - f.from, dir = way < 0 ? -1.0 : 1, far = min(abs(way), Self.longest)
        // It winds up a little the wrong way, rushes, and comes in softly.
        let quick = f.seconds < 0.8, wind = quick ? 0 : 34 * sin(.pi * clamp(q / 0.22)) * (q < 0.22 ? 1 : 0)
        let k = quick ? QE.inOutCubic(q) : { let u = clamp((q - 0.12) / 0.88); return u < 0.42 ? 0.5 * pow(u / 0.42, 2.6) : 1 - 0.5 * pow(max(0, 1 - (u - 0.42) / 0.58), 2.9) }()
        let gone = k * far - wind
        let x = k > 0.5 ? f.to - dir * (far - gone) : f.from + dir * gone, step = dir * gone - f.ridden
        f.ridden += step; ridden += step
        camSpeed = step / max(dt, 1e-3)
        for n in bits.indices { bits[n].x += x - cam - step }        // over the short cut the petals come along
        cam = x
        depth += (flowers[f.target].depth - depth) * (1 - exp(-dt * 4.5))
        flight = f
        if f.carries, !still {
            let end = flowers[f.target].x + Self.beside - f.to
            mei.x = cam + mix(f.meiFrom, end, QE.inOutSine(q)) + (quick ? 0 : 24 * turn(1.4 * q) * bump(q, 0.1, 0.95))
            mei.depth = depth
            mei.y = quick ? 60 * sin(.pi * q) : 190 * pow(sin(.pi * clamp((q - 0.10) / 0.90)), 0.8)
            mei.way = camSpeed
        }
        if q >= 1 {
            flight = nil; camSpeed = 0; cam = f.to
            tell()
            if f.carries {
                mei.x = flowers[f.target].x + Self.beside; mei.y = 0; mei.depth = flowers[f.target].depth
                land(hard: quick ? 0.7 : 1.7)
            }
        }
    }

    // MARK: Every instant

    private var tasks: [(at: Double, run: (GardenWorld) -> Void)] = []
    private func later(_ s: Double, _ run: @escaping (GardenWorld) -> Void) { tasks.append((now + s, run)) }
    private var lastDate: Date?

    /// Goes on to this moment. Asking twice for the same one changes nothing.
    func step(to date: Date) {
        defer { lastDate = max(lastDate ?? date, date) }
        guard let lastDate, date > lastDate else { return }
        advance(min(0.05, date.timeIntervalSince(lastDate)))
    }
    func advance(_ dt: Double) {
        guard dt > 0, !flowers.isEmpty else { now += dt; return }
        now += dt
        let due = tasks.filter { $0.at <= now }
        tasks.removeAll { $0.at <= now }
        due.forEach { $0.run(self) }

        if door != doorTo {
            let d = now - doorAt
            door = doorTo == 1 ? mix(doorFrom, 1, still ? 1 : QE.outCubic(clamp(d / 0.62))) : mix(doorFrom, 0, still ? 1 : QE.inOutCubic(clamp(d / 0.46)))
            if d > 0.62 { door = doorTo }
        }
        // The camera. The long look goes back over the older flowers, so the field is full.
        let wide = widen.much * { let q = (now - widen.at) / widen.seconds; return q < 0 || q > 1 ? 0 : soft(q, 0, 0.26) * (1 - soft(q, 0.46, 1)) }()
        let look = flowers.isEmpty ? 0 : max(start, place(focus) - (flowers.count > 3 ? 210 * wide : 0))
        if flight != nil { flyOn(dt) } else {
            let was = cam
            if dragFrom != nil {
                cam += (pull - cam) * (1 - exp(-dt * 26))
                camSpeed += ((cam - was) / dt - camSpeed) * (1 - exp(-dt * 22))
                let n = flowers.indices.min { abs(place($0) - cam) < abs(place($1) - cam) } ?? 0
                if n != focus { aim(n) }
            } else if still { cam += (look - cam) * (1 - exp(-dt * 12)); camSpeed = 0 } else {
                let w = 6.8
                var left = dt
                while left > 0 {
                    let h = min(left, 1.0 / 240)
                    camSpeed += (w * w * (look - cam) - 2 * w * camSpeed) * h
                    cam += camSpeed * h
                    left -= h
                }
            }
            ridden += cam - was
            depth += (flowers[focus].depth - depth) * (1 - exp(-dt * 5))
        }
        // A fast garden is seen from further away.
        let rush = still || now - widen.at < widen.seconds ? 0 : 0.75 * clamp((abs(camSpeed) - 250) / 2600)
        back += (max(rush, wide) - back) * (1 - exp(-dt * (wide > 0 ? 14 : 5)))

        windAndBlooms(dt)
        walk(dt)
        speak()
        things(dt)
        for n in bits.indices {
            bits[n].age += dt
            let air = bits[n].kind == .petal ? 1.6 : bits[n].kind == .dust ? 5 : 1.2
            bits[n].vx += (camSpeed * (bits[n].kind == .petal ? 0.35 : 0) + 16 - bits[n].vx) * (1 - exp(-dt * air))
            if bits[n].kind == .petal { bits[n].vy += (34 + 26 * sin(now * 3 + bits[n].size) - bits[n].vy) * (1 - exp(-dt * 1.6)) }
            bits[n].x += bits[n].vx * dt; bits[n].y += bits[n].vy * dt; bits[n].turn += bits[n].spin * dt
        }
        bits.removeAll { $0.age > $0.life || ($0.kind == .petal && $0.y > 668) }
        if bits.count > 90 { bits.removeFirst(bits.count - 90) }
        // The words of the flowers around are printed once it is calm enough to read them.
        if Int(cam / 160) != wantedAt, abs(camSpeed) < 1400 {
            wantedAt = Int(cam / 160)
            heads?.want(near(1).sorted { abs(flowers[$0].x - cam) < abs(flowers[$1].x - cam) }.prefix(18).filter { !flowers[$0].bud }.map { (flowers[$0].text, $0) })
        }
        if let f = flight, now - f.start < dt * 1.5, !flowers[f.target].bud { heads?.want([(flowers[f.target].text, f.target)]) }
    }

    /// The flowers that can be seen, by their place in the row.
    func near(_ more: Double = 0) -> Range<Int> {
        guard !flowers.isEmpty else { return 0..<0 }
        let reach = 330 * (2.9 + back) / 1.6 + 300 * more
        let a = Int(((cam - reach) / Self.gap).rounded(.down)), b = Int(((cam + reach) / Self.gap).rounded(.up)) + 1
        let low = min(max(0, a), flowers.count), top = min(max(0, b), flowers.count)
        return low..<max(low, top)
    }

    private func windAndBlooms(_ dt: Double) {
        let wind = still ? 0 : clamp(camSpeed * 0.021, -36, 36)
        for n in near() {
            let f = flowers[n]
            // A slow breeze walks through the whole garden, then your own wind on top.
            let calm = still ? 0 : 2.4 * sin(now * 1.15 - f.x * 0.011 + 0.4 * f.phase) + 1.1 * sin(now * 2.3 + f.phase)
            let want = calm + wind * (0.85 + 0.3 * dice(n, 5)), w = 2 * Double.pi * (1.25 + 0.3 * dice(n, 6))
            var left = dt, bend = f.bend, speed = f.speed
            while left > 0 {
                let h = min(left, 1.0 / 120)
                speed += (w * w * (want - bend) - 0.34 * w * speed) * h
                bend = clamp(bend + speed * h, -52, 52)
                left -= h
            }
            flowers[n].bend = bend; flowers[n].speed = speed
            // It opens as you come by.
            if visiting, f.openedAt == nil, !f.bud, n != holding, now - widen.at > 0.6 || widen.much == 0 {
                let at = spot(f.x, 650, f.depth)
                if abs(at.x - 201) < 175 { open(n, after: 0.10 * dice(n, 7)) }
            }
            if let at = f.openedAt, at <= now, at > now - dt { opened(n) }
        }
    }
    private func open(_ n: Int, after: Double = 0) { flowers[n].openedAt = now + after }
    private func opened(_ n: Int) {
        guard visiting else { return }
        if now - lastBloom > 0.07 { lastBloom = now; feel(.bloom) }
        flowers[n].speed += dice(n, 8) < 0.5 ? 60 : -60
        burst(n, bits.count > 50 ? 1 : 3)
    }
    private func shake(_ n: Int, _ much: Double) { flowers[n].speed += much * 11 }
    private func burst(_ n: Int, _ count: Int) {
        guard !still else { return }
        let f = flowers[n], top = 650 - 190 * f.size
        for k in 0..<count {
            let a = Double.pi * (0.15 + 0.7 * (Double(k) + .random(in: 0...1)) / Double(count)), v = Double.random(in: 90...210)
            var b = petal(f.x + .random(in: -20...20), top, depth: f.depth, push: 0)
            b.vx = cos(a) * v; b.vy = -sin(a) * v
            bits.append(b)
            bits.append(Bit(kind: .spark, x: f.x, y: top + 20, depth: f.depth, vx: cos(a + 0.3) * v * 0.7, vy: -sin(a + 0.3) * v * 0.8, size: .random(in: 2...4.5), turn: 0, spin: 0, life: .random(in: 0.5...1.0)))
        }
    }
    private func petal(_ x: Double, _ y: Double, depth: Double, push: Double) -> Bit {
        Bit(kind: .petal, x: x, y: y, depth: depth, vx: push * .random(in: 0.4...1.2), vy: .random(in: -30...20), size: .random(in: 5...10), turn: .random(in: 0...6),
            spin: .random(in: -4...4), life: .random(in: 2.2...4.2))
    }

    // MARK: Mei's feet

    private func leap(to x: Double, d: Double, high: Double, seconds: Double) {
        mei.hop = (mei.x, x, mei.depth, d, now, seconds, high)
    }
    private func land(hard: Double) {
        mei.landed = now; mei.hard = hard; mei.way = 0
        if hard > 0.6, !still {
            for n in 0..<Int(4 * hard) { bits.append(Bit(kind: .dust, x: mei.x + (n % 2 == 0 ? -46 : 46), y: 646, depth: mei.depth, vx: (n % 2 == 0 ? -1 : 1) * .random(in: 60...170), vy: .random(in: -26 ... -4), size: .random(in: 8...17), turn: 0, spin: 0, life: 0.5)) }
        }
        if hard > 1 {
            if visiting { feel(.firm) }
            for n in near() { flowers[n].speed += (flowers[n].x > mei.x ? 1 : -1) * 190 / (1 + abs(flowers[n].x - mei.x) / 130) }
        }
    }
    private func walk(_ dt: Double) {
        guard flight == nil || flight?.carries == false else { return }
        let goal = flowers[focus].x + Self.beside, d = flowers[focus].depth
        if still { mei.x = goal; mei.depth = d; mei.y = 0; greet(); return }
        if let h = mei.hop {
            let q = clamp((now - h.at) / h.seconds)
            mei.x = mix(h.from, h.to, q); mei.depth = mix(h.d0, h.d1, q); mei.y = h.high * 4 * q * (1 - q)
            mei.way = (h.to - h.from) / h.seconds
            if q >= 1 { mei.hop = nil; mei.y = 0; land(hard: abs(goal - h.to) < 8 ? 1 : 0.4) }
        }
        guard mei.hop == nil else { return }
        let left = goal - mei.x, away = abs(left)
        if away < 6, abs(mei.depth - d) < 0.02 { greet(); return }
        mei.rested = now
        // A little squash on the ground between two hops.
        guard now - mei.landed > 0.045 else { return }
        // Too far behind to be seen: she comes in from the edge.
        let edge = 330 * (0.25 + mei.depth + back) / 1.0
        if away > 900, abs(mei.x - cam) > edge { mei.x = goal - (left < 0 ? -1 : 1) * min(away, 560) }
        let l = min(abs(goal - mei.x), 95 + 0.42 * abs(goal - mei.x)), k = l / max(abs(goal - mei.x), 1)
        leap(to: mei.x + (goal - mei.x) * k, d: mix(mei.depth, d, k), high: 22 + min(70, l * 0.17), seconds: 0.25 + min(0.13, l * 0.0004))
    }
    /// Beside a flower she has not said hello to yet: she boops it.
    private func greet() {
        guard visiting, mei.greeted != focus, abs(cam - place(focus)) < 60 else { return }
        mei.greeted = focus; mei.rested = now
        let n = focus
        mei.booped = now + 0.12
        later(0.34) { w in
            guard w.focus == n, w.flowers.indices.contains(n) else { return }
            w.feel(.firm)
            w.shake(n, -8)
            if w.holding == n || w.flowers[n].openedAt == nil, !w.flowers[n].bud {
                w.holding = nil
                w.flowers[n].openedAt = w.now + 0.01
                w.burst(n, 12)
                w.later(0.16) { $0.feel(.purr) }
            }
        }
    }

    // MARK: The words in the sky

    static let sky = 330.0
    /// Big enough to read from the sofa, three lines at most.
    static func lay(_ text: String) -> [FlowerWord] {
        let words = FlowerWords.words(text)
        for size in stride(from: 46.0, through: 22, by: -2) {
            let space = FlowerWords.width(" ", size)
            func wrap(_ most: Double) -> [[(String, Double)]] {
                var lines: [[(String, Double)]] = [[]], w = 0.0
                for word in words {
                    let ww = FlowerWords.width(word, size)
                    if !lines[lines.count - 1].isEmpty, w + space + ww > most { lines.append([]); w = 0 }
                    w += (lines[lines.count - 1].isEmpty ? 0 : space) + ww
                    lines[lines.count - 1].append((word, ww))
                }
                return lines
            }
            var lines = wrap(sky)
            // Lines of about the same length: never one word alone under a long line.
            for most in stride(from: sky - 8, through: 60, by: -8) {
                let even = wrap(most)
                guard even.count == lines.count, even.allSatisfy({ $0.reduce(0) { $0 + $1.1 } + space * Double(max(0, $0.count - 1)) <= most }) else { break }
                lines = even
            }
            let widest = lines.map { $0.reduce(0) { $0 + $1.1 } + space * Double(max(0, $0.count - 1)) }.max() ?? 0
            if (widest > sky || lines.count > (size > 38 ? 2 : 3)), size > 22 { continue }
            var out: [FlowerWord] = []
            for (n, l) in lines.enumerated() {
                var x = -(l.reduce(0) { $0 + $1.1 } + space * Double(max(0, l.count - 1))) / 2
                for (word, ww) in l { out.append(FlowerWord(text: word, x: x, y: (Double(n) - Double(lines.count - 1) / 2) * size * 0.98, size: size)); x += ww + space }
            }
            return out
        }
        return []
    }
    private func speak() {
        guard visiting, doorTo == 1, line == nil, flight == nil, dragFrom == nil, abs(camSpeed) < 130, abs(cam - place(focus)) < 26, now - widen.at > widen.seconds * 0.72 else { return }
        let f = flowers[focus]
        guard f.bud || (f.openedAt.map { $0 + 0.16 < now } ?? false) else { return }
        let from = spot(f.x, 650 - 175 * f.size, f.depth)
        line = Line(words: Self.lay(f.bud ? "One good thing today?" : f.text), day: f.date.map(GoodThingView.day), from: from, at: now)
    }
    private func blowAway() {
        guard var l = line else { return }
        l.goneAt = now; l.blown = camSpeed == 0 ? 0 : camSpeed
        gone = l; line = nil
    }

    // MARK: Where things are on the stage

    /// How big something at `d` is while the camera looks at `focus` from `back` further away.
    static func size(_ back: Double, _ focus: Double, _ d: Double) -> Double {
        let q = 1 / close + d - focus + back
        return q > 0.05 ? 1 / q : 20
    }
    func spot(_ x: Double, _ y: Double, _ d: Double) -> CGPoint {
        let s = Self.size(back, depth, d)
        return P(201 + (x - cam) * s, 290 + (y - Self.high) * s)
    }

    /// The balloon hangs far away over the hills and drifts along with you; the rest stand in their row.
    func thingSpot(_ n: Int) -> (at: CGPoint, size: Double) {
        let q = thing(n), d = flowers[n].depth
        guard n == GardenThing.balloon.rawValue else { return (spot(q.x, q.y, d), Self.size(back, depth, d)) }
        return (P(201 + clamp((q.x - cam) * 0.24, -148, 134), 372 - 40 * back), 0.72)
    }

    // MARK: Mei's pose

    func pose() -> GardenShow.Pose {
        var m = GardenShow.Pose()
        m.x = mei.x; m.y = 650 - mei.y; m.shadowY = 650; m.shadow = 1 - 0.55 * clamp(mei.y / 120)
        let lean = clamp(mei.way / 90, -13, 13)
        if flight != nil, mei.y > 0.5 {
            let q = clamp((now - (flight?.start ?? now)) / (flight?.seconds ?? 1))
            m.arm = "Up"; m.armRot = 10 * turn(now * 2.6)
            m.rot = -lean * 1.2 + 5 * turn(now * 1.3)
            m.sy = 1.05; m.sx = 0.975
            m.eyes = q < 0.2 ? "Wide" : q < 0.72 ? "Sparkle" : "Happy"; m.mouth = "Open"; m.blush = 0.8
            m.earL = -10 - 5 * turn(now * 5); m.earR = 10 + 5 * turn(now * 5 + 0.2)
            m.tail = 14 * turn(now * 2.2)
            return m
        }
        if let h = mei.hop {
            let q = clamp((now - h.at) / h.seconds), s = 4 * q * (1 - q), up = 1 - 2 * q
            m.sy = 1 + 0.07 * s; m.sx = 1 - 0.035 * s
            m.rot = -lean * s
            m.earL = -9 * up; m.earR = 9 * up
            m.tail = clamp(mei.way * 0.02, -14, 14)
            m.eyes = h.high > 50 ? "Sparkle" : "Open"; m.mouth = h.high > 50 ? "Open" : "Small"
        }
        let d = now - mei.landed, w = wobble(d, 2.8, 7, mei.hard)
        m.sy *= 1 - 0.12 * w; m.sx *= 1 + 0.07 * w
        if mei.hop == nil {
            m.armRot = 6 * w; m.earL += 7 * w; m.earR -= 7 * w; m.tail += 6 * w
            idle(&m)
        }
        let b = now - mei.booped
        if b >= 0, b < 0.62 {
            m.rot = keys(b, [(0, m.rot), (0.14, -6), (0.22, 5), (0.30, 4), (0.55, 0)])
            m.x += keys(b, [(0, 0), (0.14, 5), (0.22, -8), (0.30, -8), (0.58, 0)])
            m.arm = "Out"
            m.armRot = keys(b, [(0, GardenShow.outFromRest), (0.14, GardenShow.outFromUp + 30), (0.22, -36), (0.30, -34), (0.58, GardenShow.outFromRest)])
            m.eyes = b < 0.22 ? "Squint" : b < 0.40 ? "Wide" : "Happy"; m.mouth = b < 0.22 ? "W" : b < 0.40 ? "O" : "W"
            m.blush = 0.6
        } else if b >= 0.62, b < 1.7, mei.hop == nil {
            m.eyes = b < 1.15 ? "Sparkle" : "Happy"; m.mouth = b < 1.15 ? "Open" : "W"; m.blush = 1 - 0.5 * QE.seg(b, 1.2, 1.7)
        }
        let p = now - mei.patted
        if p < 1.4 {
            m.eyes = "Happy"; m.mouth = "W"; m.blush = 1
            m.rot += 4 * turn(p * 1.6) * bump(p, 0, 1.4)
            m.sy *= 1 - 0.07 * wobble(p, 2.6, 5)
        }
        let breath = 0.010 * turn(now / 3) * (still ? 0 : 1)
        m.sy *= 1 + breath; m.sx *= 1 - breath / 2
        return m
    }

    /// Never quite still: she looks at the flower, smells it, looks at you, flicks an ear.
    private func idle(_ m: inout GardenShow.Pose) {
        guard !still else { return }
        let all = now - mei.rested - 1.6
        m.tail += 4 * turn(now / 2.4)
        m.blush = max(m.blush, 0.45)
        guard all > 0 else { return }
        let u = all.truncatingRemainder(dividingBy: 9.5)
        switch u {
        case 0.6..<1.7: m.eyes = "LookL"
        case 1.7..<2.7: m.eyes = "Closed"
        case 2.7..<3.7: m.eyes = "Happy"; m.mouth = "W"
        case 4.6..<4.72, 4.86..<4.98, 8.4..<8.52: m.eyes = "Closed"
        case 5.8..<7.0: m.eyes = "Half"; m.mouth = "W"
        default: break
        }
        m.rot += 7 * (soft(u, 1.2, 1.8) - soft(u, 2.6, 3.0)) + 3 * turn((u - 2.7) / 0.9) * bump(u, 2.7, 3.7)
        m.x -= 5 * (soft(u, 1.2, 1.8) - soft(u, 2.6, 3.0))
        m.sy *= 1 + 0.03 * bump(u, 1.8, 2.5)
        m.earR += 15 * turn((u - 7.4) / 0.17) * bump(u, 7.4, 7.74)
        m.blush = max(m.blush, bump(u, 2.4, 4.2))
    }

    /// For the tests, the films and Test animations: a garden as big as asked.
    static func sample(_ count: Int, waiting: Bool = false) -> [GoodThing] {
        let lines = ["Tea with a friend", "The sun came out after lunch", "Finished the laundry", "A long hot shower", "My sister called", "Ate a real breakfast",
                     "Walked home the slow way", "The cat next door said hi", "Slept eight hours", "Found my keys at once", "Made soup", "Laughed so hard I cried",
                     "Fresh sheets", "Paid that bill at last", "A song I had forgotten", "Warm bread"]
        return (0..<count).map { n in
            GoodThing(text: lines[n % lines.count], date: Calendar.current.date(byAdding: .day, value: n - count + (waiting ? 0 : 1), to: Date()) ?? Date())
        }
    }
}

// MARK: - Drawing it

/// One instant of the garden. `card` is the card's place in this view, `door` in the world says how far
/// it has grown into the whole of it.
struct GardenScene {
    let world: GardenWorld
    let size: CGSize
    let card: CGRect
    /// The corners of the card.
    static let round = 30.0

    private struct View { var scale: Double, x: Double, y: Double, clip: CGRect, round: Double, seen: CGRect }
    /// The card looks at the flowers' heads from a little further away.
    private var view: View {
        let k = world.door, full = GardenStage(size)
        let cs = max(0.56, card.width / 402 * 0.60), look = P(158, 588)
        let middle = P(card.midX, card.midY + 42)        // below the card's words
        let s = exp(mix(log(cs), log(full.scale), k))
        // Shorter phones: a little higher, so what lies at Mei's feet stays clear of the line over the buttons.
        let lift = clamp((874 - size.height) * 0.16, 0, 26)
        let to = P(full.x + look.x * full.scale, full.y + look.y * full.scale - lift)
        let at = P(mix(middle.x, to.x, k), mix(middle.y, to.y, k)), x = at.x - look.x * s, y = at.y - look.y * s
        let whole = CGRect(origin: .zero, size: size)
        let clip = CGRect(x: mix(card.minX, whole.minX, k), y: mix(card.minY, whole.minY, k), width: mix(card.width, whole.width, k), height: mix(card.height, whole.height, k))
        return View(scale: s, x: x, y: y, clip: clip, round: k >= 1 ? 0 : mix(Self.round, 48, k),
                    seen: CGRect(x: (clip.minX - x) / s, y: (clip.minY - y) / s, width: clip.width / s, height: clip.height / s))
    }
    /// Where a finger is, on the stage.
    func stage(_ p: CGPoint) -> CGPoint { let v = view; return P((p.x - v.x) / v.scale, (p.y - v.y) / v.scale) }

    // MARK: The light of the hour

    private struct Light { var top: RGB, middle: RGB, low: RGB, dark: Double, tint: RGB, much: Double, glow: RGB, shine: Double }
    private var light: Light {
        switch world.part {
        // Our periwinkle above, where the white words are, and blush where the sky meets the hills.
        case .morning: return Light(top: rgb(0x6381F2), middle: rgb(0x8E9FF8), low: rgb(0xFFD6D8), dark: 0.08, tint: rgb(0xFFDCD6), much: 0.12, glow: rgb(0xFFF3E2), shine: 0.62)
        case .day: return Light(top: rgb(0x5C7BF0), middle: rgb(0x8398F7), low: rgb(0xF6CBE2), dark: 0, tint: rgb(0x9DB3FA), much: 0.05, glow: rgb(0xFFF4F2), shine: 0.50)
        case .sunset: return Light(top: rgb(0x6A72E6), middle: rgb(0xA08AEE), low: rgb(0xFFC2B4), dark: 0.36, tint: rgb(0xB98AE0), much: 0.24, glow: rgb(0xFFE3D2), shine: 0.76)
        case .night: return Light(top: rgb(0x3A4DB6), middle: rgb(0x5460CE), low: rgb(0x9A8AE4), dark: 1, tint: rgb(0x3648AC), much: 0.50, glow: rgb(0xE6E2FF), shine: 0.34)
        }
    }

    func draw(_ g0: GraphicsContext) {
        guard !world.flowers.isEmpty else { return }
        let v = view, l = light
        var g = g0
        if v.round > 0 { g.clip(to: Path(roundedRect: v.clip, cornerRadius: v.round, style: .continuous)) }
        g.translateBy(x: v.x, y: v.y)
        g.scaleBy(x: v.scale, y: v.scale)
        sky(g, v.seen, l)
        clouds(g, v.seen, l)
        for d in [11, 7, 4.2] { hill(g, v.seen, l, d) }
        if world.door > 0.5 { thing(g, l, GardenThing.balloon.rawValue) }
        let near = world.near(), m = world.pose(), mei = world.mei.depth
        var stood = false
        for d in [2.6, 1.9, 1.45, 1.22, 1.0] {
            // Mei stands on her row, in front of its flowers' stems; while she changes rows, in front of the one behind.
            if !stood, mei > d + 0.11 { cat(g, m, l); stood = true }
            low(g, l, behind: d)
            hill(g, v.seen, l, d)
            things(g, l, d)
            for n in near where world.flowers[n].depth == d { flower(g, v.seen, l, n) }
            bits(g, d)
        }
        if !stood { cat(g, m, l) }
        low(g, l, behind: 0)
        for d in [0.62, 0.34, 0.08] { hill(g, v.seen, l, d) }
        air(g, v.seen, l)
        g.fill(Path(v.seen), with: .radialGradient(Gradient(stops: [.init(color: Color(rgb(0x1E2147), 0), location: 0.6), .init(color: Color(rgb(0x1E2147), 0.05 + 0.19 * l.dark), location: 1)]),
                                                   center: P(201, 470), startRadius: 0, endRadius: 620))
        if world.door < 1 {
            // The card's own title is white: a little of the high sky behind it.
            let top = v.seen.minY, down = 96 / v.scale
            g.fill(Path(CGRect(x: v.seen.minX, y: top, width: v.seen.width, height: down)),
                   with: .linearGradient(Gradient(stops: [.init(color: Color(l.top, 0.92 * (1 - world.door)), location: 0), .init(color: Color(l.top, 0.7 * (1 - world.door)), location: 0.5), .init(color: Color(l.top, 0), location: 1)]),
                                         startPoint: P(0, top), endPoint: P(0, top + down)))
        }
        if let w = world.gone { words(g, w) }
        if let w = world.line { words(g, w) }
    }

    // MARK: What the good things brought

    /// The ones beside a flower, and the places for the flowers to come.
    private func things(_ g: GraphicsContext, _ l: Light, _ d: Double) {
        for n in world.came.indices where n < world.flowers.count && world.flowers[n].depth == d && GardenThing(rawValue: n)?.low == false && n != GardenThing.balloon.rawValue { thing(g, l, n) }
        for n in world.flowers.count..<(world.flowers.count + GardenWorld.sprouts) where GardenWorld.row(n) == d {
            let s = GardenWorld.size(world.back, world.depth, d), at = world.spot(Double(n) * GardenWorld.gap, 650, d)
            guard s < 2.4, abs(at.x - 201) < 320 else { continue }
            var c = g
            c.translateBy(x: at.x, y: at.y); c.scaleBy(x: s, y: s)
            GardenThing.sprout(c, now: world.now, phase: Double(n), touched: world.now - world.sproutAt, dark: l.dark, still: world.still)
        }
    }
    /// The ones in front of Mei: drawn once she stands, before the next row.
    private func low(_ g: GraphicsContext, _ l: Light, behind next: Double) {
        let rows = [2.6, 1.9, 1.45, 1.22, 1.0, 0], k = rows.firstIndex(of: next) ?? 0
        guard k > 0 else { return }
        for n in world.came.indices where n < world.flowers.count && world.flowers[n].depth == rows[k - 1] && GardenThing(rawValue: n)?.low == true { thing(g, l, n) }
    }
    private func thing(_ g: GraphicsContext, _ l: Light, _ n: Int) {
        guard n < world.flowers.count, let came = world.came[n], let t = GardenThing(rawValue: n) else { return }
        let q = world.thingSpot(n)
        guard q.size < 2.4, abs(q.at.x - 201) < 320 + 90 * q.size else { return }
        var c = g
        c.translateBy(x: q.at.x, y: q.at.y); c.scaleBy(x: q.size, y: q.size)
        t.draw(c, now: world.now, age: world.now - came, touched: world.now - world.touched[n], dark: l.dark, still: world.still)
    }

    // MARK: Sky

    private func sky(_ g: GraphicsContext, _ seen: CGRect, _ l: Light) {
        g.fill(Path(seen), with: .linearGradient(Gradient(stops: [.init(color: Color(l.top), location: 0), .init(color: Color(l.middle), location: 0.6), .init(color: Color(l.low), location: 1)]),
                                                 startPoint: P(0, min(0, seen.minY)), endPoint: P(0, 392)))
        let t = world.now, slide = -world.ridden * 0.012
        if world.part == .night {
            for n in 0..<46 {
                let x = seen.minX + (dice(n, 11) * (seen.width + 40) + slide * 0.5).truncatingRemainder(dividingBy: seen.width + 40), y = -60 + 390 * dice(n, 12)
                let a = 0.35 + 0.5 * dice(n, 13) * (0.6 + 0.4 * sin(t * (0.8 + dice(n, 14)) + Double(n))), r = 0.8 + 1.5 * dice(n, 15)
                g.fill(Path(ellipseIn: CGRect(x: (x < seen.minX ? x + seen.width + 40 : x) - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(a)))
            }
            // Now and then a falling star.
            let u = t.truncatingRemainder(dividingBy: 13) - 5
            if u > 0, u < 0.7, !world.still {
                let k = u / 0.7, from = P(330 - 210 * k, 120 + 90 * k)
                var tail = Path(); tail.move(to: from); tail.addLine(to: P(from.x + 60 * sin(.pi * k), from.y - 26 * sin(.pi * k)))
                g.stroke(tail, with: .linearGradient(Gradient(colors: [.white.opacity(0.9), .white.opacity(0)]), startPoint: from, endPoint: P(from.x + 60, from.y - 26)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
        }
        // The light behind the furthest hill, and the sun or the moon in it. The card has no room for them.
        var g = g
        g.opacity *= clamp(world.door * 1.6)
        guard world.door > 0.01 else { return }
        GardenArt.glow(g, P(201, 352), 360, [(Color(l.glow, l.shine), 0), (Color(l.glow, 0.35 * l.shine), 0.5), (Color(l.glow, 0), 1)], flat: 0.42)
        let at = P(318 + slide * 0.4 - (slide * 0.4 / 640).rounded() * 640, world.part == .sunset ? 330 : 312), r = world.part == .sunset ? 40.0 : 24
        GardenArt.glow(g, at, r * 3.4, [(Color(l.glow, 0.55), 0), (Color(l.glow, 0.16), 0.45), (Color(l.glow, 0), 1)])
        let disc = Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r))
        g.fill(disc, with: .linearGradient(Gradient(colors: [Color(blend(l.glow, rgb(0xFFFFFF), 0.6)), Color(l.glow)]), startPoint: P(at.x, at.y - r), endPoint: P(at.x, at.y + r)))
        if world.part == .night {
            for (x, y, q) in [(-8.0, -6.0, 5.0), (7, 4, 3.4), (-3, 10, 2.6)] { g.fill(Path(ellipseIn: CGRect(x: at.x + x - q, y: at.y + y - q, width: 2 * q, height: 2 * q)), with: .color(Color(rgb(0xB9C7F8), 0.55))) }
        }
    }

    private func clouds(_ g: GraphicsContext, _ seen: CGRect, _ l: Light) {
        for (n, y, w, d) in [(0, 84.0, 150.0, 0.016), (1, 150, 105, 0.024), (2, 226, 170, 0.034), (3, 262, 120, 0.045), (4, 40, 120, 0.012)] {
            let wrap = seen.width + 420, drift = world.still ? 0 : world.now * (2.2 + Double(n))
            var x = (Double(n) * 197 + drift - world.ridden * d).truncatingRemainder(dividingBy: wrap)
            if x < 0 { x += wrap }
            var c = g
            c.opacity *= (0.34 + 0.10 * Double(n % 2)) * (1 - 0.35 * l.dark)
            c.translateBy(x: seen.minX - 210 + x, y: y)
            c.scaleBy(x: w / 300, y: w / 300)
            c.fill(GardenArt.cloud, with: .linearGradient(Gradient(colors: [Color(blend(l.low, rgb(0xFFFFFF), 0.45)), Color(l.middle, 0.2)]), startPoint: P(0, -105), endPoint: .zero))
            c.stroke(GardenArt.cloud, with: .color(.white.opacity(0.5)), lineWidth: 300 / w)
        }
    }

    // MARK: Hills

    private static let hills: [Double: (high: Double, long: Double, ph: Double, colour: RGB)] = [
        // The journey map's colours: lilac far away, then blue air, then a mint meadow around Mei.
        11: (900, 760, 0.3, rgb(0xC0B0F6)), 7: (430, 520, 1.7, rgb(0xABADF5)), 4.2: (210, 330, 2.9, rgb(0x98BDF0)), 2.6: (120, 240, 0.9, rgb(0x93D0DE)),
        1.9: (74, 200, 4.1, rgb(0x92D8CB)), 1.45: (46, 176, 2.0, rgb(0x8BD6BE)), 1.22: (42, 170, 3.6, rgb(0x81CFB4)), 1.0: (38, 160, 5.2, rgb(0x78C9AB)),
        0.62: (30, 150, 2.4, rgb(0x6CBFA0)), 0.34: (30, 170, 0.6, rgb(0x60B395)), 0.08: (30, 160, 4.4, rgb(0x56A98C)),
    ]
    private func hill(_ g: GraphicsContext, _ seen: CGRect, _ l: Light, _ d: Double) {
        guard let q = Self.hills[d] else { return }
        let s = GardenWorld.size(world.back, world.depth, d)
        guard s < 3.2 else { return }
        let count = d < 3 ? 96 : 44, left = seen.minX - 20, wide = seen.width + 40
        var edge = Path(), top = 1e9
        for n in 0...count {
            let sx = left + wide * Double(n) / Double(count), x = world.ridden + (sx - 201) / s
            // Round tops and soft valleys: two rows of hills, the higher one shows.
            let one = 0.5 + 0.5 * sin(x / q.long + q.ph), two = 0.5 + 0.5 * sin(x / (q.long * 0.62) + 2.3 * q.ph)
            var y = 650 - q.high * (0.30 + 0.70 * pow(max(one, 0.82 * two), 1.35))
            if d < 3 {
                var k = (x / 9 + q.ph * 7).truncatingRemainder(dividingBy: 31); if k < 0 { k += 31 }
                if k < 3 { y -= 6 * sin(.pi * k / 3) }
            }
            let sy = 290 + (y - GardenWorld.high) * s
            top = min(top, sy)
            if n == 0 { edge.move(to: P(sx, sy)) } else { edge.addLine(to: P(sx, sy)) }
        }
        guard top < seen.maxY else { return }
        var body = edge
        body.addLine(to: P(left + wide, seen.maxY + 12)); body.addLine(to: P(left, seen.maxY + 12)); body.closeSubpath()
        let near = min(s, 1.2)
        for w in [11.0, 5] { g.stroke(edge, with: .color(Color(rgb(0x1E2147), 0.05)), style: StrokeStyle(lineWidth: w * near + 2, lineJoin: .round)) }
        let c = blend(q.colour, l.tint, l.much)
        g.fill(body, with: .linearGradient(Gradient(stops: [.init(color: Color(blend(c, rgb(0xFFF8E8), 0.34 - 0.24 * l.dark)), location: 0), .init(color: Color(c), location: 0.4),
                                                            .init(color: Color(blend(c, rgb(0x4470C8), 0.16 + 0.12 * l.dark)), location: 1)]), startPoint: P(0, top), endPoint: P(0, top + 150 * s + 30)))
        if d < 2.5 {
            var grain = g
            grain.blendMode = .multiply; grain.opacity *= 0.32
            grain.fill(body, with: .tiledImage(Image("FlowerGrain"), origin: P((-world.ridden * s).truncatingRemainder(dividingBy: 512), 0), scale: 0.35))
        }
        g.stroke(edge, with: .color(Color(blend(c, rgb(0xFFFFFF), 0.62), 0.75 - 0.35 * l.dark)), lineWidth: max(0.8, 1.8 * min(s, 1)))
        trees(g, seen, l, d, s, q)
        blossoms(g, seen, l, d, s, q)
        // Grass on it.
        guard d < 2 else { return }
        let step = 118.0, from = Int(((world.ridden + (left - 201) / s) / step).rounded(.down)), to = Int(((world.ridden + (left + wide - 201) / s) / step).rounded(.up))
        for n in from...max(from, to) where dice(n, d * 3) < 0.62 {
            let x = (Double(n) + 0.8 * dice(n, d)) * step, y = 650 + 26 * dice(n, d + 2) * (d > 1 ? 0.5 : 1) - (d < 1 ? 6 : 0), k = 0.6 + 0.5 * dice(n, d + 4)
            var c = g
            c.translateBy(x: 201 + (x - world.ridden) * s, y: 290 + (y - GardenWorld.high) * s)
            c.scaleBy(x: s * k * (dice(n, 9) < 0.5 ? -1 : 1), y: s * k)
            c.addFilter(.colorMultiply(Color(blend(rgb(0xFFFFFF), c0(l), 0.3))))
            c.draw(Image("FlowerTufts"), in: CGRect(x: -36, y: -28, width: 80, height: 30))
        }
    }
    /// Tiny flowers in the grass. The more good things are kept, the more of them.
    private func blossoms(_ g: GraphicsContext, _ seen: CGRect, _ l: Light, _ d: Double, _ s: Double, _ q: (high: Double, long: Double, ph: Double, colour: RGB)) {
        guard d < 5 else { return }
        let step = d > 2 ? 58.0 : 44, much = 0.16 + 0.62 * clamp(Double(world.flowers.count) / 45)
        let from = Int(((world.ridden + (seen.minX - 215) / s) / step).rounded(.down)), to = Int(((world.ridden + (seen.maxX - 187) / s) / step).rounded(.up))
        for n in from...max(from, to) where dice(n, d * 7) < much {
            let x = (Double(n) + dice(n, d + 5)) * step
            let one = 0.5 + 0.5 * sin(x / q.long + q.ph), two = 0.5 + 0.5 * sin(x / (q.long * 0.62) + 2.3 * q.ph)
            let y = 650 - q.high * (0.30 + 0.70 * pow(max(one, 0.82 * two), 1.35)) + 14 + 74 * dice(n, d + 6)
            let r = (d > 2 ? 5.5 : 4.2) * (0.7 + 0.6 * dice(n, d + 8)) * s, at = P(201 + (x - world.ridden) * s, 290 + (y - GardenWorld.high) * s)
            guard at.y < seen.maxY, r > 0.5 else { continue }
            let sway = world.still ? 0 : 0.35 * sin(world.now * 1.4 - x * 0.01) + clamp(world.camSpeed * 0.0006, -0.7, 0.7)
            let warm = dice(n, d + 9) < 0.35, a = 0.62 + 0.3 * dice(n, d + 10)
            var stalk = Path(); stalk.move(to: P(at.x, at.y + 2.6 * r)); stalk.addQuadCurve(to: P(at.x + sway * r, at.y), control: P(at.x, at.y + r))
            g.stroke(stalk, with: .color(Color(blend(rgb(0x3F9D82), rgb(0x3F55C4), l.dark), 0.7)), lineWidth: 0.34 * r)
            if l.dark > 0.3, warm { g.fill(Path(ellipseIn: CGRect(x: at.x + (sway - 2) * r, y: at.y - 2 * r, width: 4 * r, height: 4 * r)), with: .color(Color(rgb(0xFFF1DC), 0.14 * l.dark))) }
            var petals = Path()
            for k in 0..<5 {
                let t = 2 * Double.pi * (Double(k) / 5 + dice(n, 3)), c = P(at.x + sway * r + 0.62 * r * cos(t), at.y + 0.56 * r * sin(t))
                petals.addEllipse(in: CGRect(x: c.x - 0.5 * r, y: c.y - 0.46 * r, width: r, height: 0.92 * r))
            }
            g.fill(petals, with: .color(Color(blend(Self.dots[Int(dice(n, d + 11) * 3.999)], l.tint, 0.45 * l.dark), a + 0.08)))
            g.fill(Path(ellipseIn: CGRect(x: at.x + sway * r - 0.3 * r, y: at.y - 0.28 * r, width: 0.6 * r, height: 0.56 * r)), with: .color(Color(rgb(0xFFC46B), a)))
        }
    }
    private static let dots = [rgb(0xFFFFFF), rgb(0xFFC4D8), rgb(0xFFF1D6), rgb(0xD9CCFF)]

    /// Round trees and bushes, the ones that stand along Mei's journey.
    private func trees(_ g: GraphicsContext, _ seen: CGRect, _ l: Light, _ d: Double, _ s: Double, _ q: (high: Double, long: Double, ph: Double, colour: RGB)) {
        guard d > 1.5, d < 8 else { return }
        let step = 78 + 44 * d
        let from = Int(((world.ridden + (seen.minX - 261) / s) / step).rounded(.down)), to = Int(((world.ridden + (seen.maxX - 141) / s) / step).rounded(.up))
        for n in from...max(from, to) where dice(n, d * 5) < 0.58 {
            let x = (Double(n) + 0.7 * dice(n, d + 13)) * step
            let one = 0.5 + 0.5 * sin(x / q.long + q.ph), two = 0.5 + 0.5 * sin(x / (q.long * 0.62) + 2.3 * q.ph)
            let y = 650 - q.high * (0.30 + 0.70 * pow(max(one, 0.82 * two), 1.35)) + 10 + 5 * d * dice(n, d + 14)
            let bush = dice(n, d + 15) < 0.4, r = (13 + 6.5 * d) * (0.75 + 0.5 * dice(n, d + 16)) * s, at = P(201 + (x - world.ridden) * s, 290 + (y - GardenWorld.high) * s)
            guard r > 1.5, at.y - 4 * r < seen.maxY else { continue }
            let far = clamp((d - 1.9) / 6), pick = bush ? rgb(0x7FCFB2) : [rgb(0xF6B3CF), rgb(0x8AD6B8), rgb(0xC5B2F7), rgb(0xFFCDB8)][Int(dice(n, d + 17) * 3.999)]
            let c = blend(blend(pick, q.colour, 0.42 * far), l.tint, 0.5 * l.much + 0.25 * l.dark), low = blend(c, rgb(0x5C6FD0), 0.22), sway = world.still ? 0 : 0.05 * sin(world.now * 0.9 + x * 0.02) + clamp(world.camSpeed * 0.0001, -0.12, 0.12)
            GardenArt.glow(g, at, 1.5 * r, [(Color(rgb(0x2F5FA0), 0.22), 0), (Color(rgb(0x2F5FA0), 0), 1)], flat: 0.2)
            var crown = Path()
            if bush {
                for (a, b, k) in [(-0.85, -0.40, 0.55), (0.0, -0.72, 0.78), (0.85, -0.42, 0.58)] { crown.addEllipse(in: CGRect(x: at.x + (a - k) * r, y: at.y + (b - k) * r, width: 2 * k * r, height: 2 * k * r)) }
            } else {
                var trunk = Path(); trunk.move(to: at); trunk.addLine(to: P(at.x + sway * r, at.y - 1.5 * r))
                g.stroke(trunk, with: .color(Color(blend(rgb(0xA58FD8), l.tint, 0.4 * l.dark))), style: StrokeStyle(lineWidth: max(1, 0.24 * r), lineCap: .round))
                crown.addEllipse(in: CGRect(x: at.x + (2 * sway - 0.95) * r, y: at.y - 3.1 * r, width: 1.9 * r, height: 2.1 * r))
            }
            let high = at.y - (bush ? 1.5 : 3.1) * r
            g.fill(crown, with: .linearGradient(Gradient(colors: [Color(blend(c, rgb(0xFFFFFF), 0.30 - 0.2 * l.dark)), Color(c), Color(low)]), startPoint: P(at.x - 0.4 * r, high), endPoint: P(at.x + 0.3 * r, bush ? at.y : at.y - r)))
        }
    }
    private func c0(_ l: Light) -> RGB { blend(rgb(0xF4FFF8), rgb(0x8EA2F2), l.dark) }

    // MARK: Flowers

    private func flower(_ g: GraphicsContext, _ seen: CGRect, _ l: Light, _ n: Int) {
        let f = world.flowers[n], s = GardenWorld.size(world.back, world.depth, f.depth), k = s * f.size, at = world.spot(f.x, 650, f.depth)
        guard s < 2.4, at.x > seen.minX - 170 * k, at.x < seen.maxX + 170 * k, at.y - 260 * k < seen.maxY else { return }
        let d = f.openedAt.map { world.now - $0 } ?? -1, open = clamp(d / 0.42), mine = n == world.focus && world.visiting
        let round = world.now - f.turnedAt, turning = round >= 0 && round < 1.15
        var p = GardenShow.Plant()
        p.grow = 1; p.calyx = 1; p.leafL = 1; p.leafR = 1
        p.bend = f.bend
        p.extra = 0.12 * f.bend + 1.6 * sin(world.now * 1.9 + f.phase) * (world.still ? 0 : 1)
        p.stretch = 8 * bump(d, 0, 0.34) + (turning ? 7 * bump(round, 0, 0.5) : 0)
        p.flapL = clamp(f.speed * 0.10, -26, 26); p.flapR = -clamp(f.speed * 0.10, -26, 26)
        if f.bud, !world.still {
            // Today's: it cannot wait.
            let u = world.now.truncatingRemainder(dividingBy: 3.2)
            p.extra += 3 * turn(u * 7) * bump(u, 1.9, 2.6)
            p.stretch += 4 * bump(u, 1.8, 2.7)
        }
        let top = p.top(.zero), shine = f.bud ? 0.45 + 0.25 * sin(world.now * 2.4) : open * (0.5 + 0.5 * l.dark) * (mine ? 1.25 : 0.9)
        let haze = (0.05 + 0.26 * clamp((s - 0.8) / -0.5)) * (1 - 0.5 * open)
        var c = g
        c.translateBy(x: at.x, y: at.y)
        c.scaleBy(x: k, y: k)
        GardenArt.glow(c, P(0, 3), 40, [(Color(rgb(0x2A3A8C), 0.26), 0), (Color(rgb(0x2A3A8C), 0), 1)], flat: 0.2)
        GardenArt.warmth(c, P(top.x, top.y - 86), 118 + 30 * l.dark, 0.72 * shine + 0.9 * bump(d, 0, 0.7))
        GardenArt.pool(c, P(6, 4), 130, 0.75 * shine)
        c.drawLayer { layer in
            GardenArt.green(layer, p, .zero, bottom: top, roll: p.roll, size: 0.95)
            var h = layer
            h.translateBy(x: top.x, y: top.y)
            h.rotate(by: .degrees(p.roll))
            if turning, let live = world.heads?.turning(f.text, Self.twirl(round, n)) { h.draw(live.picture, in: live.frame) } else {
                let own = d > 0.5 ? world.heads?.words(f.text, n) : nil, k = own == nil ? 0 : clamp((d - 0.5) / 0.25)
                if k < 1, let blank = world.heads?.opening(d) {
                    var h = h
                    h.addFilter(.colorMultiply(Color(rgb(PaperFlower.Paper.of(n).wash))))
                    h.draw(blank.picture, in: blank.frame)
                }
                if let own { h.opacity *= k; h.draw(own.picture, in: own.frame) }
            }
            GardenArt.tufts(layer, .zero, 1)
            layer.blendMode = .sourceAtop
            layer.fill(Path(CGRect(x: -190, y: -280, width: 380, height: 320)), with: .color(Color(blend(Self.hills[f.depth]?.colour ?? l.tint, l.tint, 0.35), haze)))
        }
    }
    /// Once round on its stem, petals flying.
    private static func twirl(_ t: Double, _ n: Int) -> PaperFlower {
        var f = GardenHeads.shape(9)
        f.dye = .of(n)
        let k = QE.outCubic(clamp(t / 1.05))
        f.spin = 360 * k
        f.flutter = 13 * exp(-2.6 * t) * QE.seg(t, 0, 0.08); f.flutterT = t
        for n in 0..<5 { f.petals[n] += 0.16 * exp(-3 * t) * sin(14 * t + Double(n)) }
        f.shimmer = 0.9 * bump(t, 0, 0.8)
        f.cx = 0; f.cy = 0
        let spin = f.spin
        f.spin = 0; f.place(on: .zero); f.spin = spin
        return f
    }

    // MARK: Mei, petals and dust

    private func cat(_ g: GraphicsContext, _ pose: GardenShow.Pose, _ l: Light) {
        var m = pose
        let s = GardenWorld.size(world.back, world.depth, world.mei.depth), at = world.spot(m.x, m.y, world.mei.depth), under = world.spot(m.x, m.shadowY, world.mei.depth)
        guard s < 3 else { return }
        m.x = at.x; m.y = at.y; m.shadowY = under.y; m.size *= s
        let f = world.flowers[world.focus], lit = f.openedAt.map { clamp((world.now - $0) / 0.5) } ?? (f.bud ? 0.4 : 0)
        m.light = 0.42 * lit * (0.55 + 0.45 * l.dark) * (1 - clamp(abs(f.x + GardenWorld.beside - world.mei.x) / 260))
        let h = world.spot(f.x, 650 - 170 * f.size, f.depth)
        GardenArt.mei(g, m, coat: world.coat, wear: world.wear, light: h, cool: 0.1 + 1.5 * l.dark)
    }

    private static let petal: Path = {
        var p = Path()
        p.move(to: P(0, -1)); p.addCurve(to: P(0, 1), control1: P(0.95, -0.5), control2: P(0.7, 0.75)); p.addCurve(to: P(0, -1), control1: P(-0.7, 0.75), control2: P(-0.95, -0.5))
        return p
    }()
    private func bits(_ g: GraphicsContext, _ d: Double) {
        for b in world.bits where abs(b.depth - d) < 0.115 || (d == 1 && b.depth < 1) {
            let s = GardenWorld.size(world.back, world.depth, b.depth), at = world.spot(b.x, b.y, b.depth), k = b.age / b.life
            guard s < 2.6 else { continue }
            var c = g
            c.translateBy(x: at.x, y: at.y)
            switch b.kind {
            case .petal:
                c.opacity *= clamp(b.age * 9) * (1 - QE.seg(k, 0.75, 1))
                c.rotate(by: .radians(b.turn))
                c.scaleBy(x: b.size * s * (0.25 + 0.75 * abs(cos(b.age * 3.1 + b.size))), y: b.size * 1.35 * s)
                c.fill(Self.petal, with: .linearGradient(Gradient(colors: [Color(hex: PaperFlower.Paper.of(Int(b.size * 10)).tip), Color(hex: PaperFlower.Paper.of(Int(b.size * 10)).paper)]), startPoint: P(0, -1), endPoint: P(0, 0.6)))
                c.stroke(Self.petal, with: .color(Color(rgb(0x1E2147), 0.5)), lineWidth: 0.9 / (b.size * s))
            case .spark:
                let r = b.size * s * (1 - k)
                GardenArt.glow(c, .zero, r * 3, [(Color(hex: 0xFFF1DC).opacity(0.7), 0), (Color(hex: 0xFFF1DC).opacity(0), 1)])
                c.fill(Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.95)))
            case .heart:
                let q = QE.outBack(clamp(b.age / 0.22), 2) * s
                c.opacity *= 1 - QE.seg(k, 0.55, 1)
                c.scaleBy(x: q, y: q)
                c.rotate(by: .degrees(8 * sin(b.age * 5 + b.size)))
                c.draw(Image("FlowerLove"), in: CGRect(x: -b.size, y: -b.size, width: 2 * b.size, height: 2 * b.size))
            case .dust:
                let r = b.size * s * (0.6 + 0.8 * QE.outCubic(k))
                c.fill(Path(ellipseIn: CGRect(x: -r, y: -r * 0.8, width: 2 * r, height: 1.6 * r)), with: .color(.white.opacity(0.34 * (1 - k))))
            }
        }
    }

    /// Specks of light in the air: pollen by day, fireflies at night. They stream past when you rush.
    private func air(_ g: GraphicsContext, _ seen: CGRect, _ l: Light) {
        guard !world.still else { return }
        let rushing = clamp(abs(world.camSpeed) / 2600)
        if l.dark < 0.5, rushing < 0.1 {
            for n in 0..<3 {
                let t = world.now * (0.8 + 0.15 * Double(n)) + 40 * Double(n), wide = seen.width + 80
                var x = (Double(n) * 173 + 16 * t + 34 * sin(0.7 * t) - 0.8 * world.ridden).truncatingRemainder(dividingBy: wide)
                if x < 0 { x += wide }
                var c = g
                c.opacity *= 1 - rushing * 10
                c.translateBy(x: seen.minX - 40 + x, y: 455 + 44 * Double(n) + 26 * sin(1.1 * t) + 9 * sin(2.9 * t))
                c.rotate(by: .degrees(18 + 12 * cos(1.1 * t)))
                let flap = 0.25 + 0.75 * abs(sin(t * 8)), ink = PaperFlower.Paper.of([0, 2, 3][n])
                for side in [-1.0, 1] {
                    var w = c
                    w.scaleBy(x: side * flap, y: 1)
                    w.fill(Path(ellipseIn: CGRect(x: 0.4, y: -8, width: 9.5, height: 10)), with: .color(Color(hex: ink.inside)))
                    w.fill(Path(ellipseIn: CGRect(x: 0.4, y: 0, width: 7, height: 7.5)), with: .color(Color(hex: ink.tip)))
                }
                c.fill(Path(roundedRect: CGRect(x: -0.9, y: -5, width: 1.8, height: 11), cornerRadius: 0.9), with: .color(Theme.ink))
            }
        }
        let count = world.visiting ? 26 : 12, wide = seen.width + 60, t = world.now, rush = clamp(abs(world.camSpeed) / 2600)
        for n in 0..<count {
            let near = 0.5 + 0.9 * dice(n, 21)
            var x = (dice(n, 22) * wide + t * (5 + 9 * dice(n, 23)) - world.ridden * near).truncatingRemainder(dividingBy: wide)
            if x < 0 { x += wide }
            let y = 330 + 420 * dice(n, 24) + 16 * sin(t * (0.5 + dice(n, 25)) + Double(n)), r = (1.1 + 1.7 * dice(n, 26)) * (0.8 + 0.5 * l.dark)
            let blink = 0.35 + 0.65 * max(0, sin(t * (0.9 + 0.8 * dice(n, 27)) + Double(n) * 2)), at = P(seen.minX - 30 + x, y)
            let warm = Color(hex: 0xFFF0D2), a = (0.45 + 0.5 * l.dark) * blink
            if rush > 0.08 {
                var dash = Path(); dash.move(to: at); dash.addLine(to: P(at.x + (world.camSpeed > 0 ? 1 : -1) * 130 * rush * near, at.y))
                g.stroke(dash, with: .color(.white.opacity(0.30 * min(1, rush * 2))), style: StrokeStyle(lineWidth: r, lineCap: .round))
            }
            GardenArt.glow(g, at, r * (4 + 3 * l.dark), [(warm.opacity(0.5 * a), 0), (warm.opacity(0), 1)])
            g.fill(Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r)), with: .color(warm.opacity(a)))
        }
    }

    // MARK: Words

    static let wordsAt = P(201, 196)
    /// Every word flies out of the flower to its place in the sky; when you go on, your wind takes them.
    private func words(_ g: GraphicsContext, _ l: GardenWorld.Line) {
        let t = world.now - l.at, away = l.goneAt.map { world.now - $0 } ?? 0
        guard away < 0.4 else { return }
        let count = l.words.count, fade = 1 - QE.seg(away, 0.02, 0.34)
        for (n, w) in l.words.enumerated() {
            let wait = min(0.055, 0.6 / Double(count)) * Double(n), d = t - wait
            guard d > 0 || world.still else { continue }
            let k = world.still ? 1 : QE.outCubic(clamp(d / 0.55)), wide = FlowerWords.width(w.text, w.size)
            let to = P(Self.wordsAt.x + w.x + wide / 2, Self.wordsAt.y + w.y), s = mix(0.25, 1, world.still ? 1 : spring(d, 1.35, 6.2))
            var c = g
            c.opacity *= clamp(d / 0.14 + (world.still ? 1 : 0)) * fade
            c.translateBy(x: mix(l.from.x, to.x, k) - 46 * sin(.pi * k) * (to.x < 201 ? 1 : -1) * 0.5 - (l.blown == 0 ? 0 : (l.blown > 0 ? 1 : -1)) * away * (260 + 40 * Double(n % 4)),
                         y: mix(l.from.y, to.y, k) + (world.still ? 0 : 1.6 * sin(world.now * 1.6 + 0.7 * Double(n))) - away * 60)
            c.rotate(by: .degrees(14 * (1 - k) * (n % 2 == 0 ? 1 : -1) + away * 40 * (l.blown > 0 ? -1 : l.blown < 0 ? 1 : 0)))
            c.scaleBy(x: s, y: s)
            var under = c
            under.addFilter(.shadow(color: Color(rgb(0x2A3A8C), 0.38), radius: 4, y: 2))
            // The space on both sides: Caveat's letters lean out of their box.
            under.draw(Text("\u{00A0}" + w.text + "\u{00A0}").font(.custom("Caveat-Bold", fixedSize: w.size)).foregroundColor(.white), at: .zero)
            if !world.still, d < 0.5 { GardenArt.glow(c, .zero, 34, [(Color(hex: 0xFFF1DC).opacity(0.55 * (1 - d / 0.5)), 0), (Color(hex: 0xFFF1DC).opacity(0), 1)]) }
        }
        guard let day = l.day else { return }
        let d = t - 0.42 - (world.still ? -9 : 0)
        guard d > 0 else { return }
        let low = (l.words.map(\.y).max() ?? 0) + 46
        let label = g.resolve(Text(day).font(Theme.font(14, .heavy, scales: false)).foregroundColor(Theme.ink)), size = label.measure(in: CGSize(width: 300, height: 40))
        var c = g
        c.opacity *= clamp(d / 0.16) * fade
        c.translateBy(x: Self.wordsAt.x, y: Self.wordsAt.y + low)
        let s = QE.outBack(clamp(d / 0.34), 2.2) * 0.2 + 0.8
        c.scaleBy(x: s, y: s)
        c.fill(Path(roundedRect: CGRect(x: -size.width / 2 - 13, y: -14, width: size.width + 26, height: 28), cornerRadius: 14), with: .color(Theme.pill))
        c.draw(label, at: .zero)
    }
}
