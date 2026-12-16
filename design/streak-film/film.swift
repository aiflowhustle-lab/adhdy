import SwiftUI
import AVFoundation
import Accelerate

// MARK: maths
func cl(_ x: Double) -> Double { min(1, max(0, x)) }
func pr(_ t: Double, _ a: Double, _ b: Double) -> Double { cl((t - a) / (b - a)) }
func eo(_ x: Double) -> Double { 1 - pow(1 - cl(x), 3) }
func eo5(_ x: Double) -> Double { 1 - pow(1 - cl(x), 5) }
func ei(_ x: Double) -> Double { pow(cl(x), 3) }
func eio(_ x: Double) -> Double { let x = cl(x); return x < 0.5 ? 4*x*x*x : 1 - pow(-2*x + 2, 3)/2 }
func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
/// 0 to 1 with overshoot; t in seconds.
func spring(_ t: Double, _ w: Double = 13, _ d: Double = 7) -> Double { t <= 0 ? 0 : 1 - exp(-d*t) * cos(w*t) }
/// A ring-down around 0.
func wob(_ t: Double, _ w: Double, _ d: Double) -> Double { t <= 0 ? 0 : exp(-d*t) * sin(w*t) }
func rnd(_ i: Int, _ s: Int) -> Double { let v = sin(Double(i) * 127.1 + Double(s) * 311.7) * 43758.5453; return v - floor(v) }
// MARK: the look: 0 = gold, 1 = blue and white, 2 = blue and white with gold only for today
var look = 0, afterBurst = false, keepGold = false
let blueEarly: [UInt32: UInt32] = [0xFFE88C: 0xC3D1FF, 0xFFC93E: 0x7F9CFA, 0xFBB02A: 0x5F7EEF, 0xE8920F: 0x3D5AD6, 0xD07F0C: 0x3D5AD6, 0x141414: 0x2C409F,
    0xFFD45E: 0x9DB3FF, 0xFFE9A6: 0xC9D6FF, 0xFFF3CF: 0xEAF0FF, 0xFFC02E: 0x6C8CF5, 0xFFBE2E: 0x6C8CF5, 0xFFE07A: 0xC9D6FF, 0xFFF2B8: 0xE4EBFF, 0x8A4B00: 0x2C409F]
let blueLate: [UInt32: UInt32] = [0xFFE88C: 0xFFFFFF, 0xFFC93E: 0xF3F6FF, 0xFBB02A: 0xDCE5FF, 0xE8920F: 0xA9BCFF, 0xD07F0C: 0x8FA6F5, 0x141414: 0x3D5AD6,
    0xFFC93C: 0x8FA8FA, 0xFFE48A: 0xFFFFFF, 0xFFD45E: 0xDDE6FF, 0xFFF6D0: 0xFFFFFF, 0xFFE07A: 0xFFFFFF, 0xFFF3C9: 0xF4F7FF, 0xFFCB45: 0xC9D6FF]
func hx(_ h0: UInt32, _ a: Double = 1) -> Color { let h = look == 0 || keepGold ? h0 : (afterBurst ? blueLate : blueEarly)[h0] ?? h0
    return Color(.sRGB, red: Double(h >> 16 & 255)/255, green: Double(h >> 8 & 255)/255, blue: Double(h & 255)/255, opacity: a) }
func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
func circ(_ c: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2*r, height: 2*r)) }

// MARK: parts
struct Part { let img: Image; let box: CGRect }          // box in the 650 x 700 canvas
var parts: [String: Part] = [:]
func loadParts(_ dir: String) {
    for f in try! FileManager.default.contentsOfDirectory(atPath: dir) where f.hasSuffix(".png") {
        let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: dir + "/" + f) as CFURL, nil)!
        let im = CGImageSourceCreateImageAtIndex(src, 0, nil)!
        let w = im.width, h = im.height
        var px = [UInt8](repeating: 0, count: w*h*4)
        let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
        var x0 = w, x1 = 0, y0 = h, y1 = 0
        for y in 0..<h { for x in 0..<w where px[(y*w+x)*4+3] > 0 { x0 = min(x0,x); x1 = max(x1,x); y0 = min(y0,y); y1 = max(y1,y) } }
        let r = CGRect(x: max(0,x0-3), y: max(0,y0-3), width: min(w,x1+4)-max(0,x0-3), height: min(h,y1+4)-max(0,y0-3))
        let cut = c.makeImage()!.cropping(to: r)!
        let copy = CGContext(data: nil, width: cut.width, height: cut.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        copy.draw(cut, in: CGRect(x: 0, y: 0, width: cut.width, height: cut.height))
        parts[String(f.dropLast(4))] = Part(img: Image(decorative: copy.makeImage()!, scale: 1).interpolation(.high),
                                            box: CGRect(x: r.minX/3, y: r.minY/3, width: r.width/3, height: r.height/3))
    }
}

// MARK: shapes
func paw(_ c: CGPoint, _ s: Double, only: Int? = nil) -> Path {
    func q(_ x: Double, _ y: Double) -> CGPoint { P(c.x + (x - 0.5)*s, c.y + (y - 0.51)*s) }
    var p = Path()
    p.move(to: q(0.50, 0.47))
    p.addCurve(to: q(0.785, 0.77), control1: q(0.655, 0.47), control2: q(0.725, 0.615))
    p.addCurve(to: q(0.635, 0.905), control1: q(0.86, 0.88), control2: q(0.75, 0.955))
    p.addCurve(to: q(0.365, 0.905), control1: q(0.55, 0.87), control2: q(0.45, 0.87))
    p.addCurve(to: q(0.215, 0.77), control1: q(0.25, 0.955), control2: q(0.14, 0.88))
    p.addCurve(to: q(0.50, 0.47), control1: q(0.275, 0.615), control2: q(0.345, 0.47))
    p.closeSubpath()
    if only == 0 { return p }
    if only != nil { p = Path() }
    for (n, t) in [(0.135, 0.475, 0.20, 0.27, -24.0), (0.36, 0.225, 0.215, 0.30, -7), (0.64, 0.225, 0.215, 0.30, 7), (0.865, 0.475, 0.20, 0.27, 24)].enumerated() where only == nil || only == n + 1 {
        p.addPath(Path(ellipseIn: CGRect(x: -t.2*s/2, y: -t.3*s/2, width: t.2*s, height: t.3*s)),
                  transform: CGAffineTransform(translationX: q(t.0, t.1).x, y: q(t.0, t.1).y).rotated(by: t.4 * .pi/180))
    }
    return p
}
/// Four-pointed sparkle with soft waists.
func star(_ c: CGPoint, _ r: Double, _ rot: Double = 0) -> Path {
    var p = Path()
    for i in 0..<4 {
        let a = rot + Double(i) * .pi/2, b = a + .pi/4
        let tip = P(c.x + cos(a)*r, c.y + sin(a)*r), n = P(c.x + cos(a + .pi/2)*r, c.y + sin(a + .pi/2)*r)
        if i == 0 { p.move(to: tip) }
        p.addCurve(to: n, control1: P(c.x + cos(b)*r*0.16 + cos(a)*r*0.10, c.y + sin(b)*r*0.16 + sin(a)*r*0.10),
                   control2: P(c.x + cos(b)*r*0.16 + cos(a + .pi/2)*r*0.10, c.y + sin(b)*r*0.16 + sin(a + .pi/2)*r*0.10))
    }
    p.closeSubpath(); return p
}

