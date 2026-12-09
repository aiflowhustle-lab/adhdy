import SwiftUI

// MARK: - Shared answer type (also used by Components.swift)

struct Option: Identifiable, Hashable {
    let id: String
    let emoji: String
    let title: String
    var subtitle: String? = nil
}

// MARK: - Steps

/// One screen of the welcome journey. The order of `OnboardingFlowView.steps` is the order of the flow.
enum JourneyStep {
    case question(id: String, title: String, options: [Option])
    case multi(id: String, title: String, options: [Option])
    case howItWorks
    case chart
    case relate(text: String, image: String, tint: Color)
    case hereForYou
    case benefits
    case adhdFriendly
    case want(title: String, images: [String])
    case celebrate(title: String, big: String?)
    case contract
    case momentum
    case tasks
    case ready

    var isQuiz: Bool {
        switch self {
        case .question, .multi: return true
        default: return false
        }
    }

    /// Screens you can't go back from (celebrations, the promise and everything after it).
    var showsBack: Bool {
        switch self {
        case .celebrate, .contract, .momentum, .tasks, .ready: return false
        default: return true
        }
    }
}

// MARK: - Flow

struct OnboardingFlowView: View {
    var onFinished: () -> Void

    @State private var index = 0
    @State private var forward = true
    @State private var answers: [String: String] = [:]
    @State private var multiAnswers: [String: Set<String>] = [:]
    @State private var starterTasks: Set<String> = []
    @State private var jo = JoController()   // one Jo for the whole quiz, so Jo stays on screen between questions
    @State private var isAdvancing = false

