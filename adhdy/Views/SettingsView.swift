import SwiftUI

/// Settings. Reminders and subscription management arrive in later steps.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showOnboarding = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showOnboarding = true
                    } label: {
                        Label("Preview onboarding", systemImage: "play.circle.fill")
                            .font(Theme.font(17, .medium))
                            .foregroundStyle(Theme.ink)
                    }
                } footer: {
                    Text("Plays the full welcome flow again, including the paywall. Your cat and progress stay as they are.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingFlowView { showOnboarding = false }
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(GojoStore())
}