// MARK: the film (402 x 874 pt)
struct Film {
    let W = 402.0, H = 874.0
    // beats, in seconds
    let gold = 1.12, jump = 1.22, charge = 1.86, burst = 2.62, fall = 3.46, land = 3.72
    let shades = 4.78, label = 5.0, rise = 5.35, week = 5.62, hop = 6.35, today = 7.22, button = 7.75, peek = 8.75
    static let length = 10.6
    let k = 0.3185                                   // pt per rig pixel
    var ink: Color { hx(0x141414) }
    let foot = 500.0, digits = 542.0, rest = 446.0, coinR = 54.0   // Mei's floor, the number's middle, the coin on it

    // --- where things are
    func coinY(_ t: Double) -> Double {
        if t < jump { return mix(-110, rest, RigBounce(t / 0.62)) }
        let up = eo(pr(t, jump, charge))
        return mix(rest, 318, up) + 4 * sin((t - charge) * 5) * pr(t, charge, charge + 0.2)
    }
    func RigBounce(_ x: Double) -> Double {
        let x = cl(x), n = 7.5625, d = 2.75
        if x < 1/d { return n*x*x }
        if x < 2/d { let y = x - 1.5/d; return n*y*y + 0.75 }
        if x < 2.5/d { let y = x - 2.25/d; return n*y*y + 0.9375 }
        let y = x - 2.625/d; return n*y*y + 0.984375
    }
    func up(_ t: Double) -> Double { 90 * (t < rise ? 0 : spring(t - rise, 6.5, 6)) }

    func draw(_ g0: inout GraphicsContext, _ t: Double) {
        afterBurst = t >= burst
        var g = g0
        // a small kick of the whole picture on the two big hits
        let kick = 7 * wob(t - burst, 60, 9) + 5 * wob(t - land, 55, 12)
        g.translateBy(x: kick * 0.5, y: kick)
        page(g, t)
        if t < burst { early(g, t) } else { late(g, t) }
        // the flash
        if t >= burst, t < burst + 0.3 {
            g.fill(Path(CGRect(x: -40, y: -40, width: W + 80, height: H + 80)), with: .color(.white.opacity(0.9 * pow(1 - (t - burst)/0.3, 2))))
        }
    }

    // MARK: page
    func page(_ g: GraphicsContext, _ t: Double) {
        let full = Path(CGRect(x: -40, y: -40, width: W + 80, height: H + 80))
        g.fill(full, with: .linearGradient(Gradient(colors: [hx(0xFFFFFF), hx(0xF1F4FD)]), startPoint: P(0, 0), endPoint: P(0, H)))
        guard t >= burst else { return }
        let c = P(201, 318), b = t - burst
        // the colour floods out of the coin: gold edge, white edge, then the page
        for (lag, shade) in [(0.0, Color(hx(0xFFC93C))), (0.045, Color.white), (0.08, hx(0xA9BCFF))] {
            let r = 720 * eo((b - lag) / 0.5)
            if r > 0, r < 719 { g.fill(circ(c, r), with: .color(shade)) }
        }
        let r = 720 * eo((b - 0.12) / 0.5)
        guard r > 0 else { return }
        var i = g
        i.clip(to: r >= 719 ? full : circ(c, r))
        i.fill(full, with: .linearGradient(Gradient(stops: [.init(color: hx(0x86A2F8), location: 0), .init(color: hx(0x6C8CF5), location: 0.45), .init(color: hx(0x5874E6), location: 1)]),
                                           startPoint: P(0, 0), endPoint: P(0, H)))
        let u = up(t), mid = P(201, 345 - u*0.3)
        // turning rays
        let show = eo(pr(t, burst + 0.1, burst + 0.8))
        for n in 0..<14 {
            let a = Double(n) / 14 * 2 * .pi + t * 0.16, w = n % 2 == 0 ? 0.13 : 0.075
            var q = Path(); q.move(to: mid)
            q.addLine(to: P(mid.x + cos(a - w)*640, mid.y + sin(a - w)*640)); q.addLine(to: P(mid.x + cos(a + w)*640, mid.y + sin(a + w)*640)); q.closeSubpath()
            i.fill(q, with: .radialGradient(Gradient(stops: [.init(color: .white.opacity(0.26*show), location: 0.1), .init(color: .white.opacity(0.08*show), location: 0.5), .init(color: .white.opacity(0), location: 1)]),
                                            center: mid, startRadius: 0, endRadius: 520))
        }
        let pulse = 1 + 0.04 * sin(t * 2.2)
        i.fill(circ(mid, 270 * pulse), with: .radialGradient(Gradient(stops: [.init(color: hx(0xFFFFFF, 0.50), location: 0), .init(color: hx(0xDDE6FF, 0.22), location: 0.5), .init(color: hx(0xDDE6FF, 0), location: 1)]),
                                                             center: mid, startRadius: 0, endRadius: 270 * pulse))
        // soft specks rising, and twinkles that stay
        for n in 0..<26 {
            let sp = 14 + 26 * rnd(n, 1), y0 = rnd(n, 2) * (H + 60)
            var y = y0 - sp * (t - burst); y = y.truncatingRemainder(dividingBy: H + 60); if y < -30 { y += H + 60 }
            let x = rnd(n, 3) * W + 10 * sin(t * 0.8 + Double(n)), r = 1.4 + 3.2 * rnd(n, 4)
            i.fill(circ(P(x, y), r), with: .color(.white.opacity((0.16 + 0.22 * rnd(n, 5)) * show)))
        }
        for (n, s) in [(44.0, 150.0, 9.0), (352, 118, 12), (30, 330, 7), (372, 352, 9), (66, 486, 7), (338, 520, 8)].enumerated() {
            let tw = 0.5 + 0.5 * sin(t * 2.6 + Double(n) * 1.7)
            i.fill(star(P(s.0, s.1 - u * 0.4), s.2 * (0.55 + 0.45 * tw) * show), with: .color(.white.opacity(0.35 + 0.55 * tw)))
        }
    }

