import SwiftUI

/// The second streak film: the streak is a trail of Mei's paw prints, and together they draw the number.
struct Trail {
    static let length = 11.1
    let W = 402.0, H = 874.0, k = 0.3185
    let floor = P(201, 622)                          // where Mei stands in the end
    static let moons: Set<Int> = [10, 19]            // rest days
    let r = 14.2                                     // a print's size

    // MARK: where the prints are: 14 on the 3, 16 on the 0
    static func along(_ pts: [CGPoint], _ n: Int, closed: Bool) -> [CGPoint] {
        var d = [0.0]; for i in 1..<pts.count { d.append(d[i-1] + hypot(pts[i].x - pts[i-1].x, pts[i].y - pts[i-1].y)) }
        return (0..<n).map { i in
            let w = d.last! * Double(i) / Double(closed ? n : n - 1); let j = max(1, d.firstIndex { $0 >= w } ?? pts.count - 1)
            let f = (w - d[j-1]) / max(0.001, d[j] - d[j-1]); return P(mix(pts[j-1].x, pts[j].x, f), mix(pts[j-1].y, pts[j].y, f))
        }
    }
    static let prints: [CGPoint] = {
        func arc(_ c: CGPoint, _ rx: Double, _ ry: Double, _ a: Double, _ b: Double) -> [CGPoint] {
            (0...80).map { i in let q = mix(a, b, Double(i)/80) * .pi/180; return P(c.x + cos(q)*rx, c.y + sin(q)*ry) } }
        // the 3: its upper bow, one print in the notch, its lower bow
        let upper = along(arc(P(101, 170), 59, 53, -158, 38), 6, closed: false), lower = along(arc(P(98, 281), 66, 57, -42, 156), 7, closed: false)
        let zero = arc(P(287, 227), 72, 111, 90 - 22.5, 90 - 22.5 - 360)    // the last one is at the bottom, nearest to Mei
        return upper + [P(105, 222)] + lower + along(zero, 16, closed: true)
    }()
    /// When Mei lands on each print: slow at first, then faster and faster.
    static let times: [Double] = {
        var t = 0.62, d = 0.44, out = [0.62]
        for n in 1..<29 { t += n == 14 ? 0.42 : d; out.append(t); d = max(0.085, d*0.82) }      // the 15th is the long leap from the 3 to the 0
        return out
    }()
    static let end = times[28]
    static let pull = end + 0.10, off = end + 0.72, down = off + 0.46, leap = down + 0.92, stamp = leap + 0.26
    static let back = stamp + 0.44, label = stamp + 0.95, shades = stamp + 1.55, button = stamp + 2.0, peek = stamp + 2.75
    static func samples(_ t: Double) -> Int {
        if t > 1.9 && t < off { return 12 }
        if t < 1.9 || (t > off && t < down + 0.15) || (t > leap - 0.1 && t < back + 0.2) || (t > shades - 0.1 && t < shades + 0.2) { return 8 }
        return 3
    }

    // MARK: Mei's way along the prints (in the page's own measure)
    func hopping(_ t: Double) -> (at: CGPoint, lift: Double, phase: Double, n: Int, len: Double) {
        let T = Self.times, q = Self.prints
        if t < T[0] { let p = pr(t, 0.12, T[0]); return (P(mix(q[0].x - 75, q[0].x, p), mix(q[0].y + 6, q[0].y, p)), sin(p * .pi), p, -1, T[0] - 0.12) }
        guard let n = T.lastIndex(where: { $0 <= t }), n < 28 else { return (q[28], 0, 0, 28, 1) }
        let len = T[n+1] - T[n], rest = len > 0.2 ? 0.16 : 0.0, p = pr(t, T[n] + len*rest, T[n+1])
        return (P(mix(q[n].x, q[n+1].x, p), mix(q[n].y, q[n+1].y, p)), sin(p * .pi), p, n, len)
    }
    func camera(_ t: Double) -> (c: CGPoint, z: Double) {
        var x = 0.0, y = 0.0
        for i in 0..<12 { let a = hopping(max(0.5, min(Self.end, t - 0.165 + Double(i)*0.03))).at; x += a.x/12; y += a.y/12 }
        let out = eio(pr(t, Self.pull, Self.pull + 0.8))
        let wide = 1 - 0.28*sin(pr(t, Self.times[13] - 0.25, Self.times[14] + 0.25) * .pi)      // a step back for the long leap
        let z = exp(mix(log((3.1 - 0.5*pr(t, 0.6, Self.end))*wide), 0, out))
        return (P(mix(x, 201, out), mix(y, 480, out)), z)
    }
    func lit(_ t: Double) -> Double { eio(pr(t, Self.stamp, Self.stamp + 1.0)) }

