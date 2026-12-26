import Combine
import SwiftUI

// The journey as a small game world (owner, 2026-12-25: the same treatment as Mei's garden). The drawn
// map lies on the ground and runs away to a horizon, the places stand up on it like in a pop-up book,
// and Mei walks the road the paws paid for. `JourneyWorld` moves everything (a pure step in time, so
// the tests can walk it), `JourneyScene` draws one instant, `JourneyPaper` is the map to lay down.
// No new pictures: the map, the stickers and Home's Mei in parts.

private func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
private func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func turn(_ x: Double) -> Double { sin(2 * .pi * x) }
private func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { QE.inOutCubic(QE.seg(t, a, b)) }
private func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { t <= a || t >= b ? 0 : sin(.pi * (t - a) / (b - a)) }
private func wobble(_ d: Double, _ f: Double, _ z: Double, _ a: Double = 1) -> Double { d > 0 ? a * exp(-z * d) * sin(2 * .pi * f * d) : 0 }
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
private func frac(_ x: Double) -> Double { x - x.rounded(.down) }

// MARK: - The two maps

/// One map: its picture, the eleven clearings on its road (where it starts, then ten places) and the
/// four painted dots between each two, bottom to top, in the picture's pixels (`map.txt`).
/// A trip is five equal steps (`Trip`), and every dot Mei stepped on is a find to tap.
struct JourneyRoad {
    static let size = CGSize(width: 1206, height: 6100)
    let art: String             // "JourneyMap" plus this
    let start: String           // the first clearing's sticker
    let startLabel: String
    let ground: UInt32
    let stops: [CGPoint]
    let dots: [[CGPoint]]
    /// The road's middle line, `fine` points for each of its fifty steps.
    let line: [CGPoint]
    private static let fine = 12

    init(art: String, start: String, startLabel: String, ground: UInt32, stops: [CGPoint], dots: [[CGPoint]]) {
        self.art = art; self.start = start; self.startLabel = startLabel; self.ground = ground; self.stops = stops; self.dots = dots
        var all: [CGPoint] = []
        for i in dots.indices { all.append(stops[i]); all += dots[i] }
        all.append(stops[stops.count - 1])
        var out: [CGPoint] = []
        for n in 0..<(all.count - 1) {
            let a = all[max(0, n - 1)], b = all[n], c = all[n + 1], d = all[min(all.count - 1, n + 2)]
            for k in 0..<Self.fine {
                let t = Double(k) / Double(Self.fine), u = t * t, v = u * t
                func f(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                    0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * u + (3 * b - a - 3 * c + d) * v)
                }
                out.append(P(f(a.x, b.x, c.x, d.x), f(a.y, b.y, c.y, d.y)))
            }
        }
        out.append(all[all.count - 1])
        line = out
    }

    /// `q` 0 is the start, 1 the first place, 10 the last; `way` points along the road.
    func point(_ q: Double) -> (at: CGPoint, way: CGVector) {
        let f = clamp(q, 0, 10) / 10 * Double(line.count - 1), n = min(Int(f), line.count - 2), k = f - Double(n), a = line[n], b = line[n + 1]
        let dx = b.x - a.x, dy = b.y - a.y, l = max(hypot(dx, dy), 0.001)
        return (P(mix(a.x, b.x, k), mix(a.y, b.y, k)), CGVector(dx: dx / l, dy: dy / l))
    }
    /// The road's middle at this height of the map, smoothed: where the camera looks.
    func middle(_ y: Double) -> Double {
        var sum = 0.0, all = 0.0
        for p in stride(from: 0, to: line.count, by: 4).map({ line[$0] }) {
            let w = exp(-pow((p.y - y) / 330, 2)); sum += w * p.x; all += w
        }
        return all > 1e-6 ? sum / all : 603
    }

    /// The second map, across the sea, is pack 32 (`design/goj-journey/sea/`).
    static let maps = [
        JourneyRoad(art: "", start: "StopHome", startLabel: "Home, where the journey starts", ground: 0x93A8F8, stops: [
            P(603, 5720), P(930, 5250), P(300, 4800), P(760, 4230), P(240, 3700), P(900, 3250), P(420, 2700), P(960, 2180), P(260, 1680), P(820, 1160), P(603, 620),
        ], dots: [
            [P(847, 5673), P(972, 5615), P(1076, 5522), P(1111, 5390)],
            [P(655, 5194), P(483, 5150), P(311, 5092), P(169, 4997)],
            [P(589, 4776), P(771, 4730), P(908, 4604), P(945, 4421)],
            [P(505, 4185), P(352, 4133), P(214, 4050), P(132, 3918)],
            [P(512, 3656), P(683, 3656), P(840, 3586), P(975, 3475)],
            [P(660, 3173), P(524, 3131), P(417, 3036), P(361, 2902)],
            [P(695, 2628), P(876, 2606), P(1043, 2535), P(1126, 2383)],
            [P(633, 2170), P(418, 2130), P(205, 2078), P(87, 1904)],
            [P(527, 1602), P(692, 1579), P(839, 1487), P(950, 1366)],
            [P(563, 1088), P(422, 1015), P(330, 891), P(375, 748)],
        ]),
        JourneyRoad(art: "2", start: "StopHarbour", startLabel: "The harbour, where the second journey starts", ground: 0x8DB3F9, stops: [
            P(603, 5720), P(280, 5260), P(880, 4790), P(350, 4300), P(930, 3760), P(520, 3230), P(250, 2680), P(860, 2210), P(380, 1700), P(900, 1170), P(603, 620),
        ], dots: [
            [P(427, 5754), P(254, 5712), P(154, 5570), P(166, 5392)],
            [P(532, 5256), P(786, 5264), P(1024, 5177), P(1071, 4936)],
            [P(632, 4770), P(385, 4798), P(169, 4682), P(158, 4439)],
            [P(603, 4307), P(853, 4327), P(1056, 4189), P(1078, 3940)],
            [P(643, 3718), P(358, 3751), P(152, 3580), P(247, 3320)],
            [P(788, 3176), P(943, 2967), P(788, 2764), P(522, 2700)],
            [P(185, 2503), P(287, 2345), P(472, 2281), P(668, 2254)],
            [P(1061, 2112), P(1055, 1879), P(858, 1756), P(619, 1724)],
            [P(159, 1602), P(177, 1359), P(391, 1229), P(645, 1194)],
            [P(1058, 1084), P(1065, 895), P(962, 737), P(793, 649)],
        ]),
    ]
}

// MARK: - The world

final class JourneyWorld: ObservableObject {
    /// How far the paws have come: trips finished, postcards in hand (the gift of the others still waits),
    /// paws into the trip Mei is on, and the dots found on it.
    struct State: Equatable {
        var trips = 0, cards = 0, paws = 0, found = 0
        /// 3.4 is four tenths into the fourth trip.
        var way: Double { trips >= Souvenir.all.count ? Double(Souvenir.all.count) : Double(trips) + min(0.999, Double(paws) / Double(Trip.cost(trips))) }
    }
    struct Bit {
        enum Kind { case spark, heart, dust, paper }
        var kind: Kind, x: Double, y: Double, h: Double, vx: Double, vy: Double, vh: Double
        var size: Double, colour: Int, turn: Double, spin: Double, age = 0.0, life: Double
    }
    enum Feel { case step, firm, big, purr }
    enum Touch: Equatable { case mei, place(Int), next, find(Int), nothing }

    static let per = Souvenir.perMap, wide = 0.42, close = 0.56, sticker = 292.0

    private(set) var state = State()
    private(set) var page = 0
    var road: JourneyRoad { JourneyRoad.maps[page] }
    var before: Int { page * Self.per }
    private(set) var now = 0.0
    var still = false
    var size = CGSize(width: 402, height: 874)
    var coat = GojCoat.current, wear: [String] = [], part = DayPart.now
    var feel: (Feel) -> Void = { _ in }

    // The camera: the point of the map it looks at, how close it is, and the light over a change of map.
    private(set) var cx = 603.0, cy = 5720.0, zoom = JourneyWorld.wide, veil = 0.0
    private var vy = 0.0, vz = 0.0, vx = 0.0
    private(set) var door = 1.0
    private var doorAt = -9.0, doorTo = 1.0, doorFrom = 0.0

