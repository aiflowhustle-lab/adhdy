import Combine
import StoreKit
import SwiftUI
import UserNotifications

/// Mei Plus (owner, 2026-12-21: "add the paywall"): an optional subscription for extras only.
/// Five goals, steps, reminders, the streak, moods, Sit with Mei and the backup are free and must stay so.
///
/// Nothing is locked until Mei Plus can really be bought: `onSale` turns true the first time the App
/// Store returns both products. Until then (no products in App Store Connect) the app is exactly
/// the free app, with every piece bought with stars.
@MainActor
final class MeiPlus: ObservableObject {
    static let shared = MeiPlus()

    nonisolated static let yearlyID = "mei.plus.yearly"
    nonisolated static let monthlyID = "mei.plus.monthly"
    nonisolated static let ids: Set<String> = [yearlyID, monthlyID]

    // MARK: What it holds

    /// Six whole outfit sets and the monthly ones; Snow day stays with the stars.
    nonisolated static let outfits: Set<OutfitID> = Set(OutfitSet.all.filter { $0.id != "snow" }.flatMap(\.pieces))
    /// Two pieces for each of the room's three spots, and a new one every month.
    nonisolated static let decor: Set<Decor> = Set<Decor>([.wallMoon, .wallFish, .leftClock, .leftLights, .floorCatTree, .floorBeanbag]).union(Decor.monthly)

    /// Read by `HabitStore`, which is not tied to the main actor. Only written here, on the main thread.
    nonisolated(unsafe) private(set) static var paid = false
    /// Mei's gift of two free days (`PlusTaste`), if it was opened: it ends by itself at this time.
    nonisolated(unsafe) private(set) static var tasteEnd = PlusTaste.end
    nonisolated static var tasting: Bool { !paid && (tasteEnd.map { $0 > Date() } ?? false) }
    /// The extras are open: paid for, or in the gift's days.
    nonisolated static var unlocked: Bool { paid || tasting }
    nonisolated(unsafe) private(set) static var selling = UserDefaults.standard.bool(forKey: "goj.plus.onSale")

    /// Every star earned counts twice with Mei Plus: a trip's gift, the finds on the road, a whole set worn.
    nonisolated static var starTimes: Int { unlocked ? 2 : 1 }
    /// Sit with Mei: 5, 10 and 25 minutes are free. The long ones are never shown before Mei Plus is on
    /// sale, so nobody loses something they had.
    nonisolated static let longFocus = [45, 60]
    /// Free for everyone, always.
    nonisolated static let freeFocus = [2, 5, 10, 25]
    nonisolated static var showsLongFocus: Bool { selling || unlocked }
    nonisolated static func locksFocus(_ minutes: Int) -> Bool { !unlocked && longFocus.contains(minutes) }

    /// Free holds five goals, Mei Plus as many as you like (owner, 2026-12-22). Only adding is limited:
    /// goals someone already has always stay and work, also when Mei Plus ends.
    nonisolated static let freeGoals = 5
    nonisolated static func goalsFull(_ count: Int, selling: Bool = selling, unlocked: Bool = unlocked) -> Bool {
        selling && !unlocked && count >= freeGoals
    }

    /// Part of Mei Plus and not open to this person right now.
    nonisolated static func locks(_ piece: OutfitID) -> Bool { selling && !unlocked && outfits.contains(piece) }
    nonisolated static func locks(_ piece: Decor) -> Bool { selling && !unlocked && decor.contains(piece) }
    nonisolated static var locksIsland: Bool {
        selling && !unlocked && !UserDefaults.standard.bool(forKey: islandKeptKey)
    }
    nonisolated private static let islandKeptKey = "goj.plus.islandKept"

    // MARK: State

    @Published private(set) var active = false { didSet { Self.paid = active } }
    @Published private(set) var onSale = MeiPlus.selling { didSet { Self.selling = onSale } }
    @Published private(set) var plans: [PlusPlan] = []
    @Published private(set) var loading = false
    /// When the paid time ends, and whether it renews then.
    @Published private(set) var until: Date?
    @Published private(set) var renews = true
    /// Still in the free days of a trial: nothing has been charged yet.
    @Published private(set) var inTrial = false