    func draw(_ g0: GraphicsContext, _ t: Double) {
        look = 1; keepGold = false
        var g = g0
        let kick = 5 * wob(t - Self.stamp, 60, 10); g.translateBy(x: 0, y: kick)
        let cam = camera(t)
        func onScreen(_ p: CGPoint) -> CGPoint { P(201 + (p.x - cam.c.x)*cam.z, 480 + (p.y - cam.c.y)*cam.z) }
        page(g, t, cam.c, cam.z)
        for n in 0..<29 where t >= Self.times[n] { footprint(g, t, n, onScreen(Self.prints[n]), cam.z) }
        today(g, t, onScreen(Self.prints[29]), cam.z)
        ground(g, t)
        actor(g, t, cam.z, onScreen)
        counter(g, t)
        ending(g, t)
    }

    // MARK: page: a pale morning that turns into our blue when today is stamped
    func page(_ g: GraphicsContext, _ t: Double, _ c: CGPoint, _ z: Double) {
        let all = Path(CGRect(x: -20, y: -20, width: W + 40, height: H + 40)), w = lit(t)
        g.fill(all, with: .linearGradient(Gradient(colors: [hx(0xD3DFFF), hx(0xEDF2FF)]), startPoint: .zero, endPoint: P(0, H)))
        g.fill(all, with: .linearGradient(Gradient(stops: [.init(color: hx(0x86A2F8, w), location: 0), .init(color: hx(0x6C8CF5, w), location: 0.5), .init(color: hx(0x5F7EEF, w), location: 1)]), startPoint: .zero, endPoint: P(0, H)))
        g.fill(circ(P(201, 250), 330), with: .radialGradient(Gradient(colors: [.white.opacity(0.75 - 0.45*w), .white.opacity(0)]), center: P(201, 250), startRadius: 0, endRadius: 330))
        // clouds, further away than the trail, so they move less
        let zz = 1 + (z - 1)*0.35
        for (n, q) in [(40.0, 70.0, 0.9), (352, 48, 0.7), (-12, 400, 1.0), (410, 452, 1.15), (70, 560, 0.6), (345, 716, 0.75)].enumerated() {
            let x = 201 + (q.0 - 201 - (c.x - 201)*0.35)*zz + 7*sin(t*0.5 + Double(n)*2), y = 480 + (q.1 - 480 - (c.y - 480)*0.35)*zz
            cloud(g, P(x, y), 62*q.2*zz, .white.opacity(mix(0.72, 0.16, w)))
        }
        // stars come out
        for n in 0..<24 {
            let s = eo(pr(t, Self.stamp + 0.25 + 0.8*rnd(n, 3), Self.stamp + 0.75 + 0.8*rnd(n, 3))); guard s > 0 else { continue }
            let tw = 0.55 + 0.45*sin(t*(1.6 + 1.6*rnd(n, 4)) + Double(n)*1.9), at = P(12 + 378*rnd(n, 1), 30 + 800*rnd(n, 2))
            if n % 3 == 0 { g.fill(star(at, (6 + 6*rnd(n, 5))*s*(0.7 + 0.3*tw)), with: .color(.white.opacity(0.75*tw*s))) }
            else { g.fill(circ(at, 1.3 + 1.2*rnd(n, 5)), with: .color(.white.opacity(0.7*tw*s))) }
        }
        // a few tiny paws float up
        for n in 0..<11 {
            let a = t - Self.stamp - 0.1 - 1.2*rnd(n, 11), life = 2.3 + 0.6*rnd(n, 12); guard a > 0, a < life else { continue }
            let x = 26 + 350*rnd(n, 13) + 12*sin(a*1.6 + Double(n)), y = 750 - 105*a - 60*rnd(n, 14)
            var c = g; c.translateBy(x: x, y: y); c.rotate(by: .degrees(16*sin(a*1.3 + Double(n))))
            c.fill(paw(.zero, 13 + 9*rnd(n, 15)), with: .color(.white.opacity(0.6*sin(a/life * .pi))))
        }
    }
    func cloud(_ g: GraphicsContext, _ c: CGPoint, _ s: Double, _ col: Color) {
        var p = Path(roundedRect: CGRect(x: c.x - s, y: c.y - s*0.16, width: 2*s, height: s*0.46), cornerRadius: s*0.23)
        for q in [(-0.48, -0.10, 0.30), (-0.02, -0.28, 0.44), (0.48, -0.10, 0.31)] { p = p.union(circ(P(c.x + q.0*s, c.y + q.1*s), q.2*s)) }
        g.fill(p, with: .color(col))
    }

