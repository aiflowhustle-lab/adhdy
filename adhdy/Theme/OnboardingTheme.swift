import SwiftUI
import UIKit

// MARK: - adhdy design tokens
// The welcome uses the app's own periwinkle look (owner asked, 2026-12-09): navy text, blue
// capsule buttons, pale periwinkle fills. The names are kept from the older design.

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum GojoColor {
    // Onboarding palette, taken from the welcome-journey design (styles.css).
    static let cream     = Color(hex: 0xFFFFFF)   // screen background (white)
    static let ink       = Color(hex: 0x142B4D)   // text (navy, = Theme.ink)
    static let button    = LinearGradient(colors: [Color(hex: 0x6B86F6), Color(hex: 0x4F68E6)], startPoint: .top, endPoint: .bottom)   // primary buttons (white text 4.6:1 at the top)
    static let buttonShadow = Color(hex: 0x3D5AD6, opacity: 0.32)
    static let buttonEdge = Color(hex: 0x4A66D9)   // the darker bottom edge of a chunky button
    static let accent    = Color(hex: 0x3D5AD6)   // checks, progress (= Theme.action)
    static let inkSoft   = Color(hex: 0x5A7894)   // secondary text
    static let orange    = Color(hex: 0x6480F2)   // main accent and button face (periwinkle; white heavy text 3.6:1, large); name kept
    static let orangeDeep = Color(hex: 0x3D5AD6)
    static let mint      = Color(hex: 0x00A979)   // success green
    static let butter    = Color(hex: 0xFDE56F)   // yellow
    static let sky       = Color(hex: 0xA8D3F9)   // light blue
    static let blush     = Color(hex: 0xF8A49D)   // soft red
    static let card      = Color.white
    static let line      = Color(hex: 0xDDE3F5)   // borders

    static let option    = Color(hex: 0xF2F4FC)   // answer rows and soft cards
    static let selected  = Color(hex: 0xDDE4FF)   // picked answer
    static let relatePeach = Color(hex: 0xF8D7BE)
    static let relateMauve = Color(hex: 0xEFE1E0)
    static let hereBrown  = Color(hex: 0x5E362C)
    static let hereNavy   = Color(hex: 0x364358)
    static let hereOlive  = Color(hex: 0x3A4637)
    static let herePurple = Color(hex: 0x40355E)
    static let catSky     = Color(hex: 0xC9D4FF)   // light blue behind Jo on quiz screens only
}

enum GojoFont {
    static func display(_ size: CGFloat) -> Font { Theme.font(size, .heavy, scales: false) }
    static func title(_ size: CGFloat = 28) -> Font { Theme.font(size, .bold, scales: false) }
    static func body(_ size: CGFloat = 17) -> Font { Theme.font(size, .semibold, scales: false) }
    static func caption(_ size: CGFloat = 13) -> Font { Theme.font(size, .regular, scales: false) }
}

enum Haptics {
    static func tap() { if GojPrefs.hapticsOn { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    /// Petting Mei: a small purr in the hand, four soft bumps fading out.
    static func purr() {
        guard GojPrefs.hapticsOn else { return }
        for (i, strength) in [0.9, 0.7, 0.55, 0.4].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.09) {
                sliceGenerator.impactOccurred(intensity: strength)
            }
        }
    }
    /// A soft, light bump for each wheel slice passing the pointer.
    /// One soft bump at a given strength (Breathe with Mei: they grow and fade with the breath).
    static func soft(_ strength: Double) { if GojPrefs.hapticsOn { sliceGenerator.impactOccurred(intensity: min(1, max(0, strength))) } }
    static func slice() { if GojPrefs.hapticsOn { sliceGenerator.impactOccurred(intensity: 0.55) } }
    private static let sliceGenerator = UIImpactFeedbackGenerator(style: .soft)
    /// Wakes the haptic engine before a spin, so the first bumps don't stall.
    static func prepareSlice() { sliceGenerator.prepare() }
    /// A firm tick under each typed letter of Goj's hello (owner, 2026-12-11: the soft bump was too weak).
    static func typeTick() { if GojPrefs.hapticsOn { typeGenerator.impactOccurred(intensity: 1.0) } }
    private static let typeGenerator = UIImpactFeedbackGenerator(style: .medium)
    static func prepareType() { typeGenerator.prepare() }
    static func success() { if GojPrefs.hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
}