    /// Mei's gift was opened: two days from now on, once ever.
    @discardableResult
    func startTaste(now: Date = Date()) -> Date {
        let end = PlusTaste.end(from: now)
        UserDefaults.standard.set(end.timeIntervalSinceReferenceDate, forKey: PlusTaste.endKey)
        objectWillChange.send()
        Self.tasteEnd = end
        watchTaste()
        return end
    }

    /// Redraws the locks at the moment the gift ends, if the app is open then.
    private func watchTaste() {
        guard Self.tasting, let end = Self.tasteEnd else { return }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(end.timeIntervalSinceNow + 1))
            self?.objectWillChange.send()
        }
    }

    /// Testing only: as if the gift had never come.
    func forgetTaste() {
        UserDefaults.standard.removeObject(forKey: PlusTaste.endKey)
        objectWillChange.send()
        Self.tasteEnd = nil
    }

    enum Outcome: Equatable { case bought, cancelled, waiting, failed }

    private var updates: Task<Void, Never>?
    private var returns: Task<Void, Never>?
    private var asked = Date.distantPast

    /// Called once at launch: listens for renewals, refunds, Ask to Buy and other devices.
    func start() {
        guard updates == nil else { return }
        watchTaste()
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let t) = update { await t.finish() }
                await self?.refresh()
            }
        }
        // Back in the app: a cancelled or renewed plan, and prices that did not come the first time (2026-12-26).
        returns = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: UIApplication.willEnterForegroundNotification).map({ _ in () }) {
                await self?.refresh()
                await self?.load(again: true)
            }
        }
        Task {
            await refresh()
            try? await Task.sleep(for: .seconds(1.6))      // after the opening, like the other outside work
            await load()
        }
    }

    /// Asks the App Store for the two plans. Safe to call again: it does nothing once they are here.
    /// `again`: also when they are here but older than six hours, since a price can change.
    func load(again: Bool = false) async {
        if demo { useDemo(); return }
        guard !loading, plans.isEmpty || (again && Self.stale(asked)) else { return }
        loading = true
        defer { loading = false }
        guard let products = try? await Product.products(for: Self.ids),
              let year = products.first(where: { $0.id == Self.yearlyID }),
              let month = products.first(where: { $0.id == Self.monthlyID }) else { return }
        asked = Date()
        plans = [await PlusPlan(month, yearly: false, against: nil),
                 await PlusPlan(year, yearly: true, against: month)]
        goOnSale()
    }

    nonisolated static func stale(_ asked: Date, now: Date = Date()) -> Bool { now.timeIntervalSince(asked) > 6 * 3600 }

    /// From now on the extras belong to Mei Plus. Whoever already lives on the island keeps it, and
    /// every piece bought with stars stays theirs (`HabitStore.owns`).
    private func goOnSale() {
        guard !onSale else { return }
        let d = UserDefaults.standard
        if !demo {
            d.set(true, forKey: "goj.plus.onSale")
            if d.string(forKey: HomePlace.key) == HomePlace.island.rawValue { d.set(true, forKey: Self.islandKeptKey) }
        }
        onSale = true
    }

    /// Looks up what this Apple account has paid for. Works without a connection.
    func refresh() async {
        if demo { useDemo(); return }
        var found: StoreKit.Transaction?
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = result, Self.ids.contains(t.productID), t.revocationDate == nil { found = t }
        }
        until = found?.expirationDate
        inTrial = found.map(Self.isTrial) ?? false
        // Apple gives one trial per person: once it is used, the page must stop offering it.
        TrialReminder.set(end: inTrial ? until : nil)
        if found != nil { for i in plans.indices { plans[i].trial = nil } }
        if active != (found != nil) { active = found != nil }
        guard let group = found?.subscriptionGroupID,
              let statuses = try? await Product.SubscriptionInfo.status(for: group) else { return }
        for status in statuses {
            if case .verified(let info) = status.renewalInfo, status.state != .expired, status.state != .revoked {
                renews = info.willAutoRenew
                if !renews { TrialReminder.set(end: nil) }       // already cancelled: nothing to remind of
            }
        }
    }

    nonisolated private static func isTrial(_ t: StoreKit.Transaction) -> Bool {
        if #available(iOS 17.2, *) { return t.offer?.type == .introductory && t.offer?.paymentMode == .freeTrial }
        return t.offerType == .introductory          // the only introductory offer there is, is the free trial
    }

    func buy(_ plan: PlusPlan) async -> Outcome {
        guard let product = plan.product else {
            guard demo else { return .failed }
            UserDefaults.standard.set(true, forKey: Self.demoOwnedKey)
            demoTrial = plan.trial == nil ? nil : plan.trialDays
            useDemo()
            return .bought
        }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await t.finish()
                await refresh()
                return active ? .bought : .failed
            case .success(.unverified): return .failed
            case .pending: return .waiting
            case .userCancelled: return .cancelled
            @unknown default: return .failed
            }
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            return .failed
        }
    }

    /// Only from the Restore button: it may ask for the Apple account's password.
    func restore() async -> Outcome {
        if demo { return active ? .bought : .failed }
        do { try await AppStore.sync() } catch StoreKitError.userCancelled { return .cancelled } catch { return .failed }
        await refresh()
        return active ? .bought : .failed
    }

    // MARK: Trying it before the App Store has it

    /// Testing builds only: a switch in "Test animations" that acts as if Mei Plus were on sale, with
    /// sample prices and a purchase that charges nothing.
    nonisolated static let demoKey = "goj.plus.demo"
    nonisolated static let demoOwnedKey = "goj.plus.demoOwned"
    var demo: Bool { BuildInfo.isTesting && UserDefaults.standard.bool(forKey: Self.demoKey) }

    private var demoTrial: Int?

    func setDemo(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Self.demoKey)
        UserDefaults.standard.set(false, forKey: Self.demoOwnedKey)
        forgetTaste()
        plans = []
        active = false
        inTrial = false
        until = nil
        onSale = UserDefaults.standard.bool(forKey: "goj.plus.onSale")
        Task { await refresh(); await load() }
    }

    private func useDemo() {
        if plans.isEmpty { plans = PlusPlan.samples }
        #if DEBUG
        // `-debug.plusSample notrial|yeartrial|noprices`: the paywall as it is then.
        switch UserDefaults.standard.string(forKey: "debug.plusSample") {
        case "notrial": for i in plans.indices { plans[i].trial = nil }
        case "yeartrial": for i in plans.indices where !plans[i].yearly { plans[i].trial = nil }
        case "noprices": plans = []
        default: break
        }
        #endif
        goOnSale()
        let owned = UserDefaults.standard.bool(forKey: Self.demoOwnedKey)
        if active != owned { active = owned }
        inTrial = owned && demoTrial != nil
        until = owned ? Calendar.current.date(byAdding: inTrial ? .day : .year, value: inTrial ? demoTrial ?? 7 : 1, to: Date()) : nil
    }
}