    // MARK: the coin (all drawn, so it is sharp at any size)
    static let big = 2.3                                          // the paw's size for a "radius" of 1
    func coinFace(_ g: GraphicsContext, _ r: Double, gold: Bool) {
        let z = r * Film.big, whole = paw(.zero, z)
        g.stroke(whole, with: .color(gold ? ink : hx(0xA3A9B8)), style: StrokeStyle(lineWidth: max(1.5, r*0.105), lineJoin: .round))
        g.fill(whole, with: .color(gold ? hx(0xE8920F) : hx(0xB4BAC9)))
        for n in 0...4 {                                          // each bean: lit from above, darker at its foot
            let b = paw(.zero, z, only: n), box = b.boundingRect
            var c = g; c.clip(to: b)
            c.fill(b.applying(CGAffineTransform(translationX: 0, y: -r*0.055)), with: .linearGradient(Gradient(colors: gold ? [hx(0xFFE88C), hx(0xFFC93E), hx(0xFBB02A)] : [hx(0xF1F3F8), hx(0xDCE0E9), hx(0xCDD2DE)]),
                   startPoint: P(box.midX, box.minY), endPoint: P(box.midX, box.maxY)))
            let hw = box.width * (n == 0 ? 0.30 : 0.36), hh = box.height * (n == 0 ? 0.17 : 0.24)
            c.translateBy(x: box.midX - box.width * (n == 0 ? 0.13 : 0.14), y: box.minY + box.height * (n == 0 ? 0.24 : 0.26)); c.rotate(by: .degrees(n == 0 ? -24 : -28))
            c.fill(Path(ellipseIn: CGRect(x: -hw/2, y: -hh/2, width: hw, height: hh)), with: .color(.white.opacity(gold ? 0.85 : 0.7)))
        }
    }
    /// `spin` turns it round its upright axis; `fill` is how far the gold has risen.
    func coin(_ g0: GraphicsContext, _ c: CGPoint, _ r: Double, spin: Double = 0, rot: Double = 0, sx: Double = 1, sy: Double = 1, fill: Double = 1, wave: Double = 0) {
        var g = g0
        g.translateBy(x: c.x, y: c.y); g.rotate(by: .degrees(rot)); g.scaleBy(x: sx, y: sy)
        let cs = cos(spin), th = sin(spin) * r * 0.20, w = max(0.035, abs(cs))
        if abs(th) > 0.4 {                                       // the coin's edge
            let solid = paw(.zero, r * Film.big)
            for layer in 0...1 {
                for q in stride(from: 1.0, through: 0, by: -0.125) {
                    var e = g; e.translateBy(x: -th * q, y: 0); e.scaleBy(x: w, y: 1)
                    if layer == 0 { e.stroke(solid, with: .color(fill > 0.5 ? ink : hx(0x9BA2B2)), style: StrokeStyle(lineWidth: r*0.105, lineJoin: .round)) }
                    else { e.fill(solid, with: .color(fill > 0.5 ? hx(0xD07F0C) : hx(0xA9B0C0))) }
                }
            }
        }
        g.scaleBy(x: w, y: 1)
        if fill < 1 { coinFace(g, r, gold: false) }
        if fill > 0 {
            if fill < 1 {
                var p = Path(); let y = mix(r*1.15, -r*1.15, fill)
                p.move(to: P(-r*1.1, r*1.2))
                for n in 0...30 { let x = -r*1.1 + Double(n)/30*r*2.2; p.addLine(to: P(x, y + sin(x/r*4.5 + wave) * r*0.07)) }
                p.addLine(to: P(r*1.1, r*1.2)); p.closeSubpath()
                var c2 = g; c2.clip(to: p); coinFace(c2, r, gold: true)
                var l = g; l.clip(to: paw(.zero, r * Film.big)); l.stroke(p, with: .color(.white.opacity(0.9)), lineWidth: r*0.05)
            } else { coinFace(g, r, gold: true) }
        }
    }
    static let cracks: [[CGPoint]] = (0..<7).map { n in
        let a = (Double(n) + 0.25 * rnd(n, 9)) / 7 * 2 * .pi + 0.3
        return (0...5).map { i in
            let q = Double(i)/5 * 1.0, j = a + (i == 0 || i == 5 ? 0 : (rnd(n*7+i, 4) - 0.5) * 0.55)
            return P(cos(j)*q, sin(j)*q)
        }
    }

    // MARK: before the burst
    func early(_ g: GraphicsContext, _ t: Double) {
        let y = coinY(t)
        // the number waits, unlit
        let na = pr(t, 0.30, 0.45) * (1 - pr(t, charge - 0.1, charge + 0.25))
        if na > 0 {
            let s = 0.6 + 0.4 * spring(t - 0.30, 15, 8)
            let press = -0.13 * wob(t - 0.235, 24, 9) - 0.16 * pr(t, jump - 0.14, jump - 0.02) * (t < jump ? 1 : 0) + (t >= jump ? 0.12 * wob(t - jump, 26, 8) : 0)
            number(g, t, centre: digits, scale: s, squash: 1 + press, alpha: na, lit: 0)
        }
        // shadow on the number's top
        let near = cl(1 - (rest - y) / 260) * (t < jump ? 1 : 1 - pr(t, jump, jump + 0.25))
        if near > 0 {
            var sd = g; sd.translateBy(x: 201, y: 501); sd.scaleBy(x: 1, y: 0.1)
            sd.fill(circ(.zero, 42*near), with: .radialGradient(Gradient(colors: [hx(0x3B4A7A, 0.3*near), hx(0x3B4A7A, 0)]), center: .zero, startRadius: 0, endRadius: 42*near))
        }

        let q = t - charge
        var r = coinR, sx = 1.0, sy = 1.0, rot = 0.0, spin = 0.0, fill = 0.0, x = 201.0, yy = y
        // landing squashes, then a sleepy rock left and right
        let hit = wob(t - 0.225, 26, 8); sy -= 0.16*hit; sx += 0.12*hit
        rot += 9 * sin(pr(t, 0.62, 1.04) * 2 * .pi) * sin(pr(t, 0.62, 1.04) * .pi)
        let duck = sin(pr(t, jump - 0.20, jump + 0.06) * .pi)
        sy -= 0.30 * duck; sx += 0.22 * duck; yy += 15 * duck * (t < jump ? 1 : 0.4)
        fill = eio(pr(t, gold - 0.12, gold + 0.22))
        if t > jump {
            let j = pr(t, jump, charge)
            spin = eo(j) * 4 * .pi
            let st = sin(pr(t, jump, jump + 0.3) * .pi); sy += 0.18*st; sx -= 0.12*st
        }
        // charging: it draws itself in and trembles harder and harder
        if q > 0 {
            let p = pr(t, charge, burst)
            r *= 1 - 0.15 * eio(p) + 0.03 * sin(q * 16) * p
            if t > burst - 0.07 { r *= 1 + 1.6 * pr(t, burst - 0.07, burst) }
            x += sin(q * 83) * 4.2 * p*p; yy += cos(q * 97) * 3.4 * p*p; rot += sin(q * 71) * 6 * p*p
            // glow behind
            let gr = 150 + 60*p
            g.fill(circ(P(x, yy), gr), with: .radialGradient(Gradient(stops: [.init(color: hx(0xFFD45E, 0.75*p), location: 0.2), .init(color: hx(0xFFE9A6, 0.35*p), location: 0.55), .init(color: hx(0xFFF3CF, 0), location: 1)]), center: P(x, yy), startRadius: 0, endRadius: gr))
            // light drawn in from around
            for n in 0..<34 {
                let per = 0.42 + 0.2*rnd(n, 3), f = (q/per + rnd(n, 1)); let c = f - floor(f)
                let a = (Double(n) + rnd(n, Int(floor(f)) + 5)) / 34 * 2 * .pi
                let d0 = 230.0 - 165.0 * ei(c) , len = 10 + 34 * c * (1 - c) * 2.4
                let al = min(1, c*4) * (1 - pow(c, 6)) * min(1, q*5)
                var l = Path(); l.move(to: P(x + cos(a)*d0, yy + sin(a)*d0)); l.addLine(to: P(x + cos(a)*(d0 + len), yy + sin(a)*(d0 + len)))
                g.stroke(l, with: .color((n % 3 == 0 ? hx(0x86A2F8) : hx(0xFFC02E)).opacity(al)), style: StrokeStyle(lineWidth: 2.2 + 2.6*rnd(n, 8), lineCap: .round))
            }
        }
        // sparks left behind on the way up
        if t > jump {
            for n in 0..<22 {
                let born = jump + 0.02 + 0.5*rnd(n, 1), a = t - born
                guard a > 0, a < 0.6 else { continue }
                let by = coinY(born) + 40, side = (rnd(n, 2) - 0.5) * 110
                g.fill(star(P(201 + side*(0.4 + a*1.6), by + 110*a*a + 20*a), (4 + 8*rnd(n, 3)) * sin(a/0.6 * .pi), a*3), with: .color(n % 3 == 0 ? hx(0x86A2F8) : hx(0xFFBE2E)))
            }
        }
        coin(g, P(x, yy), r, spin: spin, rot: rot, sx: sx, sy: sy, fill: fill, wave: t*14)
        // cracks with light coming through
        if q > 0.12 {
            let p = pr(t, charge + 0.12, burst - 0.04)
            var c = g; c.translateBy(x: x, y: yy); c.rotate(by: .degrees(rot)); c.translateBy(x: 0, y: r*0.40)     // the pad's middle
            for (n, line) in Self.cracks.enumerated() {
                let go = cl(p*1.5 - Double(n % 4)*0.14)
                guard go > 0 else { continue }
                let end = line[5], a = atan2(end.y, end.x)
                if go > 0.75 {                                   // a beam out of each open crack
                    let f = (go - 0.75)*4 * (0.75 + 0.25*sin(t*40 + Double(n)*2)), L = r*(1 + 1.5*f)
                    var b = Path(); b.move(to: P(cos(a)*r*0.3, sin(a)*r*0.3)); b.addLine(to: P(cos(a-0.10)*L, sin(a-0.10)*L)); b.addLine(to: P(cos(a+0.10)*L, sin(a+0.10)*L)); b.closeSubpath()
                    c.fill(b, with: .radialGradient(Gradient(colors: [hx(0xFFFFFF, 0.95*f), hx(0xFFE07A, 0)]), center: .zero, startRadius: r*0.3, endRadius: L))
                }
                var k = c; k.clip(to: paw(P(0, -r*0.40), r * Film.big))
                var l = Path(); l.move(to: .zero)
                for i in 1...5 { l.addLine(to: P(line[i].x*r*1.35, line[i].y*r*1.35)) }
                let cut = l.trimmedPath(from: 0, to: go)
                k.stroke(cut, with: .color(hx(0xFFF2B8, 0.6)), style: StrokeStyle(lineWidth: r*0.14*go, lineCap: .round, lineJoin: .round))
                k.stroke(cut, with: .color(hx(0x8A4B00)), style: StrokeStyle(lineWidth: r*0.065, lineCap: .round, lineJoin: .miter))
                k.stroke(cut, with: .color(.white), style: StrokeStyle(lineWidth: r*0.04*go, lineCap: .round, lineJoin: .miter))
            }
            let core = eio(p)
            c.fill(circ(.zero, r*0.95*core), with: .radialGradient(Gradient(colors: [.white.opacity(core), .white.opacity(0)]), center: .zero, startRadius: 0, endRadius: r*0.95*core + 0.1))
        }
    }

