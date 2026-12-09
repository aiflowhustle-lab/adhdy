import SwiftUI

/// Height kept free at the top of quiz screens for the back button, progress, section label and Goj.
private let quizHeaderHeight: CGFloat = 266

/// The quiz content under Goj, on the white page.
private struct QuizCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: quizHeaderHeight)
            VStack(spacing: 0) { content }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

/// One answer: a white card with a soft edge that is thicker at the bottom, a colourful drawn
/// icon, the words, and a tick when picked.
struct AnswerCard: View {
    var option: Option
    var on: Bool
    var minHeight: CGFloat = 74

    var body: some View {
        HStack(spacing: 14) {
            Image(option.emoji)
                .resizable().scaledToFit()
                .frame(width: 38, height: 38)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(option.title)
                    .font(Theme.font(18, .bold, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.leading)
                if let subtitle = option.subtitle {
                    Text(subtitle)
                        .font(Theme.font(14, .semibold, scales: false))
                        .foregroundStyle(GojoColor.inkSoft)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 0)
            if on {
                AnswerMark(on: true)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 18)
        .frame(minHeight: minHeight)
        .background(ChunkyCard(fill: on ? GojoColor.selected : .white,
                               edge: on ? GojoColor.orange : GojoColor.line, radius: 24))
        .padding(.bottom, 3)
    }
}

/// A card with a 2 pt edge all round and 3 pt more at the bottom, so it looks like it can be pressed.
struct ChunkyCard: View {
    var fill: Color
    var edge: Color
    var radius: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge).offset(y: 3)
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
            RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(edge, lineWidth: 2)
        }
    }
}

/// The question, as what Goj says: a white bubble with a soft edge and a tail pointing up at him.
private struct QuizTitle: View {
    var text: String
    var body: some View {
        Text(text)
            .font(Theme.font(21, .heavy, scales: false))
            .foregroundStyle(GojoColor.ink)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.white)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(GojoColor.line, lineWidth: 2))
            )
            .overlay(alignment: .top) { BubbleTail().offset(y: -11) }
            .padding(.top, 10)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The bubble's tail: a small rounded point with the same edge, open at the bottom so it joins the bubble.
private struct BubbleTail: View {
    private static let path = "M2 14 L11 3.5 Q13 1.5 15 3.5 L24 14"
    var body: some View {
        ZStack {
            SVGShape(d: Self.path + " Z", viewBox: CGRect(x: 0, y: 0, width: 26, height: 14)).fill(.white)
            SVGShape(d: Self.path, viewBox: CGRect(x: 0, y: 0, width: 26, height: 14))
                .stroke(GojoColor.line, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 26, height: 14)
        .accessibilityHidden(true)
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
            QuizTitle(text: title)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(options) { option in
                        let on = selected == option.id
                        Button {
                            Haptics.tap()
                            onPick(option.id)
                        } label: {
                            AnswerCard(option: option, on: on)
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 20)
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
            QuizTitle(text: title)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(options) { option in
                        let on = selected.contains(option.id)
                        Button {
                            Haptics.tap()
                            onToggle(option.id)
                        } label: {
                            AnswerCard(option: option, on: on, minHeight: 62)
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 18)
                .padding(.bottom, 8)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
            }

            PrimaryButton(title: "Continue", isEnabled: !selected.isEmpty, action: onNext)
                .padding(.vertical, 14)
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

/// The quiz progress as a bar in parts, with a round checkpoint after each part that gets a tick
/// when the part is finished.
struct QuizSteps: View {
    var done: Int
    var sections: [(name: String, count: Int)]

    var body: some View {
        let total = sections.reduce(0) { $0 + $1.count }
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(GojoColor.option).frame(height: 12)
                Capsule().fill(GojoColor.orange)
                    .frame(width: max(16, w * CGFloat(done) / CGFloat(max(total, 1))), height: 12)
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.35)).frame(height: 3).padding(.horizontal, 6).padding(.top, 2.5)
                    }
                    .animation(.easeOut(duration: 0.4), value: done)
                ForEach(0..<max(sections.count - 1, 0), id: \.self) { n in
                    let upTo = sections.prefix(n + 1).reduce(0) { $0 + $1.count }
                    let reached = done > upTo
                    ZStack {
                        Circle().fill(reached ? GojoColor.orange : GojoColor.option)
                        SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                            .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            .frame(width: 12, height: 12)
                            .opacity(reached ? 1 : 0)
                    }
                    .frame(width: 24, height: 24)
                    .position(x: w * CGFloat(upTo) / CGFloat(max(total, 1)), y: geo.size.height / 2)
                    .animation(.easeOut(duration: 0.3), value: reached)
                }
            }
            .frame(height: geo.size.height)
        }
        .frame(height: 24)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(done) of \(total)")
    }
}
