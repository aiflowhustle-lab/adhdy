import SwiftUI
import UIKit

// Color(hex:) lives in OnboardingTheme.swift.

/// Goj's palette: sky blue and white with pastel accents.
enum Theme {
    static let skyTop     = Color(hex: 0xD0FCFF)
    static let skyMid     = Color(hex: 0xE2FEFE)
    static let wallBottom = Color(hex: 0xF2FEFF)   // cloud house walls: skyTop -> wallBottom
    static let background = Color(hex: 0xF2FDFF)
    static let sky        = Color(hex: 0x3FA9F5)   // main accent
    static let skyLight   = Color(hex: 0x7CC6F2)
    static let link       = Color(hex: 0x1F6FB5)   // blue text on white
    static let skySoft    = Color(hex: 0xA9D4FF)
    static let edge       = skySoft                // solid light-blue edge under outlined pieces
    static let skyWash    = Color(hex: 0xE3F3FF)
    static let chipLine   = Color(hex: 0xCDE6F3)
    static let track      = Color(hex: 0xE6F4FB)
    static let ink        = Color(hex: 0x1F3A5C)   // main text
    static let muted      = Color(hex: 0x5A7894)   // secondary text
    static let doneText   = Color(hex: 0x7F97AE)
    static let line       = Color(hex: 0xD6ECF6)
    static let badge      = Color(hex: 0xFF7A6B)
    static let shadow     = Color(hex: 0x2A6A8F, opacity: 0.13)
    static let softShadow = Color(hex: 0x2A6A8F, opacity: 0.09)   // big soft card shadow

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
    /// Big white rounded card with a wide, very soft shadow. The main surface on every screen.
    func card(radius: CGFloat = 30) -> some View {
        softCard(radius: radius)
    }

    func softCard(radius: CGFloat = 30, fill: Color = .white) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(fill)
                .shadow(color: Theme.softShadow, radius: 18, x: 0, y: 8)
        )
    }
}

/// The page behind every screen: pale sky fading to near white.
struct GojPageBackground: View {
    var body: some View {
        LinearGradient(stops: [
            .init(color: Theme.skyTop, location: 0),
            .init(color: Theme.wallBottom, location: 0.45),
            .init(color: Theme.background, location: 1),
        ], startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
    }
}

// MARK: - Outline style

/// The drawn look from the cloud house: a navy border with a solid light-blue edge underneath (no blur).
enum OutlineStyle {
    case card       // task cards, sheets' cards
    case pill       // top-bar pills, drawer pill, chips
    case round      // round buttons (edge arrows, + button)
    case tag        // small name tags on room objects, "+5" chips
    case tile(CGFloat) // rounded square with a given corner radius (icon tiles, paw buttons)

    var border: CGFloat {
        switch self {
        case .card: return 2.5
        case .pill, .round, .tile: return 2.5
        case .tag: return 2
        }
    }

    var edgeOffset: CGFloat {
        switch self {
        case .card: return 5
        case .pill, .round, .tile: return 4
        case .tag: return 3
        }
    }

    var isSmall: Bool {
        switch self {
        case .card: return false
        default: return true
        }
    }

    var shape: AnyShape {
        switch self {
        case .card: return AnyShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        case .pill: return AnyShape(Capsule(style: .continuous))
        case .round: return AnyShape(Circle())
        case .tag: return AnyShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .tile(let r): return AnyShape(RoundedRectangle(cornerRadius: r, style: .continuous))
        }
    }
}

extension View {
    /// Soft surface for cards, pills, tags and round buttons: a solid fill and a soft shadow.
    /// (Was a navy border with a hard edge; changed to the soft style on 2026-12-06.)
    /// Pass `edge: false` for flat chips that sit inside a card.
    func outlined(_ style: OutlineStyle, fill: Color = .white, edge: Bool = true) -> some View {
        background(
            style.shape
                .fill(fill)
                .shadow(color: edge ? Theme.softShadow.opacity(style.isSmall ? 1.4 : 1) : .clear,
                        radius: style.isSmall ? 8 : 16, x: 0, y: style.isSmall ? 3 : 7)
        )
    }

    func outlinedCard(fill: Color = .white) -> some View { outlined(.card, fill: fill) }
    func outlinedPill(fill: Color = .white) -> some View { outlined(.pill, fill: fill) }
    func outlinedRound(fill: Color = .white) -> some View { outlined(.round, fill: fill) }
    func outlinedTag(fill: Color = .white, edge: Bool = true) -> some View { outlined(.tag, fill: fill, edge: edge) }
}