    // MARK: prints
    func moon(_ r: Double) -> Path { circ(.zero, r*0.92).subtracting(circ(P(r*0.52, -r*0.30), r*0.74)) }
    func glossy(_ g: GraphicsContext, _ n: Int, _ rr: Double, white: Double) {
        for (late, a) in [(false, 1 - white), (true, white)] where a > 0 {
            afterBurst = late
            var c = g; c.opacity = late ? a : min(1, a*2)
            if Self.moons.contains(n) {
                let m = moon(rr)
                c.stroke(m, with: .color(hx(0x141414)), style: StrokeStyle(lineWidth: max(1.5, rr*0.105), lineJoin: .round))
                c.fill(m, with: .color(hx(0xE8920F)))
                var i = c; i.clip(to: m); i.fill(m.applying(CGAffineTransform(translationX: 0, y: -rr*0.055)), with: .linearGradient(Gradient(colors: [hx(0xFFE88C), hx(0xFFC93E), hx(0xFBB02A)]), startPoint: P(0, -rr), endPoint: P(0, rr)))
                i.translateBy(x: -rr*0.50, y: -rr*0.38); i.rotate(by: .degrees(-52)); i.fill(Path(ellipseIn: CGRect(x: -rr*0.17, y: -rr*0.07, width: rr*0.34, height: rr*0.14)), with: .color(.white.opacity(0.85)))
            } else { Film().coinFace(c, rr, gold: true) }
        }
    }
    func tilt(_ n: Int) -> Double { n == 29 ? 0 : (n % 2 == 0 ? -9 : 9) + 6*(rnd(n, 31) - 0.5) }
    func footprint(_ g: GraphicsContext, _ t: Double, _ n: Int, _ at: CGPoint, _ z: Double) {
        guard at.x > -80, at.x < W + 80, at.y > -80, at.y < H + 80 else { return }
        let a = t - Self.times[n], s = 0.35 + 0.65*spring(a, 17, 10)
        let wave = t - Self.stamp - 0.06 - Double(29 - n)*0.024                    // the light runs back along the days
        let bump = wave > 0 ? 0.42*sin(pr(wave, 0, 0.30) * .pi) : 0
        // a soft ring as the print lights up under Mei
        if a < 0.4 { let p = eo(a/0.4); g.stroke(circ(at, r*z*(0.8 + 1.1*p)), with: .color(hx(0x6C8CF5, 0.55*(1 - p))), lineWidth: 3.5*(1 - p) + 0.2) }
        if bump > 0 { g.fill(circ(at, 36), with: .radialGradient(Gradient(colors: [.white.opacity(1.6*bump), .white.opacity(0)]), center: at, startRadius: 0, endRadius: 36)) }
        var c = g; c.translateBy(x: at.x, y: at.y); c.rotate(by: .degrees(tilt(n)))
        glossy(c, n, r*z*s*(1 + bump), white: eio(pr(wave, 0, 0.22)))
    }
    func today(_ g: GraphicsContext, _ t: Double, _ at: CGPoint, _ z: Double) {
        let show = eo(pr(t, Self.pull + 0.55, Self.pull + 0.95)), a = t - Self.stamp
        guard show > 0 else { return }
        if a < 0 {                                                                 // the one still to come
            let beat = 1 + 0.07*sin((t - Self.pull)*6.5)
            g.fill(circ(at, 34*beat), with: .radialGradient(Gradient(colors: [.white.opacity(0.95*show), .white.opacity(0)]), center: at, startRadius: 4, endRadius: 34*beat))
            let p = paw(at, r*1.12*Film.big*beat*(0.6 + 0.4*show))
            g.fill(p, with: .color(.white.opacity(0.9*show)))
            g.stroke(p, with: .color(hx(0x6C8CF5, show)), style: StrokeStyle(lineWidth: 1.9, lineJoin: .round, dash: [4.2, 3.4], dashPhase: t*12))
            return
        }
        let p = eo(a/0.6)
        if a < 0.6 {
            g.fill(circ(at, 120), with: .radialGradient(Gradient(colors: [.white.opacity(0.95*(1 - a/0.6)), .white.opacity(0)]), center: at, startRadius: 0, endRadius: 120))
            for n in 0..<12 {
                let q = Double(n)/12*2 * .pi + 0.2, d = 26 + (n % 2 == 0 ? 62 : 44)*p
                g.fill(star(P(at.x + cos(q)*d, at.y + sin(q)*d), (n % 2 == 0 ? 11 : 7)*(1 - p*p), q + a*2), with: .color(n % 2 == 0 ? .white : hx(0x3D5AD6)))
            }
        }
        var c = g; c.translateBy(x: at.x, y: at.y)
        let squash = 0.34*exp(-9*a)*cos(24*a)
        c.scaleBy(x: 1 + squash, y: 1 - squash)
        glossy(c, 29, r*1.12, white: 1)
    }