    // MARK: after the burst
    func feet(_ t: Double) -> Double {
        if t < fall {
            let b = t - burst
            return 402.0 - 26 * spring(b, 7, 5) + 5 * sin(b * 3.4)
        }
        let top = 402 - 26 * spring(fall - burst, 7, 5) + 5 * sin((fall - burst) * 3.4)
        // a little lift, then down hard
        if t < land { let p = pr(t, fall, land); return top - 26 * sin(min(1, p*1.6) * .pi) * (p < 0.625 ? 1 : 0) + (foot - top) * pow(p, 3.2) }
        var y = foot
        let h = t - (today + 0.02)                                // a happy hop when today is filled
        if h > 0, h < 0.36 { y -= 24 * sin(h/0.36 * .pi) }
        let h2 = h - 0.36; if h2 > 0, h2 < 0.24 { y -= 9 * sin(h2/0.24 * .pi) }
        return y
    }
    func late(_ g: GraphicsContext, _ t: Double) {
        let b = t - burst, l = t - land, u = up(t)
        // shock rings
        for n in 0..<3 {
            let p = pr(b, Double(n)*0.07, 0.62 + Double(n)*0.1)
            if p > 0, p < 1 { g.stroke(circ(P(201, 318), 50 + 330*eo(p)), with: .color((n == 1 ? hx(0xFFD45E) : .white).opacity(0.85*(1-p))), lineWidth: mix(18 - Double(n)*4, 0.5, eo(p))) }
        }
        confetti(g, t, front: false)
        shards(g, b)

        // the number
        let na = pr(t, fall - 0.22, fall + 0.02)
        if na > 0 {
            var sq = 1.0
            if l > 0 { sq -= 0.26 * exp(-9*l) * cos(24*max(0, l - 0.04)) * (1 - exp(-42*l)) }
            let hopLand = t - (today + 0.38); sq -= 0.07 * (hopLand > 0 ? exp(-10*hopLand) * sin(26*hopLand) : 0)
            number(g, t, centre: digits - u, scale: 1, squash: sq, alpha: na, lit: 1)
        }
        // dust to both sides as Mei lands
        if l > 0, l < 0.7 {
            for n in 0..<14 {
                let s = n % 2 == 0 ? 1.0 : -1.0, a = rnd(n, 2), p = eo(l/0.7)
                let c = P(201 + s*(38 + (34 + 74*a)*p), foot - (5 + 26*rnd(n, 3))*p)
                g.fill(circ(c, (4 + 8*rnd(n, 4)) * (0.4 + 0.6*p) * (1 - ei(l/0.7))), with: .color(.white.opacity(0.9*(1 - l/0.7))))
            }
            let p = eo(l/0.5)
            g.stroke(Path(ellipseIn: CGRect(x: 201 - 50 - 125*p, y: foot - 7 - 17*p, width: 100 + 250*p, height: 14 + 34*p)), with: .color(.white.opacity(0.8*(1-p))), lineWidth: 5*(1-p) + 0.4)
        }
        mei(g, t, u)
        confetti(g, t, front: true)

        // "day streak"
        let d = t - label
        if d > 0 {
            for (n, ch) in Array("day streak").enumerated() {
                let q = d - Double(n)*0.028, s = spring(q, 13, 8)
                guard q > 0 else { continue }
                var c = g; c.opacity = min(1, q*9)
                c.translateBy(x: Film.labelX[n] + 201, y: digits + 59 - u + 18*(1 - s)); c.scaleBy(x: 0.7 + 0.3*s, y: 0.7 + 0.3*s)
                c.draw(Text(String(ch)).font(.custom("Nunito-ExtraBold", fixedSize: 21)).foregroundColor(.white), at: .zero, anchor: .leading)
            }
        }
        weekRow(g, t)
        cta(g, t)
    }
    static var labelX: [Double] = []

