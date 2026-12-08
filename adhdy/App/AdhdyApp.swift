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

/// The opening moment (owner, 2026-12-08). The system's launch screen is plain periwinkle
/// (`adhdy-Info.plist`: `LaunchBackground`); this continues it: the logo pops in small in the
/// middle (80 pt, the owner found 160 too big), rests, then the screen fades into the app.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var leaving = false
    @State private var gone = false

    var body: some View {
        if !gone {
            ZStack {
                Color("LaunchBackground")
                Image("LaunchMark")
                    .resizable()
                    .frame(width: 80, height: 80)
                    .scaleEffect(reduceMotion ? 1 : (leaving ? 1.2 : (shown ? 1 : 0.6)))
                    .opacity(shown ? 1 : 0)
            }
            .ignoresSafeArea()
            .opacity(leaving ? 0 : 1)
            .accessibilityHidden(true)
            .task {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.6)) { shown = true }
                try? await Task.sleep(nanoseconds: 900_000_000)
                withAnimation(.easeIn(duration: 0.3)) { leaving = true }
                try? await Task.sleep(nanoseconds: 320_000_000)
                gone = true
            }
        }
    }
}
