import SwiftUI
import UserNotifications

// MARK: - Sit with Mei (focus buddy, 2026-12-15)

/// Body doubling: pick one thing and 5, 10 or 25 minutes, and Mei works beside you while a soft
/// sound of your pick plays (made in code, `FocusSound`: rain, café, typing, fire). When the time is up the habit ticks itself and the
/// minutes are logged (`HabitStore.endFocus`, which also gives the hidden 10-minute bonus).
/// Uses the store's `FocusSession`, so the timer survives the app going to the background.
struct SitWithMeiView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @ObservedObject private var sound = FocusSound.shared

    /// The habit to start with (from a habit card's menu); nil = the first one not done.
    var startWith: Habit? = nil
    /// The length picked when it opens (a foggy mood offers 5).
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

    private static let choices = [5, 10, 25]
    private var open: [Habit] { store.today.filter { !$0.isDoneToday } }
    private var session: FocusSession? { store.focusSession }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x5D6FD8), Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topRow.padding(.horizontal, 20)
                if breakEnd != nil || finished != nil {
                    Spacer(minLength: 8)
                    Group {
                        if let breakEnd { breakView(until: breakEnd) } else if let finished { doneView(finished) }
                    }
                    .padding(.horizontal, 20)
                    Spacer(minLength: 8)
                } else {
                    desk
                }
            }
            .padding(.bottom, breakEnd != nil || finished != nil ? 20 : 0)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear {
            pickedID = startWith?.id ?? open.first?.id
            minutes = startMinutes
            UIApplication.shared.isIdleTimerDisabled = true
            if session != nil { updateActivity() }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            sound.stop()
            if store.focusSession == nil { FocusActivity.end() }
        }
        .confirmationDialog("Stop now?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("Stop, it still counts") { finish(early: true) }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("The minutes still count. The habit stays open.")
        }
    }

    // MARK: Top

    private var topRow: some View {
        HStack {
            Button {
                Haptics.tap()
                if session != nil, finished == nil { confirmEnd = true } else { dismiss() }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.2)))
            }
            .accessibilityLabel(session != nil && finished == nil ? "Stop focusing" : "Close")
            Spacer()
            Menu {
                ForEach(FocusSound.Kind.allCases) { kind in
                    Button {
                        Haptics.tap()
                        sound.toggle(kind)
                    } label: {
                        Label(sound.playing == kind ? "\(kind.title) (on)" : kind.title, systemImage: kind.symbol)
                    }
                }
                if sound.playing != nil {
                    Button("Sound off", systemImage: "speaker.slash.fill") { sound.stop() }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: sound.playing?.symbol ?? "speaker.wave.2.fill")
                    Text(sound.playing?.title ?? "Sound").font(Theme.font(14, .heavy))
                    Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(Capsule().fill(Color.white.opacity(sound.playing != nil ? 0.3 : 0.18)))
                .frame(minHeight: 44)
            }
            .accessibilityLabel(sound.playing.map { "Sound: \($0.title)" } ?? "Sound off")
        }
        .padding(.top, 8)
    }

    // MARK: The desk

    /// Mei's desk stands on a white panel that holds everything else. The panel takes the height it
    /// needs and Mei gets what is left, so the X and the main button are always on screen
    /// (owner, 2026-12-15: ten habits as chips had pushed both off it).
    private var desk: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            MeiAtWork(working: session.map { !$0.isPaused } ?? false, glad: glad)
                .frame(maxWidth: 280, maxHeight: session == nil ? 250 : 290)
                .overlay(RisingHearts(trigger: hearts).offset(y: -50))
                .contentShape(Rectangle())
                .onTapGesture(perform: pet)
                .accessibilityElement()
                .accessibilityLabel("Pet Mei")
                .accessibilityAddTraits(.isButton)
                .padding(.bottom, -14)          // the panel covers the desk's cut edge
            Group {
                if let session { runningView(session) } else { setupView }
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
            .layoutPriority(1)
        }
    }

    private func pet() {
        Haptics.purr()
        hearts += 1
        smile(for: 1.4)
    }

    /// Happy eyes for a moment: petted, or something was picked.
    private func smile(for seconds: Double) {
        glad = true
        smileID += 1
        let id = smileID
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { if id == smileID { glad = false } }
    }

    // MARK: Setup

    private var setupView: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Sit with Mei")
                    .font(Theme.font(28, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Mei works next to you until time is up.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 22)

            label("What do you want to do?")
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

            label("For how long?")
            HStack(spacing: 10) {
                ForEach(Self.choices, id: \.self) { m in timeCard(m) }
            }
            .padding(.horizontal, 22)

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
        }
    }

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
        let on = minutes == m
        return Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.18)) { minutes = m }
            smile(for: 0.8)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(m)").font(Theme.font(22, .black))
                Text("min").font(Theme.font(14, .heavy))
            }
            .foregroundStyle(on ? .white : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(on ? Theme.action : Theme.periWash))
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("\(m) minutes")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Running

    private func runningView(_ s: FocusSession) -> some View {
        VStack(spacing: 20) {
            TimelineView(.periodic(from: .now, by: 1)) { line in
                let left = s.remaining(at: line.date)
                VStack(spacing: 16) {
                    ZStack {
                        Circle().stroke(Theme.periWash, lineWidth: 14)
                        Circle()
                            .trim(from: 0, to: s.total > 0 ? CGFloat(1 - left / s.total) : 0)
                            .stroke(Theme.action, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(reduceMotion ? nil : .linear(duration: 1), value: left)
                        VStack(spacing: 2) {
                            Text(clock(left))
                                .font(Theme.font(44, .black, scales: false))
                                .monospacedDigit()
                                .foregroundStyle(Theme.ink)
                            Text(s.task)
                                .font(Theme.font(14, .bold))
                                .foregroundStyle(Theme.muted)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                    }
                    .frame(width: 210, height: 210)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Int(ceil(left / 60))) minutes left. \(s.task)")
                    Text(s.isPaused ? "Paused. Take your time." : workLine(left: left, total: s.total))
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                }
                .onChange(of: left <= 0) { _, over in if over && finished == nil { finish(early: false) } }
            }
            HStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    if s.isPaused { store.resumeFocus(); scheduleEndNote() } else { store.pauseFocus(); cancelEndNote() }
                    updateActivity()
                } label: {
                    Text(s.isPaused ? "Keep going" : "Pause")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Capsule().fill(Theme.periWash))
                }
                .buttonStyle(PressScale())
                // Done with the thing early: it still ticks (the X is for stopping without it).
                Button {
                    Haptics.tap()
                    finish(early: false)
                } label: {
                    Text("I'm done")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Capsule().fill(Theme.action))
                }
                .buttonStyle(PressScale())
            }
        }
        .padding(.horizontal, 22)
        .onChange(of: phase) { _, now in
            // Back from the background with the time already up.
            if now == .active, let s = store.focusSession, !s.isPaused, s.remaining() <= 0, finished == nil {
                finish(early: false)
            }
        }
    }

    private func workLine(left: TimeInterval, total: TimeInterval) -> String {
        let done = total > 0 ? 1 - left / total : 0
        if done < 0.1 { return "Here we go. Just start." }
        if done < 0.5 { return "Mei's working too." }
        if done < 0.85 { return "You're halfway there." }
        return "Almost done. Keep going."
    }

    private func clock(_ t: TimeInterval) -> String {
        let s = Int(ceil(t))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    // MARK: Done

    private func doneView(_ logged: Int) -> some View {
        VStack(spacing: 18) {
            GojHomeRig(act: .cheer(1), happy: true)
                .frame(width: 170, height: 180)
                .compositingGroup()
                .accessibilityHidden(true)
            Text(logged > 1 ? "\(logged) minutes together" : logged == 1 ? "1 minute together" : "You sat down. That counts.")
                .font(Theme.font(30, .black))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            if let tickedTitle {
                Text("\(tickedTitle): done.")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
            } else {
                Text("No rush. Same time tomorrow?")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(.white.opacity(0.9))
            }
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Text("Nice")
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(PressScale())
            .padding(.top, 10)
            if logged >= 5 {
                Button {
                    Haptics.tap()
                    startBreak()
                } label: {
                    Text("Take a 5 minute break")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Capsule().fill(Color.white.opacity(0.22)))
                }
                .buttonStyle(PressScale())
            }
        }
    }

    // MARK: Break

    /// Five minutes off with Mei, then another round or done (a gentle Pomodoro).
    private func breakView(until end: Date) -> some View {
        VStack(spacing: 18) {
            GojHomeRig(act: .stretch, autoBlink: true)
                .frame(width: 170, height: 180)
                .compositingGroup()
                .accessibilityHidden(true)
            TimelineView(.periodic(from: .now, by: 1)) { line in
                let left = max(0, end.timeIntervalSince(line.date))
                VStack(spacing: 6) {
                    Text(left > 0 ? clock(left) : "Break's over")
                        .font(Theme.font(44, .black, scales: false))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(left > 0 ? "Break. Stretch, sip some water." : "Ready when you are.")
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .accessibilityElement(children: .combine)
                .onChange(of: left <= 0) { _, over in if over { Haptics.success(); FocusActivity.end() } }
            }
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
            .padding(.top, 10)
            Button {
                Haptics.tap()
                FocusActivity.end()
                dismiss()
            } label: {
                Text("Done for now")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Capsule().fill(Color.white.opacity(0.22)))
            }
            .buttonStyle(PressScale())
        }
    }

    // MARK: Actions

    private func start() {
        let habit = open.first { $0.id == pickedID }
        Haptics.success()
        withAnimation(.easeInOut(duration: 0.35)) {
            store.startFocus(task: habit?.title ?? "Just focus", habitID: habit?.id, minutes: minutes)
        }
        lastMinutes = minutes
        scheduleEndNote()
        updateActivity()
    }

    private func startBreak() {
        let end = Date().addingTimeInterval(5 * 60)
        withAnimation(.easeInOut(duration: 0.35)) { breakEnd = end }
        FocusActivity.show(end: end, pausedLeft: nil, onBreak: true, task: "Break")
        scheduleNote(in: 5 * 60, body: "Break's over. Another round with Mei?")
    }

    private func anotherRound() {
        cancelEndNote()
        Haptics.success()
        withAnimation(.easeInOut(duration: 0.35)) {
            breakEnd = nil
            finished = nil
            tickedTitle = nil
            store.startFocus(task: "Just focus", habitID: nil, minutes: lastMinutes)
        }
        scheduleEndNote()
        updateActivity()
    }

    /// Puts the running session on the Lock Screen and in the Dynamic Island.
    private func updateActivity() {
        guard let s = store.focusSession else { return }
        FocusActivity.show(end: s.endDate, pausedLeft: s.pausedRemaining, onBreak: false, task: s.task)
    }

    /// Ends the session. Time up or "I'm done" ticks its habit; stopping with the X logs the minutes only.
    private func finish(early: Bool) {
        cancelEndNote()
        let habitID = store.focusSession?.habitID
        let logged = store.endFocus()
        if !early, let id = habitID, let habit = store.today.first(where: { $0.id == id }), !habit.isDoneToday {
            _ = store.toggle(habit)
            tickedTitle = habit.title
        }
        FocusActivity.end()
        Haptics.success()
        Chime.shared.play()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { finished = logged }
    }

    // A kind note at the end, in case the phone is locked (only if notifications are allowed).
    private static let noteID = "goj.focus.end"
    private func scheduleEndNote() {
        guard let s = store.focusSession, !s.isPaused else { return }
        scheduleNote(in: s.remaining(), body: "Time's up. Nice focus. Come see Mei.")
    }
    private func scheduleNote(in left: TimeInterval, body: String) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized, left > 1 else { return }
            let content = UNMutableNotificationContent()
            content.title = "Mei"
            content.body = body
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: Self.noteID, content: content, trigger: trigger))
        }
    }
    private func cancelEndNote() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.noteID])
    }
}

