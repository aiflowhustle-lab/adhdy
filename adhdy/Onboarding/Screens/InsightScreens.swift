import SwiftUI

// MARK: - Interstitial: interest-based brain

/// Education, not a medical claim: framed as what many people with ADHD describe.
struct InterestBrainScreen: View {
    var name: String
    var onContinue: () -> Void

    private struct Fuel: Identifiable {
        let id = UUID()
        let emoji: String
        let title: String
        let detail: String
        let color: Color
    }

    private let fuels: [Fuel] = [
        Fuel(emoji: "💛", title: "Interest", detail: "Tasks you care about", color: GojoColor.butter),
        Fuel(emoji: "✨", title: "Novelty", detail: "Something new or different", color: GojoColor.sky),
        Fuel(emoji: "🎯", title: "Challenge", detail: "A game or a goal to beat", color: GojoColor.mint),
        Fuel(emoji: "⏰", title: "Urgency", detail: "A (friendly) deadline", color: GojoColor.blush)
    ]

    var body: some View {
        ScreenScaffold(
            joMood: .proud,
            joLine: "Quick truth bomb, \(name):",
            title: "You're not lazy.\nYour brain just runs on different fuel.",
            subtitle: "Many people with ADHD find “I should” does very little, but these four get them moving. adhdy uses all of them."
        ) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(fuels) { fuel in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(fuel.emoji).font(.system(size: 32))
                        Text(fuel.title)
                            .font(GojoFont.title(18))
                            .foregroundStyle(GojoColor.ink)
                        Text(fuel.detail)
                            .font(GojoFont.caption(14))
                            .foregroundStyle(GojoColor.inkSoft)
                    }
                    .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(fuel.color.opacity(0.3))
                    )
                }
            }
        } bottom: {
            PrimaryButton(title: "That's so me", action: onContinue)
        }
    }
}

// MARK: - Interstitial: no streak shame

struct NoShameScreen: View {
    var onContinue: () -> Void

    // A week with a missed day that still counts as progress.
    private let week: [(day: String, done: Bool)] = [
        ("M", true), ("T", true), ("W", false), ("T", true), ("F", true), ("S", true), ("S", false)
    ]

    var body: some View {
        ScreenScaffold(
            joMood: .happy,
            joLine: "This one's important.",
            title: "Missed a day?\nNothing breaks.",
            subtitle: "Most habit apps reset you to zero. adhdy counts comebacks, so your progress never disappears."
        ) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, item in
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(item.done ? GojoColor.mint : Color.white)
                                    .overlay(Circle().strokeBorder(GojoColor.line, lineWidth: item.done ? 0 : 2))
                                Image(systemName: item.done ? "checkmark" : "moon.zzz.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(item.done ? .white : GojoColor.inkSoft.opacity(0.6))
                            }
                            .frame(width: 38, height: 38)
                            Text(item.day)
                                .font(GojoFont.caption(13))
                                .foregroundStyle(GojoColor.inkSoft)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                HStack(spacing: 14) {
                    Text("🔁").font(.system(size: 34))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("5 wins this week")
                            .font(GojoFont.title(20))
                            .foregroundStyle(GojoColor.ink)
                        Text("+1 comeback bonus for Thursday 🪙")
                            .font(GojoFont.body(15))
                            .foregroundStyle(GojoColor.orangeDeep)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(GojoColor.butter.opacity(0.35)))
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white))
        } bottom: {
            PrimaryButton(title: "Finally", action: onContinue)
        }
    }
}

// MARK: - Pick your chaos (swipe cards)

struct PickYourChaosScreen: View {
    @Binding var answers: [String: Bool]
    var onFinished: () -> Void

    private let cards = Options.chaosStatements
    @State private var index = 0
    @State private var drag: CGSize = .zero

    var body: some View {
        ScreenScaffold(
            joMood: .curious,
            joLine: "Swipe right if it's you, left if not.",
            title: "Pick your chaos",
            subtitle: "\(min(index + 1, cards.count)) of \(cards.count)"
        ) {
            ZStack {
                ForEach(Array(cards.enumerated()).reversed(), id: \.element.id) { i, card in
                    if i >= index && i < index + 3 {
                        chaosCard(card, depth: i - index)
                    }
                }
            }
            .frame(height: 320)
            .frame(maxWidth: .infinity)
        } bottom: {
            HStack(spacing: 12) {
                answerButton(title: "Not me", emoji: "🙅", isYes: false)
                answerButton(title: "So me", emoji: "🙋", isYes: true)
            }
        }
    }

    @ViewBuilder
    private func chaosCard(_ card: Option, depth: Int) -> some View {
        let isTop = depth == 0
        VStack(spacing: 20) {
            Text(card.emoji).font(.system(size: 64))
            Text(card.title)
                .font(GojoFont.title(24))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
        )
        .overlay(alignment: .top) {
            if isTop { swipeHint }
        }
        .scaleEffect(1 - CGFloat(depth) * 0.05)
        .offset(y: CGFloat(depth) * 14)
        .offset(isTop ? drag : .zero)
        .rotationEffect(.degrees(isTop ? Double(drag.width / 18) : 0))
        .gesture(
            DragGesture()
                .onChanged { if isTop { drag = $0.translation } }
                .onEnded { value in
                    guard isTop else { return }
                    if value.translation.width > 110 { decide(true) }
                    else if value.translation.width < -110 { decide(false) }
                    else { withAnimation(.spring()) { drag = .zero } }
                }
        )
    }

    private var swipeHint: some View {
        HStack {
            Text("NOT ME")
                .opacity(drag.width < -20 ? 1 : 0)
            Spacer()
            Text("SO ME")
                .opacity(drag.width > 20 ? 1 : 0)
        }
        .font(GojoFont.title(16))
        .foregroundStyle(drag.width > 0 ? GojoColor.mint : GojoColor.orangeDeep)
        .padding(20)
    }

    private func answerButton(title: String, emoji: String, isYes: Bool) -> some View {
        Button {
            Haptics.tap()
            decide(isYes)
        } label: {
            HStack(spacing: 8) {
                Text(emoji)
                Text(title)
            }
            .font(GojoFont.title(18))
            .foregroundStyle(isYes ? .white : GojoColor.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(Capsule().fill(isYes ? GojoColor.ink : Color.white))
            .overlay(Capsule().strokeBorder(GojoColor.ink, lineWidth: isYes ? 0 : 2))
        }
        .buttonStyle(PressableStyle())
        .disabled(index >= cards.count)
    }

    private func decide(_ isYes: Bool) {
        guard index < cards.count else { return }
        answers[cards[index].id] = isYes
        withAnimation(.easeIn(duration: 0.25)) {
            drag = CGSize(width: isYes ? 500 : -500, height: 40)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            drag = .zero
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { index += 1 }
            if index >= cards.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onFinished() }
            }
        }
    }
}