    static let steps: [JourneyStep] = [
        .question(id: "sleep", title: "Hi! Let's get to know you. How long do you usually sleep?", options: [
            .init(id: "lt6", emoji: "🥱", title: "Less than 6 hours"),
            .init(id: "6to8", emoji: "😊", title: "6 to 8 hours"),
            .init(id: "8to10", emoji: "🙂", title: "8 to 10 hours"),
            .init(id: "gt10", emoji: "😴", title: "More than 10 hours")
        ]),
        .question(id: "wakeup", title: "Got it! How long does it take you to actually get out of bed?", options: [
            .init(id: "0to10", emoji: "🕐", title: "0 to 10 minutes"),
            .init(id: "10to20", emoji: "🕒", title: "10 to 20 minutes"),
            .init(id: "20to30", emoji: "🕕", title: "20 to 30 minutes"),
            .init(id: "gt30", emoji: "🕗", title: "More than 30 minutes")
        ]),
        .question(id: "energy", title: "How's your energy during the day?", options: [
            .init(id: "high", emoji: "💪", title: "High", subtitle: "I've got plenty most days"),
            .init(id: "medium", emoji: "👌", title: "Medium", subtitle: "It fades as the day goes on"),
            .init(id: "low", emoji: "🪫", title: "Low", subtitle: "I could use a boost")
        ]),
        .question(id: "satisfaction", title: "How happy are you with your days right now?", options: [
            .init(id: "very", emoji: "🤗", title: "Very", subtitle: "Things are going well"),
            .init(id: "somewhat", emoji: "😌", title: "Somewhat", subtitle: "I'd like a few things to improve"),
            .init(id: "notReally", emoji: "😔", title: "Not really", subtitle: "I want a real change")
        ]),
        .howItWorks,
        .question(id: "goal", title: "What would make your life better?", options: [
            .init(id: "productive", emoji: "⏳", title: "Getting more done"),
            .init(id: "active", emoji: "💡", title: "Moving more"),
            .init(id: "consistent", emoji: "📌", title: "Being more consistent"),
            .init(id: "calm", emoji: "🧘", title: "Feeling calmer"),
            .init(id: "unsure", emoji: "🤔", title: "Not sure yet")
        ]),
        .question(id: "distraction", title: "How easily do you get distracted?", options: [
            .init(id: "very", emoji: "😵‍💫", title: "Very easily"),
            .init(id: "sometimes", emoji: "🎯", title: "I lose focus sometimes"),
            .init(id: "rarely", emoji: "👀", title: "Rarely"),
            .init(id: "never", emoji: "🧐", title: "I stay locked in")
        ]),
        .question(id: "procrastinate", title: "Do you put things off?", options: [
            .init(id: "no", emoji: "✌️", title: "Not really, I keep up fine"),
            .init(id: "sometimes", emoji: "📅", title: "Now and then"),
            .init(id: "yes", emoji: "👊", title: "Yes, and I want to change that!")
        ]),
        .question(id: "support", title: "Who's got your back?", options: [
            .init(id: "strong", emoji: "🫶", title: "Lots of people", subtitle: "I can count on the people around me"),
            .init(id: "some", emoji: "🧐", title: "A few people", subtitle: "Sometimes I worry they won't be there"),
            .init(id: "few", emoji: "🐾", title: "Not many", subtitle: "I often feel on my own")
        ]),
        .question(id: "motivation", title: "Why do you want better habits?", options: [
            .init(id: "goals", emoji: "🎯", title: "To reach my goals"),
            .init(id: "feel", emoji: "😊", title: "To feel better about myself"),
            .init(id: "health", emoji: "💪", title: "To be healthier"),
            .init(id: "become", emoji: "✨", title: "To become who I want to be")
        ]),
        .chart,
        .multi(id: "blockers", title: "What gets in your way? Pick all that fit.", options: [
            .init(id: "adhd", emoji: "🧠", title: "My ADHD brain"),
            .init(id: "motivation", emoji: "🪫", title: "Low motivation"),
            .init(id: "plan", emoji: "🗺️", title: "No plan for the day"),
            .init(id: "time", emoji: "⏰", title: "Not enough time"),
            .init(id: "nothing", emoji: "🚀", title: "Nothing, I'm ready")
        ]),
        .relate(text: "“When I have a lot to do, I don't know where to start, and that makes me anxious.”",
                image: "journey_anxious", tint: GojoColor.relatePeach),
        .relate(text: "“It's hard to stick with one thing. Something else always grabs my attention.”",
                image: "journey_distracted", tint: GojoColor.relateMauve),
        .hereForYou,
        .benefits,
        .adhdFriendly,
        .want(title: "Want help planning your day?", images: ["journey_organize"]),
        .want(title: "Want to build habits that actually stick?", images: ["journey_habits"]),
        .want(title: "Ready to meet a calmer, happier you?", images: ["journey_sad", "journey_happy"]),
        .celebrate(title: "This is a great start. Well done!", big: nil),
        .contract,
        .momentum,
        .tasks,
        .ready
    ]

    private static let quizTotal = steps.filter(\.isQuiz).count

    private var step: JourneyStep { Self.steps[index] }
    private var quizDone: Int { Self.steps.prefix(index + 1).filter(\.isQuiz).count }

