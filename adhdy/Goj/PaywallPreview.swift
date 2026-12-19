import SwiftUI

/// A test paywall (owner, 2026-12-19: "let's test with those two images, just the yearly and monthly
/// plan"; the layout idea from another app's paywall, our pictures, words and colours). Nothing is sold:
/// 1.0 ships free with no StoreKit, so the button only closes it and the prices are placeholders.
/// Reached from Test animations (testing builds) and `-debug.open paywall`.
struct PaywallPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var plan: Plan = .yearly
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Plan { case yearly, monthly }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { Haptics.tap(); dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(hex: 0xB4BACB))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close")
                Spacer()
                Text("Restore")
                    .font(Theme.font(15, .semibold, scales: false))
                    .foregroundStyle(Color(hex: 0xB4BACB))
                    .frame(height: 44)
            }
            .padding(.horizontal, 12)

            Text("Less chaos.\nMore you.")
                .font(Theme.font(30, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(-2)
                .padding(.top, 2)

            PaywallReveal(start: start, still: reduceMotion) { name, dim, zoom in picture(name, dim: dim, zoom: zoom) }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .frame(maxHeight: Phone.small ? 250 : 410)

            HStack(spacing: 12) {
                planCard(.monthly, title: "1 month", price: "$4.99", per: "per month", note: "Billed monthly")
                planCard(.yearly, title: "12 months", price: "$2.49", per: "per month", note: "$29.99 a year", tag: "Save 50%")
            }
            .padding(.horizontal, 20)
            .padding(.top, 26)

            Spacer(minLength: 10)

            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(hex: 0x2FBF71))
                Text("Cancel anytime")
                    .font(Theme.font(14, .bold, scales: false))
                    .foregroundStyle(GojoColor.ink)
            }
            .padding(.bottom, 12)

            Button {
                Haptics.typeTick()
                dismiss()
            } label: {
                Text("Continue")
                    .font(Theme.font(18, .heavy, scales: false))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x6F8DF7), Theme.action], startPoint: .top, endPoint: .bottom)))
                    .shadow(color: Theme.action.opacity(0.3), radius: 12, y: 6)
            }
            .buttonStyle(PressScale())
            .padding(.horizontal, 20)

            Text(plan == .yearly ? "$29.99 a year, renews each year. Cancel in Settings at least a day before." :
                                   "$4.99 a month, renews each month. Cancel in Settings at least a day before.")
                .font(Theme.font(11, .semibold, scales: false))
                .foregroundStyle(Color(hex: 0x9AA2B8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
                .padding(.top, 10)
                .padding(.bottom, 6)
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear {
            start = Date()
            guard !reduceMotion else { return }
            for at in [0.15, PaywallTiming.deal, PaywallTiming.deal + 0.55] {
                DispatchQueue.main.asyncAfter(deadline: .now() + at) { Haptics.typeTick() }
            }
        }
    }

    private func picture(_ name: String, dim: Bool, zoom: Double = 1) -> some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(Image(name).resizable().scaledToFill().saturation(dim ? 0.55 : 1).scaleEffect(zoom))
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(dim ? "Tired at a messy desk" : "Calm and smiling at a tidy desk")
    }

    private func planCard(_ p: Plan, title: String, price: String, per: String, note: String, tag: String? = nil) -> some View {
        let on = plan == p
        return Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { plan = p }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(Theme.font(19, .black, scales: false))
                    .foregroundStyle(GojoColor.ink)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(price).font(Theme.font(22, .black, scales: false)).foregroundStyle(on ? Theme.action : GojoColor.ink)
                    Text(per).font(Theme.font(12, .bold, scales: false)).foregroundStyle(Color(hex: 0x7C849C))
                }
                Text(note)
                    .font(Theme.font(13, .semibold, scales: false))
                    .foregroundStyle(Color(hex: 0x7C849C))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .padding(.top, tag == nil ? 0 : 8)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(on ? Color(hex: 0xEEF2FF) : .white))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(on ? Theme.action : Color(hex: 0xE3E7F0), lineWidth: on ? 2.5 : 1.5))
            .overlay(alignment: .top) {
                if let tag {
                    Text(tag)
                        .font(Theme.font(12, .heavy, scales: false))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 24)
                        .background(Capsule().fill(Theme.action))
                        .offset(y: -12)
                }
            }
            .overlay(alignment: .topTrailing) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(on ? Theme.action : Color(hex: 0xD3D8E4))
                    .padding(12)
            }
        }
        .buttonStyle(PressScale())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The two pictures as one moment (owner, 2026-12-19: "great motion", the tired one should move too).
