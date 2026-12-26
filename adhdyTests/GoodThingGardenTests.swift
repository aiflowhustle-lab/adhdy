import XCTest
@testable import adhdy

/// The Good things garden: the words fit the flower, and nothing jumps whenever the person taps.
final class GoodThingGardenTests: XCTestCase {
    func testEveryLineFitsTheBud() {
        let lines = ["Tea", "The sun came out", "Supercalifragilisticexpialidocious",
                     "Finished the whole report early and then we walked to the sea and ate warm bread",
                     String(repeating: "a", count: 80), String(repeating: "W", count: 80), "I a m o k a y t o d a y a n d s o i s m y c a t a n d m y d o g t o o y e s o k"]
        for text in lines {
            let words = FlowerWords.bud(text)
            XCTAssertFalse(words.isEmpty, text)
            XCTAssertEqual(words.count, FlowerWords.words(text).count, text)
            XCTAssertEqual(words.count, FlowerWords.card(text, size: 28, left: 0, top: 0, width: 290).count, "each word flies from the card to the bud")
            for w in words {
                XCTAssertGreaterThan(w.x, -61, text)
                XCTAssertLessThan(w.x + FlowerWords.width(w.text, w.size), 61, text)
                XCTAssertLessThan(abs(w.y), 40, text)
            }
        }
    }

    private func show(tap: Double?, old: Int = 3) throws -> GardenShow {
        let show = try XCTUnwrap(GardenShow(text: "The sun came out", old: Array(repeating: "Tea", count: old), start: GardenStart(), coat: .white, wear: []))
        show.bloomAt = tap
        return show
    }

    /// Fast is fine (the sneeze), a jump is not: one step far bigger than the ones before and after it.
    func testMeiAndTheFlowerNeverJump() throws {
        let names = ["Mei", "Mei's turn", "Mei's height", "Mei's size", "the paw", "the flower", "the flower's turn"]
        for tap in stride(from: 2.6, through: 8.7, by: 0.15) {
            let show = try show(tap: nil), step = 1.0 / 240
            var was: [CGPoint]?, steps: [[Double]] = [], t = 0.0
            while t < tap + GardenShow.length {
                if t >= tap { show.bloomAt = tap }
                let m = show.mei(t), f = show.plant(t).head
                let arm = try XCTUnwrap(GardenShow.arms[m.arm]), r = -m.armRot * .pi / 180
                let dx = arm.paw.x - arm.pivot.x, dy = arm.paw.y - arm.pivot.y
                let now = [CGPoint(x: m.x, y: m.y), CGPoint(x: m.rot, y: 0), CGPoint(x: 100 * m.sy, y: 0), CGPoint(x: 500 * m.size, y: 0),
                           CGPoint(x: arm.pivot.x + dx * cos(r) - dy * sin(r), y: arm.pivot.y + dx * sin(r) + dy * cos(r)),
                           CGPoint(x: f.cx, y: f.cy), CGPoint(x: f.rz, y: 0)]
                if let was { steps.append(zip(now, was).map { hypot($0.x - $1.x, $0.y - $1.y) }) }
                was = now
                t += step
            }
            for n in names.indices {
                for k in 1..<(steps.count - 1) where steps[k][n] > (n == 4 ? 13 : 1.2) {
                    // The arms are pictures of different lengths, so a paw moves up to 5 points on the screen as
                    // they change. The hidden arm changes under the paw at her mouth.
                    let at = Double(k + 1) * step - tap
                    if n == 4, at > 1.95, at < 2.67 { continue }
                    XCTAssertGreaterThan(max(steps[k - 1][n], steps[k + 1][n]) * 3, steps[k][n], "\(names[n]) jumps \(at) after a tap at \(tap)")
                }
            }
        }
    }

    func testMeiEndsWhereTheScreensOwnMeiStands() throws {
        for old in [0, 12] {
            let show = try show(tap: 5, old: old), m = show.mei(5 + GardenShow.length)
            XCTAssertEqual(m.x, show.start.meiEnd.x, accuracy: 0.3)
            XCTAssertEqual(m.y, show.start.meiEnd.y, accuracy: 0.3)
            XCTAssertEqual(m.size, show.start.meiEndSize, accuracy: 0.001)
            XCTAssertEqual(m.sy, 1, accuracy: 0.03)
        }
    }

