import SwiftUI

// MARK: - Buttons

struct PrimaryButton: View {
    var title: String
    var systemImage: String? = "arrow.right"
    var isEnabled: Bool = true
    /// On the periwinkle page: a white button with blue text.
    var onColour = false
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 10) {
                Text(title)
                if let systemImage { Image(systemName: systemImage) }
            }
            .font(GojoFont.title(19))
            .foregroundStyle(onColour ? GojoColor.accent : .white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(
                Capsule().fill(onColour ? AnyShapeStyle(Color.white) : AnyShapeStyle(GojoColor.button))
                    .shadow(color: isEnabled ? GojoColor.buttonShadow : .clear, radius: 12, x: 0, y: 6)
            )
            .opacity(isEnabled ? 1 : 0.4)
        }
        .buttonStyle(PressableStyle())
        .disabled(!isEnabled)
    }
}

struct SecondaryButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(GojoFont.body(16))
                .foregroundStyle(GojoColor.inkSoft)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
        }
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Option card

struct OptionCard: View {
    let option: Option
    let isSelected: Bool
    var isMultiSelect: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 16) {
                Text(option.emoji)
                    .font(.system(size: 30))
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title)
                        .font(GojoFont.body(17))
                        .foregroundStyle(GojoColor.ink)
                        .multilineTextAlignment(.leading)
                    if let subtitle = option.subtitle {
                        Text(subtitle)
                            .font(GojoFont.caption(14))
                            .foregroundStyle(GojoColor.inkSoft)
                    }
                }
                Spacer(minLength: 8)
                indicator
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isSelected ? GojoColor.orange.opacity(0.12) : GojoColor.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(isSelected ? GojoColor.orange : GojoColor.line, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var indicator: some View {
        if isMultiSelect {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(isSelected ? GojoColor.orange : GojoColor.line, lineWidth: 2)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? GojoColor.orange : .clear)
                )
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .opacity(isSelected ? 1 : 0)
                )
                .frame(width: 26, height: 26)
        } else {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 24))
                .foregroundStyle(isSelected ? GojoColor.orange : GojoColor.line)
        }
    }
}

// MARK: - Screen scaffold

/// Standard layout: optional Jo line, title, subtitle, scrolling content, pinned bottom bar.
struct ScreenScaffold<Content: View, Bottom: View>: View {
    var joMood: JoMascot.Mood? = nil
    var joLine: String? = nil
    var title: String
    var subtitle: String? = nil
    @ViewBuilder var content: () -> Content
    @ViewBuilder var bottom: () -> Bottom

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if let joLine {
                        JoSays(mood: joMood ?? .cool, text: joLine)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(GojoFont.title(30))
                            .foregroundStyle(GojoColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if let subtitle {
                            Text(subtitle)
                                .font(GojoFont.body(16))
                                .foregroundStyle(GojoColor.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    content()
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            bottom()
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
    }
}

extension ScreenScaffold where Bottom == EmptyView {
    init(
        joMood: JoMascot.Mood? = nil,
        joLine: String? = nil,
        title: String,
        subtitle: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.joMood = joMood
        self.joLine = joLine
        self.title = title
        self.subtitle = subtitle
        self.content = content
        self.bottom = { EmptyView() }
    }
}

// MARK: - Question screens

/// Single-choice question. Auto-advances after a tap: fewer taps, less friction.
struct SingleChoiceQuestion: View {
    var joMood: JoMascot.Mood = .curious
    var joLine: String? = nil
    var title: String
    var subtitle: String? = nil
    var options: [Option]
    @Binding var selection: String?
    var onAnswered: () -> Void

    @State private var isAdvancing = false

    var body: some View {
        ScreenScaffold(joMood: joMood, joLine: joLine, title: title, subtitle: subtitle) {
            VStack(spacing: 12) {
                ForEach(options) { option in
                    OptionCard(option: option, isSelected: selection == option.id) {
                        guard !isAdvancing else { return }
                        isAdvancing = true
                        selection = option.id
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onAnswered() }
                    }
                }
            }
        }
    }
}

struct MultiChoiceQuestion: View {
    var joMood: JoMascot.Mood = .curious
    var joLine: String? = nil
    var title: String
    var subtitle: String? = "Pick as many as you like"
    var options: [Option]
    var buttonTitle: String = "Continue"
    @Binding var selection: Set<String>
    var onContinue: () -> Void

    var body: some View {
        ScreenScaffold(joMood: joMood, joLine: joLine, title: title, subtitle: subtitle) {
            VStack(spacing: 12) {
                ForEach(options) { option in
                    OptionCard(option: option, isSelected: selection.contains(option.id), isMultiSelect: true) {
                        if selection.contains(option.id) { selection.remove(option.id) }
                        else { selection.insert(option.id) }
                    }
                }
            }
        } bottom: {
            PrimaryButton(title: buttonTitle, isEnabled: !selection.isEmpty, action: onContinue)
        }
    }
}

// MARK: - Progress bar

struct QuizProgressBar: View {
    var progress: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(GojoColor.line)
                Capsule()
                    .fill(GojoColor.orange)
                    .frame(width: max(12, geo.size.width * progress))
                    .animation(.spring(response: 0.5, dampingFraction: 0.85), value: progress)
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(progress * 100)) percent")
    }
}

// MARK: - Confetti

struct ConfettiView: View {
    private struct Piece: Identifiable {
        let id = UUID()
        let x = CGFloat.random(in: 0...1)
        let delay = Double.random(in: 0...0.5)
        let duration = Double.random(in: 1.8...3.2)
        let size = CGFloat.random(in: 6...12)
        let spin = Double.random(in: 180...720)
        let drift = CGFloat.random(in: -40...40)
        let color = [GojoColor.orange, GojoColor.butter, GojoColor.mint, GojoColor.sky, GojoColor.blush].randomElement()!
    }

    @State private var pieces = (0..<50).map { _ in Piece() }
    @State private var fall = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(pieces) { piece in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(piece.color)
                        .frame(width: piece.size, height: piece.size * 1.6)
                        .rotationEffect(.degrees(fall ? piece.spin : 0))
                        .position(
                            x: piece.x * geo.size.width + (fall ? piece.drift : 0),
                            y: fall ? geo.size.height + 40 : -40
                        )
                        .animation(.easeIn(duration: piece.duration).delay(piece.delay), value: fall)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { fall = true }
        .accessibilityHidden(true)
    }
}
