import SwiftUI

/// How long each trip is, and the small things Mei finds on the way (owner, 2026-12-16: the journey
/// was over after about ten days of daily use). The first trip stays one good day; the later ones
/// grow, so the first ten places last about six weeks. Ten more came on 2026-12-22 (pack 32, the
/// second map across the sea): about ten weeks more. Each road between two places has four painted dots:
/// stepping on one is a find, with a line and a few stars, so a long trip never feels empty.
enum Trip {
    /// Paws for each trip: 1225 for the first map (about six weeks at 25 to 30 paws a day), 2225 for
    /// the second. Never change the first ones: saves count paws into the current trip.
    /// Always a multiple of 25, so every dot sits on whole paws.
    static let costs = [25, 50, 75, 100, 125, 150, 150, 175, 175, 200,
                        200, 200, 200, 200, 225, 225, 225, 250, 250, 250]
    /// After the last place, until there are new ones.
    static let costAfter = 100

    static func cost(_ i: Int) -> Int { costs.indices.contains(i) ? costs[i] : costAfter }
    /// The gift grows with the trip: the same stars for a paw as before (20 for 25).
    static func stars(_ i: Int) -> Int { cost(i) * 4 / 5 }

    /// The dots between two places. A trip is five equal steps: four dots, then the place.
    static let dots = 4
    static func dotsPassed(paws: Int, trip i: Int) -> Int {
        guard costs.indices.contains(i) else { return 0 }
        return min(dots, max(0, paws) * (dots + 1) / cost(i))
    }
}

/// One small find: the `dot`th (0 to 3) on the road to place `trip`.
struct RoadFind: Equatable, Identifiable {
    var trip: Int
    var dot: Int
    var id: Int { trip * Trip.dots + dot }

    var thing: String { Self.things[trip][dot] }
    /// 2 when it was found with Mei Plus.
    var times = 1
    var stars: Int { Trip.cost(trip) / 25 * times }
    var line: String { "\(MeiName.shown) found \(thing). +\(stars) \(stars == 1 ? "star" : "stars")" }

    /// In the order of `Souvenir.all`. Nothing here is something sold in the shops.
    static let things: [[String]] = [
        ["a soft white feather", "a tiny watering can", "a round pebble", "a cloud shaped like a fish"],
        ["a map of the stars", "a friendly firefly", "a warm blanket", "a small telescope"],
        ["a paper boat", "a smooth blue stone", "a yellow umbrella", "a friendly duck"],
        ["a lost mitten", "a pine cone", "a cup of hot cocoa", "a tiny snowman"],
        ["a shiny shell", "a message in a bottle", "a sleepy crab", "a piece of sea glass"],
        ["a red acorn", "a glowing mushroom", "a wooden whistle", "a sleeping owl"],
        ["a pink starfish", "a gold coin", "a toy submarine", "a curious seahorse"],
        ["a striped candy", "a jar of honey", "a gummy bear", "a warm cookie"],
        ["a long kite ribbon", "a desert flower", "a tiny cactus", "a smooth wooden bead"],
        ["a green marble", "a silver bell", "a small wooden boat", "a friendly seal"],
        ["a coil of rope", "a white seagull", "an old ship's wheel", "a light far away"],
        ["a yellow petal", "a busy bumblebee", "a scarecrow with a big smile", "a handful of seeds"],
        ["a silver spoon", "a sugar cube", "a kind old baker", "a cup with no handle"],
        ["a singing frog", "a long green reed", "a dragonfly", "a tiny glowing light"],
        ["a bamboo flute", "a sleepy panda", "a quiet waterfall", "a very big green leaf"],
        ["an echo that says hello", "a purple stone", "a friendly bat", "a very small dragon"],
        ["a paper fan", "a golden fish", "a wish on a ribbon", "a pink petal"],
        ["a warm towel", "a monkey in the bath", "a round snowball", "a wooden bucket"],
        ["a loose balloon string", "a bird's nest", "a bit of wind in a jar", "a hill shaped like a cat"],
        ["a big old key", "a knight's lost glove", "a cloud you can sit on", "a door with a cat flap"],
    ]
}
