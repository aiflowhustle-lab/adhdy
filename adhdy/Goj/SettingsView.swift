import SwiftUI

/// Settings, opened by the menu button at Home's top right (owner, 2026-12-11: the Settings and
/// Other cards moved here from Me, so Me is only about you and Goj). The same rows as before
/// (`MeSettingsCard`), on Me's pale sky, with the version line at the end.
struct SettingsView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("adhdy.didOnboard") private var didOnboard = true
    @AppStorage(BuildInfo.ownerKey) private var testingOn = false
    @State private var switchTaps = 0
    @State private var lastSwitchTap = Date.distantPast
    @State private var showOnboarding = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("Settings")
                    .font(Theme.font(22, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Button {
                        Haptics.tap()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.white))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Close")
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Testing builds only: a row that replays the welcome.
                    MeSettingsCard(previewOnboarding: testingOn || BuildInfo.isTesting ? { showOnboarding = true } : nil,
                                   title: "General")

                    // Five taps or a 1.5 s hold here turn the owner's testing tools on or off
                    // (see `BuildInfo.ownerKey`); the seven-tap gesture never fired on the owner's phone.
                    Text(ProgressTab.version + (testingOn ? " · testing tools on" : ""))
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(MeLook.section)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .padding(.top, 10)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            let now = Date()
                            switchTaps = now.timeIntervalSince(lastSwitchTap) < 1.5 ? switchTaps + 1 : 1
                            lastSwitchTap = now
                            if switchTaps >= 5 { switchTaps = 0; flipTesting() }
                        }
                        .onLongPressGesture(minimumDuration: 1.5) { flipTesting() }
                        .accessibilityAddTraits(.isStaticText)
                }
                .padding(.bottom, 28)
            }
            // Cards fade out under the title instead of being cut in a straight line.
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 16)
                    Color.black
                }
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(MeSky())
        // Start over sends the app back to the welcome: close this screen first.
        .onChange(of: didOnboard) { if !didOnboard { dismiss() } }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingFlowView { showOnboarding = false }
        }
    }

    private func flipTesting() {
        testingOn.toggle()
        Haptics.success()
    }
}
