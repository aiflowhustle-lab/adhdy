import SwiftUI

/// Where a game sits in the Quests pager: 1 is fully there, 0 is gone. Only the game's stage (the
/// cat with the wheel or the card) moves; the title, result bar, button and countdown stay where
/// they are and crossfade.
struct ChorePage: Equatable {
    /// 0...1: how much of this game is showing.
    var presence: CGFloat = 1
    /// Which side the stage leaves to: -1 left, 1 right.
    var side: CGFloat = 0
    var width: CGFloat = 390
    /// False inside the pager, which draws one background behind both games.
    var ownBackground = true

    /// Title, result bar, button and countdown: gone by the halfway point, so the two games'
    /// words never sit on top of each other.
    var chrome: CGFloat { max(0, presence * 2 - 1) }

    /// The stage slides most of the way off, shrinks a little and fades.
    var stage: StageEffect { StageEffect(presence: presence, travel: side * width * 0.8) }

    struct StageEffect: ViewModifier {
        var presence: CGFloat
        var travel: CGFloat
        func body(content: Content) -> some View {
            content
                .scaleEffect(0.88 + 0.12 * presence)
                .offset(x: (1 - presence) * travel)
                .opacity(max(0, (presence - 0.25) / 0.75))     // gone a little early, so the two barely overlap
        }
    }

    /// The scale of the wheel's 390 x 310 pt stage for a page size; the card's stage fits the same box.
    static func stageScale(in size: CGSize) -> CGFloat {
        max(0.5, min(size.width / 390, 1.25, max(0.72, (size.height - 330) / 310)))
    }
}

/// The Quests tab (called Chores in code): the Chore Wheel and the Lucky Paw scratch card as two
/// pages (owner, 2026-12-08). A sideways swipe, or a tap on the dots, changes the game: the frame
/// stays still and only the stage swaps, with a soft slide, scale and fade. The tab bar is hidden
/// here; the X at the top left goes back to Home. The last game is remembered.
struct ChoresView: View {
    enum Mode: String, CaseIterable {
        case wheel, scratch
    }

    static let resetAsked = Notification.Name("goj.quests.resetAsked")

    @EnvironmentObject private var nav: GojNav
    @EnvironmentObject private var store: HabitStore
    @State private var open: WaitingQuest?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("goj.chores.mode") private var stored = Mode.wheel.rawValue
    // Letting go always settles with the same spring, whether or not the page changed.
    @GestureState(resetTransaction: Transaction(animation: .spring(response: 0.42, dampingFraction: 0.86)))
    private var drag: CGFloat = 0

