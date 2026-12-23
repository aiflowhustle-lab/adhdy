import StoreKit
import StoreKitTest
import XCTest
@testable import adhdy

/// Mei Plus (2026-12-21): the words on the paywall are true, it never nags, nothing free is locked,
/// and a purchase really opens it (Apple's test store, `MeiPlus.storekit`; nothing is charged).
@MainActor
final class MeiPlusTests: XCTestCase {
    /// A gift opened by hand on this simulator would double the stars here.
    override func setUp() async throws { await MeiPlus.shared.forgetTaste() }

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

    func testTheWelcomeShowsItOnceAndOnlyWhenItCanBeBought() {
        func due(_ selling: Bool = true, active: Bool = false, plans: Bool = true, shown: Bool = false) -> Bool {
            PlusOffer.isDueAfterWelcome(selling: selling, active: active, hasPlans: plans, shown: shown)
        }
        XCTAssertTrue(due())
        XCTAssertFalse(due(false), "the free version never shows it")
        XCTAssertFalse(due(active: true), "already bought")
        XCTAssertFalse(due(plans: false), "no prices, no page")
        XCTAssertFalse(due(shown: true), "once ever")
        XCTAssertFalse(self.due(7, daysAgo: 4), "and then a month of quiet")
    }

    func testMeisGiftComesOnceOnTheThirdDayAndEndsByItself() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        func at(_ d: Int, _ h: Int) -> Date { cal.date(from: DateComponents(year: 2027, month: 3, day: d, hour: h))! }     // the clocks change on the 14th
        func due(_ now: Date, ticked: Bool = true, selling: Bool = true, active: Bool = false, end: Date? = nil, hard: Bool = false) -> Bool {
            PlusTaste.isDue(start: at(12, 22), ticked: ticked, selling: selling, active: active, end: end, hardDay: hard, now: now, calendar: cal)
        }
        XCTAssertFalse(due(at(13, 23)))
        XCTAssertTrue(due(at(14, 8)))
        XCTAssertTrue(due(at(30, 8)), "later is fine too")
        XCTAssertFalse(due(at(14, 8), ticked: false))
        XCTAssertFalse(due(at(14, 8), selling: false), "nothing to give while everything is free")
        XCTAssertFalse(due(at(14, 8), active: true))
        XCTAssertFalse(due(at(14, 8), hard: true))
        let end = PlusTaste.end(from: at(13, 21), calendar: cal)
        XCTAssertEqual(end, at(16, 0), "tonight and two whole days, over the clock change")
        XCTAssertFalse(due(at(20, 8), end: end), "once ever")
        XCTAssertFalse(PlusTaste.isJustOver(end: end, active: false, now: at(15, 23)))
        XCTAssertTrue(PlusTaste.isJustOver(end: end, active: false, now: at(16, 9)))
        XCTAssertFalse(PlusTaste.isJustOver(end: end, active: true, now: at(16, 9)))
        XCTAssertFalse(PlusTaste.isJustOver(end: end, active: false, now: at(18, 9)), "one day, then quiet")
    }

    func testMeisGiftOpensTheExtrasAndClosesThem() {
        let plus = MeiPlus.shared
        plus.forgetTaste()
        defer { plus.forgetTaste() }
        let store = HabitStore(defaults: UserDefaults(suiteName: "goj.tests.\(UUID().uuidString)")!, live: false)
        XCTAssertFalse(store.owns(.moonRug))
        plus.startTaste()
        XCTAssertTrue(MeiPlus.unlocked)
        XCTAssertFalse(plus.active, "it is not a purchase")
        XCTAssertTrue(store.owns(.moonRug))
        XCTAssertEqual(MeiPlus.starTimes, 2)
        store.wear(.moonRug)
        plus.startTaste(now: Date().addingTimeInterval(-4 * 86_400))
        XCTAssertFalse(MeiPlus.unlocked)
        XCTAssertFalse(store.owns(.moonRug))
        XCTAssertTrue(store.isWearing(.moonRug), "what Mei wears stays on")
    }

    func testThePricesNeverLookBetterThanTheyAre() {
        XCTAssertEqual(PlusPlan.monthly(ofYear: Decimal(string: "39.99")!), Decimal(string: "3.34")!)
        XCTAssertEqual(PlusPlan.monthly(ofYear: 4500, digits: 0), 375)
        XCTAssertEqual(PlusPlan.saving(year: Decimal(string: "39.99")!, month: Decimal(string: "6.99")!), 52)
        XCTAssertNil(PlusPlan.saving(year: 60, month: 5), "no badge when a year saves nothing")
        var trial = PlusPlan.samples[1]
        XCTAssertEqual(trial.terms, "$39.99 a year after 7 days free, until you cancel.")
        XCTAssertEqual(PlusPlan.samples[0].terms, "$6.99 a month after 3 days free, until you cancel.")
        XCTAssertEqual(PlusPlan.samples[0].button, "Try for free")
        trial.trial = nil
        XCTAssertEqual(trial.terms, "$39.99 a year until you cancel.")
        XCTAssertEqual(trial.button, "Get Mei Plus")
        trial.trial = "14 days"
        XCTAssertEqual(trial.terms, "$39.99 a year after 14 days free, until you cancel.")
        XCTAssertEqual(trial.button, "Try for free")
        XCTAssertEqual(PlusPlan.samples[1].button, "Try for free")
    }

    func testTheTrialReminderLeavesTimeToCancel() throws {
        let cal = Calendar.current
        let day = cal.startOfDay(for: now)
        for hour in 0..<24 {
            let bought = try XCTUnwrap(cal.date(bySettingHour: hour, minute: 30, second: 0, of: day))
            let end = try XCTUnwrap(cal.date(byAdding: .day, value: 3, to: bought))
            let at = try XCTUnwrap(TrialReminder.date(end: end, now: bought))
            XCTAssertGreaterThan(at, bought)
            XCTAssertGreaterThanOrEqual(TrialReminder.cancelBy(end: end).timeIntervalSince(at), 2 * 3600)
            XCTAssertTrue([10, 18].contains(cal.component(.hour, from: at)), "never at night")
        }
        let words = TrialReminder.body(end: now.addingTimeInterval(7 * 86_400))
        XCTAssertTrue(words.contains("Turn it off in Settings before"), "the message still says how and by when to stop")
        XCTAssertFalse(words.lowercased().contains("cancel"))
        XCTAssertNil(TrialReminder.date(end: now.addingTimeInterval(180), now: now), "a test trial of three minutes has no reminder")
    }

    func testTheFreeAndPlusPageCountsRight() {
        XCTAssertEqual(MeiPlus.outfits.filter { OutfitSet.openings[$0] == nil }.count, 6 * 3, "6 extra outfit sets")
        XCTAssertEqual(MeiPlus.decor.filter { $0.opens == nil }.count, 6, "6 extra room pieces, and the monthly ones")
    }

    func testPlusHoldsWhatThePageSays() {
        XCTAssertEqual(MeiPlus.outfits.count, 18 + OutfitSet.openings.count, "six sets of three and the monthly ones")
        XCTAssertEqual(MeiPlus.decor.count, 6 + Decor.monthly.count)
        for spot in Decor.Spot.allCases {
            XCTAssertEqual(spot.pieces.filter { !MeiPlus.decor.contains($0) }.count, 2, "two free pieces in every spot")
        }
        for slot in OutfitID.Slot.allCases {
            XCTAssertGreaterThan(slot.outfits.filter { !MeiPlus.outfits.contains($0) }.count, 6)
        }
        XCTAssertFalse(MeiPlus.outfits.contains(.beanie), "Snow day stays with the stars")
    }

    func testFiveGoalsAreFreeAndNoneIsEverLost() {
        XCTAssertFalse(MeiPlus.goalsFull(4, selling: true, unlocked: false))
        XCTAssertTrue(MeiPlus.goalsFull(5, selling: true, unlocked: false))
        XCTAssertTrue(MeiPlus.goalsFull(9, selling: true, unlocked: false), "they keep the nine, only adding stops")
        XCTAssertFalse(MeiPlus.goalsFull(9, selling: true, unlocked: true))
        XCTAssertFalse(MeiPlus.goalsFull(9, selling: false, unlocked: false), "no limit before Plus can be bought")
    }

    func testEveryMonthlySetOpensOnTheFirstAndStays() throws {
        let cal = OutfitSet.calendar
        XCTAssertEqual(cal.identifier, .gregorian, "whatever the phone uses")
        func day(_ y: Int, _ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d, hour: 12))! }
        let monthly = OutfitSet.all.filter { $0.month != nil }, days = monthly.compactMap(\.opens)
        XCTAssertEqual(days.count, monthly.count)
        XCTAssertEqual(days, days.sorted(), "in order of time")
        XCTAssertEqual(Set(days).count, days.count, "one a month")
        for set in monthly {
            let opens = try XCTUnwrap(set.opens)
            XCTAssertEqual(cal.component(.day, from: opens), 1)
            XCTAssertEqual(set.pieces.map(\.slot), [.head, .neck, .floor])
            for piece in set.pieces {
                XCTAssertNotNil(UIImage(named: piece.layer), piece.layer)
                XCTAssertNotNil(UIImage(named: piece.icon), piece.icon)
                XCTAssertFalse(piece.isOpen(on: opens.addingTimeInterval(-1)))
                XCTAssertTrue(piece.isOpen(on: opens))
                XCTAssertTrue(piece.isOpen(on: opens.addingTimeInterval(400 * 86_400)), "it stays after its month")
            }
        }
        for m in 1...12 {        // a full year, for the closet and for the room
            let set = try XCTUnwrap(OutfitSet.ofMonth(day(2027, m, 15))), piece = try XCTUnwrap(Decor.ofMonth(day(2027, m, 15)))
            XCTAssertEqual(set.opens, piece.opens)
            XCTAssertFalse(piece.isOpen(on: day(2027, m, 1).addingTimeInterval(-86_400)))
            XCTAssertTrue(piece.isOpen(on: day(2028, 1, 1)))
            XCTAssertNotNil(UIImage(named: piece.rawValue), piece.rawValue)
            XCTAssertTrue(piece.rawValue.hasPrefix("Decor" + piece.spot.rawValue.capitalized), "in its own spot")
        }
        XCTAssertNil(Decor.ofMonth(day(2026, 12, 22)))
        XCTAssertNil(OutfitSet.next(after: day(2027, 12, 1)), "new pictures are needed before December 2027")
        XCTAssertNil(OutfitSet.ofMonth(day(2026, 12, 22)))
        XCTAssertEqual(OutfitSet.next(after: day(2026, 12, 22))?.id, "cocoa")
        XCTAssertEqual(OutfitSet.ofMonth(day(2027, 2, 28))?.id, "letter")
        XCTAssertEqual(OutfitSet.next(after: day(2027, 2, 1))?.id, "garden")
        XCTAssertTrue(OutfitID.beanie.isOpen(on: .distantPast))
    }

    func testTheDailyDealIsOneFairPieceADay() throws {
        let store = HabitStore(defaults: UserDefaults(suiteName: "goj.tests.\(UUID().uuidString)")!, live: false)
        XCTAssertNil(store.outfitDeal(plus: false), "only with Mei Plus")
        XCTAssertNil(store.decorDeal(plus: false))
        var outfits: Set<OutfitID> = [], decor: Set<Decor> = []
        for n in 0..<30 {
            let day = now.addingTimeInterval(Double(n) * 86_400)
            let piece = try XCTUnwrap(store.outfitDeal(on: day, plus: true)), room = try XCTUnwrap(store.decorDeal(on: day, plus: true))
            XCTAssertEqual(piece, store.outfitDeal(on: day, plus: true), "the same all day")
            XCTAssertFalse(MeiPlus.outfits.contains(piece), "those come with Mei Plus already")
            XCTAssertFalse(MeiPlus.decor.contains(room))
            outfits.insert(piece); decor.insert(room)
        }
        XCTAssertGreaterThan(outfits.count, 10, "something else on most days")
        XCTAssertGreaterThan(decor.count, 3)
        XCTAssertEqual(ShopDeal.half(25), 13)
    }

    func testBuyingOpensItAndARefundClosesIt() async throws {
        let session = try SKTestSession(configurationFileNamed: "MeiPlus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer { session.clearTransactions() }
        MeiPlus.shared.forgetTaste()
        let plus = MeiPlus()
        await plus.load()
        try XCTSkipIf(plus.plans.isEmpty, "the test store did not answer")
        XCTAssertEqual(plus.plans.map(\.price), ["$6.99", "$39.99"])
        XCTAssertEqual(plus.plans.last?.save, 52)
        XCTAssertEqual(plus.plans.last?.perMonth, "$3.34")
        XCTAssertEqual(plus.plans.map(\.trial), ["3 days", "7 days"])
        XCTAssertEqual(plus.plans.map(\.trialDays), [3, 7])
        XCTAssertTrue(plus.onSale)
        await plus.refresh()
        XCTAssertFalse(plus.active)
        XCTAssertTrue(MeiPlus.locks(OutfitID.moonRug))
        XCTAssertFalse(MeiPlus.locks(OutfitID.rug))

        let name = "goj.tests.\(UUID().uuidString)"
        let store = HabitStore(defaults: UserDefaults(suiteName: name)!, live: false)
        XCTAssertFalse(store.owns(.moonRug))
        XCTAssertEqual(MeiPlus.starTimes, 1)
        let goals = HabitStore(defaults: UserDefaults(suiteName: name + ".goals")!, live: false)     // its tick must not touch the stars below
        for h in goals.habits { goals.delete(h) }
        for n in 1...4 { goals.add(Habit(title: "Goal \(n)")) }
        let once = Habit(title: "Post the letter", repeatRule: .once)
        goals.add(once)
        XCTAssertTrue(goals.goalsFull)
        goals.toggle(once)
        XCTAssertFalse(goals.goalsFull, "a one-time goal that is done gives its place back")
        goals.add(Habit(title: "Goal 5"))
        XCTAssertTrue(goals.goalsFull)
        XCTAssertTrue(MeiPlus.showsLongFocus && MeiPlus.locksFocus(45) && !MeiPlus.locksFocus(25))
        let outcome = await plus.buy(try XCTUnwrap(plus.plans.last))
        XCTAssertEqual(outcome, .bought)
        XCTAssertTrue(plus.active)
        XCTAssertTrue(plus.inTrial)
        XCTAssertFalse(goals.goalsFull)
        for n in 6...8 { goals.add(Habit(title: "Goal \(n)")) }
        let left = try XCTUnwrap(plus.until).timeIntervalSinceNow
        XCTAssertLessThan(left, 8 * 86_400, "the free days, not a whole year")
        XCTAssertEqual(plus.plans.map(\.trial), [nil, nil], "one trial per person, whichever plan")
        XCTAssertTrue(store.owns(.moonRug))
        XCTAssertTrue(store.owns(Decor.wallMoon))
        store.wear(.moonRug)
        XCTAssertTrue(store.isWearing(.moonRug))

        XCTAssertFalse(MeiPlus.locksFocus(60))
        store.addPaws(25)
        XCTAssertEqual(store.giftStars, 2 * (Trip.stars(0) + Trip.dots), "double stars")
        store.addPaws(400)
        let deal = try XCTUnwrap(store.outfitDeal()), had = store.stars
        XCTAssertTrue(store.buy(deal))
        XCTAssertEqual(had - store.stars, ShopDeal.half(deal.price), "half price")
        XCTAssertNil(store.outfitDeal(), "one a day")
        XCTAssertNotNil(store.decorDeal(), "the room has its own")

        let bought = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: UInt(bought.identifier))
        for n in 1...40 where plus.active {          // the test store takes a moment to pass a refund on
            try await Task.sleep(for: .seconds(0.25))
            await plus.refresh()
            if !plus.active { print("REFUND seen after", Double(n) * 0.25) }
        }
        XCTAssertFalse(plus.active)
        XCTAssertTrue(goals.goalsFull)
        XCTAssertEqual(goals.habits.count, 9, "every goal stays when Mei Plus ends")
        XCTAssertFalse(store.owns(.moonRug))
        XCTAssertTrue(store.isWearing(.moonRug), "what is on stays on")
        store.wear(.moonRug)
        XCTAssertFalse(store.isWearing(.moonRug), "until it is taken off")
    }
}
