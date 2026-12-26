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

/// The page behind the momentum and starter-task screens: Home's periwinkle. It was a purple
/// cliff picture until the owner had it removed (2026-12-09); the name is kept.
struct PurpleBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

// MARK: - "Mei's got you" without a card

/// Nobody said Yes, so no cards the person never picked, just Mei (review, 2026-12-19).
struct HereForYouScreen: View {
    var onNext: () -> Void

    var body: some View {
        StoryLayout(title: "\(MeiName.shown)'s got you.", onNext: onNext) {
            VStack(spacing: 18) {
                WelcomeMei(width: 190)
                    .padding(.top, 30)
                Text("Every brain is different. Let's start simple.")
                    .font(GojoFont.body(19))
                    .foregroundStyle(GojoColor.inkSoft)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