    func mei(_ g0: GraphicsContext, _ t: Double, _ u: Double) {
        let b = t - burst, l = t - land, sh = t - shades
        var g = g0
        let y = feet(t) - u
        // shadow on the digits
        if l > -0.1 {
            let hgt = cl((foot - u - y)/60)
var sd = g; sd.translateBy(x: 201, y: foot + 1 - u); sd.scaleBy(x: 1, y: 0.085)     // soft on every side
            sd.fill(circ(.zero, 56), with: .radialGradient(Gradient(colors: [hx(0x24389A, 0.42*(1 - hgt*0.7)), hx(0x24389A, 0)]), center: .zero, startRadius: 12, endRadius: 56))
        }
        let grow = mix(0.25, 1.16, spring(b, 12, 7)), s = mix(grow, 1, eio(pr(t, fall, land)))
        var sx = 1.0, sy = 1.0, rot = 0.0
        sy += 0.22 * wob(b, 15, 6); sx -= 0.14 * wob(b, 15, 6)
        rot += 5 * sin(b * 4.2) * (1 - pr(t, fall, land)) * min(1, b*3)
        if t > fall { let p = ei(pr(t, fall, land)) * (l > 0 ? exp(-38*l) : 1); sy += 0.20*p; sx -= 0.12*p }
        if l > 0 { let w = exp(-7.5*l) * cos(21*max(0, l - 0.045)) * (1 - exp(-38*l)); sy -= 0.30*w; sx += 0.24*w }
        if sh > 0 { let w = exp(-10*sh) * sin(26*sh); sy -= 0.10*w; sx += 0.07*w }
        let h = t - (today + 0.02)
        let duck = sin(pr(h, -0.12, 0.05) * .pi); sy -= 0.10*duck; sx += 0.08*duck
        if h > 0.36 { let w = exp(-10*(h - 0.36)) * sin(24*(h - 0.36)); sy -= 0.10*w; sx += 0.08*w }
        let toss = sin(pr(t, hop - 0.22, hop + 0.06) * .pi); sy -= 0.08*toss; sx += 0.05*toss
        let calm = pr(t, land + 0.6, land + 1.2)
        sy += 0.012 * sin(t * 2.3) * calm
        rot += 1.5 * sin(t * 1.7) * calm
        let pk = eio(pr(t, peek, peek + 0.3)) * (1 - eio(pr(t, peek + 1.0, peek + 1.22)))
        rot += 4 * pk

        g.translateBy(x: 203, y: y); g.rotate(by: .degrees(rot)); g.scaleBy(x: k*s*sx, y: k*s*sy); g.translateBy(x: -258, y: -667)

        func part(_ n: String, dx: Double = 0, dy: Double = 0, rot: Double = 0, at p: CGPoint = .zero, scale: Double = 1) {
            guard let q = parts[n] else { fatalError(n) }
            var c = g
            c.translateBy(x: p.x + dx, y: p.y + dy); c.rotate(by: .degrees(rot)); c.scaleBy(x: scale, y: scale); c.translateBy(x: -p.x, y: -p.y)
            c.draw(q.img, in: q.box)
        }
        // light round Mei as the coin opens
        if b < 0.9 { g.fill(circ(P(258, 390), 420), with: .radialGradient(Gradient(colors: [hx(0xFFF6D0, 0.95*(1 - b/0.9)), hx(0xFFE07A, 0)]), center: P(258, 390), startRadius: 60, endRadius: 420)) }

        let happy = max(1 - pr(t, land + 0.5, land + 1), sin(pr(h, -0.1, 1.2) * .pi))
        part("RigTail", rot: mix(7*sin(t*3.6), 13*sin(t*12.5), happy), at: P(415, 588))
        part("RigBodyBare")

        // face
        var eyes = "RigEyesWow", mouth = "RigMouthOpen"
        if t > fall - 0.02 { eyes = "RigEyesClosed" }
        if l > 0.10 { eyes = "RigEyesHappy" }
        if l > 0.62 { eyes = "RigEyesOpen"; mouth = "RigMouthSmall" }
        if l > 0.74, l < 0.80 || (l > 0.86 && l < 0.9) { eyes = "RigEyesHalf" } else if l >= 0.80, l <= 0.86 { eyes = "RigEyesClosed" }
        if sh > 0 { mouth = "RigMouthSmile" }
        if h > 0, h < 1.1 { mouth = "RigMouthOpen" }
        if pk > 0.5, t > peek + 0.52, t < peek + 0.86 { eyes = "EyesWink" }
        if sh < 0 || pk > 0 {
            let keep = g.opacity; g.opacity = sh < 0 ? 1 : cl(pk*2.5); part(eyes); g.opacity = keep
        }
        part(mouth)

        // sunglasses: they fall turning, land with a bounce, and catch the light
        let away = t - (shades - 0.46)
        if away > 0 {
            let p = pr(away, 0, 0.46)
            let dy = (t < shades ? -760 * (1 - pow(p, 1.7)) : -26 * abs(sin(sh*13)) * exp(-7*sh)) + 72*pk
            let rr = t < shades ? -560 * (1 - p) : 9 * wob(sh, 22, 6) - 5*pk
            part("Glasses", dx: -3*pk, dy: dy, rot: rr, at: P(260, 327))
            var lens = g; lens.translateBy(x: -3*pk, y: dy)
            let sw = pr(t, shades + 0.22, shades + 0.62), sw2 = pr(t, peek + 1.2, peek + 1.6)
            for q in [sw, sw2] where q > 0 && q < 1 {
                var c = lens; var m = circ(P(200.5, 321), 51); m.addPath(circ(P(318.5, 333.5), 51)); c.clip(to: m)
                let x = mix(110, 440, eio(q)); var band = Path()
                band.move(to: P(x, 250)); band.addLine(to: P(x + 34, 250)); band.addLine(to: P(x - 26, 400)); band.addLine(to: P(x - 60, 400)); band.closeSubpath()
                band.move(to: P(x + 46, 250)); band.addLine(to: P(x + 57, 250)); band.addLine(to: P(x - 3, 400)); band.addLine(to: P(x - 14, 400)); band.closeSubpath()
                c.fill(band, with: .color(.white.opacity(0.6)))
            }
            for (st, c) in [(shades + 0.46, P(341, 309)), (peek + 1.4, P(222, 297))] {
                let q = pr(t, st, st + 0.55)
                if q > 0, q < 1 {
                    let a = sin(q * .pi)
                    lens.fill(circ(c, 50*a), with: .radialGradient(Gradient(colors: [.white.opacity(0.75*a), .white.opacity(0)]), center: c, startRadius: 0, endRadius: 50*a + 0.1))
                    lens.fill(star(c, 40*a, q*1.2), with: .color(.white))
                    lens.fill(star(c, 19*a, q*1.2 + .pi/4), with: .color(.white.opacity(0.9)))
                }
            }
        }
        // paws
        let cheer = max(spring(b - 0.03, 12, 7) * (1 - eio(pr(t, land + 0.35, land + 0.7))), sin(pr(h, -0.02, 1.15) * .pi) * 1.1)
        let pump = 7 * sin(t * 14) * cl(cheer)
        let give = sin(pr(t, hop - 0.12, hop + 0.5) * .pi)          // the right paw throws the coin up
        let push = sin(pr(t, peek + 0.92, peek + 1.5) * .pi)        // and pushes the glasses back
        let lp = max(cheer, give*1.45)
        part("RigPawL", dx: 11*lp + 8*push, dy: -45*lp + pump - 62*push, rot: 55*lp + 50*push, at: P(97, 465))
        let rp = cheer
        part("RigPawR", dx: -11*rp, dy: -45*rp - pump, rot: -55*rp, at: P(413, 465))
    }

