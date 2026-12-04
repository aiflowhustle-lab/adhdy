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

/// Shows onboarding the first time, then the main app (Today screen + tab bar).
struct RootView: View {
    @AppStorage("adhdy.didOnboard") private var didOnboard = false

    var body: some View {
        if didOnboard {
            MainTabsView()
        } else {
            OnboardingFlowView { didOnboard = true }
        }
    }
}
