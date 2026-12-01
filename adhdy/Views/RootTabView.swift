import SwiftUI

struct RootTabView: View {
    @Bindable var cat: Cat

    var body: some View {
        TabView {
            HomeView(cat: cat)
                .tabItem { Label("Home", systemImage: "house.fill") }
            ComingSoonView(title: "Tiny steps",
                           icon: "checklist",
                           note: "Small self-care steps sized to your energy. Coming in step 3.")
                .tabItem { Label("Steps", systemImage: "checklist") }
            ComingSoonView(title: "Focus",
                           icon: "timer",
                           note: "A short timer where your cat works beside you. Coming in step 4.")
                .tabItem { Label("Focus", systemImage: "timer") }
            CatTabView(cat: cat)
                .tabItem { Label("Cat", systemImage: "pawprint.fill") }
        }
        .tint(Theme.ink)
    }
}
