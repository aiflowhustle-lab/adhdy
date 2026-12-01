import Foundation
import SwiftData

/// The user's cat. There is one per app install.
@Model
final class Cat {
    var name: String
    var furColorRaw: String
    var level: Int
    var xp: Int
    var moodRaw: Int

    init(name: String = "Sunny", furColor: FurColor = .white) {
        self.name = name
        self.furColorRaw = furColor.rawValue
        self.level = 1
        self.xp = 0
        self.moodRaw = CatMood.okay.rawValue
    }

    var furColor: FurColor {
        get { FurColor(rawValue: furColorRaw) ?? .white }
        set { furColorRaw = newValue.rawValue }
    }

    var mood: CatMood {
        get { CatMood(rawValue: moodRaw) ?? .okay }
        set { moodRaw = newValue.rawValue }
    }
}

/// The cat never looks sad or sick. Lowest mood is just sleepy.
enum CatMood: Int, CaseIterable, Identifiable {
    case sleepy = 1, okay, happy, proud

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .sleepy: "Sleepy"
        case .okay: "Okay"
        case .happy: "Happy"
        case .proud: "Proud"
        }
    }

    var line: String {
        switch self {
        case .sleepy: "Zzz... one tiny step and I'm up."
        case .okay: "Hey you. Wanna do one small thing together?"
        case .happy: "Look at us go!"
        case .proud: "Okay, we're kind of legends today."
        }
    }
}