    // Mei. `q` is her place on this page's road; `shown` how far the prints and dots are lit.
    private(set) var q = 0.0, shown = 0.0
    private(set) var pos = CGPoint.zero, high = 0.0
    private(set) var landed = -9.0, hard = 1.0, patted = -9.0, rested = 0.0, cheered = -9.0
    private var ways: [Way] = [], way: Way?, waitTill = 0.0
    /// How she runs just now: how far along this way, how fast, where her feet are in their round, her turn.
    private(set) var gone = 0.0, speed = 0.0, phase = 0.0, facing = 0.0, brake = 0.0, tailSide = 1.0, upward = 0.0
    private var side = 1.0
    private var setOff = -9.0, top = 0.0, ear = 0.0, earV = 0.0, swish = 0.0, swishV = 0.0, tilt = 0.0, tiltV = 0.0
    /// A stretch to run: points on the ground, how far each is from its start, and her place on the road there.
    struct Way {
        var points: [CGPoint], far: [Double], q: [Double]?, place: Int?, trip: Bool
        var long: Double { far.last ?? 0 }
        func at(_ d: Double) -> (at: CGPoint, q: Double?, way: CGVector) {
            var lo = 0, hi = far.count - 1
            while hi - lo > 1 { let m = (lo + hi) / 2; if far[m] <= d { lo = m } else { hi = m } }
            let gap = far[hi] - far[lo], k = gap > 0 ? min(1, max(0, (d - far[lo]) / gap)) : 1, a = points[lo], b = points[hi], n = max(1e-6, hypot(b.x - a.x, b.y - a.y))
            return (CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k), q.map { $0[lo] + ($0[hi] - $0[lo]) * k }, CGVector(dx: (b.x - a.x) / n, dy: (b.y - a.y) / n))
        }
        init(points: [CGPoint], q: [Double]?, place: Int?, trip: Bool) {
            self.points = points; self.q = q; self.place = place; self.trip = trip
            var d = 0.0; far = [0]
            for (a, b) in zip(points, points.dropFirst()) { d += hypot(b.x - a.x, b.y - a.y); far.append(d) }
        }
        /// As fast as is fun: a stroll for a short way, a run for a trip, a dash when it is far.
        var speed: Double { trip ? max(MeiGait.run, long / 1.75) : min(MeiGait.run, 170 + 1.5 * long) }
    }
    /// How long she crouches before she goes.
    static let crouch = 0.20
    private(set) var stamped: [(q: Double, at: Double)] = []
    private(set) var popped: [Int: Double] = [:], kicked: [Int: Double] = [:], lit: [Int: Double] = [:]
    private(set) var bits: [Bit] = []
    /// The find whose name shows (its `id`), and since when.
    private(set) var told: (find: Int, at: Double)?

    // The finger.
    private var dragFrom: Double?, pull = 0.0, free = false

    // For the buttons and the clock.
    @Published private(set) var quick = false       // something moves fast: 60 frames a second
    @Published private(set) var visiting: Int?      // the place Mei flew to
    @Published private(set) var arrived: Int?       // the place she has just reached for the first time
    @Published private(set) var busy = false        // walking or flying
    @Published private(set) var strayed = false     // the road Mei is on is out of sight

    // MARK: Setting off

    /// `from` is how far she was when the map was last looked at; nil the first time.
    func begin(_ new: State, from seen: Double?, page asked: Int? = nil) {
        state = new
        let way = new.way, maps = JourneyRoad.maps.count
        // A new map starts only once she has been seen reaching the end of the old one.
        var old = min(seen ?? max(0, way - 0.35), way)
        if way - old > 1.25 { old = way - 1.25 }
        page = asked ?? min(maps - 1, Int(old + 1e-9) / Self.per)
        let end = Double(page * Self.per + Self.per)
        if asked != nil { old = way }
        let first = clamp(old - Double(before), 0, Double(Self.per)), last = clamp(min(way, end) - Double(before), 0, Double(Self.per))
        q = still ? last : first; shown = q
        ways = []; self.way = nil; speed = 0; gone = 0; brake = 0; facing = 0; upward = 0; tailSide = 1; ear = 0; earV = 0; swish = 0; swishV = 0; tilt = 0; tiltV = 0; stamped = []; popped = [:]; kicked = [:]; lit = [:]; told = nil; visiting = nil; arrived = nil; bits = []
        dragFrom = nil; free = false; high = 0
        pos = stand(q)
        if meiIsHere { cy = pos.y - 40; cx = pos.x } else { cy = JourneyRoad.maps[page].stops[asked == 0 ? 10 : 0].y; cx = road.middle(cy) }
        zoom = still || last - first < 0.001 ? Self.wide : Self.close * 1.25
        vx = 0; vy = 0; vz = 0
        rested = now
        if !still, last - first > 0.001 { plan(first, last) }
        tell()
    }
    /// The way she has come so far, to remember for the next time.
    var seen: Double { Double(before) + q }
    /// The place with the flag: the first one still ahead of her.
    var nextPlace: Int { meiIsHere ? min(state.trips + 1, before + Int(shown + 1e-6) + 1) : state.trips + 1 }
    var meiIsHere: Bool {
        let way = state.way
        return way >= Double(before) - 1e-9 && (way < Double(before + Self.per) || page == JourneyRoad.maps.count - 1 || Double(before) + q >= Double(before + Self.per) - 1e-6)
            && !(page == 0 && way > Double(Self.per) + 1e-9 && q < Double(Self.per) - 1e-6 && !busyNow && turned)
    }
    private var turned = false

    private func plan(_ a: Double, _ b: Double) {
        var marks = [a]
        var k = (a + 1e-9).rounded(.down) + 1
        while k < b - 1e-9 { marks.append(k); k += 1 }
        marks.append(b)
        for (x, y) in zip(marks, marks.dropFirst()) {
            let n = max(12, Int((y - x) * 160)), qs = (0...n).map { mix(x, y, Double($0) / Double(n)) }
            ways.append(Way(points: qs.map(stand), q: qs, place: nil, trip: false))
        }
        waitTill = now + 0.62
    }

    /// The other map.
    func turnPage(_ to: Int) {
        turned = true
        begin(state, from: nil, page: to)
        veil = 1
        if !meiIsHere { shown = state.way >= Double(before + Self.per) ? Double(Self.per) : 0 }
    }

    func open(from card: Bool) { doorFrom = card ? 0 : 1; door = still ? 1 : doorFrom; doorTo = 1; doorAt = now }
    /// Closed until the picture is there.
    func shut(_ yes: Bool) { door = yes && !still ? 0 : 1; doorTo = door }
    /// A gift was opened: its postcard is in hand.
    func refresh(_ new: State) { state = new; tell() }
    func close() { doorFrom = door; doorTo = 0; doorAt = now; told = nil; tell() }

    // MARK: Where things are

    /// Beside a place she stands next to it, not on it; on the road between she is in its middle.
    private func stand(_ q: Double) -> CGPoint {
        let p = road.point(q).at, near = q.rounded(), k = 1 - soft(abs(q - near), 0, 0.15)
        guard k > 0 else { return p }
        let s = road.stops[Int(near)]
        return P(p.x + k * (s.x < 603 ? 1 : -1) * 188, p.y + 62 * k)
    }

    /// The camera's numbers for this screen: the line it looks at, the horizon, and how fast things shrink.
    var lens: (w: Double, focus: Double, sky: Double, k: Double, c: Double) {
        let w = size.width / 402, focus = 0.665 * size.height, sky = 0.235 * size.height, k = 1 / (470 * w)
        return (w, focus, sky, k, (focus - sky) * k)
    }
    /// A point of the map, `h` map pixels above the ground, on the screen; `scale` is points for one map pixel there.
    func project(_ x: Double, _ y: Double, _ h: Double = 0) -> (at: CGPoint, scale: Double, far: Double)? {
        let l = lens, a = zoom * l.w, v = (cy - y) * a, d = 1 + v * l.k
        guard d > 0.3 else { return nil }
        return (P(size.width / 2 + (x - cx) * a / d, l.focus - v * l.c / d - h * a / d), a / d, d)
    }

    // MARK: The finger

    func drag(_ dy: Double) {
        guard doorTo == 1, !busyNow else { return }
        if dragFrom == nil { dragFrom = cy; free = true; arrived = nil; tell() }
        var to = (dragFrom ?? cy) - dy * 1.5 / (Self.wide * lens.w)
        let low = 700.0, top = 5740.0
        if to < low { to = low - 160 * (1 - exp((to - low) / 500)) }
        if to > top { to = top + 160 * (1 - exp((top - to) / 500)) }
        pull = to
    }
    func drop(_ ahead: Double) {
        guard dragFrom != nil else { return }
        dragFrom = nil
        pull = clamp(cy - ahead * 1.9 / (Self.wide * lens.w), 700, 5720)
        tell()
    }
    func backToMei() { free = false; tell() }

    func touch(_ p: CGPoint) -> Touch {
        if meiIsHere, let m = project(pos.x, pos.y, high) {
            let r = CGRect(x: m.at.x - 72 * m.scale, y: m.at.y - 250 * m.scale, width: 144 * m.scale, height: 262 * m.scale)
            if r.insetBy(dx: min(0, r.width / 2 - 22), dy: min(0, r.height / 2 - 22)).contains(p) { return .mei }
        }
        for i in stride(from: 0, through: Self.per, by: 1) {
            guard let s = project(road.stops[i].x, road.stops[i].y), s.scale > 0.13 else { continue }
            let w = max(48, 270 * s.scale)
            if CGRect(x: s.at.x - w / 2, y: s.at.y - w * 0.85, width: w, height: w * 1.05).contains(p) {
                if i == 0 { return .nothing }
                return before + i <= state.trips ? .place(before + i) : before + i == state.trips + 1 ? .next : .nothing
            }
        }
        var best: (Int, Double)?
        for f in finds() {
            let at = road.dots[f / 4 - before][f % 4]
            guard let s = project(at.x, at.y), s.scale > 0.13 else { continue }
            let d = hypot(s.at.x - p.x, s.at.y - p.y)
            if d < 26, d < best?.1 ?? 99 { best = (f, d) }
        }
        return best.map { .find($0.0) } ?? .nothing
    }
    /// The finds on this page that are lit, by their `id`.
    func finds() -> [Int] {
        (before..<min(before + Self.per, Souvenir.all.count)).flatMap { t -> [Int] in
            (0..<Trip.dots).filter { d in isLit(t, d) }.map { t * Trip.dots + $0 }
        }
    }
    func isLit(_ trip: Int, _ dot: Int) -> Bool {
        if trip < state.trips, !(meiIsHere && Double(trip - before) + 1 > shown + 1e-6) { return true }
        guard trip <= state.trips else { return false }
        // Not yet walked over: it waits for Mei. Otherwise what the store found counts (it stays when a tick is taken back).
        if Double(trip - before) + Double(dot + 1) / 5 <= shown + 1e-6 { return true }
        return trip == state.trips && dot < state.found && !(way.map { !$0.trip } ?? !ways.isEmpty)
    }

    func pat() {
        patted = now; feel(.purr)
        for n in 0..<4 { bits.append(Bit(kind: .heart, x: pos.x + Double(n - 1) * 34 - 18, y: pos.y, h: high + 230, vx: Double(n - 1) * 20, vy: 0, vh: 130 + 24 * Double(n % 2), size: 21 + 6 * Double(n % 3), colour: 0, turn: 0, spin: 0, life: 1.1)) }
    }
    func tell(find: Int?) { told = find.map { ($0, now) }; if find != nil { feel(.step) } }
    func knock(_ place: Int) { kicked[place] = now; feel(.step) }

    /// Mei jumps on the wind and it carries her to a place she has been to.
    /// She runs to a place she has been to, or back to where the paws have brought her.
    func go(to place: Int) {
        guard !busy, !busyNow, doorTo == 1, place > before, place <= before + Self.per else { return }
        let s = road.stops[place - before]
        dash(P(s.x + (s.x < 603 ? 1 : -1) * 188, s.y + 62), Double(place - before), place)
    }
    func goBack() { guard visiting != nil, !busyNow else { return }; dash(stand(q), q, nil) }
    private var spot: Double?
    private func dash(_ to: CGPoint, _ end: Double, _ place: Int?) {
        let from = pos, start = spot ?? q, n = 160, many = max(1, abs(end - start))
        // Close by she keeps to the road; for a far place she cuts its corners, or she would run in zigzags.
        let much = min(1, 1.5 / many)
        let points = (0...n).map { i -> CGPoint in
            let k = Double(i) / Double(n), r = road.point(mix(start, end, k)).at, x = mix(from.x, to.x, k), y = mix(from.y, to.y, k), w = much * soft(k, 0, 0.14) * (1 - soft(k, 0.86, 1))
            return P(mix(x, r.x, w), mix(y, r.y, w))
        }
        spot = place == nil ? nil : end
        told = nil; free = false; dragFrom = nil; visiting = nil
        if still {
            pos = to; landed = now
            DispatchQueue.main.async { [weak self] in self?.visiting = place }
        } else {
            ways = [Way(points: points, q: nil, place: place, trip: true)]; waitTill = now
        }
        tell()
    }

    // MARK: Every instant

    private var lastDate: Date?
    func step(to date: Date) {
        defer { lastDate = max(lastDate ?? date, date) }
        guard let lastDate, date > lastDate else { return }
        advance(min(0.05, date.timeIntervalSince(lastDate)))
    }
    func advance(_ dt: Double) {
        guard dt > 0 else { return }
        now += dt
        if door != doorTo {
            let d = now - doorAt
            door = still ? doorTo : doorTo == 1 ? mix(doorFrom, 1, QE.outCubic(clamp(d / 0.55))) : mix(doorFrom, 0, QE.inOutCubic(clamp(d / 0.42)))
            if d > 0.55 { door = doorTo }
        }
        veil = max(0, veil - dt / 0.45)
        walk(dt)
        look(dt)
        for n in bits.indices {
            bits[n].age += dt
            let paper = bits[n].kind == .paper
            bits[n].vh -= (bits[n].kind == .heart || bits[n].kind == .dust ? 0 : paper ? 420 : 620) * dt
            if paper { bits[n].vh = max(bits[n].vh, -95); bits[n].vx *= exp(-1.4 * dt) }
            bits[n].x += bits[n].vx * dt; bits[n].y += bits[n].vy * dt; bits[n].h = max(0, bits[n].h + bits[n].vh * dt)
            bits[n].turn += bits[n].spin * dt
        }
        bits.removeAll { $0.age > $0.life }
        let away = meiIsHere && free && abs(cy - pos.y) > 700
        if away != strayed || (quick != isQuick) { tell() }
    }
    private var busyNow: Bool { way != nil || !ways.isEmpty }
    private var isQuick: Bool {
        busyNow || brake > 0 || abs(facing) > 0.5 || dragFrom != nil || door != doorTo || abs(vy) > 25 || abs(vz) > 0.004 || !bits.isEmpty || now - landed < 0.8 || veil > 0
    }
    /// The buttons hear of it after the frame: this runs while the screen is being drawn.
    private func tell() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let busy = self.busyNow, away = self.meiIsHere && self.free && abs(self.cy - self.pos.y) > 700
            if self.busy != busy { self.busy = busy }
            if self.quick != self.isQuick { self.quick = self.isQuick }
            if self.strayed != away { self.strayed = away }
        }
    }

    private func walk(_ dt: Double) {
        if way == nil, !ways.isEmpty, now >= waitTill, door > 0.8 {
            way = ways.removeFirst(); gone = 0; speed = 0; setOff = now; rested = now; brake = 0
            // She starts with the foot that is about to push.
            phase = 0.25
        }
        var pull = 0.0, lead = 0.0
        if let w = way {
            top = w.speed
            if now - setOff > Self.crouch {
                let was = shown, step = floor(phase * 2), before = speed
                var left = dt
                while left > 0 {
                    let h = min(left, 1.0 / 240), rest = w.long - gone, slow = top / 0.34
                    let want = min(top, sqrt(2 * slow * max(0, rest)) + 14)
                    speed += clamp(want - speed, -slow * 1.6 * h, top / 0.36 * h)
                    gone = min(w.long, gone + speed * h)
                    phase += speed * h / (2 * MeiGait.stride(speed))
                    // From a real run she stops with both feet out in front.
                    if top > 380, rest < speed * speed / (2 * slow) + 6, gone > 40 { brake = min(1, brake + h / 0.09) }
                    left -= h
                }
                pull = (speed - before) / max(dt, 1e-4) / (top / 0.35)
                let here = w.at(gone)
                pos = here.at
                if let at = here.q { q = at; pass(was) }
                if floor(phase * 2) > step, brake < 0.5 { footfall(here.way) }
                if brake > 0.3, speed > 120 { puff(P(pos.x + here.way.dx * 46, pos.y + here.way.dy * 30), here.way, 1) }
                if w.long - gone < 0.4 { stopped(w) }
            }
        } else {
            speed = 0
            brake = max(0, brake - dt / 0.20)
        }
        // Where she looks: the way as it lies on the screen a step ahead of her.
        var to = 0.0, high = 0.0
        if let w = way {
            let d = w.at(min(w.long, gone + 40)).way
            if let a = project(pos.x, pos.y)?.at, let b = project(pos.x + d.dx * 20, pos.y + d.dy * 20)?.at {
                let x = b.x - a.x, y = a.y - b.y, n = max(1e-6, hypot(x, y))
                // In a bend she changes sides only once the new way is clear.
                if abs(x) / n > 0.16 { side = x < 0 ? -1 : 1 }
                to = side * (y > 0 ? 62 + 8 * y / n : 62 + 26 * y / n); high = max(0, y / n)
            }
            lead = sin(to * .pi / 180)
        }
        facing += (to - facing) * (1 - exp(-(way == nil ? 9 : 13) * dt))
        upward += (high - upward) * (1 - exp(-9 * dt))
        if way == nil, abs(facing) < 0.4 { facing = 0; upward = 0 }
        tailSide += ((facing > 6 ? -1 : 1) - tailSide) * (1 - exp(-11 * dt))
        if abs(tailSide - 1) < 0.004 { tailSide = 1 }
        // What hangs on her follows a moment late.
        let r = MeiGait.pace(speed), beat = cos(4 * .pi * phase), crouched = way != nil ? sin(.pi * clamp((now - setOff) / (Self.crouch + 0.1))) : 0
        var left = dt
        while left > 0 {
            let h = min(left, 1.0 / 240)
            earV += (420 * ((8 * r + 6 * r * beat + 5 * crouched - 7 * brake) - ear) - 15 * earV) * h; ear += earV * h
            swishV += (190 * ((-24 * r + 11 * r * sin(2 * .pi * phase) + 16 * brake) - swish) - 11 * swishV) * h; swish += swishV * h
            tiltV += (300 * (lead * (8 * r + 7 * clamp(pull, -1, 1) - 9 * crouched - 7 * brake * min(1, speed / 200)) - tilt) - 22 * tiltV) * h; tilt += tiltV * h
            left -= h
        }
        self.high = way == nil ? 0 : MeiGait.rise(phase, speed) * min(1, speed / 90) * (1 - brake)
    }
    /// The dots and prints she has just passed.
    private func pass(_ was: Double) {
        shown = max(shown, q)
        guard shown > was else { return }
        stamped += Self.prints(before, was, shown).map { ($0, now) }
        for t in max(0, Int(was))...Int(min(shown, 9.999)) {
            for d in 0..<Trip.dots {
                let at = Double(t) + Double(d + 1) / 5
                if at > was + 1e-9, at <= shown + 1e-9 { light(t, d) }
            }
        }
    }
    private func footfall(_ d: CGVector) {
        feel(.step)
        if speed > 260 { puff(P(pos.x - d.dx * 34, pos.y - d.dy * 24), d, speed > 1100 ? 3 : 1) }
    }
    private func stopped(_ w: Way) {
        way = nil; gone = 0; pos = w.points[w.points.count - 1]; high = 0
        landed = now; hard = brake > 0.5 ? 1 : 0.5; waitTill = now + 0.10; rested = now
        if w.trip {
            feel(.firm)
            if let place = w.place {
                kicked[place] = now; cheered = now + 0.16
                let s = road.stops[place - before]
                for n in 0..<18 {
                    let a = 2 * Double.pi * dice(n, now)
                    bits.append(Bit(kind: .spark, x: s.x, y: s.y, h: 150, vx: cos(a) * 210, vy: sin(a) * 60, vh: 160 + 260 * dice(n, 2), size: 6 + 6 * dice(n, 6), colour: n % 2, turn: 0, spin: 0, life: 0.7 + 0.5 * dice(n, 7)))
                }
            }
            DispatchQueue.main.async { [weak self] in self?.visiting = w.place }
        } else {
            let was = shown
            q = w.q?.last ?? q; pass(was)
            let place = Int(q.rounded())
            if abs(q - Double(place)) < 1e-6, before + place <= state.trips, place > 0 { arrive(place) } else { feel(.step) }
            guard ways.isEmpty else { return }
            if told == nil, let newest = lit.filter({ now - $0.value < 6 }).max(by: { $0.key < $1.key })?.key, arrived == nil { told = (newest, now) }
        }
        tell()
    }
    /// A new place: the cloud over it bursts and it jumps up out of the page.
    private func arrive(_ i: Int) {
        popped[i] = now + 0.10; cheered = now + 0.18
        waitTill = now + 2.4
        feel(.big)
        let s = road.stops[i]
        for n in 0..<44 {
            let a = 2 * Double.pi * dice(n, 3 + now), v = 90 + 330 * dice(n, 5 + now)
            bits.append(Bit(kind: .paper, x: s.x, y: s.y + 10, h: 110, vx: cos(a) * v, vy: sin(a) * v * 0.35, vh: 260 + 430 * dice(n, 7 + now), size: 11 + 9 * dice(n, 8), colour: n % 4, turn: 6 * dice(n, 9), spin: 8 * (dice(n, 10) - 0.5), life: 1.7 + 1.2 * dice(n, 11)))
        }
        DispatchQueue.main.async { [weak self] in self.map { $0.arrived = $0.before + i } }
    }
    func arrivalRead() { arrived = nil }

    private func light(_ t: Int, _ d: Int) {
        let id = (before + t) * Trip.dots + d
        lit[id] = now
        feel(.firm)
        let at = road.dots[t][d]
        for n in 0..<12 {
            let a = 2 * Double.pi * Double(n) / 12
            bits.append(Bit(kind: .spark, x: at.x, y: at.y, h: 8, vx: cos(a) * 130, vy: sin(a) * 90, vh: 190 + 110 * dice(n, 4), size: 5 + 5 * dice(n, 6), colour: n % 2, turn: 0, spin: 0, life: 0.6 + 0.4 * dice(n, 7)))
        }
    }
    /// A small cloud off a foot, thrown back the way she came.
    private func puff(_ at: CGPoint, _ d: CGVector, _ n: Int) {
        for k in 0..<n {
            let a = dice(k, now), b = dice(k, now + 3)
            bits.append(Bit(kind: .dust, x: at.x + 26 * (a - 0.5), y: at.y + 10 * (b - 0.5), h: 5, vx: -d.dx * 60 + 50 * (a - 0.5), vy: -d.dy * 40, vh: 20 + 26 * b, size: 11 + 9 * a, colour: 0, turn: 0, spin: 0, life: 0.34 + 0.16 * b))
        }
    }

    private func look(_ dt: Double) {
        var wantY: Double, wantZ = Self.wide, wantX: Double, w = 5.0
        if let r = way, r.trip {
            // It sees where she goes a moment before she gets there, from further back.
            let ahead = r.at(min(r.long, gone + 0.30 * speed)).at
            w = 7
            wantY = ahead.y - 40 + (speed > 1 ? 2 / w * speed * r.at(gone).way.dy * 0.7 : 0)
            wantZ = Self.wide - 0.12 * min(1, r.long / 2600) * min(1, speed / 900); wantX = mix(road.middle(wantY), pos.x, 0.45)
        } else if busyNow {
            let near = way == nil && waitTill - now > 0.4 && now - landed < 3 && popped.values.contains { now - $0 < 2.4 }
            w = 4.2
            let d = way?.at(gone).way ?? CGVector(dx: 0, dy: 0), lead = 2 / w * speed * 0.8
            wantY = pos.y - 70 + d.dy * lead; wantZ = near ? 0.62 : Self.close; wantX = mix(road.middle(pos.y), pos.x, 0.75) + d.dx * lead * 0.6
        } else if free {
            wantY = pull; wantX = 603 + (road.middle(cy) - 603) * 0.45; w = dragFrom != nil ? 22 : 4.6
        } else if meiIsHere {
            let there = popped.values.contains { now - $0 < 3 }
            wantY = pos.y - 60; wantX = 603 + (road.middle(cy) - 603) * 0.45 + (pos.x - 603) * 0.34; w = 3.4
            if there { wantZ = 0.56 }
        } else { wantY = cy; wantX = 603 + (road.middle(cy) - 603) * 0.45 }
        if still { cy = wantY; cx = wantX; zoom = wantZ; vy = 0; vx = 0; vz = 0; return }
        var left = dt
        while left > 0 {
            let h = min(left, 1.0 / 240)
            vy += (w * w * (wantY - cy) - 2 * w * vy) * h; cy += vy * h
            let e = min(w, 7)
            vx += (e * e * (wantX - cx) - 2 * e * vx) * h; cx += vx * h
            vz += (16 * (wantZ - zoom) - 8 * vz) * h; zoom += vz * h
            left -= h
        }
    }

    // MARK: Paw prints

    /// The prints on a stretch of this page's road. One for each goal ticked (five paws); from the
    /// fifth trip on they would run into each other, so twenty stand for the whole trip.
    static func prints(_ before: Int, _ from: Double, _ to: Double) -> [Double] {
        guard to > from else { return [] }
        var out: [Double] = []
        for t in max(0, Int(from))...min(per - 1, Int(to)) {
            let n = min(20, max(1, Trip.cost(before + t) / 5))
            for j in 0..<n {
                let q = Double(t) + (Double(j) + 0.5) / Double(n)
                if q > from, q <= to { out.append(q) }
            }
        }
        return out
    }

    // MARK: Mei's pose

    func pose() -> GardenShow.Pose {
        var m = GardenShow.Pose()
        m.size = 0.50
        let away = clamp(high / 60)
        m.shadow = 1 - 0.45 * away
        if way != nil {
            let r = MeiGait.pace(speed), c = sin(.pi * clamp((now - setOff) / (Self.crouch + 0.06)))
            // Down into a crouch, up long as she pushes off, then a small give in the knees at every step.
            let give = cos(4 * .pi * (phase - MeiGait.duty(speed) / 2)) * r * (1 - brake)
            m.sy = 1 - 0.15 * c - 0.045 * give; m.sx = 1 + 0.09 * c + 0.03 * give
            m.eyes = brake > 0.4 && top > 380 ? "Wide" : "Open"; m.mouth = brake > 0.4 ? "O" : r > 0.7 ? "Open" : "W"; m.blush = 0.6
            m.rot = -tilt + (4.5 - 2 * r) * turn(phase) * min(1, speed / 90) * (1 - brake)
        } else { m.rot = -tilt }
        let lead = sin(facing * .pi / 180)
        m.earL = ear * lead - 0.35 * ear * (1 - abs(lead)); m.earR = ear * lead + 0.35 * ear * (1 - abs(lead)); m.tail = swish
        let d = now - landed, w = wobble(d, 2.8, 7, hard)
        m.sy *= 1 - 0.12 * w; m.sx *= 1 + 0.07 * w
        if way == nil {
            m.armRot = 6 * w; m.earL += 7 * w; m.earR -= 7 * w; m.tail += 6 * w
            let c = now - cheered
            if c > 0, c < 2.2 {
                m.arm = "Up"; m.armRot = mix(GardenShow.upFromRest, 12 * turn(c * 2.2), soft(c, 0, 0.18))
                if c > 1.9 { m.armRot = mix(m.armRot, GardenShow.upFromRest, soft(c, 1.9, 2.2)) }
                m.eyes = c < 0.5 ? "Wide" : c < 1.3 ? "Sparkle" : "Happy"; m.mouth = "Open"; m.blush = 1
                let j = abs(sin(.pi * c / 0.42)) * (c < 0.84 ? 1 : 0)
                m.sy *= 1 + 0.05 * j
            } else { idle(&m) }
        }
        let p = now - patted
        if p < 1.4 {
            m.eyes = "Happy"; m.mouth = "W"; m.blush = 1
            m.rot += 4 * turn(p * 1.6) * bump(p, 0, 1.4)
            m.sy *= 1 - 0.07 * wobble(p, 2.6, 5)
        }
        let breath = still ? 0 : 0.010 * turn(now / 3)
        m.sy *= 1 + breath; m.sx *= 1 - breath / 2
        return m
    }
    /// Her legs, her turn and her arms while she runs, stops and comes round again; nil when she just stands.
    func running() -> MeiRunPose? {
        guard way != nil || brake > 0 || facing != 0 || tailSide != 1 else { return nil }
        var r = MeiRunPose()
        r.turn = facing; r.up = upward; r.side = tailSide
        r.legs = way != nil || brake > 0
        let amp = min(1, speed / 90), pace = MeiGait.pace(speed), here = project(pos.x, pos.y), d = way.map { $0.at(gone).way } ?? lastWay
        lastWay = d
        func foot(_ shift: Double, _ out: Double) -> (CGPoint, Double) {
            var f = MeiGait.foot(phase + shift, speed)
            f.along = mix(f.along * amp, out, way == nil ? brake * brake : brake); f.lift *= amp * (1 - brake); f.tip = mix(f.tip * amp, 14, brake)
            guard let a = here, let b = project(pos.x + d.dx * f.along, pos.y + d.dy * f.along, f.lift) else { return (.zero, 0) }
            let k = a.scale * 0.50
            return (P((b.at.x - a.at.x) / k, (b.at.y - a.at.y) / k), f.tip)
        }
        (r.left, r.tipL) = foot(0, 30); (r.right, r.tipR) = foot(0.5, 20)
        let swing = turn(phase) * amp * (1 - brake)
        r.armL = (18 + 26 * pace) * swing - 16 * brake; r.armR = (9 + 12 * pace) * swing + 8 * brake
        return r
    }
    private var lastWay = CGVector(dx: 0, dy: -1)
    /// How much taller she stands on her legs than on her painted feet, in map pixels.
    var stretch: Double { way == nil ? 0 : 3.5 * min(1, speed / 90) * (1 - 0.5 * brake) }
    /// She hops for joy when she gets somewhere.
    var joy: Double { let c = now - cheered; return c > 0 && c < 0.84 ? 44 * abs(sin(.pi * c / 0.42)) : 0 }

    private func idle(_ m: inout GardenShow.Pose) {
        guard !still else { return }
        m.tail += 4 * turn(now / 2.4); m.blush = max(m.blush, 0.45)
        let all = now - rested - 1.4
        guard all > 0 else { return }
        let u = all.truncatingRemainder(dividingBy: 9)
        switch u {
        case 0.6..<1.8: m.eyes = "LookR"
        case 2.2..<3.2: m.eyes = "LookL"
        case 3.9..<4.02, 4.16..<4.28, 7.9..<8.02: m.eyes = "Closed"
        case 5.2..<6.6: m.eyes = "Happy"; m.mouth = "W"
        default: break
        }
        m.rot += 3 * turn((u - 5.2) / 0.9) * bump(u, 5.2, 6.6)
        m.earL += 15 * turn((u - 7.2) / 0.17) * bump(u, 7.2, 7.54)
    }
}