/// Mei at the desk (owner's pack 24, 2026-12-15): Home's rig without arms, looking down at the
/// laptop, with the desk, the steam and the typing paws on the same 510 x 540 canvas on top. Working:
/// bursts of typing (the two paw frames swap every 0.2 s for 2.4 s, then the paws rest 1.6 s), the
/// steam swaps every 0.7 s, a blink and a glance up now and then. Not working (before the start and
/// while paused): the paws rest and Mei looks at you. Reduce Motion: resting paws, still steam.
struct MeiAtWork: View {
    var working: Bool
    var glad = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { line in
            let t = line.date.timeIntervalSinceReferenceDate
            let fur = GojCoat.current.suffix
            let live = working && !reduceMotion
            let look = t.truncatingRemainder(dividingBy: 22)
            let eyes: GojHomeRig.Eyes = glad ? .happy : !working ? .open
                : reduceMotion ? .down
                : look < 0.2 ? .closed
                : look > 19.5 ? .open
                : .down
            let burst = t.truncatingRemainder(dividingBy: 4.0) < 2.4
            let paws = !live || !burst ? "FocusPawsRest"
                : Int(t / 0.2) % 2 == 0 ? "FocusPawsType1" : "FocusPawsType2"
            let steam = reduceMotion || Int(t / 0.7) % 2 == 0 ? "FocusSteam1" : "FocusSteam2"
            ZStack {
                GojHomeRig(eyes: eyes, wear: [], moving: !reduceMotion, noArms: true)
                Image("FocusDesk").resizable().scaledToFit()
                Image(paws + fur).resizable().scaledToFit()
                Image(steam).resizable().scaledToFit().opacity(0.9)
            }
            .aspectRatio(510.0 / 540, contentMode: .fit)
            .compositingGroup()
        }
        .accessibilityHidden(true)
    }
}
