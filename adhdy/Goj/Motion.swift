import SwiftUI

// The maths every moment moves by, in one place (2026-12-26; there were up to five copies of each). A pure
// function of time each. The numbers are felt in every animation: `MotionTests` holds each formula to the bit,
// so add a new one rather than change one.

// MARK: - Curves

/// Curves on 0 to 1, and springs in Hz.
enum Ease {
    /// 0 at `a`, 1 at `b`, held outside.
    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { max(0, min(1, (t - a) / (b - a))) }
    static func outCubic(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func inCubic(_ x: Double) -> Double { x * x * x }
    static func inOutCubic(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func inOutSine(_ x: Double) -> Double { -(cos(.pi * x) - 1) / 2 }
    static func outQuart(_ x: Double) -> Double { 1 - pow(1 - x, 4) }
    static func outQuad(_ x: Double) -> Double { 1 - (1 - x) * (1 - x) }
    static func inQuad(_ x: Double) -> Double { x * x }
    static func outBack(_ x: Double, _ c: Double = 1.70158) -> Double {
        guard x > 0 else { return 0 }
        return 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
    /// A bump that rises and falls back over [a, b].
    static func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { sin(seg(t, a, b) * .pi) }
    /// The same, and exactly 0 at both ends.
    static func envelope(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let p = seg(t, a, b)
        return p <= 0 || p >= 1 ? 0 : sin(p * .pi)
    }
    /// A spring settling from 1 to 0 after time `at`: frequency in Hz, decay per second.
    static func ring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let u = t - at
        guard u >= 0 else { return 0 }
        return exp(-decay * u) * cos(2 * .pi * hz * u)
    }
    /// A spring rising from 0 to 1 after `at` with a little overshoot.
    static func spring(_ t: Double, _ at: Double, hz: Double, decay: Double) -> Double {
        let u = t - at
        guard u >= 0 else { return 0 }
        return 1 - exp(-decay * u) * cos(2 * .pi * hz * u)
    }
}

// MARK: - Small words for the drawn worlds

func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
func mix(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }

// The garden, the journey map and "One good thing".

func turn(_ x: Double) -> Double { sin(2 * .pi * x) }                       // one round for 1
/// Soft in and out between two moments.
func soft(_ t: Double, _ a: Double, _ b: Double) -> Double { Ease.inOutCubic(Ease.seg(t, a, b)) }
/// 0 to 1 with a swing past it: seconds, Hz, how fast it calms.
func spring(_ d: Double, _ f: Double, _ z: Double) -> Double {
    guard d > 0 else { return 0 }
    let w = 2 * .pi * f
    return 1 - exp(-z * d) * (cos(w * d) + z / w * sin(w * d))
}
func wobble(_ d: Double, _ f: Double, _ z: Double, _ a: Double = 1) -> Double { d > 0 ? a * exp(-z * d) * sin(2 * .pi * f * d) : 0 }
func bump(_ t: Double, _ a: Double, _ b: Double) -> Double { t <= a || t >= b ? 0 : sin(.pi * (t - a) / (b - a)) }
/// Softly from one (time, value) to the next.
func keys(_ t: Double, _ k: [(Double, Double)]) -> Double {
    if t <= k[0].0 { return k[0].1 }
    for n in 1..<k.count where t <= k[n].0 { return mix(k[n - 1].1, k[n].1, soft(t, k[n - 1].0, k[n].0)) }
    return k[k.count - 1].1
}
/// The same number for the same place, every time: 0 to 1.
func dice(_ n: Int, _ salt: Double) -> Double {
    let x = sin(Double(n) * 12.9898 + salt * 78.233) * 43758.5453
    return x - x.rounded(.down)
}
func rgb(_ h: UInt32) -> RGB { RGB(Double(h >> 16 & 255), Double(h >> 8 & 255), Double(h & 255)) / 255 }

// The streak, "Making your plan" and the paywall's pictures. Their springs count in radians a second.

/// 0 at a, 1 at b.
func part(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp01((t - a) / (b - a)) }
func easeOut(_ x: Double) -> Double { 1 - pow(1 - clamp01(x), 3) }
func easeInOut(_ x: Double) -> Double { let x = clamp01(x); return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
/// 0 to 1 with a little overshoot; t in seconds.
func spring(_ t: Double, speed: Double, damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
/// A wobble around 0 that dies out.
func wobble(_ t: Double, speed: Double, damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
/// A fixed "random" number from 0 to 1.
func noise(_ i: Int, _ s: Int) -> Double { let v = sin(Double(i) * 127.1 + Double(s) * 311.7) * 43758.5453; return v - floor(v) }
func circle(_ c: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)) }
/// A four-pointed sparkle.
func star(_ c: CGPoint, _ r: Double, _ turn: Double = 0) -> Path {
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
