import Foundation

/// Outfit sets (owner, 2026-12-15: "outfit sets, but like a top tier artist, not random pieces").
/// Each set is one idea told three times: a head piece, a neck piece and a floor piece that share
/// a palette, a material and one motif (pack 26's art direction, `design/art-brief/pack26/`).
/// Wearing a whole set you own for the first time gives `bonus` stars once.
struct OutfitSet: Identifiable, Equatable {
    let id: String
    let name: String
    let line: String               // what Mei says when the set goes on
    let pieces: [OutfitID]         // head, neck, floor
    /// A monthly set (owner, 2026-12-22): it opens on the first of this month and stays from then on.
    var month: DateComponents? = nil
    var bonus: Int { 20 }

    static let all: [OutfitSet] = [
        // Made from pieces already in the closet (pack 10): they were drawn as one winter family.
        OutfitSet(id: "snow", name: "Snow day", line: "Warm all over. Cocoa later?",
                  pieces: [.beanie, .winterScarf, .cloudCushion]),
        OutfitSet(id: "strawberry", name: "Strawberry picnic", line: "Sweet. Sun, berries, no rush.",
                  pieces: [.strawberryBonnet, .ginghamKerchief, .strawberryPicnic]),
        OutfitSet(id: "moon", name: "Moonlight", line: "Night mode. Soft and slow.",
                  pieces: [.moonNightcap, .moonPendant, .moonRug]),
        OutfitSet(id: "matcha", name: "Matcha café", line: "One sip, one task.",
                  pieces: [.matchaBeret, .latteBib, .cafeMat]),
        OutfitSet(id: "sakura", name: "Blossom", line: "Spring brain. Fresh start.",
                  pieces: [.sakuraClip, .sakuraRibbon, .petalMat]),
        OutfitSet(id: "lemon", name: "Lemonade", line: "Bright and zesty. Let's go.",
                  pieces: [.lemonVisor, .lemonCharm, .lemonTowel]),
        OutfitSet(id: "maple", name: "Maple", line: "Cozy season. Crunchy leaves.",
                  pieces: [.mapleHat, .plaidScarf, .leafPile]),
        // Pack 30, one a month. Add new ones at the end, in order of time, with their month.
        OutfitSet(id: "cocoa", name: "Cocoa", line: "Warm paws. Slow start. Perfect.",
                  pieces: [.cocoaHat, .cocoaMitts, .cocoaBlanket], month: DateComponents(year: 2027, month: 1)),
        OutfitSet(id: "letter", name: "Love letter", line: "A little note: I like you.",
                  pieces: [.letterHat, .letterBow, .letterRug], month: DateComponents(year: 2027, month: 2)),
        OutfitSet(id: "garden", name: "Little garden", line: "Small things grow. So do you.",
                  pieces: [.sproutPot, .sproutScarf, .gardenPatch], month: DateComponents(year: 2027, month: 3)),
        // Pack 31.
        OutfitSet(id: "rain", name: "Rainy day", line: "Puddles are fun. Splash.",
                  pieces: [.rainHat, .rainCollar, .rainMat], month: DateComponents(year: 2027, month: 4)),
        OutfitSet(id: "bee", name: "Honey bee", line: "One flower at a time.",
                  pieces: [.beeBand, .honeyCharm, .honeyRug], month: DateComponents(year: 2027, month: 5)),
        OutfitSet(id: "sea", name: "Seaside", line: "Sun, sand, no rush.",
                  pieces: [.shellHat, .shellString, .beachMat], month: DateComponents(year: 2027, month: 6)),
        OutfitSet(id: "icecream", name: "Ice cream", line: "A small treat. You earned it.",
                  pieces: [.coneHat, .sprinkleBow, .sundaeRug], month: DateComponents(year: 2027, month: 7)),
        OutfitSet(id: "camp", name: "Camping", line: "Warm light, quiet night.",
                  pieces: [.tentHat, .lanternCharm, .campRug], month: DateComponents(year: 2027, month: 8)),
        OutfitSet(id: "library", name: "Library", line: "One page is enough.",
                  pieces: [.bookHat, .pencilTie, .pageRug], month: DateComponents(year: 2027, month: 9)),
        OutfitSet(id: "pumpkin", name: "Pumpkin night", line: "Boo. But a friendly boo.",
                  pieces: [.pumpkinHat, .candyBow, .pumpkinRug], month: DateComponents(year: 2027, month: 10)),
        OutfitSet(id: "mushroom", name: "Mushroom woods", line: "A slow walk in the woods.",
                  pieces: [.mushroomHat, .acornCharm, .mossRug], month: DateComponents(year: 2027, month: 11)),
        OutfitSet(id: "ginger", name: "Gingerbread", line: "Sweet and warm. Like you.",
                  pieces: [.gingerHat, .caneBow, .gingerRug], month: DateComponents(year: 2027, month: 12)),
    ]

    /// Sets whose pieces are all in the shop.
    static var available: [OutfitSet] {
        let shop = Set(OutfitID.inShop), open = all.filter { $0.pieces.allSatisfy(shop.contains) }
        guard let new = ofMonth() else { return open }
        return open.filter { $0 == new } + open.filter { $0 != new }          // this month's comes first
    }

    // MARK: A new set every month

    var opens: Date? { month.flatMap { Self.calendar.date(from: $0) } }
    /// Always this one: "2027" is another year in the Buddhist or Islamic calendar a phone can be set to.
    static let calendar = Calendar(identifier: .gregorian)
    static let openings: [OutfitID: Date] = Dictionary(uniqueKeysWithValues:
        all.flatMap { set in set.opens.map { day in set.pieces.map { ($0, day) } } ?? [] })

    /// The set that opened this month, and the next one to come.
    static func ofMonth(_ now: Date = now) -> OutfitSet? {
        all.last { $0.opens.map { calendar.isDate($0, equalTo: now, toGranularity: .month) } ?? false }
    }
    static func next(after now: Date = now) -> OutfitSet? { all.first { ($0.opens ?? .distantPast) > now } }

    /// The id of the month's set whose tab was last looked at: the closet's dot goes away with it.
    static let seenKey = "goj.monthSet.seen"

    /// Debug: `-debug.month 2027-02-10` opens the closet as on that day.
    static var now: Date {
        #if DEBUG
        if let day = UserDefaults.standard.string(forKey: "debug.month"),
           let date = try? Date(day, strategy: .iso8601.year().month().day()) { return date.addingTimeInterval(86_400) }
        #endif
        return Date()
    }
}
