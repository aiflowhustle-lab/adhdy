import Metal
import simd
import SwiftUI
import UIKit

// The paper flower of "One good thing" (owner's Claude Duet animation, 2026-12-23,
// `design/good-thing/`). One sheet of paper that is the card, curls into a bud with the person's words
// on it, and opens into five petals. It is a real 3D sheet: `PaperFlower` works out the points, and
// `FlowerPress` prints them with the graphics chip into a picture, which `GoodThingGarden` draws like
// any other picture, so stem, flower and Mei are always from the same instant.
//
// The shader is kept as text and built when the screen opens: building it with the app needs an extra
// Xcode download (the Metal toolchain) that is not there on every Mac.

/// How the sheet is bent at one instant. Points on the 402 x 874 stage; angles in degrees.
struct PaperFlower {
    static let radius = 58.0            // the bud at its widest
    static let round = 366.0            // the sheet's width once it is a bud
    static let sheetHeight = 140.0
    static let hinge = -0.42            // the petals open above this line
    static let headScale = 0.92
    static let middles = [-0.8, -0.4, 0, 0.4, 0.8]          // the petals' middles across the sheet
    private static let reach = [1.05, 1, 0.86, 1, 1.05]     // the front petal opens less, so the words stay clear

    /// The paper's colours: rose, white with pink tips, lilac, peach and sky, one after another through the garden
    /// (owner, 2026-12-25: "not just the blue thing"). `plain` is for pictures many flowers share; `wash` colours those.
    struct Paper {
        let paper: UInt32, tip: UInt32, inside: UInt32, deep: UInt32, wash: UInt32
        static let all = [Paper(paper: 0xFFE4EB, tip: 0xF78FB2, inside: 0xFFD3E0, deep: 0xFFA0BE, wash: 0xFFBDD1),
                          Paper(paper: 0xFFFFFF, tip: 0xFFC3D3, inside: 0xFFFFFF, deep: 0xFFCFDB, wash: 0xFFF3F5),
                          Paper(paper: 0xF1EAFF, tip: 0xA88CF2, inside: 0xE2D5FF, deep: 0xBBA3F7, wash: 0xD5C5FC),
                          Paper(paper: 0xFFEBDF, tip: 0xFFA684, inside: 0xFFD8C6, deep: 0xFFB396, wash: 0xFFCDB6),
                          Paper(paper: 0xE8F1FF, tip: 0x7EA8FB, inside: 0xCDE0FF, deep: 0x97BBFC, wash: 0xBED6FF)]
        static let plain = Paper(paper: 0xFFFFFF, tip: 0xE9E6F0, inside: 0xFFFFFF, deep: 0xF3E9EA, wash: 0xFFFFFF)
        /// The good thing's place in the garden, oldest first, says its colour, so it never changes.
        static func of(_ n: Int) -> Paper { all[((n % all.count) + all.count) % all.count] }
        fileprivate static func mix(_ h: UInt32) -> SIMD3<Double> { SIMD3(Double(h >> 16 & 255), Double(h >> 8 & 255), Double(h & 255)) / 255 }
    }
    var dye = Paper.all[1]

    var cx = 0.0, cy = 0.0
    var scale = PaperFlower.headScale
    var sheetW = PaperFlower.round, sheetH = PaperFlower.sheetHeight
    var curl = 1.0                      // 0 flat, 1 closed tube
    var swell = 1.0                     // 0 tube, 1 bud
    var corner = 0.0
    var rx = -4.0, ry = 0.0, rz = 0.0, spin = 0.0
    var cut = 1.0                       // the petals cut into the top edge
    var petals = [0.0, 0, 0, 0, 0]      // how far each is open
    var flutter = 0.0, flutterT = 0.0
    var tint = 1.0, veins = 1.0
    var warm = 0.0, heart = 0.0
    var wordGlow = 0.0
    var field = 0.0                     // the blue field behind the words, on the card only
    var fieldRect = CGRect.zero         // from the sheet's middle
    var outline = 1.0
    var cream = 1.0                     // 0 white card, 1 cream paper
    var cool = 0.0                      // evening shade
    var shimmer = 0.0
    var sx = 1.0, sy = 1.0

    // MARK: The bud's outline, top to bottom

    private static let knots = [-1.00, -0.85, -0.65, -0.42, -0.20, 0.10, 0.40, 0.65, 0.85, 1.00]
    private static let wide = Pchip(knots, [0.22, 0.48, 0.76, 0.94, 1.00, 0.99, 0.90, 0.70, 0.44, 0.17])
    private static let tall = Pchip(knots, [-74.0, -64.5, -49.0, -30.5, -14.0, 7.0, 28.0, 44.0, 55.0, 60.0])
    fileprivate static let rows = 32, cols = 10
    private static let rowV = (0...rows).map { -1 + 2 * Double($0) / Double(rows) }
    private static let rowWide = rowV.map(wide.at), rowTall = rowV.map(tall.at)
    private static let hingeWide = wide.at(hinge), hingeTall = tall.at(hinge)

