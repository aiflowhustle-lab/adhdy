import SwiftUI

/// The Chores tab: a landing page with two big cards, the Chore Wheel and the Lucky Paw scratch
/// card, each showing what is left (owner, 2026-12-08; replaced the small Wheel | Scratch switch).
/// Tapping a card opens that game in the tab, with a back arrow at the top left.
struct ChoresView: View {
    enum Mode: String, CaseIterable {
        case wheel, scratch
    }

    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var open: Mode?
    @State private var now = Date()

    var body: some View {
        ZStack {
            if let open {
                Group {
                    switch open {
                    case .wheel: ChoreWheelView()
                    case .scratch: ScratchCardView()
                    }
                }
                .overlay(alignment: .topLeading) { backButton }
                .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
            } else {
                landing
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: open)
        // Keeps "3 spins left" and the countdowns on the cards current while the page shows.
        .task(id: open == nil && scenePhase == .active) {
            guard open == nil, scenePhase == .active else { return }
            while !Task.isCancelled {
                now = Date()
                store.refreshWheelIfNeeded(now: now)
                store.refreshScratchIfNeeded(now: now)
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    // MARK: Landing

    private var landing: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                BigTitle(lines: ["Chores"])
                    .shadow(color: Color(hex: 0x2F45A8).opacity(0.3), radius: 6, x: 0, y: 2)
                    .padding(.top, 20)
                    .accessibilityAddTraits(.isHeader)
                Text("Spin or scratch? Your pick.")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(.white)
                    .padding(.top, 2)

                VStack(spacing: 16) {
                    gameCard(.wheel,
                             title: "Chore Wheel",
                             line: "Spin and see what you get.",
                             status: status(left: store.wheelSpinsLeft, one: "spin", many: "spins", at: store.wheelRefreshAt)) {
                        Image("tab-chores")
                            .resizable().scaledToFit()
                            .padding(12)
                    }
                    gameCard(.scratch,
                             title: "Lucky Paw",
                             line: "Scratch a card for bonus paws.",
                             status: status(left: store.scratchCardsLeft, one: "card", many: "cards", at: store.scratchRefreshAt)) {
                        miniCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 24)
            }
            .frame(maxWidth: .infinity)
        }
        .background(alignment: .top) { ChoreBackground() }
    }

    /// "3 spins left", or the time until more when none are left.
    private func status(left: Int, one: String, many: String, at: Date?) -> (text: String, ready: Bool) {
        if left > 0 { return ("\(left) \(left == 1 ? one : many) left", true) }
        guard let at else { return ("Ready", true) }
        let secs = max(0, Int(at.timeIntervalSince(now).rounded(.up)))
        return ("More in \(secs / 60):" + String(format: "%02d", secs % 60), false)
    }

    private func gameCard<Art: View>(_ mode: Mode, title: String, line: String,
                                     status: (text: String, ready: Bool),
                                     @ViewBuilder art: () -> Art) -> some View {
        Button {
            Haptics.tap()
            open = mode
        } label: {
            HStack(spacing: 16) {
                art()
                    .frame(width: 92, height: 92)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.periWash))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(Theme.font(22, .black))
                        .foregroundStyle(Theme.ink)
                    Text(line)
                        .font(Theme.font(14, .semibold))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(status.text)
                        .font(Theme.font(13, .heavy))
                        .monospacedDigit()
                        .foregroundStyle(status.ready ? .white : Theme.muted)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(status.ready ? Theme.action : Theme.periWash))
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SVGShape(d: "M9 5l7 7-7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                    .stroke(Theme.muted, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .frame(width: 20, height: 20)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(.white)
                    .shadow(color: Theme.periShadow, radius: 15, x: 0, y: 10)
            )
            .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). \(line) \(status.text)")
        .accessibilityAddTraits(.isButton)
    }

    /// A small picture of the scratch card: pink card, white edge, silver layer with the paw.
    private var miniCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(.white)
                .shadow(color: Theme.periShadow, radius: 4, x: 0, y: 2)
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(LinearGradient(stops: [
                    .init(color: Color(hex: 0xE6E8EE), location: 0),
                    .init(color: Color(hex: 0xB9BDC9), location: 0.30),
                    .init(color: Color(hex: 0xF1F2F6), location: 0.48),
                    .init(color: Color(hex: 0xAEB3BF), location: 0.68),
                    .init(color: Color(hex: 0xD9DCE3), location: 1),
                ], startPoint: .topLeading, endPoint: .bottomTrailing))
                .padding(4)
            PawShape().fill(Color(hex: 0x8E93A1)).frame(width: 24, height: 24)
        }
        .frame(width: 52, height: 68)
        .rotationEffect(.degrees(6))
    }

    // MARK: Back

    private var backButton: some View {
        Button {
            Haptics.tap()
            open = nil
        } label: {
            SVGShape(d: "M15 5l-7 7 7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                .stroke(.white, style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
                .frame(width: 40, height: 40)
                .background(
                    Circle().fill(.white.opacity(0.18))
                        .overlay(Circle().stroke(.white.opacity(0.28), lineWidth: 1))
                )
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.leading, 10)
        .padding(.top, 4)
        .accessibilityLabel("Back to Chores")
    }
}
