import Combine
import SwiftUI

/// "Lucky Paw" scratch card (owner, 2026-12-08), the Chores tab's second mode next to the wheel.
/// Layout and behaviour from design/chore-wheel/Scratch.dc.html, in the Chores page's own
/// periwinkle look (same background, title, result bar and buttons as the wheel).
/// The cat stands on the left, the tilted card on the right. Rubbing the silver erases it along
/// the finger's path; once the whole card is rubbed the chore under it opens the wheel's action screen.
struct ScratchCardView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var feelPoint = CGPoint.zero      // where the last scratch sound played
    @State private var feelTime = Date.distantPast
    @State private var strokes: [[CGPoint]] = []      // the finger's paths, in the silver's own points
    @State private var progress = ScratchProgress()
    @State private var cleared = 0.0                  // 0...1 of the silver rubbed away
    @State private var scratching = false
    @State private var liftedEarly = false
    @State private var catPose: WheelCatPose = .idle
    @State private var revealing = false              // between the reveal and the action screen
    @State private var burstStart: Date?
    @State private var action: WaitingQuest?
    @State private var now = Date()

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let chores = Chore.all

    private var card: ScratchCard? { store.scratchCard }
    private var chore: Chore { chores[min(max(card?.chore ?? 0, 0), chores.count - 1)] }
    private var revealed: Bool { card?.revealed ?? false }
    private var cardsLeft: Int { store.scratchCardsLeft }

    static let cardSize = CGSize(width: 226, height: 300)
    static let silverSize = CGSize(width: 212, height: 286)   // inside the 7 pt white border
    static let brushRadius: CGFloat = 22
    /// How much of the silver must be rubbed away before the card opens: the whole card, less the
    /// last slivers nobody can find (owner, 2026-12-08: no auto-complete at 55%).
    static let revealAt = 0.9

    /// Where this game sits in the Quests pager (ChoresView). Alone it is simply in place.
    var page = ChorePage()

    var body: some View {
        GeometryReader { geo in
            // The cat + card stage is laid out on 390 x 330 pt and fitted into the same box as the
            // wheel's stage (390 x 310 at the wheel's scale), so the title, result bar, button and
            // countdown sit exactly where the wheel's do and only the stage changes on a swipe.
            let box = ChorePage.stageScale(in: geo.size)
            let stage = box * 310 / 330
            VStack(spacing: 0) {
                BigTitle(lines: ["Lucky Paw", "Card"])
                    .shadow(color: Color(hex: 0x2F45A8).opacity(0.3), radius: 6, x: 0, y: 2)
                    .padding(.top, 12)
                    .accessibilityAddTraits(.isHeader)
                    .opacity(page.chrome)

                Spacer(minLength: 0)      // as on the wheel: spare height around the stage
                cardStage
                    .scaleEffect(stage)
                    .frame(width: 390 * box, height: 310 * box)
                    .modifier(page.stage)
                    .padding(.top, 14)

                Spacer(minLength: 0)
                ChoreResultBar(icon: revealed ? chore.icon : Self.questionIcon,
                               text: revealed ? chore.label : "What will it be?",
                               label: revealed ? "Your chore: \(chore.label)" : "What will it be?")
                    .padding(.top, 10)
                    .opacity(page.chrome)

                mainButton.padding(.top, 20).opacity(page.chrome)
                Text(refreshText)
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(WheelColors.caption)
                    .monospacedDigit()
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                    .opacity(page.chrome)
                    // Testing builds only, like the wheel's: hold the countdown for all cards back.
                    .onLongPressGesture(minimumDuration: 0.8) {
                        guard BuildInfo.isTesting, !revealing else { return }
                        Haptics.success()
                        store.resetScratch(choreCount: chores.count)
                        freshCard()
                    }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .background(alignment: .top) { if page.ownBackground { ChoreBackground() } }
        .onReceive(NotificationCenter.default.publisher(for: ChoresView.resetAsked)) { note in
            guard BuildInfo.isTesting, note.object as? String == ChoresView.Mode.scratch.rawValue, !revealing else { return }
            Haptics.success()
            store.resetScratch(choreCount: chores.count)
            freshCard()
        }
        .onAppear {
            store.refreshScratchIfNeeded()
            if store.scratchCard == nil { store.dealScratchCard(choreCount: chores.count) }
            renew()
            WheelSounds.shared.warmUp()
        }
        .onReceive(tick) { date in
            now = date
            let before = store.scratchCardsLeft
            store.refreshScratchIfNeeded(now: date)
            if store.scratchCardsLeft > before { renew() }     // new cards came in while this one lay open
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            store.refreshScratchIfNeeded()
            renew()
        }
        .fullScreenCover(item: $action) { quest in
            ChoreActionView(quest: quest) {
                action = nil
                // Back from the chore: the used card makes way for a new silver one.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { renew() }
            }
        }
    }

    /// A card that is already scratched is never what you come back to (owner, 2026-12-09): if one
    /// is lying open and there are cards left, a fresh one is dealt. With none left it stays, and
    /// the countdown says when new ones come.
    private func renew() {
        guard revealed, !revealing, action == nil, cardsLeft > 0 else { return }
        if store.dealScratchCard(choreCount: chores.count) { freshCard() }
    }

    // MARK: Stage: cat and card

    private var catLine: String {
        if !revealed {
            if scratching { return "Ooh, what is it?" }
            return liftedEarly ? "Keep going!" : "Scratch it!"
        }
        if revealing { return "Yay!" }
        return cardsLeft > 0 ? "Another one?" : "Nice one!"
    }

    private var cardStage: some View {
        ZStack(alignment: .topLeading) {
            luckyCard
                .compositingGroup()            // fades as one picture, so the prize never shows through the silver
                .rotationEffect(.degrees(2))
                .offset(x: 148, y: 6)
            WheelCat(pose: catPose, away: false, paused: action != nil || page.presence < 0.01,
                     line: catLine, watching: scratching,
                     catWidth: 150, catOrigin: CGPoint(x: 4, y: 166),
                     bubbleOrigin: CGPoint(x: 10, y: 112), bubbleSize: 16, stageHeight: 330)
        }
        .frame(width: 390, height: 330, alignment: .topLeading)
    }

    private var luckyCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white)
                .shadow(color: .white.opacity(0.9), radius: 17, x: 0, y: 10)
                .shadow(color: Color(hex: 0x285AA0, opacity: 0.18), radius: 9, x: 0, y: 6)
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color(hex: 0xFBD8F6))
                .padding(7)
            prize
                .padding(7)
            silver
                .padding(7)
        }
        .frame(width: Self.cardSize.width, height: Self.cardSize.height)
        .overlay { sparkleBurst }
    }

    private var prizeWords: String { store.questPays() ? "+\(card?.bonus ?? 10) paws" : "Just for fun" }

    /// What's under the silver.
    private var prize: some View {
        VStack(spacing: 10) {
            Text("You got")
                .font(Theme.font(14, .heavy, scales: false))
                .foregroundStyle(Color(hex: 0x8C3D59))
            SVGShape(d: chore.icon, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                .stroke(chore.ink, style: StrokeStyle(lineWidth: 2 * 38 / 24, lineCap: .round, lineJoin: .round))
                .frame(width: 38, height: 38)
                .frame(width: 72, height: 72)
                .background(Circle().fill(.white))
            Text(chore.sentence)
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(WheelColors.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(-2)
                .fixedSize(horizontal: false, vertical: true)
            Text(prizeWords)
                .font(Theme.font(14, .black, scales: false))
                .foregroundStyle(Color(hex: 0x6B4F00))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(hex: 0xFFF3C4)))
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("You got: \(chore.sentence). \(prizeWords)")
        .accessibilityHidden(!revealed)           // no spoilers before the reveal
    }

    /// The silver layer. A Canvas mask erases it along the finger's path.
    private var silver: some View {
        ZStack {
            LinearGradient(stops: [
                .init(color: Color(hex: 0xE6E8EE), location: 0),
                .init(color: Color(hex: 0xB9BDC9), location: 0.30),
                .init(color: Color(hex: 0xF1F2F6), location: 0.48),
                .init(color: Color(hex: 0xAEB3BF), location: 0.68),
                .init(color: Color(hex: 0xD9DCE3), location: 1),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 10) {
                ZStack {
                    Circle().fill(.white.opacity(0.55))
                    SoftPaw().fill(Color(hex: 0x8E93A1)).padding(11)
                }
                .frame(width: 64, height: 64)
                Text("SCRATCH ME!")
                    .font(Theme.font(22, .black, scales: false))
                    .tracking(1)
                Text("Lucky Paw card")
                    .font(Theme.font(14, .heavy, scales: false))
            }
            .foregroundStyle(Color(hex: 0x4E5260))
            .opacity(cleared > 0.06 ? 0 : 1)
            .animation(.easeOut(duration: 0.3), value: cleared > 0.06)
        }
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .mask {
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
                ctx.blendMode = .destinationOut
                let width = Self.brushRadius * 2
                for stroke in strokes {
                    guard let first = stroke.first else { continue }
                    if stroke.count == 1 {
                        ctx.fill(Path(ellipseIn: CGRect(x: first.x - width / 2, y: first.y - width / 2, width: width, height: width)),
                                 with: .color(.black))
                    } else {
                        var path = Path()
                        path.addLines(stroke)
                        ctx.stroke(path, with: .color(.black),
                                   style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                    }
                }
            }
        }
        .opacity(revealed ? 0 : 1)
        .animation(.easeOut(duration: 0.35), value: revealed)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { scratch(at: $0.location) }
                .onEnded { _ in lift() }
        )
        .allowsHitTesting(!revealed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Scratch card. Rub it to reveal your chore, or use the Reveal it for me button")
        .accessibilityHidden(revealed)
    }

    // MARK: Scratching

    private func scratch(at point: CGPoint) {
        guard !revealed else { return }
        // A soft "shh" and a light bump as the finger moves: one per 14 pt, at most every 70 ms.
        let nowT = Date()
        if !scratching {
            Haptics.prepareSlice()
            feelPoint = point
            feelTime = .distantPast
        }
        if hypot(point.x - feelPoint.x, point.y - feelPoint.y) >= 14 || !scratching,
           nowT.timeIntervalSince(feelTime) >= 0.07 {
            feelPoint = point
            feelTime = nowT
            WheelSounds.shared.scratch()
            Haptics.slice()
        }
        if !scratching {
            scratching = true
            liftedEarly = false
            strokes.append([point])
            progress.begin(at: point)
        } else {
            strokes[strokes.count - 1].append(point)
            progress.move(to: point)
        }
        cleared = progress.fraction
        if cleared >= Self.revealAt { reveal() }
    }

    private func lift() {
        guard scratching else { return }
        scratching = false
        if !revealed { liftedEarly = true }
    }

    private func reveal() {
        guard !revealed, card != nil else { return }
        let picked = chore.id, prize = card?.bonus ?? HabitStore.wheelPrize
        scratching = false
        revealing = true
        store.revealScratchCard()
        Haptics.success()
        WheelSounds.shared.landed()            // the wheel's landing chime
        catPose = (card?.bonus ?? 0) >= 20 ? .wow : .cheer      // the top prize gets the wow face
        if !reduceMotion {
            let start = Date()
            burstStart = start
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                if burstStart == start { burstStart = nil }
            }
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            catPose = .idle
            try? await Task.sleep(nanoseconds: 600_000_000)
            revealing = false
            action = store.keepQuest(chore: picked, prize: prize)     // the same "Time to take action!" screen
        }
    }

    /// Clears the table for a new card.
    private func freshCard() {
        strokes = []
        progress = ScratchProgress()
        cleared = 0
        scratching = false
        liftedEarly = false
        catPose = .idle
    }

    // MARK: Sparkles on reveal

    // Left, top (in the card's 226 x 300), size.
    private static let sparks: [(CGFloat, CGFloat, CGFloat)] = [
        (-14, -16, 30), (196, -12, 24), (206, 250, 34), (-18, 240, 22), (90, -22, 18),
    ]
    private static let burstOpacity: [(Double, Double)] = [(0, 0), (0.3, 1), (1, 0)]
    private static let burstScale: [(Double, Double)] = [(0, 0.2), (0.3, 1.2), (1, 0.8)]
    private static let burstTurn: [(Double, Double)] = [(0, 0), (0.3, 20), (1, 45)]

    private var sparkleBurst: some View {
        TimelineView(.animation(paused: burstStart == nil)) { tl in
            ZStack(alignment: .topLeading) {
                Color.clear
                if let burstStart {
                    let t = tl.date.timeIntervalSince(burstStart)
                    ForEach(Self.sparks.indices, id: \.self) { i in
                        let spot = Self.sparks[i]
                        let p = (t - Double(i) * 0.06) / 0.9
                        if p > 0, p < 1 {
                            SVGShape(d: sparklePath, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                                .fill(.white)
                                .frame(width: spot.2, height: spot.2)
                                .rotationEffect(.degrees(Keyframes.value(p, Self.burstTurn)))
                                .scaleEffect(Keyframes.value(p, Self.burstScale))
                                .opacity(Keyframes.value(p, Self.burstOpacity))
                                .offset(x: spot.0, y: spot.1)
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Button and countdown

    private static let questionIcon = "M9 9a3 3 0 1 1 4 2.8c-.7.3-1 .9-1 1.6V14M12 17.5v.01"

    private var canDeal: Bool { revealed && !revealing && cardsLeft > 0 }

    private var mainButton: some View {
        let enabled = !revealed || canDeal
        return Button {
            if !revealed {
                reveal()
            } else if canDeal, store.dealScratchCard(choreCount: chores.count) {
                Haptics.tap()
                freshCard()
            }
        } label: {
            Text(!revealed ? "Reveal it for me" : (cardsLeft > 0 ? "New card (\(cardsLeft)/3)" : "No cards left"))
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(.white)
                .frame(maxWidth: 342)
                .frame(height: 60)
                .background(Capsule().fill(enabled || revealing ? WheelColors.button : WheelColors.buttonOff))
                .shadow(color: .black.opacity(0.12), radius: 0, x: 0, y: 6)
        }
        .buttonStyle(PressScale())
        .disabled(!enabled)
        .padding(.horizontal, 24)
    }

    private var refreshText: String {
        guard let at = store.scratchRefreshAt else { return "3 cards ready" }
        let secs = max(0, Int(at.timeIntervalSince(now).rounded(.up)))
        return "New cards in \(secs / 60):" + String(format: "%02d", secs % 60)
    }
}

/// How much of the silver has been rubbed away. It only counts: a set of sample points across the
/// silver, each marked once the brush has passed over it (the erasing itself is the Canvas mask).
/// A class so that counting doesn't redraw the screen.
final class ScratchProgress {
    private static let cols = 20, rows = 27
    private var hit = [Bool](repeating: false, count: cols * rows)
    private var count = 0
    private var last: CGPoint?

    var fraction: Double { Double(count) / Double(hit.count) }

    func begin(at p: CGPoint) {
        last = p
        mark(p)
    }

    /// Walks from the last point to this one in small steps, so a fast swipe leaves no gaps.
    func move(to p: CGPoint) {
        guard let from = last else { begin(at: p); return }
        let dx = p.x - from.x, dy = p.y - from.y
        let steps = max(1, Int((hypot(dx, dy) / 6).rounded(.up)))
        for k in 1...steps {
            let f = CGFloat(k) / CGFloat(steps)
            mark(CGPoint(x: from.x + dx * f, y: from.y + dy * f))
        }
        last = p
    }

    private func mark(_ p: CGPoint) {
        let size = ScratchCardView.silverSize
        let r = ScratchCardView.brushRadius
        let cw = size.width / CGFloat(Self.cols), ch = size.height / CGFloat(Self.rows)
        let c0 = max(0, Int((p.x - r) / cw)), c1 = min(Self.cols - 1, Int((p.x + r) / cw))
        let r0 = max(0, Int((p.y - r) / ch)), r1 = min(Self.rows - 1, Int((p.y + r) / ch))
        guard c0 <= c1, r0 <= r1 else { return }
        for row in r0...r1 {
            for col in c0...c1 where !hit[row * Self.cols + col] {
                let x = (CGFloat(col) + 0.5) * cw - p.x, y = (CGFloat(row) + 0.5) * ch - p.y
                if x * x + y * y < r * r {
                    hit[row * Self.cols + col] = true
                    count += 1
                }
            }
        }
    }
}
