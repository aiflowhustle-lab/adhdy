import SwiftUI
import Observation

// MARK: - Steps

enum OnboardingStep: Int, CaseIterable, Hashable {
    case welcome
    case howItWorks
    case name
    case peakTime
    case brainWeather
    case timeBlindness
    case bigTask
    case interestBrain      // interstitial
    case helpAreas
    case pickYourChaos
    case reminderStyle
    case rewardStyle
    case noShame            // interstitial
    case building           // "building your plan" loader
    case planSummary
    case firstTask
    case promise            // hold-to-commit
    case celebration
    case notifications      // pre-permission priming
    case paywall
    case done

    /// Steps that show the quiz progress bar.
    static let quizSteps: [OnboardingStep] = [
        .name, .peakTime, .brainWeather, .timeBlindness, .bigTask,
        .interestBrain, .helpAreas, .pickYourChaos, .reminderStyle, .rewardStyle
    ]

    var showsProgress: Bool { Self.quizSteps.contains(self) }

    var showsBack: Bool {
        switch self {
        case .welcome, .building, .celebration, .paywall, .done: return false
        default: return true
        }
    }
}

// MARK: - Answer options

struct Option: Identifiable, Hashable {
    let id: String
    let emoji: String
    let title: String
    var subtitle: String? = nil
}

enum Options {
    static let peakTime: [Option] = [
        .init(id: "morning", emoji: "🌅", title: "Mornings"),
        .init(id: "afternoon", emoji: "☀️", title: "Afternoons"),
        .init(id: "night", emoji: "🌙", title: "Late at night"),
        .init(id: "random", emoji: "🎲", title: "Totally random")
    ]

    static let brainWeather: [Option] = [
        .init(id: "clear", emoji: "☀️", title: "Clear", subtitle: "I can focus most days"),
        .init(id: "foggy", emoji: "🌫️", title: "Foggy", subtitle: "Slow to get going"),
        .init(id: "stormy", emoji: "⛈️", title: "Stormy", subtitle: "Everything at once"),
        .init(id: "scattered", emoji: "🌪️", title: "Scattered", subtitle: "47 tabs open")
    ]

    static let timeBlindness: [Option] = [
        .init(id: "fiveMin", emoji: "⏳", title: "“5 minutes” turns into an hour"),
        .init(id: "late", emoji: "🏃", title: "I'm always running late"),
        .init(id: "forget", emoji: "📅", title: "I forget things until it's too late"),
        .init(id: "fine", emoji: "👌", title: "I'm honestly pretty good with time")
    ]

    static let bigTask: [Option] = [
        .init(id: "freeze", emoji: "🧊", title: "I freeze and do nothing"),
        .init(id: "scroll", emoji: "📱", title: "I scroll instead"),
        .init(id: "sidequest", emoji: "🔀", title: "I do 5 other tasks instead"),
        .init(id: "fade", emoji: "🚀", title: "I start strong, then lose steam")
    ]

    static let helpAreas: [Option] = [
        .init(id: "starting", emoji: "▶️", title: "Starting tasks"),
        .init(id: "remembering", emoji: "🧠", title: "Remembering things"),
        .init(id: "routines", emoji: "🔁", title: "Daily routines"),
        .init(id: "focus", emoji: "🎧", title: "Staying focused"),
        .init(id: "home", emoji: "🏠", title: "Home chaos"),
        .init(id: "sleep", emoji: "😴", title: "Winding down at night")
    ]

    static let reminderStyle: [Option] = [
        .init(id: "gentle", emoji: "🪶", title: "Gentle nudges"),
        .init(id: "loud", emoji: "📣", title: "Loud & impossible to ignore"),
        .init(id: "buddy", emoji: "👯", title: "A focus-buddy timer"),
        .init(id: "minimal", emoji: "🤫", title: "Barely. I'll check in myself")
    ]

    static let rewardStyle: [Option] = [
        .init(id: "confetti", emoji: "🎉", title: "Confetti & celebrations"),
        .init(id: "coins", emoji: "🪙", title: "Collecting coins for Jo"),
        .init(id: "progress", emoji: "📈", title: "Watching my progress grow"),
        .init(id: "quiet", emoji: "✅", title: "A quiet checkmark")
    ]

    static let chaosStatements: [Option] = [
        .init(id: "lists", emoji: "🗂️", title: "My to-do list lives in 6 different places."),
        .init(id: "fridge", emoji: "🧊", title: "I've opened the fridge and forgotten why."),
        .init(id: "deadline", emoji: "⏰", title: "I do my best work 10 minutes before a deadline."),
        .init(id: "doompile", emoji: "📦", title: "There's a “doom pile” I'm avoiding right now.")
    ]

    static let firstTasks: [Option] = [
        .init(id: "water", emoji: "💧", title: "Drink a glass of water"),
        .init(id: "bed", emoji: "🛏️", title: "Make the bed (badly counts)"),
        .init(id: "fiveThings", emoji: "🧺", title: "Put 5 things away"),
        .init(id: "outside", emoji: "🚶", title: "Step outside for 2 minutes"),
        .init(id: "oneThing", emoji: "📝", title: "Write tomorrow's 1 thing"),
        .init(id: "dance", emoji: "🎵", title: "Play one song and move")
    ]

    static func title(for id: String?, in list: [Option]) -> String? {
        guard let id else { return nil }
        return list.first { $0.id == id }?.title
    }
}

// MARK: - Model

@Observable
final class OnboardingModel {
    var step: OnboardingStep = .welcome
    private(set) var movingForward = true
    private var history: [OnboardingStep] = []

    // Answers
    var name: String = ""
    var peakTime: String?
    var brainWeather: String?
    var timeBlindness: String?
    var bigTask: String?
    var helpAreas: Set<String> = []
    var chaosAnswers: [String: Bool] = [:]
    var reminderStyle: String?
    var rewardStyle: String?
    var firstTasks: Set<String> = []

    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "friend" : trimmed
    }

    var quizProgress: Double {
        guard let index = OnboardingStep.quizSteps.firstIndex(of: step) else { return 0 }
        return Double(index + 1) / Double(OnboardingStep.quizSteps.count)
    }

    var chaosScore: Int { chaosAnswers.values.filter { $0 }.count }

    var firstTaskTitle: String {
        let picked = Options.firstTasks.filter { firstTasks.contains($0.id) }
        return picked.first?.title.lowercased() ?? "one tiny thing"
    }

    // Navigation
    func next() {
        guard let nextStep = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        go(to: nextStep)
    }

    func go(to newStep: OnboardingStep) {
        history.append(step)
        movingForward = true
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { step = newStep }
    }

    func back() {
        guard let previous = history.popLast() else { return }
        movingForward = false
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { step = previous }
    }

    /// Persist answers so the main app can personalize the home screen.
    func save() {
        let defaults = UserDefaults.standard
        defaults.set(displayName, forKey: "adhdy.name")
        defaults.set(peakTime, forKey: "adhdy.peakTime")
        defaults.set(reminderStyle, forKey: "adhdy.reminderStyle")
        defaults.set(rewardStyle, forKey: "adhdy.rewardStyle")
        defaults.set(Array(helpAreas), forKey: "adhdy.helpAreas")
        defaults.set(Array(firstTasks), forKey: "adhdy.firstTasks")
        defaults.set(true, forKey: "adhdy.didOnboard")
    }
}