    // MARK: the cloud Mei stands on
    func ground(_ g: GraphicsContext, _ t: Double) {
        let s = spring(t - Self.off + 0.12, 8, 6.5); guard s > 0 else { return }
        let dip = 9*wob(t - Self.down, 13, 6) - 5*sin(pr(t, Self.leap - 0.16, Self.leap + 0.1) * .pi) + 10*wob(t - Self.back, 13, 6)
        let y = floor.y + 14 + 300*(1 - s) + dip + 2*sin(t*1.5)
        cloud(g, P(201, y + 13), 108, hx(0xA9BCFF, 0.55))
        cloud(g, P(201, y + 6), 108, .white)
    }

    // MARK: Mei
    func actor(_ g: GraphicsContext, _ t: Double, _ z: Double, _ onScreen: (CGPoint) -> CGPoint) {
        var at: CGPoint, s = 1.0, sx = 1.0, sy = 1.0, rot = 0.0
        var eyes = "RigEyesHappy", mouth = "RigMouthOpen", left = 0.0, right = 0.0, wag = 12.5
        if t < Self.off {
            let h = hopping(t), z0 = z / 2.85
            at = onScreen(h.at); s = t < Self.pull ? 1 : min(1, 0.36 + 0.64*z0)
            let high = 10 + 46*pr(h.len, 0.07, 0.44)
            at.y -= h.lift*high*s + 4
            let air = h.lift, close = pr(h.len, 0.05, 0.3)
            sy += (0.09*air - 0.13*(1 - air)*(h.phase < 0.12 || h.phase > 0.9 ? 1 : 0.3))*close*(h.n == 28 ? 0 : 1); sx -= (0.06*air - 0.10*(1 - air)*(h.phase < 0.12 || h.phase > 0.9 ? 1 : 0.3))*close*(h.n == 28 ? 0 : 1)
            if h.n < 28, h.n >= 0 { let d = Self.prints[h.n+1].x - Self.prints[h.n].x; rot = max(-9, min(9, d*0.28)) } else if h.n < 0 { rot = 6*h.lift }
            let stop = t - Self.end; if stop > 0 { let w = exp(-9*stop)*cos(22*stop); sy -= 0.13*w; sx += 0.10*w; eyes = stop > 0.3 ? "RigEyesOpen" : eyes; mouth = stop > 0.3 ? "RigMouthSmall" : mouth }
            left = stop > 0 ? 0.5*(1 - pr(stop, 0, 0.3)) : 0.35 + 0.45*h.lift; right = left
        } else if t < Self.down {                                                  // towards us, onto the cloud
            let p = pr(t, Self.off, Self.down), a = Self.prints[28]
            at = P(mix(a.x, floor.x, p), mix(a.y - 4, floor.y, p*p) - 60*sin(p * .pi)); s = mix(0.585, 1, eio(p))
            sy += 0.12*sin(p * .pi); sx -= 0.07*sin(p * .pi); left = 0.9*sin(p * .pi); right = left; rot = -8*sin(p * .pi)
        } else {
            at = floor; let d = t - Self.down, target = P(Self.prints[29].x - 74, Self.prints[29].y + 98)
            if d > 0, t < Self.leap { let w = exp(-8*d)*cos(21*max(0, d - 0.04))*(1 - exp(-40*d)); sy -= 0.24*w; sx += 0.19*w }
            at.y += t < Self.leap ? 4*wob(d, 13, 6) : 0
            wag = 4
            if d < 0.22 { eyes = "RigEyesHappy" } else { eyes = "RigEyesOpen"; mouth = "RigMouthSmall" }
            if d > 0.42 { eyes = "RigEyesWow"; mouth = "RigMouthOpen" }          // sees the empty one
            if t < Self.leap, d > 0.42 { let w = wob(d - 0.42, 22, 9); sy += 0.07*w; sx -= 0.05*w; wag = 12.5 }
            let duck = sin(pr(t, Self.leap - 0.24, Self.leap + 0.05) * .pi); sy -= 0.20*duck; sx += 0.15*duck
            if t >= Self.leap, t < Self.back {
                if t < Self.stamp { let p = eo(pr(t, Self.leap, Self.stamp)); at = P(mix(floor.x, target.x, p), mix(floor.y, target.y, p)); sy += 0.17*(1 - p); sx -= 0.10*(1 - p) }
                else { let p = pr(t, Self.stamp + 0.07, Self.back); at = P(mix(target.x, floor.x, p), mix(target.y, floor.y, p*p)); sy += 0.10*p; sx -= 0.06*p }
                eyes = t < Self.stamp ? "RigEyesWow" : "RigEyesHappy"; mouth = "RigMouthOpen"
                right = 1.5; left = 0.6
                rot = -5*sin(pr(t, Self.stamp, Self.back) * .pi)
            }
            let b = t - Self.back
            if b > 0 {
                let w = exp(-8*b)*cos(21*max(0, b - 0.04))*(1 - exp(-40*b)); sy -= 0.26*w; sx += 0.20*w
                let joy = 1 - eio(pr(b, 0.75, 1.0)); left = 1.05*joy; right = left; wag = b < 1 ? 12.5 : 3.6
                eyes = b < 0.85 ? "RigEyesHappy" : "RigEyesOpen"; mouth = b < 0.9 ? "RigMouthOpen" : "RigMouthSmile"
                let h = pr(b, 0.30, 0.62); if h > 0, h < 1 { at.y -= 20*sin(h * .pi) }
            }
            let calm = pr(t, Self.back + 0.9, Self.back + 1.4); sy += 0.012*sin(t*2.3)*calm; rot += 1.4*sin(t*1.7)*calm
        }
        // the sunglasses wait on the head; a paw pulls them down
        let sh = t - Self.shades, on = sh < -0.16 ? 0 : sh < 0 ? ei(pr(sh, -0.16, 0)) : 1
        let pk = eio(pr(t, Self.peek, Self.peek + 0.3)) * (1 - eio(pr(t, Self.peek + 1.0, Self.peek + 1.22)))
        let reach = eio(pr(sh, -0.42, -0.18)) * (1 - eio(pr(sh, 0.04, 0.34)))
        left = max(left, 2.5*reach*(1 - 0.35*on)); if sh > 0 { let w = exp(-10*sh)*sin(26*sh); sy -= 0.08*w; sx += 0.06*w }
        rot += 4*pk
        let push = sin(pr(t, Self.peek + 0.92, Self.peek + 1.5) * .pi); left = max(left, 1.4*push)
        mei(g, t, at, s, sx, sy, rot, eyes, mouth, left, right, wag, on, sh, pk)
    }
    func mei(_ g0: GraphicsContext, _ t: Double, _ at: CGPoint, _ s: Double, _ sx: Double, _ sy: Double, _ rot: Double, _ eyes0: String, _ mouth: String,
             _ left: Double, _ right: Double, _ wag: Double, _ on: Double, _ sh: Double, _ pk: Double) {
        var g = g0
        g.translateBy(x: at.x + 2, y: at.y); g.rotate(by: .degrees(rot)); g.scaleBy(x: k*s*sx, y: k*s*sy); g.translateBy(x: -258, y: -667)
        func part(_ n: String, dx: Double = 0, dy: Double = 0, rot: Double = 0, at p: CGPoint = .zero) {
            guard let q = parts[n] else { fatalError(n) }
            var c = g; c.translateBy(x: p.x + dx, y: p.y + dy); c.rotate(by: .degrees(rot)); c.translateBy(x: -p.x, y: -p.y); c.draw(q.img, in: q.box)
        }
        part("RigTail", rot: (wag > 8 ? 12 : 7)*sin(t*wag), at: P(415, 588))
        part("RigBodyBare")
        let eyes = pk > 0.5 && t > Self.peek + 0.52 && t < Self.peek + 0.86 ? "EyesWink" : eyes0
        if on < 1 || pk > 0 { let keep = g.opacity; g.opacity = on < 1 ? 1 : cl(pk*2.5); part(eyes); g.opacity = keep }
        part(mouth)
        let settle = sh > 0 ? -16*abs(sin(sh*13))*exp(-8*sh) : 0, dy = -112*(1 - on) + settle + 72*pk
        part("Glasses", dx: -3*pk, dy: dy, rot: (sh > 0 ? 6*wob(sh, 22, 7) : 0) - 5*pk, at: P(260, 327))
        var lens = g; lens.translateBy(x: -3*pk, y: dy)
        for q in [pr(sh, 0.2, 0.6), pr(t, Self.peek + 1.2, Self.peek + 1.6)] where q > 0 && q < 1 {
            var c = lens; var m = circ(P(200.5, 321), 51); m.addPath(circ(P(318.5, 333.5), 51)); c.clip(to: m)
            let x = mix(110, 440, eio(q)); var band = Path()
            band.move(to: P(x, 250)); band.addLine(to: P(x + 34, 250)); band.addLine(to: P(x - 26, 400)); band.addLine(to: P(x - 60, 400)); band.closeSubpath()
            c.fill(band, with: .color(.white.opacity(0.6)))
        }
        let q = pr(sh, 0.42, 0.97); if q > 0, q < 1 { lens.fill(star(P(341, 309), 40*sin(q * .pi), q*1.2), with: .color(.white)) }
        func arm(_ n: String, _ v: Double, _ side: Double, _ p: CGPoint) { let h = min(v, 1.5), more = max(0, v - 1.5); part(n, dx: side*(11*h + 34*more), dy: -45*h - 120*more, rot: side*(55*h + 10*more), at: p) }
        arm("RigPawL", left, 1, P(97, 465)); 
        // today's print is stamped with the big paw, swung up from the side
        if t > Self.leap, t < Self.back {
            let up = eo(pr(t, Self.leap, Self.stamp - 0.05))*(1 - eio(pr(t, Self.stamp + 0.14, Self.back)))
            part("RigPawHigh", rot: 85*(1 - up), at: P(436, 452))
        } else { arm("RigPawR", right, -1, P(413, 465)) }
    }