    var body: some View {
        ZStack(alignment: .top) {
            GojoColor.cream.ignoresSafeArea()

            // Light blue only behind Jo at the top of the quiz screens.
            if step.isQuiz {
                LinearGradient(colors: [Color(hex: 0xBFCBFF), Color(hex: 0xDCE3FF)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 380)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .ignoresSafeArea(edges: .top)
            }

            screen
                .id(index)
                .transition(.asymmetric(
                    insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
                ))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            topBar
        }
        .preferredColorScheme(.light)
        .onAppear {
            #if DEBUG
            // For screenshots: `-debug.obStep N` on the launch command opens the welcome at screen N.
            let jump = UserDefaults.standard.integer(forKey: "debug.obStep")
            if jump > 0 { index = min(jump, Self.steps.count - 1) }
            #endif
            tiltForNewQuestion()
        }
        .onChange(of: index) { tiltForNewQuestion() }
    }

    // MARK: Top bar: back button, quiz progress and Jo with the clipboard

    private var topBar: some View {
        VStack(spacing: 6) {
            HStack {
                if index > 0 && step.showsBack {
                    Button {
                        Haptics.tap()
                        back()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(GojoColor.ink)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Back")
                }
                Spacer()
            }
            .frame(height: 44)
            .overlay {
                if step.isQuiz {
                    Capsule()
                        .fill(GojoColor.line)
                        .frame(width: 144, height: 5)
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(GojoColor.accent)
                                .frame(width: 144 * CGFloat(quizDone) / CGFloat(Self.quizTotal), height: 5)
                                .animation(.easeOut(duration: 0.4), value: quizDone)
                        }
                        .accessibilityLabel("Progress")
                        .accessibilityValue("\(quizDone) of \(Self.quizTotal)")
                }
            }

            if step.isQuiz {
                JoClipboardHeader(jo: jo)
                    .frame(width: 200, height: 204)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: Router

    @ViewBuilder
    private var screen: some View {
        switch step {
        case let .question(id, title, options):
            QuestionScreen(title: title, options: options, selected: answers[id]) { picked in
                guard !isAdvancing else { return }   // ignore double taps while Jo writes
                isAdvancing = true
                answers[id] = picked
                jo.play(.write)
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: UInt64((JoController.Clip.write.duration + 0.05) * 1_000_000_000))
                    isAdvancing = false
                    next()
                }
            }
        case let .multi(id, title, options):
            MultiScreen(
                title: title,
                options: options,
                selected: multiAnswers[id, default: []],
                onToggle: { optionID in
                    var set = multiAnswers[id, default: []]
                    if set.contains(optionID) { set.remove(optionID) } else { set.insert(optionID) }
                    multiAnswers[id] = set
                    jo.play(.write)
                },
                onNext: next
            )
        case .howItWorks:
            HowItWorksScreen(onNext: next)
        case .chart:
            SmallStepsChartScreen(onNext: next)
        case let .relate(text, image, tint):
            RelateScreen(text: text, image: image, tint: tint, onAnswer: { _ in next() })
        case .hereForYou:
            HereForYouScreen(onNext: next)
        case .benefits:
            BenefitsScreen(onNext: next)
        case .adhdFriendly:
            ADHDFriendlyScreen(onNext: next)
        case let .want(title, images):
            WantScreen(title: title, images: images, onAnswer: { _ in next() })
        case let .celebrate(title, big):
            CelebrateScreen(title: title, big: big, onNext: next)
        case .contract:
            ContractScreen(onNext: next)
        case .momentum:
            MomentumScreen(onNext: next)
        case .tasks:
            StarterTasksScreen(selected: $starterTasks, onNext: next)
        case .ready:
            PlanReadyScreen(onStart: finish)
        }
    }

    // MARK: Navigation

    /// Jo tilts their head a moment after a new question appears (skipped if Jo is busy).
    private func tiltForNewQuestion() {
        guard step.isQuiz else { return }
        let shown = index
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard index == shown else { return }
            jo.play(.tilt, onlyIfIdle: true)
        }
    }

    private func next() {
        guard index < Self.steps.count - 1 else { return }
        forward = true
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index += 1 }
    }

    private func back() {
        guard index > 0, !isAdvancing else { return }
        forward = false
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index -= 1 }
    }

    private func finish() {
        let defaults = UserDefaults.standard
        for (key, value) in answers { defaults.set(value, forKey: "adhdy.answer.\(key)") }
        for (key, value) in multiAnswers { defaults.set(Array(value), forKey: "adhdy.answer.\(key)") }
        defaults.set(Array(starterTasks), forKey: "adhdy.starterTasks")
        defaults.set(true, forKey: "adhdy.didOnboard")
        Haptics.success()
        onFinished()
    }
}

#Preview {
    OnboardingFlowView(onFinished: {})
}
