import SwiftUI
import UIKit

// Color(hex:) lives in OnboardingTheme.swift.

/// Goj's palette: sky blue and white with pastel accents.
enum Theme {
    static let skyTop     = Color(hex: 0xD0FCFF)
    static let skyMid     = Color(hex: 0xE2FEFE)
    static let background = Color(hex: 0xF2FDFF)
    static let sky        = Color(hex: 0x3FA9F5)   // main accent
    static let skyLight   = Color(hex: 0x7CC6F2)
    static let link       = Color(hex: 0x1F6FB5)   // blue text on white
    static let skySoft    = Color(hex: 0xA9D4FF)
    static let skyWash    = Color(hex: 0xE3F3FF)
    static let chipLine   = Color(hex: 0xCDE6F3)
    static let track      = Color(hex: 0xE6F4FB)
    static let ink        = Color(hex: 0x1F3A5C)   // main text
    static let muted      = Color(hex: 0x5A7894)   // secondary text
    static let doneText   = Color(hex: 0x7F97AE)
    static let line       = Color(hex: 0xD6ECF6)
    static let badge      = Color(hex: 0xFF7A6B)
    static let shadow     = Color(hex: 0x2A6A8F, opacity: 0.13)

    // Pastel tiles behind icons
    static let tileBlue     = Color(hex: 0xDDF2FD)
    static let tileLavender = Color(hex: 0xEEE8FC)
    static let tileButter   = Color(hex: 0xFFF2D2)
    static let tileMint     = Color(hex: 0xE0F7EE)
    static let tileCoral    = Color(hex: 0xFFE7E1)
    static let tilePeri     = Color(hex: 0xE3E6FB)

    /// Poppins if you add it to the project (see README), otherwise the rounded system font.
    static func font(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        let name: String
        switch weight {
        case .black, .heavy: name = "Poppins-ExtraBold"
        case .bold: name = "Poppins-Bold"
        case .semibold: name = "Poppins-SemiBold"
        case .medium: name = "Poppins-Medium"
        default: name = "Poppins-Regular"
        }
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: weight, design: .rounded)
    }
}

extension View {
    /// White rounded card with a soft blue shadow.
    func card(radius: CGFloat = 24) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color.white)
                .shadow(color: Theme.shadow, radius: 12, x: 0, y: 6)
        )
    }
}
