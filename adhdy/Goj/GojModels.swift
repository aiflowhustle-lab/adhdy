import SwiftUI

// Models added for Focus, Brain tools, Quests and Progress.
// Everything here is Codable and saved with the rest of HabitStore.

// MARK: - Focus

/// A focus session in progress. Time is kept with dates, not a counter,
/// so it stays right when the app is in the background or closed.
struct FocusSession: Codable, Equatable {
    var task: String
    var habitID: UUID?
    var minutes: Int
    var startedAt: Date
    var endDate: Date                 // when it ends if it keeps running
    var pausedRemaining: TimeInterval? // set while paused
    var activeSeconds: TimeInterval = 0 // time already counted before the last resume

    var isPaused: Bool { pausedRemaining != nil }
    var total: TimeInterval { TimeInterval(minutes * 60) }

    func remaining(at now: Date = Date()) -> TimeInterval {
        if let p = pausedRemaining { return max(0, p) }
        return max(0, endDate.timeIntervalSince(now))
    }

    func isFinished(at now: Date = Date()) -> Bool { remaining(at: now) <= 0 }

    /// Seconds actually spent focusing so far.
    func elapsed(at now: Date = Date()) -> TimeInterval { min(total, total - remaining(at: now)) }
}

/// Focus minutes logged on a day.
struct FocusLog: Codable {
    var date: Date
    var minutes: Int
}

/// A chore from the Chore Wheel marked as done.
struct ChoreLog: Codable {
    var date: Date
    var chore: String
    var paws: Int?          // what it paid (nil in old saves, 0 = just for fun)
    /// A goal of your own done from Quests: it paid as a goal, and is one of the day's three.
    var goal: Bool?
}

/// A quest someone got from the wheel or a card and has not done yet. It waits, with its prize,
/// until it is done or let go.
struct WaitingQuest: Codable, Equatable, Identifiable {
    var chore: Int          // index into Chore.all; -1 for one of your own (`mine`)
    var prize: Int          // paws
    var mine: MineTask? = nil   // a slice from your own list (2026-12-16); nil for the 30 quests
    var swapped: Bool? = nil    // it came for another one ("Not this one"): once for each turn
    var id: String { mine.map { "mine-\($0.ref)" } ?? "quest-\(chore)" }
}

/// One of your own things on the Quest Wheel (owner, 2026-12-16): a habit not ticked today or a
/// note in Mei's jar. Done from the wheel, a habit is ticked as usual (its own 5 paws, not a paid
/// quest); a note pays like a quest and leaves the jar.
struct MineTask: Codable, Equatable, Hashable {
    enum Kind: String, Codable { case habit, note }
    var kind: Kind
    var ref: UUID           // the habit's or the note's id
    var text: String        // its words when it was won
    var picture: String? = nil  // a goal's own icon, for its slice
}

/// Today's turns on Quests, wheel and cards together (2026-12-23).
struct QuestDay: Codable, Equatable {
    var day: String         // `HabitStore.dayKey`
    var used: Int
}

/// The Lucky Paw card on the table: which chore is under the silver, its bonus paws, and
/// whether it has been revealed.
struct ScratchCard: Codable, Equatable {
    var chore: Int          // index into Chore.all
    var bonus: Int          // 5, 10, 15 or 20
    var revealed = false
}

// MARK: - Mood

enum Mood: String, CaseIterable, Identifiable, Codable {
    /// The saved names (and the pictures' names) never change; `label` is what a person reads.
    /// In the order the check-in shows them: three lighter ones, three harder ones.
    case sparky = "Sparky", okay = "Okay", foggy = "Foggy"
    case scattered = "Scattered", stressed = "Stressed", sad = "Sad"
    var id: String { rawValue }

    /// The word on screen (owner, 2026-12-15: plain words; Stressed and Sad added the same day).
    var label: String {
        switch self {
        case .sparky: return "Great"
        case .okay: return "Okay"
        case .foggy: return "Tired"
        case .scattered: return "Distracted"
        case .stressed: return "Stressed"
        case .sad: return "Sad"
        }
    }

    var color: Color {
        switch self {
        case .sparky: return Color(hex: 0x3FA9F5)
        case .okay: return Color(hex: 0x9BE3C9)
        case .foggy: return Color(hex: 0xC9B6F0)
        case .scattered: return Color(hex: 0xFFD66B)
        case .stressed: return Color(hex: 0xFF9E8C)
        case .sad: return Color(hex: 0x7A94D4)
        }
    }
}

