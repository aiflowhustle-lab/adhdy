import Foundation

/// Mei's mood of the day (owner picked it, 2026-12-15): each day Mei is sleepy, playful, hungry or
/// cuddly, and the first tick of the day takes care of it. Picked from the date, so it is the same
/// all day and on every screen, never random. No guilt: an untended mood is never mentioned again.
/// Uses the poses Home's Mei already has; the props (pillow, yarn, bowl) wait for an art pack.
enum MeiMood: String, CaseIterable {
    case sleepy, playful, hungry, cuddly

    static func of(_ day: Date = Date()) -> MeiMood {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.mood").flatMap(MeiMood.init(rawValue:)) { return forced }
        #endif
        let n = Calendar.current.ordinality(of: .day, in: .era, for: day) ?? 0
        // A small shuffle so the four don't simply take turns.
        return allCases[(n * 7 + n / 4) % allCases.count]
    }

    /// Before the first tick.
    var ask: String {
        switch self {
        case .sleepy: return "Mei's sleepy today. One tick and Mei gets a nap."
        case .playful: return "Mei wants to play. One tick and the yarn comes out."
        case .hungry: return "Mei's tummy is rumbling. One tick fills the bowl."
        case .cuddly: return "Mei feels cuddly. One tick for a hug."
        }
    }

    /// Right after the first tick of the day.
    var thanks: String {
        switch self {
        case .sleepy: return "Nap time. Thanks for that."
        case .playful: return "Yarn time. You're the best."
        case .hungry: return "Bowl's full. Mei's happy."
        case .cuddly: return "Hug received. Warm."
        }
    }

    /// After that, for the rest of the day.
    var after: String {
        switch self {
        case .sleepy: return "Well rested. One more when you're ready."
        case .playful: return "Still a little giddy. One more?"
        case .hungry: return "Full and smooth. One more when you're ready."
        case .cuddly: return "Feeling warm. One more when you're ready."
        }
    }

    /// The pose Mei shows when saying hello.
    var face: GojPet.Face {
        switch self {
        case .sleepy: return .yawn
        case .playful: return .dance1
        case .hungry: return .point
        case .cuddly: return .miss
        }
    }

    /// The pose for the thank you.
    var thanksFace: GojPet.Face {
        switch self {
        case .sleepy: return .rest
        case .playful: return .dance2
        case .hungry: return .proud
        case .cuddly: return .wink
        }
    }
}