    // MARK: The garden you can walk through

    private func garden(_ count: Int, waiting: Bool = false) -> GardenWorld {
        let world = GardenWorld()
        world.plant(GardenWorld.sample(count, waiting: waiting), waiting: waiting, wear: [], coat: .white)
        world.enter(from: true, first: true)
        return world
    }
    private func check(_ w: GardenWorld, _ what: String) {
        for v in [w.cam, w.camSpeed, w.depth, w.back, w.ridden, w.mei.x, w.mei.y, w.mei.depth, w.pose().rot, w.pose().sy] {
            XCTAssertTrue(v.isFinite, what)
        }
        for n in w.near() { XCTAssertTrue(w.flowers[n].bend.isFinite && abs(w.flowers[n].bend) <= 52, what) }
    }
    private func run(_ w: GardenWorld, _ seconds: Double, _ what: String) {
        for _ in 0..<Int(seconds * 60) { w.advance(1.0 / 60); check(w, what) }
    }

    /// None, one, a few, years of them: nothing breaks, and it always comes to rest beside a flower with Mei there.
    func testTheGardenAlwaysComesToRestBesideAFlower() {
        for count in [0, 1, 2, 3, 7, 40, 1100] {
            for waiting in [true, false] where count > 0 || waiting {
                let w = garden(count, waiting: waiting), what = "\(count) \(waiting)"
                run(w, 4, what)
                for flick in [900.0, -400, 6000, -20000] {
                    for n in 1...12 { w.drag(Double(n) * (flick > 0 ? 24 : -24)); w.advance(1.0 / 60); check(w, what) }
                    w.drop(flick)
                    run(w, 5, what)
                    let f = w.flowers[w.focus]
                    XCTAssertEqual(w.cam, f.x + 71, accuracy: 1, what)
                    XCTAssertEqual(w.mei.x, f.x + GardenWorld.beside, accuracy: 7, what)
                    XCTAssertNotNil(w.line, "the words of the flower are up: " + what)
                    XCTAssertTrue(f.bud || f.openedAt != nil, what)
                }
            }
        }
    }

    /// A light swipe goes on to the next flower, the arrows and a tap beside the flower do too, and the ends hold.
    func testALightTouchIsEnough() {
        func swipe(_ w: GardenWorld, _ dx: Double, _ flick: Double) {
            for n in 1...6 { w.drag(dx * Double(n) / 6); w.advance(1.0 / 60) }
            w.drop(flick); run(w, 2, "swipe")
        }
        let w = garden(12)
        run(w, 4, "enter")
        XCTAssertEqual(w.focus, 11)
        swipe(w, 28, 0); XCTAssertEqual(w.focus, 10, "a light swipe")
        swipe(w, 12, 60); XCTAssertEqual(w.focus, 9, "a small flick")
        swipe(w, -28, 0); XCTAssertEqual(w.focus, 10, "and back")
        swipe(w, 8, 0); XCTAssertEqual(w.focus, 10, "a slip of the finger changes nothing")
        swipe(w, 60, 9000); XCTAssertGreaterThanOrEqual(w.focus, 5, "a wild one does not run away")
        let at = w.focus
        w.next(1); run(w, 2, "arrow"); XCTAssertEqual(w.focus, at + 1)
        XCTAssertFalse(w.tap(CGPoint(x: 60, y: 760))); run(w, 2, "tap"); XCTAssertEqual(w.focus, at, "a tap on the left")
        for _ in 0..<15 { w.next(-1); run(w, 0.4, "to the start") }
        run(w, 2, "start"); XCTAssertEqual(w.focus, 0)
        XCTAssertEqual(w.cam, w.flowers[0].x + 71, accuracy: 1)
    }