struct MoodEntry: Codable {
    var date: Date
    var mood: Mood
    var why: String? = nil       // a MoodWhy, if the person gave one
}

// MARK: - Lists for Brain tools

/// A line in the brain dump, fun menu or wind-down list.
/// One good thing from a day (2026-12-18).
struct GoodThing: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var date: Date
    static let maxLength = 80
}

struct ListItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var doneOn: Date? = nil

    var isDoneToday: Bool {
        guard let d = doneOn else { return false }
        return Calendar.current.isDateInToday(d)
    }
}

// MARK: - Quests

enum QuestKind: String, Codable, CaseIterable, Identifiable {
    case tickHabits, focusMinutes, moodCheckIn
    var id: String { rawValue }
}

struct Quest: Identifiable {
    var kind: QuestKind
    var title: String
    var icon: String
    var tile: Color
    var progress: Int
    var goal: Int
    var reward: Int          // paws
    var claimed: Bool

    var id: QuestKind { kind }
    var isDone: Bool { progress >= goal }
    var fraction: CGFloat { goal == 0 ? 1 : min(1, CGFloat(progress) / CGFloat(goal)) }
}

// MARK: - Seasonal events

struct SeasonalEvent: Identifiable {
    var id: String
    var name: String
    var season: String
    var start: Date
    var end: Date                // last day, inclusive
    var prize: String            // what the copy promises
    var prizeOutfit: OutfitID?   // outfit you win, if any
    var prizeStars: Int          // stars you win otherwise
    var daysNeeded: Int          // days with all 3 quests done

    /// Events repeat every year on the same dates.
    static func events(around date: Date) -> [SeasonalEvent] {
        let cal = Calendar.current
        let year = cal.component(.year, from: date)
        func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
            cal.date(from: DateComponents(year: y, month: m, day: day)) ?? date
        }
        var list: [SeasonalEvent] = []
        for y in [year - 1, year, year + 1] {
            list.append(SeasonalEvent(id: "cloud-picnic-\(y)", name: "Cloud Picnic", season: "Spring event",
                                      start: d(y, 3, 20), end: d(y, 3, 30),
                                      prize: "Win 50 stars", prizeOutfit: nil, prizeStars: 50, daysNeeded: 5))
            list.append(SeasonalEvent(id: "rainbow-lake-\(y)", name: "Rainbow Lake Days", season: "Summer event",
                                      start: d(y, 6, 21), end: d(y, 7, 1),
                                      prize: "Win 50 stars", prizeOutfit: nil, prizeStars: 50, daysNeeded: 5))
            list.append(SeasonalEvent(id: "leaf-pile-\(y)", name: "Leaf Pile Week", season: "Autumn event",
                                      start: d(y, 9, 22), end: d(y, 10, 2),
                                      prize: "Win 50 stars", prizeOutfit: nil, prizeStars: 50, daysNeeded: 5))
            list.append(SeasonalEvent(id: "stargazing-\(y)", name: "Stargazing Week", season: "Winter event",
                                      start: d(y, 12, 1), end: d(y, 12, 14),
                                      prize: "Win Mei's star scarf", prizeOutfit: .scarf, prizeStars: 0, daysNeeded: 5))
        }
        return list.sorted { $0.start < $1.start }
    }

    /// The event running now, or the next one.
    static func current(at date: Date = Date()) -> SeasonalEvent? {
        let today = Calendar.current.startOfDay(for: date)
        return events(around: date).first { $0.end >= today }
    }

    func isRunning(at date: Date = Date()) -> Bool {
        let today = Calendar.current.startOfDay(for: date)
        return start <= today && today <= end
    }

    func daysLeft(at date: Date = Date()) -> Int {
        let today = Calendar.current.startOfDay(for: date)
        return (Calendar.current.dateComponents([.day], from: today, to: end).day ?? 0) + 1
    }

    func daysUntilStart(at date: Date = Date()) -> Int {
        let today = Calendar.current.startOfDay(for: date)
        return Calendar.current.dateComponents([.day], from: today, to: start).day ?? 0
    }
}

// MARK: - Goj's closet

