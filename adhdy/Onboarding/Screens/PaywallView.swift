import SwiftUI
import StoreKit

/// Clean, App Review–friendly paywall:
/// visible close button, real prices from StoreKit, clear trial + renewal terms,
/// Restore Purchases, Terms & Privacy links. No fake timers or fake "was" prices.
struct PaywallView: View {
    var name: String
    var onClose: () -> Void
    var onPurchased: () -> Void

    @Environment(GojoStore.self) private var store
    @State private var selectedID = GojoStore.yearlyID
    @State private var trialAvailable = false

    // TODO: replace with your real URLs before submitting.
    private let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    private let privacyURL = URL(string: "https://example.com/adhdy/privacy")!

    private var selectedProduct: Product? { store.products.first { $0.id == selectedID } }
    private var showsTrial: Bool { trialAvailable && selectedID == GojoStore.yearlyID }
    private var trialDays: Int { store.yearly.flatMap { store.trialDays(for: $0) } ?? 7 }

    var body: some View {
        VStack(spacing: 0) {
            topBar

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    benefits
                    plans
                    if showsTrial { trialTimeline }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }

            footer
        }
        .background(GojoColor.cream.ignoresSafeArea())
        .task {
            await store.loadProducts()
            if let yearly = store.yearly {
                trialAvailable = await store.isTrialAvailable(for: yearly)
            }
        }
        .alert(
            "Hmm",
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    // MARK: Sections

    private var topBar: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(GojoColor.inkSoft)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white))
            }
            .accessibilityLabel("Close")
            Spacer()
            Button("Restore") { Task { await store.restore(); if store.hasPremium { onPurchased() } } }
                .font(GojoFont.body(15))
                .foregroundStyle(GojoColor.inkSoft)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var header: some View {
        VStack(spacing: 10) {
            JoMascot(mood: .proud, size: 120)
            Text("Unlock all of adhdy")
                .font(GojoFont.title(30))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
            Text("Your plan is ready, \(name). Premium gives it everything it needs to stick.")
                .font(GojoFont.body(16))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
        }
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 12) {
            benefit("🪜", "Unlimited tasks, auto-split into tiny steps")
            benefit("👯", "Focus-buddy timer with Jo")
            benefit("🔁", "Routines with comeback streaks")
            benefit("🎨", "Jo outfits & rewards shop")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
    }

    private func benefit(_ emoji: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji).font(.system(size: 22))
            Text(text)
                .font(GojoFont.body(16))
                .foregroundStyle(GojoColor.ink)
        }
    }

    @ViewBuilder
    private var plans: some View {
        if store.products.isEmpty {
            VStack(spacing: 10) {
                if store.isLoading {
                    ProgressView()
                } else {
                    Text("Prices aren't available right now.")
                        .font(GojoFont.body(15))
                        .foregroundStyle(GojoColor.inkSoft)
                    Button("Try again") { Task { await store.loadProducts() } }
                        .font(GojoFont.body(15))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 120)
        } else {
            VStack(spacing: 12) {
                if let yearly = store.yearly {
                    PlanCard(
                        title: "Yearly",
                        price: "\(yearly.displayPrice) / year",
                        detail: "Just \((yearly.price / 12).formatted(yearly.priceFormatStyle)) / month",
                        badge: trialAvailable ? "\(trialDays) days free" : "Best value",
                        isSelected: selectedID == yearly.id
                    ) { selectedID = yearly.id }
                }
                if let monthly = store.monthly {
                    PlanCard(
                        title: "Monthly",
                        price: "\(monthly.displayPrice) / month",
                        detail: "Flexible, cancel anytime",
                        badge: nil,
                        isSelected: selectedID == monthly.id
                    ) { selectedID = monthly.id }
                }
            }
        }
    }

    private var trialTimeline: some View {
        VStack(alignment: .leading, spacing: 0) {
            timelineRow(icon: "lock.open.fill", color: GojoColor.mint, title: "Today", detail: "Full access to Cat Club. No charge today.", isLast: false)
            timelineRow(icon: "bell.fill", color: GojoColor.butter, title: "Day \(max(1, trialDays - 2))", detail: "Jo reminds you that your trial is ending.", isLast: false)
            timelineRow(icon: "star.fill", color: GojoColor.orange, title: "Day \(trialDays)", detail: "Your subscription starts unless you cancel before.", isLast: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
    }

    private func timelineRow(icon: String, color: Color, title: String, detail: String, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(color))
                if !isLast {
                    Rectangle().fill(GojoColor.line).frame(width: 2, height: 28)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(GojoFont.title(16)).foregroundStyle(GojoColor.ink)
                Text(detail).font(GojoFont.caption(14)).foregroundStyle(GojoColor.inkSoft)
            }
            .padding(.top, 4)
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            PrimaryButton(
                title: store.isPurchasing ? "One sec…" : (showsTrial ? "Start my free week" : "Continue"),
                systemImage: store.isPurchasing ? nil : "arrow.right",
                isEnabled: selectedProduct != nil && !store.isPurchasing
            ) {
                guard let product = selectedProduct else { return }
                Task {
                    let wasTrial = showsTrial
                    if await store.purchase(product) {
                        if wasTrial { store.scheduleTrialEndingReminder(trialDays: trialDays) }
                        onPurchased()
                    }
                }
            }

            Text(legalText)
                .font(GojoFont.caption(12))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 16) {
                Link("Terms of Use", destination: termsURL)
                Text("·")
                Link("Privacy Policy", destination: privacyURL)
            }
            .font(GojoFont.caption(12))
            .foregroundStyle(GojoColor.inkSoft)
        }
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(GojoColor.cream)
    }

    private var legalText: String {
        guard let product = selectedProduct else { return "Subscriptions auto-renew. Cancel anytime in Settings." }
        let period = product.id == GojoStore.yearlyID ? "year" : "month"
        let start = showsTrial ? "\(trialDays) days free, then \(product.displayPrice)/\(period). " : "\(product.displayPrice)/\(period). "
        return start + "Auto-renews until cancelled. Cancel at least 24 hours before renewal in Settings → Apple ID → Subscriptions."
    }
}

private struct PlanCard: View {
    let title: String
    let price: String
    let detail: String
    let badge: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(isSelected ? GojoColor.orange : GojoColor.line)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(title).font(GojoFont.title(18)).foregroundStyle(GojoColor.ink)
                        if let badge {
                            Text(badge)
                                .font(GojoFont.caption(12).bold())
                                .foregroundStyle(GojoColor.ink)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(GojoColor.butter))
                        }
                    }
                    Text(detail).font(GojoFont.caption(14)).foregroundStyle(GojoColor.inkSoft)
                }
                Spacer()
                Text(price)
                    .font(GojoFont.body(15))
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.trailing)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isSelected ? GojoColor.orange.opacity(0.1) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(isSelected ? GojoColor.orange : GojoColor.line, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
