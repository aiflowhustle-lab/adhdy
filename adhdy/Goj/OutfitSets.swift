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
    ]

    /// Sets whose pieces are all in the shop.
    static var available: [OutfitSet] { all.filter { $0.pieces.allSatisfy(OutfitID.inShop.contains) } }
}
