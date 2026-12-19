import SwiftUI

// MARK: - Shared answer type (also used by Components.swift)

struct Option: Identifiable, Hashable {
    let id: String
    /// The name of a drawn icon in the asset catalogue (the field once held an emoji).
    let emoji: String
    let title: String
    var subtitle: String? = nil
}

// MARK: - Steps

/// One screen of the welcome journey. The order of `OnboardingFlowView.steps` is the order of the flow.
enum JourneyStep {
    case gift
    case pronoun
    case nickname
    case name
    case intro
    case question(id: String, title: String, options: [Option])
    case multi(id: String, title: String, options: [Option])
    case relate(text: String, image: String, tint: Color)
    /// Where the "Do you relate?" screens go; `steps` swaps it for the real ones.
    case relateSlot
    case relateCard(RelateStatement)
    case hereForYou
    /// "Here's where we start": first habits as picture cards (only once their pictures are in).
    case firstHabits
    /// "Mei is making your plan": the person's first habits fill a card while Mei types.
    case planBuilding
    case hello
    case celebrate(title: String, big: String?)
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
        case .celebrate, .ready, .planBuilding: return false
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
    /// "Do you relate?": statement id to Yes or No. `relateYes` is how many were Yes.
    @State private var relateAnswers: [String: Bool] = [:]
    /// The statements answered Yes, in the quiz's order, for "Goj's got you".
    private var relatePicked: [RelateStatement] {
        #if DEBUG
        let forced = UserDefaults.standard.integer(forKey: "debug.relateYes")   // -debug.relateYes 3
        if forced > 0 { return Array(RelateStatement.ready.prefix(forced)) }
        #endif
        return RelateStatement.ready.filter { relateAnswers[$0.id] == true }
    }
    private var relateYes: Int { relateAnswers.values.filter { $0 }.count }
    @State private var name = ""
    /// "Here's where we start": the cards shown and the ones still picked (nil until it opens).
    @State private var fixAnswers: [String: Bool] = [:]
    private var fixCards: [StarterFix] {
        StarterFix.cards(relateYes: relatePicked.map(\.id), answers: answers, blockers: multiAnswers["blockers"] ?? [])
    }
    @State private var jo = JoController()   // one Jo for the whole quiz, so Jo stays on screen between questions
    @State private var isAdvancing = false

    /// The flow, with the "Do you relate?" slot filled in: one picture card per statement
    /// whose picture is in the app, or the two older screens when there are none.
    static let steps: [JourneyStep] = plan.flatMap { step -> [JourneyStep] in
        if case .firstHabits = step { return StarterFix.ready.isEmpty ? [] : [step] }
        guard case .relateSlot = step else { return [step] }
        let ready = RelateStatement.ready
        if !ready.isEmpty { return ready.map { .relateCard($0) } }
        return [
            .relate(text: "“When I have a lot to do, I don't know where to start, and that makes me anxious.”",
                    image: "journey_anxious", tint: GojoColor.relatePeach),
            .relate(text: "“It's hard to stick with one thing. Something else always grabs my attention.”",
                    image: "journey_distracted", tint: GojoColor.relateMauve)
        ]
    }

