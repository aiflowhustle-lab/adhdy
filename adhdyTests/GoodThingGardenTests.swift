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
