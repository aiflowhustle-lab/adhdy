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

    /// For the drawings with no coat pictures of their own.
    var tint: Color {
        switch self {
        case .white, .black: return .white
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

extension View {
    /// Tints a picture of Goj to the chosen coat.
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
