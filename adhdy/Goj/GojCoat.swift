import SwiftUI

/// Goj's coat (owner, 2026-12-10): white, black, orange, grey or pink. Home's Goj (`GojHomeRig`)
/// has real pictures for each (`design/goj-coats/`, made by the owner with Claude). The other
/// drawings of him (wheel cat, quiz cat, peeks, moments) have none yet: they take a plain tint
/// for orange, grey and pink and stay white for black, where a tint would swallow the outlines.
enum GojCoat: String, CaseIterable, Identifiable {
    case white, black, orange, grey, pink
    var id: String { rawValue }

    static let key = "goj.coat"

    var name: String { rawValue.capitalized }

    /// Added to a fur part's name: `HomeRigTail` + `Black`. White is the part as first drawn.
    var suffix: String { self == .white ? "" : name }

    /// The picture on his button in the picker.
    var button: String { "Coat" + name }

    /// Dark and mid coats use the eyes and mouths drawn with light lines.
    var lightFace: Bool { self == .black || self == .orange || self == .grey }

    /// The pale panel behind him on his card in the welcome.
    var card: Color {
        switch self {
        case .white: return Color(hex: 0xEEF1FB)
        case .black: return Color(hex: 0xE3E5EE)
        case .orange: return Color(hex: 0xFFEBD6)
        case .grey: return Color(hex: 0xE8EBF1)
        case .pink: return Color(hex: 0xFFE6EE)
        }
    }

    /// For the drawings with no coat pictures of their own.
    var tint: Color {
        switch self {
        case .white: return .white
        // A dark slate: multiplied in, white fur turns near the black coat's colour and the
        // black outlines still read (owner, 2026-12-11: every coat on the clipboard cat too).
        case .black: return Color(hex: 0x565864)
        case .orange: return Color(hex: 0xF9BE86)
        case .grey: return Color(hex: 0xBCC3D3)
        case .pink: return Color(hex: 0xFFD3E1)
        }
    }

    /// The saved coat, read straight from the defaults (the rigs redraw every frame, so they follow it live).
    static var current: GojCoat {
        GojCoat(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .white
    }
}

private struct CoatTint: ViewModifier {
    @AppStorage(GojCoat.key) private var raw = GojCoat.white.rawValue
    func body(content: Content) -> some View {
        content.colorMultiply((GojCoat(rawValue: raw) ?? .white).tint)
    }
}

extension GojCoat {
    /// Whole pictures of him that exist once per coat (owner's second set, 2026-12-10,
    /// `design/goj-coats/pack21/`; the two `GojHome` ones are put together from the coat parts).
    static let drawn: Set<String> = ["GojPeek", "GojPeekOpen", "GojPeekWave", "GojPeekCheer", "GojHead", "PoseWave",
                                     "CatPeek", "PeekBlink", "PeekBlush", "PeekBlushBlink", "GojHomeIdle", "GojHomeProud"]
}

/// A picture of Goj in the chosen coat: its own coat picture where one was drawn, else the white
/// picture with a plain tint. Resizable; add `scaledToFit()` and a frame.
struct CoatImage: View {
    @AppStorage(GojCoat.key) private var raw = GojCoat.white.rawValue
    var name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        let coat = GojCoat(rawValue: raw) ?? .white
        if GojCoat.drawn.contains(name) {
            Image(name + coat.suffix).resizable()
        } else {
            Image(name).resizable().colorMultiply(coat.tint)
        }
    }
}

extension View {
    /// Tints a picture of Goj to the chosen coat (for the drawings with no coat pictures).
    func gojCoat() -> some View { modifier(CoatTint()) }
}

/// His five heads in a row, to pick a coat (the welcome and Me).
struct CoatPicker: View {
    @AppStorage(GojCoat.key) private var raw = GojCoat.white.rawValue
    var size: CGFloat = 54
    var onPick: () -> Void = {}

    var body: some View {
        HStack(spacing: size * 0.14) {
            ForEach(GojCoat.allCases) { coat in
                let on = coat.rawValue == raw || (coat == .white && GojCoat(rawValue: raw) == nil)
                Button {
                    Haptics.tap()
                    raw = coat.rawValue
                    onPick()
                } label: {
                    Image(coat.button).resizable().scaledToFit()
                        .frame(width: size, height: size)
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                            .fill(on ? Theme.periWash : Color.clear))
                        .overlay(RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                            .strokeBorder(Theme.action, lineWidth: on ? 3 : 0))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(coat.name)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}