    func number(_ g0: GraphicsContext, _ t: Double, centre: Double, scale: Double, squash: Double, alpha: Double, lit: Double) {
        var g = g0
        let size = 94.0, slot = 54.5, base = centre + 33.5          // the digits' foot
        g.translateBy(x: 201, y: base); g.scaleBy(x: scale * (2 - squash), y: scale * squash); g.translateBy(x: -201, y: -base)
        g.opacity = alpha
        let l = t - land
        for (n, pair) in [("2", "3"), ("9", "0")].enumerated() {
            let x = 201 + (Double(n) - 0.5) * slot
            let p = lit > 0 ? spring(l - 0.05 - Double(n)*0.09, 11, 8) : 0
            func digit(_ s: String, _ off: Double, gold: Bool, _ g: GraphicsContext) {
                let f = Font.custom("Nunito-Black", fixedSize: size)
                let at = P(x, centre + off)
                if lit == 0 { g.draw(Text(s).font(f).foregroundColor(hx(0xD3D8E6)), at: at); return }
                if !gold { g.draw(Text(s).font(f).foregroundColor(hx(0xC9D5FF)), at: at); return }
                for q in stride(from: 5.0, through: 1, by: -1) { g.draw(Text(s).font(f).foregroundColor(hx(q > 4 ? 0x2F47B5 : 0x3D5AD6)), at: P(at.x, at.y + q)) }
                var r = g.resolve(Text(s).font(f))
                r.shading = .linearGradient(Gradient(stops: [.init(color: .white, location: 0.28), .init(color: hx(0xFFF3C9), location: 0.5), .init(color: hx(0xFFCB45), location: 0.78)]), startPoint: P(at.x, at.y - size/2), endPoint: P(at.x, at.y + size/2))
                g.draw(r, at: at)
            }
            if p <= 0 { digit(pair.0, 0, gold: false, g); continue }
            if l > 1.1 { digit(pair.1, 0, gold: true, g); continue }
            // the old digit drops out below as the new one comes down, inside its own window
            var c = g; c.clip(to: Path(CGRect(x: x - slot*0.62, y: centre - 41, width: slot*1.24, height: 81)))
            digit(pair.0, 84*p, gold: false, c); digit(pair.1, 84*(p - 1), gold: true, c)
        }
        // light running over the new number
        let sh = pr(t, land + 0.75, land + 1.35)
        if lit > 0, sh > 0, sh < 1 {
            for (n, s) in ["3", "0"].enumerated() {
                let at = P(201 + (Double(n) - 0.5)*slot, centre), x = mix(110, 292, eio(sh))
                var r = g.resolve(Text(s).font(.custom("Nunito-Black", fixedSize: size)))
                r.shading = .linearGradient(Gradient(stops: [.init(color: .white.opacity(0), location: 0.35), .init(color: .white, location: 0.5), .init(color: .white.opacity(0), location: 0.65)]), startPoint: P(x - 60, at.y - 20), endPoint: P(x + 60, at.y + 20))
                g.draw(r, at: at)
            }
        }
    }