    /// Each of the first seven good things brings one thing, once, when Mei is there; a bud brings nothing yet.
    func testTheFirstSevenBringSomething() {
        for count in 0...9 {
            for waiting in [true, false] where count > 0 || waiting {
                let w = garden(count, waiting: waiting), what = "\(count) \(waiting)"
                var brought: [Int] = []
                w.brought = { brought.append($0) }
                run(w, 6, what)
                XCTAssertEqual(brought, !waiting && count <= 7 ? [count - 1] : [], what)
                for _ in 0..<count + 1 { w.next(-1); run(w, 3, what) }
                XCTAssertEqual(brought.sorted(), Array(0..<min(7, count)), what)
                w.next(1); run(w, 3, what)
                XCTAssertEqual(brought.count, min(7, count), "never twice: " + what)
            }
        }
        // Seen before: simply there, also in the card.
        let w = GardenWorld()
        w.known = [0, 1]
        w.plant(GardenWorld.sample(3), waiting: false, wear: [], coat: .white)
        XCTAssertNotNil(w.came[0]); XCTAssertNotNil(w.came[1]); XCTAssertNil(w.came[2])
        // Every one can be found by a finger, beside its own flower.
        let all = garden(7)
        run(all, 6, "all")
        for n in stride(from: 6, through: 0, by: -1) {
            while all.focus != n { all.next(-1); run(all, 3, "back") }
            let at = all.thingSpot(n), box = GardenThing(rawValue: n)!.box
            XCTAssertEqual(all.touch(CGPoint(x: at.at.x + box.midX * at.size, y: at.at.y + (box.maxY - 14) * at.size)), .thing(n), "\(n)")
        }
    }

    /// No raised arm is longer than the one at rest, and today's flower opens in the small card too.
    func testArmsStayShortAndTheCardsFlowerOpens() {
        func length(_ n: String) -> Double { let a = GardenShow.arms[n]!; return hypot(a.paw.x - a.pivot.x, a.paw.y - a.pivot.y) }
        XCTAssertEqual(GardenShow.Pose().arm, "Down")
        for n in ["Up", "Out", "Yawn"] { XCTAssertLessThanOrEqual(length(n), length("Down"), n) }
        let w = GardenWorld(), things = GardenWorld.sample(3)
        w.plant(Array(things.prefix(2)), waiting: true, wear: [], coat: .white)
        run(w, 1, "card")
        w.plant(things, waiting: false, wear: [], coat: .white)
        XCTAssertNotNil(w.flowers[2].openedAt)
    }

    /// Neighbours never share a colour, and a good thing keeps its colour as new ones come.
    func testEveryFlowerHasItsOwnColour() {
        for n in 0..<30 { XCTAssertNotEqual(PaperFlower.Paper.of(n).paper, PaperFlower.Paper.of(n + 1).paper) }
        XCTAssertEqual(PaperFlower.Paper.of(-1).tip, PaperFlower.Paper.all.last?.tip)
    }

    /// Mei flies to any flower, near or years away, in under two seconds, and the hills never jump.
    func testMeiFliesToAnyFlower() {
        let w = garden(1100)
        run(w, 4, "enter")
        for to in [1098, 1090, 0, 1099, 500, 480, 3, 1] {
            w.fly(to: to)
            var was = w.ridden
            for _ in 0..<150 {
                w.advance(1.0 / 60); check(w, "to \(to)")
                XCTAssertLessThan(abs(w.ridden - was), 260, "the hills jump on the way to \(to)")
                was = w.ridden
            }
            XCTAssertEqual(w.focus, to)
            run(w, 1.5, "landed")
            XCTAssertNotNil(w.flowers[to].openedAt)
            XCTAssertEqual(w.mei.x, w.flowers[to].x + GardenWorld.beside, accuracy: 7)
            XCTAssertEqual(w.mei.y, 0, accuracy: 0.01)
        }
    }

    func testAnyLineFitsTheSky() {
        for text in ["Tea", String(repeating: "a", count: 80), "Finished the whole report early and then we walked to the sea and ate warm bread", String(repeating: "W", count: 80)] {
            let words = GardenWorld.lay(text)
            XCTAssertFalse(words.isEmpty, text)
            for w in words {
                XCTAssertGreaterThan(w.x, -172, text)
                XCTAssertLessThan(w.x + FlowerWords.width(w.text, w.size), 172, text)
                XCTAssertLessThan(abs(w.y), 80, text)
            }
        }
    }