/// Every value is a function of the time since the page opened. The tired picture lifts in alone in
/// the middle, tilted in depth, and settles while its picture slowly zooms; then it slides to the left
/// and leans away as the calm one is dealt out from behind it, turning face on with a spring, a band of
/// light runs across it and four sparkles pop. After that both float on their own slow beats.
struct PaywallReveal<Card: View>: View {
    let start: Date
    var still = false
    @ViewBuilder let card: (String, Bool, Double) -> Card

    static var deal: Double { PaywallTiming.deal }

    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width - 12) / 2, h = geo.size.height
            let slot = (w + 12) / 2                    // from the middle to each card's place
            TimelineView(Beat(fps: 60, paused: still)) { line in
                let t = still ? 10 : line.date.timeIntervalSince(start)
                ZStack {
                    calm(t, w: w, h: h, slot: slot)
                    tired(t, w: w, h: h, slot: slot)
                }
                .frame(width: geo.size.width, height: h)
            }
        }
    }

    private func tired(_ t: Double, w: Double, h: Double, slot: Double) -> some View {
        let enter = spring(t - 0.1, 9, 6.5)                      // lifts in
        let move = spring(t - Self.deal, 8, 6)                   // slides to its place
        let x = -slot * move
        let float = 3 * sin(t * 1.3) * clamp((t - Self.deal - 0.8) / 0.8)
        return card("paywall_before", true, 1.12 - 0.12 * clamp(t / 2.4) + 0.015 * sin(t * 0.7))
            .frame(width: w, height: h)
            .overlay(Color(hex: 0x6E7590).opacity(0.12 * move).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)))
            .scaleEffect(mix(0.86, 1.06, enter) - 0.06 * move)
            .rotation3DEffect(.degrees(16 * (1 - enter) - 4 * move + 1.2 * sin(t * 0.9) * move), axis: (x: 0.35, y: 1, z: 0), perspective: 0.6)
            .rotationEffect(.degrees(-1.5 * move + 2 * (1 - enter)))
            .offset(x: x, y: 40 * (1 - enter) + float)
            .opacity(clamp((t - 0.1) / 0.3))
            .shadow(color: Color(hex: 0x2A3B6E).opacity(0.18 * enter), radius: 18, y: 12)
            .zIndex(1)
    }

    private func calm(_ t: Double, w: Double, h: Double, slot: Double) -> some View {
        let d = t - Self.deal
        let out = spring(d, 8.5, 5.5)                            // dealt out from behind
        let turn = spring(d - 0.05, 10, 6)
        let x = slot * out
        let float = 3 * sin(t * 1.3 + 2.2) * clamp((d - 0.8) / 0.8)
        let shine = clamp((d - 0.45) / 0.7)
        return card("paywall_after", false, 1.1 - 0.1 * clamp(d / 1.6) + 0.015 * sin(t * 0.7 + 1))
            .frame(width: w, height: h)
            .overlay {
                GeometryReader { g in
                    LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width * 0.45)
                        .rotationEffect(.degrees(18))
                        .offset(x: mix(-g.size.width * 0.7, g.size.width * 1.2, shine))
                        .opacity(shine > 0 && shine < 1 ? 1 : 0)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .allowsHitTesting(false)
            }
            .overlay { sparkles(d, w: w, h: h) }
            .scaleEffect(mix(0.82, 1, out) + 0.03 * wobble(d - 0.3, 14, 6))
            .rotation3DEffect(.degrees(-38 * (1 - turn)), axis: (x: 0.2, y: 1, z: 0), perspective: 0.6)
            .rotationEffect(.degrees(4 * (1 - out)))
            .offset(x: x, y: 10 * (1 - out) + float)
            .opacity(d > 0 ? clamp(d / 0.12) : 0)
            .shadow(color: Theme.action.opacity(0.22 * out), radius: 20, y: 12)
            .zIndex(0)
    }

    /// Four sparkles pop round the calm picture as it lands.
    private func sparkles(_ d: Double, w: Double, h: Double) -> some View {
        ZStack {
            ForEach(0..<4, id: \.self) { n in
                let q = clamp((d - 0.5 - Double(n) * 0.07) / 0.6)
                let at = [CGPoint(x: 0.92, y: 0.06), CGPoint(x: 0.06, y: 0.22), CGPoint(x: 0.96, y: 0.6), CGPoint(x: 0.12, y: 0.9)][n]
                Image(systemName: "sparkle")
                    .font(.system(size: n % 2 == 0 ? 22 : 15, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: Theme.action.opacity(0.5), radius: 4)
                    .scaleEffect(sin(q * .pi) * 1.2)
                    .rotationEffect(.degrees(q * 90))
                    .position(x: at.x * w, y: at.y * h)
            }
        }
        .allowsHitTesting(false)
    }

    private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    private func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
    private func spring(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
    private func wobble(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
}

enum PaywallTiming { static let deal = 1.55 }