// MARK: - A plan

/// One plan as the paywall shows it. Every price comes from the App Store, in the person's own
/// currency; nothing is written in the app except the samples.
struct PlusPlan: Identifiable, Equatable {
    let id: String
    let yearly: Bool
    let price: String
    /// The year's price for one month, rounded up so it never looks cheaper than it is.
    var perMonth: String?
    var save: Int?
    /// "7 days" on the yearly plan, "3 days" on the monthly one (owner, 2026-12-22), when App Store Connect has a free trial and this person can still use it.
    var trial: String?
    /// The same length in days, for the timeline and its dates.
    var trialDays = 7
    var product: Product?

    static let samples = [
        PlusPlan(id: MeiPlus.monthlyID, yearly: false, price: "$6.99", trial: "3 days", trialDays: 3),
        PlusPlan(id: MeiPlus.yearlyID, yearly: true, price: "$39.99", perMonth: "$3.34", save: 52, trial: "7 days", trialDays: 7),
    ]

    /// What is charged, when, and that it goes on: the one line over the button.
    var terms: String {
        // The price comes first: App Review turns pages down where the trial stands out more than what is billed.
        let billed = "\(price) a \(yearly ? "year" : "month")"
        return billed + (trial.map { " after \($0) free," } ?? "") + " until you cancel."
    }
    /// Only the last page starts the trial, so only its button says "free" (owner, 2026-12-22). How long
    /// it lasts and the price after it stand right over the button (`terms`), as Apple asks.
    var button: String { trial == nil ? "Get Mei Plus" : "Try for free" }

