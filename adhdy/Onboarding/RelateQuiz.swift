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
    /// A few words for the small card on "Goj's got you".
    var short: String
    var id: String { image }

    static let all: [RelateStatement] = [
        .init(image: "relate_chair", text: "My chair holds more clothes than my closet.",
              scene: "A woman holding a shirt beside a desk chair buried in clothes, the closet behind her nearly empty.",
              short: "The clothes chair"),
        .init(image: "relate_tabs", text: "I start one task and open twenty more.",
              scene: "A woman at a laptop, chin on her hand, with dozens of little windows floating around her head.",
              short: "Twenty open tabs"),
        .init(image: "relate_coffee", text: "I make coffee, then forget to drink it.",
              scene: "A woman pouring fresh coffee in a kitchen, with three forgotten cups on the counter in front, going cold.",
              short: "Cold coffee"),
        .init(image: "relate_doorway", text: "I walk into a room and forget why.",
              scene: "A woman stopped in a doorway with an empty thought bubble above her head.",
              short: "Why did I come in?"),
        .init(image: "relate_time", text: "Five minutes on my phone becomes five hours.",
              scene: "Someone on their phone while the clock behind them races ahead.",
              short: "Lost in my phone"),
        .init(image: "relate_hyperfocus", text: "I get so focused I forget to eat.",
              scene: "A woman building a tiny model room late at night, a plate of food untouched beside her.",
              short: "Forgetting to eat")
    ]

    /// The pictures that are not in the app yet. A statement without its picture is left out of
    /// the welcome (never an empty card); with none at all the two older screens show.
    static var missing: [String] { all.map(\.image).filter { UIImage(named: $0) == nil } }
    static var ready: [RelateStatement] { all.filter { UIImage(named: $0.image) != nil } }
}

/// One statement to answer Yes or No: the same title each time, then a white card with the
/// picture and the statement handwritten under it (the card's look after a reference the owner
/// sent: a white frame with a soft shadow; our colours and words).
struct RelateCardScreen: View {
    var statement: RelateStatement
    /// The question over the card (the first-habit cards ask their own).
    var title = "Do you relate to the\nstatement below?"
    var onAnswer: (Bool) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(Theme.font(26, .black))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel(title.replacingOccurrences(of: "\n", with: " "))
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

    /// A white photo card: the picture inset at the top, the statement handwritten under it
    /// (owner, 2026-12-11, from a reference: the words at the bottom of the card, in Caveat).
    private var card: some View {
        VStack(spacing: 0) {
            // Every card is the same size: a square for the picture; a narrower picture (the doorway)
            // sits in the middle of it on the pale blue. The whole picture always shows.
            Self.sky.opacity(0.45)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(statement.image)
                        .resizable()
                        .scaledToFit()
                        .accessibilityLabel(statement.scene)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text(BalancedLines.split(statement.text, maxPerLine: 26))
                .font(Theme.hand(30))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(-2)
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel(statement.text)
                .padding(.horizontal, 10)
                .padding(.top, 14)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, minHeight: 96)
        }
        .padding(12)
        // Pale periwinkle paper, not white on a white page (owner, 2026-12-11: "too white").
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Self.paper))
        .shadow(color: Color(hex: 0x3D5AD6).opacity(0.14), radius: 18, y: 10)
        .rotationEffect(.degrees(-1.5))
    }

    private static let paper = Color(hex: 0xE4EBFF)
    private static let sky = Color(hex: 0xDCE9FF)
}
