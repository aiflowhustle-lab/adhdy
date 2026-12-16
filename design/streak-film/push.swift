import SwiftUI

/// The third streak film: Mei pushes yesterday's number off the table, as a cat does, and today's drops in.
struct Push {
    static let length = 9.6
    let W = 402.0, H = 874.0, k = 0.3185, ledge = 490.0, edge = 361.0         // the cloud's top, and its right end
    // beats, in seconds
    static let ears = 0.55, look1 = 1.15, side = 1.95, n1 = 2.62, n2 = 3.22, shove = 4.0, tip = 4.42, back = 5.0, land = 5.52
    static let ears0 = 324.0, hover = 246.0       // the ears' height, and the foot of the number above them
    static let hug = land + 0.80, shades = land + 1.45, button = land + 1.75, peek = land + 2.5
    static func samples(_ t: Double) -> Int {
        for (a, b) in [(ears - 0.05, ears + 0.3), (look1, look1 + 0.3), (side, side + 0.5), (n1, n1 + 0.2), (n2, n2 + 0.2), (back, back + 0.4), (shades - 0.2, shades + 0.2)] where t >= a && t <= b { return 8 }
        return t >= shove && t < back || t > land - 0.3 && t < land + 0.5 ? 14 : 3
    }

    // MARK: where things are
    /// The old number: two small nudges, then the long push.
    func old(_ t: Double) -> Double {
        201 + 17*eo(pr(t, Self.n1, Self.n1 + 0.2)) + 25*eo(pr(t, Self.n2, Self.n2 + 0.22)) + 124*eio(pr(t, Self.shove, Self.tip + 0.06))
    }
    func meiX(_ t: Double) -> Double {
        if t < Self.side { return 201 }
        if t < Self.back { return mix(201, min(old(t), 336) - 108 + 6*(1 - pr(t, Self.n1 - 0.2, Self.n1)), eio(pr(t, Self.side, Self.side + 0.42))) }
        return mix(336 - 108, 201, eio(pr(t, Self.back, Self.back + 0.38)))
    }
    /// How far Mei is up: 0 hidden, 1 standing.
    func meiUp(_ t: Double) -> Double {
        let a = 0.69*spring(t - Self.ears, 12, 9), b = 0.31*spring(t - Self.look1, 12, 9)
        return min(1.06, a + b)
    }
    func pan(_ t: Double) -> Double { -62*eio(pr(t, Self.shove - 0.25, Self.tip)) * (1 - eio(pr(t, Self.back - 0.12, Self.back + 0.4))) }
    func dip(_ t: Double) -> Double { let l = t - Self.land; return 13*wob(l, 15, 6) + 2*sin(t*1.5) - 5*wob(t - Self.tip - 0.2, 14, 7) }

    func draw(_ g0: GraphicsContext, _ t: Double) {
        look = 1; keepGold = false; afterBurst = t >= Self.land
        var g = g0; g.translateBy(x: 0, y: 5*wob(t - Self.land, 55, 12))
        page(g, t)
        var s = g; s.translateBy(x: pan(t), y: dip(t))
        let paws = t > Self.side + 0.12
        let onTop = t > Self.land + 0.28                                        // the jump brings Mei from behind the cloud onto it
        if !onTop { mei(s, t, front: false, paws: !paws) }
        table(s, t)
        if onTop { shadow(s, 201, 0.9*eio(pr(t, Self.land + 0.36, Self.land + 0.52))); mei(s, t, front: false, paws: false) }
        numbers(s, t)
        if paws { mei(s, t, front: true, paws: true) }
        today(g, t)
        sparks(g, t)
        button(g, t)
    }