    // Six steps were taken out on the owner's word (2026-12-11): how it works, the chart, the
    // benefits picture, "Made for ADHD brains", "habits that actually stick" and the starter tasks.
    // Their screens are still in the code. Home then starts with the store's own first habits.
    private static let plan: [JourneyStep] = [
        .gift, .pronoun, .nickname, .name, .intro,
        .question(id: "sleep", title: "Hi! How long do you usually sleep?", options: [
            .init(id: "lt6", emoji: "icon-phone", title: "Less than 6 hours"),
            .init(id: "6to8", emoji: "icon-hourglass", title: "6 to 8 hours"),
            .init(id: "8to10", emoji: "icon-moon", title: "8 to 10 hours"),
            .init(id: "gt10", emoji: "icon-curtains", title: "More than 10 hours")
        ]),
        .question(id: "wakeup", title: "How long does it take to get out of bed?", options: [
            .init(id: "0to10", emoji: "icon-bolt", title: "0 to 10 minutes"),
            .init(id: "10to20", emoji: "icon-alarm", title: "10 to 20 minutes"),
            .init(id: "20to30", emoji: "icon-clock", title: "20 to 30 minutes"),
            .init(id: "gt30", emoji: "icon-cloudsun", title: "More than 30 minutes")
        ]),
        .question(id: "energy", title: "How's your energy during the day?", options: [
            .init(id: "high", emoji: "icon-bolt", title: "High", subtitle: "I've got plenty most days"),
            .init(id: "medium", emoji: "icon-cloudsun", title: "Medium", subtitle: "It fades as the day goes on"),
            .init(id: "low", emoji: "icon-rain", title: "Low", subtitle: "I could use a boost")
        ]),
        .question(id: "satisfaction", title: "How happy are you with your days right now?", options: [
            .init(id: "very", emoji: "icon-heart", title: "Very", subtitle: "Things are going well"),
            .init(id: "somewhat", emoji: "icon-sparkle", title: "Somewhat", subtitle: "I'd like a few things to improve"),
            .init(id: "notReally", emoji: "icon-rain", title: "Not really", subtitle: "I want a real change")
        ]),
        .question(id: "goal", title: "What would make your life better?", options: [
            .init(id: "productive", emoji: "icon-target", title: "Getting more done"),
            .init(id: "active", emoji: "icon-sneaker", title: "Moving more"),
            .init(id: "consistent", emoji: "icon-checklist", title: "Being more consistent"),
            .init(id: "calm", emoji: "icon-wind", title: "Feeling calmer"),
            .init(id: "unsure", emoji: "icon-chat", title: "Not sure yet")
        ]),
        .question(id: "distraction", title: "How easily do you get distracted?", options: [
            .init(id: "very", emoji: "icon-tangle", title: "Very easily"),
            .init(id: "sometimes", emoji: "icon-phone", title: "I lose focus sometimes"),
            .init(id: "rarely", emoji: "icon-telescope", title: "Rarely"),
            .init(id: "never", emoji: "icon-headphones", title: "I stay locked in")
        ]),
        .question(id: "procrastinate", title: "Do you put things off?", options: [
            .init(id: "no", emoji: "icon-calendar", title: "Not really, I keep up fine"),
            .init(id: "sometimes", emoji: "icon-clock", title: "Now and then"),
            .init(id: "yes", emoji: "icon-battery", title: "Yes, and I want to change that!")
        ]),
        .question(id: "support", title: "Who's got your back?", options: [
            .init(id: "strong", emoji: "icon-heart", title: "Lots of people", subtitle: "I can count on the people around me"),
            .init(id: "some", emoji: "icon-chat", title: "A few people", subtitle: "Sometimes I worry they won't be there"),
            .init(id: "few", emoji: "icon-paw", title: "Not many", subtitle: "I often feel on my own")
        ]),
        .question(id: "motivation", title: "Why do you want better habits?", options: [
            .init(id: "goals", emoji: "icon-trophy", title: "To reach my goals"),
            .init(id: "feel", emoji: "icon-heart", title: "To feel better about myself"),
            .init(id: "health", emoji: "icon-sneaker", title: "To be healthier"),
            .init(id: "become", emoji: "icon-sprout", title: "To become who I want to be")
        ]),
        .multi(id: "blockers", title: "What gets in your way? Pick all that fit.", options: [
            .init(id: "adhd", emoji: "icon-tangle", title: "My ADHD brain"),
            .init(id: "motivation", emoji: "icon-battery", title: "Low motivation"),
            .init(id: "plan", emoji: "icon-map", title: "No plan for the day"),
            .init(id: "time", emoji: "icon-hourglass", title: "Not enough time"),
            .init(id: "nothing", emoji: "icon-sparkle", title: "Nothing, I'm ready")
        ]),
        .relateSlot,
        .hereForYou,
        .firstHabits,
        .planBuilding,
        .hello,
        .celebrate(title: "This is a great start. Well done!", big: nil),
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
        .onAppear {
            #if DEBUG
            // For screenshots: `-debug.obStep N` on the launch command opens the welcome at screen N.
            let jump = UserDefaults.standard.integer(forKey: "debug.obStep")
            if jump > 0 { index = min(jump, Self.steps.count - 1) }
            if jump < 0 { index = 0 }
            #endif
            tiltForNewQuestion()
            JoFrames.preload()      // the clipboard cat's frames, decoded in the background
        }
        .onDisappear { JoFrames.purge() }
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
                        SVGShape(d: "M15 5l-7 7 7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                            .stroke(GojoColor.inkSoft, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            .frame(width: 18, height: 18)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(GojoColor.option))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Back")
                }
                Spacer()
            }
            .frame(height: 44)
            .overlay {
                if step.isQuiz {
                    QuizSteps(done: quizDone, sections: Self.sections)
                        .frame(width: 200)
                }
            }

            if step.isQuiz {
                // The question's bubble (drawn by the quiz screen) sits in this gap, above Goj.
                Color.clear.frame(height: QuizLayout.catDrop)
                // The clipboard cat is back on the questions (owner, 2026-12-11); `QuizGoj`, Home's
                // Goj from parts, stood here for a day. He has no coat pictures, so he is tinted.
                JoClipboardHeader(jo: jo)
                    .frame(width: QuizLayout.catSize.width, height: QuizLayout.catSize.height)
                    .accessibilityHidden(true)
                    .transition(.identity)     // there at once: the intro's Goj lands exactly here
            }
        }
        .padding(.horizontal, 16)
    }

    /// The quiz in three parts: how many questions each has, and its label.
    static let sections: [(name: String, count: Int)] = [("ABOUT YOU", 4), ("YOUR GOALS", 5), ("WHAT'S HARD", 1)]

    // MARK: Router

    @ViewBuilder
    private var screen: some View {
        switch step {
        case .gift:
            GojColourScreen(onNext: next)
        case .pronoun:
            MeiPronounScreen(onNext: next)
        case .nickname:
            MeiNicknameScreen(onNext: next)
        case .name:
            YourNameScreen(name: $name, onNext: next)
        case .intro:
            QuizIntroScreen(name: name, questions: Self.quizTotal, jo: jo, onNext: next)
        case let .question(id, title, options):
            QuestionScreen(title: title, options: options, selected: answers[id]) { picked in
                guard !isAdvancing else { return }   // ignore double taps while Jo writes
                isAdvancing = true
                answers[id] = picked
                jo.play(.write)
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: UInt64((JoController.Clip.write.duration + 0.05) * 1_000_000_000))
                    isAdvancing = false
                    // Goj reacts to the answer as the next question comes in: a nod, a heart, a wow.
                    let reactions = ["QuizNod", "QuizHeart", "QuizWow"]
                    jo.hold(reactions[index % reactions.count], seconds: 1.0)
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
        case let .relate(text, image, tint):
            RelateScreen(text: text, image: image, tint: tint, onAnswer: { _ in next() })
        case .relateSlot:
            EmptyView()
        case let .relateCard(statement):
            RelateCardScreen(statement: statement) { yes in
                relateAnswers[statement.id] = yes
                next()
            }
            .id(statement.id)
        case .hereForYou:
            HereForYouScreen(relate: relatePicked, onNext: next)
        case .firstHabits:
            FirstHabitsScreen(cards: fixCards, onAnswer: { fix, yes in fixAnswers[fix.id] = yes }, onDone: next)
        case .planBuilding:
            PlanBuildingScreen(habits: StarterFix.plan(
                picked: fixCards.map(\.id).filter { fixAnswers[$0] == true },
                declined: fixCards.map(\.id).filter { fixAnswers[$0] == false },
                answers: answers, blockers: multiAnswers["blockers"] ?? []), onDone: next)
        case .hello:
            HelloTimeScreen(onNext: next)
        case let .celebrate(title, big):
            CelebrateScreen(title: title, big: big, onNext: next)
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
            // After an answer he is still holding his reaction for a second: wait for it to end.
            let wait: UInt64 = jo.pose != nil ? 1_250_000_000 : 400_000_000
            try? await Task.sleep(nanoseconds: wait)
            guard index == shown else { return }
            // Every other question he thinks with the pencil on his chin; otherwise the head tilt.
            if shown % 2 == 1 {
                jo.hold("QuizThink", seconds: 1.3, onlyIfIdle: true)
            } else {
                jo.play(.tilt, onlyIfIdle: true)
            }
        }
    }

    private func next() {
        guard index < Self.steps.count - 1 else { return }
        forward = true
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index = passEmpty(index + 1, by: 1) }
    }

    /// The first-habit cards follow the Yes answers: with none, that step is passed over.
    private func passEmpty(_ i: Int, by step: Int) -> Int {
        guard Self.steps.indices.contains(i) else { return i }
        // Going back, the plan moment is passed over (it only plays forward).
        if step < 0, case .planBuilding = Self.steps[i] { return passEmpty(i - 1, by: step) }
        guard case .firstHabits = Self.steps[i], fixCards.isEmpty else { return i }
        return i + step
    }

    private func back() {
        guard index > 0, !isAdvancing else { return }
        forward = false
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index = passEmpty(index - 1, by: -1) }
    }

    private func finish() {
        let defaults = UserDefaults.standard
        for (key, value) in answers { defaults.set(value, forKey: "adhdy.answer.\(key)") }
        for (key, value) in multiAnswers { defaults.set(Array(value), forKey: "adhdy.answer.\(key)") }
        for (key, value) in relateAnswers { defaults.set(value ? "yes" : "no", forKey: "adhdy.answer.\(key)") }
        if !relateAnswers.isEmpty { defaults.set(relateYes, forKey: "adhdy.answer.relateYes") }
        // Picked first habits, in the cards' order (none picked: Home gets the quiz's own plan).
        let shown = fixCards.map(\.id)
        defaults.set(shown.filter { fixAnswers[$0] == true }, forKey: StarterFix.pickedKey)
        defaults.set(shown.filter { fixAnswers[$0] == false }, forKey: StarterFix.declinedKey)
        let called = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !called.isEmpty { defaults.set(called, forKey: "goj.profileName") }
        defaults.set(true, forKey: "adhdy.didOnboard")
        Haptics.success()
        onFinished()
    }
}

#Preview {
    OnboardingFlowView(onFinished: {})
}
