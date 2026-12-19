import SwiftUI

// MARK: - Promise with a finger signature

// MARK: - Pick your first tiny tasks

// MARK: - Plan ready

/// The end of the welcome shows the plan itself (onboarding review, 2026-12-19: the quiz built
/// toward a plan that was never shown): their name, then the first habits Home will start with.
struct PlanReadyScreen: View {
    var name: String = ""
    var habits: [Habit] = []
    var onStart: () -> Void
    @State private var shown = false

    private var title: String {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? "Here's your plan." : "Here's your plan, \(n)."
    }

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            GojHomeRig(act: .cheer(0), autoBlink: true)
                .frame(width: Phone.small ? 120 : 150, height: Phone.small ? 127 : 159)
                .accessibilityHidden(true)
            Text(title)
                .font(GojoFont.display(30))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .lineLimit(2)
            Text("Small steps, picked for you. Let's do the first one together.")
                .font(GojoFont.body(17))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
            VStack(spacing: 10) {
                ForEach(habits.indices, id: \.self) { i in
                    let h = habits[i]
                    HStack(spacing: 14) {
                        Image(h.icon).resizable().scaledToFit()
                            .frame(width: 30, height: 30)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(h.tile))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(h.title)
                                .font(Theme.font(17, .heavy, scales: false))
                                .foregroundStyle(GojoColor.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(h.time == .anytime ? "Any time" : h.time.rawValue)
                                .font(Theme.font(14, .semibold, scales: false))
                                .foregroundStyle(GojoColor.inkSoft)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 74)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(hex: 0xEBEDF2), lineWidth: 2))
                    .offset(y: shown ? 0 : 24)
                    .opacity(shown ? 1 : 0)
                    .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.2 + Double(i) * 0.12), value: shown)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, 6)
            Spacer(minLength: 0)
            PrimaryButton(title: "Let's go", action: onStart)
        }
        .padding(24)
        .onAppear { shown = true }
    }
}
