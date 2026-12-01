import Foundation
import Observation
import StoreKit
import UserNotifications

/// Minimal StoreKit 2 wrapper for Cat Club.
/// Create matching auto-renewable subscriptions in App Store Connect
/// (and in a local .storekit file for testing). See README.
@MainActor
@Observable
final class GojoStore {
    static let yearlyID = "com.adhdy.premium.yearly"
    static let monthlyID = "com.adhdy.premium.monthly"

    private(set) var products: [Product] = []
    private(set) var hasPremium = false
    private(set) var isLoading = false
    private(set) var isPurchasing = false
    var errorMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        // Listen for renewals, refunds, Ask to Buy approvals, purchases on other devices, etc.
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }

    var yearly: Product? { products.first { $0.id == Self.yearlyID } }
    var monthly: Product? { products.first { $0.id == Self.monthlyID } }

    func loadProducts() async {
        guard products.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            products = try await Product.products(for: [Self.yearlyID, Self.monthlyID])
        } catch {
            errorMessage = "Couldn't load prices. Check your connection and try again."
        }
    }

    /// True if the product has a free-trial intro offer AND this Apple ID is still eligible.
    func isTrialAvailable(for product: Product) async -> Bool {
        guard let subscription = product.subscription,
              subscription.introductoryOffer?.paymentMode == .freeTrial else { return false }
        return await subscription.isEligibleForIntroOffer
    }

    func trialDays(for product: Product) -> Int? {
        guard let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        let period = offer.period
        switch period.unit {
        case .day: return period.value
        case .week: return period.value * 7
        case .month: return period.value * 30
        case .year: return period.value * 365
        @unknown default: return nil
        }
    }

    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    errorMessage = "We couldn't verify that purchase. Please try again."
                    return false
                }
                await transaction.finish()
                await refreshEntitlements()
                return true
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = "Restore didn't work. Please try again."
            return
        }
        await refreshEntitlements()
        if !hasPremium { errorMessage = "No active adhdy subscription was found for this Apple ID." }
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.revocationDate == nil {
                active = true
            }
        }
        hasPremium = active
    }

    /// Honest-by-design: remind people 2 days before the trial converts.
    func scheduleTrialEndingReminder(trialDays: Int) {
        let remindAfterDays = max(1, trialDays - 2)
        let content = UNMutableNotificationContent()
        content.title = "Heads up from Jo 🧡"
        content.body = "Your adhdy free trial ends in 2 days. You can manage it anytime in Settings → Apple ID → Subscriptions."
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(remindAfterDays * 24 * 60 * 60),
            repeats: false
        )
        let request = UNNotificationRequest(identifier: "adhdy.trialReminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
