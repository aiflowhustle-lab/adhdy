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

import SwiftUI

/// The mood's props beside Mei on Home (owner's pack 25, 2026-12-15, 510 x 540 like Mei's pictures,
/// in `Goj.xcassets/Mood/`): before the first tick the need (pillow with z's, yarn, empty bowl,
/// blanket), after it the answer (pillow, unrolled yarn, full bowl, blanket with a heart). Floor
/// props are moved out from Mei's sides so they don't sit on her or him.
extension MeiMood {
    /// The pillow and the blanket lie at Mei's left; the yarn and the bowl at the right.
    var propsOnLeft: Bool { self == .sleepy || self == .cuddly }
}

struct MoodProps: View {
    var mood: MeiMood
    var met: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var float = false

    private var layers: [(name: String, dx: CGFloat, floats: Bool)] {
        switch (mood, met) {
        case (.sleepy, false): return [("MoodPillow", -0.2, false), ("MoodPillowZzz", 0.04, true)]
        case (.sleepy, true): return [("MoodPillow", -0.2, false)]
        case (.playful, false): return [("MoodYarn", 0.12, false)]
        case (.playful, true): return [("MoodYarnRolled", 0.14, false)]
        case (.hungry, false): return [("MoodBowlEmpty", 0.1, false)]
        case (.hungry, true): return [("MoodBowlFull", 0.1, false)]
        case (.cuddly, false): return [("MoodBlanket", -0.2, false)]
        case (.cuddly, true): return [("MoodBlanket", -0.2, false), ("MoodHeartBig", 0, true)]
        }
    }

    var body: some View {
        GeometryReader { g in
            ZStack {
                ForEach(layers, id: \.name) { l in
                    Image(l.name).resizable().scaledToFit()
                        .offset(x: l.dx * g.size.width, y: l.floats && float ? -5 : 0)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { float = true }
        }
    }
}
