import SwiftUI

/// The colour of Goj's fur (owner, 2026-12-10: "the way you can choose different colours").
/// The art is not redrawn: every picture of him is multiplied by a pale colour, so white fur
/// takes the colour and the black outlines stay black. Snow is the cat as drawn.
enum GojCoat: String, CaseIterable, Identifiable {
    case snow, peach, pink, lilac, sky, mint, grey
    var id: String { rawValue }

    static let key = "goj.coat"

    var name: String {
        switch self {
        case .snow: return "Snow"
        case .peach: return "Peach"
        case .pink: return "Pink"
        case .lilac: return "Lilac"
        case .sky: return "Sky"
        case .mint: return "Mint"
        case .grey: return "Grey"
        }
    }

    var color: Color {
        switch self {
        case .snow: return .white
        case .peach: return Color(hex: 0xFFDCC4)
        case .pink: return Color(hex: 0xFFD0E0)
        case .lilac: return Color(hex: 0xE2D6FF)
        case .sky: return Color(hex: 0xCDE6FF)
        case .mint: return Color(hex: 0xCDF3DF)
        case .grey: return Color(hex: 0xD6DAE6)
        }
    }

    /// The saved coat, read straight from the defaults (the rigs redraw every frame, so they follow it live).
    static var current: GojCoat {
        GojCoat(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .snow
    }
}

private struct CoatTint: ViewModifier {
    @AppStorage(GojCoat.key) private var raw = GojCoat.snow.rawValue
    func body(content: Content) -> some View {
        content.colorMultiply((GojCoat(rawValue: raw) ?? .snow).color)
    }
}

extension View {
    /// Tints a picture of Goj to the chosen coat.
    func gojCoat() -> some View { modifier(CoatTint()) }
}

/// A row of round swatches to pick his coat (the welcome and Me).
struct CoatPicker: View {
    @AppStorage(GojCoat.key) private var raw = GojCoat.snow.rawValue
    var size: CGFloat = 40
    var onPick: () -> Void = {}

    var body: some View {
        HStack(spacing: size * 0.22) {
            ForEach(GojCoat.allCases) { coat in
                let on = coat.rawValue == raw
                Button {
                    Haptics.tap()
                    raw = coat.rawValue
                    onPick()
                } label: {
                    Circle()
                        .fill(coat.color)
                        .frame(width: size, height: size)
                        .overlay(Circle().strokeBorder(Color(hex: 0xC9D3FA), lineWidth: 1.5))
                        .padding(4)
                        .overlay(Circle().strokeBorder(Theme.action, lineWidth: on ? 3 : 0))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(coat.name)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}
