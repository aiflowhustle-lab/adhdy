import SwiftUI

// MARK: - 1. Welcome

struct WelcomeScreen: View {
    var onStart: () -> Void
    var onSignIn: () -> Void

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)

            ZStack {
                Circle()
                    .fill(GojoColor.butter.opacity(0.35))
                    .frame(width: 240, height: 240)
                    .scaleEffect(appeared ? 1 : 0.7)
                JoMascot(mood: .excited, size: 190)
            }

            VStack(spacing: 12) {
                Text("adhdy")
                    .font(GojoFont.display(52))
                    .foregroundStyle(GojoColor.ink)
                Text("Get going, gently.")
                    .font(GojoFont.title(24))
                    .foregroundStyle(GojoColor.orangeDeep)
                Text("A planner made for ADHD brains: tiny steps, kind nudges and wins that actually feel good.")
                    .font(GojoFont.body(17))
                    .foregroundStyle(GojoColor.inkSoft)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .padding(.top, 8)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 12)

            MiniTodayPreview()
                .padding(.top, 28)
                .opacity(appeared ? 1 : 0)

            Spacer(minLength: 20)

            VStack(spacing: 4) {
                PrimaryButton(title: "Let's go", action: onStart)
                SecondaryButton(title: "I already have an account", action: onSignIn)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75).delay(0.1)) { appeared = true }
        }
    }
}

/// Small fake "today" list to show what the app feels like.
private struct MiniTodayPreview: View {
    private struct Row: Hashable { let emoji: String; let title: String; let done: Bool }
    private let rows: [Row] = [
        Row(emoji: "💧", title: "Drink water", done: true),
        Row(emoji: "📬", title: "Open ONE email", done: true),
        Row(emoji: "🧺", title: "Put 5 things away", done: false)
    ]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    Text(row.emoji).font(.system(size: 20))
                    Text(row.title)
                        .font(GojoFont.body(15))
                        .strikethrough(row.done, color: GojoColor.inkSoft)
                        .foregroundStyle(row.done ? GojoColor.inkSoft : GojoColor.ink)
                    Spacer()
                    Image(systemName: row.done ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(row.done ? GojoColor.mint : GojoColor.line)
                        .font(.system(size: 20))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(GojoColor.orange.opacity(0.08))
        )
    }
}

// MARK: - 2. How it works

struct HowItWorksScreen: View {
    var onContinue: () -> Void

    private struct Point: Hashable { let emoji: String; let title: String; let detail: String }
    private let points: [Point] = [
        Point(emoji: "🪜", title: "Big tasks become tiny steps", detail: "“Clean kitchen” turns into “put 3 cups in the sink.” Starting gets easy."),
        Point(emoji: "🪶", title: "Nudges, not nagging", detail: "Reminders that fit how you work. No guilt trips."),
        Point(emoji: "🪙", title: "Wins that feel like wins", detail: "Coins, confetti and a happy Jo every time you show up.")
    ]

    var body: some View {
        ScreenScaffold(
            joMood: .excited,
            joLine: "Hi! I'm Jo. I'll be your sidekick.",
            title: "Here's how adhdy works",
            subtitle: "Built for brains that run on interest, not willpower."
        ) {
            VStack(spacing: 14) {
                ForEach(points, id: \.self) { point in
                    HStack(alignment: .top, spacing: 16) {
                        Text(point.emoji)
                            .font(.system(size: 30))
                            .frame(width: 56, height: 56)
                            .background(Circle().fill(GojoColor.butter.opacity(0.35)))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(point.title)
                                .font(GojoFont.title(18))
                                .foregroundStyle(GojoColor.ink)
                            Text(point.detail)
                                .font(GojoFont.body(15))
                                .foregroundStyle(GojoColor.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
                }
            }
        } bottom: {
            PrimaryButton(title: "Make my plan", action: onContinue)
        }
    }
}

// MARK: - 3. Name

struct NameScreen: View {
    @Binding var name: String
    var onContinue: () -> Void

    @FocusState private var focused: Bool

    var body: some View {
        ScreenScaffold(
            joMood: .curious,
            joLine: "First things first…",
            title: "What should I call you?",
            subtitle: "Just a first name or nickname. It stays on your phone."
        ) {
            TextField("Your name", text: $name)
                .font(GojoFont.title(24))
                .foregroundStyle(GojoColor.ink)
                .textContentType(.givenName)
                .submitLabel(.continue)
                .focused($focused)
                .onSubmit { if !trimmed.isEmpty { onContinue() } }
                .padding(.horizontal, 20)
                .frame(height: 68)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(focused ? GojoColor.orange : GojoColor.line, lineWidth: 2)
                )
        } bottom: {
            VStack(spacing: 4) {
                PrimaryButton(title: "Continue", isEnabled: !trimmed.isEmpty, action: onContinue)
                SecondaryButton(title: "Skip") { name = ""; onContinue() }
            }
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { focused = true } }
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
}