    // MARK: pieces in the air
    func shards(_ g: GraphicsContext, _ b: Double) {
        guard b < 1.5 else { return }
        for n in 0..<7 {
            let size = coinR * 1.12, z = size * Film.big
            var piece = paw(.zero, z, only: n < 4 ? n + 1 : 0)
            if n >= 4 {                                            // a jagged third of the pad
                let o = P(0, z*0.24), a0 = -.pi/2 + Double(n - 4) * 2 * .pi/3, a1 = a0 + 2 * .pi/3
                func ray(_ a: Double) -> [CGPoint] { (1...4).map { i in let d = z*0.16*Double(i), j = a + (i % 2 == 0 ? 0.16 : -0.16); return P(o.x + cos(j)*d, o.y + sin(j)*d) } }
                var w = Path(); w.move(to: o)
                for q in ray(a0) { w.addLine(to: q) }
                w.addLine(to: P(o.x + cos((a0 + a1)/2)*z, o.y + sin((a0 + a1)/2)*z))
                for q in ray(a1).reversed() { w.addLine(to: q) }
                w.closeSubpath(); piece = piece.intersection(w)
            }
            let mid = P(piece.boundingRect.midX, piece.boundingRect.midY), m = atan2(mid.y, mid.x)
            let far = (180 + 90*rnd(n, 21)) * (1 - exp(-5*b))
            var c = g; c.opacity = 1 - pr(b, 1.0, 1.5)
            c.translateBy(x: 201 + mid.x + cos(m)*far, y: 318 + mid.y + sin(m)*far*1.1 + 190*b*b)
            c.rotate(by: .degrees((rnd(n, 23) - 0.5) * 620 * b)); c.scaleBy(x: cos(b*(2 + 3*rnd(n, 24))), y: 1)
            c.translateBy(x: -mid.x, y: -mid.y)
            c.stroke(piece, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            var f = c; f.clip(to: piece); coinFace(f, size, gold: true)
        }
    }
    func confetti(_ g: GraphicsContext, _ t: Double, front: Bool) {
        let cols: [UInt32] = [0xFFC93C, 0xFFFFFF, 0xFF9DB8, 0xC6DAFF, 0xFFE48A, 0xFFB3C7, 0x9BEBCB]
        func burstOf(_ b: Double, _ o: CGPoint, _ count: Int, _ power: Double, _ seed: Int, upward: Bool) {
            guard b > 0, b < 4 else { return }
            for n in 0..<count where (n % 4 == 0 && !upward) == front {
                let i = n + seed
                var a = upward ? -.pi/2 + (rnd(i, 1) - 0.5)*2.3 : rnd(i, 1)*2 * .pi
                if front { a = (n % 8 == 0 ? 0 : .pi) + (rnd(i, 1) - 0.5)*1.3 }        // in front only at the sides, never over the face
                let v = power*(0.35 + 0.65*rnd(i, 2)), drag = 3.2 + 1.5*rnd(i, 3), e = (1 - exp(-drag*b))/drag
                let x = o.x + cos(a)*v*e + 14*sin(b*(2 + 3*rnd(i, 4)) + Double(i)) * min(1, b)
                let y = o.y + sin(a)*v*e + (95 + 70*rnd(i, 5)) * (b - (1 - exp(-2*b))/2)
                let size = (front ? 14.5 : 10.5) * (0.72 + 0.6*rnd(i, 6)), life = 2.2 + 1.5*rnd(i, 7)
                var c = g; c.opacity = min(1, b*20) * (1 - pr(b, life - 0.5, life)) * (front ? pr(abs(x - 201), 118, 150) : 1)
                guard c.opacity > 0 else { continue }
                c.translateBy(x: x, y: y); c.rotate(by: .degrees(Double(i*47) + (rnd(i, 8) - 0.5)*560*b))
                let flip = cos(b*(5 + 6*rnd(i, 9)) + Double(i)); c.scaleBy(x: 1, y: abs(flip)*0.92 + 0.08)
                let col = cols[i % cols.count], shade = Color(hx(col))
                switch i % 6 {
                case 0: c.fill(circ(.zero, size*0.5), with: .color(shade))
                case 1: c.fill(star(.zero, size*1.15), with: .color(shade))
                case 2: c.fill(paw(.zero, size*1.7), with: .color(shade))
                case 3:
                    var s = Path(); s.move(to: P(-size, 0)); s.addCurve(to: P(size, 0), control1: P(-size*0.3, -size), control2: P(size*0.3, size))
                    c.stroke(s, with: .color(shade), style: StrokeStyle(lineWidth: size*0.36, lineCap: .round))
                default: c.fill(Path(roundedRect: CGRect(x: -size*0.75, y: -size*0.42, width: size*1.5, height: size*0.84), cornerRadius: size*0.2), with: .color(shade))
                    if flip < 0 { c.fill(Path(roundedRect: CGRect(x: -size*0.75, y: -size*0.42, width: size*1.5, height: size*0.84), cornerRadius: size*0.2), with: .color(.black.opacity(0.14))) }
                }
            }
        }
        burstOf(t - burst, P(201, 318), 72, 1650, 0, upward: false)
        burstOf(t - land - 0.08, P(201, foot), 24, 1250, 200, upward: true)
    }

    // MARK: the week
    func slotX(_ n: Int) -> Double { 57 + Double(n) * 48 }
    let slotY = 617.0
    func weekRow(_ g0: GraphicsContext, _ t: Double) {
        let w = t - week
        guard w > 0 else { return }
        var g = g0
        let s = spring(w, 10, 8)
        g.opacity = min(1, w*6); g.translateBy(x: 0, y: 40*(1 - s))
        let card = Path(roundedRect: CGRect(x: 22, y: 560, width: 358, height: 90), cornerRadius: 28, style: .continuous)
        g.fill(card, with: .linearGradient(Gradient(colors: [.white.opacity(0.26), .white.opacity(0.15)]), startPoint: P(0, 560), endPoint: P(0, 650)))
        g.stroke(card, with: .linearGradient(Gradient(colors: [.white.opacity(0.55), .white.opacity(0.12)]), startPoint: P(0, 560), endPoint: P(0, 650)), lineWidth: 1.2)
        let done = t >= today
        // the coin's three hops: Monday, Tuesday, today
        let legs: [(Double, Double, CGPoint, CGPoint, Double)] = [
            (hop, hop + 0.36, P(144, 322), P(slotX(0), slotY), 120),
            (hop + 0.36, hop + 0.60, P(slotX(0), slotY), P(slotX(1), slotY), 44),
            (hop + 0.60, today, P(slotX(1), slotY), P(slotX(2), slotY), 66)]
        for n in 0..<7 {
            let q = w - 0.10 - Double(n)*0.055, p = spring(q, 14, 8)
            guard q > 0 else { continue }
            keepGold = look == 2 && n == 2 && done; defer { keepGold = false }
            let x = slotX(n), tap = n < 2 ? t - legs[n].1 : t - today
            let bump = n < 3 && tap > 0 ? wob(tap, 24, 9) : 0
            g.draw(Text(["M","T","W","T","F","S","S"][n]).font(.custom("Nunito-ExtraBold", fixedSize: 12)).foregroundColor(n == 2 ? (done ? hx(0xFFE07A) : .white) : .white.opacity(0.85)), at: P(x, 580 + 8*(1 - p)))
            if n < 2 || (n == 2 && done) {
                if n == 2 { g.fill(circ(P(x, slotY), 29), with: .radialGradient(Gradient(colors: [hx(0xFFE07A, 0.55), hx(0xFFE07A, 0)]), center: P(x, slotY), startRadius: 8, endRadius: 27 + 2*sin(t*3))) }
                coin(g, P(x, slotY + 5*bump), (n == 2 ? 17.5 : 16) * max(0.01, p), spin: n < 2 ? (1 - eo(q/0.5)) * 2 * .pi : 0, sx: 1 + 0.26*bump, sy: 1 - 0.26*bump)
            } else {
                g.fill(paw(P(x, slotY), 15.5*Film.big*p), with: .color(hx(0x3D5AD6, n == 2 ? 0.55 : 0.32)))
                if n == 2 { g.stroke(paw(P(x, slotY), (15.5*p + 0.8*sin(t*6))*Film.big), with: .color(.white), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round)) }
            }
        }
        // ring and sparks on today
        keepGold = look == 2; defer { keepGold = false }
        let d = t - today
        if d > 0, d < 0.7 {
            let p = eo(d/0.7), c = P(slotX(2), slotY)
            for n in 0..<10 {
                let a = Double(n)/10 * 2 * .pi + 0.2, r0 = 21 + 25*p
                var l = Path(); l.move(to: P(c.x + cos(a)*r0, c.y + sin(a)*r0)); l.addLine(to: P(c.x + cos(a)*(r0 + 11*(1-p)), c.y + sin(a)*(r0 + 11*(1-p))))
                g.stroke(l, with: .color(hx(0xFFE07A, 1 - p*p)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            }
        }
        // the flying coin
        for (n, leg) in legs.enumerated() where t >= leg.0 && t < leg.1 {
            let p = (t - leg.0)/(leg.1 - leg.0)
            let x = mix(leg.2.x, leg.3.x, p), y = mix(leg.2.y, leg.3.y, n == 0 ? p*p : p) - leg.4 * 4 * p * (1 - p)
            for m in 1...5 {                                    // a tail of sparks
                let b = p - Double(m)*0.07; guard b > 0 else { continue }
                let bx = mix(leg.2.x, leg.3.x, b), by = mix(leg.2.y, leg.3.y, n == 0 ? b*b : b) - leg.4*4*b*(1 - b)
                g.fill(star(P(bx, by), 9 - Double(m)*1.3, t*5), with: .color(hx(m % 2 == 0 ? 0xFFFFFF : 0xFFE07A, 1 - Double(m)*0.15)))
            }
            coin(g, P(x, y), 17 * min(1, 0.3 + p*6 + Double(n)), spin: (n == 0 ? 4 : 2) * .pi * p)
        }
    }
    func cta(_ g0: GraphicsContext, _ t: Double) {
        let b = t - button
        guard b > 0 else { return }
        var g = g0
        let s = spring(b, 11, 8)
        g.opacity = min(1, b*7); g.translateBy(x: 201, y: 764 + 60*(1 - s)); g.scaleBy(x: 0.9 + 0.1*s, y: 0.9 + 0.1*s)
        let r = CGRect(x: -150, y: -26, width: 300, height: 52)
        g.fill(Path(roundedRect: r.offsetBy(dx: 0, dy: 4), cornerRadius: 22, style: .continuous), with: .color(hx(0x3F59C9)))
        let face = Path(roundedRect: r, cornerRadius: 22, style: .continuous)
        g.fill(face, with: .linearGradient(Gradient(colors: [.white, hx(0xF0F4FF)]), startPoint: P(0, -30), endPoint: P(0, 30)))
        g.draw(Text("Keep it going").font(.custom("Nunito-ExtraBold", fixedSize: 17)).foregroundColor(hx(0x3D5AD6)), at: P(0, 0))
        let q = pr(t, button + 0.65, button + 1.25)
        if q > 0, q < 1 {
            var c = g; c.clip(to: face); let x = mix(-230, 230, eio(q)); var p = Path()
            p.move(to: P(x, -34)); p.addLine(to: P(x + 46, -34)); p.addLine(to: P(x + 16, 34)); p.addLine(to: P(x - 30, 34)); p.closeSubpath()
            c.fill(p, with: .color(hx(0x9FB4FF, 0.35)))
        }
    }
}

struct FilmView: View {
    var t: Double
    var body: some View { Canvas(opaque: true, rendersAsynchronously: false) { g, _ in if pushOn { Push().draw(g, t) } else if trailOn { Trail().draw(g, t) } else { Film().draw(&g, t) } }.frame(width: 402, height: 874) }
}

// MARK: rendering
let S = 3.0, PW = 1206, PH = 2622, N4 = PW*PH*4
@MainActor final class Shooter {
    var buf = [UInt8](repeating: 0, count: N4)
    let ctx: CGContext
    var acc = [Float](repeating: 0, count: N4), tmp = [Float](repeating: 0, count: N4)
    init() {
        ctx = buf.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: PW, height: PH, bitsPerComponent: 8, bytesPerRow: PW*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)! }
        ctx.interpolationQuality = .high
    }
    func one(_ t: Double) {
        let r = ImageRenderer(content: FilmView(t: t)); r.scale = S; r.isOpaque = true
        r.render(rasterizationScale: S) { _, draw in
            ctx.saveGState(); ctx.scaleBy(x: S, y: S); draw(ctx); ctx.restoreGState()
        }
    }
    /// Averages a few moments inside the frame: real motion blur.
    func frame(_ t: Double, _ n: Int) {
        if n == 1 { one(t); return }
        vDSP_vclr(&acc, 1, vDSP_Length(N4))
        for i in 0..<n {
            one(t + (Double(i)/Double(n)) * 0.55/60)
            vDSP_vfltu8(ctx.data!.assumingMemoryBound(to: UInt8.self), 1, &tmp, 1, vDSP_Length(N4))
            vDSP_vadd(acc, 1, tmp, 1, &acc, 1, vDSP_Length(N4))
        }
        var k = 1/Float(n); vDSP_vsmul(acc, 1, &k, &acc, 1, vDSP_Length(N4))
        vDSP_vfixru8(acc, 1, ctx.data!.assumingMemoryBound(to: UInt8.self), 1, vDSP_Length(N4))
    }
}
let pushOn = ProcessInfo.processInfo.environment["FILM"] == "push"
let trailOn = ProcessInfo.processInfo.environment["FILM"] == "trail"
func samples(_ t: Double) -> Int {
    if pushOn { return Push.samples(t) }
    if trailOn { return Trail.samples(t) }
    if t >= 2.58 && t <= 3.0 || t >= 3.64 && t <= 3.8 { return 18 }
    for (a, b) in [(0.0, 0.4), (1.1, 2.0), (2.45, 3.1), (3.44, 4.05), (4.3, 4.95), (6.3, 7.5)] where t >= a && t <= b { return 8 }
    return 3
}