// MARK: - The map on the ground

/// The map's picture in bands, ready to lie down: its sides and its painted sky fade into the ground.
final class JourneyPaper {
    static let band = 305
    private(set) var bands: [Int: [CGImage]] = [:]
    private let queue = DispatchQueue(label: "goj.journey", qos: .userInitiated)

    /// Calls back on the main thread, at once when it is there already.
    func ready(_ page: Int, _ then: @escaping () -> Void) {
        if bands[page] != nil { return then() }
        queue.async {
            let made = Self.make("JourneyMap" + JourneyRoad.maps[page].art)
            DispatchQueue.main.async { self.bands[page] = made; then() }
        }
    }
    private static func make(_ name: String) -> [CGImage] {
        guard let art = UIImage(named: name)?.cgImage else { return [] }
        let w = 1206, h = band + 2, space = CGColorSpaceCreateDeviceRGB()
        let side = [0, 1, 1, 0].map { CGColor(gray: 0, alpha: $0) } as CFArray
        guard let sides = CGGradient(colorsSpace: space, colors: side, locations: [0, 0.045, 0.955, 1]),
              let top = CGGradient(colorsSpace: space, colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 1)] as CFArray, locations: [0, 1]) else { return [] }
        return (0..<(6100 / band)).compactMap { n in
            guard let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
            // The picture's own size may differ from the numbers in `map.txt` by a scale.
            let k = CGFloat(art.width) / CGFloat(w)
            guard let cut = art.cropping(to: CGRect(x: 0, y: CGFloat(n * band) * k, width: CGFloat(art.width), height: CGFloat(h) * k)) else { return nil }
            let tall = CGFloat(cut.height) / k
            g.draw(cut, in: CGRect(x: 0, y: CGFloat(h) - tall, width: CGFloat(w), height: tall))
            g.setBlendMode(.destinationIn)
            g.drawLinearGradient(sides, start: .zero, end: CGPoint(x: w, y: 0), options: [])
            // From 515 to 590 px down the painted hills give way to the real horizon; the last band ends softly too.
            func fade(_ a: CGFloat, _ b: CGFloat) {
                let from = CGFloat(h) - (a - CGFloat(n * band)), to = CGFloat(h) - (b - CGFloat(n * band))
                g.drawLinearGradient(top, start: CGPoint(x: 0, y: from), end: CGPoint(x: 0, y: to), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            if n < 3 { fade(515, 590) }
            if n > 17 { fade(6090, 5930) }
            return g.makeImage()
        }
    }
}

