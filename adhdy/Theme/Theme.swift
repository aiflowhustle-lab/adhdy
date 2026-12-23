import SwiftUI
import CoreText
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
    static let ink        = Color(hex: 0x142B4D)   // main text (navy)
    static let inkSlate   = Color(hex: 0x2F3550)   // ink slate: Mei's intro title and line (owner, 2026-12-18)
    static let muted      = Color(hex: 0x5A7894)   // secondary text (4.6:1 on white)
    static let doneText   = Color(hex: 0x6E86A0)
    static let line       = Color(hex: 0xD6ECF6)
    static let badge      = Color(hex: 0xFF7A6B)
    static let shadow     = Color(hex: 0x2A6A8F, opacity: 0.13)
    static let softShadow = Color(hex: 0x2F8FE0, opacity: 0.07)   // card shadow: radius 15, y 10

    // Polished soft style (design pack, 2026-12-06)
    static let pageTop     = Color(hex: 0xBEE6FF)
    static let pageMid     = Color(hex: 0xDCF1FF)
    static let pageLow     = Color(hex: 0xEDF5FC)
    static let pageBottom  = Color(hex: 0xF1F4F9)
    static let accentTop   = Color(hex: 0x5BB8F7)
    static let accentBottom = Color(hex: 0x2F8FE0)
    static let accentRing  = Color(hex: 0x7CC6F2)    // inner ring on the "up next" row
    static let rowFill     = Color(hex: 0xF5F9FD)    // rows inside sheets and cards
    static let secondaryFill = Color(hex: 0xEEF3F8)  // secondary buttons
    static let tabTile     = Color(hex: 0xE6F4FF)    // selected tab tile
    static let tabOff      = Color(hex: 0xA3B1C2)    // unselected tab label
    static let accent = LinearGradient(colors: [accentTop, accentBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let accentBar = LinearGradient(colors: [accentTop, accentBottom], startPoint: .leading, endPoint: .trailing)

    // Periwinkle system (owner, 2026-12-07): bold periwinkle page so white cards and white Goj pop.
    // One accent for buttons and progress, one for paws, green for done, pink only in small accents.
    static let peri       = Color(hex: 0x6C8CF5)    // page background (Home, Chore Wheel)
    static let periLight  = Color(hex: 0x86A2F8)    // top of the page gradient
    static let periWash   = Color(hex: 0xE8EDFE)    // pale tiles on white (avatar, gift, tab)
    static let periShadow = Color(hex: 0x2F45A8, opacity: 0.22)  // card shadow on periwinkle
    static let periInset  = Color(hex: 0x3F5BD0, opacity: 0.66)  // pressed-in rows on periwinkle: white words on it are 4.5:1
    /// Pills and round buttons on periwinkle, always with `ink` on them: white on a pale pill was 2.5:1 (2026-12-23).
    static let pill       = Color.white.opacity(0.8)
    /// Filled pieces on Me (tabs, notebook footers, the clip): a lighter, brighter periwinkle than
    /// `action`, which read as heavy there. White text on it must be 14 pt bold or bigger (3.3:1 at the top).
    static let periSoft = LinearGradient(colors: [Color(hex: 0x6B86F6), Color(hex: 0x5B74F0)], startPoint: .top, endPoint: .bottom)
    static let action     = Color(hex: 0x4F6FE8)    // buttons, progress, selected (owner, 2026-12-21: 0x3D5AD6 was too dark; white text 4.4:1, so keep it heavy)
    static let quietIcon  = Color(hex: 0x8EA2F2)    // small row icons beside a label, so only the picked choice is strong
    static let paw        = Color(hex: 0xFFB43C)    // paws only
    static let doneGreen  = Color(hex: 0x2FBF71)    // ticked check
    static let checkWell  = Color(hex: 0xE2E7F8)    // empty check, pressed in

    // Type scale: titles 34, card values 26, labels 16, captions 13.
    static let titleSize: CGFloat = 34
    static let valueSize: CGFloat = 26
    static let labelSize: CGFloat = 16
    static let captionSize: CGFloat = 13

    // Pastel tiles behind icons
    static let tileBlue     = Color(hex: 0xDDF2FD)
    static let tileLavender = Color(hex: 0xEEE8FC)
    static let tileButter   = Color(hex: 0xFFF2D2)
    static let tileMint     = Color(hex: 0xE0F7EE)
    static let tileCoral    = Color(hex: 0xFFE7E1)
    static let tilePeri     = Color(hex: 0xE3E6FB)

    /// Nunito, the app's main font (bundled in Theme/Fonts, registered at launch).
    /// Falls back to the rounded system font if a face is missing.
    /// Scales with Dynamic Type. Pass `scales: false` where the size already comes from `@ScaledMetric`
    /// or the layout can't grow (tab bar labels).
    private static var ready: Set<String> = []

    static func font(_ size: CGFloat, _ weight: Font.Weight = .bold, scales: Bool = true) -> Font {
        let name = nunitoName(weight)
        if ready.contains(name) || UIFont(name: name, size: size) != nil {
            ready.insert(name)          // asked hundreds of times per screen: look each face up once
            return scales ? .custom(name, size: size, relativeTo: textStyle(for: size)) : .custom(name, fixedSize: size)
        }
        let scaled = scales ? UIFontMetrics(forTextStyle: uiTextStyle(for: size)).scaledValue(for: size) : size
        return .system(size: scaled, weight: weight, design: .rounded)
    }

    private static func textStyle(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case 30...: return .largeTitle
        case 24..<30: return .title
        case 20..<24: return .title3
        case 17..<20: return .body
        case 15..<17: return .subheadline
        case 13..<15: return .footnote
        default: return .caption
        }
    }

    private static func uiTextStyle(for size: CGFloat) -> UIFont.TextStyle {
        switch size {
        case 30...: return .largeTitle
        case 24..<30: return .title1
        case 20..<24: return .title3
        case 17..<20: return .body
        case 15..<17: return .subheadline
        case 13..<15: return .footnote
        default: return .caption1
        }
    }

    static func nunitoName(_ weight: Font.Weight) -> String {
        switch weight {
        case .black: return "Nunito-Black"
        case .heavy: return "Nunito-ExtraBold"
        case .bold: return "Nunito-Bold"
        case .semibold: return "Nunito-SemiBold"
        case .medium: return "Nunito-Medium"
        default: return "Nunito-Regular"
        }
    }

    /// Registers the bundled Nunito files once, so no Info.plist entry is needed.
    static func registerFonts() {
        for face in ["Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"] {
            guard UIFont(name: "Nunito-\(face)", size: 12) == nil,
                  let url = Bundle.main.url(forResource: "Nunito-\(face)", withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        // Caveat (owner's pick for handwritten lines, 2026-12-11; OFL licence beside the files).
        for face in ["Caveat-Bold"] {
            guard UIFont(name: face, size: 12) == nil,
                  let url = Bundle.main.url(forResource: face, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// Caveat, the handwritten face, for a line written on a card. Falls back to the usual font.
    static func hand(_ size: CGFloat, relativeTo style: Font.TextStyle = .title2) -> Font {
        UIFont(name: "Caveat-Bold", size: size) != nil
            ? .custom("Caveat-Bold", size: size, relativeTo: style)
            : font(size, .heavy)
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
                .shadow(color: Theme.softShadow, radius: 15, x: 0, y: 10)
        )
    }

    /// A row inside a card or sheet: pale fill, radius 24.
    func rowFill(radius: CGFloat = 24) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Theme.rowFill))
    }

    /// Glass pill over art: white at 86% on a background blur, soft shadow.
    func glass<S: Shape>(_ shape: S) -> some View {
        background(
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(Color.white.opacity(0.86))
            }
            .compositingGroup()
            .shadow(color: Theme.accentBottom.opacity(0.12), radius: 12, x: 0, y: 6)
        )
    }

    func glassPill() -> some View { glass(Capsule(style: .continuous)) }
    func glassRound(_ r: CGFloat = 22) -> some View { glass(RoundedRectangle(cornerRadius: r, style: .continuous)) }
}

/// A glossy icon from the asset catalog (`glossy-<name>`), square.
struct GlossyIcon: View {
    var name: String
    var size: CGFloat = 26
    var body: some View {
        Image(name.hasPrefix("glossy-") || name.hasPrefix("tab-") ? name : "glossy-\(name)")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// The page behind every screen: pale sky fading to near white.
struct GojPageBackground: View {
    var body: some View {
        LinearGradient(stops: [
            .init(color: Theme.pageTop, location: 0),
            .init(color: Theme.pageMid, location: 0.26),
            .init(color: Theme.pageLow, location: 0.52),
            .init(color: Theme.pageBottom, location: 1),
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
