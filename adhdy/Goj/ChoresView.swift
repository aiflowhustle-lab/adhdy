import SwiftUI

/// The Chores tab: the Chore Wheel and the Lucky Paw scratch card side by side as two pages
/// (owner, 2026-12-08; replaced the switch and then the landing page, which felt boring).
/// Swipe sideways, or tap the pill at the top, to move between them. The last page is remembered;
/// the wheel is the default.
struct ChoresView: View {
    enum Mode: String, CaseIterable {
        case wheel, scratch
        var title: String { self == .wheel ? "Wheel" : "Lucky Paw" }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("goj.chores.mode") private var stored = Mode.wheel.rawValue
    @GestureState private var drag: CGFloat = 0

    private var mode: Mode { Mode(rawValue: stored) ?? .wheel }
    private var page: Int { mode == .wheel ? 0 : 1 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            HStack(spacing: 0) {
                ChoreWheelView()
                    .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 44) }
                    .frame(width: w)
                    .allowsHitTesting(mode == .wheel)
                    .accessibilityHidden(mode != .wheel)
                ScratchCardView()
                    .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 44) }
                    .frame(width: w)
                    .allowsHitTesting(mode == .scratch)
                    .accessibilityHidden(mode != .scratch)
            }
            .frame(width: w, alignment: .leading)
            .offset(x: -CGFloat(page) * w + rubber(drag, width: w))
            .contentShape(Rectangle())
            // The scratch layer's own drag wins on the silver; anywhere else a sideways drag pages.
            .gesture(
                DragGesture(minimumDistance: 18)
                    .updating($drag) { value, state, _ in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        state = value.translation.width
                    }
                    .onEnded { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        let dx = value.predictedEndTranslation.width
                        if dx < -w / 3 { go(.scratch) } else if dx > w / 3 { go(.wheel) }
                    }
            )
            .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.86), value: stored)
            .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.86), value: drag == 0)
        }
        .overlay(alignment: .top) { pager }
    }

    /// The drag follows the finger, but only a little past the first or last page.
    private func rubber(_ dx: CGFloat, width: CGFloat) -> CGFloat {
        let pastEdge = (page == 0 && dx > 0) || (page == 1 && dx < 0)
        return pastEdge ? dx * 0.25 : max(-width, min(width, dx))
    }

    private func go(_ m: Mode) {
        guard m != mode else { return }
        Haptics.tap()
        stored = m.rawValue
    }

    // MARK: Dots and the pill to the other game

    private var pager: some View {
        ZStack {
            HStack(spacing: 7) {
                ForEach(Mode.allCases, id: \.self) { m in
                    Capsule()
                        .fill(.white.opacity(m == mode ? 1 : 0.45))
                        .frame(width: m == mode ? 20 : 8, height: 8)
                }
            }
            .animation(.easeOut(duration: 0.2), value: stored)
            .accessibilityHidden(true)

            HStack {
                if mode == .scratch { jump(to: .wheel, back: true) }
                Spacer()
                if mode == .wheel { jump(to: .scratch, back: false) }
            }
            .padding(.horizontal, 12)
        }
        .frame(height: 44)
    }

    private func jump(to m: Mode, back: Bool) -> some View {
        Button { go(m) } label: {
            HStack(spacing: 4) {
                if back { chevron("M15 5l-7 7 7 7") }
                Text(m.title).font(Theme.font(13, .heavy, scales: false))
                if !back { chevron("M9 5l7 7-7 7") }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(
                Capsule().fill(.white.opacity(0.18))
                    .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
            )
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .transition(.opacity)
        .accessibilityLabel(m == .wheel ? "Go to the Chore Wheel" : "Go to the Lucky Paw card")
    }

    private func chevron(_ d: String) -> some View {
        SVGShape(d: d, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            .frame(width: 12, height: 12)
    }
}
