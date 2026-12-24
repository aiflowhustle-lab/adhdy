import SwiftUI

@main
struct AdhdyApp: App {
    @StateObject private var habits = HabitStore()

    init() {
        Theme.registerFonts()
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil { MeiPlus.shared.start() }  // in tests the test store has to come first                  // what is paid for, and the two plans
        #if DEBUG
        if DailyMoodFilm.folder != nil { DispatchQueue.main.async { DailyMoodFilm.run() } }
        if GardenFilm.folder != nil { DispatchQueue.main.async { GardenFilm.run() } }
        #endif
        MeiNotifications.shared.register()      // Done and In 30 minutes on a habit reminder
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .overlay { SplashView() }
                .font(Theme.font(17, .semibold))
                .environmentObject(habits)
                // The widget opens the app with a link: they came to do something, not to be asked first.
                .onOpenURL { if $0.scheme == "mei-widget" { DailyMood.shared.cameToDoSomething() } }
                .preferredColorScheme(.light)     // the colours are fixed; Dark Mode is not designed yet
        }
    }
}

/// Shows onboarding the first time, then Goj's main app (Today + four tabs).
struct RootView: View {
    @AppStorage("adhdy.didOnboard") private var didOnboard = false
    @EnvironmentObject private var habits: HabitStore
    /// Mei Plus, once, between the welcome and Home. Home only starts when it closes, so its greeting
    /// is not missed. Not saved: if the app is closed here, the next launch goes to Home.
    @State private var showsPlus = false

    var body: some View {
        if didOnboard, showsPlus {
            PaywallView { withAnimation(.easeOut(duration: 0.3)) { showsPlus = false } }
                .transition(.opacity)
        } else if didOnboard {
            #if DEBUG
            if let name = DebugScreen.asked { DebugScreen(name: name) } else { GojRootView() }
            #else
            GojRootView()
            #endif
        } else {
            OnboardingFlowView {
                // Home starts with habits picked from the welcome's answers (2026-12-15).
                let d = UserDefaults.standard
                var answers: [String: String] = [:]
                for (key, value) in d.dictionaryRepresentation() where key.hasPrefix("adhdy.answer.") {
                    if let text = value as? String { answers[String(key.dropFirst("adhdy.answer.".count))] = text }
                }
                let blockers = Set(d.stringArray(forKey: "adhdy.answer.blockers") ?? [])
                habits.useStarterPlan(answers: answers, blockers: blockers)
                if let raw = UserDefaults.standard.string(forKey: "adhdy.starterOutfit"), let gift = OutfitID(rawValue: raw) {
                    habits.takeWelcomeGift(gift)
                }
                showsPlus = PlusOffer.takeWelcomeOffer()
                didOnboard = true
            }
        }
    }
}

/// The opening moment (owner, 2026-12-08). The system's launch screen
/// (`LaunchScreen.storyboard`) shows the logo in the middle of the periwinkle from the first
/// instant; this view is the same picture in the same place, so the two join without a jump.
/// The logo gives one soft pop, then the logo and the periwinkle fade away together, straight
/// into the app: no empty blue moment (the owner did not like the logo leaving first).
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pop = false
    @State private var leaving = false
    @State private var gone = false
    /// The logo is standing there: the day's first mood check-in starts out of it (`DailyMoodMoment`).
    static private(set) var isUp = false

    var body: some View {
        if !gone {
            ZStack {
                Color("LaunchBackground")
                Image("SplashCat")
                    .resizable()
                    .frame(width: 80, height: 80)
                    .scaleEffect(reduceMotion ? 1 : (pop ? 1.12 : 1))
            }
            .ignoresSafeArea()
            .opacity(leaving ? 0 : 1)
            .accessibilityHidden(true)
            .task {
                Self.isUp = true
                try? await Task.sleep(nanoseconds: 450_000_000)
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pop = true }
                try? await Task.sleep(nanoseconds: 500_000_000)
                Self.isUp = false
                withAnimation(.easeOut(duration: 0.28)) { leaving = true }
                try? await Task.sleep(nanoseconds: 300_000_000)
                gone = true
            }
        }
    }
}
