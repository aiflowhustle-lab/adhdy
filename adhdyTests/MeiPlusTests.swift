import StoreKit
import StoreKitTest
import XCTest
@testable import adhdy

/// Mei Plus (2026-12-21): the words on the paywall are true, it never nags, nothing free is locked,
/// and a purchase really opens it (Apple's test store, `MeiPlus.storekit`; nothing is charged).
@MainActor
final class MeiPlusTests: XCTestCase {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private func due(_ streak: Int, offers: Int = 0, daysAgo: Double? = nil, hard: Bool = false) -> Bool {
        PlusOffer.isDue(streak: streak, offers: offers, lastSeen: daysAgo.map { now.addingTimeInterval(-$0 * 86_400) },
                        hardDay: hard, now: now)
    }

    func testItOffersItselfAtMostTwiceAndNeverOnAHardDay() {
        XCTAssertTrue(due(3))
        XCTAssertFalse(due(1), "not before the first streak celebration")
        XCTAssertFalse(due(3, hard: true))
        XCTAssertFalse(due(14, daysAgo: 5), "they looked at it by themselves a few days ago")
        XCTAssertFalse(due(14, offers: 1, daysAgo: 40), "the second time waits for a long streak")
        XCTAssertTrue(due(50, offers: 1, daysAgo: 40))
        XCTAssertFalse(due(100, offers: 2, daysAgo: 400), "never a third time")
    }

    func testThePricesNeverLookBetterThanTheyAre() {
        XCTAssertEqual(PlusPlan.monthly(ofYear: Decimal(string: "29.99")!), Decimal(string: "2.50")!)
        XCTAssertEqual(PlusPlan.monthly(ofYear: 4500, digits: 0), 375)
        XCTAssertEqual(PlusPlan.saving(year: Decimal(string: "29.99")!, month: Decimal(string: "4.99")!), 50)
        XCTAssertNil(PlusPlan.saving(year: 60, month: 5), "no badge when a year saves nothing")
        var trial = PlusPlan.samples[1]
        XCTAssertEqual(trial.terms, "$29.99 a year.")
        trial.trial = "14 days"
        XCTAssertEqual(trial.terms, "14 days free, then $29.99 a year.")
        XCTAssertEqual(trial.button, "Start 14 days free")
    }

    func testPlusHoldsWhatThePageSays() {
        XCTAssertEqual(MeiPlus.outfits.count, 18, "six sets of three")
        XCTAssertEqual(MeiPlus.decor.count, 6)
        for spot in Decor.Spot.allCases {
            XCTAssertEqual(spot.pieces.filter { !MeiPlus.decor.contains($0) }.count, 2, "two free pieces in every spot")
        }
        for slot in OutfitID.Slot.allCases {
            XCTAssertGreaterThan(slot.outfits.filter { !MeiPlus.outfits.contains($0) }.count, 6)
        }
        XCTAssertFalse(MeiPlus.outfits.contains(.beanie), "Snow day stays with the stars")
    }

    func testBuyingOpensItAndARefundClosesIt() async throws {
        let session = try SKTestSession(configurationFileNamed: "MeiPlus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer { session.clearTransactions() }
        let plus = MeiPlus()
        await plus.load()
        try XCTSkipIf(plus.plans.isEmpty, "the test store did not answer")
        XCTAssertEqual(plus.plans.map(\.price), ["$4.99", "$29.99"])
        XCTAssertEqual(plus.plans.last?.save, 50)
        XCTAssertEqual(plus.plans.last?.perMonth, "$2.50")
        XCTAssertTrue(plus.onSale)
        await plus.refresh()
        XCTAssertFalse(plus.active)
        XCTAssertTrue(MeiPlus.locks(OutfitID.moonRug))
        XCTAssertFalse(MeiPlus.locks(OutfitID.rug))

        let name = "goj.tests.\(UUID().uuidString)"
        let store = HabitStore(defaults: UserDefaults(suiteName: name)!, live: false)
        XCTAssertFalse(store.owns(.moonRug))
        let outcome = await plus.buy(try XCTUnwrap(plus.plans.last))
        XCTAssertEqual(outcome, .bought)
        XCTAssertTrue(plus.active)
        XCTAssertNotNil(plus.until)
        XCTAssertTrue(store.owns(.moonRug))
        XCTAssertTrue(store.owns(Decor.wallMoon))
        store.wear(.moonRug)
        XCTAssertTrue(store.isWearing(.moonRug))

        let bought = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: UInt(bought.identifier))
        for n in 1...40 where plus.active {          // the test store takes a moment to pass a refund on
            try await Task.sleep(for: .seconds(0.25))
            await plus.refresh()
            if !plus.active { print("REFUND seen after", Double(n) * 0.25) }
        }
        XCTAssertFalse(plus.active)
        XCTAssertFalse(store.owns(.moonRug))
        XCTAssertTrue(store.isWearing(.moonRug), "what is on stays on")
        store.wear(.moonRug)
        XCTAssertFalse(store.isWearing(.moonRug), "until it is taken off")
    }
}
