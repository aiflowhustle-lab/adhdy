import XCTest
@testable import adhdy

/// The shared animation maths (`Motion.swift`) against the formulas as each moment had them before, copied here
/// word for word. Every answer has to be the same to the last bit, or something on screen moves differently.
final class MotionTests: XCTestCase {
    private enum Old {
        static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
        static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
        static func inOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
        static func inOutSine(_ x: Double) -> Double { -(cos(.pi * x) - 1) / 2 }
        static func outBack(_ x: Double, _ c: Double = 1.70158) -> Double { x <= 0 ? 0 : 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2) }
        // the mood moment's and the timeline's way of writing it
        static func ring(_ t: Double, _ at: Double, _ hz: Double, _ decay: Double) -> Double {
            t < at ? 0 : exp(-decay * (t - at)) * cos(2 * .pi * hz * (t - at))
        }
        static func rise(_ t: Double, _ at: Double, _ hz: Double, _ decay: Double) -> Double {
            t < at ? 0 : 1 - exp(-decay * (t - at)) * cos(2 * .pi * hz * (t - at))
        }
        // the garden and the map
        static func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
        static func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { inOut(seg(t, a, b)) }
        static func spring(_ d: Double, _ f: Double, _ z: Double) -> Double {
            guard d > 0 else { return 0 }
            let w = 2 * .pi * f
            return 1 - exp(-z * d) * (cos(w * d) + z / w * sin(w * d))
        }
        static func wobble(_ d: Double, _ f: Double, _ z: Double, _ a: Double = 1) -> Double { d > 0 ? a * exp(-z * d) * sin(2 * .pi * f * d) : 0 }
        static func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { t <= a || t >= b ? 0 : sin(.pi * (t - a) / (b - a)) }
        static func dice(_ n: Int, _ salt: Double) -> Double {
            let x = sin(Double(n) * 12.9898 + salt * 78.233) * 43758.5453
            return x - x.rounded(.down)
        }
        // the streak, the plan and the paywall
        static func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
        static func part(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp01((t - a) / (b - a)) }
        static func easeOut(_ x: Double) -> Double { 1 - pow(1 - clamp01(x), 3) }
        static func easeInOut(_ x: Double) -> Double { let x = clamp01(x); return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
        static func springR(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
        static func wobbleR(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
        static func noise(_ i: Int, _ s: Int) -> Double { let v = sin(Double(i) * 127.1 + Double(s) * 311.7) * 43758.5453; return v - floor(v) }
    }

    private func same(_ new: Double, _ old: Double, _ name: String, _ t: Double, line: UInt = #line) {
        if new.bitPattern != old.bitPattern { XCTFail("\(name) at \(t): \(new), was \(old)", line: line) }
    }

    func testEveryCurveIsTheSameToTheBit() {
        for n in -600...2400 {
            let t = Double(n) / 240, x = Double(n) / 1200
            same(Ease.seg(t, 0.34, 1.12), Old.seg(t, 0.34, 1.12), "seg", t)
            same(Ease.outCubic(x), Old.outCubic(x), "outCubic", x)
            same(Ease.inOutCubic(x), Old.inOut(x), "inOutCubic", x)
            same(Ease.inOutSine(x), Old.inOutSine(x), "inOutSine", x)
            same(Ease.inCubic(x), x * x * x, "inCubic", x)
            same(Ease.outQuart(x), 1 - pow(1 - x, 4), "outQuart", x)
            same(Ease.outQuad(x), 1 - (1 - x) * (1 - x), "outQuad", x)
            same(Ease.outBack(x), Old.outBack(x), "outBack", x)
            same(Ease.outBack(x, 1.9), Old.outBack(x, 1.9), "outBack", x)
            same(Ease.bump(t, 0.9, 1.45), sin(Old.seg(t, 0.9, 1.45) * .pi), "Ease.bump", t)
            same(Ease.ring(t, 0.82, hz: 2.4, decay: 7), Old.ring(t, 0.82, 2.4, 7), "ring", t)
            same(Ease.spring(t, 0.3, hz: 1.7, decay: 8), Old.rise(t, 0.3, 1.7, 8), "Ease.spring", t)
        }
    }

    func testEveryWorldHelperIsTheSameToTheBit() {
        let k = [(0.0, 3.0), (0.4, -2.0), (1.7, 8.5), (3.0, 0.0)]
        func oldKeys(_ t: Double) -> Double {
            if t <= k[0].0 { return k[0].1 }
            for n in 1..<k.count where t <= k[n].0 {
                let a = k[n - 1].1, b = k[n].1
                return a + (b - a) * Old.soft(t, k[n - 1].0, k[n].0)
            }
            return k[k.count - 1].1
        }
        for n in -600...2400 {
            let t = Double(n) / 240
            same(clamp(t), Old.clamp(t), "clamp", t)
            same(clamp(t, -0.5, 2), Old.clamp(t, -0.5, 2), "clamp", t)
            same(mix(-3.3, 7.1, t), -3.3 + (7.1 - -3.3) * t, "mix", t)
            same(turn(t), sin(2 * .pi * t), "turn", t)
            same(soft(t, 0.2, 1.9), Old.soft(t, 0.2, 1.9), "soft", t)
            same(spring(t, 2.6, 7), Old.spring(t, 2.6, 7), "spring", t)
            same(wobble(t, 2.6, 7, 0.3), Old.wobble(t, 2.6, 7, 0.3), "wobble", t)
            same(bump(t, 0.2, 1.9), Old.bump(t, 0.2, 1.9), "bump", t)
            same(keys(t, k), oldKeys(t), "keys", t)
            same(dice(n, 3), Old.dice(n, 3), "dice", t)
            same(clamp01(t), Old.clamp01(t), "clamp01", t)
            same(part(t, 0.2, 1.9), Old.part(t, 0.2, 1.9), "part", t)
            same(easeOut(t), Old.easeOut(t), "easeOut", t)
            same(easeInOut(t), Old.easeInOut(t), "easeInOut", t)
            same(spring(t, speed: 9.5, damping: 5.5), Old.springR(t, 9.5, 5.5), "spring", t)
            same(wobble(t, speed: 55, damping: 12), Old.wobbleR(t, 55, 12), "wobble", t)
            same(noise(n, 4), Old.noise(n, 4), "noise", t)
        }
    }
}
