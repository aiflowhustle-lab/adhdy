import SwiftUI

// MARK: - Page pieces

/// Home's page: periwinkle, a touch lighter at the top.
/// Home's sky follows the clock (2026-12-09): the top of the page and the scene change a little
/// through the day; the page under the cards stays the same periwinkle. Morning: a soft warm glow.
/// Sunset: a violet top. Night: a deeper top, stars and a crescent moon, fainter clouds.
enum DayPart: String, CaseIterable {
    case morning, day, sunset, night

    static var now: DayPart {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.dayPart"), let p = DayPart(rawValue: forced) { return p }
        #endif
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11: return .morning
        case 11..<17: return .day
        case 17..<20: return .sunset
        default: return .night
        }
    }

    /// The colour at the very top of the page (white text stays readable on all of them).
    var top: Color {
        switch self {
        case .morning, .day: return Theme.periLight
        case .sunset: return Color(hex: 0x9F8CF2)
        case .night: return Color(hex: 0x4F66D8)
        }
    }
}

/// Where Goj lives on Home (owner's eight pictures, 2026-12-09, design/goj-homes-AB): a cloud room
/// or a cloud island, each in four lights. Saved; the room unless Me's setting says otherwise.
enum HomePlace: String, CaseIterable, Identifiable {
    case room, island
    static let key = "goj.home.place"
    var id: String { rawValue }
    var title: String { self == .room ? "Room" : "Island" }

    func asset(_ part: DayPart) -> String {
        "GojCloud" + (self == .room ? "Room" : "Island") + part.rawValue.capitalized
    }

    /// The colour of the picture's top edge, for the page behind it and the status bar cover.
    func top(_ part: DayPart) -> Color {
        guard self == .room else {
            return part == .morning ? Color(hex: 0x9DB0F6) : part.top
        }
        switch part {
        case .morning: return Color(hex: 0xB2BEF3)
        case .day: return Color(hex: 0xA3B6FB)
        case .sunset: return Color(hex: 0xAB9ADD)
        case .night: return Color(hex: 0x4D61C8)
        }
    }
}

/// The place's picture behind the top of Home's page. It is drawn for a 402 pt wide screen whose
/// content starts 59 pt down (1206 x 1320 px = 402 x 440 pt from the very top of the screen), with
/// the ground under Goj's feet 256 pt from the picture's top. On other widths it is scaled to the
/// screen's width around that ground line, so he still stands on it. Its bottom is `Theme.peri`.
struct HomePlaceArt: View {
    var place: HomePlace
    var part: DayPart
    @Environment(\.dynamicTypeSize) private var typeSize
    private var air: CGFloat { HomeView.roomAir(typeSize) }
    private static func top(_ air: CGFloat, _ scale: CGFloat) -> CGFloat { 197 + air - (256 + 360) * scale }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let scale = w / 402
            ZStack(alignment: .top) {
                // Under the picture the page is one blue, so no line shows where the picture ends (2026-12-26).
                Theme.peri
                    .frame(width: w, height: g.size.height + 900)
                    .offset(y: w * 2400 / 1206 - 2)
                    .allowsHitTesting(false)
                ForEach(DayPart.allCases, id: \.self) { p in
                    if p == part {
                        // The picture, and above it its own top edge stretched far up (the wall or sky,
                        // and the lamp's cord), so pulling the page down shows more of the place
                        // and never a seam (owner, 2026-12-09).
                        Group {
                            if place == .room {
                                RoomLayers(part: p, scale: scale)
                            } else {
                                Image(place.asset(p)).resizable().allowsHitTesting(false)
                            }
                        }
                            .frame(width: w, height: w * 2400 / 1206)
                            .overlay(alignment: .bottom) {
                                LinearGradient(stops: [.init(color: Theme.peri.opacity(0), location: 0),
                                                       .init(color: Theme.peri.opacity(0.35), location: 0.4),
                                                       .init(color: Theme.peri, location: 1)], startPoint: .top, endPoint: .bottom)
                                    .frame(height: 130 * scale)
                                    .allowsHitTesting(false)
                            }
                            .overlay(alignment: .top) {
                                Image(place.asset(p) + "Top")
                                    .resizable()
                                    .frame(width: w, height: 900)
                                    .offset(y: -899)
                                    .allowsHitTesting(false)
                            }
                            .overlay(alignment: .topLeading) {
                                if place == .room { RoomLife(scale: w / 402, night: p == .night) }
                            }
                            .transition(.opacity)
                    }
                }
            }
            // The tall pictures (owner, 2026-12-09) are 2400 px: the first 1080 px (360 pt) are the
            // ceiling or high sky that only shows when the page is pulled down.
            .offset(y: Self.top(air, scale))
        }
        .frame(width: UIScreen.main.bounds.width)
    }
}

