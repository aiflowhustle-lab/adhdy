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
    static let cream     = Color(hex: 0xDBF5FA)   // app background (adhdy pale cyan; name kept from the original package)
    static let ink       = Color(hex: 0x263D61)   // primary text / dark buttons
    static let inkSoft   = Color(hex: 0x5E5A78)   // secondary text
    static let orange    = Color(hex: 0xFF7A45)   // brand / Jo's body
    static let orangeDeep = Color(hex: 0xE85A24)
    static let mint      = Color(hex: 0x3DDC97)   // success
    static let butter    = Color(hex: 0xFFD166)   // rewards
    static let sky       = Color(hex: 0x8EC5FF)   // calm
    static let blush     = Color(hex: 0xFFB4A2)
    static let card      = Color.white
    static let line      = Color(hex: 0xC9E6EC)
}

enum GojoFont {
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func title(_ size: CGFloat = 28) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func body(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func caption(_ size: CGFloat = 13) -> Font { .system(size: size, weight: .regular, design: .rounded) }
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
