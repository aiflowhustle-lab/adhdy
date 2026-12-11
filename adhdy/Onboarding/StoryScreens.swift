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

struct HowItWorksScreen: View {
    var onNext: () -> Void

    private let points: [(String, String, String)] = [
        ("glossy-spark", "Tiny steps", "Big tasks get cut into steps small enough to start right now."),
        ("glossy-bell", "Kind nudges", "One gentle reminder a day, only if you want it. Never guilt."),
        ("glossy-paw", "Real rewards", "Every step earns paws for Goj's trips and outfits."),
        ("glossy-heart", "Comebacks count", "Missed a day? Your progress stays. Just pick up again.")
    ]

    var body: some View {
        StoryLayout(title: "Small steps, a happy cat, better days", onNext: onNext) {
            JoMascot(mood: .cool, size: 150)
            VStack(spacing: 12) {
                ForEach(points, id: \.1) { point in
                    HStack(alignment: .top, spacing: 14) {
                        GlossyIcon(name: point.0, size: 32)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(point.1).font(GojoFont.title(18)).foregroundStyle(GojoColor.ink)
                            Text(point.2).font(GojoFont.body(15)).foregroundStyle(GojoColor.inkSoft)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(GojoColor.option))
                }
            }
        }
    }
}

// MARK: - Small steps chart (an illustration, not data)

struct SmallStepsChartScreen: View {
    var onNext: () -> Void
    @State private var drawn: CGFloat = 0

    var body: some View {
        StoryLayout(title: "Tiny habits add up to more good days", onNext: onNext) {
            VStack(alignment: .leading, spacing: 10) {
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    ZStack {
                        // Without small habits: flat and bumpy
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: h * 0.72))
                            p.addCurve(to: CGPoint(x: w, y: h * 0.70),
                                       control1: CGPoint(x: w * 0.35, y: h * 0.85),
                                       control2: CGPoint(x: w * 0.65, y: h * 0.58))
                        }
                        .stroke(GojoColor.line, style: StrokeStyle(lineWidth: 5, lineCap: .round))

                        // With small habits: slow start, then climbing
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: h * 0.80))
                            p.addCurve(to: CGPoint(x: w, y: h * 0.08),
                                       control1: CGPoint(x: w * 0.45, y: h * 0.78),
                                       control2: CGPoint(x: w * 0.7, y: h * 0.35))
                        }
                        .trim(from: 0, to: drawn)
                        .stroke(GojoColor.mint, style: StrokeStyle(lineWidth: 6, lineCap: .round))

                        Image("glossy-paw")          // the app's reward is paws
                            .resizable()
                            .frame(width: 26, height: 26)
                            .position(x: w - 6, y: h * 0.08 - 18)
                            .opacity(drawn > 0.95 ? 1 : 0)
                    }
                }
                .frame(height: 200)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(GojoColor.option))

                HStack(spacing: 16) {
                    legend(GojoColor.mint, "With tiny daily steps")
                    legend(GojoColor.line, "Without")
                }
                Text("An illustration of the idea, not real data.")
                    .font(GojoFont.caption(12))
                    .foregroundStyle(GojoColor.inkSoft)
            }
            Text("Small wins build momentum. The first few days feel slow, then it gets easier to keep going.")
                .font(GojoFont.body(16))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.6).delay(0.2)) { drawn = 1 } }
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) {
            Capsule().fill(color).frame(width: 18, height: 5)
            Text(text).font(GojoFont.caption(13)).foregroundStyle(GojoColor.inkSoft)
        }
    }
}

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
        StoryLayout(title: "Goj's got you. Let's make it easier.", onNext: onNext) {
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
                                    // The tall doorway picture has empty wall above its thought
                                    // bubble: pushed up so the bubble and more of her both show.
                                    .offset(y: card.0 == "relate_doorway" && cards.count > 1 ? -19 : 0)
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

struct BenefitsScreen: View {
    var onNext: () -> Void
    @State private var shown = false

    private let items: [(String, String, CGPoint)] = [
        ("glossy-timer", "More done", CGPoint(x: 0.18, y: 0.12)),
        ("glossy-note", "More organized", CGPoint(x: 0.82, y: 0.12)),
        ("glossy-star", "More energy", CGPoint(x: 0.14, y: 0.78)),
        ("glossy-wind", "More calm", CGPoint(x: 0.86, y: 0.78))
    ]

    var body: some View {
        StoryLayout(title: "Little by little, you'll feel the difference", onNext: onNext) {
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(GojoColor.option)
                        .frame(width: geo.size.width * 0.62)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    Image("journey_happy")
                        .resizable()
                        .scaledToFit()
                        .frame(height: geo.size.height * 0.95)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                        .accessibilityHidden(true)
                    ForEach(items.indices, id: \.self) { n in
                        let item = items[n]
                        VStack(spacing: 4) {
                            GlossyIcon(name: item.0, size: 36)
                            Text(item.1).font(GojoFont.title(14)).foregroundStyle(GojoColor.ink)
                        }
                        .position(x: geo.size.width * item.2.x, y: geo.size.height * item.2.y)
                        .scaleEffect(shown ? 1 : 0.8)
                        .opacity(shown ? 1 : 0)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(n) * 0.2), value: shown)
                    }
                }
            }
            .frame(height: 320)
        }
        .onAppear { shown = true }
    }
}

