import SwiftUI

struct OnboardingFlowView: View {
    @State private var model = OnboardingModel()
    var onFinished: () -> Void

    var body: some View {
        ZStack {
            GojoColor.cream.ignoresSafeArea()

            VStack(spacing: 0) {
                if model.step.showsBack || model.step.showsProgress {
                    topBar
                }

                // ZStack keeps the outgoing and incoming screens on top of each other during the slide.
                ZStack {
                    screen(for: model.step)
                        .id(model.step)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: model.movingForward ? .trailing : .leading).combined(with: .opacity),
                                removal: .move(edge: model.movingForward ? .leading : .trailing).combined(with: .opacity)
                            )
                        )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            }
        }
        .preferredColorScheme(.light)
    }

    // MARK: Top bar (back + progress)

    private var topBar: some View {
        HStack(spacing: 16) {
            Button {
                Haptics.tap()
                model.back()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(GojoColor.ink)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white))
            }
            .opacity(model.step.showsBack ? 1 : 0)
            .disabled(!model.step.showsBack)
            .accessibilityLabel("Back")

            if model.step.showsProgress {
                QuizProgressBar(progress: model.quizProgress)
            } else {
                Spacer()
            }

            // Balances the back button so the bar stays centered.
            Color.clear.frame(width: 40, height: 40)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    // MARK: Router

    @ViewBuilder
    private func screen(for step: OnboardingStep) -> some View {
        switch step {
        case .welcome:
            WelcomeScreen(onStart: model.next, onSignIn: finish)

        case .howItWorks:
            HowItWorksScreen(onContinue: model.next)

        case .name:
            NameScreen(name: $model.name, onContinue: model.next)

        case .peakTime:
            SingleChoiceQuestion(
                joLine: "No wrong answers. Brains are weird.",
                title: "When is your brain most switched on?",
                options: Options.peakTime,
                selection: $model.peakTime,
                onAnswered: model.next
            )

        case .brainWeather:
            SingleChoiceQuestion(
                joMood: .cool,
                title: "What's your brain weather most days?",
                options: Options.brainWeather,
                selection: $model.brainWeather,
                onAnswered: model.next
            )

        case .timeBlindness:
            SingleChoiceQuestion(
                joLine: "Be honest, I won't judge.",
                title: "Where does your time go?",
                options: Options.timeBlindness,
                selection: $model.timeBlindness,
                onAnswered: model.next
            )

        case .bigTask:
            SingleChoiceQuestion(
                title: "A task feels too big. What usually happens?",
                options: Options.bigTask,
                selection: $model.bigTask,
                onAnswered: model.next
            )

        case .interestBrain:
            InterestBrainScreen(name: model.displayName, onContinue: model.next)

        case .helpAreas:
            MultiChoiceQuestion(
                joLine: "Let's start where it helps most.",
                title: "What should adhdy help with first?",
                options: Options.helpAreas,
                selection: $model.helpAreas,
                onContinue: model.next
            )

        case .pickYourChaos:
            PickYourChaosScreen(answers: $model.chaosAnswers, onFinished: model.next)

        case .reminderStyle:
            SingleChoiceQuestion(
                joMood: .cool,
                joLine: "I can be quiet or loud. Your call.",
                title: "How should Jo nudge you?",
                options: Options.reminderStyle,
                selection: $model.reminderStyle,
                onAnswered: model.next
            )

        case .rewardStyle:
            SingleChoiceQuestion(
                joMood: .happy,
                title: "What makes a win feel good?",
                options: Options.rewardStyle,
                selection: $model.rewardStyle,
                onAnswered: model.next
            )

        case .noShame:
            NoShameScreen(onContinue: model.next)

        case .building:
            BuildingPlanScreen(name: model.displayName, onFinished: model.next)

        case .planSummary:
            PlanSummaryScreen(model: model, onContinue: model.next)

        case .firstTask:
            MultiChoiceQuestion(
                joMood: .excited,
                joLine: "Let's get a win on the board today.",
                title: "Pick a tiny first step",
                subtitle: "Each takes under 2 minutes. Pick one or a few.",
                options: Options.firstTasks,
                buttonTitle: "These are my first steps",
                selection: $model.firstTasks,
                onContinue: model.next
            )

        case .promise:
            PromiseScreen(model: model, onCommitted: model.next)

        case .celebration:
            CelebrationScreen(name: model.displayName, onContinue: model.next)

        case .notifications:
            NotificationPrimingScreen(reminderStyle: model.reminderStyle, onDone: model.next)

        case .paywall:
            PaywallView(name: model.displayName, onClose: finish, onPurchased: finish)

        case .done:
            Color.clear.onAppear(perform: finish)
        }
    }

    private func finish() {
        model.save()
        onFinished()
    }
}

#Preview {
    OnboardingFlowView(onFinished: {})
        .environment(GojoStore())
}
