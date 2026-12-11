import SwiftUI
import UIKit

/// One "Do you relate?" statement with its picture (owner, 2026-12-11). The quiz is driven by
/// `RelateStatement.all`: add, remove or reorder lines there and nothing else changes.
struct RelateStatement: Identifiable, Equatable {
    /// The picture's name in the asset catalogue; also the key the answer is saved under.
    var image: String
    var text: String
    /// What the picture shows, for VoiceOver (the pictures have no words in them).
    var scene: String
    var id: String { image }

    static let all: [RelateStatement] = [
        .init(image: "relate_chair", text: "My chair holds more clothes than my closet.",
              scene: "A woman holding a shirt beside a desk chair buried in clothes, the closet behind her nearly empty."),
        .init(image: "relate_tabs", text: "I start one task and open twenty more.",
              scene: "A woman at a laptop, chin on her hand, with dozens of little windows floating around her head."),
        .init(image: "relate_coffee", text: "I make coffee, then forget to drink it.",
              scene: "A woman pouring fresh coffee in a kitchen, with three forgotten cups on the counter in front, going cold."),
        .init(image: "relate_doorway", text: "I walk into a room and forget why.",
              scene: "A woman stopped in a doorway with an empty thought bubble above her head."),
        .init(image: "relate_time", text: "Five minutes on my phone becomes five hours.",
              scene: "Someone on their phone while the clock behind them races ahead."),
        .init(image: "relate_hyperfocus", text: "I get so focused I forget to eat.",
              scene: "A woman building a tiny model room late at night, a plate of food untouched beside her.")
    ]

    /// The pictures that are not in the app yet. A statement without its picture is left out of
    /// the welcome (never an empty card); with none at all the two older screens show.
    static var missing: [String] { all.map(\.image).filter { UIImage(named: $0) == nil } }
    static var ready: [RelateStatement] { all.filter { UIImage(named: $0.image) != nil } }
}

/// One statement to answer Yes or No: the same title each time, then a white card with the
/// statement on pale blue and the picture under it (the card's look after a reference the owner
/// sent: a white frame with a soft shadow; our colours and words).
struct RelateCardScreen: View {
    var statement: RelateStatement
    var onAnswer: (Bool) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text("Do you relate to the\nstatement below?")
                .font(Theme.font(26, .black))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel("Do you relate to the statement below?")
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 64)
                .padding(.horizontal, 24)

            card
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .frame(maxHeight: .infinity)

            YesNoButtons(no: "No", yes: "Yes", onAnswer: onAnswer)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
    }

    private var card: some View {
        VStack(spacing: 0) {
            Text(BalancedLines.split(statement.text, maxPerLine: 26))
                .font(Theme.font(20, .heavy))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.75)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel(statement.text)
                .padding(.horizontal, 18)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, minHeight: 92)
                .background(Self.sky)
            // The whole picture always shows: it shrinks to fit a short phone, never crops.
            // Every card is the same size: a square for the picture; a narrower picture (the doorway)
            // sits in the middle of it on the pale blue.
            Self.sky.opacity(0.45)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(statement.image)
                        .resizable()
                        .scaledToFit()
                        .accessibilityLabel(statement.scene)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).strokeBorder(Color(hex: 0xEBEDF2), lineWidth: 1.5))
        .shadow(color: Color(hex: 0x3D5AD6).opacity(0.14), radius: 22, y: 12)
    }

    private static let sky = Color(hex: 0xDCE9FF)
}
