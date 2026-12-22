import SwiftUI

// Shop animations (owner, 2026-12-15: "animation when we buy items or equip, like top tier apps
// and games"): the piece lifts off its tile and arcs onto Mei, landing with a sparkle poof; on a
// buy, stars fly out of the counter into Mei while the number ticks down; after a piece goes on,
// Mei turns to show it off and a ring of light spreads at the feet. Reduce Motion: none of it.

/// Something flying across the shop: a piece's icon or a star.
struct ShopFlight: Identifiable {
    let id = UUID()
    var image: String
    var glossy = false           // a glossy star, not an outfit icon
    var from: CGPoint
    var to: CGPoint
    var size: CGFloat
    var endScale: CGFloat
    var duration: Double
    var delay: Double = 0
}

/// Moves along a curve from `from` to `to` (a quadratic arc bowing upward), shrinking and
/// turning a little on the way.
private struct ArcMove: ViewModifier, Animatable {
    var t: CGFloat
    var from: CGPoint
    var to: CGPoint
    var endScale: CGFloat
    var animatableData: CGFloat { get { t } set { t = newValue } }

    func body(content: Content) -> some View {
        let lift = min(abs(to.x - from.x) * 0.35 + 90, 220)
        let c = CGPoint(x: (from.x + to.x) / 2, y: min(from.y, to.y) - lift)
        let u = 1 - t
        let p = CGPoint(x: u * u * from.x + 2 * u * t * c.x + t * t * to.x,
                        y: u * u * from.y + 2 * u * t * c.y + t * t * to.y)
        // A little hop up in size at take-off, then shrinking into place.
        let grow = 1 + 0.25 * sin(.pi * min(t * 2, 1))
        let scale = (1 + (endScale - 1) * t) * grow
        return content
            .scaleEffect(scale)
            .rotationEffect(.degrees(Double(sin(.pi * t) * 14)))
            .position(p)
            .opacity(t > 0.97 ? 0 : 1)
    }
}

/// One flight, started when it appears.
struct ShopFlightView: View {
    var flight: ShopFlight
    @State private var t: CGFloat = 0

    var body: some View {
        Group {
            if flight.glossy {
                GlossyIcon(name: flight.image, size: flight.size)
            } else {
                Image(flight.image).resizable().scaledToFit()
                    .frame(width: flight.size, height: flight.size)
                    .shadow(color: .black.opacity(0.12), radius: 6, x: 0, y: 4)
            }
        }
        .modifier(ArcMove(t: t, from: flight.from, to: flight.to, endScale: flight.endScale))
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.timingCurve(0.45, 0, 0.55, 1, duration: flight.duration).delay(flight.delay)) { t = 1 }
        }
    }
}

/// A burst of small sparkles where something lands.
struct SparklePoof: View {
    var at: CGPoint
    @State private var out = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(out ? 0 : 0.7))
                .frame(width: out ? 90 : 10, height: out ? 90 : 10)
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) / 8 * 2 * .pi + 0.3
                Image(systemName: i.isMultiple(of: 2) ? "sparkle" : "circle.fill")
                    .font(.system(size: i.isMultiple(of: 2) ? 14 : 6, weight: .bold))
                    .foregroundStyle(i % 3 == 0 ? Color(hex: 0xFFD35C) : .white)
                    .offset(x: out ? cos(a) * 52 : 0, y: out ? sin(a) * 52 : 0)
                    .scaleEffect(out ? 0.4 : 1.1)
                    .opacity(out ? 0 : 1)
            }
        }
        .position(at)
        .allowsHitTesting(false)
        .onAppear { withAnimation(.easeOut(duration: 0.6)) { out = true } }
    }
}

/// A ring of light that spreads on the floor under Mei.
struct FloorRing: View {
    var trigger: Int
    @State private var spread = false

    var body: some View {
        Ellipse()
            .strokeBorder(Color.white.opacity(spread ? 0 : 0.9), lineWidth: spread ? 1 : 4)
            .frame(width: spread ? 260 : 90, height: spread ? 46 : 14)
            .opacity(trigger > 0 ? 1 : 0)
            .allowsHitTesting(false)
            .onChange(of: trigger) {
                spread = false
                withAnimation(.easeOut(duration: 0.8)) { spread = true }
            }
    }
}