    static func monthly(ofYear price: Decimal, digits: Int = 2) -> Decimal {
        var twelfth = price / 12, up = Decimal()
        NSDecimalRound(&up, &twelfth, digits, .up)
        return up
    }

    /// How much less a year costs than twelve months, to the nearest percent. Nil when it saves nothing.
    static func saving(year: Decimal, month: Decimal) -> Int? {
        guard month > 0 else { return nil }
        let part = 1 - NSDecimalNumber(decimal: year / (month * 12)).doubleValue
        let percent = Int((part * 100).rounded())
        return percent > 0 ? percent : nil
    }
}

extension PlusPlan {
    init(_ product: Product, yearly: Bool, against month: Product?) async {
        self.init(id: product.id, yearly: yearly, price: product.displayPrice, product: product)
        if yearly {
            // Yen and the like have no cents: 2 digits only where the price itself is written with them.
            let digits = product.priceFormatStyle.locale.currencyDigits(product.priceFormatStyle.currencyCode)
            perMonth = Self.monthly(ofYear: product.price, digits: digits).formatted(product.priceFormatStyle)
        }
        if let month { save = Self.saving(year: product.price, month: month.price) }
        if let sub = product.subscription, let offer = sub.introductoryOffer, offer.paymentMode == .freeTrial,
           await sub.isEligibleForIntroOffer {
            trial = Self.words(offer.period)
            trialDays = Self.days(offer.period)
        }
    }

    static func days(_ period: Product.SubscriptionPeriod) -> Int {
        switch period.unit {
        case .week: return period.value * 7
        case .month: return period.value * 30
        case .year: return period.value * 365
        default: return period.value
        }
    }

    static func words(_ period: Product.SubscriptionPeriod) -> String {
        let n = period.value
        switch period.unit {
        case .day: return n == 1 ? "1 day" : "\(n) days"
        case .week: return "\(n * 7) days"
        case .month: return n == 1 ? "1 month" : "\(n) months"
        case .year: return n == 1 ? "1 year" : "\(n) years"
        @unknown default: return "\(n) days"
        }
    }
}

private extension Locale {
    func currencyDigits(_ code: String) -> Int {
        let f = NumberFormatter()
        f.locale = self
        f.numberStyle = .currency
        f.currencyCode = code
        return f.maximumFractionDigits
    }
}

// MARK: - Mei's reminder before a trial ends

/// One message before the free days end, early enough to cancel and pay nothing (Apple wants a
/// cancellation a day ahead). Promised on the paywall, set the moment the trial starts, taken back
/// when the trial is over or was cancelled.
enum TrialReminder {
    private static let id = "goj.trial.end"
    /// Setting and taking back wait for the system, so never on the main thread (see Sit with Mei).
    private static let queue = DispatchQueue(label: "goj.trial")

    static func cancelBy(end: Date) -> Date { end.addingTimeInterval(-24 * 3600) }

    /// The last 10 in the morning or 6 in the evening that leaves two hours or more to cancel.
    static func date(end: Date, now: Date = Date(), calendar cal: Calendar = .current) -> Date? {
        let latest = cancelBy(end: end).addingTimeInterval(-2 * 3600)
        let day = cal.startOfDay(for: latest)
        for back in 0...1 {
            guard let d = cal.date(byAdding: .day, value: -back, to: day) else { continue }
            for hour in [18, 10] {
                if let at = cal.date(bySettingHour: hour, minute: 0, second: 0, of: d), at <= latest { return at > now ? at : nil }
            }
        }
        return nil
    }

