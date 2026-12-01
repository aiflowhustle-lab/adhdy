import SwiftUI
import UserNotifications

// MARK: - Building your plan (loader)

struct BuildingPlanScreen: View {
    var name: String
    var onFinished: () -> Void

    @State private var progress: Double = 0
    @State private var completedLines = 0

    private let lines = [
        "Sizing tasks to your energy",
        "Setting up kind reminders",
        "Picking rewards you'll like",
        "Switching off streak shame"
    ]

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(GojoColor.line, lineWidth: 14)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(GojoColor.orange, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                JoMascot(mood: .curious, size: 140)
            }
            .frame(width: 210, height: 210)

            VStack(spacing: 6) {
                Text("\(Int(progress * 100))%")
                    .font(GojoFont.display(40))
                    .foregroundStyle(GojoColor.ink)
                    .contentTransition(.numericText())
                Text("Building \(name)'s plan…")
                    .font(GojoFont.body(17))
                    .foregroundStyle(GojoColor.inkSoft)
            }

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                    HStack(spacing: 12) {
                        Image(systemName: i < completedLines ? "checkmark.circle.fill" : "circle.dotted")
                            .font(.system(size: 22))
                            .foregroundStyle(i < completedLines ? GojoColor.mint : GojoColor.line)
                        Text(line)
                            .font(GojoFont.body(16))
                            .foregroundStyle(i < completedLines ? GojoColor.ink : GojoColor.inkSoft)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))

            Spacer()
        }
        .padding(.horizontal, 24)
        .task { await run() }
    }

    @MainActor
    private func run() async {
        let totalSteps = 100
        for step in 1...totalSteps {
            try? await Task.sleep(nanoseconds: 40_000_000) // ~4 seconds total
            if Task.isCancelled { return }
            withAnimation(.linear(duration: 0.04)) { progress = Double(step) / Double(totalSteps) }
            let linesDone = min(lines.count, step / (totalSteps / lines.count))
            if linesDone != completedLines {
                withAnimation(.spring()) { completedLines = linesDone }
                Haptics.tap()
            }
        }
        try? await Task.sleep(nanoseconds: 400_000_000)
        if Task.isCancelled { return }
        onFinished()
    }
}

// MARK: - Plan summary

struct PlanSummaryScreen: View {
    let model: OnboardingModel
    var onContinue: () -> Void

    var body: some View {
        ScreenScaffold(
            joMood: .excited,
            joLine: "Ta-da! Made just for you.",
            title: "\(model.displayName), your plan is ready"
        ) {
            VStack(spacing: 12) {
                SummaryRow(
                    emoji: "⚡️",
                    label: "Best focus window",
                    value: Options.title(for: model.peakTime, in: Options.peakTime) ?? "We'll learn it together"
                )
                SummaryRow(
                    emoji: "🪜",
                    label: "Task size",
                    value: taskSizeText
                )
                SummaryRow(
                    emoji: "🔔",
                    label: "Reminders",
                    value: Options.title(for: model.reminderStyle, in: Options.reminderStyle) ?? "Gentle nudges"
                )
                SummaryRow(
                    emoji: "🎁",
                    label: "Rewards",
                    value: Options.title(for: model.rewardStyle, in: Options.rewardStyle) ?? "Confetti & celebrations"
                )
                if !focusAreas.isEmpty {
                    SummaryRow(emoji: "🎯", label: "Starting with", value: focusAreas)
                }
            }
        } bottom: {
            PrimaryButton(title: "Love it", action: onContinue)
        }
    }

    private var taskSizeText: String {
        switch model.bigTask {
        case "freeze", "scroll": return "Extra tiny: 2-minute first steps"
        case "sidequest": return "One step on screen at a time"
        case "fade": return "Short sprints with breaks"
        default: return "Bite-sized steps"
        }
    }

    private var focusAreas: String {
        Options.helpAreas
            .filter { model.helpAreas.contains($0.id) }
            .prefix(3)
            .map(\.title)
            .joined(separator: ", ")
    }
}

