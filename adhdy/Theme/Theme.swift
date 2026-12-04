import SwiftUI

// Color(hex:) lives in OnboardingTheme.swift.

/// White + sky blue palette (same as the cool-cat videos).
enum Theme {
    static let background = Color(hex: 0xF2FDFF)   // pale cyan page
    static let card       = Color.white
    static let sky        = Color(hex: 0x3FA9F5)   // main sky blue
    static let skyDeep    = Color(hex: 0x2B7FD0)   // selected tab text
    static let skySoft    = Color(hex: 0xA9D4FF)   // outlines, check circles
    static let skyWash    = Color(hex: 0xE3F3FF)   // icon tiles, selected tab
    static let track      = Color(hex: 0xE6F4FB)   // progress track
    static let mint       = Color(hex: 0x6CCFA8)   // leaves
    static let ink        = Color(hex: 0x1F3A5C)   // main text
    static let muted      = Color(hex: 0x7F9BB8)   // secondary text
    static let line       = Color(hex: 0xC6E3F1)
    static let bell       = Color(hex: 0xFFC85C)
    static let badge      = Color(hex: 0xE26D5C)
    static let shadow     = Color(hex: 0x2A6A8F, opacity: 0.12)

    /// Rounded system font. Swap for Poppins if you add it to the project:
    /// .custom("Poppins-SemiBold", size: size)
    static func font(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

extension View {
    /// White rounded card with a soft blue shadow.
    func cardStyle(radius: CGFloat = 28) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Theme.card)
                .shadow(color: Theme.shadow, radius: 10, x: 0, y: 6)
        )
    }
}
