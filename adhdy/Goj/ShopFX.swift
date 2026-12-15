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