    private var r0: Double { sheetW / (2 * .pi * max(curl, 1e-4)) }
    private var settle: Double { min(max(swell, 0), 1.2) }
    var turn: simd_double3x3 {
        let a = rx * .pi / 180, b = ry * .pi / 180, c = rz * .pi / 180
        let x = simd_double3x3(rows: [[1, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]])
        let y = simd_double3x3(rows: [[cos(b), 0, sin(b)], [0, 1, 0], [-sin(b), 0, cos(b)]])
        let z = simd_double3x3(rows: [[cos(c), -sin(c), 0], [sin(c), cos(c), 0], [0, 0, 1]])
        return z * y * x
    }

    private func onStage(_ p: SIMD3<Double>, _ m: simd_double3x3) -> SIMD3<Double> {
        let q = m * p, f = 1100 / (1100 - q.z * scale)
        return [cx + q.x * scale * f, cy + q.y * scale * f, q.z]
    }

    /// The middle of the bud's lower end, where the stem holds it.
    var bottom: CGPoint {
        let radius = r0 + swell * (Self.radius * Self.rowWide[Self.rows] - sheetW / (2 * .pi))
        let flat = sheetH / 2, y = flat + settle * (Self.rowTall[Self.rows] - flat), phi = spin * .pi / 180 * curl
        let p = onStage([radius * sx * sin(phi), y, radius * sx * cos(phi) - r0], turn)
        return CGPoint(x: p.x, y: p.y)
    }
    mutating func place(on p: CGPoint) {
        cx = 0; cy = 0
        let b = bottom
        cx = p.x - b.x; cy = p.y - b.y
    }
    /// The flower's heart, on its axis a little above the hinge.
    var core: SIMD3<Double> {
        let y = Self.hinge * sheetH / 2 + settle * (Self.hingeTall - Self.hinge * sheetH / 2) + 8
        return onStage([0, y, -r0], turn)
    }
    /// A point on the front of the cup, where the light shines through.
    fileprivate var glowAt: CGPoint {
        let v = 0.40, flat = v * sheetH / 2
        let radius = r0 + swell * (Self.radius * Self.wide.at(v) - sheetW / (2 * .pi))
        let p = onStage([0, flat + settle * (Self.tall.at(v) - flat), radius - r0], turn)
        return CGPoint(x: p.x, y: p.y)
    }

    // MARK: The points

    fileprivate struct Vertex {
        var at: SIMD2<Float>, uv: SIMD2<Float>
        var front: SIMD4<Float>, back: SIMD4<Float>
    }
    fileprivate struct Mesh {
        var points: [Vertex] = [], order: [UInt16] = []
        var split = 0                   // the triangles before this one are behind the heart
        var box = CGRect.zero
    }

    private static let triangles: [SIMD3<UInt16>] = {
        var out: [SIMD3<UInt16>] = []
        let across = cols + 1
        for p in 0..<5 {
            let base = p * across * (rows + 1)
            for j in 0..<rows {
                for i in 0..<cols {
                    let a = UInt16(base + j * across + i), b = a + 1, c = a + UInt16(across), d = c + 1
                    out.append([a, b, d]); out.append([a, d, c])
                }
            }
        }
        return out
    }()