    static func body(end: Date) -> String {
        let style = Date.FormatStyle.dateTime.weekday(.wide)
        // Mei's voice, not a bill (owner, 2026-12-22), but the day and the hour stay: that is the promise.
        return "I hope you like Plus! Your free days end on \(end.formatted(style)). To keep it, do nothing. "
            + "Not for you? Turn it off in Settings before \(cancelBy(end: end).formatted(style.hour().minute()))."
    }

    static func possible() async -> Bool {
        #if DEBUG
        // YES or NO: the page as with notifications on or off
        if UserDefaults.standard.object(forKey: "debug.canRemind") != nil { return UserDefaults.standard.bool(forKey: "debug.canRemind") }
        #endif
        return await UNUserNotificationCenter.current().notificationSettings().authorizationStatus != .denied
    }

    static func set(end: Date?) {
        queue.async {
            let center = UNUserNotificationCenter.current()
            guard let end, let at = date(end: end) else {
                center.removePendingNotificationRequests(withIdentifiers: [id])
                return
            }
            let content = UNMutableNotificationContent()
            content.title = "Mei"
            content.body = body(end: end)
            content.sound = .default
            if let face = MeiFace.attachment() { content.attachments = [face] }
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at)
            center.add(UNNotificationRequest(identifier: id, content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }
}

// MARK: - When it shows by itself

/// The paywall comes by itself at most twice in the app's life, only after a streak celebration (a
/// good moment), never in the welcome, at launch, or on a hard day. Every other time the person
/// opened it: a Plus piece in the shops, the island, or the row in Settings.
enum PlusOffer {
    static let countKey = "goj.plus.offers"
    static let seenKey = "goj.plus.seen"

    /// `hardDay`: a low energy day, a break, or Stressed or Sad picked today.
    static func isDue(streak: Int, offers: Int, lastSeen: Date?, hardDay: Bool, now: Date = Date()) -> Bool {
        guard !hardDay, streak >= 3 else { return false }
        if let lastSeen, now.timeIntervalSince(lastSeen) < 30 * 86_400 { return false }
        switch offers {
        case 0: return true
        case 1: return streak >= 30
        default: return false
        }
    }

    /// Once ever, right after the welcome's last screen (owner: "yes", 2026-12-22). It counts as seen, so
    /// the streak offers stay quiet for the next 30 days.
    static let welcomeKey = "goj.plus.welcomeShown"
    static func isDueAfterWelcome(selling: Bool, active: Bool, hasPlans: Bool, shown: Bool) -> Bool {
        selling && !active && hasPlans && !shown
    }
    @MainActor static func takeWelcomeOffer() -> Bool {
        let d = UserDefaults.standard, plus = MeiPlus.shared
        guard isDueAfterWelcome(selling: plus.onSale, active: plus.active, hasPlans: !plus.plans.isEmpty,
                                shown: d.bool(forKey: welcomeKey)) else { return false }
        d.set(true, forKey: welcomeKey)
        return true
    }

    static func noteSeen(now: Date = Date()) {
        UserDefaults.standard.set(now.timeIntervalSinceReferenceDate, forKey: seenKey)
    }

    @MainActor static func isDue(streak: Int, store: HabitStore) -> Bool {
        let d = UserDefaults.standard
        let plus = MeiPlus.shared
        guard plus.onSale, !plus.active, !plus.plans.isEmpty else { return false }
        guard !MeiPlus.tasting else { return false }
        let seen = d.object(forKey: seenKey) as? Double
        return isDue(streak: streak, offers: d.integer(forKey: countKey),
                     lastSeen: seen.map(Date.init(timeIntervalSinceReferenceDate:)), hardDay: isHardDay(store))
    }

    @MainActor static func isHardDay(_ store: HabitStore) -> Bool {
        let low = store.lowDay.map { Calendar.current.isDateInToday($0.day) } ?? false
        return low || store.breakUntil != nil || store.moodToday == .stressed || store.moodToday == .sad
    }

    static func countOffer() {
        let d = UserDefaults.standard
        d.set(d.integer(forKey: countKey) + 1, forKey: countKey)
    }
}
