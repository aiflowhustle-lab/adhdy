import SwiftUI

/// Cards squish a little when pressed.
struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Breathe with Goj (1 minute)

struct BreatheView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt: Date? = nil
    @State private var finished = false

    private let total: TimeInterval = 60
    private let inhale: TimeInterval = 4
    private let exhale: TimeInterval = 6

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                CloseButton { dismiss() }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Text(finished ? "Nice. A bit calmer?" : "Breathe with Goj")
                .font(Theme.font(26, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)

            TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil || finished)) { context in
                let phase = phaseInfo(at: context.date)
                ZStack {
                    Circle()
                        .fill(Color(hex: 0xD3F3E6))
                        .frame(width: 260, height: 260)
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0x9BE3C9), Theme.skyLight], startPoint: .top, endPoint: .bottom))
                        .frame(width: 260, height: 260)
                        .scaleEffect(0.45 + 0.55 * phase.scale)
                    Image("PoseCalm")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 110)
                        .accessibilityHidden(true)
                }
                .overlay(alignment: .bottom) {
                    Text(phase.label)
                        .font(Theme.font(20, .heavy))
                        .foregroundStyle(Theme.ink)
                        .offset(y: 44)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(phase.label)
            }
            .frame(height: 320)

            if let startedAt, !finished {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, total - context.date.timeIntervalSince(startedAt))
                    Text("\(Int(ceil(left))) seconds")
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(Theme.muted)
                        .onChange(of: left <= 0) { _, done in
                            if done { finish() }
                        }
                }
            } else {
                Text(finished ? "You can come back any time." : "One minute. In through the nose, slow out.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
            }

            Spacer()

            Button(startedAt == nil || finished ? (finished ? "Again" : "Start") : "Stop") {
                Haptics.tap()
                if startedAt == nil || finished {
                    finished = false
                    startedAt = Date()
                } else {
                    startedAt = nil
                }
            }
            .buttonStyle(PrimaryPill())
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .background(LinearGradient(colors: [Theme.skyTop, .white], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }

    private func phaseInfo(at date: Date) -> (label: String, scale: CGFloat) {
        guard let startedAt, !finished else { return (finished ? "Done" : "Ready", 0.3) }
        let t = date.timeIntervalSince(startedAt).truncatingRemainder(dividingBy: inhale + exhale)
        if t < inhale {
            let p = t / inhale
            return ("Breathe in", CGFloat(ease(p)))
        } else {
            let p = (t - inhale) / exhale
            return ("Breathe out", CGFloat(1 - ease(p)))
        }
    }

    private func ease(_ x: Double) -> Double { 0.5 - cos(x * .pi) / 2 }

    private func finish() {
        guard !finished else { return }
        finished = true
        Haptics.success()
        Chime.shared.play()
    }
}