    // MARK: page: pale sky, then our blue spreads from where the number lands
    func page(_ g: GraphicsContext, _ t: Double) {
        let all = Path(CGRect(x: -20, y: -20, width: W + 40, height: H + 40)), b = t - Self.land, c = P(201, Self.ears0), px = pan(t)*0.35
        g.fill(all, with: .linearGradient(Gradient(colors: [hx(0xCDDBFF), hx(0xE9EFFF)]), startPoint: .zero, endPoint: P(0, H)))
        clouds(g, t, px, 0.72)
        guard b > 0 else { return }
        for (lag, col) in [(0.0, Color.white), (0.05, hx(0xA9BCFF))] { let r = 760*eo((b - lag)/0.6); if r > 0, r < 759 { g.fill(circ(c, r), with: .color(col)) } }
        let r = 760*eo((b - 0.1)/0.6); guard r > 0 else { return }
        var i = g; i.clip(to: r >= 759 ? all : circ(c, r))
        i.fill(all, with: .linearGradient(Gradient(stops: [.init(color: hx(0x86A2F8), location: 0), .init(color: hx(0x6C8CF5), location: 0.5), .init(color: hx(0x5F7EEF), location: 1)]), startPoint: .zero, endPoint: P(0, H)))
        i.fill(circ(P(201, 330), 300), with: .radialGradient(Gradient(colors: [.white.opacity(0.32), .white.opacity(0)]), center: P(201, 330), startRadius: 0, endRadius: 300))
        clouds(i, t, px, 0.17)
        for n in 0..<30 {
            let s = eo(pr(b, 0.35 + 0.9*rnd(n, 3), 0.85 + 0.9*rnd(n, 3))); guard s > 0 else { continue }
            let tw = 0.55 + 0.45*sin(t*(1.6 + 1.6*rnd(n, 4)) + Double(n)*1.9), y = n < 22 ? 24 + 290*rnd(n, 2) : 620 + 220*rnd(n, 2), at = P(12 + 378*rnd(n, 1), y)
            if abs(at.x - 201) < 88, at.y > 150, at.y < 300 { continue }       // none behind the number
            if n % 3 == 0 { i.fill(star(at, (6 + 7*rnd(n, 5))*s*(0.7 + 0.3*tw)), with: .color(.white.opacity(0.85*tw*s))) }
            else { i.fill(circ(at, 1.2 + 1.3*rnd(n, 5)), with: .color(.white.opacity(0.75*tw*s))) }
        }
    }
    func clouds(_ g: GraphicsContext, _ t: Double, _ px: Double, _ a: Double) {
        for (n, q) in [(48.0, 112.0, 0.85), (350, 82, 0.7), (352, 262, 0.55), (34, 300, 0.5), (60, 716, 0.75), (364, 660, 0.6)].enumerated() {
            Trail().cloud(g, P(q.0 + px*q.2 + 8*sin(t*0.45 + Double(n)*2), q.1), 62*q.2, .white.opacity(a))
        }
    }

    // MARK: the cloud everything stands on
    func table(_ g: GraphicsContext, _ t: Double) {
        func shape(_ y: Double) -> Path {
            var p = Path(roundedRect: CGRect(x: 2*201 - edge, y: y, width: 2*(edge - 201), height: 66), cornerRadius: 33, style: .continuous)
            for q in [(106.0, 48.0, 38.0), (176, 58, 46), (252, 54, 43), (312, 42, 31)] { p = p.union(circ(P(q.0, y + q.1), q.2)) }
            return p
        }
        let w = eio(pr(t, Self.land, Self.land + 0.35))
        g.fill(shape(ledge + 8), with: .color(hx(0xA9BCFF, 0.75)))
        if w > 0 { g.fill(shape(ledge + 8), with: .color(hx(0x3D5AD6, 0.45*w))) }
        g.fill(shape(ledge), with: .linearGradient(Gradient(colors: [.white, .white, hx(0xE6EDFF)]), startPoint: P(0, ledge), endPoint: P(0, ledge + 104)))
    }

