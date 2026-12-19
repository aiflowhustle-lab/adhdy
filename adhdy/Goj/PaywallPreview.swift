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
                planCard(.monthly, title: "1 month", price: "$4.99", per: "a month", note: "Billed monthly")
                planCard(.yearly, title: "12 months", price: "$29.99", per: "a year", note: "Just $2.49 a month", tag: "Save 50%")   // App Review 3.1.2(c): the billed amount is the big price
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
            // App Review 3.1.2: working links to the terms and the privacy policy on the paywall itself.
            HStack(spacing: 18) {
                Link("Terms of use", destination: MeiLinks.terms)
                Link("Privacy policy", destination: MeiLinks.privacy)
            }
            .font(Theme.font(11, .bold, scales: false))
            .foregroundStyle(Color(hex: 0x7C849C))
            .padding(.top, 4)
            .padding(.bottom, 6)
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear {
            start = Date().addingTimeInterval(UserDefaults.standard.double(forKey: "debug.paywallDelay"))   // debug: wait out the opening logo in recordings
            guard !reduceMotion else { return }
            for at in PaywallTiming.taps {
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

/// The two pictures as one moment (owner, 2026-12-19: "great motion"; they picked "the light changes"
/// of three). Every value is a function of the time since the page opened: one card lifts in tired, a
/// band of light sweeps across it and leaves the calm picture, then the card splits in two, slowly and
/// smoothly, the calm one moving right as the tired one slides out from under it to the left.
struct PaywallReveal<Card: View>: View {
    let start: Date
    var still = false
    @ViewBuilder let card: (String, Bool, Double) -> Card


    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width - 12) / 2, h = geo.size.height
            let slot = (w + 12) / 2                    // from the middle to each card's place
            TimelineView(Beat(fps: 60, paused: still)) { line in
                let t = still ? 10 : line.date.timeIntervalSince(start)
                ZStack { change(t, w: w, h: h, slot: slot) }
                .frame(width: geo.size.width, height: h)
            }
        }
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

    /// The light changes (owner's pick of three, 2026-12-19). One card lifts in tired; a band of light sweeps across it and leaves the
    /// calm picture behind (the same desk, colour back, a smile); then the card splits in two, the calm
    /// one moving right while the tired one slides out from under it to the left.
    /// The pairs shown in turn: the desk, then the bedroom (owner, 2026-12-19: "when the others are
    /// finished show those, and keep" going).
    static var pairs: [(tired: String, calm: String)] {
        [("paywall_before", "paywall_after"), ("paywall_before2", "paywall_after2")]
    }
    /// After the first reveal has settled, both cards change to the next pair with the same band of
    /// light, the tired one first, then the calm one, and keep taking turns.
    static var firstSwap: Double { 6.0 }
    static var swapEvery: Double { 4.5 }

    @ViewBuilder private func change(_ t: Double, w: Double, h: Double, slot: Double) -> some View {
        let enter = spring(t - 0.1, 9, 6.5)
        let p = ease(clamp((t - 1.25) / 0.95))                  // the first sweep, on one card
        let split = spring(t - 2.45, 5.2, 4.4)          // a little slower, smooth (owner)
        let float = 3 * sin(t * 1.3) * clamp((t - 3.6) / 0.8)
        let zoomT = 1.12 - 0.12 * clamp(t / 2.4) + 0.015 * sin(t * 0.7)
        let pairs = Self.pairs, n = pairs.count
        let k = t < Self.firstSwap ? 0 : Int((t - Self.firstSwap) / Self.swapEvery) + 1
        let tk = Self.firstSwap + Double(max(0, k - 1)) * Self.swapEvery
        let was = pairs[max(0, k - 1) % n], now = pairs[k % n]
        let pl = k == 0 ? 0 : ease(clamp((t - tk) / 0.9))
        let pr = k == 0 ? p : ease(clamp((t - tk - 0.35) / 0.9))
        let bump = k == 0 ? 0.025 * wobble(t - 2.2, 14, 6) : 0.02 * wobble(t - tk - 1.25, 14, 6)
        swept(was.tired, true, now.tired, true, pl, zoomT, w: w, h: h)
            .overlay(Color(hex: 0x6E7590).opacity(0.12 * split).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)))
            .scaleEffect(mix(0.9, 1, split) + (k == 0 ? 0 : 0.015 * wobble(t - tk - 0.9, 14, 6)))
            .rotation3DEffect(.degrees(-4 * split + 1.2 * sin(t * 0.9) * split), axis: (x: 0.35, y: 1, z: 0), perspective: 0.6)
            .rotationEffect(.degrees(-1.5 * split))
            .offset(x: -slot * split, y: 3 * sin(t * 1.3 + 2.2) * clamp((t - 3.6) / 0.8))
            .opacity(split > 0 ? clamp(split * 2) : 0)
            .shadow(color: Color(hex: 0x2A3B6E).opacity(0.16 * split), radius: 18, y: 12)
            .zIndex(0)
        Group {
            if k == 0 { swept(pairs[0].tired, true, pairs[0].calm, false, pr, zoomT, w: w, h: h) }
            else { swept(was.calm, false, now.calm, false, pr, zoomT, w: w, h: h) }
        }
        .overlay { sparkles(k == 0 ? t - 1.75 : t - tk - 0.75, w: w, h: h) }
        .scaleEffect(mix(0.86, 1.06, enter) - 0.06 * split + bump)
        .rotation3DEffect(.degrees(16 * (1 - enter) + 6 * split * (1 - split) * 2), axis: (x: 0.35, y: 1, z: 0), perspective: 0.6)
        .rotationEffect(.degrees(2 * (1 - enter)))
        .offset(x: slot * split, y: 40 * (1 - enter) + float)
        .opacity(clamp((t - 0.1) / 0.3))
        .shadow(color: (p > 0.5 ? Theme.action : Color(hex: 0x2A3B6E)).opacity(0.2 * enter), radius: 20, y: 12)
        .zIndex(1)
    }

    /// One card, `from` under `to`, with `to` uncovered left to right behind a band of light.
    private func swept(_ from: String, _ fromDim: Bool, _ to: String, _ toDim: Bool, _ p: Double, _ zoom: Double, w: Double, h: Double) -> some View {
        ZStack(alignment: .leading) {
            card(from, fromDim, zoom)
                .frame(width: w, height: h)
            if p > 0 {
                card(to, toDim, zoom)
                    .frame(width: w, height: h)
                    .mask(alignment: .leading) { Rectangle().frame(width: max(0.1, (w + 60) * p)) }
                LinearGradient(colors: [.clear, .white.opacity(toDim ? 0.55 : 0.9), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 70, height: h)
                    .offset(x: (w + 60) * p - 50)
                    .opacity(sin(p * .pi))
                    .blendMode(.plusLighter)
            }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
    private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    private func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
    private func spring(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
    private func wobble(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
}

enum PaywallTiming {
    /// When the reveal taps: the card lands, the sweep starts, the sweep ends, the split.
    static let taps: [Double] = [0.15, 1.3, 2.2, 2.5]
}