    fileprivate func mesh() -> Mesh {
        let m = turn, r0 = r0, mm = settle, base = sheetW / (2 * .pi), arc = Double.pi * max(curl, 1e-4)
        let sp = spin * .pi / 180 * curl, across = Self.cols + 1, down = Self.rows + 1, total = 5 * across * down
        let mean = petals.reduce(0, +) / 5, moving = petals.contains { abs($0) > 1e-4 } || flutter > 1e-3
        let rh = r0 + swell * (Self.radius * Self.hingeWide - base) + mean * 0.07 * Self.radius
        let yh = Self.hinge * sheetH / 2 + mm * (Self.hingeTall - Self.hinge * sheetH / 2)
        let foot = 60 * mm + (1 - mm) * sheetH / 2

        var solid = [SIMD3<Double>](repeating: .zero, count: total), axis = solid, flat = solid
        for p in 0..<5 {
            let left = -1 + 0.4 * Double(p)
            for j in 0..<down {
                let v = Self.rowV[j], level = v * sheetH / 2
                var r = r0 + swell * (Self.radius * Self.rowWide[j] - base)
                var y = level + mm * (Self.rowTall[j] - level)
                var narrow = 1.0
                if moving {
                    let vw = max(v, Self.hinge), q = (vw - Self.hinge) / 0.40
                    r += mean * 0.07 * Self.radius * exp(-q * q)
                    let s = min(max((Self.hinge - v) / (Self.hinge + 1), 0), 1)
                    if s > 0 {
                        var a = 98 * petals[p] * (1 - (1 - s) * (1 - s)) * Self.reach[p]
                        if flutter > 1e-3 { a += flutter * s * sin(2 * .pi * 6.5 * flutterT + 1.9 * Double(p)) }
                        a *= .pi / 180
                        let dr = r - rh, dy = y - yh
                        r = rh + dr * cos(a) - dy * sin(a)
                        y = yh + dr * sin(a) + dy * cos(a)
                        narrow = min(max(rh / max(r, 1e-3), 0.74), 1)
                    }
                }
                r *= sx
                y = foot + (y - foot) * sy
                let middle = Self.middles[p] * arc + sp
                for i in 0..<across {
                    let u = left + 0.4 * Double(i) / Double(Self.cols), n = (p * down + j) * across + i
                    let phi = middle + (u * arc + sp - middle) * narrow
                    solid[n] = m * SIMD3(r * sin(phi), y, r * cos(phi) - r0)
                    axis[n] = m * SIMD3(0, y, -r0)
                    let f = 1100 / (1100 - solid[n].z * scale)
                    flat[n] = [cx + solid[n].x * scale * f, cy + solid[n].y * scale * f, solid[n].z]
                }
            }
        }

        // Shade.
        let white = SIMD3(1.0, 1, 1), creamy = Paper.mix(dye.paper), tip = Paper.mix(dye.tip)
        let paper = white + (creamy - white) * cream
        let sh = min(max(max(curl * 1.4, (abs(rx) + abs(ry)) / 40), 0), 1)
        let evening = white - cool * (white - SIMD3(0.91, 0.93, 1.0))
        let sun = simd_normalize(SIMD3(-0.45, -0.55, 0.70))
        let bounce = SIMD3(221.0, 229, 255) / 255, through = Paper.mix(dye.inside)
        let warmTip = Paper.mix(dye.inside), warmBase = Paper.mix(dye.deep)

        var out = Mesh()
        out.points.reserveCapacity(total)
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
        for p in 0..<5 {
            for j in 0..<down {
                let v = Self.rowV[j]
                var tk = min(max((-0.22 - v) / 0.62, 0), 1); tk = tk * tk * (3 - 2 * tk)
                let s = min(max((Self.hinge - v) / (Self.hinge + 1), 0), 1)
                let ao = pow(min(max((v - 0.55) / 0.45, 0), 1), 1.5) * sh
                let cup = v > Self.hinge - 0.1 ? exp(-pow((v - 0.05) / 0.55, 2)) : 0
                let hk = v < Self.hinge + 0.5 ? min(max(1 - s * 1.1, 0), 1) : 0
                let plain = paper + (tip - paper) * (tint * tk)
                let shut = paper * 0.90 * SIMD3(0.97, 0.97, 1.0) * evening
                var open = warmTip + (warmBase - warmTip) * hk
                open = open + (tip - open) * (0.35 * tint * pow(tk, 1.5))
                open *= 1 - 0.06 * min(max(1 - s * 2.5, 0), 1)
                for i in 0..<across {
                    let n = (p * down + j) * across + i
                    let du = solid[i < Self.cols ? n + 1 : n] - solid[i > 0 ? n - 1 : n]
                    let dv = solid[j < Self.rows ? n + across : n] - solid[j > 0 ? n - across : n]
                    var normal = simd_cross(dv, du)
                    let len = simd_length(normal)
                    normal = len > 1e-9 ? normal / len : [0, 0, 1]
                    let away = curl < 0.05 ? normal.z : simd_dot(normal, solid[n] - axis[n])
                    if away < 0 { normal = -normal }
                    let nz = min(max(normal.z, 0), 1), nl = min(max(simd_dot(normal, sun), 0), 1)
                    var c = plain * (1 - sh * (0.07 * (1 - nl) + 0.10 * (1 - nz) * (1 - nz)))
                    c *= 1 - 0.10 * sh * pow(1 - nz, 1.5) - 0.12 * ao
                    c += (bounce - c) * (0.10 * ao * (1 - nz))
                    c *= 1 + 0.04 * sh * nl
                    c *= evening
                    c += (through - c) * (0.42 * warm * cup)
                    let inside = shut + (open * (1 + 0.03 * nl) - shut) * min(max(warm, 0), 1)
                    let q = flat[n]
                    x0 = min(x0, q.x); x1 = max(x1, q.x); y0 = min(y0, q.y); y1 = max(y1, q.y)
                    out.points.append(Vertex(at: [Float(q.x), Float(q.y)],
                                             uv: [Float(-1 + 0.4 * Double(p) + 0.4 * Double(i) / Double(Self.cols)), Float(v)],
                                             front: SIMD4(SIMD3<Float>(c), 1), back: SIMD4(SIMD3<Float>(inside), 1)))
                }
            }
        }
        out.box = CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0).insetBy(dx: -9, dy: -9)

        // Far triangles first, in 1024 steps of depth.
        var near = -1e9, far = 1e9
        let deep = Self.triangles.map { t -> Double in
            let z = (flat[Int(t.x)].z + flat[Int(t.y)].z + flat[Int(t.z)].z) / 3
            near = max(near, z); far = min(far, z)
            return z
        }
        let step = 1023 / max(near - far, 1e-6), heartZ = core.z
        var count = [Int](repeating: 0, count: 1025)
        for z in deep { count[Int((z - far) * step) + 1] += 1 }
        for n in 1..<1025 { count[n] += count[n - 1] }
        out.order = [UInt16](repeating: 0, count: deep.count * 3)
        for (n, z) in deep.enumerated() {
            let k = Int((z - far) * step), at = count[k] * 3, t = Self.triangles[n]
            count[k] += 1
            out.order[at] = t.x; out.order[at + 1] = t.y; out.order[at + 2] = t.z
            if z < heartZ { out.split += 1 }
        }
        return out
    }
}

