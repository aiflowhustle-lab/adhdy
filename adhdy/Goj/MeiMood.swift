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
        case .sleepy: return "\(MeiName.shown) is sleepy. Tick one goal for a nap."
        case .playful: return "\(MeiName.shown) wants to play. Tick one goal to start."
        case .hungry: return "\(MeiName.shown) is hungry. Tick one goal to fill the bowl."
        case .cuddly: return "\(MeiName.shown) wants a hug. Tick one goal to give one."
        }
    }

    /// Right after the first tick of the day.
    var thanks: String {
        switch self {
        case .sleepy: return "Thank you. Nap time."
        case .playful: return "Yay. Time to play."
        case .hungry: return "Yum. Thank you."
        case .cuddly: return "Aww. Best hug ever."
        }
    }

    /// After that, for the rest of the day.
    var after: String {
        switch self {
        case .sleepy: return "That was a good nap. Ready for one more?"
        case .playful: return "That was fun. Ready for one more?"
        case .hungry: return "That was yummy. Ready for one more?"
        case .cuddly: return "\(MeiName.shown) feels loved. Ready for one more?"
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
struct MoodProps: View {
    var mood: MeiMood
    var met: Bool
    var hidden = false              // Mei plays with it: her walk draws it
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.stageCovered) private var covered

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
                if !hidden { ForEach(layers, id: \.name) { l in
                    Group {
                        if l.floats {
                            TimelineView(Beat(fps: 15, paused: reduceMotion || covered)) { line in
                                let t = line.date.timeIntervalSinceReferenceDate
                                Image(l.name).resizable().scaledToFit()
                                    .offset(y: reduceMotion ? 0 : -2.5 * (1 - cos(t / 3.2 * 2 * .pi)))
                            }
                        } else {
                            Image(l.name).resizable().scaledToFit()
                        }
                    }
                        .offset(x: l.dx * g.size.width)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                } }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
