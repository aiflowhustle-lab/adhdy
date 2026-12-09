import SwiftUI

/// Height kept free at the top of quiz screens for the back button, progress bar and Jo.
/// The card overlaps Jo's feet a little, like Jo is peeking over it.
private let quizHeaderHeight: CGFloat = 258   // back/progress row (50) + Jo (203), so Jo's feet stay visible

/// Rounded card that slides up under Jo on quiz screens.
private struct QuizCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: quizHeaderHeight)
            VStack(spacing: 0) { content }
                .padding(.horizontal, 22)
                .padding(.top, 26)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous)
                        .fill(Color.white)
                        .ignoresSafeArea(edges: .bottom)
                )
        }
    }
}

// MARK: - Single choice (advances on tap)

struct QuestionScreen: View {
    var title: String
    var options: [Option]
    var selected: String?
    var onPick: (String) -> Void

    var body: some View {
        QuizCard {
            Text(title)
                .font(GojoFont.title(24))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(options) { option in
                        let on = selected == option.id
                        Button {
                            Haptics.tap()
                            onPick(option.id)
                        } label: {
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.title)
                                        .font(GojoFont.body(18))
                                        .foregroundStyle(GojoColor.ink)
                                    if let subtitle = option.subtitle {
                                        Text(subtitle)
                                            .font(GojoFont.caption(14))
                                            .foregroundStyle(GojoColor.inkSoft)
                                    }
                                }
                                Spacer(minLength: 0)
                                AnswerMark(on: on)
                            }
                            .padding(.horizontal, 22)
                            .frame(minHeight: 72)
                            .background(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .fill(on ? GojoColor.selected : GojoColor.option)
                            )
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 22)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
            }
        }
    }
}

// MARK: - Multi choice (Continue button)

struct MultiScreen: View {
    var title: String
    var options: [Option]
    var selected: Set<String>
    var onToggle: (String) -> Void
    var onNext: () -> Void

    var body: some View {
        QuizCard {
            Text(title)
                .font(GojoFont.title(24))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(options) { option in
                        let on = selected.contains(option.id)
                        Button {
                            Haptics.tap()
                            onToggle(option.id)
                        } label: {
                            HStack(spacing: 14) {
                                Text(option.title)
                                    .font(GojoFont.body(17))
                                    .foregroundStyle(GojoColor.ink)
                                Spacer(minLength: 0)
                                AnswerMark(on: on)
                            }
                            .padding(.horizontal, 22)
                            .frame(minHeight: 60)
                            .background(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(on ? GojoColor.selected : GojoColor.option)
                            )
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 20)
            }

            PrimaryButton(title: "Continue", isEnabled: !selected.isEmpty, action: onNext)
                .padding(.vertical, 16)
        }
    }
}

/// The mark at the end of an answer row: a pale well, then blue with a white tick when picked.
struct AnswerMark: View {
    var on: Bool
    var body: some View {
        ZStack {
            Circle().fill(on ? GojoColor.accent : Color.white)
            SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .frame(width: 16, height: 16)
                .opacity(on ? 1 : 0)
        }
        .frame(width: 30, height: 30)
        .overlay(Circle().strokeBorder(on ? Color.clear : GojoColor.line, lineWidth: 2))
        .accessibilityHidden(true)
    }
}