    /// Leaving and coming back, and today's good thing being written while the garden is open.
    func testTheBudBecomesTodaysFlower() {
        let w = garden(5, waiting: true)
        run(w, 4, "bud")
        XCTAssertTrue(w.flowers[w.focus].bud)
        w.plant(GardenWorld.sample(5, waiting: true) + [GoodThing(text: "The sun came out", date: Date())], waiting: false, wear: [], coat: .white)
        run(w, 3, "written")
        XCTAssertEqual(w.flowers[w.focus].text, "The sun came out")
        XCTAssertNotNil(w.flowers[w.focus].openedAt)
        w.leave(); run(w, 0.6, "leaving")
        XCTAssertEqual(w.door, 0, accuracy: 0.001)
        w.left()
        XCTAssertFalse(w.visiting)
    }
}

/// The journey's world (2026-12-25), walked frame by frame.
final class JourneyWorldTests: XCTestCase {
    private func state(_ trips: Int, _ paws: Int) -> JourneyWorld.State {
        .init(trips: trips, cards: trips, paws: paws, found: Trip.dotsPassed(paws: paws, trip: trips))
    }
    /// Runs it at 60 frames a second; nothing may jump or stop being a number.
    @discardableResult
    private func run(_ w: JourneyWorld, _ seconds: Double, _ name: String) -> Double {
        var last = w.project(w.pos.x, w.pos.y, w.high)?.at, most = 0.0
        for _ in 0..<Int(seconds * 60) {
            w.advance(1.0 / 60)
            XCTAssertTrue(w.pos.x.isFinite && w.pos.y.isFinite && w.high.isFinite && w.cx.isFinite && w.cy.isFinite && w.zoom.isFinite, name)
            XCTAssertGreaterThan(w.zoom, 0.05, name)
            let now = w.project(w.pos.x, w.pos.y, w.high)?.at
            if let a = last, let b = now { most = max(most, hypot(a.x - b.x, a.y - b.y)) }
            last = now
        }
        return most
    }

    func testBothRoadsPassEveryPlace() {
        for road in JourneyRoad.maps {
            XCTAssertEqual(road.stops.count, 11)
            XCTAssertEqual(road.dots.count, 10)
            for (i, s) in road.stops.enumerated() {
                let p = road.point(Double(i)).at
                XCTAssertEqual(p.x, s.x, accuracy: 0.5); XCTAssertEqual(p.y, s.y, accuracy: 0.5)
            }
            for (t, four) in road.dots.enumerated() {
                XCTAssertEqual(four.count, Trip.dots)
                for (d, dot) in four.enumerated() {
                    let p = road.point(Double(t) + Double(d + 1) / 5).at
                    XCTAssertEqual(p.x, dot.x, accuracy: 0.5); XCTAssertEqual(p.y, dot.y, accuracy: 0.5)
                }
            }
            for p in road.line { XCTAssertTrue((0...1206).contains(p.x) && (500...5800).contains(p.y)) }
        }
    }

    func testMeiWalksToWhereThePawsAre() {
        for trips in 0...21 {
            for paws in [0, 5, Trip.cost(trips) - 5] {
                let w = JourneyWorld(), to = state(trips, paws), name = "\(trips) trips, \(paws) paws"
                w.begin(to, from: nil)
                let step = run(w, 12, name)
                XCTAssertLessThan(step, 60, name)
                XCTAssertEqual(w.high, 0, name)
                // At the end of the first map she waits there; the next visit starts on the second.
                XCTAssertEqual(w.seen, w.page == 0 ? min(to.way, 10) : to.way, accuracy: 1e-6, name)
                let again = JourneyWorld()
                again.begin(to, from: w.seen)
                run(again, 12, name)
                XCTAssertEqual(again.seen, to.way, accuracy: 1e-6, name)
                XCTAssertTrue(again.meiIsHere, name)
            }
        }
    }