extension JourneyScene {
    /// Lays the bands on the ground. In the same drawing as what stands on them: as a layer of its own
    /// the map slipped a frame behind in fast swipes.
    func ground(_ g: GraphicsContext, _ paper: JourneyPaper) {
        guard let art = paper.bands[world.page] else { return }
        let q = world.lens, a = world.zoom * q.w, half = world.size.width / 2
        for (n, image) in art.enumerated() {
            let top = Double(n * JourneyPaper.band), d = 1 + q.k * a * (world.cy - top)
            // Under the screen's bottom edge (0.56) nothing shows; behind the camera nothing can.
            guard d > 0.5, d - q.k * a * Double(JourneyPaper.band + 2) > 0.06 else { continue }
            var m = CATransform3DIdentity
            m.m11 = a; m.m14 = 0
            m.m21 = -half * q.k * a; m.m22 = (q.c - q.focus * q.k) * a; m.m24 = -q.k * a
            m.m41 = half * d - a * world.cx; m.m42 = q.focus * d - q.c * a * (world.cy - top); m.m44 = d
            var c = g
            c.addFilter(.projectionTransform(ProjectionTransform(m)))
            c.draw(Image(decorative: image, scale: 1), in: CGRect(x: 0, y: 0, width: 1206, height: JourneyPaper.band + 2))
        }
    }
}