/// The room from the owner's layers (2026-12-09, `design/goj-homes-AB/layers/`, numbers in its
/// `layers.txt`): the base picture, clouds drifting behind the window's frame, the alarm clock's hands
/// at the real time, the cat lantern swaying on its cord and the star jar. A tap swings the lantern or
/// shakes the jar. Stacked at rest they are the finished picture to the pixel. All positions are
/// pixels of the 1206 x 2400 picture, drawn at `scale / 3`. Reduce Motion: nothing sways or drifts.
private struct RoomLayers: View {
    var part: DayPart
    var scale: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @Environment(\.stageCovered) private var covered
    @State private var lanternTap: Date?        // nil once the swing has died out
    @State private var jarTap: Date?
    @EnvironmentObject private var store: HabitStore

    private var name: String { "GojRoom" + part.rawValue.capitalized }
    private var k: CGFloat { scale / 3 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(name + "Base").resizable()
                .accessibilityHidden(true)
            RoomDecorLayer(pieces: store.roomDecor, part: part, k: k)
            // Each piece is redrawn only as often as it moves (2026-12-15): the clouds creep, the
            // clock changes once a minute, the jar only moves after a tap.
            TimelineView(Beat(fps: 10, paused: resting)) { line in clouds(line.date) }
            piece("Window", x: 60, y: 1232, w: 312, h: 327)
            TimelineView(.everyMinute) { line in RoomClockHands(now: line.date, part: part, k: k) }
            TimelineView(Beat(fps: lanternTap == nil ? 15 : 30, paused: resting)) { line in
                lantern(line.date)
            }
            TimelineView(Beat(fps: 30, paused: resting || jarTap == nil)) { line in jar(line.date) }
            tapArea(x: 603, y: 1334, label: "Swing the lantern") {
                let now = Date()
                lanternTap = now
                Haptics.purr()
                DispatchQueue.main.asyncAfter(deadline: .now() + 6) { if lanternTap == now { lanternTap = nil } }
            }
            tapArea(x: 1078, y: 1505, label: "Open \(MeiName.shown)'s jar") {
                let now = Date()
                jarTap = now
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if jarTap == now { jarTap = nil } }
                // The jar rocks, then opens (2026-12-15: it holds the brain dump now).
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    NotificationCenter.default.post(name: .openMeiJar, object: nil)
                }
            }
        }
    }

    /// An image whose top left corner sits at (x, y) px of the picture.
    private func piece(_ layer: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        Image(name + layer).resizable().frame(width: w * k, height: h * k)
            .frame(width: 1206 * k, height: 2400 * k, alignment: .topLeading)
            .offset(x: x * k, y: y * k)
    }

    private var resting: Bool { reduceMotion || phase != .active || covered }

    /// The 672 px band slides right once every 100 s, with a second copy behind it, seen through the
    /// round glass: a 224 px circle whose top left is at (103, 1296).
    private func clouds(_ now: Date) -> some View {
        let t = now.timeIntervalSinceReferenceDate
        let slide = reduceMotion ? 0 : CGFloat((t / 100).truncatingRemainder(dividingBy: 1)) * 672
        return ZStack(alignment: .topLeading) {
            ForEach([slide, slide - 672], id: \.self) { x in
                Image(name + "Clouds").resizable().frame(width: 672 * k, height: 224 * k).offset(x: (x - 103) * k)
            }
        }
        .frame(width: 224 * k, height: 224 * k, alignment: .topLeading)
        .clipShape(Circle())
        .offset(x: 103 * k, y: 1296 * k)
    }

    /// The lantern hangs from (603, 1280): a small sway all the time, a damped swing after a tap.
    private func lantern(_ now: Date) -> some View {
        let t = now.timeIntervalSinceReferenceDate
        let still = reduceMotion
        let sinceLantern = lanternTap.map { max(0, now.timeIntervalSince($0)) } ?? 6
        let kick = sinceLantern < 6 ? 11 * exp(-0.9 * sinceLantern) * sin(sinceLantern * 2 * .pi / 1.5) : 0
        let sway = still ? 0 : 1.4 * sin(t * 2 * .pi / 4.6) + kick
        return piece("Lantern", x: 528, y: 1252, w: 150, h: 165)
            .rotationEffect(.degrees(sway), anchor: UnitPoint(x: 603.0 / 1206, y: 1280.0 / 2400))
    }

    /// The jar rocks on its base after a tap.
    private func jar(_ now: Date) -> some View {
        let sinceJar = jarTap.map { max(0, now.timeIntervalSince($0)) } ?? 2
        let rock = !reduceMotion && sinceJar < 2 ? 9 * exp(-2.4 * sinceJar) * sin(sinceJar * 2 * .pi / 0.32) : 0
        return piece("Jar", x: 1042, y: 1456, w: 72, h: 99)
            .rotationEffect(.degrees(rock), anchor: UnitPoint(x: 1078.0 / 1206, y: 1552.0 / 2400))
    }

    private func tapArea(x: CGFloat, y: CGFloat, label: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.slice()
            action()
        } label: {
            Color.clear.frame(width: 56, height: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .offset(x: x * k - 28, y: y * k - 28)
        .accessibilityHidden(true)          // only for fun: the jar has its own button beside "Today"
        .accessibilityLabel(label)
    }
}

