import SwiftUI

struct HomeView: View {
    @Bindable var cat: Cat
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 20) {
                header

                Spacer(minLength: 0)

                speechBubble

                CatAvatar(furColor: cat.furColor, mood: cat.mood, size: 240)
                    .onTapGesture { nudgeMood() }

                Spacer(minLength: 0)

                Button("Check in") {
                    // Check-in sheet arrives in step 2.
                    nudgeMood()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(24)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(cat.name)
                    .font(Theme.title())
                    .foregroundStyle(Theme.ink)
                Text("Level \(cat.level) · \(cat.mood.label)")
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
            Label("0", systemImage: "fish.fill")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Theme.card, in: Capsule())
                .accessibilityLabel("0 Fish Treats")
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 40, height: 40)
                    .background(Theme.card, in: Circle())
            }
            .accessibilityLabel("Settings")
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    private var speechBubble: some View {
        Text(cat.mood.line)
            .font(Theme.body(17))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .animation(.easeInOut, value: cat.moodRaw)
    }

    /// Temporary: cycles the mood so you can see the cat react. Replaced by real logic in step 3.
    private func nudgeMood() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            let next = cat.mood.rawValue % CatMood.allCases.count + 1
            cat.mood = CatMood(rawValue: next) ?? .okay
        }
    }
}

#Preview {
    HomeView(cat: Cat())
        .modelContainer(for: Cat.self, inMemory: true)
}
