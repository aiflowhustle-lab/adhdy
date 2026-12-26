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
    /// Where the "Do you relate?" cards go; `steps` swaps it for the real ones.
    case relateSlot
    case relateCard(RelateStatement)
    /// "Mei's got you": what helps with the cards answered Yes, or a few kind words with none.
    case firstHabits
    /// "Mei is making your plan": the person's first habits fill a card while Mei types.
    case planBuilding
    case hello
    case ready

    var isQuiz: Bool {
        switch self {
        case .question, .multi: return true
        default: return false
        }
    }

    /// Screens you can't go back from.
    var showsBack: Bool {
        switch self {
        case .ready, .planBuilding: return false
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
    private var blockers: Set<String> { multiAnswers["blockers"] ?? [] }
    /// Every statement whose picture is in the app.
    private let cards = RelateStatement.ready
    /// The ones answered Yes, in the quiz's order.
    private var relatePicked: [RelateStatement] {
        #if DEBUG
        let forced = UserDefaults.standard.integer(forKey: "debug.relateYes")   // -debug.relateYes 3
        if forced > 0 { return Array(cards.prefix(forced)) }
        #endif
        return cards.filter { relateAnswers[$0.id] == true }
    }
    @State private var name = ""
    /// Habits typed on the plan screen.
    @State private var ownHabits: [String] = []
    /// What Home will start with, and why (`StarterPlan`).
    private var plan: StarterPlan {
        StarterPlan(yes: relatePicked.map(\.id), answers: answers, blockers: blockers)
    }
    @State private var jo = JoController()   // one Jo for the whole quiz, so Jo stays on screen between questions
    @State private var isAdvancing = false
    /// Mei's one-line answer, shown in the question's bubble for a moment after a pick.
    @State private var reply: String?
    /// Goes up with every pick: the clipboard cat hops.
    @State private var picks = 0

    /// The flow, with one page for every picture card where the slot is.
    private var steps: [JourneyStep] {
        Self.pages.flatMap { step -> [JourneyStep] in
            if case .relateSlot = step { return cards.map { .relateCard($0) } }
            return [step]
        }
    }

    // Made shorter on 2026-12-23 and put back on 2026-12-26, both screens and questions: the owner
    // missed them. Don't take steps out again without asking.
    private static let pages: [JourneyStep] = [
        .gift, .pronoun, .nickname, .name, .intro,
        .question(id: "sleep", title: "How long do you usually sleep?", options: [
            .init(id: "lt6", emoji: "icon-phone", title: "Less than 6 hours"),
            .init(id: "6to8", emoji: "icon-hourglass", title: "6 to 8 hours"),
            .init(id: "8to10", emoji: "icon-moon", title: "8 to 10 hours"),
            .init(id: "gt10", emoji: "icon-curtains", title: "More than 10 hours")
        ]),
        .question(id: "wakeup", title: "How long does it take to get out of bed?", options: [
            .init(id: "0to10", emoji: "icon-bolt", title: "Under 10 minutes"),
            .init(id: "10to20", emoji: "icon-alarm", title: "10 to 20 minutes"),
            .init(id: "20to30", emoji: "icon-clock", title: "20 to 30 minutes"),
            .init(id: "gt30", emoji: "icon-cloudsun", title: "More than 30 minutes")
        ]),
        .question(id: "energy", title: "How's your energy during the day?", options: [
            .init(id: "high", emoji: "icon-bolt", title: "High", subtitle: "I've got plenty most days"),
            .init(id: "medium", emoji: "icon-cloudsun", title: "Medium", subtitle: "It fades as the day goes on"),
            .init(id: "low", emoji: "icon-rain", title: "Low", subtitle: "I could use a boost")
        ]),
        .question(id: "goal", title: "What would make your life better?", options: [
            .init(id: "productive", emoji: "icon-target", title: "Getting more done"),
            .init(id: "active", emoji: "icon-sneaker", title: "Moving more"),
            .init(id: "consistent", emoji: "icon-checklist", title: "Being more consistent"),
            .init(id: "calm", emoji: "icon-wind", title: "Feeling calmer"),
            .init(id: "unsure", emoji: "icon-chat", title: "Not sure yet")
        ]),
        .question(id: "support", title: "Who's got your back?", options: [
            .init(id: "strong", emoji: "icon-heart", title: "Lots of people", subtitle: "I can count on the people around me"),
            .init(id: "some", emoji: "icon-chat", title: "A few people", subtitle: "Sometimes I worry they won't be there"),
            .init(id: "few", emoji: "icon-paw", title: "Not many", subtitle: "I often feel on my own")
        ]),
        .multi(id: "blockers", title: "What gets in your way? Pick all that fit.", options: [
            .init(id: "adhd", emoji: "icon-tangle", title: "My ADHD brain"),
            .init(id: "motivation", emoji: "icon-battery", title: "Low motivation"),
            .init(id: "plan", emoji: "icon-map", title: "No plan for the day"),
            .init(id: "time", emoji: "icon-hourglass", title: "Not enough time"),
            .init(id: "nothing", emoji: "icon-sparkle", title: "Nothing, I'm ready")
        ]),
        .relateSlot,
        .firstHabits,
        .planBuilding,
        .hello,
        .ready
    ]

    private var step: JourneyStep { steps[min(index, steps.count - 1)] }
    /// The "Do you relate?" cards are one page: only the cards move, the title and buttons stay.
    private var pageKey: Int {
        guard case .relateCard = step else { return index }
        return steps.firstIndex { if case .relateCard = $0 { return true } else { return false } } ?? index
    }
    private var quizDone: Int { steps.prefix(index + 1).filter(\.isQuiz).count }

    var body: some View {
        ZStack(alignment: .top) {
            // A box of its own, and the white as a background: beside the white in one stack, a page
            // that leaves was drawn behind it, so it was gone at once instead of sliding out.
            ZStack {
                screen
                    .id(pageKey)
                    .transition(.asymmetric(
                        insertion: slide(from: forward ? .trailing : .leading),
                        removal: slide(from: forward ? .leading : .trailing)
                    ))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            topBar
        }
        .background(GojoColor.cream.ignoresSafeArea())
        .preferredColorScheme(.light)
        .onAppear {
            #if DEBUG
            // For screenshots: `-debug.obStep N` on the launch command opens the welcome at screen N.
            let jump = UserDefaults.standard.integer(forKey: "debug.obStep")
            if jump > 0 { index = min(jump, steps.count - 1) }
            if jump < 0 { index = 0 }
            #endif
            resume()
            tiltForNewQuestion()
            JoFrames.preload()      // the clipboard cat's frames, decoded in the background
        }
        .onDisappear { JoFrames.purge() }
        .onChange(of: index) { tiltForNewQuestion(); keep() }
        .onChange(of: name) { keep() }
        .onChange(of: ownHabits) { keep() }
    }

    /// Pages fade as they slide, except from the last question to the first card: Mei leaves with
    /// the question there, so both stay solid (2026-12-23).
    private func slide(from edge: Edge) -> AnyTransition {
        switch step {
        case .multi, .relateCard: return .move(edge: edge)
        default: return .move(edge: edge).combined(with: .opacity)
        }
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
                    .keyframeAnimator(initialValue: CGSize(width: 0, height: 1), trigger: picks) { view, h in
                        view.scaleEffect(x: 2 - h.height, y: h.height, anchor: .bottom).offset(y: -h.width)
                    } keyframes: { _ in
                        KeyframeTrack(\.width) {
                            LinearKeyframe(0, duration: 0.07)
                            CubicKeyframe(UIAccessibility.isReduceMotionEnabled ? 0 : 11, duration: 0.14)
                            CubicKeyframe(0, duration: 0.14)
                        }
                        KeyframeTrack(\.height) {
                            CubicKeyframe(UIAccessibility.isReduceMotionEnabled ? 1 : 0.94, duration: 0.07)
                            CubicKeyframe(1, duration: 0.28)
                            CubicKeyframe(UIAccessibility.isReduceMotionEnabled ? 1 : 0.95, duration: 0.07)
                            SpringKeyframe(1, duration: 0.35, spring: .init(response: 0.24, dampingRatio: 0.45))
                        }
                    }
                    .accessibilityHidden(true)
                    // There at once: the intro's Goj lands exactly here. He leaves with his last question.
                    .transition(.asymmetric(insertion: .identity, removal: .offset(x: forward ? -500 : 500)))
            }
        }
        .padding(.horizontal, 16)
    }

    /// The quiz in three parts: how many questions each has, and its label.
    static let sections: [(name: String, count: Int)] = [("ABOUT YOU", 3), ("YOUR GOALS", 3)]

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
            QuizIntroScreen(name: name, jo: jo, onNext: next)
        case let .question(id, title, options):
            QuestionScreen(title: reply ?? title, options: options, selected: answers[id], answering: reply != nil) { picked in
                guard !isAdvancing else { return }   // ignore double taps while Jo writes
                isAdvancing = true
                answers[id] = picked
                picks += 1
                jo.play(.write)
                // Mei answers in one line, so the answer visibly lands somewhere (review, 2026-12-19).
                withAnimation(.easeOut(duration: 0.2)) { reply = MeiReply.line(question: id, answer: picked) }
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: UInt64((max(JoController.Clip.write.duration, 1.25) + 0.05) * 1_000_000_000))
                    isAdvancing = false
                    reply = nil
                    // Goj reacts to the answer as the next question comes in: a nod, a heart, a wow.
                    let reactions = ["QuizNod", "QuizHeart", "QuizWow"]
                    jo.hold(reactions[index % reactions.count], seconds: 1.0)
                    next()
                }
            }
        case let .multi(id, title, options):
            MultiScreen(
                title: reply ?? title,
                options: options,
                selected: multiAnswers[id, default: []],
                onToggle: { optionID in
                    var set = multiAnswers[id, default: []]
                    if set.contains(optionID) { set.remove(optionID) }
                    // "Nothing, I'm ready" stands alone: it clears the others, and they clear it.
                    else if optionID == "nothing" { set = ["nothing"] }
                    else { set.remove("nothing"); set.insert(optionID) }
                    multiAnswers[id] = set
                    picks += 1
                    jo.play(.write)
                },
                onNext: {
                    guard !isAdvancing else { return }
                    isAdvancing = true
                    withAnimation(.easeOut(duration: 0.2)) { reply = MeiReply.blockers(multiAnswers[id, default: []]) }
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 1_300_000_000)
                        isAdvancing = false
                        next()
                        reply = nil
                    }
                }
            )
        case .relateSlot:
            EmptyView()
        case let .relateCard(statement):
            RelateCardScreen(statement: statement, after: nextStatement) { yes in
                relateAnswers[statement.id] = yes
                next()
            }
        case .firstHabits:
            if plan.cards.isEmpty { HereForYouScreen(onNext: next) } else { FirstHabitsScreen(cards: plan.cards, onNext: next) }
        case .planBuilding:
            PlanBuildingScreen(answers: StarterPlan.said(answers: answers, blockers: blockers), onDone: next)
        case .hello:
            HelloTimeScreen(suggested: plan.hello, why: plan.helloWhy, onNext: next)
        case .ready:
            PlanReadyScreen(name: name, plan: plan, own: $ownHabits, onStart: finish)
        }
    }

    /// The card waiting under the one on screen.
    private var nextStatement: RelateStatement? {
        guard steps.indices.contains(index + 1), case let .relateCard(s) = steps[index + 1] else { return nil }
        return s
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
        guard index < steps.count - 1 else { return }
        forward = true
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index = passEmpty(index + 1, by: 1) }
    }

    private func passEmpty(_ i: Int, by step: Int) -> Int {
        guard steps.indices.contains(i) else { return i }
        // Going back, the plan moment is passed over (it only plays forward).
        if step < 0, case .planBuilding = steps[i] { return passEmpty(i - 1, by: step) }
        return i
    }

    private func back() {
        guard index > 0, !isAdvancing else { return }
        forward = false
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { index = passEmpty(index - 1, by: -1) }
    }

    // MARK: Closed halfway

    private func keep() {
        guard index > 0 else { return }
        WelcomeDraft(index: index, answers: answers, multi: multiAnswers.mapValues { $0.sorted() }, relate: relateAnswers,
                     name: name, own: ownHabits).save()
    }

    /// The app was closed in the middle: on at the same screen, with everything said so far.
    private func resume() {
        guard index == 0, let d = WelcomeDraft.saved else { return }
        #if DEBUG
        if UserDefaults.standard.object(forKey: "debug.obStep") != nil { return }
        #endif
        answers = d.answers
        multiAnswers = d.multi.mapValues(Set.init)
        relateAnswers = d.relate
        name = d.name
        ownHabits = d.own
        index = min(d.index, steps.count - 1)
    }

    private func finish() {
        let defaults = UserDefaults.standard
        // An earlier welcome may have left answers that were not asked this time.
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("adhdy.answer.") { defaults.removeObject(forKey: key) }
        WelcomeDraft.clear()
        for (key, value) in answers { defaults.set(value, forKey: "adhdy.answer.\(key)") }
        for (key, value) in multiAnswers { defaults.set(Array(value), forKey: "adhdy.answer.\(key)") }
        for card in cards { if let yes = relateAnswers[card.id] { defaults.set(yes ? "yes" : "no", forKey: "adhdy.answer.\(card.id)") } }
        defaults.set(ownHabits, forKey: StarterFix.ownKey)
        let called = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !called.isEmpty { defaults.set(called, forKey: "goj.profileName") }
        defaults.set(true, forKey: "adhdy.didOnboard")
        Haptics.success()
        onFinished()
    }
}

/// Where someone is in the welcome, kept so that closing the app halfway loses nothing (2026-12-23).
struct WelcomeDraft: Codable, Equatable {
    var index: Int
    var answers: [String: String]
    var multi: [String: [String]]
    var relate: [String: Bool]
    var name: String
    var own: [String]

    /// ".2" since the steps changed on 2026-12-26: an older draft's screen number would land elsewhere.
    static let key = "adhdy.welcome.draft.2"
    static var saved: WelcomeDraft? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(WelcomeDraft.self, from: $0) }
    }
    func save() { UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key) }
    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: "adhdy.welcome.draft")
    }
}

#Preview {
    OnboardingFlowView(onFinished: {})
}
