import SwiftUI
import SwiftData

@main
struct AdhdyApp: App {
    @State private var store = GojoStore()
    @StateObject private var habits = HabitStore()

    init() { Theme.registerFonts() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .overlay { SplashView() }
                .font(Theme.font(17, .semibold))
                .environment(store)
                .environmentObject(habits)
                .task { await store.refreshEntitlements() }
        }
        .modelContainer(for: [Cat.self])
    }
}

/// Shows onboarding the first time, then Goj's main app (Today + four tabs).
struct RootView: View {
    @AppStorage("adhdy.didOnboard") private var didOnboard = false

    var body: some View {
        if didOnboard {
            GojRootView()
        } else {
            OnboardingFlowView { didOnboard = true }
        }
    }
}

/// The opening moment (owner, 2026-12-08): the logo in the middle of the periwinkle, exactly where
/// the system's launch screen shows it (`adhdy-Info.plist`: `LaunchBackground` + `LaunchLogo`), so
/// the two join without a jump. The logo gives one soft pop, then the screen fades into the app.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pop = false
    @State private var leaving = false
    @State private var gone = false

    var body: some View {
        if !gone {
            ZStack {
                Color("LaunchBackground")
                Image("LaunchLogo")
                    .resizable()
                    .frame(width: 160, height: 160)
                    .scaleEffect(reduceMotion ? 1 : (leaving ? 1.25 : (pop ? 1.08 : 1)))
            }
            .ignoresSafeArea()
            .opacity(leaving ? 0 : 1)
            .accessibilityHidden(true)
            .task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                withAnimation(.spring(response: 0.32, dampingFraction: 0.55)) { pop = true }
                try? await Task.sleep(nanoseconds: 550_000_000)
                withAnimation(.easeIn(duration: 0.3)) { leaving = true }
                try? await Task.sleep(nanoseconds: 320_000_000)
                gone = true
            }
        }
    }
}
