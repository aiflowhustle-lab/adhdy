import SwiftUI
import SwiftData

@main
struct AdhdyApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Cat.self])
    }
}

/// Makes sure there is always exactly one cat, then shows the tab bar.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var cats: [Cat]

    var body: some View {
        Group {
            if let cat = cats.first {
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