/// Something Goj can wear. One piece per slot at a time, so a hat, a neck piece and the rug go together.
enum OutfitID: String, Codable, CaseIterable, Identifiable {
    case scarf, beanie, bowTie, rug
    // Pack 2 (owner's 8 layers, 2026-12-09).
    case cap, partyHat, flowerCrown, crown, headphones, bandana, bell, star
    // Pack 10 (owner's 24 layers, 2026-12-09): the closet times three.
    case bucketHat, beret, topHat, strawHat, chefHat, wizardHat, pirateHat, halo, hairBow, sleepCap
    case necktie, pearls, lei, medal, ruff, heartLocket, sailorCollar, winterScarf
    case cloudCushion, grassPatch, starRug, picnicBlanket, puddle, lilyPad
    // Pack 26, six outfit sets (2026-12-15): hidden in the shop until their pictures are in.
    case strawberryBonnet, ginghamKerchief, strawberryPicnic
    case moonNightcap, moonPendant, moonRug
    case matchaBeret, latteBib, cafeMat
    case sakuraClip, sakuraRibbon, petalMat
    case lemonVisor, lemonCharm, lemonTowel
    case mapleHat, plaidScarf, leafPile
    // Pack 30, the first monthly sets (2026-12-22): each opens in its month (`OutfitSet.month`).
    case cocoaHat, cocoaMitts, cocoaBlanket
    case letterHat, letterBow, letterRug
    case sproutPot, sproutScarf, gardenPatch
    // Pack 31, April to December 2027.
    case rainHat, rainCollar, rainMat
    case beeBand, honeyCharm, honeyRug
    case shellHat, shellString, beachMat
    case coneHat, sprinkleBow, sundaeRug
    case tentHat, lanternCharm, campRug
    case bookHat, pencilTie, pageRug
    case pumpkinHat, candyBow, pumpkinRug
    case mushroomHat, acornCharm, mossRug
    case gingerHat, caneBow, gingerRug
    var id: String { rawValue }

    private static let drawn: [OutfitID] = allCases.filter { UIImage(named: $0.layer) != nil }
    /// The pieces the shop shows: those whose picture is in the app and whose month has come.
    static var inShop: [OutfitID] { drawn.filter { $0.isOpen() } }
    func isOpen(on now: Date = OutfitSet.now) -> Bool { OutfitSet.openings[self].map { $0 <= now } ?? true }

    enum Slot: String, CaseIterable {
        case head, neck, floor
        var title: String {
            switch self {
            case .head: return "On \(MeiPronoun.possessive(or: "the")) head"
            case .neck: return "Around \(MeiPronoun.possessive(or: "the")) neck"
            case .floor: return "Under \(MeiPronoun.possessive(or: "the")) feet"
            }
        }
        var outfits: [OutfitID] { OutfitID.inShop.filter { $0.slot == self }.sorted { $0.price < $1.price } }
    }

    var slot: Slot {
        switch self {
        case .beanie, .cap, .partyHat, .flowerCrown, .crown, .headphones: return .head
        case .scarf, .bowTie, .bandana, .bell, .star: return .neck
        case .rug: return .floor
        case .bucketHat, .beret, .topHat, .strawHat, .chefHat, .wizardHat, .pirateHat, .halo, .hairBow, .sleepCap: return .head
        case .necktie, .pearls, .lei, .medal, .ruff, .heartLocket, .sailorCollar, .winterScarf: return .neck
        case .cloudCushion, .grassPatch, .starRug, .picnicBlanket, .puddle, .lilyPad: return .floor
        case .strawberryBonnet, .moonNightcap, .matchaBeret, .sakuraClip, .lemonVisor, .mapleHat: return .head
        case .cocoaHat, .letterHat, .sproutPot: return .head
        case .cocoaMitts, .letterBow, .sproutScarf: return .neck
        case .cocoaBlanket, .letterRug, .gardenPatch: return .floor
        case .rainHat, .beeBand, .shellHat, .coneHat, .tentHat, .bookHat, .pumpkinHat, .mushroomHat, .gingerHat: return .head
        case .rainCollar, .honeyCharm, .shellString, .sprinkleBow, .lanternCharm, .pencilTie, .candyBow, .acornCharm, .caneBow: return .neck
        case .rainMat, .honeyRug, .beachMat, .sundaeRug, .campRug, .pageRug, .pumpkinRug, .mossRug, .gingerRug: return .floor
        case .ginghamKerchief, .moonPendant, .latteBib, .sakuraRibbon, .lemonCharm, .plaidScarf: return .neck
        case .strawberryPicnic, .moonRug, .cafeMat, .petalMat, .lemonTowel, .leafPile: return .floor
        }
    }