extension OutfitID.Slot {
    /// Where a piece of this slot lands on Mei, as a fraction of Mei's frame.
    var landing: CGPoint {
        switch self {
        case .head: return CGPoint(x: 0.46, y: 0.16)
        case .neck: return CGPoint(x: 0.42, y: 0.6)
        case .floor: return CGPoint(x: 0.46, y: 0.94)
        }
    }
}

// MARK: The "New!" card (owner said yes, 2026-12-15)

/// What the "New!" card shows: a piece just bought.
struct NewItem: Identifiable, Equatable {
    let id = UUID()
    var image: String
    var name: String
    var button: String          // "Put it on", "Put it up"
}

/// A short spotlight for a piece just bought, as games do for a new item: the room dims, a white
/// card pops up with soft light turning behind the piece, "New!" and its name. A tap anywhere (or
/// the button) closes it and calls `done` with the card's centre, so the piece can fly from there.
struct NewItemCard: View {
    var item: NewItem
    /// The named coordinate space the centre handed to `done` is in.
    var space: String
    var done: (CGPoint) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var landed = false      // the piece itself, a beat after the card
    @State private var sway = 0
    @State private var centre: CGPoint = .zero

    var body: some View {
        ZStack {
            Color(hex: 0x1E2A5A).opacity(shown ? 0.45 : 0)
                .ignoresSafeArea()
                .onTapGesture(perform: close)
            VStack(spacing: 12) {
                Text("New!")
                    .font(Theme.font(15, .black, scales: false))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 30)
                    .background(Capsule().fill(Color(hex: 0xFFB43C)))
                    .rotationEffect(.degrees(-4))
                    .pops(landed, 2)
                ZStack {
                    // Soft rays turning behind the piece.
                    TimelineView(Beat(fps: 15, paused: reduceMotion)) { tl in
                        ZStack {
                            ForEach(0..<12, id: \.self) { i in
                                Capsule()
                                    .fill(Theme.peri.opacity(0.16))
                                    .frame(width: 18, height: 150)
                                    .rotationEffect(.degrees(Double(i) * 30))
                            }
                        }
                        .rotationEffect(.degrees(reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 14) / 14 * 360))
                    }
                    Circle().fill(Theme.periWash).frame(width: 120, height: 120)
                    Image(item.image).resizable().scaledToFit()
                        .frame(width: 104, height: 104)
                        .rotationEffect(.degrees(landed || reduceMotion ? 0 : -24))
                        .scaleEffect(landed || reduceMotion ? 1 : 0.2)
                        .iconMove(.sway, sway)
                    Image(systemName: "sparkle")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color(hex: 0xFFD35C))
                        .pops(landed, 4)
                        .offset(x: 58, y: -50)
                    Image(systemName: "sparkle")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.peri)
                        .pops(landed, 8)
                        .offset(x: -60, y: 44)
                }
                .frame(width: 170, height: 160)
                .clipShape(Circle())
                Text(item.name)
                    .font(Theme.font(22, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                Text("It's yours now.")
                    .font(Theme.font(14, .bold, scales: false))
                    .foregroundStyle(Theme.muted)
                Button(action: close) {
                    Text(item.button)
                        .font(Theme.font(17, .black, scales: false))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Capsule().fill(Theme.action))
                }
                .buttonStyle(PressScale())
                .padding(.top, 4)
            }
            .padding(22)
            .frame(width: 280)
            .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(.white))
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: 14)
            .onGeometryChange(for: CGPoint.self) {
                let f = $0.frame(in: .named(space)); return CGPoint(x: f.midX, y: f.midY - 40)
            } action: { centre = $0 }
            .scaleEffect(shown ? 1 : 0.6)
            .opacity(shown ? 1 : 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("New: \(item.name). It's yours now.")
        .accessibilityAddTraits(.isModal)
        .onAppear {
            Haptics.success()
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.62)) { shown = true }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5).delay(0.14)) { landed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { sway += 1 }
        }
    }

    private func close() {
        Haptics.tap()
        withAnimation(.easeIn(duration: 0.18)) { shown = false }
        let c = centre
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { done(c) }
    }
}