/// A smooth curve through points that never swings past them (the same one the artist's file used).
struct Pchip {
    private let x: [Double], y: [Double], d: [Double]
    init(_ x: [Double], _ y: [Double]) {
        let n = x.count
        let h = (0..<n - 1).map { x[$0 + 1] - x[$0] }, m = (0..<n - 1).map { (y[$0 + 1] - y[$0]) / h[$0] }
        func end(_ h0: Double, _ h1: Double, _ m0: Double, _ m1: Double) -> Double {
            let d = ((2 * h0 + h1) * m0 - h0 * m1) / (h0 + h1)
            if d * m0 <= 0 { return 0 }
            if m0 * m1 <= 0, abs(d) > 3 * abs(m0) { return 3 * m0 }
            return d
        }
        var d = [Double](repeating: 0, count: n)
        for k in 1..<n - 1 where m[k - 1] * m[k] > 0 {
            let a = 2 * h[k] + h[k - 1], b = h[k] + 2 * h[k - 1]
            d[k] = (a + b) / (a / m[k - 1] + b / m[k])
        }
        d[0] = end(h[0], h[1], m[0], m[1])
        d[n - 1] = end(h[n - 2], h[n - 3], m[n - 2], m[n - 3])
        self.x = x; self.y = y; self.d = d
    }
    func at(_ v: Double) -> Double {
        let q = min(max(v, x[0]), x[x.count - 1])
        var k = 0
        while k < x.count - 2, q > x[k + 1] { k += 1 }
        let h = x[k + 1] - x[k], t = (q - x[k]) / h, t2 = t * t, t3 = t2 * t
        return (2 * t3 - 3 * t2 + 1) * y[k] + (t3 - 2 * t2 + t) * h * d[k] + (3 * t2 - 2 * t3) * y[k + 1] + (t3 - t2) * h * d[k + 1]
    }
}

// MARK: - The words

/// One word on the sheet: its left end and baseline from the sheet's middle.
struct FlowerWord: Equatable {
    var text: String
    var x: Double, y: Double, size: Double
}

enum FlowerWords {
    static func face(_ size: Double) -> UIFont { UIFont(name: "Caveat-Bold", size: size) ?? .systemFont(ofSize: size, weight: .heavy) }
    static func width(_ s: String, _ size: Double) -> Double { (s as NSString).size(withAttributes: [.font: face(size)]).width }

    private static func wrap(_ words: [String], _ size: Double, _ most: Double, force: Bool = false) -> [[String]]? {
        let space = width(" ", size)
        var lines: [[String]] = [], line: [String] = [], w = 0.0
        for word in words {
            let ww = width(word, size)
            if ww > most, !force { return nil }
            if !line.isEmpty, w + space + ww > most { lines.append(line); line = [word]; w = ww } else {
                w += (line.isEmpty ? 0 : space) + ww
                line.append(word)
            }
        }
        if !line.isEmpty { lines.append(line) }
        return lines
    }

    /// Split at the spaces. A word too long for any bud is cut into pieces, or it would run off the paper.
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).flatMap { word -> [String] in
            guard word.count > 20 else { return [String(word)] }
            let all = Array(word)
            return stride(from: 0, to: all.count, by: 14).map { String(all[$0..<min($0 + 14, all.count)]) }
        }
    }

    /// The words as the card's field shows them. `left` and `top` are the field's, from the card's middle.
    static func card(_ text: String, size: Double, left: Double, top: Double, width most: Double) -> [FlowerWord] {
        let font = face(size), space = width(" ", size), words = Self.words(text)
        // The field measures a whole line at once, which comes out a hair narrower than its words one by one.
        let lines = wrap(words, size, most * 1.02, force: true) ?? []
        var out: [FlowerWord] = []
        for (n, line) in lines.enumerated() {
            var x = left
            for w in line {
                out.append(FlowerWord(text: w, x: x, y: top + font.ascender + Double(n) * font.lineHeight, size: size))
                x += width(w, size) + space
            }
        }
        return out
    }

    /// Centred on the bud, one line if it can be big, else two, else three (80 letters still fit).
    static func bud(_ text: String) -> [FlowerWord] {
        let words = Self.words(text)
        var lines: [[String]] = [], size = 10.5
        search: for (n, most, big, small) in [(1, 100.0, 27.0, 19.0), (2, 112, 24, 14.5), (3, 112, 19, 10.5)] {
            var s = big
            while s >= small - 1e-6 {
                if let l = wrap(words, s, most), l.count <= n { lines = l; size = s; break search }
                s -= 0.5
            }
        }
        if lines.isEmpty {
            // One very long word, or many: smaller until it fits.
            while size > 6 {
                lines = wrap(words, size, 112, force: true) ?? []
                if Double(lines.count) * size <= 62, words.allSatisfy({ width($0, size) <= 118 }) { break }
                size -= 0.5
            }
        }
        let high = size * 0.98, space = width(" ", size)
        let first = -Double(lines.count - 1) * high / 2 + size * 0.30
        var out: [FlowerWord] = []
        for (n, line) in lines.enumerated() {
            var x = -(line.reduce(0) { $0 + width($1, size) } + space * Double(line.count - 1)) / 2
            for w in line {
                out.append(FlowerWord(text: w, x: x, y: first + Double(n) * high, size: size))
                x += width(w, size) + space
            }
        }
        return out
    }
}