    var name: String {
        switch self {
        case .scarf: return "Scarf"
        case .beanie: return "Beanie"
        case .bowTie: return "Bow tie"
        case .rug: return "Rug"
        case .cap: return "Cap"
        case .partyHat: return "Party hat"
        case .flowerCrown: return "Flowers"
        case .crown: return "Crown"
        case .headphones: return "Headphones"
        case .bandana: return "Bandana"
        case .bell: return "Bell collar"
        case .star: return "Star chain"
        case .bucketHat: return "Bucket hat"
        case .beret: return "Beret"
        case .topHat: return "Top hat"
        case .strawHat: return "Straw hat"
        case .chefHat: return "Chef hat"
        case .wizardHat: return "Wizard hat"
        case .pirateHat: return "Pirate hat"
        case .halo: return "Halo"
        case .hairBow: return "Hair bow"
        case .sleepCap: return "Sleep cap"
        case .necktie: return "Necktie"
        case .pearls: return "Pearls"
        case .lei: return "Flower lei"
        case .medal: return "Medal"
        case .ruff: return "Ruff"
        case .heartLocket: return "Heart locket"
        case .sailorCollar: return "Sailor collar"
        case .winterScarf: return "Winter scarf"
        case .cloudCushion: return "Cloud"
        case .grassPatch: return "Grass"
        case .starRug: return "Star rug"
        case .picnicBlanket: return "Picnic"
        case .puddle: return "Puddle"
        case .lilyPad: return "Lily pad"
        case .strawberryBonnet: return "Berry bonnet"
        case .ginghamKerchief: return "Gingham kerchief"
        case .strawberryPicnic: return "Berry picnic"
        case .moonNightcap: return "Moon nightcap"
        case .moonPendant: return "Moon pendant"
        case .moonRug: return "Moon rug"
        case .matchaBeret: return "Matcha beret"
        case .latteBib: return "Latte bib"
        case .cafeMat: return "Café mat"
        case .sakuraClip: return "Blossom clip"
        case .sakuraRibbon: return "Blossom ribbon"
        case .petalMat: return "Petal mat"
        case .lemonVisor: return "Lemon visor"
        case .lemonCharm: return "Lemon charm"
        case .lemonTowel: return "Lemon towel"
        case .mapleHat: return "Maple hat"
        case .plaidScarf: return "Plaid scarf"
        case .leafPile: return "Leaf pile"
        case .cocoaHat: return "Cocoa hat"
        case .cocoaMitts: return "Cocoa mittens"
        case .cocoaBlanket: return "Cocoa blanket"
        case .letterHat: return "Paper hat"
        case .letterBow: return "Letter bow"
        case .letterRug: return "Letter rug"
        case .sproutPot: return "Flower pot"
        case .sproutScarf: return "Sprout scarf"
        case .gardenPatch: return "Garden patch"
        case .rainHat: return "Rain hat"
        case .rainCollar: return "Rain collar"
        case .rainMat: return "Puddle mat"
        case .beeBand: return "Bee headband"
        case .honeyCharm: return "Honey charm"
        case .honeyRug: return "Honeycomb rug"
        case .shellHat: return "Shell hat"
        case .shellString: return "Shell necklace"
        case .beachMat: return "Beach mat"
        case .coneHat: return "Cone hat"
        case .sprinkleBow: return "Sprinkle bow"
        case .sundaeRug: return "Sundae rug"
        case .tentHat: return "Tent hat"
        case .lanternCharm: return "Lantern charm"
        case .campRug: return "Camp blanket"
        case .bookHat: return "Book hat"
        case .pencilTie: return "Pencil tie"
        case .pageRug: return "Reading rug"
        case .pumpkinHat: return "Pumpkin hat"
        case .candyBow: return "Candy bow"
        case .pumpkinRug: return "Pumpkin rug"
        case .mushroomHat: return "Mushroom hat"
        case .acornCharm: return "Acorn charm"
        case .mossRug: return "Moss rug"
        case .gingerHat: return "Gingerbread hat"
        case .caneBow: return "Candy cane bow"
        case .gingerRug: return "Gingerbread rug"
        }
    }

