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
                .padding(.top, 14)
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

/// The question, plain and bold under Goj, broken into lines of about the same length.
private struct QuizTitle: View {
    var text: String
    var body: some View {
        Text(BalancedLines.split(text, maxPerLine: 25))
            .font(Theme.font(25, .black, scales: false))
            .foregroundStyle(GojoColor.ink)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 8)
            .accessibilityLabel(text)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Breaks a title into the fewest lines that fit, choosing the breaks that make the lines closest
/// in length, so there is never one long line over one short one.
enum BalancedLines {
    static func split(_ text: String, maxPerLine: Int) -> String {
        let words = text.split(separator: " ").map(String.init)
        guard text.count > maxPerLine, words.count > 1 else { return text }
        var lines = Int((Double(text.count) / Double(maxPerLine)).rounded(.up))
        while lines <= words.count {
            if let best = best(words, lines: lines), best.longest <= maxPerLine { return best.text }
            lines += 1
        }
        return text
    }

    /// The best way to cut the words into exactly `lines` lines: the lines closest in length
    /// (smallest sum of squared lengths), with `longest` reported so the caller can check the fit.
    private static func best(_ words: [String], lines: Int) -> (text: String, longest: Int, cost: Int)? {
        guard lines >= 1, lines <= words.count else { return nil }
        if lines == 1 {
            let line = words.joined(separator: " ")
            return (line, line.count, line.count * line.count)
        }
        var result: (text: String, longest: Int, cost: Int)? = nil
        for cut in 1...(words.count - lines + 1) {
            let first = words[..<cut].joined(separator: " ")
            guard let rest = best(Array(words[cut...]), lines: lines - 1) else { continue }
            let cost = first.count * first.count + rest.cost
            if result == nil || cost < result!.cost {
                result = (first + "\n" + rest.text, max(first.count, rest.longest), cost)
            }
        }
        return result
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

/// The quiz progress: one short bar for each part of the quiz, side by side, each filling as its
/// questions are answered. Our own shape (the owner asked that it not look like another app's).
struct QuizSteps: View {
    var done: Int
    var sections: [(name: String, count: Int)]

    var body: some View {
        let total = sections.reduce(0) { $0 + $1.count }
        HStack(spacing: 6) {
            ForEach(Array(sections.enumerated()), id: \.offset) { n, section in
                let before = sections.prefix(n).reduce(0) { $0 + $1.count }
                let filled = CGFloat(min(max(done - before, 0), section.count)) / CGFloat(max(section.count, 1))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(GojoColor.option)
                        Capsule().fill(GojoColor.orange)
                            .frame(width: filled > 0 ? max(8, geo.size.width * filled) : 0)
                            .animation(.easeOut(duration: 0.4), value: done)
                    }
                }
                .frame(height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(done) of \(total)")
    }
}
