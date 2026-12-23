import SwiftUI
import UserNotifications

// MARK: - Sit with Mei (focus buddy, 2026-12-15)

/// Body doubling: pick one thing and 2 to 25 minutes, and Mei works beside you. Silent: no sounds
/// here, only haptics (owner, 2026-12-15). When the time is up the minutes are logged
/// (`HabitStore.endFocus`, which also gives the hidden 10-minute bonus) and you say whether the habit is
/// done or needs five more minutes: it never ticks by itself (2026-12-23).
/// Uses the store's `FocusSession`, so the timer survives the app going to the background.
struct SitWithMeiView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    /// The habit to start with (the play button on its card); nil = the first one not done.
    var startWith: Habit? = nil
    /// The length picked when it opens (a card's play button offers 2, a foggy mood 5).
    var startMinutes = 10

    @State private var pickedID: UUID?
    @State private var minutes = 10
    @State private var finished: Int?           // minutes logged, once the session ends
    @State private var tickedTitle: String?
    @State private var confirmEnd = false
    @State private var breakEnd: Date?          // a 5 minute break after a round (owner picked Pomodoro, 2026-12-15)
    @State private var lastMinutes = 10
    @State private var glad = false             // Mei smiles for a moment
    @State private var smileID = 0
    @State private var hearts = 0
    @State private var bounce = 0
    @State private var wasRunning = false      // opened with a round already going
    @State private var here = false            // the panel has come up
    @State private var ending: FocusSession?   // just over: the panel stays until Mei has leapt from the desk
    @State private var ringFull = false
    @State private var gladEnd = true          // false when stopped early
    @State private var tickedHabit: Habit?
    @State private var tickIn = false          // the habit's tick on the last page
    @State private var winding = false
    @State private var cheers = 0
    #if DEBUG
    @State private var filmed = 0
    #endif
    @State private var wind = 1.0              // the clock winds up on Start
    @State private var tickPaid = false        // this tick earned its paws
    @State private var asks = false            // the time is up: done, or five more minutes?
    @State private var last: FocusSession?     // the round that just ended
    @State private var breakBegan = Date()
    @State private var breakOver = false

    private var choices: [Int] { MeiPlus.freeFocus + (MeiPlus.showsLongFocus ? MeiPlus.longFocus : []) }
    @ObservedObject private var plus = MeiPlus.shared
    @State private var showPlus = false
    @State private var wanted: Int?            // the long time tapped before Mei Plus
    private var open: [Habit] { store.today.filter { !$0.isDoneToday } }
    private var session: FocusSession? { store.focusSession }
    private var moment: DeskMoment {
        if breakEnd != nil { return breakOver ? .rested : .resting }
        if finished != nil || ending != nil { return .done(glad: gladEnd) }
        return session.map { $0.isPaused ? .paused : .working } ?? .waiting
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x5D6FD8), Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topRow.padding(.horizontal, 20)
                Spacer(minLength: 0)
                stage
                if let breakEnd {
                    breakWords(until: breakEnd).padding(.horizontal, 20)
                    Spacer(minLength: 12)
                    breakButtons.padding(.horizontal, 20).padding(.bottom, 20)
                } else if let finished {
                    doneWords(finished).padding(.horizontal, 20)
                    Spacer(minLength: 12)
                    doneButtons(finished).padding(.horizontal, 20).padding(.bottom, 20)
                } else {
                    panel
                }
            }
        }
        .overlay { ConfettiBurst(trigger: cheers).ignoresSafeArea() }
        .stageStops(covered: showPlus)
        .fullScreenCover(isPresented: $showPlus, onDismiss: {
            if plus.active, let wanted { minutes = wanted; smile(for: 0.8) }
            wanted = nil
        }) { PaywallView().environmentObject(store) }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear {
            pickedID = startWith?.id ?? open.first?.id
            minutes = startMinutes
            UIApplication.shared.isIdleTimerDisabled = true
            wasRunning = session != nil
            here = true
            if session != nil { updateActivity() }
            #if DEBUG
            film()
            #endif
        }
        #if DEBUG
        .onReceive(NotificationCenter.default.publisher(for: .init("goj.film"))) { _ in
            filmed += 1
            switch filmed {
            case 1: withAnimation(.easeInOut(duration: 0.18)) { pickedID = open.last?.id }; smile(for: 0.8)
            case 2: start()
            case 3: withAnimation { store.pauseFocus() }
            case 4: withAnimation { store.resumeFocus() }
            case 5: store.hurryFocus(left: Double(minutes) * 30)
            case 6: store.hurryFocus(left: 0.3)
            case 7: startBreak()
            case 8: withAnimation { breakEnd = Date().addingTimeInterval(1) }
            default: anotherRound()
            }
        }
        #endif
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            if store.focusSession == nil { FocusActivity.end() }
        }
        .confirmationDialog("Stop now?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("Stop, it still counts") { finish(.early) }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("The minutes still count. The goal stays open.")
        }
    }

    // MARK: Top

    private var topRow: some View {
        HStack {
            Button {
                Haptics.tap()
                if session != nil { confirmEnd = true } else { dismiss() }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.2)))
            }
            .accessibilityLabel(session != nil && finished == nil ? "Stop focusing" : "Close")
            Spacer()
        }
        .overlay(alignment: .top) { if moment == .waiting, let goal = picked { goalPill(goal).padding(.horizontal, 54) } }
        .padding(.top, 8)
    }

    private var picked: Habit? { open.first { $0.id == pickedID } }

    /// What the round is for, over Mei while you set it up.
    private func goalPill(_ habit: Habit) -> some View {
        HStack(spacing: 10) {
            Image(habit.icon).resizable().scaledToFit().frame(width: 22, height: 22)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color(hex: habit.tileHex)))
            Text(habit.title)
                .font(Theme.font(17, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)     // two lines may hang below the row
        }
        .padding(.leading, 6)
        .padding(.trailing, 16)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.pill))
        .id(habit.id)
        .transition(.opacity)
        .accessibilityElement(children: .combine)
    }

    // MARK: The desk

    /// One stage for the whole round, so Mei is never swapped for another picture (2026-12-22).
    private var stage: some View {
        DeskScene(moment: moment, glad: glad, bounce: bounce, alreadySeated: wasRunning, wear: store.worn.clothes)
            .frame(maxWidth: .infinity, maxHeight: stageHeight)
            .overlay(RisingHearts(trigger: hearts).offset(y: -50))
            .contentShape(Rectangle())
            .onTapGesture(perform: pet)
            .accessibilityElement()
            .accessibilityLabel("Pet \(MeiName.shown)")
            .accessibilityAddTraits(.isButton)
            .padding(.bottom, breakEnd == nil && finished == nil ? -14 : 14)     // the panel covers the desk's cut edge
    }
    /// The same all the way: Mei gets bigger or smaller inside the scene, so nothing jumps.
    private var stageHeight: CGFloat { Phone.small ? 190 : 280 }

    /// Mei's desk stands on a white panel that holds everything else. The panel takes the height it
    /// needs and Mei gets what is left, so the X and the main button are always on screen
    /// (owner, 2026-12-15: ten habits as chips had pushed both off it).
    private var panel: some View {
        ZStack(alignment: .top) {
            if let s = session ?? ending { runningView(s) } else { setupView }
        }
        .padding(.top, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous)
                .fill(Color.white)
                .ignoresSafeArea(edges: .bottom)
        )
        .fixedSize(horizontal: false, vertical: true)
        .risesUp(here)
        .layoutPriority(1)
        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .offset(y: 60)))    // past the home bar too
    }

    private func pet() {
        Haptics.purr()
        hearts += 1
        smile(for: 1.4)
    }

    /// Happy eyes for a moment: petted, or something was picked.
    private func smile(for seconds: Double) {
        glad = true
        bounce += 1
        smileID += 1
        let id = smileID
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { if id == smileID { glad = false } }
    }

    // MARK: Setup

    private var setupView: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Sit with \(MeiName.shown)")
                    .font(Theme.font(28, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("\(MeiName.shown) works next to you until time is up.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 22)
            .arrives(1)

            label("What do you want to do?").arrives(2)
            // One row to swipe, so ten habits take the same room as two.
            ScrollViewReader { row in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(open) { habit in
                            taskCard(habit.title, icon: habit.icon, tile: habit.tileHex, id: habit.id)
                        }
                        taskCard("Just focus", icon: "icon-clock", tile: 0xE4EBFF, id: nil)
                    }
                    .padding(.horizontal, 22)
                }
                .onAppear {
                    // Opened from a habit card: bring that habit into view.
                    if let id = startWith?.id { DispatchQueue.main.async { row.scrollTo(id, anchor: .center) } }
                }
            }

            .arrives(3)

            label("For how long?").arrives(4)
            HStack(spacing: choices.count > 4 ? 6 : 10) {
                ForEach(choices, id: \.self) { m in timeCard(m) }
            }
            .padding(.horizontal, 22)
            .arrives(5)

            Button(action: start) {
                Text("Start")
                    .font(Theme.font(18, .black))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Capsule().fill(Theme.action))
            }
            .buttonStyle(PressScale())
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .arrives(6)
        }
        .transition(Self.swap)
    }

    /// What was on the panel is gone before the next thing comes in.
    private static let swap = AnyTransition.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.25).delay(0.14)),
                                                       removal: .opacity.animation(.easeIn(duration: 0.12)))

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(16, .heavy))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 10)
    }

    private func taskCard(_ title: String, icon: String, tile: UInt32, id: UUID?) -> some View {
        let on = pickedID == id
        return Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.18)) { pickedID = id }
            smile(for: 0.8)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(icon).resizable().scaledToFit().frame(width: 28, height: 28)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(on ? .white : Color(hex: tile)))
                Text(title)
                    .font(Theme.font(14, .heavy))
                    .foregroundStyle(on ? .white : Theme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 38, alignment: .topLeading)
            }
            .padding(11)
            .frame(width: 108)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(on ? Theme.action : Theme.periWash))
        }
        .buttonStyle(PressScale())
        .id(id)
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func timeCard(_ m: Int) -> some View {
        let on = minutes == m, locked = MeiPlus.locksFocus(m), five = choices.count > 4
        return Button {
            Haptics.tap()
            if locked { wanted = m; showPlus = true; return }
            withAnimation(.easeInOut(duration: 0.18)) { minutes = m }
            smile(for: 0.8)
        } label: {
            let words = Group {
                Text("\(m)").font(Theme.font(22, .black))
                Text("min").font(Theme.font(five ? 13 : 14, .heavy))
            }
            Group {
                if five { VStack(spacing: -3) { words } } else { HStack(alignment: .firstTextBaseline, spacing: 4) { words } }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(on ? .white : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(on ? Theme.action : Theme.periWash))
            .overlay(alignment: .top) { if locked { PlusTag().scaleEffect(0.88).offset(y: -14) } }
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("\(m) minutes" + (locked ? ", part of Mei Plus" : ""))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Running

    private func runningView(_ s: FocusSession) -> some View {
        let idle = s.isPaused && ending == nil
        return VStack(spacing: 20) {
            TimelineView(.periodic(from: .now, by: 1)) { line in
                let left = s.remaining(at: line.date)
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .trim(from: 0, to: wind)
                            .stroke(Theme.periWash, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        // Winding up: a blue dash runs once around ahead of the clock.
                        if wind < 1 || winding {
                            Circle()
                                .trim(from: max(0, wind - 0.16), to: wind)
                                .stroke(Theme.action.opacity(winding ? 1 : 0), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        // Ten small steps a second (a tenth of a point each) look like a glide. A
                        // one-second animation started again every second kept the whole screen
                        // drawing at full rate for the 25 minutes.
                        TimelineView(Beat(fps: reduceMotion ? 1 : 10, paused: s.isPaused || phase != .active)) { tick in
                            Circle()
                                .trim(from: 0, to: s.total > 0 ? CGFloat(1 - s.remaining(at: tick.date) / s.total) : 0)
                                .stroke(idle ? Theme.quietIcon : Theme.action, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .opacity(winding ? 0 : 1)
                        // Done: what is left of the ring closes in green.
                        Circle()
                            .trim(from: 0, to: ringFull ? 1 : 0)
                            .stroke(Theme.doneGreen, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .opacity(ringFull ? 1 : 0)
                        VStack(spacing: 2) {
                            WindingClock(k: wind, left: left)
                                .font(Theme.font(44, .black, scales: false))
                                .monospacedDigit()
                                .foregroundStyle(idle ? Theme.muted : Theme.ink)
                            Text(s.task)
                                .font(Theme.font(14, .bold))
                                .foregroundStyle(Theme.muted)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                    }
                    .frame(width: ringSize, height: ringSize)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Int(ceil(left / 60))) minutes left. \(s.task)")
                    if stepHabit == nil {
                        let words = ending != nil ? (gladEnd ? "You did it." : "That's okay.") : s.isPaused ? "Paused. Take your time." : workLine(left: left, total: s.total)
                        Text(words)
                            .font(Theme.font(17, .heavy))
                            .foregroundStyle(Theme.ink)
                            .id(words)
                            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: reduceMotion ? 0 : 10))
                                                        .animation(.easeOut(duration: 0.25).delay(0.12)),
                                                    removal: .opacity.animation(.easeIn(duration: 0.1))))
                    }
                }
                // Halfway: Mei looks up and is proud of you, without a buzz.
                .onChange(of: left <= s.total / 2) { _, half in if half, left > 5 { smile(for: 2.4) } }
            }
            // A split habit: the step to do now takes the place of Mei's line (2026-12-21).
            if let habit = stepHabit {
                StepBox(habit: habit, onDone: { stepDone(habit) }, onUndo: { store.undoStep(habit) })
            }
            HStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    if s.isPaused { store.resumeFocus(); scheduleEndNote() } else { store.pauseFocus(); cancelEndNote() }
                    updateActivity()
                } label: {
                    Text(idle ? "Keep going" : "Pause")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Capsule().fill(Theme.periWash))
                }
                .buttonStyle(PressScale())
                // Done with the thing early: it still ticks (the X is for stopping without it).
                Button {
                    Haptics.tap()
                    finish(.saidDone)
                } label: {
                    Text("I'm done")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Capsule().fill(Theme.action))
                }
                .buttonStyle(PressScale())
            }
            .opacity(ending == nil ? 1 : 0)         // over: the next page has its own buttons
            .animation(.easeOut(duration: 0.15), value: ending == nil)
        }
        .padding(.horizontal, 22)
        .transition(Self.swap)
        .allowsHitTesting(ending == nil)
        // The end has its own clock: the ticking text can miss its last second.
        .task(id: s) {
            guard !s.isPaused, ending == nil else { return }
            try? await Task.sleep(for: .seconds(max(0, s.remaining()) + 0.02))
            guard !Task.isCancelled, finished == nil, let now = store.focusSession, !now.isPaused, now.remaining() <= 0 else { return }
            finish(.timeUp)
        }
        .onChange(of: phase) { _, now in
            // Back from the background with the time already up.
            if now == .active, let s = store.focusSession, !s.isPaused, s.remaining() <= 0, finished == nil {
                finish(.timeUp)
            }
        }
    }

    /// The running habit, when it has tiny steps still to do.
    private var stepHabit: Habit? {
        guard let id = session?.habitID else { return nil }
        return store.habits.first { $0.id == id && $0.currentStep != nil }
    }
    private var ringSize: CGFloat { stepHabit == nil ? 210 : Phone.small ? 160 : 190 }

    /// The last step is the whole thing done, the same as "I'm done".
    private func stepDone(_ habit: Habit) {
        if store.takeStep(habit) { smile(for: 1.4) } else { finish(.saidDone) }
    }

    private func workLine(left: TimeInterval, total: TimeInterval) -> String {
        let done = total > 0 ? 1 - left / total : 0
        if done < 0.1 { return "Here we go. Just start." }
        if done < 0.5 { return "\(MeiName.shown)'s working too." }
        if done < 0.85 { return "You're halfway there." }
        return "Almost done. Keep going."
    }

    static func clock(_ t: TimeInterval) -> String {
        let s = Int(ceil(t))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    // MARK: Done

    /// The last page comes in 0.62 s after the end and waits for Mei's landing.
    private var wait: Double { reduceMotion ? 0 : DeskScene.landing - 0.62 }
    private static let page = AnyTransition.asymmetric(insertion: .identity, removal: .opacity.animation(.easeOut(duration: 0.15)))

    /// Mei has just landed in front of you: the minutes count up, and the habit gets its tick here.
    private func doneWords(_ logged: Int) -> some View {
        VStack(spacing: 16) {
            Group {
                if asks {
                    Text("You did it")
                } else if logged > 0 {
                    CountingText(value: logged, from: 1, delay: wait + 0.1) { $0 == 1 ? "1 minute together" : "\($0) minutes together" }
                } else {
                    Text("You sat down. That counts.")
                }
            }
            .font(Theme.font(30, .black))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .arrives(0, after: wait)
            if let title = tickedTitle ?? (asks ? tickedHabit?.title : nil) {
                tickedCard(title).arrives(1, after: wait)
            } else {
                Text(asks ? (logged == 1 ? "1 minute together" : "\(logged) minutes together") : "No rush. Same time tomorrow?")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Theme.pill))
                    .arrives(1, after: wait)
            }
        }
        .transition(Self.page)
    }

    /// The habit as Home shows it, ticked while Mei looks at it.
    private func tickedCard(_ title: String) -> some View {
        HStack(spacing: 12) {
            if let h = tickedHabit {
                Image(h.icon).resizable().scaledToFit().frame(width: 26, height: 26)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color(hex: h.tileHex)))
            }
            Text(title)
                .font(Theme.font(17, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            // What the tick earns, as on Home.
            if tickedTitle == nil || !asks || tickPaid {
                HStack(spacing: 3) {
                    Text("+5").font(Theme.font(14, .heavy, scales: false)).foregroundStyle(Theme.muted)
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 14, height: 14)
                }
                .scaleEffect(tickIn && !reduceMotion ? 1.25 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: tickIn)
            }
            TickMark(p: tickIn ? 1 : 0, done: tickIn)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tickedTitle == nil ? title : "\(title): done")
    }

    private func doneButtons(_ logged: Int) -> some View {
        let toTick = asks && tickedHabit != nil && tickedTitle == nil
        let more = asks && (toTick || tickedHabit == nil)
        return VStack(spacing: 12) {
            Button {
                Haptics.tap()
                if toTick { tickItOff() } else { dismiss() }
            } label: {
                Text(toTick ? "Tick it off" : more ? "Done" : "Nice")
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.action)
                    .contentTransition(.opacity)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(PressScale())
            if more {
                Button {
                    Haptics.tap()
                    fiveMore()
                } label: {
                    Text("5 more minutes")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Capsule().fill(Theme.pill))
                }
                .buttonStyle(PressScale())
            }
            if logged >= 5 {
                // The break stays, quieter while there is something to choose.
                Button {
                    Haptics.tap()
                    startBreak()
                } label: {
                    Text("Take a 5 minute break")
                        .font(Theme.font(more ? 16 : 17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: more ? 44 : 52)
                        .background(Capsule().fill(more ? .clear : Theme.pill))
                        .contentShape(Capsule())
                }
                .buttonStyle(PressScale())
            }
        }
        // The same room before and after the tick, so Mei does not slide down when a button leaves.
        .frame(minHeight: asks ? (logged >= 5 ? 176 : 120) : 0, alignment: .bottom)
        .arrives(3, after: wait + 0.35)
        .transition(Self.page)
    }

    // MARK: Break

    /// Five minutes off with Mei, then another round or done (a gentle Pomodoro).
    private func breakWords(until end: Date) -> some View {
            TimelineView(.periodic(from: .now, by: 1)) { line in
                let left = max(0, end.timeIntervalSince(line.date))
                let words = left <= 0 ? "Break's over. Ready when you are."
                    : reduceMotion ? "Stretch, and have a sip of your drink."
                    : BreakStep.at(line.date.timeIntervalSince(breakBegan)).step.words
                VStack(spacing: 12) {
                    Text(words)
                        .font(Theme.font(20, .black))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .id(words)
                        .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: reduceMotion ? 0 : 12))
                                                    .animation(.easeOut(duration: 0.3).delay(0.14)),
                                                removal: .opacity.animation(.easeIn(duration: 0.12))))
                    if left > 0 {
                        Text(Self.clock(left))
                            .font(Theme.font(44, .black, scales: false))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    // One dot for each minute, filling as it passes.
                    HStack(spacing: 9) {
                        ForEach(0..<5, id: \.self) { i in
                            Capsule().fill(Color.white.opacity(0.28))
                                .overlay(alignment: .leading) {
                                    Capsule().fill(.white).frame(width: 34 * min(1, max(0, (300 - left) / 60 - Double(i))))
                                }
                                .frame(width: 34, height: 8)
                                .clipShape(Capsule())
                        }
                    }
                    .animation(.linear(duration: reduceMotion ? 0 : 1), value: left)
                }
                .accessibilityElement(children: .combine)
                .onChange(of: left <= 0) { _, over in
                    guard over else { return }
                    Haptics.success()
                    breakOver = true
                    FocusActivity.end()
                }
            }
            .arrives(0)
            .transition(Self.page)
    }

    private var breakButtons: some View {
        VStack(spacing: 12) {
            Button {
                Haptics.tap()
                anotherRound()
            } label: {
                Text("Another round")
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(PressScale())
            .arrives(2)
            Button {
                Haptics.tap()
                FocusActivity.end()
                dismiss()
            } label: {
                Text("Done for now")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Capsule().fill(Theme.pill))
            }
            .buttonStyle(PressScale())
            .arrives(3)
        }
        .transition(Self.page)
    }

    // MARK: Actions

    private func start() {
        let habit = open.first { $0.id == pickedID }
        sitDown()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            store.startFocus(task: habit?.title ?? "Just focus", habitID: habit?.id, minutes: minutes)
        }
        lastMinutes = minutes
        scheduleEndNote()
        updateActivity()
    }

    /// Mei's leap to the desk, felt twice (taking off, paws on the table), while the clock winds up.
    private func sitDown() {
        glad = false
        Haptics.tap()
        guard !reduceMotion else { return }
        after(0.46) { Haptics.tap() }
        after(DeskScene.paws) { Haptics.typeTick() }
        wind = 0
        winding = true
        after(0.2) { withAnimation(.easeInOut(duration: 0.95)) { wind = 1 } }
        after(1.17) { withAnimation(.easeOut(duration: 0.2)) { winding = false } }
    }

    private func after(_ seconds: Double, _ run: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: run)
    }

    private func startBreak() {
        let end = Date().addingTimeInterval(5 * 60)
        breakBegan = Date()
        breakOver = false
        withAnimation(.easeInOut(duration: 0.35)) { breakEnd = end }
        FocusActivity.show(end: end, pausedLeft: nil, onBreak: true, task: "Break")
        scheduleNote(in: 5 * 60, body: "Break's over. Another round with Mei?")
    }

    /// The goal, now that you say it is done: Home's tick, with its paws. Once only, whatever happens.
    private func tickItOff() {
        guard tickedTitle == nil, let habit = tickedHabit else { return }
        tickPaid = store.tickAfterFocus(habit.id, at: last?.endDate ?? Date())
        withAnimation(.easeInOut(duration: 0.2)) { tickedTitle = habit.title }
        Haptics.success()
        smile(for: 2.4)
        if tickPaid { cheers += 1 }
        withAnimation(reduceMotion ? nil : .linear(duration: TickMark.duration)) { tickIn = true }
    }

    private func fiveMore() { goAgain(minutes: 5) }
    private func anotherRound() { goAgain(minutes: lastMinutes) }

    /// Another round: for the same goal while it is open, else just focus.
    private func goAgain(minutes: Int) {
        cancelEndNote()
        let goal = tickedTitle == nil ? store.habits.first { $0.id == last?.habitID && !$0.isDoneToday } : nil
        lastMinutes = minutes
        sitDown()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            breakEnd = nil
            finished = nil
            tickedTitle = nil
            asks = false
            store.startFocus(task: goal?.title ?? "Just focus", habitID: goal?.id, minutes: minutes)
        }
        scheduleEndNote()
        updateActivity()
    }

    /// Puts the running session on the Lock Screen and in the Dynamic Island.
    private func updateActivity() {
        guard let s = store.focusSession else { return }
        FocusActivity.show(end: s.endDate, pausedLeft: s.pausedRemaining, onBreak: false, task: s.task)
    }

    private enum End { case timeUp, saidDone, early }

    /// Ends the session. "I'm done" ticks its habit; when the time is up you are asked first; stopping
    /// with the X logs the minutes only.
    private func finish(_ how: End) {
        cancelEndNote()
        guard ending == nil, finished == nil, var round = session else { return }
        last = round
        round.pausedRemaining = round.remaining()       // the picture of it stands still
        let habit = store.habits.first { $0.id == session?.habitID }
        let (logged, ticked) = store.endFocus(done: how == .saidDone)
        // Ticked meanwhile, on the widget or a reminder: shown as done, and never paid again.
        let already = how == .timeUp && habit.map { store.isDone($0, on: round.endDate) } == true
        tickedHabit = habit
        tickPaid = ticked != nil
        asks = how == .timeUp
        lastMinutes = round.minutes
        gladEnd = how != .early
        glad = false
        winding = false
        wind = 1
        tickIn = false
        tickedTitle = already ? habit?.title : ticked
        FocusActivity.endSoon()
        Haptics.success()
        guard !reduceMotion else {
            finished = logged
            tickIn = tickedTitle != nil
            return
        }
        ending = round
        if gladEnd { withAnimation(.easeInOut(duration: 0.45)) { ringFull = true } }
        after(0.62) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                finished = logged
                ending = nil
            }
            ringFull = false
        }
        let wait = DeskScene.landing
        after(wait) { Haptics.typeTick(); if gladEnd { cheers += 1 } }
        guard tickedTitle != nil else { return }
        after(wait + 0.62) {
            Haptics.success()
            withAnimation(.linear(duration: TickMark.duration)) { tickIn = true }
        }
    }

    // A kind note at the end, in case the phone is locked (only if notifications are allowed).
    private static let noteID = "goj.focus.end"
    /// Taking a note back waits for the system's answer. On the main thread that once froze the whole
    /// screen at 0:01, so notes are set and taken back here, in order.
    private static let notes = DispatchQueue(label: "goj.focus.notes")
    private func scheduleEndNote() {
        guard let s = store.focusSession, !s.isPaused else { return }
        scheduleNote(in: s.remaining(), body: "Time's up. Nice focus. Come see Mei.")
    }
    private func scheduleNote(in left: TimeInterval, body: String) {
        let set = Date()
        Self.notes.async { UNUserNotificationCenter.current().getNotificationSettings { settings in
            let left = left - Date().timeIntervalSince(set)
            guard settings.authorizationStatus == .authorized, left > 1 else { return }
            let content = UNMutableNotificationContent()
            content.title = "Mei"
            content.body = body
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: Self.noteID, content: content, trigger: trigger))
        } }
    }
    private func cancelEndNote() {
        Self.notes.async { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.noteID]) }
    }
}

/// The minutes run up from nothing when a round starts, then this is simply the time left.
private struct WindingClock: View, Animatable {
    var k: Double
    var left: TimeInterval
    var animatableData: Double { get { k } set { k = newValue } }
    var body: some View { Text(SitWithMeiView.clock(left * k)) }
}

#if DEBUG
extension SitWithMeiView {
    /// `-debug.play sit`: each cue is one step (pick, Start, pause, go on, halfway, time up, break,
    /// the break's end, another round).
    fileprivate func film() {
        guard FilmCue.name == "sit" else { return }
        FilmCue.wait { NotificationCenter.default.post(name: .init("goj.film"), object: nil) }
    }
}
#endif