    var icon: String {
        switch self {
        case .scarf: return "icon-scarf"
        case .beanie: return "icon-beanie"
        case .bowTie: return "icon-bow"
        case .rug: return "icon-rug"
        case .cap: return "icon-cap"
        case .partyHat: return "icon-partyhat"
        case .flowerCrown: return "icon-flowercrown"
        case .crown: return "icon-crown"
        case .headphones: return "icon-headphones"
        case .bandana: return "icon-bandana"
        case .bell: return "icon-bell"
        case .star: return "icon-starchain"
        default: return "icon-" + rawValue.lowercased()      // Pack 10: cut from the layer
        }
    }

    /// The picture laid over Goj (same 510 x 540 canvas as his idle frame).
    var layer: String {
        switch self {
        case .scarf: return "WearScarf"
        case .beanie: return "WearBeanie"
        case .bowTie: return "WearBow"
        case .rug: return "WearRug"
        case .cap: return "WearCap"
        case .partyHat: return "WearPartyHat"
        case .flowerCrown: return "WearFlowerCrown"
        case .crown: return "WearCrown"
        case .headphones: return "WearHeadphones"
        case .bandana: return "WearBandana"
        case .bell: return "WearBell"
        case .star: return "WearStar"
        default: return "Wear" + rawValue.prefix(1).uppercased() + rawValue.dropFirst()      // Pack 10
        }
    }

    var tile: Color {
        switch self {
        case .scarf, .cap: return Theme.tileBlue
        case .beanie, .bandana, .partyHat: return Theme.tileCoral
        case .bowTie, .headphones: return Theme.tileLavender
        case .rug, .flowerCrown: return Theme.tileMint
        case .crown, .bell, .star: return Theme.tileButter
        case .sleepCap, .necktie, .sailorCollar, .puddle, .cloudCushion: return Theme.tileBlue
        case .beret, .hairBow, .winterScarf, .picnicBlanket, .lei: return Theme.tileCoral
        case .topHat, .wizardHat, .pirateHat, .heartLocket, .ruff: return Theme.tileLavender
        case .bucketHat, .grassPatch, .lilyPad, .chefHat: return Theme.tileMint
        case .strawHat, .halo, .pearls, .medal, .starRug: return Theme.tileButter
        case .strawberryBonnet, .ginghamKerchief, .strawberryPicnic, .mapleHat, .plaidScarf, .leafPile: return Theme.tileCoral
        case .moonNightcap, .moonPendant, .moonRug: return Theme.tileLavender
        case .matchaBeret, .latteBib, .cafeMat: return Theme.tileMint
        case .sakuraClip, .sakuraRibbon, .petalMat: return Theme.tileCoral
        case .lemonVisor, .lemonCharm, .lemonTowel: return Theme.tileButter
        case .cocoaHat, .cocoaMitts, .cocoaBlanket: return Theme.tileCoral
        case .letterHat, .letterBow, .letterRug: return Theme.tileLavender
        case .sproutPot, .sproutScarf, .gardenPatch: return Theme.tileMint
        case .rainHat, .rainCollar, .rainMat: return Theme.tileButter
        case .beeBand, .honeyCharm, .honeyRug: return Theme.tileButter
        case .shellHat, .shellString, .beachMat: return Theme.tileCoral
        case .coneHat, .sprinkleBow, .sundaeRug: return Theme.tileMint
        case .tentHat, .lanternCharm, .campRug: return Theme.tileMint
        case .bookHat, .pencilTie, .pageRug: return Theme.tileBlue
        case .pumpkinHat, .candyBow, .pumpkinRug: return Theme.tileLavender
        case .mushroomHat, .acornCharm, .mossRug: return Theme.tileMint
        case .gingerHat, .caneBow, .gingerRug: return Theme.tileCoral
        }
    }