// MARK: - Made for ADHD brains (no medical claims)

struct ADHDFriendlyScreen: View {
    var onNext: () -> Void

    private let points = [
        "Focus on one tiny thing at a time",
        "A simple shape for your day",
        "Gentle nudges, zero shame"
    ]

    var body: some View {
        StoryLayout(title: "Made for ADHD brains", onNext: onNext) {
            JoMascot(mood: .excited, size: 170)
            VStack(alignment: .leading, spacing: 14) {
                Text("Goj helps you:")
                    .font(GojoFont.title(18))
                    .foregroundStyle(GojoColor.ink)
                ForEach(points, id: \.self) { point in
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(GojoColor.mint)
                        Text(point).font(GojoFont.body(17)).foregroundStyle(GojoColor.ink)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(GojoColor.option))
            Text("Goj is a self-care app, not a medical treatment.")
                .font(GojoFont.caption(12))
                .foregroundStyle(GojoColor.inkSoft)
        }
    }
}

// MARK: - Do you want…?

struct WantScreen: View {
    var title: String
    var images: [String]
    var onAnswer: (Bool) -> Void

    var body: some View {
        StoryLayout(title: title) {
            if images.count == 2 {
                // Before and after, side by side
                HStack(spacing: 6) {
                    Image(images[0]).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: 340).clipped()
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 60, bottomLeadingRadius: 60, bottomTrailingRadius: 12, topTrailingRadius: 12, style: .continuous))
                    Image(images[1]).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: 340).clipped()
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 12, bottomTrailingRadius: 60, topTrailingRadius: 60, style: .continuous))
                }
                .accessibilityHidden(true)
                .padding(.top, 12)
            } else if let first = images.first {
                Image(first)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
                    .accessibilityHidden(true)
                    .padding(.top, 12)
            }
        } bottom: {
            YesNoButtons(no: "No", yes: "Yes, let's go!", onAnswer: onAnswer)
        }
    }
}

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

struct MomentumScreen: View {
    var onNext: () -> Void

    var body: some View {
        Button(action: onNext) {
            VStack(spacing: 28) {
                Spacer()
                (Text("Made for how you work, Goj helps you ")
                 + Text("build momentum").foregroundColor(GojoColor.butter)
                 + Text(" with tiny habits"))
                    .font(GojoFont.display(30))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    JoClipboard(writeTrigger: 1, width: 190)
                Spacer()
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .background(PurpleBackdrop())
        }
        .buttonStyle(.plain)
        .task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled { onNext() }
        }
    }
}

/// The page behind the momentum and starter-task screens: Home's periwinkle. It was a purple
/// cliff picture until the owner had it removed (2026-12-09); the name is kept.
struct PurpleBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
