import SwiftUI

/// Colors and fonts for the whole app. Pale cyan brand, soft pastel accents, navy text.
enum Theme {
    static let background = Color(red: 0.86, green: 0.96, blue: 0.98)   // pale cyan
    static let card = Color.white
    static let ink = Color(red: 0.15, green: 0.24, blue: 0.38)          // dark navy
    static let inkSoft = Color(red: 0.15, green: 0.24, blue: 0.38).opacity(0.6)
    static let peach = Color(red: 1.00, green: 0.82, blue: 0.74)
    static let lavender = Color(red: 0.84, green: 0.80, blue: 0.98)
    static let mint = Color(red: 0.78, green: 0.95, blue: 0.86)

    static let corner: CGFloat = 24

    static func title(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func body(_ size: CGFloat = 17) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }
}

/// A big, friendly, full-width button. One main action per screen.
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(18).weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(color, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

extension View {
    /// White rounded card used across the app.
    func card() -> some View {
        self
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }
}