// MARK: - Drawing it

struct JourneyScene {
    let world: JourneyWorld

    private struct Light { var top: UInt32, low: UInt32, shade: UInt32, much: Double, dark: Double, glow: UInt32 }
    private var light: Light {
        switch world.part {
        case .morning: return Light(top: 0x7F9BF7, low: 0xD3DDFF, shade: 0xFFE9D6, much: 0.05, dark: 0.05, glow: 0xFFF1DF)
        case .day: return Light(top: 0x7F9BF7, low: 0xCBD7FF, shade: 0x6C8CF5, much: 0.0, dark: 0, glow: 0xFFFFFF)
        case .sunset: return Light(top: 0x7C7AEB, low: 0xE3C6F4, shade: 0x8A6FE6, much: 0.16, dark: 0.4, glow: 0xFFE3D2)
        case .night: return Light(top: 0x3A4DB6, low: 0x7F98F0, shade: 0x2B3C9E, much: 0.46, dark: 1, glow: 0xDDE5FF)
        }
    }
    private func seen(_ p: CGPoint, _ r: Double) -> Bool { p.x > -r && p.x < world.size.width + r && p.y > -r && p.y < world.size.height + r }

    // MARK: Behind the map

    func sky(_ g: GraphicsContext) {
        let l = light, w = world.size.width, h = world.size.height, line = world.lens.sky, k = world.lens.w, t = world.still ? 0 : world.now
        g.fill(Path(CGRect(x: 0, y: 0, width: w, height: line + 2)), with: .linearGradient(Gradient(colors: [Color(hex: l.top), Color(hex: l.low)]), startPoint: .zero, endPoint: P(0, line)))
        if l.dark > 0.9 {
            for n in 0..<34 {
                let r = 0.7 + 1.3 * dice(n, 15), at = P(w * dice(n, 11), line * dice(n, 12))
                g.fill(Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.35 + 0.45 * dice(n, 13) * (0.6 + 0.4 * sin(t * (0.8 + dice(n, 14)) + Double(n))))))
            }
        }
        let slide = (603 - world.cx) * 0.03
        GardenArt.glow(g, P(w * 0.74 + slide, line - 4), 150 * k, [(Color(hex: l.glow).opacity(0.65), 0), (Color(hex: l.glow).opacity(0.18), 0.5), (Color(hex: l.glow).opacity(0), 1)])
        if l.dark > 0.3 || world.part == .morning {
            let r = 17 * k
            g.fill(Path(ellipseIn: CGRect(x: w * 0.74 + slide - r, y: line - 20 * k - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: l.glow).opacity(0.95)))
        }
        for (n, y, s) in [(0, 0.30, 118.0), (1, 0.62, 86), (2, 0.80, 142), (3, 0.47, 70)] {
            let wrap = w + 260
            var x = (Double(n) * 163 + t * (2.4 + Double(n)) + (603 - world.cx) * (0.02 + 0.015 * Double(n))).truncatingRemainder(dividingBy: wrap)
            if x < 0 { x += wrap }
            var c = g
            c.opacity *= 0.62 - 0.3 * l.dark
            c.translateBy(x: x - 130, y: line * y + 14)
            c.scaleBy(x: s * k / 300, y: s * k / 300)
            c.fill(GardenArt.cloud, with: .linearGradient(Gradient(colors: [.white.opacity(0.95), .white.opacity(0.35)]), startPoint: P(0, -105), endPoint: .zero))
        }
        // The ground, and far hills standing on its edge.
        let ground = Color(hex: world.road.ground)
        g.fill(Path(CGRect(x: 0, y: line, width: w, height: h - line)), with: .color(ground))
        for (n, up, long) in [(0, 26.0, 74.0), (1, 15, 47)] {
            var p = Path(); p.move(to: P(0, line + 3))
            for i in 0...40 {
                let x = w * Double(i) / 40, a = (x - (603 - world.cx) * (0.05 + 0.04 * Double(n))) / (long * k)
                p.addLine(to: P(x, line + 2 - up * k * (0.45 + 0.35 * sin(a + Double(n) * 2) + 0.2 * sin(a * 1.9 + 1))))
            }
            p.addLine(to: P(w, line + 3)); p.closeSubpath()
            g.fill(p, with: .color(ground.opacity(n == 0 ? 0.5 : 0.85)))
        }
    }

    // MARK: On the map

    private static let paw = SoftPaw().path(in: CGRect(x: -0.5, y: -0.5, width: 1, height: 1))

    func draw(_ g: GraphicsContext) {
        let l = light, w = world.size.width, h = world.size.height, line = world.lens.sky, road = world.road
        // The hour's shade on the ground, and the haze far away.
        if l.much > 0 { g.fill(Path(CGRect(x: 0, y: line, width: w, height: h - line)), with: .color(Color(hex: l.shade).opacity(l.much))) }
        let haze = Color(hex: l.low)
        g.fill(Path(CGRect(x: 0, y: line, width: w, height: 0.24 * h)), with: .linearGradient(Gradient(stops: [.init(color: haze.opacity(0.95), location: 0), .init(color: haze.opacity(0.42), location: 0.3), .init(color: haze.opacity(0), location: 1)]), startPoint: P(0, line), endPoint: P(0, line + 0.24 * h)))

        prints(g)
        for t in 0..<JourneyWorld.per { for d in 0..<Trip.dots where world.isLit(world.before + t, d) { dot(g, t, d) } }

        // Far to near: the places, the little trees beyond the map's edge, and Mei between them.
        enum Thing { case stop(Int), mei, bush(Double, Double, Int) }
        var things: [(y: Double, thing: Thing)] = road.stops.indices.map { (road.stops[$0].y, .stop($0)) }
        if world.meiIsHere { things.append((world.pos.y, .mei)) }
        for n in 0..<74 {
            let side = n % 2 == 0 ? -1.0 : 1, x = 603 + side * (700 + 900 * dice(n, 31)), y = 300 + 80 * Double(n) + 60 * dice(n, 32)
            things.append((y, .bush(x, y, n)))
        }
        // Past the last place the land goes on as woods, all the way to the horizon.
        for n in 100..<190 {
            let k = Double(n - 100) / 90, y = 330 - 5200 * k * k - 60 * dice(n, 34), wide = 1500 + 4200 * k
            things.append((y, .bush(603 + wide * 2 * (dice(n, 35) - 0.5), y, n)))
        }
        for t in things.sorted(by: { $0.y < $1.y }) {
            switch t.thing {
            case .stop(let i): stop(g, i, l)
            case .mei: mei(g, l)
            case .bush(let x, let y, let n): bush(g, x, y, n)
            }
        }
        // The bushes at the map's end stand in front, never higher than the screen's bottom edge.
        if let p = world.project(603, 6120) {
            let wide = max(w * 1.08, 1290 * p.scale), foot = max(p.at.y, h + 2)
            if foot - wide * 0.2 < h { g.draw(Image("JourneyFront" + road.art), in: CGRect(x: min(0, max(w - wide, p.at.x - wide / 2)), y: foot - wide * 0.2, width: wide, height: wide * 0.2)) }
        }
        bits(g)
        if l.dark > 0.3 { fireflies(g, l) }
        nextName(g)
        label(g)
        if world.veil > 0 { g.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0xE8EDFE).opacity(QE.inOutSine(world.veil)))) }
    }

    /// One print for each goal: gold, and the ones just earned glow as they are stamped.
    private func prints(_ g: GraphicsContext) {
        guard world.meiIsHere || world.shown > 0 else { return }
        for (n, q) in JourneyWorld.prints(world.before, 0, world.shown).enumerated() {
            let r = world.road.point(q), side = n % 2 == 0 ? 1.0 : -1
            guard let p = world.project(r.at.x - r.way.dy * 15 * side, r.at.y + r.way.dx * 15 * side), p.scale > 0.12, seen(p.at, 20) else { continue }
            // Under a place there is a clearing, not a road.
            guard abs(q - q.rounded()) > 0.05 else { continue }
            let new = world.stamped.first { abs($0.q - q) < 1e-6 }?.at, age = new.map { world.now - $0 } ?? 99
            guard age >= 0 else { continue }
            let pop = age < 1 ? 1 + 0.9 * exp(-7 * age) * cos(12 * age) : 1, s = 31 * p.scale * pop
            var c = g
            c.opacity *= clamp((p.scale - 0.12) / 0.08) * (new == nil ? 0.55 : 1)
            c.translateBy(x: p.at.x, y: p.at.y)
            if age < 1.2 { GardenArt.glow(c, .zero, 40 * p.scale * (1 + age), [(Color(hex: 0xFFE2A6).opacity(0.9 * (1 - age / 1.2)), 0), (Color(hex: 0xFFE2A6).opacity(0), 1)], flat: 0.7) }
            c.scaleBy(x: 1, y: 0.78)
            c.rotate(by: .radians(atan2(r.way.dy, r.way.dx) + .pi / 2))
            c.scaleBy(x: s, y: s)
            c.fill(Self.paw, with: .color(Theme.paw))
        }
    }

    private func dot(_ g: GraphicsContext, _ t: Int, _ d: Int) {
        let at = world.road.dots[t][d], id = (world.before + t) * Trip.dots + d
        guard let p = world.project(at.x, at.y), p.scale > 0.09, seen(p.at, 30) else { return }
        let age = world.lit[id].map { world.now - $0 } ?? 99, on = world.told?.find == id
        let r = 21 * p.scale * (age < 1 ? 1 + 0.7 * exp(-6 * age) * cos(11 * age) : 1) * (on ? 1.3 : 1)
        if age < 1.4 || on { GardenArt.glow(g, p.at, 70 * p.scale, [(Color(hex: 0xFFE2A6).opacity(on ? 0.8 : 0.9 * (1 - age / 1.4)), 0), (Color(hex: 0xFFE2A6).opacity(0), 1)], flat: 0.75) }
        // A thick gold button lying on the road.
        g.fill(Path(ellipseIn: CGRect(x: p.at.x - r, y: p.at.y - r * 0.76 + 5 * p.scale, width: 2 * r, height: 1.52 * r)), with: .color(Color(hex: 0xE2952A)))
        let top = CGRect(x: p.at.x - r, y: p.at.y - r * 0.76, width: 2 * r, height: 1.52 * r)
        g.fill(Path(ellipseIn: top), with: .color(Theme.paw))
        g.stroke(Path(ellipseIn: top.insetBy(dx: r * 0.1, dy: r * 0.08)), with: .color(.white), lineWidth: max(0.8, 5 * p.scale))
    }

    // MARK: The places

    private func stop(_ g: GraphicsContext, _ i: Int, _ l: Light) {
        let s = world.road.stops[i], place = world.before + i, t = world.now
        guard let p = world.project(s.x, s.y), p.scale > 0.035, p.at.x > -200, p.at.x < world.size.width + 200, p.at.y < world.size.height + 330 * p.scale else { return }
        let popAt = world.popped[i], pop = popAt.map { t - $0 }
        let walking = world.meiIsHere && Double(i) > world.shown + 1e-6
        let open = i == 0 || (place <= world.state.trips && !(walking || (pop ?? 1) < 0))
        let next = !open && place == world.nextPlace
        let S = JourneyWorld.sticker * p.scale * (open ? 1 : next ? 0.86 : 0.70)
        let bob = world.still ? 0 : sin(t / (4.4 + Double(i % 3) * 0.8) * 2 * .pi) * 5 * p.scale
        var c = g
        c.opacity *= clamp((p.scale - 0.035) / 0.05) * (open || next ? 1 : 0.8)
        GardenArt.glow(c, P(p.at.x, p.at.y + 6 * p.scale), S * 0.5, [(Color(hex: 0x2A3A8C).opacity(0.30), 0), (Color(hex: 0x2A3A8C).opacity(0), 1)], flat: 0.42)
        if open, l.dark > 0.3 { GardenArt.glow(c, P(p.at.x, p.at.y - S * 0.35), S * 0.85, [(Color(hex: 0xFFEFD0).opacity(0.42 * l.dark), 0), (Color(hex: 0xFFEFD0).opacity(0), 1)]) }
        // It unfolds from the page like in a pop-up book.
        var up = 1.0, broad = 1.0, tilt = 0.0
        if let pop, pop < 2.5 { up = max(0.02, spring(pop, 1.9, 4.6)); broad = mix(0.7, 1, spring(pop, 2.3, 6)) }
        if let k = world.kicked[place] { let a = t - k; up *= 1 - 0.16 * wobble(a, 2.6, 4.6); broad *= 1 + 0.10 * wobble(a, 2.6, 4.6); if !open { tilt = 7 * wobble(a, 4, 4) } }
        c.translateBy(x: p.at.x, y: p.at.y + bob * (open ? 1 : 1.6) + S * 0.13)
        c.rotate(by: .degrees(tilt))
        c.scaleBy(x: S * broad, y: S * up)
        // From here the picture is one wide, standing on its bottom edge's middle.
        let art = CGRect(x: -0.5, y: -0.93, width: 1, height: 1)
        if open {
            c.draw(Image(i == 0 ? world.road.start : "Stop" + Souvenir.all[place - 1].place.replacingOccurrences(of: " ", with: "")), in: art)
            if S > 46, !world.still {
                var a = c
                a.translateBy(x: -0.5, y: -0.93)
                PlaceLife.draw(a, place: i == 0 ? (world.page == 0 ? 0 : 21) : place, t: t + Double(i) * 3.7, dark: l.dark)
            }
            if place > world.state.cards, i > 0 { gift(g, P(p.at.x + S * 0.36, p.at.y - S * 0.62 + bob), S) }
        } else {
            c.draw(Image("StopLocked"), in: art)
            if next, place <= Souvenir.all.count { flag(g, p.at, S, bob) }
        }
        // The cloud that was over it, bursting.
        if let pop, pop < 0.7 {
            for n in 0..<9 {
                let a = 2 * Double.pi * Double(n) / 9, k = QE.outCubic(clamp((pop + 0.1) / 0.75)), r = S * (0.20 - 0.12 * k)
                g.fill(Path(ellipseIn: CGRect(x: p.at.x + cos(a) * S * 0.62 * k - r, y: p.at.y - S * 0.3 + sin(a) * S * 0.42 * k - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0xE7E0FF).opacity(1 - k)))
            }
        }
    }
    private func gift(_ g: GraphicsContext, _ at: CGPoint, _ S: Double) {
        let u = world.still ? 0 : world.now.truncatingRemainder(dividingBy: 2.4), r = max(13, S * 0.15)
        var c = g
        c.translateBy(x: at.x, y: at.y)
        c.rotate(by: .degrees(9 * turn(u * 5) * bump(u, 1.5, 2.2)))
        c.fill(Path(ellipseIn: CGRect(x: -r, y: -r + 2, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0x2B2F7A).opacity(0.22)))
        c.fill(Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)), with: .color(.white))
        c.draw(Image("icon-gift"), in: CGRect(x: -r * 0.62, y: -r * 0.62, width: r * 1.24, height: r * 1.24))
    }
    private func flag(_ g: GraphicsContext, _ at: CGPoint, _ S: Double, _ bob: Double) {
        let s = world.still ? 0 : cos(world.now / 3.6 * 2 * .pi), w = S * 0.46
        var c = g
        c.translateBy(x: at.x + S * 0.14, y: at.y - S * 0.44 + bob)
        c.rotate(by: .degrees(1 - 4 * s))
        c.draw(Image("JourneyFlag"), in: CGRect(x: 0, y: -w * 1.2, width: w, height: w * 1.2))
    }
    /// The next stop's name: under it, or over its flag when Mei stands there. In front of everything.
    private func nextName(_ g: GraphicsContext) {
        let place = world.nextPlace, i = place - world.before
        guard (1...JourneyWorld.per).contains(i), place <= Souvenir.all.count, world.popped[i] == nil,
              let p = world.project(world.road.stops[i].x, world.road.stops[i].y), p.scale > 0.16 else { return }
        let S = JourneyWorld.sticker * p.scale * 0.86, at = p.at
        var y = at.y + S * 0.13 + 16
        if world.meiIsHere, let m = world.project(world.pos.x, world.pos.y) {
            let head = m.at.y - 262 * m.scale, by = abs(m.at.x - at.x) < 74 + 80 * m.scale
            if by, m.at.y > y - 12, head < y + 12 { y = min(at.y - S * 0.99 - 12, head - 14) }
        }
        pill(g, Souvenir.all[place - 1].place, P(at.x, y), 13, clamp((p.scale - 0.16) / 0.06))
    }
    private func pill(_ g: GraphicsContext, _ words: String, _ at: CGPoint, _ size: Double, _ a: Double, _ s: Double = 1) {
        let text = g.resolve(Text(words).font(Theme.font(size, .heavy, scales: false)).foregroundColor(Theme.ink)), m = text.measure(in: CGSize(width: 360, height: 60))
        let half = m.width / 2 + size * 0.85, x = clamp(at.x, half + 8, max(half + 8, world.size.width - half - 8))
        var c = g
        c.opacity *= a
        c.translateBy(x: x, y: at.y)
        c.scaleBy(x: s, y: s)
        let r = CGRect(x: -half, y: -m.height / 2 - size * 0.32, width: 2 * half, height: m.height + size * 0.64)
        c.fill(Path(roundedRect: r.offsetBy(dx: 0, dy: 2.5), cornerRadius: r.height / 2), with: .color(Color(hex: 0x2B2F7A).opacity(0.16)))
        c.fill(Path(roundedRect: r, cornerRadius: r.height / 2), with: .color(.white))
        c.draw(text, at: .zero)
    }

    /// What was found, on a pill over its dot, at the nearest place that covers neither Mei nor a stop.
    private func label(_ g: GraphicsContext) {
        guard let told = world.told, told.find / Trip.dots - world.before >= 0, told.find / Trip.dots - world.before < JourneyWorld.per else { return }
        let trip = told.find / Trip.dots, d = told.find % Trip.dots, at = world.road.dots[trip - world.before][d]
        guard let p = world.project(at.x, at.y), p.scale > 0.13 else { return }
        let thing = RoadFind(trip: trip, dot: d).thing, half = Double(thing.count) * 4.1 + 14
        var taken = world.road.stops.compactMap { s -> CGRect? in
            guard let q = world.project(s.x, s.y) else { return nil }
            let w = 230 * q.scale
            return CGRect(x: q.at.x - w / 2, y: q.at.y - w * 0.85, width: w, height: w * 1.1)
        }
        if world.meiIsHere, let m = world.project(world.pos.x, world.pos.y) { taken.append(CGRect(x: m.at.x - 72 * m.scale, y: m.at.y - 250 * m.scale, width: 144 * m.scale, height: 258 * m.scale)) }
        let tries = [-30.0, 30, -48, 48, -70, 70, -95, 95].flatMap { y in [0.0, 40, -40, 80, -80].map { P(clamp(p.at.x + $0, half + 8, max(half + 8, world.size.width - half - 8)), p.at.y + y) } }
        let place = tries.first { c in !taken.contains { $0.intersects(CGRect(x: c.x - half, y: c.y - 15, width: 2 * half, height: 30)) } } ?? P(p.at.x, p.at.y - 34)
        pill(g, thing.prefix(1).uppercased() + thing.dropFirst(), place, 14, clamp((world.now - told.at) / 0.12 + (world.still ? 1 : 0)), world.still ? 1 : mix(0.6, 1, spring(world.now - told.at, 2.2, 7)))
    }

    /// Little round trees (or reeds and islets at sea) beyond the map, so the land goes on.
    private func bush(_ g: GraphicsContext, _ x: Double, _ y: Double, _ n: Int) {
        guard let p = world.project(x, y), p.scale > 0.018, seen(p.at, 160 * p.scale) else { return }
        let s = p.scale * (0.75 + 0.6 * dice(n, 33)), sway = world.still ? 0 : 2 * sin(world.now * 0.9 + Double(n))
        var c = g
        c.opacity *= clamp((p.scale - 0.018) / 0.05) * 0.92
        c.translateBy(x: p.at.x, y: p.at.y)
        c.scaleBy(x: s, y: s)
        func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ colour: UInt32) { c.fill(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)), with: .color(Color(hex: colour))) }
        if world.page == 1 {
            oval(0, 0, 210, 70, 0x7FA8F2); oval(0, -6, 180, 54, n % 3 == 0 ? 0xF6E0B4 : 0xA5DDB4)
            if n % 3 == 0 { return }
        } else { oval(0, 2, 120, 26, 0x7F94EA) }
        c.fill(Path(CGRect(x: -7, y: -58, width: 14, height: 58)), with: .color(Color(hex: 0xA78BD0)))
        c.rotate(by: .degrees(sway))
        let tint: [UInt32] = world.page == 1 ? [0x93D3A6, 0xF3B9D3, 0x86C9B4] : [0xF1B4D4, 0xB9A6EE, 0x9FD3C4]
        oval(0, -98, 124, 108, tint[n % 3])
        c.fill(Path(ellipseIn: CGRect(x: -38, y: -136, width: 34, height: 24)), with: .color(.white.opacity(0.35)))
    }

    // MARK: Mei and what flies about

    private func mei(_ g: GraphicsContext, _ l: Light) {
        guard let p = world.project(world.pos.x, world.pos.y) else { return }
        var m = world.pose()
        m.size *= p.scale; m.x = p.at.x; m.shadowY = p.at.y; m.y = p.at.y - (world.high + world.stretch + world.joy) * p.scale
        // What holds her on the ground: dark and small under a foot, paler as she leaves it.
        let air = clamp((world.high + world.joy) / 60), wide = 118 * p.scale * (1 - 0.25 * air)
        g.fill(Path(ellipseIn: CGRect(x: p.at.x - wide / 2, y: p.at.y - wide * 0.10, width: wide, height: wide * 0.20)), with: .color(Color(hex: 0x3C50B8).opacity(0.30 * (1 - 0.6 * air))))
        if let run = world.running() { return MeiRunner.draw(g, m, run, coat: world.coat, wear: world.wear, cool: 1.3 * l.dark) }
        GardenArt.mei(g, m, coat: world.coat, wear: world.wear, light: .zero, cool: 1.3 * l.dark)
    }
    private static let petals: [UInt32] = [0x4F6FE8, 0xFFFFFF, 0x9DB3FA, 0xE8EDFE]
    private func bits(_ g: GraphicsContext) {
        for b in world.bits {
            guard let p = world.project(b.x, b.y, b.h), p.scale > 0.05 else { continue }
            let k = b.age / b.life, r = b.size * p.scale
            var c = g
            c.translateBy(x: p.at.x, y: p.at.y)
            switch b.kind {
            case .spark:
                let q = r * (1 - k)
                GardenArt.glow(c, .zero, q * 3, [(Color(hex: 0xFFE2A6).opacity(0.7), 0), (Color(hex: 0xFFE2A6).opacity(0), 1)])
                c.fill(Path(ellipseIn: CGRect(x: -q, y: -q, width: 2 * q, height: 2 * q)), with: .color(b.colour == 0 ? Theme.paw : .white))
            case .heart:
                let q = QE.outBack(clamp(b.age / 0.22), 2) * r
                c.opacity *= 1 - QE.seg(k, 0.55, 1)
                c.draw(Image("FlowerLove"), in: CGRect(x: -q, y: -q, width: 2 * q, height: 2 * q))
            case .dust:
                let q = r * (0.6 + 0.8 * QE.outCubic(k))
                c.fill(Path(ellipseIn: CGRect(x: -q, y: -q * 0.8, width: 2 * q, height: 1.6 * q)), with: .color(.white.opacity(0.5 * (1 - k))))
            case .paper:
                c.opacity *= 1 - QE.seg(k, 0.75, 1)
                c.rotate(by: .radians(b.turn + b.age * 3))
                c.scaleBy(x: 1, y: 0.25 + 0.75 * abs(cos(b.age * 6 + b.turn)))
                c.fill(Path(roundedRect: CGRect(x: -r * 0.8, y: -r * 0.5, width: 1.6 * r, height: r), cornerRadius: r * 0.25), with: .color(Color(hex: Self.petals[b.colour])))
            }
        }
    }
    private func fireflies(_ g: GraphicsContext, _ l: Light) {
        guard !world.still else { return }
        for n in 0..<16 {
            let x = 603 + 1100 * (dice(n, 41) - 0.5) + 60 * sin(world.now * 0.5 + Double(n)), y = world.cy + 420 - 1500 * frac(dice(n, 42) + world.cy / 1500)
            guard let p = world.project(x, y, 60 + 90 * dice(n, 43) + 30 * sin(world.now + Double(n))), seen(p.at, 10) else { continue }
            let a = l.dark * max(0, sin(world.now * (0.8 + dice(n, 44)) + Double(n) * 2)) * 0.9, r = 7 * p.scale
            GardenArt.glow(g, p.at, r * 5, [(Color(hex: 0xFFF0D2).opacity(0.5 * a), 0), (Color(hex: 0xFFF0D2).opacity(0), 1)])
            g.fill(Path(ellipseIn: CGRect(x: p.at.x - r, y: p.at.y - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0xFFF6E4).opacity(a)))
        }
    }
}

