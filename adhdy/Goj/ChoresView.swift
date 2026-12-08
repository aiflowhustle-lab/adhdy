import SwiftUI

/// The Chores tab: the Chore Wheel or the Lucky Paw scratch card, picked with a small switch at
/// the top (owner, 2026-12-08). The last choice is remembered; the wheel is the default.
struct ChoresView: View {
    enum Mode: String, CaseIterable {
        case wheel = "Wheel", scratch = "Scratch"
    }

    @AppStorage("goj.chores.mode") private var stored = Mode.wheel.rawValue
    private var mode: Mode { Mode(rawValue: stored) ?? .wheel }

    var body: some View {
        Group {
            switch mode {
            case .wheel: ChoreWheelView()
            case .scratch: ScratchCardView()
            }
        }
        // The switch takes its own row at the top; each screen's background still runs up behind it.
        .safeAreaInset(edge: .top, spacing: 0) { modeSwitch }
    }

    private var modeSwitch: some View {
        HStack(spacing: 2) {
            ForEach(Mode.allCases, id: \.self) { m in
                let selected = m == mode
                Button {
                    guard !selected else { return }
                    Haptics.tap()
                    stored = m.rawValue
                } label: {
                    Text(m.rawValue)
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(selected ? Theme.action : .white)
                        .frame(width: 84, height: 32)
                        .background(Capsule().fill(.white.opacity(selected ? 1 : 0)))
                        .frame(height: 44)                 // touch height
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(m == .wheel ? "Chore wheel" : "Lucky Paw scratch card")
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 3)
        .background(
            Capsule()
                .fill(.white.opacity(0.18))
                .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
                .frame(height: 38)
        )
        .frame(maxWidth: .infinity)
        .animation(.easeOut(duration: 0.18), value: stored)
    }
}
