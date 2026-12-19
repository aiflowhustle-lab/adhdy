import SwiftUI

/// A test paywall (owner, 2026-12-19: "let's test with those two images, just the yearly and monthly
/// plan"; the layout idea from another app's paywall, our pictures, words and colours). Nothing is sold:
/// 1.0 ships free with no StoreKit, so the button only closes it and the prices are placeholders.
/// Reached from Test animations (testing builds) and `-debug.open paywall`.
struct PaywallPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var plan: Plan = .yearly
    @State private var firstIn = false
    @State private var secondIn = false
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

            HStack(spacing: 12) {
                // The tired picture comes in first, then the calm one (owner, 2026-12-19: no words on them).
                picture("paywall_before", dim: true)
                    .opacity(firstIn ? 1 : 0)
                    .offset(y: firstIn ? 0 : 24)
                    .scaleEffect(firstIn ? 1 : 0.96)
                picture("paywall_after", dim: false)
                    .opacity(secondIn ? 1 : 0)
                    .offset(x: secondIn ? 0 : 36)
                    .scaleEffect(secondIn ? 1 : 0.92)
                    .blur(radius: secondIn ? 0 : 8)
            }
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
            if reduceMotion { firstIn = true; secondIn = true; return }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.15)) { firstIn = true }
            withAnimation(.spring(response: 0.9, dampingFraction: 0.8).delay(1.05)) { secondIn = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.15) { Haptics.typeTick() }
        }
    }

    private func picture(_ name: String, dim: Bool) -> some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(Image(name).resizable().scaledToFill().saturation(dim ? 0.55 : 1))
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
