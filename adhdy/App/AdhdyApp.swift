import SwiftUI
import SwiftData

@main
struct AdhdyApp: App {
    @State private var store = GojoStore()
    @StateObject private var habits = HabitStore()

    var body: some Scene {
        WindowGroup {
            RootView()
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
