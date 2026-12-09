import SwiftUI
import UIKit

// MARK: - adhdy design tokens
// Warm, calm palette — deliberately not purple/white so the app has its own identity.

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
    static let ink       = Color(hex: 0x15161B)   // text and dark buttons
    static let inkSoft   = Color(hex: 0x62748E)   // secondary text
    static let orange    = Color(hex: 0x8362ED)   // main accent (quiz purple); name kept for older code
    static let orangeDeep = Color(hex: 0x6B4CD6)
    static let mint      = Color(hex: 0x00A979)   // success green
    static let butter    = Color(hex: 0xFDE56F)   // yellow
    static let sky       = Color(hex: 0xA8D3F9)   // light blue
    static let blush     = Color(hex: 0xF8A49D)   // soft red
    static let card      = Color.white
    static let line      = Color(hex: 0xE2E8F0)   // borders

    static let option    = Color(hex: 0xF3F3F7)   // answer rows and soft cards
    static let selected  = Color(hex: 0xDBF5FA)   // picked answer (same light blue as behind Jo)
    static let relatePeach = Color(hex: 0xF8D7BE)
    static let relateMauve = Color(hex: 0xEFE1E0)
    static let hereBrown  = Color(hex: 0x5E362C)
    static let hereNavy   = Color(hex: 0x364358)
    static let hereOlive  = Color(hex: 0x3A4637)
    static let herePurple = Color(hex: 0x40355E)
    static let catSky     = Color(hex: 0xDBF5FA)   // light blue behind Jo on quiz screens only
}

enum GojoFont {
    static func display(_ size: CGFloat) -> Font { Theme.font(size, .heavy, scales: false) }
    static func title(_ size: CGFloat = 28) -> Font { Theme.font(size, .bold, scales: false) }
    static func body(_ size: CGFloat = 17) -> Font { Theme.font(size, .medium, scales: false) }
    static func caption(_ size: CGFloat = 13) -> Font { Theme.font(size, .regular, scales: false) }
}

enum Haptics {
    static func tap() { if GojPrefs.hapticsOn { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    /// A soft, light bump for each wheel slice passing the pointer.
    static func slice() { if GojPrefs.hapticsOn { sliceGenerator.impactOccurred(intensity: 0.55) } }
    private static let sliceGenerator = UIImpactFeedbackGenerator(style: .soft)
    /// Wakes the haptic engine before a spin, so the first bumps don't stall.
    static func prepareSlice() { sliceGenerator.prepare() }
    static func success() { if GojPrefs.hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
}