private struct SummaryRow: View {
    let emoji: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 14) {
            Text(emoji)
                .font(.system(size: 26))
                .frame(width: 48, height: 48)
                .background(Circle().fill(GojoColor.butter.opacity(0.35)))
            VStack(alignment: .leading, spacing: 2) {
                Text(label.uppercased())
                    .font(GojoFont.caption(12))
                    .foregroundStyle(GojoColor.inkSoft)
                    .tracking(0.6)
                Text(value)
                    .font(GojoFont.body(17))
                    .foregroundStyle(GojoColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
    }
}

// MARK: - Tiny promise (hold to commit)

struct PromiseScreen: View {
    let model: OnboardingModel
    var onCommitted: () -> Void

    @State private var holdProgress: CGFloat = 0
    @State private var committed = false
    private let holdDuration = 1.5

    var body: some View {
        ScreenScaffold(
            joMood: committed ? .happy : .cool,
            joLine: committed ? "Deal! 🤝" : "No big contracts. Just one tiny promise.",
            title: "My tiny promise"
        ) {
            VStack(alignment: .leading, spacing: 14) {
                promiseLine("Today I'll \(model.firstTaskTitle).")
                promiseLine("Small counts. Done is better than perfect.")
                promiseLine("If I miss a day, I just come back.")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(committed ? GojoColor.mint : GojoColor.orange.opacity(0.12))
                    Circle()
                        .trim(from: 0, to: holdProgress)
                        .stroke(GojoColor.orange, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(4)
                    Image(systemName: committed ? "checkmark" : "hand.raised.fingers.spread.fill")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(committed ? .white : GojoColor.orangeDeep)
                }
                .frame(width: 140, height: 140)
                .contentShape(Circle())
                .onLongPressGesture(minimumDuration: holdDuration, maximumDistance: 60) {
                    guard !committed else { return }
                    committed = true
                    Haptics.success()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { onCommitted() }
                } onPressingChanged: { pressing in
                    guard !committed else { return }
                    if pressing {
                        Haptics.tap()
                        withAnimation(.linear(duration: holdDuration)) { holdProgress = 1 }
                    } else {
                        withAnimation(.easeOut(duration: 0.2)) { holdProgress = 0 }
                    }
                }
                .accessibilityLabel("Hold to make your promise")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction {
                    committed = true
                    onCommitted()
                }

                Text(committed ? "Promise made" : "Press and hold to promise")
                    .font(GojoFont.body(16))
                    .foregroundStyle(GojoColor.inkSoft)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
        }
    }

    private func promiseLine(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("✦").foregroundStyle(GojoColor.orange)
            Text(text)
                .font(GojoFont.body(18))
                .foregroundStyle(GojoColor.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Celebration

struct CelebrationScreen: View {
    var name: String
    var onContinue: () -> Void

    @State private var pop = false

    var body: some View {
        ZStack {
            ConfettiView()

            VStack(spacing: 20) {
                Spacer()
                JoMascot(mood: .happy, size: 200)
                    .scaleEffect(pop ? 1 : 0.4)
                Text("+10 🪙")
                    .font(GojoFont.title(22))
                    .foregroundStyle(GojoColor.orangeDeep)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(GojoColor.butter.opacity(0.5)))
                    .opacity(pop ? 1 : 0)
                Text("First win unlocked, \(name)!")
                    .font(GojoFont.title(30))
                    .foregroundStyle(GojoColor.ink)
                    .multilineTextAlignment(.center)
                Text("You made a plan. That's the hardest part, and you already did it.")
                    .font(GojoFont.body(17))
                    .foregroundStyle(GojoColor.inkSoft)
                    .multilineTextAlignment(.center)
                Spacer()
                PrimaryButton(title: "Keep going", action: onContinue)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .onAppear {
            Haptics.success()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { pop = true }
        }
    }
}

// MARK: - Notification priming (asks before the system prompt)

struct NotificationPrimingScreen: View {
    var reminderStyle: String?
    var onDone: () -> Void

    var body: some View {
        ScreenScaffold(
            joMood: .cool,
            joLine: "One last setup thing.",
            title: "Can I nudge you?",
            subtitle: "adhdy works best with reminders, but only the kind you picked. You can change or mute them anytime in Settings."
        ) {
            VStack(spacing: 10) {
                fakeNotification(title: "Jo 🧡", body: "Tiny step time: drink one glass of water 💧", time: "now")
                fakeNotification(title: "Jo 🧡", body: "You came back! +1 comeback bonus 🪙", time: "2h ago")
                    .opacity(0.7)
                    .scaleEffect(0.96)
            }
            .padding(.top, 8)
        } bottom: {
            VStack(spacing: 4) {
                PrimaryButton(title: "Turn on nudges", systemImage: "bell.fill") {
                    Task {
                        _ = try? await UNUserNotificationCenter.current()
                            .requestAuthorization(options: [.alert, .sound, .badge])
                        await MainActor.run { onDone() }
                    }
                }
                SecondaryButton(title: "Maybe later", action: onDone)
            }
        }
    }

    private func fakeNotification(title: String, body: String, time: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(GojoColor.orange)
                .frame(width: 40, height: 40)
                .overlay(Text("G").font(GojoFont.title(20)).foregroundStyle(.white))
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title).font(GojoFont.body(15)).bold()
                    Spacer()
                    Text(time).font(GojoFont.caption(12)).foregroundStyle(GojoColor.inkSoft)
                }
                Text(body)
                    .font(GojoFont.body(15))
                    .foregroundStyle(GojoColor.ink)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.8)))
        )
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }
}
