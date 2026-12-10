import SwiftUI

/// The quiz's Goj (owner said yes, 2026-12-10): Home's Goj from parts in place of the clipboard
/// cat, so he is in the coat that was just picked. Driven by the same `JoController`: its clips
/// and poses become eyes and acts here.
struct QuizGoj: View {
    let jo: JoController

    private var look: (eyes: GojHomeRig.Eyes, act: GojHomeRig.Act, happy: Bool) {
        switch jo.pose {
        case "QuizNod": return (.happy, .stand, true)
        case "QuizHeart": return (.happy, .cheer(0), true)
        case "QuizWow": return (.sparkle, .surprised, false)
        case "QuizThink": return (.lookL, .stand, false)
        default: break
        }
        switch jo.clip {
        case .write: return (.down, .stand, false)      // noting the answer
        case .tilt: return (.lookR, .stand, false)
        case .idle: return (.open, .stand, false)
        }
    }

    var body: some View {
        let l = look
        GojHomeRig(eyes: l.eyes, act: l.act, happy: l.happy, autoBlink: true)
    }
}
