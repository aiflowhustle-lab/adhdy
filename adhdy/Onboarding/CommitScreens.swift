import SwiftUI

// MARK: - Promise with a finger signature

// MARK: - Pick your first tiny tasks

// MARK: - Plan ready

struct PlanReadyScreen: View {
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            JoClipboard(writeTrigger: 1, width: 200)
            Text("Your plan is ready!")
                .font(GojoFont.display(30))
                .foregroundStyle(GojoColor.ink)
            Text("Goj put your first tiny steps on Home. Let's do the first one together.")
                .font(GojoFont.body(17))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
            Spacer()
            PrimaryButton(title: "Let's go", action: onStart)
        }
        .padding(24)
    }
}