    /// Price in stars (a finished trip gives 20).
    var price: Int {
        switch self {
        case .scarf: return 25
        case .beanie: return 30
        case .bowTie: return 40
        case .rug: return 60
        case .cap: return 30
        case .bandana: return 30
        case .bell: return 40
        case .flowerCrown: return 45
        case .headphones: return 50
        case .star: return 55
        case .partyHat: return 60
        case .crown: return 90
        case .bucketHat: return 35
        case .beret: return 40
        case .topHat: return 70
        case .strawHat: return 50
        case .chefHat: return 65
        case .wizardHat: return 100
        case .pirateHat: return 80
        case .halo: return 120
        case .hairBow: return 45
        case .sleepCap: return 55
        case .necktie: return 35
        case .pearls: return 45
        case .lei: return 50
        case .medal: return 110
        case .ruff: return 75
        case .heartLocket: return 60
        case .sailorCollar: return 65
        case .winterScarf: return 70
        case .cloudCushion: return 100
        case .grassPatch: return 45
        case .starRug: return 85
        case .picnicBlanket: return 65
        case .puddle: return 50
        case .lilyPad: return 70
        case .strawberryBonnet, .moonNightcap, .matchaBeret, .sakuraClip, .lemonVisor, .mapleHat: return 55
        case .cocoaHat, .letterHat, .sproutPot: return 55
        case .cocoaMitts, .letterBow, .sproutScarf: return 45
        case .cocoaBlanket, .letterRug, .gardenPatch: return 70
        case .rainHat, .beeBand, .shellHat, .coneHat, .tentHat, .bookHat, .pumpkinHat, .mushroomHat, .gingerHat: return 55
        case .rainCollar, .honeyCharm, .shellString, .sprinkleBow, .lanternCharm, .pencilTie, .candyBow, .acornCharm, .caneBow: return 45
        case .rainMat, .honeyRug, .beachMat, .sundaeRug, .campRug, .pageRug, .pumpkinRug, .mossRug, .gingerRug: return 70
        case .ginghamKerchief, .moonPendant, .latteBib, .sakuraRibbon, .lemonCharm, .plaidScarf: return 45
        case .strawberryPicnic, .moonRug, .cafeMat, .petalMat, .lemonTowel, .leafPile: return 70
        }
    }
}

/// What Goj brings back from a trip (owner's 10 pictures, 2026-12-09, design/goj-souvenirs).
/// Trip N gives `Souvenir.all[N - 1]`; places 11 to 20 (pack 32) are on the second map. After the last no new one comes.
struct Souvenir: Identifiable, Equatable {
    var place: String
    var asset: String
    var id: String { asset }

    static let all: [Souvenir] = [
        Souvenir(place: "Cloud Garden", asset: "SouvenirCloudGarden"),
        Souvenir(place: "Starry Hill", asset: "SouvenirStarryHill"),
        Souvenir(place: "Rainbow Lake", asset: "SouvenirRainbowLake"),
        Souvenir(place: "Snow Peak", asset: "SouvenirSnowPeak"),
        Souvenir(place: "Moon Beach", asset: "SouvenirMoonBeach"),
        Souvenir(place: "Lantern Forest", asset: "SouvenirLanternForest"),
        Souvenir(place: "Coral Cove", asset: "SouvenirCoralCove"),
        Souvenir(place: "Candy Canyon", asset: "SouvenirCandyCanyon"),
        Souvenir(place: "Windy Dunes", asset: "SouvenirWindyDunes"),
        Souvenir(place: "Aurora Bay", asset: "SouvenirAuroraBay"),
        Souvenir(place: "Lighthouse Rock", asset: "SouvenirLighthouseRock"),
        Souvenir(place: "Sunflower Fields", asset: "SouvenirSunflowerFields"),
        Souvenir(place: "Teapot Town", asset: "SouvenirTeapotTown"),
        Souvenir(place: "Firefly Marsh", asset: "SouvenirFireflyMarsh"),
        Souvenir(place: "Bamboo Valley", asset: "SouvenirBambooValley"),
        Souvenir(place: "Crystal Cave", asset: "SouvenirCrystalCave"),
        Souvenir(place: "Blossom Bridge", asset: "SouvenirBlossomBridge"),
        Souvenir(place: "Hot Spring Hills", asset: "SouvenirHotSpringHills"),
        Souvenir(place: "Balloon Valley", asset: "SouvenirBalloonValley"),
        Souvenir(place: "Sky Castle", asset: "SouvenirSkyCastle"),
    ]
    /// Places on one map.
    static let perMap = 10
    /// How many places to show or count for someone with `have` of them: the second map's ten stay
    /// out of sight until the first ten are done, so the shelf is never a long row of empty shapes.
    static func shown(_ have: Int) -> Int { have < perMap ? perMap : all.count }
}

// MARK: - Day status for the streak card

enum DayStatus: Equatable {
    case done          // at least one tick
    case rest          // missed, but it's the week's rest day
    case missed        // missed, not covered
    case today(Int)    // today, with today's wins
    case future        // later this week, or before you started
}
