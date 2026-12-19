import SwiftUI

/// Standard layout for the non-quiz screens: title on top, content, button pinned at the bottom.
struct StoryLayout<Content: View, Bottom: View>: View {
    var title: String
    var titleColor: Color = GojoColor.ink
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    Text(BalancedLines.split(title, maxPerLine: 23))
                        .font(GojoFont.display(28))
                        .accessibilityLabel(title)
                        .foregroundStyle(titleColor)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    content
                }
                .padding(.horizontal, 24)
                .padding(.top, 64)
                .padding(.bottom, 16)
            }
            bottom
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
    }
}

extension StoryLayout where Bottom == PrimaryButton {
    init(title: String, onNext: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
        self.bottom = PrimaryButton(title: "Continue", action: onNext)
    }
}

// MARK: - How adhdy works (no made-up stats)

// MARK: - Small steps chart (an illustration, not data)

// MARK: - Do you relate?

struct RelateScreen: View {
    var text: String
    var image: String
    var tint: Color
    var onAnswer: (Bool) -> Void

    var body: some View {
        StoryLayout(title: "Does this sound like you?") {
            VStack(spacing: 0) {
                Text(text)
                    .font(GojoFont.title(20))
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(22)
                Image(image)
                    .resizable()
                    .scaledToFit()
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
            .background(tint)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        } bottom: {
            YesNoButtons(no: "No", yes: "Yes", onAnswer: onAnswer)
        }
    }
}

struct YesNoButtons: View {
    var no: String
    var yes: String
    var onAnswer: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button { Haptics.tap(); onAnswer(false) } label: {
                Text(no)
                    .font(Theme.font(18, .heavy, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(ChunkyCard(fill: .white, edge: GojoColor.line, radius: 20))
                    .padding(.bottom, 3)
            }
            Button { Haptics.tap(); onAnswer(true) } label: {
                Text(yes)
                    .font(Theme.font(18, .heavy, scales: false))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(ChunkyCard(fill: GojoColor.orange, edge: GojoColor.buttonEdge, radius: 20))
                    .padding(.bottom, 3)
            }
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Here for you

struct HereForYouScreen: View {
    /// The statements the person said Yes to in "Do you relate?" (owner, 2026-12-11): up to four
    /// of them are the cards. With none, the four older cards show.
    var relate: [RelateStatement] = []
    var onNext: () -> Void
    @State private var shown = false

    private var cards: [(String, String, Color)] {
        let tints = [GojoColor.hereBrown, GojoColor.hereNavy, GojoColor.hereOlive, GojoColor.herePurple]
        let picked = relate.prefix(4)
        if picked.isEmpty { return older }
        return picked.enumerated().map { ($1.image, $1.short, tints[$0 % tints.count]) }
    }

    private let older: [(String, String, Color)] = [
        ("journey_anxious", "Feeling scattered", GojoColor.hereBrown),
        ("journey_notime", "Never enough time", GojoColor.hereNavy),
        ("journey_distracted", "Easily distracted", GojoColor.hereOlive),
        ("journey_late_night", "Can't switch off", GojoColor.herePurple)
    ]

    var body: some View {
        if relate.isEmpty {
            // Nobody said Yes (review, 2026-12-19): no cards the person never picked, just Mei.
            StoryLayout(title: "\(MeiName.shown)'s got you.", onNext: onNext) {
                VStack(spacing: 18) {
                    GojHomeRig(act: .wave, autoBlink: true)
                        .frame(width: 190, height: 201)
                        .padding(.top, 30)
                        .accessibilityHidden(true)
                    Text("Every brain is different. Let's start simple.")
                        .font(GojoFont.body(19))
                        .foregroundStyle(GojoColor.inkSoft)
                        .multilineTextAlignment(.center)
                }
            }
        } else {
            cardsView
        }
    }

    private var cardsView: some View {
        StoryLayout(title: "\(MeiName.shown)'s got you. Let's make it easier.", onNext: onNext) {
            let cards = self.cards
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: cards.count == 1 ? 1 : 2), spacing: 14) {
                ForEach(cards.indices, id: \.self) { n in
                    let card = cards[n]
                    VStack(spacing: 0) {
                        // Cropped from the top (owner, 2026-12-11): the top of the picture, such
                        // as a thought bubble, always shows and the bottom is what gets cut.
                        Color.clear
                            .frame(height: cards.count == 1 ? 220 : 130)
                            .frame(maxWidth: .infinity)
                            .overlay(alignment: .top) {
                                Image(card.0)
                                    .resizable()
                                    .scaledToFill()
                            }
                            .clipped()
                            .accessibilityHidden(true)
                        Text(card.1)
                            .font(GojoFont.title(15))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 10)
                    }
                    .frame(maxWidth: .infinity)
                    .background(card.2)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .scaleEffect(shown ? 1 : 0.9)
                    .opacity(shown ? 1 : 0)
                    .animation(.spring(response: 0.45, dampingFraction: 0.75).delay(Double(n) * 0.12), value: shown)
                }
            }
            JoSays(mood: .happy, text: "You're not lazy. Your brain just needs a different setup.")
        }
        .onAppear { shown = true }
    }
}

// MARK: - Benefits

// MARK: - Made for ADHD brains (no medical claims)

// MARK: - Do you want…?

// MARK: - Celebration (auto-advances)

struct CelebrateScreen: View {
    var title: String
    var big: String?
    var onNext: () -> Void

    var body: some View {
        Button(action: onNext) {
            ZStack {
                ConfettiView()
                VStack(spacing: 18) {
                    JoMascot(mood: .happy, size: 180)
                    VStack(spacing: 4) {
                        Text(title)
                            .font(GojoFont.display(28))
                        if let big {
                            Text(big).font(GojoFont.display(40)).foregroundStyle(GojoColor.orange)
                        }
                    }
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.center)
                }
                .padding(32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Tap to continue")
        .task {
            Haptics.success()
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if !Task.isCancelled { onNext() }
        }
    }
}

// MARK: - Momentum (auto-advances)

/// The page behind the momentum and starter-task screens: Home's periwinkle. It was a purple
/// cliff picture until the owner had it removed (2026-12-09); the name is kept.
struct PurpleBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