@main struct Main {
    @MainActor static func main() {
        let a = CommandLine.arguments, dir = "/private/tmp/claude-501/s/661972197876/scratchpad/sk/"
        for f in ["Black", "ExtraBold"] { CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "/Users/MAC/adhdy/adhdy/Theme/Fonts/Nunito-\(f).ttf") as CFURL, .process, nil) }
        look = Int(ProcessInfo.processInfo.environment["LOOK"] ?? "0")!
        loadParts(dir + "art")
        // letter places for "day streak"
        let font = CTFontCreateWithName("Nunito-ExtraBold" as CFString, 21, nil), word = "day streak"
        func width(_ s: String) -> Double { Double(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.init(kCTFontAttributeName as String): font])), nil, nil, nil)) }
        let full = width(word); Film.labelX = (0..<word.count).map { width(String(word.prefix($0))) - full/2 }
        let sh = Shooter()
        if a[1] == "sheet" {                                    // sheet out width cols t t t ...
            let w = Int(a[3])!, cols = Int(a[4])!, ts = a[5...].map { Double($0)! }, h = w*PH/PW, rows = (ts.count + cols - 1)/cols
            let c = CGContext(data: nil, width: w*cols, height: h*rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            c.interpolationQuality = .high
            let t0 = Date()
            for (i, t) in ts.enumerated() { sh.frame(t, 1); c.draw(sh.ctx.makeImage()!, in: CGRect(x: (i % cols)*w, y: (rows - 1 - i/cols)*h, width: w - 3, height: h - 3)) }
            print("per draw", -t0.timeIntervalSinceNow/Double(ts.count))
            let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, "public.png" as CFString, 1, nil)!
            CGImageDestinationAddImage(d, c.makeImage()!, nil); CGImageDestinationFinalize(d)
            return
        }
        // seg out from to : frames from..<to as ProRes; join later
        let from = Int(a[3])!, to = Int(a[4])!, url = URL(fileURLWithPath: a[2]); try? FileManager.default.removeItem(at: url)
        let wr = try! AVAssetWriter(outputURL: url, fileType: .mov)
        let inp = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.proRes422HQ, AVVideoWidthKey: PW, AVVideoHeightKey: PH,
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_IEC_sRGB, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2]])
        let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: inp, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: PW, kCVPixelBufferHeightKey as String: PH])
        wr.add(inp); wr.startWriting(); wr.startSession(atSourceTime: .zero)
        for f in from..<to {
            autoreleasepool {
                let t = Double(f)/60; sh.frame(t, samples(t))
                var pb: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pb)
                CVPixelBufferLockBaseAddress(pb!, []); let row = CVPixelBufferGetBytesPerRow(pb!), base = CVPixelBufferGetBaseAddress(pb!)!
                for y in 0..<PH { memcpy(base + y*row, sh.ctx.data! + y*PW*4, PW*4) }
                CVPixelBufferUnlockBaseAddress(pb!, [])
                while !inp.isReadyForMoreMediaData { usleep(2000) }
                ad.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(f - from), timescale: 60))
            }
        }
        inp.markAsFinished(); let sem = DispatchSemaphore(value: 0); wr.finishWriting { sem.signal() }; sem.wait()
        print("seg done", from, to, wr.status == .completed)
    }
}
