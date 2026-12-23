import Combine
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
    @State private var playing = false          // a spin or a card, until its quest screen has closed
    @State private var ended = false            // today's turns are used: `QuestsTomorrow`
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
                if ended {
                    QuestsTomorrow(open: { open = $0 }, home: { nav.go(.home) })
                        .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 18)))
                } else {
                ChoreWheelView(page: ChorePage(presence: 1 - p, side: -1, width: w, ownBackground: false), playing: $playing)
                    .transition(.opacity)
                    .allowsHitTesting(mode == .wheel)
                    .accessibilityHidden(mode != .wheel)
                ScratchCardView(page: ChorePage(presence: p, side: 1, width: w, ownBackground: false), playing: $playing)
                    .transition(.opacity)
                    .allowsHitTesting(mode == .scratch)
                    .accessibilityHidden(mode != .scratch)
                }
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
                        guard !playing, !ended, abs(value.translation.width) > abs(value.translation.height) else { return }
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
        .onAppear {
            store.startQuestDay()
            ended = store.turnsLeft() == 0
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in store.startQuestDay() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in store.startQuestDay() }
        .onChange(of: store.questDay) { settle() }
        .task(id: playing) {
            // Once the quest screen has slid away.
            try? await Task.sleep(for: .seconds(0.45))
            if !Task.isCancelled { settle() }
        }
    }

    private func settle() {
        guard !playing else { return }
        withAnimation(.easeOut(duration: 0.35)) { ended = store.turnsLeft() == 0 }
    }

    private func go(_ m: Mode) {
        guard m != mode, !playing, !ended else { return }
        Haptics.tap()
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.86)) {
            stored = m.rawValue
        }
    }

    // MARK: Today's paid quests, and the ones waiting

    private var statusRow: some View {
        let done = store.questsDone(), all = HabitStore.paidQuestsPerDay
        return HStack(spacing: 8) {
            if done > 0 || !ended {
                // The one place that says the count. Never a zero.
                Text(done == 0 ? "\(all) quests for today" : "\(done) of \(all) quests done today")
                    .contentTransition(.numericText())
                    .padding(.horizontal, 13)
                    .frame(height: 32)
                    .background(Capsule().fill(Theme.action.opacity(0.85)))
            }

            if !store.waitingShown.isEmpty, !ended {
                Menu {
                    ForEach(store.waitingShown.reversed()) { quest in
                        let pays = store.questPays() || quest.mine?.kind == .habit
                        Button((quest.mine?.text ?? Chore.at(quest.chore).sentence) + (pays ? " (+\(quest.prize) paws)" : "")) {
                            Haptics.tap()
                            open = quest
                        }
                    }
                    Divider()
                    Button("Clear the list", role: .destructive) { store.letQuestsGo() }
                } label: {
                    HStack(spacing: 4) {
                        Text("\(store.waitingShown.count) waiting")
                        Image(systemName: "chevron.down").font(.system(size: 10, weight: .heavy))
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 32)
                    .foregroundStyle(Theme.action)
                    .background(Capsule().fill(.white))
                    .contentShape(Rectangle().inset(by: -6))
                }
                .accessibilityLabel("\(store.waitingShown.count) \(store.waitingShown.count == 1 ? "quest" : "quests") waiting")
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
        }
        .font(Theme.font(14, .heavy, scales: false))
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 14)
        .frame(height: 38)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.75), value: store.waitingShown)
    }

    // MARK: Back to Home, and the dots

    private var topRow: some View {
        ZStack {
            if !ended { Button {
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
            }

            HStack {
                Button {
                    Haptics.tap()
                    nav.go(.home)
                } label: {
                    QuestRoundIcon(path: "M6 6l12 12M18 6L6 18")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close, back to Home")
                Spacer()
                // Testing builds only (owner asked for it back, 2026-12-09): all of today's turns again.
                if BuildInfo.isTesting {
                    Button {
                        guard !playing else { return }
                        store.resetQuestDay()
                        NotificationCenter.default.post(name: ChoresView.resetAsked, object: nil)
                        Haptics.success()
                        UserDefaults.standard.removeObject(forKey: "goj.questsDone.day")   // All quests done can play again
                    } label: {
                        QuestRoundIcon(path: "M20 12a8 8 0 1 1-2.6-5.9M20 4v5h-5")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reset today's quests")
                }
            }
            .padding(.horizontal, 10)
        }
        .frame(height: 44)
    }
}