// MARK: - What lives in each place

/// Small life drawn over the stickers: a beam that turns, balloons that rise, snow that falls. All in
/// the sticker's own square (0 to 1), a function of time.
enum PlaceLife {
    private static func at(_ x: Double, _ y: Double) -> CGPoint { P(x / 294, (y - 6) / 294) }

    static func draw(_ g: GraphicsContext, place: Int, t: Double, dark: Double) {
        switch place {
        case 0: glow(g, [at(122, 147), at(245, 145)], 0.11, t, 0.5 + 0.4 * dark); rise(g, at(150, 60), t, 3, 0.05, 0.26, .heart)
        case 1: rise(g, at(107, 118), t, 3, 0.10, 0.24, .puff); rise(g, at(208, 146), t + 2, 2, 0.05, 0.2, .puff)
        case 2: glint(g, [at(73, 110), at(104, 64), at(183, 62), at(220, 97), at(140, 91), at(55, 152), at(240, 150)], t, 0.055); glow(g, [at(147, 172)], 0.17, t, 0.7)
        case 3: sweep(g, at(147, 188), 0.27, t); glint(g, [at(58, 98), at(232, 79), at(120, 195), at(180, 200)], t, 0.045)
        case 4: fall(g, t, 12, [0xFFFFFF, 0xDCE6FF], snow: true)
        case 5: glow(g, [at(200, 87)], 0.22, t * 0.6, 0.8); glint(g, [at(86, 98), at(134, 73), at(245, 134), at(110, 165)], t, 0.05)
        case 6: glow(g, [at(92, 156), at(130, 158), at(177, 158), at(208, 152)], 0.10, t, 0.85)
        case 7: rise(g, at(196, 150), t, 6, 0.08, 0.42, .bubble); rise(g, at(100, 175), t + 1, 3, 0.05, 0.3, .bubble)
        case 8: glint(g, [at(130, 133), at(171, 146), at(68, 118), at(225, 104), at(98, 200), at(200, 203)], t, 0.055)
        case 9: pinwheel(g, at(97, 137), 0.082, t); pinwheel(g, at(183, 152), 0.060, t * 1.35 + 1); drift(g, t)
        case 10: aurora(g, t); glint(g, [at(86, 170), at(196, 168), at(153, 146), at(55, 152), at(244, 158)], t, 0.05)
        case 11: beam(g, at(134, 78), t, 0.5 + 0.5 * dark)
        case 12: bees(g, [at(181, 85), at(112, 107), at(228, 137)], t)
        case 13: rise(g, at(203, 146), t, 5, 0.05, 0.36, .puff); rise(g, at(223, 166), t + 1, 3, 0.03, 0.18, .puff)
        case 14: flies(g, t)
        case 15: fall(g, t, 6, [0x8FD0A5, 0xB6E3C0], snow: false)
        case 16: glint(g, [at(27, 160), at(60, 185), at(182, 150), at(150, 185), at(104, 156)], t, 0.06); glow(g, [at(104, 160)], 0.16, t, 0.6)
        case 17: fall(g, t, 9, [0xFFC4DA, 0xFFE0EC], snow: false)
        case 18: rise(g, at(120, 175), t, 4, 0.10, 0.34, .puff); rise(g, at(170, 178), t + 1.4, 4, 0.08, 0.30, .puff); fall(g, t, 5, [0xFFFFFF], snow: true)
        case 19: balloons(g, t)
        case 20: sparks(g, t); glint(g, [at(55, 100), at(244, 78), at(232, 127), at(147, 62)], t, 0.05)
        default: glint(g, [at(58, 98), at(240, 110), at(80, 205), at(200, 205)], t, 0.045)
        }
    }