    // MARK: the numbers
    /// Origin: the middle of the number's foot.
    func digits(_ g: GraphicsContext, _ s: [String], _ top: Color, _ low: Color, _ side: Color, depth: Double) {
        for (n, d) in s.enumerated() {
            let at = P((Double(n) - 0.5)*54.5, -33.5), f = Font.custom("Nunito-Black", fixedSize: 94)
            for q in stride(from: depth, through: 1, by: -1) { g.draw(Text(d).font(f).foregroundColor(side), at: P(at.x, at.y + q - depth)) }
            var r = g.resolve(Text(d).font(f)); r.shading = .linearGradient(Gradient(colors: [top, low]), startPoint: P(0, -67), endPoint: P(0, 0))
            g.draw(r, at: P(at.x, at.y - depth))
        }
    }
    func shadow(_ g: GraphicsContext, _ x: Double, _ a: Double) {
        guard a > 0 else { return }
        var c = g; c.translateBy(x: x, y: ledge + 5); c.scaleBy(x: 1, y: 0.10)
        c.fill(circ(.zero, 62), with: .radialGradient(Gradient(colors: [hx(0x3D5AD6, 0.34*a), hx(0x3D5AD6, 0)]), center: .zero, startRadius: 24, endRadius: 62))
    }
    func numbers(_ g: GraphicsContext, _ t: Double) {
        let foot = ledge + 4
        if t < Self.back + 0.2 {
            let a = t - Self.tip, x = old(t)
            var c = g
            if a <= 0 {                                                            // it stands, and rocks a little with each nudge
                let push = pr(t, Self.shove, Self.tip), rock = -5*wob(t - Self.n1, 20, 8) - 6*wob(t - Self.n2, 20, 8) - 3*sin(push * .pi)
                shadow(g, x, 1 - pr(x, 285, 335))
                c.translateBy(x: x - 46, y: foot); c.rotate(by: .degrees(max(-5, min(0, rock)))); c.translateBy(x: 46, y: 0)
            } else {                                                               // over the edge: it tips, slides, drops
                let turn = 78*pow(min(a, 0.36)/0.36, 2) + 250*max(0, a - 0.36), fall = max(0, a - 0.20)
                c.translateBy(x: x - 12 + 70*a + 40*fall, y: foot + 1150*fall*fall); c.rotate(by: .degrees(turn)); c.translateBy(x: 12, y: 0)
            }
            digits(c, ["2", "9"], hx(0xC3CDE8), hx(0xA9B6DA), hx(0x8795C4), depth: 4)
        }
    }
    /// Today's number: it drops onto Mei's ears, bounces up and stays above.
    func today(_ g: GraphicsContext, _ t: Double) {
        let l = t - Self.land; guard l > -0.30 else { return }
        let p = pr(t, Self.land - 0.30, Self.land), up = l > 0.09 ? spring(l - 0.09, 9.5, 5.5) : 0
        let y = l < 0 ? Self.ears0 - 440*(1 - p*p) : mix(Self.ears0 + 38*sin(pr(l, 0, 0.16) * .pi), Self.hover, up) + 3.5*sin((l - 1)*1.9)*pr(l, 0.8, 1.6)
        let w = l > 0 ? exp(-7*l)*cos(21*l) : 0, glow = eo(pr(l, 0.25, 0.7))
        if glow > 0 { g.fill(circ(P(201, y - 34), 120), with: .radialGradient(Gradient(colors: [.white.opacity(0.30*glow), .white.opacity(0)]), center: P(201, y - 34), startRadius: 20, endRadius: 120)) }
        var c = g; c.translateBy(x: 201, y: y); c.rotate(by: .degrees(l > 0 ? 7*exp(-3.2*l)*sin(9*l) : 0)); c.scaleBy(x: 1 + 0.18*w - (l < 0 ? 0.05 : 0), y: 1 - 0.24*w + (l < 0 ? 0.10 : 0))
        let white = pr(l, 0.08, 0.24)                                          // blue on the pale page, white on the blue one
        if white < 1 { digits(c, ["3", "0"], hx(0x8FA8FA), hx(0x4B69E4), hx(0x2C409F), depth: 5) }
        if white > 0 { var b = c; b.opacity = white; digits(b, ["3", "0"], .white, hx(0xD5E0FF), hx(0x3D5AD6), depth: 5) }
        let q = pr(t, Self.land + 0.9, Self.land + 1.5)                        // light runs over it
        if q > 0, q < 1 {
            let x = mix(-100, 100, eio(q))
            for (n, d) in ["3", "0"].enumerated() {
                var r = c.resolve(Text(d).font(.custom("Nunito-Black", fixedSize: 94)))
                r.shading = .linearGradient(Gradient(stops: [.init(color: hx(0x9FB4FF, 0), location: 0.3), .init(color: hx(0x9FB4FF, 0.75), location: 0.5), .init(color: hx(0x9FB4FF, 0), location: 0.7)]), startPoint: P(x - 45, -55), endPoint: P(x + 45, -15))
                c.draw(r, at: P((Double(n) - 0.5)*54.5, -38.5))
            }
        }
        let d = t - Self.land - 0.62; guard d > 0 else { return }
        for (n, ch) in Array("day streak").enumerated() {
            let q = d - Double(n)*0.028, s = spring(q, 13, 8); guard q > 0 else { continue }
            var c = g; c.opacity = min(1, q*9); c.translateBy(x: Film.labelX[n] + 201, y: y + 25 + 12*(1 - s)); c.scaleBy(x: 0.7 + 0.3*s, y: 0.7 + 0.3*s)
            c.draw(Text(String(ch)).font(.custom("Nunito-ExtraBold", fixedSize: 21)).foregroundColor(.white), at: .zero, anchor: .leading)
        }
    }

