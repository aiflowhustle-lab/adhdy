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
    case relate(text: String, mood: JoMascot.Mood, tint: Color)
    case hereForYou
    case benefits
    case adhdFriendly
    case want(title: String, mood: JoMascot.Mood)
    case celebrate(title: String, big: String?)
    case contract
    case paywall
    case momentum
    case tasks
    case ready

    var isQuiz: Bool {
        switch self {
        case .question, .multi: return true
        default: return false
        }
    }

    /// Screens you can't go back from (celebrations, paywall and everything after it).
    var showsBack: Bool {
        switch self {
        case .celebrate, .contract, .paywall, .momentum, .tasks, .ready: return false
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
    @State private var answerCount = 0

    static let steps: [JourneyStep] = [
        .question(id: "sleep", title: "👋 Hi! Let's get to know you. How long do you usually sleep?", options: [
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
                mood: .curious, tint: GojoColor.blush),
        .relate(text: "“It's hard to stick with one thing. Something else always grabs my attention.”",
                mood: .sleepy, tint: GojoColor.sky),
        .hereForYou,
        .benefits,
        .adhdFriendly,
        .want(title: "Want help planning your day?", mood: .excited),
        .want(title: "Want to build habits that actually stick?", mood: .cool),
        .want(title: "Ready to meet a calmer, happier you?", mood: .happy),
        .celebrate(title: "This is a great start. Well done!", big: nil),
        .contract,
        .celebrate(title: "Start your 7-day", big: "free trial!"),
        .paywall,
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
                                .fill(GojoColor.orange)
                                .frame(width: 144 * CGFloat(quizDone) / CGFloat(Self.quizTotal), height: 5)
                                .animation(.easeOut(duration: 0.4), value: quizDone)
                        }
                        .accessibilityLabel("Progress")
                        .accessibilityValue("\(quizDone) of \(Self.quizTotal)")
                }
            }

            if step.isQuiz {
                JoWriting(answerCount: answerCount)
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
                answers[id] = picked
                answerCount += 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { next() }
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
                    answerCount += 1
                },
                onNext: next
            )
        case .howItWorks:
            HowItWorksScreen(onNext: next)
        case .chart:
            SmallStepsChartScreen(onNext: next)
        case let .relate(text, mood, tint):
            RelateScreen(text: text, mood: mood, tint: tint, onAnswer: { _ in next() })
        case .hereForYou:
            HereForYouScreen(onNext: next)
        case .benefits:
            BenefitsScreen(onNext: next)
        case .adhdFriendly:
            ADHDFriendlyScreen(onNext: next)
        case let .want(title, mood):
            WantScreen(title: title, mood: mood, onAnswer: { _ in next() })
        case let .celebrate(title, big):
            CelebrateScreen(title: title, big: big, onNext: next)
        case .contract:
            ContractScreen(onNext: next)
        case .paywall:
            PaywallView(name: "friend", onClose: next, onPurchased: next)
        case .momentum:
            MomentumScreen(onNext: next)
        case .tasks:
            StarterTasksScreen(selected: $starterTasks, onNext: next)
        case .ready:
            PlanReadyScreen(onStart: finish)
        }
    }

    // MARK: Navigation

    private func next() {
        guard index < Self.steps.count - 1 else { return }
        forward = true
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index += 1 }
    }

    private func back() {
        guard index > 0 else { return }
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

/// Jo above the quiz card. Each answer makes Jo hop and "write it down".
struct JoWriting: View {
    var answerCount: Int
    @State private var hop = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            JoMascot(mood: hop ? .excited : .curious, size: 150)
            Text("✏️")
                .font(.system(size: 28))
                .rotationEffect(.degrees(hop ? -25 : 0))
                .offset(x: 4, y: -18)
        }
        .offset(y: hop ? -10 : 0)
        .onChange(of: answerCount) {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { hop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { hop = false }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    OnboardingFlowView(onFinished: {})
        .environment(GojoStore())
}
