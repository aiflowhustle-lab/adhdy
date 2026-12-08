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

/// The opening moment (owner, 2026-12-08). The system's launch screen
/// (`LaunchScreen.storyboard`) shows the logo in the middle of the periwinkle from the first
/// instant; this view is the same picture in the same place, so the two join without a jump.
/// The logo gives one soft pop and leaves first; only then does the periwinkle fade to show the
/// app, so the logo is never seen on top of Home.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pop = false
    @State private var logoGone = false
    @State private var leaving = false
    @State private var gone = false

    var body: some View {
        if !gone {
            ZStack {
                Color("LaunchBackground")
                Image("LaunchCat")
                    .resizable()
                    .frame(width: 80, height: 80)
                    .scaleEffect(reduceMotion ? 1 : (logoGone ? 0.7 : (pop ? 1.12 : 1)))
                    .opacity(logoGone ? 0 : 1)
            }
            .ignoresSafeArea()
            .opacity(leaving ? 0 : 1)
            .accessibilityHidden(true)
            .task {
                try? await Task.sleep(nanoseconds: 450_000_000)
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pop = true }
                try? await Task.sleep(nanoseconds: 450_000_000)
                withAnimation(.easeIn(duration: 0.2)) { logoGone = true }
                try? await Task.sleep(nanoseconds: 220_000_000)
                withAnimation(.easeOut(duration: 0.3)) { leaving = true }
                try? await Task.sleep(nanoseconds: 320_000_000)
                gone = true
            }
        }
    }
}
