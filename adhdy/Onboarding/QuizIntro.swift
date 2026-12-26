import SwiftUI

/// The moment before the first question (owner, 2026-12-11, after another app's opening: the idea
/// only, our cat and words). Goj stands in the middle and talks in a bubble that types itself out,
/// takes out his clipboard, then glides up to the very place he stands in during the quiz, so the
/// first question arrives around him without a cut.
struct QuizIntroScreen: View {
    var name: String
    let jo: JoController
    var onNext: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0 = hello, 1 = how many questions, 2 = clipboard out, 3 = gliding up, 4 = landed.
    @State private var stage = 0
    @State private var typed = 0
    @State private var pop = false
    @State private var sparkle = false
    @State private var typing: Task<Void, Never>?

    // One line, one tap (review, 2026-12-19: two Continues, each locked while it typed).
    private var line: String {
        let hello = name.trimmingCharacters(in: .whitespaces)
        // With a name the first line is too long for one row, so the words flow by themselves.
        return hello.isEmpty ? "Nice to meet you!\nA few quick questions.\nNo wrong answers."
                             : "Nice to meet you, \(hello)! A few quick questions. No wrong answers."
    }
    private var doneTyping: Bool { typed >= line.count }

    /// Where the quiz draws him: the flow's top bar puts his top edge this far down.
    private static let landedTop: CGFloat = 44 + 6 + QuizLayout.catDrop
    private static let big: CGFloat = 1.5

    var body: some View {
        GeometryReader { geo in
            let rest = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.47)
            let landed = CGPoint(x: geo.size.width / 2, y: Self.landedTop + QuizLayout.catSize.height / 2)
            let up = stage >= 3
            ZStack {
                // What he says, above his head.
                Text(String(line.prefix(typed)))
                    .font(Theme.font(line.count > (Phone.small ? 58 : 70) ? 17 : 20, .black, scales: false))   // a long name still fits the bubble
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 20)
                    .frame(width: min(geo.size.width - 56, 320), height: 112)
                    .padding(.bottom, QuizLayout.tail)
                    .background(QuizBubbleShape(tail: QuizLayout.tail).fill(GojoColor.option))
                    .position(x: rest.x, y: rest.y - 96 * Self.big - 56)
                    .opacity(stage < 2 ? 1 : 0)
                    .scaleEffect(stage < 2 ? 1 : 0.9)
                    .accessibilityLabel(line.replacingOccurrences(of: "\n", with: " "))

                sparkles
                    .position(rest)
                    .opacity(sparkle ? 1 : 0)

                // Goj himself: Home's Goj while he talks, the clipboard cat once it is out.
                ZStack {
                    GojHomeRig(act: .wave, autoBlink: true)
                        .frame(width: 124, height: 131)
                        .opacity(stage < 2 ? 1 : 0)
                    JoClipboardHeader(jo: jo)
                        .frame(width: QuizLayout.catSize.width, height: QuizLayout.catSize.height)
                        .opacity(stage >= 2 && stage < 4 ? 1 : 0)
                }
                .scaleEffect((up ? 1 : Self.big) * (pop ? 1.12 : 1))
                .position(up ? landed : rest)
                .accessibilityHidden(true)

                VStack {
                    Spacer()
                    PrimaryButton(title: "Continue", isEnabled: stage < 2, action: tap)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 22)
                        .opacity(stage < 2 ? 1 : 0)
                }
            }
        }
        .filmed { _ in tap() }
        .onAppear { type() }
        .onDisappear { typing?.cancel() }
    }

    private var sparkles: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { n in
                let angle = Double(n) / 5 * 2 * .pi - 0.6
                Image("glossy-spark")
                    .resizable().scaledToFit()
                    .frame(width: n % 2 == 0 ? 26 : 18)
                    .offset(x: cos(angle) * (sparkle ? 128 : 60), y: sin(angle) * (sparkle ? 112 : 50))
            }
        }
        .accessibilityHidden(true)
    }

    /// Types the current line out, letter by letter (all at once with Reduce Motion).
    private func type() {
        typing?.cancel()
        let count = line.count
        if reduceMotion { typed = count; return }
        typed = 0
        typing = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 350_000_000)
            let letters = Array(line)
            Haptics.prepareType()
            while typed < count, !Task.isCancelled {
                typed += 1
                // A firm tick under his words (medium, full strength; the soft bump was too weak for the owner), every second letter (owner, 2026-12-11), so it
                // purrs along with the typing and does not buzz. Off with the Haptics switch.
                if typed % 2 == 1, typed <= letters.count, !letters[typed - 1].isWhitespace { Haptics.typeTick() }
                try? await Task.sleep(nanoseconds: 28_000_000)
            }
        }
    }

    private func tap() {
        guard stage < 2 else { return }
        if !doneTyping {                      // a tap finishes the line instead of waiting
            typing?.cancel()
            typed = line.count
            return
        }
        if reduceMotion { stage = 4; onNext(); return }
        Task { @MainActor in
            // The clipboard comes out with a little pop and a ring of sparkles.
            withAnimation(.easeOut(duration: 0.18)) { stage = 2; pop = true }
            withAnimation(.easeOut(duration: 0.5)) { sparkle = true }
            GojSounds.shared.play(.outfitOn)
            try? await Task.sleep(nanoseconds: 180_000_000)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pop = false }
            try? await Task.sleep(nanoseconds: 420_000_000)
            withAnimation(.easeIn(duration: 0.25)) { sparkle = false }
            try? await Task.sleep(nanoseconds: 250_000_000)
            // Then he glides up to his place in the quiz.
            withAnimation(.spring(response: 0.62, dampingFraction: 0.84)) { stage = 3 }
            try? await Task.sleep(nanoseconds: 640_000_000)
            Haptics.tap()
            stage = 4          // the quiz's own Goj takes over in the same place
            onNext()
        }
    }
}
