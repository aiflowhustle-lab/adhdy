import SwiftUI
import SwiftData

@main
struct AdhdyApp: App {
    @State private var store = GojoStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .task { await store.refreshEntitlements() }
        }
        .modelContainer(for: [Cat.self])
    }
}

/// Shows onboarding the first time, then makes sure there is exactly one cat and shows the tab bar.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var cats: [Cat]
    @AppStorage("adhdy.didOnboard") private var didOnboard = false

    var body: some View {
        Group {
            if !didOnboard {
                OnboardingFlowView { didOnboard = true }
            } else if let cat = cats.first {
                RootTabView(cat: cat)
            } else {
                Theme.background.ignoresSafeArea()
            }
        }
        .task {
            if cats.isEmpty {
                context.insert(Cat())
            }
        }
    }
}