    /// A small splash where the number lands: paws, stars and puffs, white and pale blue.
    func sparks(_ g: GraphicsContext, _ t: Double) {
        let b = t - Self.land; guard b > 0, b < 2.6 else { return }
        for n in 0..<30 {
            let left = n % 2 == 0, a = (left ? Double.pi : 0) + (left ? 1 : -1)*(0.12 + 1.15*rnd(n, 41)), v = 620*(0.4 + 0.6*rnd(n, 42)), e = (1 - exp(-3.4*b))/3.4, life = 1.5 + rnd(n, 43)
            let x = 201 + (left ? -50 : 50) + cos(a)*v*e, y = Self.ears0 - 20 + sin(a)*v*e + 70*b*b*0.6
            var c = g; c.opacity = min(1, b*20)*(1 - pr(b, life - 0.5, life)); guard c.opacity > 0 else { continue }
            c.translateBy(x: x, y: y); c.rotate(by: .degrees(Double(n*53) + (rnd(n, 44) - 0.5)*260*b))
            let z = 7 + 6*rnd(n, 45), col = n % 3 == 0 ? hx(0xCBD8FF) : Color.white
            switch n % 3 { case 0: c.fill(paw(.zero, z*1.9), with: .color(col)); case 1: c.fill(star(.zero, z*1.15), with: .color(col)); default: c.fill(circ(.zero, z*0.36), with: .color(col)) }
        }
    }