/// The words drawn once, ready to be printed on the paper: the letters, and a soft halo behind them.
final class FlowerInk {
    fileprivate let letters: MTLTexture, halo: MTLTexture?
    fileprivate let area: CGSize
    fileprivate init(letters: MTLTexture, halo: MTLTexture?, area: CGSize) {
        self.letters = letters; self.halo = halo; self.area = area
    }
}

// MARK: - The press

/// Prints paper flowers into pictures. Any thread, each with its own `Bench`.
final class FlowerPress {
    static let shared: FlowerPress? = FlowerPress()
    /// Builds it away from the main thread, so the first "Keep it" waits for nothing.
    static func warmUp() { DispatchQueue.global(qos: .userInitiated).async { _ = shared } }

    /// A printed flower and where it belongs, in the points the flower was given in.
    struct Print {
        var picture: Image
        var frame: CGRect
    }

    private let device: MTLDevice, queue: MTLCommandQueue
    private let paper: MTLRenderPipelineState, sticker: MTLRenderPipelineState, blur: MTLRenderPipelineState, finish: MTLRenderPipelineState
    private let grain: MTLTexture, veins: MTLTexture, core: MTLTexture, blank: MTLTexture

    /// The sheets one thread works on, used again and again.
    final class Bench { fileprivate var sheets: [String: MTLTexture] = [:] }
    private let bench = Bench()

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
              let code = try? device.makeLibrary(source: Self.shader, options: nil) else { return nil }
        func line(_ v: String, _ f: String, _ samples: Int, blend: Bool) -> MTLRenderPipelineState? {
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = code.makeFunction(name: v)
            d.fragmentFunction = code.makeFunction(name: f)
            d.rasterSampleCount = samples
            let c = d.colorAttachments[0]!
            c.pixelFormat = .bgra8Unorm
            if blend {
                c.isBlendingEnabled = true
                c.sourceRGBBlendFactor = .one; c.sourceAlphaBlendFactor = .one
                c.destinationRGBBlendFactor = .oneMinusSourceAlpha; c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            }
            return try? device.makeRenderPipelineState(descriptor: d)
        }
        guard let paper = line("paperPoint", "paperColour", 4, blend: true),
              let sticker = line("stickerPoint", "stickerColour", 4, blend: true),
              let blur = line("wholePoint", "blurColour", 1, blend: false),
              let finish = line("wholePoint", "finishColour", 1, blend: false),
              let g = UIImage(named: "FlowerGrain")?.cgImage, let grain = Self.texture(g, device),
              let h = UIImage(named: "FlowerHeart")?.cgImage, let core = Self.texture(h, device),
              let v = Self.drawVeins().cgImage, let veins = Self.texture(v, device),
              let b = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image(actions: { _ in }).cgImage,
              let blank = Self.texture(b, device) else { return nil }
        self.device = device; self.queue = queue
        self.paper = paper; self.sticker = sticker; self.blur = blur; self.finish = finish
        self.grain = grain; self.veins = veins; self.core = core; self.blank = blank
    }

    private static func texture(_ image: CGImage, _ device: MTLDevice) -> MTLTexture? {
        let w = image.width, h = image.height
        guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false)
        guard let t = device.makeTexture(descriptor: d), let bytes = c.data else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: bytes, bytesPerRow: w * 4)
        return t
    }

    /// The petals' veins, drawn once on the flat sheet.
    private static func drawVeins() -> UIImage {
        let size = CGSize(width: PaperFlower.round, height: PaperFlower.sheetHeight)
        let format = UIGraphicsImageRendererFormat(); format.scale = 4; format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { r in
            let c = r.cgContext, w = size.width, h = size.height
            c.setLineCap(.round)
            func curve(_ a: CGPoint, _ m: CGPoint, _ b: CGPoint, _ width: Double, _ colour: UInt32, _ alpha: Double) {
                c.setStrokeColor(UIColor(Color(hex: colour)).withAlphaComponent(alpha).cgColor)
                c.setLineWidth(width)
                c.move(to: a); c.addQuadCurve(to: b, control: m); c.strokePath()
            }
            for middle in PaperFlower.middles {
                let x = (middle + 1) / 2 * w, low = 0.35 * h, high = 0.07 * h
                for side in [-1.0, 1] {
                    for (j, q) in [(0.030, 0.22), (0.075, 0.16), (0.120, 0.10)].enumerated() {
                        let y = low - (0.05 + 0.07 * Double(j)) * h
                        curve(CGPoint(x: x + side * 0.006 * w, y: y), CGPoint(x: x + side * q.0 * 0.3 * w, y: y - q.1 * 0.5 * h),
                              CGPoint(x: x + side * q.0 / 2 * w, y: y - q.1 * h), 0.7, 0xB9C7F8, 0.45)
                    }
                    curve(CGPoint(x: x, y: low + 0.02 * h), CGPoint(x: x + side * 0.03 * w, y: low - 0.18 * h),
                          CGPoint(x: x + side * 0.055 * w, y: low - 0.34 * h), 1.0, 0xAFC0F8, 0.55)
                }
                curve(CGPoint(x: x, y: low), CGPoint(x: x, y: (low + high) / 2), CGPoint(x: x, y: high), 1.3, 0xAFC0F8, 0.75)
            }
        }
    }

    /// Draws words for the paper. `area` is centred on the sheet and has to hold them all.
    func ink(_ words: [FlowerWord], area: CGSize, sharp: Double, halo: Bool) -> FlowerInk? {
        let format = UIGraphicsImageRendererFormat(); format.scale = sharp; format.opaque = false
        func draw(_ shift: Double) {
            for w in words {
                let font = FlowerWords.face(w.size)
                (w.text as NSString).draw(at: CGPoint(x: area.width / 2 + w.x + shift, y: area.height / 2 + w.y - font.ascender),
                                          withAttributes: [.font: font, .foregroundColor: UIColor.white])
            }
        }
        let renderer = UIGraphicsImageRenderer(size: area, format: format)
        guard let a = renderer.image(actions: { _ in draw(0) }).cgImage, let letters = Self.texture(a, device) else { return nil }
        var soft: MTLTexture?
        if halo {
            // Only the letters' shadow lands in the picture: they are drawn beside it.
            let image = renderer.image { r in
                r.cgContext.setShadow(offset: CGSize(width: 2 * area.width * sharp, height: 0), blur: 12 * sharp, color: UIColor.white.cgColor)
                draw(-2 * area.width)
            }
            soft = image.cgImage.flatMap { Self.texture($0, device) }
        }
        return FlowerInk(letters: letters, halo: soft, area: area)
    }

    private func sheet(_ name: String, _ w: Int, _ h: Int, samples: Int = 1, read: Bool = false, on bench: Bench) -> MTLTexture? {
        let key = "\(name)-\(w)-\(h)"
        if let t = bench.sheets[key] { return t }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false)
        d.usage = samples > 1 ? .renderTarget : [.renderTarget, .shaderRead]
        d.storageMode = read ? .shared : .private
        if samples > 1 { d.textureType = .type2DMultisample; d.sampleCount = samples }
        if bench.sheets.count > 40 { bench.sheets.removeAll() }
        let t = device.makeTexture(descriptor: d)
        bench.sheets[key] = t
        return t
    }

    /// Prints one flower. `sharp` is pixels per point. Without a bench: main thread only.
    func print(_ f: PaperFlower, ink: FlowerInk?, wordColour: SIMD3<Double> = SIMD3(47, 53, 80) / 255, sharp: Double, on other: Bench? = nil) -> Print? {
        let bench = other ?? bench
        let mesh = f.mesh()
        // Sizes in steps of 64 pixels, so the same sheets are used again and again.
        let w = min(4096, (Int(mesh.box.width * sharp) / 64 + 1) * 64), h = min(4096, (Int(mesh.box.height * sharp) / 64 + 1) * 64)
        guard let many = sheet("many", w, h, samples: 4, on: bench), let one = sheet("one", w, h, on: bench), let half = sheet("half", w, h, on: bench),
              let out = sheet("out", w, h, read: true, on: bench), let run = queue.makeCommandBuffer(),
              let points = device.makeBuffer(bytes: mesh.points, length: mesh.points.count * MemoryLayout<PaperFlower.Vertex>.stride),
              let order = device.makeBuffer(bytes: mesh.order, length: mesh.order.count * 2) else { return nil }

        let c = f.core, glow = f.glowAt, tilt = max(0.30, sin((abs(f.rx) + 12) * .pi / 180))
        let field = f.fieldRect, area = ink?.area ?? .zero
        var set: [SIMD4<Float>] = [
            [Float(mesh.box.minX), Float(mesh.box.minY), Float(sharp), 0],
            [Float(w), Float(h), 0, 0],
            [Float(f.cut), Float(f.corner), Float(f.sheetW), Float(f.sheetH)],
            [Float(f.veins), Float(min(1, f.cut * 1.6)), Float(f.outline), Float(f.field)],
            [Float(field.minX), Float(field.minY), Float(field.maxX), Float(field.maxY)],
            [Float(area.width), Float(area.height), Float(f.wordGlow), ink == nil ? 0 : 1],
            [Float(wordColour.x), Float(wordColour.y), Float(wordColour.z), 1],
            [Float((glow.x - mesh.box.minX) * sharp), Float((glow.y - mesh.box.minY) * sharp), Float(62 * f.scale * sharp), Float(min(max(f.shimmer, 0), 1))],
            [Float(c.x), Float(c.y), Float(30 * f.scale / PaperFlower.headScale * (0.6 + 0.4 * f.heart)), Float(tilt)],
            [Float(f.rz * .pi / 180), Float(min(max(f.heart, 0), 1)), Float(2.2 / 1.35 * sharp), 0],
        ]
        let size = set.count * 16
        func pass(_ to: MTLTexture, _ resolve: MTLTexture?, _ work: (MTLRenderCommandEncoder) -> Void) {
            let d = MTLRenderPassDescriptor()
            d.colorAttachments[0].texture = to
            d.colorAttachments[0].loadAction = .clear
            d.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
            d.colorAttachments[0].resolveTexture = resolve
            d.colorAttachments[0].storeAction = resolve == nil ? .store : .multisampleResolve
            guard let e = run.makeRenderCommandEncoder(descriptor: d) else { return }
            e.setVertexBytes(&set, length: size, index: 1)
            e.setFragmentBytes(&set, length: size, index: 1)
            work(e)
            e.endEncoding()
        }
        pass(many, one) { e in
            func paperSide(_ from: Int, _ to: Int) {
                guard to > from else { return }
                e.setRenderPipelineState(paper)
                e.setFrontFacing(.clockwise)
                e.setVertexBuffer(points, offset: 0, index: 0)
                e.setFragmentTexture(grain, index: 0)
                e.setFragmentTexture(veins, index: 1)
                e.setFragmentTexture(ink?.letters ?? blank, index: 2)
                e.setFragmentTexture(ink?.halo ?? blank, index: 3)
                e.drawIndexedPrimitives(type: .triangle, indexCount: (to - from) * 3, indexType: .uint16, indexBuffer: order, indexBufferOffset: from * 6)
            }
            let all = mesh.order.count / 3
            guard f.heart > 0.01 else { return paperSide(0, all) }
            paperSide(0, mesh.split)
            e.setRenderPipelineState(sticker)
            e.setFragmentTexture(core, index: 0)
            e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
            paperSide(mesh.split, all)
        }
        pass(half, nil) { e in
            e.setRenderPipelineState(blur)
            e.setFragmentTexture(one, index: 0)
            e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }
        pass(out, nil) { e in
            e.setRenderPipelineState(finish)
            e.setFragmentTexture(one, index: 0)
            e.setFragmentTexture(half, index: 1)
            e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }
        run.commit()
        run.waitUntilCompleted()
        guard run.status == .completed else { return nil }

        var bytes = Data(count: w * h * 4)
        bytes.withUnsafeMutableBytes { out.getBytes($0.baseAddress!, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0) }
        guard let source = CGDataProvider(data: bytes as CFData),
              let image = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                  provider: source, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        return Print(picture: Image(decorative: image, scale: 1),
                     frame: CGRect(x: mesh.box.minX, y: mesh.box.minY, width: Double(w) / sharp, height: Double(h) / sharp))
    }

    // MARK: The shader

    private static let shader = """
    #include <metal_stdlib>
    using namespace metal;

    // s[0] corner of the picture (points), pixels per point   s[1] picture size (pixels)
    // s[2] cut, corner, sheet width, sheet height   s[3] veins, grain, outline, field
    // s[4] field rect   s[5] words' area, glow, there or not   s[6] words' colour
    // s[7] light inside: middle, radius (pixels), amount   s[8] heart: middle, radius, squash
    // s[9] heart's turn, heart, blur (pixels)

    struct PaperIn { float2 at; float2 uv; float4 front; float4 back; };
    struct PaperOut { float4 at [[position]]; float2 uv; float3 front; float3 back; };

    static float4 place(float2 p, constant float4 *s) {
        float2 q = (p - s[0].xy) * s[0].z / s[1].xy;
        return float4(q.x * 2 - 1, 1 - q.y * 2, 0, 1);
    }

    vertex PaperOut paperPoint(uint n [[vertex_id]], constant PaperIn *v [[buffer(0)]], constant float4 *s [[buffer(1)]]) {
        PaperOut o;
        o.at = place(v[n].at, s);
        o.uv = v[n].uv; o.front = v[n].front.rgb; o.back = v[n].back.rgb;
        return o;
    }

    static float box(float2 p, float2 half_, float r) {
        float2 q = abs(p) - half_ + r;
        return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    }

    fragment float4 paperColour(PaperOut in [[stage_in]], bool front [[front_facing]], constant float4 *s [[buffer(1)]],
                                texture2d<float> grain [[texture(0)]], texture2d<float> veins [[texture(1)]],
                                texture2d<float> ink [[texture(2)]], texture2d<float> halo [[texture(3)]]) {
        constexpr sampler near(filter::linear, address::clamp_to_zero);
        constexpr sampler tile(filter::linear, address::repeat);
        float cut = s[2].x, W = s[2].z, H = s[2].w;
        float2 p = in.uv * float2(W, H) / 2;
        // The top edge, cut into five petals.
        float x = abs(fract((in.uv.x + 1) / 0.4) - 0.5) * 2;
        float y = (in.uv.y + 1) / 2 * H;
        float top = cut * 0.29 * H * pow(x, 1.7);
        float slope = cut * 0.29 * H * 1.7 * pow(max(x, 0.0001), 0.7) / (0.1 * W);
        float d = (y - top) / sqrt(1 + slope * slope);
        float aa = clamp(fwidth(y) * 0.75, 0.05, 1.5);
        float drawn = clamp(cut * 3, 0.0, 1.0), edge = 1.3 * drawn;
        float a = cut > 0.001 ? smoothstep(-edge - aa, -edge + aa, d) : 1.0;
        if (s[2].y > 0.05) { a *= 1 - smoothstep(-aa, aa, box(p, float2(W, H) / 2, s[2].y)); }

        float3 c = mix(float3(1), grain.sample(tile, p * 4 / 512).rgb, s[3].y);
        if (s[3].w > 0.001) {
            float2 m = (s[4].xy + s[4].zw) / 2, r = (s[4].zw - s[4].xy) / 2;
            c = mix(c, float3(232, 237, 254) / 255, s[3].w * (1 - smoothstep(-aa, aa, box(p - m, r, min(18.0, r.y)))));
        }
        float crease = 1 - smoothstep(0.2, 0.7, abs(y - (0.29 * H + 2)));
        c = mix(c, float3(216, 220, 234) / 255, 0.35 * clamp(cut, 0.0, 1.0) * crease);
        float4 vein = veins.sample(near, (in.uv + 1) / 2) * s[3].x;
        c = c * (1 - vein.a) + vein.rgb;
        if (s[5].w > 0.5) {
            float2 q = p / s[5].xy + 0.5;
            c = mix(c, float3(1), 0.9 * s[5].z * halo.sample(near, q).a);
            c = mix(c, s[6].rgb, ink.sample(near, q).a);
        }
        c = mix(c, float3(1), 0.85 * clamp(cut * 2, 0.0, 1.0) * (1 - smoothstep(2.0, 4.0, d)));
        c = mix(c, float3(30, 33, 71) / 255, s[3].z * drawn * (1 - smoothstep(edge - aa, edge + aa, d)));
        c *= front ? in.front : in.back;
        return float4(clamp(c, 0.0, 1.0) * a, a);
    }

    struct Plain { float4 at [[position]]; float2 uv; };

    vertex Plain stickerPoint(uint n [[vertex_id]], constant float4 *s [[buffer(1)]]) {
        float2 uv = float2(n & 1, n >> 1), p = (uv * 2 - 1) * s[8].z * float2(1, s[8].w);
        float c = cos(s[9].x), k = sin(s[9].x);
        Plain o;
        o.at = place(s[8].xy + float2(c * p.x - k * p.y, k * p.x + c * p.y), s);
        o.uv = uv;
        return o;
    }
    fragment float4 stickerColour(Plain in [[stage_in]], constant float4 *s [[buffer(1)]], texture2d<float> t [[texture(0)]]) {
        constexpr sampler near(filter::linear, address::clamp_to_zero);
        return t.sample(near, in.uv) * s[9].y;
    }

    vertex Plain wholePoint(uint n [[vertex_id]]) {
        float2 uv = float2(n & 1, n >> 1);
        Plain o;
        o.at = float4(uv.x * 2 - 1, 1 - uv.y * 2, 0, 1);
        o.uv = uv;
        return o;
    }
    static float soft(texture2d<float> t, float2 uv, float2 step, float sigma) {
        constexpr sampler near(filter::linear, address::clamp_to_zero);
        float sum = 0, all = 0;
        for (int i = -8; i <= 8; i++) {
            float x = i / 8.0 * 2.6, w = exp(-x * x / 2);
            sum += w * t.sample(near, uv + step * x * sigma).a; all += w;
        }
        return sum / all;
    }
    fragment float4 blurColour(Plain in [[stage_in]], constant float4 *s [[buffer(1)]], texture2d<float> t [[texture(0)]]) {
        return float4(0, 0, 0, soft(t, in.uv, float2(1 / s[1].x, 0), s[9].z));
    }
    // The dark line round the whole flower, and the light inside the bud.
    fragment float4 finishColour(Plain in [[stage_in]], constant float4 *s [[buffer(1)]], texture2d<float> t [[texture(0)]], texture2d<float> b [[texture(1)]]) {
        constexpr sampler near(filter::linear, address::clamp_to_zero);
        float4 c = t.sample(near, in.uv);
        if (s[7].w > 0.01) {
            float r = distance(in.uv * s[1].xy, s[7].xy) / s[7].z;
            float a = s[7].w * (r < 0.6 ? mix(0.59, 0.31, r / 0.6) : 0.31 * max(0.0, (1 - r) / 0.4));
            float3 light = mix(float3(1, 0.965, 0.91), float3(1, 0.937, 0.847), min(r / 0.6, 1.0));
            c.rgb = c.rgb * (1 - a) + light * a * c.a;
        }
        float line = clamp(25 * soft(b, in.uv, float2(0, 1 / s[1].y), s[9].z) - 1.75, 0.0, 1.0) * s[3].z;
        float4 navy = float4(float3(30, 33, 71) / 255, 1) * line;
        return c + navy * (1 - c.a);
    }
    """
}