    func testATakenBackTickOrAnOldVisitDoesNotBreakTheWalk() {
        for seen in [0.0, 3.2, 3.9, 9.5, 25] {
            let w = JourneyWorld()
            w.begin(state(3, 40), from: seen)
            run(w, 12, "seen \(seen)")
            XCTAssertEqual(w.seen, state(3, 40).way, accuracy: 1e-6)
        }
    }

    func testMeiRunsToEveryPlace() {
        for (trips, from) in [(10, 1), (20, 11)] {
            let w = JourneyWorld()
            w.begin(state(trips, 20), from: state(trips, 20).way, page: trips == 10 ? 0 : 1)
            run(w, 3, "rest")
            guard w.meiIsHere else { continue }
            for place in from...trips {
                w.go(to: place)
                XCTAssertLessThan(run(w, 3, "to \(place)"), 90)
                let s = w.road.stops[place - w.before]
                XCTAssertLessThan(hypot(w.pos.x - s.x, w.pos.y - s.y), 260)
            }
        }
    }

    func testSwipingStaysOnTheMap() {
        let w = JourneyWorld()
        w.begin(state(4, 30), from: state(4, 30).way)
        for dy in [900.0, 900, 900, -4000, 700, -200] {
            for n in 1...20 { w.drag(dy * Double(n) / 20); w.advance(1.0 / 60) }
            w.drop(dy)
            run(w, 2, "swipe")
            XCTAssertTrue((500...5900).contains(w.cy))
        }
    }

    func testStillModeIsSimplyThere() {
        let w = JourneyWorld()
        w.still = true
        w.begin(state(6, 50), from: 5.1)
        XCTAssertEqual(w.seen, state(6, 50).way, accuracy: 1e-6)
        w.go(to: 2)
        run(w, 0.1, "still")
        XCTAssertLessThan(abs(w.pos.y - w.road.stops[2].y), 100)
    }

    /// She waddles on her own feet: still while she is down, a low hop to the other foot, never a jump in the picture.
    func testAWaddleStandsStillOnEachFoot() {
        for speed in [60.0, 200, 420, MeiGait.run, 1100] {
            let stride = MeiGait.stride(speed)
            var gone = 0.0, phase = 0.0, planted: Double?, slid = 0.0, last = MeiGait.step(0), at = 0.0, feet = Set<Double>()
            for _ in 0..<2400 {
                gone += speed / 240; phase += speed / 240 / (2 * stride)
                let s = MeiGait.step(phase), here = gone + s.ahead * stride
                if s.lift == 0 {
                    if let planted { slid = max(slid, abs(here - planted)) } else { planted = here }
                    XCTAssertEqual(abs(s.lean), 1); feet.insert(s.lean)
                } else { planted = nil }
                XCTAssertGreaterThanOrEqual(here, at - 1e-6, "never back")
                XCTAssertLessThan(abs(s.lean - last.lean), 0.35); XCTAssertLessThan(abs(s.ahead), 0.6)
                last = s; at = here
            }
            XCTAssertLessThan(slid, 0.01, "at \(speed)")
            XCTAssertEqual(feet, [-1, 1], "one foot after the other")
            XCTAssertLessThan(speed / stride, 9, "quick, but not a shiver")
        }
    }

    func testMeiTurnsIntoHerWayAndBackToYou() {
        let w = JourneyWorld()
        w.begin(state(3, 40), from: 2.4)
        var most = 0.0, lifted = 0.0
        for _ in 0..<(60 * 12) {
            w.advance(1.0 / 60)
            most = max(most, abs(w.facing)); lifted = max(lifted, w.high)
            XCTAssertTrue(w.foot.x.isFinite && w.foot.y.isFinite); XCTAssertLessThan(hypot(w.foot.x - w.pos.x, w.foot.y - w.pos.y), 110)
        }
        XCTAssertGreaterThan(most, 50); XCTAssertLessThanOrEqual(most, 71)
        XCTAssertLessThan(lifted, 20, "low hops, she does not fly")
        XCTAssertNil(w.running()); XCTAssertEqual(w.facing, 0)
    }
}