    // MARK: Mei. `front`: only the paws, over the number
    func mei(_ g0: GraphicsContext, _ t: Double, front: Bool, paws: Bool) {
        let l = t - Self.land, sh = t - Self.shades, up = meiUp(t)
        guard up > 0.01 else { return }
        var eyes = "RigEyesOpen", mouth = "RigMouthSmall", sx = 1.0, sy = 1.0, rot = 0.0, lift = 0.0, wag = 3.4
        // behind the number: the eyes come up, look at it, then at you
        if t > Self.look1 + 0.12, t < Self.look1 + 0.42 { eyes = "RigEyesDown" }
        func blink(_ at: Double) { let a = t - at; if a > 0, a < 0.05 || (a > 0.11 && a < 0.16) { eyes = "RigEyesHalf" } else if a >= 0.05, a <= 0.11 { eyes = "RigEyesClosed" } }
        blink(Self.look1 + 0.56)
        let e1 = t - Self.ears, e2 = t - Self.look1
        sy += 0.07*wob(e1, 14, 7) + 0.06*wob(e2, 14, 7)
        // along to the side in small steps
        let walk = pr(t, Self.side, Self.side + 0.42), home = pr(t, Self.back, Self.back + 0.38)
        for q in [walk, home] where q > 0 && q < 1 { lift += 7*abs(sin(q*3 * .pi)); rot += (q == walk ? -5 : -4)*sin(q * .pi) }
        // the paw goes out, touches, and each time Mei checks whether you are watching
        var out = eio(pr(t, Self.side + 0.36, Self.n1))*0.8
        for n in [Self.n1, Self.n2] { let a = t - n; out += 0.35*sin(pr(a, -0.06, 0.34) * .pi); rot += 3.5*sin(pr(a, -0.1, 0.4) * .pi) }
        if t > Self.side + 0.42 { eyes = "RigEyesDown" }
        if t > Self.n1 + 0.22 { eyes = "RigEyesOpen" }
        if t > Self.n2 - 0.1 { eyes = "RigEyesDown" }
        if t > Self.n2 + 0.26 { eyes = "RigEyesHalf"; mouth = "RigMouthSmile" }
        if t > Self.shove - 0.06 { eyes = "RigEyesHalf"; let p = sin(pr(t, Self.shove - 0.04, Self.tip + 0.35) * .pi); rot += 8*p; out += 0.45*p; wag = 9 }
        if t > Self.tip + 0.16 { eyes = "RigEyesDown" }                        // watches it go
        if t > Self.tip + 0.42 { eyes = "RigEyesHappy"; mouth = "RigMouthSmile" }   // very pleased
        out *= 1 - eio(pr(t, Self.back - 0.1, Self.back + 0.15))
        // the new one lands in front
        let rest = 0.0; var cheer = 0.0
        if l > -0.02 {
            eyes = l < 0.16 ? "RigEyesClosed" : "RigEyesWow"; mouth = l < 0.16 ? "RigMouthSmall" : "RigMouthOpen"; wag = 11
            let bonk = sin(pr(l, -0.01, 0.17) * .pi); sy -= 0.24*bonk; sx += 0.17*bonk          // the number lands on the ears
            lift += 40*sin(pr(l, 0.14, 0.50) * .pi)
            let a = l - 0.50, w = a > 0 ? exp(-9*a)*cos(22*max(0, a - 0.04))*(1 - exp(-42*a)) : 0, air = sin(pr(l, 0.14, 0.42) * .pi)
            sy += 0.10*air - 0.18*w; sx += 0.14*w - 0.06*air
            cheer = eo(pr(l, 0.13, 0.26))*(1 - eio(pr(t, Self.hug - 0.12, Self.hug + 0.14)))
            if l > 0.46 { eyes = "RigEyesHappy" }
            if t > Self.hug + 0.35 { eyes = "RigEyesOpen"; mouth = "RigMouthSmile"; wag = 3.4 }
            let calm = pr(t, Self.hug + 0.3, Self.hug + 0.8); sy += 0.010*sin(t*2.3)*calm; rot += 1.2*sin(t*1.7)*calm
        }
        let on = sh < -0.16 ? 0 : sh < 0 ? ei(pr(sh, -0.16, 0)) : 1
        let pk = eio(pr(t, Self.peek, Self.peek + 0.3))*(1 - eio(pr(t, Self.peek + 1.0, Self.peek + 1.22)))
        if sh > 0 { let w = exp(-10*sh)*sin(26*sh); sy -= 0.07*w; sx += 0.05*w }
        rot += 3.5*pk; 
        let reach = eio(pr(sh, -0.42, -0.18))*(1 - eio(pr(sh, 0.04, 0.34))), push = sin(pr(t, Self.peek + 0.92, Self.peek + 1.5) * .pi)

        var g = g0
        if !front, l < 0.28 { g.clip(to: Path(CGRect(x: -60, y: -40, width: W + 220, height: ledge + 58))) }
        g.translateBy(x: meiX(t), y: ledge + (l > 0.28 ? 15 : 12) + 186*(1 - up) - lift); g.rotate(by: .degrees(rot)); g.scaleBy(x: k*sx, y: k*sy); g.translateBy(x: -258, y: -667)
        func part(_ n: String, dx: Double = 0, dy: Double = 0, rot: Double = 0, at p: CGPoint = .zero) {
            guard let q = parts[n] else { fatalError(n) }
            var c = g; c.translateBy(x: p.x + dx, y: p.y + dy); c.rotate(by: .degrees(rot)); c.translateBy(x: -p.x, y: -p.y); c.draw(q.img, in: q.box)
        }
        if !front {
            part("RigTail", rot: (wag > 8 ? 12 : 7)*sin(t*wag), at: P(415, 588))
            part("RigBodyBare")
            if pk > 0.5, t > Self.peek + 0.52, t < Self.peek + 0.86 { eyes = "EyesWink" }
            if on < 1 || pk > 0 { let keep = g.opacity; g.opacity = on < 1 ? 1 : cl(pk*2.5); part(eyes); g.opacity = keep }
            part(mouth)
            let dy = -112*(1 - on) + (sh > 0 ? -16*abs(sin(sh*13))*exp(-8*sh) : 0) + 72*pk
            part("Glasses", dx: -3*pk, dy: dy, rot: (sh > 0 ? 6*wob(sh, 22, 7) : 0) - 5*pk, at: P(260, 327))
            var lens = g; lens.translateBy(x: -3*pk, y: dy)
            for q in [pr(sh, 0.2, 0.6), pr(t, Self.peek + 1.2, Self.peek + 1.6)] where q > 0 && q < 1 {
                var c = lens; var m = circ(P(200.5, 321), 51); m.addPath(circ(P(318.5, 333.5), 51)); c.clip(to: m)
                let x = mix(110, 440, eio(q)); var band = Path()
                band.move(to: P(x, 250)); band.addLine(to: P(x + 34, 250)); band.addLine(to: P(x - 26, 400)); band.addLine(to: P(x - 60, 400)); band.closeSubpath()
                c.fill(band, with: .color(.white.opacity(0.6)))
            }
            let q = pr(sh, 0.42, 0.97); if q > 0, q < 1 { lens.fill(star(P(341, 309), 40*sin(q * .pi), q*1.2), with: .color(.white)) }
        }
        guard paws else { return }
        // resting: both paws over the number's top
        let pump = 7*sin(t*14)*cheer, l1 = 1.3*cheer + 0.62*rest, v = max(l1, 2.5*reach*(1 - 0.35*on), 1.5*push), h = min(v, 1.5), more = max(0, v - 1.5)
        part("RigPawL", dx: 11*h + 34*more, dy: -45*h - 120*more + pump, rot: 55*h + 10*more, at: P(97, 465))
        let r1 = 1.3*cheer + 0.62*rest
        part("RigPawR", dx: -11*r1 + 36*out, dy: -45*r1 - pump - 22*out, rot: -55*r1 - 62*out, at: P(413, 465))
    }

    func button(_ g: GraphicsContext, _ t: Double) {
        let b = t - Self.button; guard b > 0 else { return }
        var c = g; let s = spring(b, 11, 8)
        c.opacity = min(1, b*7); c.translateBy(x: 201, y: 766 + 60*(1 - s)); c.scaleBy(x: 0.9 + 0.1*s, y: 0.9 + 0.1*s)
        let box = CGRect(x: -150, y: -26, width: 300, height: 52)
        c.fill(Path(roundedRect: box.offsetBy(dx: 0, dy: 4), cornerRadius: 22, style: .continuous), with: .color(hx(0x3F59C9)))
        c.fill(Path(roundedRect: box, cornerRadius: 22, style: .continuous), with: .linearGradient(Gradient(colors: [.white, hx(0xF0F4FF)]), startPoint: P(0, -26), endPoint: P(0, 26)))
        c.draw(Text("Keep it going").font(.custom("Nunito-ExtraBold", fixedSize: 17)).foregroundColor(hx(0x3D5AD6)), at: .zero)
    }
}
