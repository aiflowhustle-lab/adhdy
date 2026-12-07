import SwiftUI

/// Turns SVG path data ("M9 2h6a2 2 0 0 1 2 2z") into a SwiftUI `Path`, so the Chore Wheel can use the
/// line icons and wavy badge from the owner's design files as they are.
/// Supports M, L, H, V, C, S, Q, A and Z (absolute and relative).
enum SVGPath {
    private static var cache: [String: Path] = [:]

    static func path(_ d: String) -> Path {
        if let p = cache[d] { return p }
        let p = parse(d)
        cache[d] = p
        return p
    }

    private static func tokens(_ d: String) -> [String] {
        var out: [String] = []
        var num = ""
        var seenDot = false
        var lastWasE = false
        func flush() {
            if !num.isEmpty { out.append(num) }
            num = ""; seenDot = false
        }
        for ch in d {
            if ch.isLetter && ch != "e" && ch != "E" {
                flush(); out.append(String(ch)); lastWasE = false
            } else if ch == "-" || ch == "+" {
                if lastWasE { num.append(ch) } else { flush(); num.append(ch) }
                lastWasE = false
            } else if ch == "." {
                if seenDot { flush() }
                num.append(ch); seenDot = true; lastWasE = false
            } else if ch.isNumber {
                num.append(ch); lastWasE = false
            } else if ch == "e" || ch == "E" {
                num.append(ch); lastWasE = true
            } else {
                flush(); lastWasE = false
            }
        }
        flush()
        return out
    }

    private static func parse(_ d: String) -> Path {
        let t = tokens(d)
        var i = 0
        var p = Path()
        var cur = CGPoint.zero, start = CGPoint.zero
        var lastCtrl: CGPoint? = nil
        var cmd: Character = "M"

        func num() -> CGFloat {
            defer { i += 1 }
            return i < t.count ? CGFloat(Double(t[i]) ?? 0) : 0
        }
        func hasNumber() -> Bool { i < t.count && !(t[i].first?.isLetter ?? false) }

        while i < t.count {
            if let c = t[i].first, c.isLetter, t[i].count == 1 { cmd = c; i += 1 }
            let rel = cmd.isLowercase
            let base = rel ? cur : .zero
            switch cmd.uppercased().first! {
            case "M":
                cur = CGPoint(x: base.x + num(), y: base.y + num())
                p.move(to: cur); start = cur
                cmd = rel ? "l" : "L"           // extra pairs after M are line-tos
                lastCtrl = nil
            case "L":
                cur = CGPoint(x: base.x + num(), y: base.y + num()); p.addLine(to: cur); lastCtrl = nil
            case "H":
                cur = CGPoint(x: (rel ? cur.x : 0) + num(), y: cur.y); p.addLine(to: cur); lastCtrl = nil
            case "V":
                cur = CGPoint(x: cur.x, y: (rel ? cur.y : 0) + num()); p.addLine(to: cur); lastCtrl = nil
            case "C":
                let c1 = CGPoint(x: base.x + num(), y: base.y + num())
                let c2 = CGPoint(x: base.x + num(), y: base.y + num())
                cur = CGPoint(x: base.x + num(), y: base.y + num())
                p.addCurve(to: cur, control1: c1, control2: c2); lastCtrl = c2
            case "S":
                let c1 = lastCtrl.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                let c2 = CGPoint(x: base.x + num(), y: base.y + num())
                cur = CGPoint(x: base.x + num(), y: base.y + num())
                p.addCurve(to: cur, control1: c1, control2: c2); lastCtrl = c2
            case "Q":
                let c = CGPoint(x: base.x + num(), y: base.y + num())
                cur = CGPoint(x: base.x + num(), y: base.y + num())
                p.addQuadCurve(to: cur, control: c); lastCtrl = nil
            case "A":
                let rx = num(), ry = num(), rot = num(), large = num() != 0, sweep = num() != 0
                let end = CGPoint(x: base.x + num(), y: base.y + num())
                addArc(&p, from: cur, to: end, rx: rx, ry: ry, angle: rot, large: large, sweep: sweep)
                cur = end; lastCtrl = nil
            case "Z":
                p.closeSubpath(); cur = start; lastCtrl = nil
                if !hasNumber() { continue }
            default:
                i += 1
            }
            // Stop runaway loops on bad data.
            if i < t.count, !hasNumber(), !(t[i].first?.isLetter ?? false) { i += 1 }
        }
        return p
    }

    /// SVG elliptical arc, converted to cubic curves.
    private static func addArc(_ p: inout Path, from p0: CGPoint, to p1: CGPoint, rx rxIn: CGFloat, ry ryIn: CGFloat,
                               angle: CGFloat, large: Bool, sweep: Bool) {
        var rx = abs(rxIn), ry = abs(ryIn)
        guard rx > 0, ry > 0, p0 != p1 else { p.addLine(to: p1); return }
        let phi = angle * .pi / 180
        let cosP = cos(phi), sinP = sin(phi)
        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cosP * dx + sinP * dy, y1 = -sinP * dx + cosP * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coef = sqrt(max(0, num / den))
        if large == sweep { coef = -coef }
        let cx1 = coef * rx * y1 / ry, cy1 = -coef * ry * x1 / rx
        let cx = cosP * cx1 - sinP * cy1 + (p0.x + p1.x) / 2
        let cy = sinP * cx1 + cosP * cy1 + (p0.y + p1.y) / 2
        func ang(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let a = atan2(ux * vy - uy * vx, ux * vx + uy * vy)
            return a
        }
        let theta1 = ang(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        var dTheta = ang((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if !sweep && dTheta > 0 { dTheta -= 2 * .pi }
        if sweep && dTheta < 0 { dTheta += 2 * .pi }
        let segs = max(1, Int(ceil(abs(dTheta) / (.pi / 2))))
        let delta = dTheta / CGFloat(segs)
        let k = 4 / 3 * tan(delta / 4)
        var t1 = theta1
        func point(_ t: CGFloat) -> CGPoint {
            CGPoint(x: cx + rx * cos(t) * cosP - ry * sin(t) * sinP,
                    y: cy + rx * cos(t) * sinP + ry * sin(t) * cosP)
        }
        func deriv(_ t: CGFloat) -> CGPoint {
            CGPoint(x: -rx * sin(t) * cosP - ry * cos(t) * sinP,
                    y: -rx * sin(t) * sinP + ry * cos(t) * cosP)
        }
        for _ in 0..<segs {
            let t2 = t1 + delta
            let a = point(t1), b = point(t2), da = deriv(t1), db = deriv(t2)
            p.addCurve(to: b,
                       control1: CGPoint(x: a.x + k * da.x, y: a.y + k * da.y),
                       control2: CGPoint(x: b.x - k * db.x, y: b.y - k * db.y))
            t1 = t2
        }
    }
}

/// An SVG path drawn in its own viewBox, scaled to fit the frame.
struct SVGShape: Shape {
    var d: String
    var viewBox: CGRect

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / viewBox.width, sy = rect.height / viewBox.height
        let t = CGAffineTransform(translationX: rect.minX, y: rect.minY)
            .scaledBy(x: sx, y: sy)
            .translatedBy(x: -viewBox.minX, y: -viewBox.minY)
        return SVGPath.path(d).applying(t)
    }
}
