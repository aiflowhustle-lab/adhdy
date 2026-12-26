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
/// The cards are a stack (2026-12-22): the next one waits underneath, an answer throws the top one
/// off (Yes to the right, No to the left) and it can be swiped too. No Mei on this page (owner, same day).
struct RelateCardScreen: View {
    var statement: RelateStatement
    /// The card under it, if there is one.
    var after: RelateStatement? = nil
    /// The question over the card (the first-habit cards ask their own).
    var title = "Do you relate to the\nstatement below?"
    var onAnswer: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where the top card is dragged or thrown. Kept with its card's id, so the next one starts at rest.
    @State private var thrown: (id: String, by: CGSize) = ("", .zero)
    @State private var answered = ""
    @State private var past = false                 // the drag is far enough to count

    private var by: CGSize { thrown.id == statement.id ? thrown.by : .zero }
    /// How far the top card is on its way out, 0...1: the one under it comes up by as much.
    private var gone: Double { min(1, abs(by.width) / 260) }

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

            ZStack {
                ForEach([statement] + (after.map { [$0] } ?? [])) { s in
                    let top = s.id == statement.id
                    card(s)
                        .overlay(alignment: .top) { if top { verdict } }
                        .rotationEffect(.degrees(top ? -1.5 + by.width / 20 : 3.4 - 4.9 * gone), anchor: top ? .bottom : .center)
                        .scaleEffect(top ? 1 : 0.93 + 0.07 * gone)
                        .offset(x: top ? by.width : 0, y: top ? by.height : 20 * (1 - gone))
                        .zIndex(top ? 1 : 0)
                        .allowsHitTesting(top)
                        .accessibilityHidden(!top)
                        // Going back, the earlier card slides in again from the side it left by.
                        .transition(.asymmetric(insertion: top ? .offset(x: -460).combined(with: .opacity) : .opacity,
                                                removal: .opacity))
                }
            }
            .gesture(swipe)
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .frame(maxHeight: .infinity)

            YesNoButtons(no: "No", yes: "Yes", onAnswer: answer)
                .background(alignment: .init(horizontal: .trailing, vertical: .center)) {
                    if !reduceMotion { PlanWarmUp().padding(.trailing, 60) }      // unseen behind Yes
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
        // Coming back to a card later, it can be answered again. Only once another card is on top:
        // after the last one the page leaves, and a card put back then was seen jumping in again.
        .onChange(of: statement.id) { answered = ""; thrown = ("", .zero) }
        .filmed { n in answer(n != 3) }
    }

    /// "Yes" or "No" on the card while it is dragged that way.
    @ViewBuilder private var verdict: some View {
        let k = min(1, max(0, (abs(by.width) - 20) / 70))
        if k > 0 {
            let yes = by.width > 0
            Text(yes ? "Yes" : "No")
                .font(Theme.font(22, .black, scales: false))
                .foregroundStyle(yes ? .white : GojoColor.ink)
                .padding(.horizontal, 22)
                .frame(height: 46)
                .background(Capsule().fill(yes ? GojoColor.orange : .white))
                .scaleEffect(0.7 + 0.3 * k)
                .opacity(k)
                .padding(.top, 30)
                .accessibilityHidden(true)
        }
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { g in
                guard answered != statement.id else { return }
                thrown = (statement.id, CGSize(width: g.translation.width, height: g.translation.height * 0.25))
                let far = abs(g.translation.width) > 110
                if far != past { past = far; if far { Haptics.typeTick() } }
            }
            .onEnded { g in
                guard answered != statement.id else { return }
                past = false
                let end = g.predictedEndTranslation.width
                if abs(g.translation.width) > 110 || (abs(end) > 280 && abs(g.translation.width) > 40) {
                    answer(g.translation.width > 0)
                } else {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { thrown = (statement.id, .zero) }
                }
            }
    }

    private func answer(_ yes: Bool) {
        guard answered != statement.id else { return }
        answered = statement.id
        if reduceMotion { done(yes); return }
        if thrown.id != statement.id { thrown = (statement.id, .zero) }
        withAnimation(.easeIn(duration: 0.26)) {
            thrown.by = CGSize(width: yes ? 520 : -520, height: thrown.by.height - 30)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.27) { done(yes) }
    }

    private func done(_ yes: Bool) { onAnswer(yes) }

    /// A white photo card: the picture inset at the top, the statement handwritten under it
    /// (owner, 2026-12-11, from a reference: the words at the bottom of the card, in Caveat).
    private func card(_ statement: RelateStatement) -> some View {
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
            // A space at both ends of a line: Caveat leans out of its box, and the "d" of "and" was cut.
            Text(BalancedLines.split(statement.text, maxPerLine: 26)
                .split(separator: "\n").map { "\u{00A0}\($0)\u{00A0}" }.joined(separator: "\n"))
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
        .shadow(color: Theme.action.opacity(0.14), radius: 18, y: 10)
    }

    private static let paper = Color(hex: 0xE4EBFF)
    private static let sky = Color(hex: 0xDCE9FF)
}
