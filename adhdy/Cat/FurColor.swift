import SwiftUI

/// Fur colors for the cat. `isPremium` colors unlock with the subscription (step 6).
enum FurColor: String, CaseIterable, Identifiable {
    case white, black, orange, grey, cream, pastelPink, pastelBlue

    var id: String { rawValue }

    var name: String {
        switch self {
        case .white: "White"
        case .black: "Black"
        case .orange: "Orange"
        case .grey: "Grey"
        case .cream: "Cream"
        case .pastelPink: "Pastel pink"
        case .pastelBlue: "Pastel blue"
        }
    }

    var isPremium: Bool {
        self == .pastelPink || self == .pastelBlue
    }

    var fur: Color {
        switch self {
        case .white: Color(white: 0.99)
        case .black: Color(red: 0.20, green: 0.20, blue: 0.24)
        case .orange: Color(red: 0.98, green: 0.69, blue: 0.40)
        case .grey: Color(red: 0.70, green: 0.72, blue: 0.76)
        case .cream: Color(red: 0.98, green: 0.92, blue: 0.80)
        case .pastelPink: Color(red: 1.00, green: 0.80, blue: 0.86)
        case .pastelBlue: Color(red: 0.78, green: 0.87, blue: 1.00)
        }
    }

    /// Outline and inner-ear shade, a bit darker than the fur.
    var outline: Color {
        switch self {
        case .black: Color(red: 0.08, green: 0.08, blue: 0.10)
        default: Theme.ink.opacity(0.85)
        }
    }

    var innerEar: Color {
        switch self {
        case .black: Color(red: 0.45, green: 0.35, blue: 0.40)
        default: Color(red: 1.00, green: 0.76, blue: 0.78)
        }
    }

    /// Lenses would vanish on black fur, so use a lighter frame there.
    var glassesFrame: Color {
        self == .black ? Color(white: 0.85) : Color(red: 0.10, green: 0.10, blue: 0.14)
    }
}