    // MARK: words
    func counter(_ g0: GraphicsContext, _ t: Double) {
        let a = eo(pr(t, Self.times[0], Self.times[0] + 0.25)) * (1 - eo(pr(t, Self.pull + 0.1, Self.pull + 0.4))); guard a > 0 else { return }
        let n = (Self.times.lastIndex { $0 <= t } ?? 0) + 1, since = t - Self.times[n-1]
        var g = g0; g.opacity = a; let s = 1 + 0.10*exp(-12*since); g.translateBy(x: 201, y: 112 - 12*(1 - a)); g.scaleBy(x: s, y: s)
        let pill = Path(roundedRect: CGRect(x: -52, y: -21, width: 104, height: 42), cornerRadius: 21)
        g.fill(pill, with: .color(.white))
        g.draw(Text("Day \(n)").font(.custom("Nunito-ExtraBold", fixedSize: 19)).monospacedDigit().foregroundColor(hx(0x3D5AD6)), at: .zero)
    }
    func ending(_ g: GraphicsContext, _ t: Double) {
        let d = t - Self.label
        if d > 0 { for (n, ch) in Array("day streak").enumerated() {
            let q = d - Double(n)*0.028, s = spring(q, 13, 8); guard q > 0 else { continue }
            var c = g; c.opacity = min(1, q*9); c.translateBy(x: Film.labelX[n] + 201, y: 386 + 16*(1 - s)); c.scaleBy(x: 0.7 + 0.3*s, y: 0.7 + 0.3*s)
            c.draw(Text(String(ch)).font(.custom("Nunito-ExtraBold", fixedSize: 21)).foregroundColor(.white), at: .zero, anchor: .leading)
        } }
        let b = t - Self.button; guard b > 0 else { return }
        var c = g; let s = spring(b, 11, 8)
        c.opacity = min(1, b*7); c.translateBy(x: 201, y: 766 + 60*(1 - s)); c.scaleBy(x: 0.9 + 0.1*s, y: 0.9 + 0.1*s)
        let box = CGRect(x: -150, y: -26, width: 300, height: 52)
        c.fill(Path(roundedRect: box.offsetBy(dx: 0, dy: 4), cornerRadius: 22, style: .continuous), with: .color(hx(0x3F59C9)))
        c.fill(Path(roundedRect: box, cornerRadius: 22, style: .continuous), with: .linearGradient(Gradient(colors: [.white, hx(0xF0F4FF)]), startPoint: P(0, -26), endPoint: P(0, 26)))
        c.draw(Text("Keep it going").font(.custom("Nunito-ExtraBold", fixedSize: 17)).foregroundColor(hx(0x3D5AD6)), at: .zero)
    }
}