    private enum Rise { case puff, bubble, heart }
    private static func rise(_ g: GraphicsContext, _ from: CGPoint, _ t: Double, _ count: Int, _ wide: Double, _ high: Double, _ kind: Rise) {
        for n in 0..<count {
            let life = 3.2 + 1.4 * dice(n, 51), k = frac(t / life + Double(n) / Double(count)), a = bump(k, 0, 1)
            let x = from.x + wide * (sin(k * 5 + Double(n) * 2) * 0.6 + dice(n, 52) - 0.5), y = from.y - high * k, r = (0.014 + 0.018 * dice(n, 53)) * (kind == .puff ? 1 + 1.3 * k : 1), box = CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)
            switch kind {
            case .puff: g.fill(Path(ellipseIn: box), with: .color(.white.opacity(0.85 * a)))
            case .bubble:
                g.fill(Path(ellipseIn: box), with: .color(Color(hex: 0xCDEBFF).opacity(0.55 * a)))
                g.stroke(Path(ellipseIn: box), with: .color(.white.opacity(0.95 * a)), lineWidth: 0.006)
            case .heart:
                var c = g; c.opacity *= a
                c.draw(Image("FlowerLove"), in: box.insetBy(dx: -r * 0.7, dy: -r * 0.7))
            }
        }
    }
    private static func glint(_ g: GraphicsContext, _ at: [CGPoint], _ t: Double, _ r: Double) {
        for (n, p) in at.enumerated() {
            let k = bump(frac(t / 2.9 + dice(n, 54)), 0, 0.34), s = r * k
            guard k > 0.02 else { continue }
            var star = Path()
            for i in 0..<8 { let a = Double(i) * .pi / 4, q = i % 2 == 0 ? s : s * 0.24, c = P(p.x + sin(a) * q, p.y - cos(a) * q); if i == 0 { star.move(to: c) } else { star.addLine(to: c) } }
            star.closeSubpath()
            GardenArt.glow(g, p, s * 1.5, [(.white.opacity(0.7 * k), 0), (.white.opacity(0), 1)])
            g.fill(star, with: .color(.white))
        }
    }
    private static func glow(_ g: GraphicsContext, _ at: [CGPoint], _ r: Double, _ t: Double, _ much: Double) {
        for (n, p) in at.enumerated() {
            let a = much * (0.55 + 0.45 * sin(t * 1.7 + Double(n) * 1.9))
            GardenArt.glow(g, p, r, [(Color(hex: 0xFFF0B8).opacity(a), 0), (Color(hex: 0xFFE39A).opacity(0.4 * a), 0.45), (Color(hex: 0xFFE39A).opacity(0), 1)])
        }
    }
    private static func fall(_ g: GraphicsContext, _ t: Double, _ count: Int, _ colours: [UInt32], snow: Bool) {
        for n in 0..<count {
            let k = frac(t / (4 + 2 * dice(n, 55)) + dice(n, 56)), x = 0.14 + 0.72 * dice(n, 57) + 0.05 * sin(k * 7 + Double(n)), y = 0.16 + 0.56 * k, r = snow ? 0.010 + 0.007 * dice(n, 58) : 0.018, a = min(1, 5 * k) * min(1, 6 * (1 - k))
            var c = g
            c.translateBy(x: x, y: y)
            if !snow { c.rotate(by: .radians(t * 1.6 + Double(n) * 2)); c.scaleBy(x: 1, y: 0.55) }
            if snow { c.fill(Path(ellipseIn: CGRect(x: -r * 1.35, y: -r * 1.35, width: 2.7 * r, height: 2.7 * r)), with: .color(Color(hex: 0x8EA2F2).opacity(0.5 * a))) }
            c.fill(Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: colours[n % colours.count]).opacity(a)))
        }
    }
    /// A light running over the rainbow.
    private static func sweep(_ g: GraphicsContext, _ c: CGPoint, _ r: Double, _ t: Double) {
        let k = frac(t / 4.2) * 1.5
        guard k < 1 else { return }
        for n in 0..<7 {
            let a = Double.pi * (1 - clamp(k - Double(n) * 0.025)), p = P(c.x + cos(a) * r, c.y - 0.01 - sin(a) * r * 1.02)
            GardenArt.glow(g, p, 0.085, [(.white.opacity(0.42 * (1 - Double(n) / 7) * bump(k, 0, 1)), 0), (.white.opacity(0), 1)])
        }
    }
    private static func pinwheel(_ g: GraphicsContext, _ at: CGPoint, _ r: Double, _ t: Double) {
        var c = g
        c.translateBy(x: at.x, y: at.y)
        c.fill(Path(ellipseIn: CGRect(x: -r * 1.05, y: -r * 1.05, width: 2.1 * r, height: 2.1 * r)), with: .color(.white))
        c.rotate(by: .radians(t * 2.4 + 0.8 * sin(t * 0.9)))
        for colour in [0xF08A9B, 0xF2C14E, 0x6FC39A, 0x6C8CF5] as [UInt32] {
            var p = Path(); p.move(to: .zero); p.addQuadCurve(to: P(0, -r), control: P(r * 0.75, -r * 0.75)); p.closeSubpath()
            c.fill(p, with: .color(Color(hex: colour)))
            c.stroke(p, with: .color(Color(hex: 0x1E2147)), lineWidth: 0.007)
            c.rotate(by: .degrees(90))
        }
        c.fill(Path(ellipseIn: CGRect(x: -r * 0.14, y: -r * 0.14, width: 0.28 * r, height: 0.28 * r)), with: .color(Color(hex: 0x1E2147)))
    }
    private static func drift(_ g: GraphicsContext, _ t: Double) {
        for n in 0..<4 {
            let k = frac(t / (2.6 + dice(n, 61)) + dice(n, 62)), y = 0.30 + 0.34 * dice(n, 63), x = 0.05 + 0.9 * k
            var p = Path(); p.move(to: P(x, y)); p.addQuadCurve(to: P(x + 0.13, y - 0.01), control: P(x + 0.06, y - 0.035))
            g.stroke(p, with: .color(.white.opacity(0.9 * bump(k, 0, 1))), style: StrokeStyle(lineWidth: 0.012, lineCap: .round))
        }
    }
    private static func aurora(_ g: GraphicsContext, _ t: Double) {
        for (n, y, colour) in [(0, 0.27, 0xA8F5D2), (1, 0.34, 0xD0C0FF), (2, 0.42, 0xB4ECFF)] as [(Int, Double, UInt32)] {
            let k = frac(t / 5 + Double(n) * 0.33)
            GardenArt.glow(g, P(0.16 + 0.68 * k, y + 0.015 * sin(k * 9)), 0.17, [(Color(hex: colour).opacity(0.95 * bump(k, 0, 1)), 0), (Color(hex: colour).opacity(0), 1)], flat: 0.42)
        }
    }
    /// The lamp turns: the beam is broad when it points at you.
    private static func beam(_ g: GraphicsContext, _ at: CGPoint, _ t: Double, _ much: Double) {
        for side in [0.0, .pi] {
            let a = t * 1.1 + side, x = cos(a), toYou = 0.5 + 0.5 * sin(a), l = 0.78 * abs(x), w = 0.05 + 0.13 * toYou
            guard l > 0.06 else { continue }
            var p = Path(); p.move(to: P(at.x, at.y - 0.018)); p.addLine(to: P(at.x + l * (x < 0 ? -1 : 1), at.y - w)); p.addLine(to: P(at.x + l * (x < 0 ? -1 : 1), at.y + w)); p.addLine(to: P(at.x, at.y + 0.018)); p.closeSubpath()
            g.fill(p, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF0B8).opacity(0.85 * much), Color(hex: 0xFFF0B8).opacity(0)]), startPoint: at, endPoint: P(at.x + l * (x < 0 ? -1 : 1), at.y)))
        }
        GardenArt.glow(g, at, 0.10 + 0.10 * pow(max(0, sin(t * 1.1)), 4), [(Color(hex: 0xFFF6D8), 0), (Color(hex: 0xFFE39A).opacity(0.5), 0.4), (Color(hex: 0xFFE39A).opacity(0), 1)])
    }
    private static func bees(_ g: GraphicsContext, _ at: [CGPoint], _ t: Double) {
        for (n, p) in at.enumerated() {
            let a = t * (1.3 + 0.3 * Double(n)) + Double(n) * 2, c = P(p.x + 0.115 * cos(a), p.y + 0.06 * sin(a * 1.7)), flap = abs(sin(t * 22 + Double(n)))
            for s in [-1.0, 1] { g.fill(Path(ellipseIn: CGRect(x: c.x + s * 0.009 - 0.010, y: c.y - 0.034, width: 0.020, height: 0.012 + 0.014 * flap)), with: .color(.white.opacity(0.95))) }
            let body = Path(ellipseIn: CGRect(x: c.x - 0.020, y: c.y - 0.014, width: 0.040, height: 0.028))
            g.fill(body, with: .color(Color(hex: 0xFFC84A))); g.stroke(body, with: .color(Color(hex: 0x1E2147)), lineWidth: 0.006)
            g.fill(Path(CGRect(x: c.x - 0.003, y: c.y - 0.013, width: 0.007, height: 0.026)), with: .color(Color(hex: 0x1E2147)))
        }
    }
    private static func flies(_ g: GraphicsContext, _ t: Double) {
        for n in 0..<9 {
            let p = P(0.5 + 0.36 * sin(t * (0.21 + 0.1 * dice(n, 64)) + Double(n) * 2.1), 0.42 + 0.17 * cos(t * (0.3 + 0.1 * dice(n, 65)) + Double(n))), a = pow(max(0, sin(t * (1.1 + dice(n, 66)) + Double(n) * 1.7)), 0.7)
            GardenArt.glow(g, p, 0.07, [(Color(hex: 0xFFF0A0).opacity(0.9 * a), 0), (Color(hex: 0xFFE98A).opacity(0), 1)])
            g.fill(Path(ellipseIn: CGRect(x: p.x - 0.011, y: p.y - 0.011, width: 0.022, height: 0.022)), with: .color(Color(hex: 0xFFFBE0).opacity(a)))
        }
    }
    private static func balloons(_ g: GraphicsContext, _ t: Double) {
        for (n, x, colour) in [(0, 0.30, 0xF3A29A), (1, 0.70, 0x8E9CF2), (2, 0.52, 0xF6C96B)] as [(Int, Double, UInt32)] {
            let k = frac(t / 9 + Double(n) / 3), s = 0.055 * (1 - 0.35 * k), c = P(x + 0.10 * sin(k * 5 + Double(n)), 0.52 - 0.72 * k), a = min(1, 6 * k) * min(1, 4 * (1 - k))
            var b = g
            b.opacity *= a
            b.translateBy(x: c.x, y: c.y); b.rotate(by: .degrees(5 * sin(t + Double(n))))
            var top = Path(); top.move(to: P(-s * 0.32, s * 1.25)); top.addCurve(to: P(0, -s), control1: P(-s * 1.35, s * 0.4), control2: P(-s * 1.05, -s)); top.addCurve(to: P(s * 0.32, s * 1.25), control1: P(s * 1.05, -s), control2: P(s * 1.35, s * 0.4)); top.closeSubpath()
            b.fill(top, with: .color(Color(hex: colour)))
            b.fill(Path(ellipseIn: CGRect(x: -s * 0.28, y: -s, width: s * 0.56, height: s * 2.1)), with: .color(.white.opacity(0.4)))
            b.stroke(top, with: .color(Color(hex: 0x1E2147)), lineWidth: 0.008)
            let box = Path(roundedRect: CGRect(x: -s * 0.26, y: s * 1.55, width: s * 0.52, height: s * 0.42), cornerRadius: s * 0.1)
            b.fill(box, with: .color(Color(hex: 0xB98255))); b.stroke(box, with: .color(Color(hex: 0x1E2147)), lineWidth: 0.007)
        }
    }
    /// Small fireworks over the castle.
    private static func sparks(_ g: GraphicsContext, _ t: Double) {
        for n in 0..<3 {
            let u = t / 2.6 + Double(n) / 3, k = frac(u) * 1.5, seed = Int(u) * 7 + n
            guard k < 1 else { continue }
            let c = P(0.18 + 0.64 * dice(seed, 67), 0.08 + 0.20 * dice(seed, 68)), colour: UInt32 = [0xFFE39A, 0xFFC4DA, 0xD5DEFF][n]
            for i in 0..<10 {
                let a = 2 * Double.pi * Double(i) / 10, r = 0.15 * QE.outCubic(k), s = 0.013 * (1 - k)
                g.fill(Path(ellipseIn: CGRect(x: c.x + cos(a) * r - s, y: c.y + sin(a) * r + 0.05 * k * k - s, width: 2 * s, height: 2 * s)), with: .color(Color(hex: colour)))
            }
        }
    }
}