/// The room breathes (owner, 2026-12-09: "so it feels alive"): the lantern's glow swells and fades and
/// a few specks of dust float up through its light. Drawn over the picture in the picture's own
/// points (402 wide); nothing in the art is changed. Still with Reduce Motion or in the background.
private struct RoomLife: View {
    var scale: CGFloat
    var night: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @Environment(\.stageCovered) private var covered

    /// The part of the picture that the light and the dust reach; only this much is redrawn.
    private static let lit = CGRect(x: 75, y: 358, width: 252, height: 258)

    /// The lantern's centre and the rug's line, in points of the 402 pt wide picture.
    private static let lantern = CGPoint(x: 201, y: 444)
    private static let rugY: CGFloat = 618

    var body: some View {
        // Plain round shapes, moved by the system (2026-12-15). As one drawing (`Canvas`) the same
        // light was repainted 20 times a second and cost a third of Home's work at rest.
        TimelineView(Beat(fps: 15, paused: reduceMotion || phase != .active || covered)) { line in
            let t = line.date.timeIntervalSinceReferenceDate
            let c = CGPoint(x: (Self.lantern.x - Self.lit.minX) * scale, y: (Self.lantern.y - Self.lit.minY) * scale)
            ZStack {
                // Glow: one slow breath every 5 s.
                let breath = 0.5 + 0.5 * sin(t * 2 * .pi / 5)
                let r = (night ? 74 : 56) * scale
                let most = (night ? 0.2 : 0.12) + 0.1
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: 0xFFF3C4, opacity: most), Color(hex: 0xFFF3C4, opacity: 0)],
                                         center: .center, startRadius: 0, endRadius: r))
                    .frame(width: r * 2, height: r * 2)
                    .scaleEffect(1 + 0.1 * breath)
                    .opacity((most - 0.1 + 0.1 * breath) / most)
                    .position(c)

                // Dust in the light: each speck rises slowly, sways, and fades in and out.
                ForEach(0..<9, id: \.self) { i in
                    let k = Double(i)
                    let life = 9 + k.truncatingRemainder(dividingBy: 4) * 2
                    let u = ((t + k * 3.7) / life).truncatingRemainder(dividingBy: 1)
                    let depth = 0.25 + 0.7 * (1 - u)                      // 1 = at the rug, 0 = at the lantern
                    let spread = (0.5 - ((k * 0.37).truncatingRemainder(dividingBy: 1))) * 2
                    let size = (1.6 + k.truncatingRemainder(dividingBy: 3) * 0.7) * scale
                    Circle()
                        .fill(Color.white)
                        .frame(width: size, height: size)
                        .opacity((night ? 0.75 : 0.55) * sin(u * .pi))
                        .position(x: c.x + spread * 120 * depth * scale + sin(t * 0.6 + k) * 5 * scale,
                                  y: c.y + (Self.rugY - Self.lantern.y) * depth * scale)
                }
            }
        }
        .frame(width: Self.lit.width * scale, height: Self.lit.height * scale)
        .offset(x: Self.lit.minX * scale, y: Self.lit.minY * scale)
        .allowsHitTesting(false)
    }
}

struct HomeBackground: View {
    var top: Color = Theme.periLight
    var body: some View {
        LinearGradient(stops: [
            .init(color: top, location: 0),
            .init(color: Theme.peri, location: 0.45),
            .init(color: Theme.peri, location: 1),
        ], startPoint: .top, endPoint: .bottom)
        .accessibilityHidden(true)
    }
}

/// Covers the status bar so cards scroll under a clean edge instead of under the clock: a zero-height
/// view at the top of the safe area whose fill runs up under the status bar, then a short fade.
struct StatusBarCover: View {
    var top: Color = Theme.periLight
    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 0)
                .background(top.ignoresSafeArea(edges: .top))
            LinearGradient(colors: [top, top.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 14)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Scene pieces

/// A soft 4-point star.
struct Sparkle: Shape {
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height) / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var path = Path()
        path.move(to: p(12, 0))
        path.addCurve(to: p(24, 12), control1: p(13, 8), control2: p(16, 11))
        path.addCurve(to: p(12, 24), control1: p(16, 13), control2: p(13, 16))
        path.addCurve(to: p(0, 12), control1: p(11, 16), control2: p(8, 13))
        path.addCurve(to: p(12, 0), control1: p(8, 11), control2: p(11, 8))
        path.closeSubpath()
        return path
    }
}
