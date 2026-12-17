import SwiftUI

// MARK: - Promise with a finger signature

// MARK: - Pick your first tiny tasks

// MARK: - Plan ready

struct PlanReadyScreen: View {
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            // The whole Mei in the picked colour; the clipboard picture ends at the waist (2026-12-16).
            GojHomeRig(act: .cheer(0), autoBlink: true)
                .frame(width: 190, height: 201)
                .accessibilityHidden(true)
            Text("Your plan is ready!")
                .font(GojoFont.display(30))
                .foregroundStyle(GojoColor.ink)
            Text("\(MeiName.shown) put your first tiny steps on Home. Let's do the first one together.")
                .font(GojoFont.body(17))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
            Spacer()
            PrimaryButton(title: "Let's go", action: onStart)
        }
        .padding(24)
    }
}