    private var mode: Mode { Mode(rawValue: stored) ?? .wheel }

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            // 0 = the wheel, 1 = the card, in between while a finger drags.
            let base: CGFloat = mode == .wheel ? 0 : 1
            let raw = base - drag / w
            let p = min(1, max(0, raw)) + (raw < 0 ? raw * 0.04 : raw > 1 ? (raw - 1) * 0.04 : 0)   // a hint of give at the ends
            ZStack {
                ChoreWheelView(page: ChorePage(presence: 1 - p, side: -1, width: w, ownBackground: false))
                    .allowsHitTesting(mode == .wheel)
                    .accessibilityHidden(mode != .wheel)
                ScratchCardView(page: ChorePage(presence: p, side: 1, width: w, ownBackground: false))
                    .allowsHitTesting(mode == .scratch)
                    .accessibilityHidden(mode != .scratch)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    topRow
                    statusRow
                }
            }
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
        }
        .background(alignment: .top) { ChoreBackground() }
        .fullScreenCover(item: $open) { quest in ChoreActionView(quest: quest) { open = nil } }
    }

    private func go(_ m: Mode) {
        guard m != mode else { return }
        Haptics.tap()
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.86)) {
            stored = m.rawValue
        }
    }

    // MARK: Today's paid quests, and the ones waiting

    private var statusRow: some View {
        let paid = min(store.paidQuests(), HabitStore.paidQuestsPerDay), all = HabitStore.paidQuestsPerDay
        let left = store.questPays()
        return HStack(spacing: 8) {
            HStack(spacing: 5) {
                Text(left ? "Today's quests" : "All \(all) done. More is just for fun.")
                if left {
                    ForEach(0..<all, id: \.self) { i in
                        SoftPaw().fill(i < paid ? Theme.paw : .white.opacity(0.4))
                            .frame(width: 15, height: 15)
                    }
                }
            }
            .padding(.horizontal, 13)
            .frame(height: 32)
            .background(Capsule().fill(Theme.action.opacity(0.85)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(left ? "\(paid) of \(all) quests that give paws done today" : "All \(all) done. More is just for fun.")

            if !store.waitingQuests.isEmpty {
                Menu {
                    ForEach(store.waitingQuests.reversed()) { quest in
                        let pays = left || quest.mine?.kind == .habit
                        Button((quest.mine?.text ?? Chore.at(quest.chore).sentence) + (pays ? " (+\(quest.prize) paws)" : "")) {
                            Haptics.tap()
                            open = quest
                        }
                    }
                    Divider()
                    Button("Clear the list", role: .destructive) { store.letQuestsGo() }
                } label: {
                    HStack(spacing: 4) {
                        Text("\(store.waitingQuests.count) waiting")
                        Image(systemName: "chevron.down").font(.system(size: 10, weight: .heavy))
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 32)
                    .foregroundStyle(Theme.action)
                    .background(Capsule().fill(.white))
                    .contentShape(Rectangle().inset(by: -6))
                }
                .accessibilityLabel("\(store.waitingQuests.count) \(store.waitingQuests.count == 1 ? "quest" : "quests") waiting")
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
        }
        .font(Theme.font(14, .heavy, scales: false))
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 14)
        .frame(height: 38)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.75), value: store.waitingQuests)
    }

    // MARK: Back to Home, and the dots

    private var topRow: some View {
        ZStack {
            Button {
                go(mode == .wheel ? .scratch : .wheel)
            } label: {
                HStack(spacing: 7) {
                    ForEach(Mode.allCases, id: \.self) { m in
                        Capsule()
                            .fill(.white.opacity(m == mode ? 1 : 0.45))
                            .frame(width: m == mode ? 20 : 8, height: 8)
                    }
                }
                .frame(width: 80, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(mode == .wheel ? "Quest Wheel, page 1 of 2" : "Lucky Paw card, page 2 of 2")
            .accessibilityHint(mode == .wheel ? "Opens the Lucky Paw card" : "Opens the Quest Wheel")

            HStack {
                Button {
                    Haptics.tap()
                    nav.go(.home)
                } label: {
                    SVGShape(d: "M6 6l12 12M18 6L6 18", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(.white, style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 18)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle().fill(.white.opacity(0.18))
                                .overlay(Circle().stroke(.white.opacity(0.28), lineWidth: 1))
                        )
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close, back to Home")
                Spacer()
                // Testing builds only (owner asked for it back, 2026-12-09): refills the spins or cards
                // of the game on screen. Each game does its own reset when it hears this.
                if BuildInfo.isTesting {
                    Button {
                        NotificationCenter.default.post(name: ChoresView.resetAsked, object: mode.rawValue)
                        store.resetPaidQuests()
                        UserDefaults.standard.removeObject(forKey: "goj.questsDone.day")   // All quests done can play again
                    } label: {
                        SVGShape(d: "M20 12a8 8 0 1 1-2.6-5.9M20 4v5h-5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                            .stroke(.white, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                            .frame(width: 18, height: 18)
                            .frame(width: 36, height: 36)
                            .background(
                                Circle().fill(.white.opacity(0.18))
                                    .overlay(Circle().stroke(.white.opacity(0.28), lineWidth: 1))
                            )
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(mode == .wheel ? "Reset spins" : "Reset cards")
                }
            }
            .padding(.horizontal, 10)
        }
        .frame(height: 44)
    }
}
