import SwiftUI

// MARK: - Promise with a finger signature

struct ContractScreen: View {
    var onNext: () -> Void

    @State private var strokes: [[CGPoint]] = []
    @State private var current: [CGPoint] = []

    private let promises = [
        "I'll take one tiny step at a time",
        "I'll make the most of my day",
        "I'll go easy on myself on hard days",
        "I'll come back, even after a break",
        "I'll take care of me (and Goj)"
    ]

    private var signed: Bool { strokes.contains { $0.count > 8 } }

    var body: some View {
        StoryLayout(title: "Let's make a promise") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(promises, id: \.self) { promise in
                    HStack(alignment: .top, spacing: 10) {
                        GlossyIcon(name: "glossy-paw", size: 20)
                        Text(promise).font(GojoFont.body(17)).foregroundStyle(GojoColor.ink)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Sign with your finger:")
                        .font(GojoFont.body(15))
                        .foregroundStyle(GojoColor.inkSoft)
                    Spacer()
                    if !strokes.isEmpty {
                        Button("Clear") { strokes = [] }
                            .font(GojoFont.body(15))
                            .foregroundStyle(GojoColor.orange)
                    }
                }
                signaturePad
                Text("Your signature isn't saved anywhere.")
                    .font(GojoFont.caption(12))
                    .foregroundStyle(GojoColor.inkSoft)
            }
        } bottom: {
            PrimaryButton(title: "Confirm", systemImage: "checkmark", isEnabled: signed, action: onNext)
        }
    }

    private var signaturePad: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(GojoColor.option)
            if strokes.isEmpty && current.isEmpty {
                Image(systemName: "hand.draw.fill").font(.system(size: 30)).foregroundStyle(GojoColor.inkSoft).opacity(0.5)
            }
            Canvas { context, _ in
                for stroke in strokes + [current] where stroke.count > 1 {
                    var path = Path()
                    path.addLines(stroke)
                    context.stroke(path, with: .color(GojoColor.ink),
                                   style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .frame(height: 160)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { current.append($0.location) }
                .onEnded { _ in
                    strokes.append(current)
                    current = []
                }
        )
        .accessibilityLabel("Signature pad")
    }
}

// MARK: - Pick your first tiny tasks

struct StarterTasksScreen: View {
    @Binding var selected: Set<String>
    var onNext: () -> Void

    private let tasks: [Option] = [
        .init(id: "breathe", emoji: "icon-wind", title: "Take a deep breath"),
        .init(id: "teeth", emoji: "icon-star", title: "Brush teeth"),
        .init(id: "face", emoji: "icon-rain", title: "Wash face"),
        .init(id: "stretch", emoji: "icon-stretch", title: "Stretch for 1 minute"),
        .init(id: "bed", emoji: "icon-sun", title: "Get out of bed"),
        .init(id: "joy", emoji: "icon-heart", title: "Do one thing that brings me joy"),
        .init(id: "water", emoji: "icon-water", title: "Drink a glass of water")
    ]

    private static let tiles: [String: Color] = ["breathe": Color(hex: 0xDDF2FD), "teeth": Color(hex: 0xE0F7EE), "face": Color(hex: 0xE3E6FB), "stretch": Color(hex: 0xEEE8FC), "bed": Color(hex: 0xFFF2D2), "joy": Color(hex: 0xFFE7E1), "water": Color(hex: 0xDDF2FD)]

    var body: some View {
        StoryLayout(title: "Pick a tiny task to start with right away", titleColor: .white) {
            Text("Pick as many as you like")
                .font(GojoFont.body(15))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, -12)
            VStack(spacing: 10) {
                ForEach(tasks) { task in
                    let on = selected.contains(task.id)
                    Button {
                        Haptics.tap()
                        if on { selected.remove(task.id) } else { selected.insert(task.id) }
                    } label: {
                        HStack(spacing: 14) {
                            // `emoji` holds the habit's drawn icon here, the same one Home shows.
                            Image(task.emoji).resizable().scaledToFit()
                                .frame(width: 28, height: 28)
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(Self.tiles[task.id] ?? GojoColor.option))
                                .accessibilityHidden(true)
                            Text(task.title)
                                .font(GojoFont.body(17))
                                .foregroundStyle(GojoColor.ink)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            AnswerMark(on: on)
                        }
                        .padding(.horizontal, 18)
                        .frame(minHeight: 68)
                        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(on ? Theme.action : .clear, lineWidth: 3)
                        )
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        } bottom: {
            PrimaryButton(title: "Continue", isEnabled: !selected.isEmpty, onColour: true, action: onNext)
        }
        .background(PurpleBackdrop())
    }
}

// MARK: - Plan ready

struct PlanReadyScreen: View {
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            JoClipboard(writeTrigger: 1, width: 200)
            Text("Your plan is ready!")
                .font(GojoFont.display(30))
                .foregroundStyle(GojoColor.ink)
            Text("Goj put your first tiny steps on Home. Let's do the first one together.")
                .font(GojoFont.body(17))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
            Spacer()
            PrimaryButton(title: "Let's go", action: onStart)
        }
        .padding(24)
    }
}
