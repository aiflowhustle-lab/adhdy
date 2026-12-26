import SwiftUI

/// Height kept free at the top of quiz screens for the back button and progress. Under it comes the
/// question in its bubble, then Goj (drawn by the flow's top bar, `QuizLayout` keeps the two in step).
private let quizHeaderHeight: CGFloat = 58

/// Where the quiz's bubble and Goj sit (owner, 2026-12-09: Goj 30% smaller and lower, the question
/// in a speech bubble above him, no section label).
enum QuizLayout {
    static let bubbleHeight: CGFloat = Phone.small ? 80 : 96
    static let tail: CGFloat = 12
    static let catSize = Phone.small ? CGSize(width: 94, height: 96) : CGSize(width: 126, height: 129)
    /// The gap in the top bar between the back row and Goj: he starts 4 pt under the bubble's tail.
    static let catDrop: CGFloat = 58 + 14 + bubbleHeight + tail + 4 - 44 - 12
}

/// A rounded box with a small tail at the bottom centre, pointing down at Goj.
struct QuizBubbleShape: Shape {
    var tail: CGFloat
    /// Where the tail sits along the bottom, 0 (left) to 1 (right); the centre unless asked.
    var tailAt: CGFloat = 0.5
    var corner: CGFloat = 26
    func path(in rect: CGRect) -> Path {
        let box = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - tail)
        var p = Path(roundedRect: box, cornerRadius: corner, style: .continuous)
        var t = Path()
        let x = rect.minX + rect.width * tailAt
        // Drawn the same way round as the box and overlapping it, so the two are one white
        // shape with no thin line between them (owner, 2026-12-18).
        t.move(to: CGPoint(x: x + 12, y: box.maxY - 4))
        t.addLine(to: CGPoint(x: x + 12, y: box.maxY))
        t.addQuadCurve(to: CGPoint(x: x, y: rect.maxY), control: CGPoint(x: x + 3, y: box.maxY + tail * 0.6))
        t.addQuadCurve(to: CGPoint(x: x - 12, y: box.maxY), control: CGPoint(x: x - 3, y: box.maxY + tail * 0.6))
        t.addLine(to: CGPoint(x: x - 12, y: box.maxY - 4))
        t.closeSubpath()
        p.addPath(t)
        return p
    }
}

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
    var minHeight: CGFloat = 78

    var body: some View {
        HStack(spacing: 16) {
            Image(option.emoji)
                .resizable().scaledToFit()
                .frame(width: 42, height: 42)
                .scaleEffect(on ? 1.14 : 1)
                .rotationEffect(.degrees(on ? -6 : 0))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(option.title)
                    .font(Theme.font(18, on ? .heavy : .bold, scales: false))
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
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 7)          // room for a small line that takes two rows
        .frame(minHeight: minHeight)
        // Over the row, not in it: on a small phone the tick pushed a picked answer onto two lines.
        .overlay(alignment: .trailing) {
            if on {
                AnswerMark(on: true)
                    .padding(.trailing, 20)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        // One calm even line all round, a big soft corner, no heavy bottom edge (owner, 2026-12-10,
        // from a reference: ours looked sloppy). Picked: the line turns periwinkle.
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
            .strokeBorder(on ? GojoColor.orange : Color(hex: 0xEBEDF2), lineWidth: 2.5))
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

/// The question in Goj's speech bubble, broken into lines of about the same length, with room
/// under it for Goj himself.
private struct QuizTitle: View {
    var text: String
    var body: some View {
        ZStack {
            // Mei's answer takes the question's place: the old words are gone before the new ones come.
            Text(BalancedLines.split(text, maxPerLine: 25))
                .font(Theme.font(19, .black, scales: false))      // 15% smaller than the first 22 (owner, 2026-12-10)
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
                .id(text)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.9).combined(with: .opacity).animation(.spring(response: 0.3, dampingFraction: 0.65).delay(0.1)),
                    removal: .opacity.animation(.easeOut(duration: 0.09))))
        }
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .frame(height: QuizLayout.bubbleHeight)
            .padding(.bottom, QuizLayout.tail)
            .background(
                QuizBubbleShape(tail: QuizLayout.tail)
                    .fill(GojoColor.option)
                    .keyframeAnimator(initialValue: 1.0, trigger: text) { view, k in
                        view.scaleEffect(k, anchor: .bottom)
                    } keyframes: { _ in
                        CubicKeyframe(1.03, duration: 0.12)
                        SpringKeyframe(1, duration: 0.4, spring: .init(response: 0.28, dampingRatio: 0.5))
                    }
            )
            .padding(.horizontal, 6)
            .padding(.bottom, 4 + QuizLayout.catSize.height + 2)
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
    /// Mei is answering the pick: the other cards step back.
    var answering = false
    var onPick: (String) -> Void

    var body: some View {
        QuizCard {
            QuizTitle(text: title)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { n, option in
                        let on = selected == option.id
                        Button {
                            Haptics.tap()
                            onPick(option.id)
                        } label: {
                            AnswerCard(option: option, on: on, minHeight: Phone.small ? 62 : 78)
                        }
                        .buttonStyle(PressableStyle())
                        .opacity(answering && !on ? 0.4 : 1)
                        .scaleEffect(answering && !on ? 0.97 : 1)
                        .animation(.easeOut(duration: 0.22), value: answering)
                        .arrives(n)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
            }
        }
        .filmed { _ in onPick(options[1].id) }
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
                VStack(spacing: Phone.small ? 6 : 8) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { n, option in
                        let on = selected.contains(option.id)
                        Button {
                            Haptics.tap()
                            onToggle(option.id)
                        } label: {
                            AnswerCard(option: option, on: on, minHeight: Phone.small ? 50 : 62)   // all five are seen on a small phone
                        }
                        .buttonStyle(PressableStyle())
                        .arrives(n)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 8)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
            }

            PrimaryButton(title: "Continue", isEnabled: !selected.isEmpty, action: onNext)
                .padding(.vertical, 14)
        }
        .filmed { n in if n < 3 { onToggle(options[n - 1].id) } else { onNext() } }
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
