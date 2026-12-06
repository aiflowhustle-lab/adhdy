import SwiftUI

/// Settings. Reminders and subscription management arrive in later steps.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showOnboarding = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Goj v\(v) (\(b))"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: "Settings", pose: "PoseWave", trailingWidth: 52) {
                    CloseButton { dismiss() }
                        .background(Circle().fill(Color.white).shadow(color: Theme.softShadow, radius: 8, y: 3))
                }
                .padding(.top, 24)

                HStack(spacing: 16) {
                    Image("GojHead")
                        .resizable().scaledToFit().frame(width: 58).offset(y: 8)
                        .frame(width: 66, height: 66)
                        .background(Circle().fill(Theme.skyWash))
                        .clipShape(Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You and Goj")
                            .font(Theme.font(24, .heavy))
                            .foregroundStyle(Theme.ink)
                        Text("No rush. One thing at a time.")
                            .font(Theme.font(15, .bold))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(22)
                .card(radius: 32)
                .padding(.horizontal, 16)

                GroupHeading(title: "General")
                GroupedCard {
                    GroupedRow(icon: "icon-star", title: "Preview onboarding") {
                        Haptics.tap()
                        showOnboarding = true
                    }
                }
                Text("Plays the full welcome flow again, including the paywall. Your cat and progress stay as they are.")
                    .font(Theme.font(14, .semibold))
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 36)
                    .padding(.top, 12)

                Text(version)
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(Theme.doneText)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            }
            .padding(.bottom, 40)
        }
        .background(GojPageBackground())
        .presentationDragIndicator(.visible)
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingFlowView { showOnboarding = false }
        }
    }
}

#Preview {
    SettingsView()
        .environment(GojoStore())
}
