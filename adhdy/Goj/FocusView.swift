import SwiftUI

/// Focus with Goj: pick one thing, pick a time, Goj sits with you.
/// The tab bar hides while a session is running.
struct FocusView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav
    @ObservedObject private var rain = RainSound.shared
    @Environment(\.scenePhase) private var scenePhase

    static let durations = [2, 5, 10, 20, 25]

    // Before starting
    @State private var minutes = 10
    @State private var task = ""
    @State private var habitID: UUID? = nil
    @State private var showPicker = false

    // While running
    @State private var thoughtDraft = ""
    @FocusState private var thoughtFocused: Bool
    @State private var confirmStop = false
    @State private var finishAnnounced = false

    // Celebration
    @State private var confetti = 0
    @State private var showPaws = false
    @State private var bubble: String? = nil

    // After a session
    @State private var summary: Summary? = nil

    struct Summary: Equatable {
        var minutes: Int
        var didIt: Bool
        var task: String
    }

    var body: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        scene(width: geo.size.width, topInset: geo.safeAreaInsets.top)
                        sheet
                            .background(
                                TopRoundedShape(radius: 36)
                                    .fill(Color.white)
                                    .shadow(color: Theme.shadow, radius: 14, x: 0, y: -6)
                            )
                            .padding(.top, -sheetOverlap(width: geo.size.width))
                    }
                    .padding(.bottom, 30)
                    .id("top")
                }
                .ignoresSafeArea(edges: .top)
                .background(
                    VStack(spacing: 0) {
                        Color(hex: 0x1D4372)
                        Color.white
                    }
                    .ignoresSafeArea()
                )
                .onChange(of: thoughtFocused) { _, focused in
                    if focused { withAnimation { proxy.scrollTo("thoughts", anchor: .center) } }
                }
            }
        }
        .sheet(isPresented: $showPicker) {
            FocusTaskPicker(task: $task, habitID: $habitID).environmentObject(store)
        }
        .confirmationDialog("Stop this session?", isPresented: $confirmStop, titleVisibility: .visible) {
            Button("Stop and keep my minutes") { finish(didIt: false) }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("No problem either way. Whatever you did still counts.")
        }
        .onAppear(perform: setUp)
        .onChange(of: nav.focusPreset) { applyPreset() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { checkFinished() }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            checkFinished()
        }
    }

    // MARK: Scene

    private func sceneHeight(width: CGFloat) -> CGFloat { width * 1200 / 1170 }
    private func sheetOverlap(width: CGFloat) -> CGFloat { sceneHeight(width: width) * 0.11 }

    private func scene(width: CGFloat, topInset: CGFloat) -> some View {
        SceneImage(name: "SceneFocusNight", aspect: 1200 / 1170, width: width)
            .overlay(ConfettiBurst(trigger: confetti))
            .overlay(alignment: .bottomTrailing) {
                if let bubble {
                    SpeechBubble(name: "Goj", text: bubble)
                        .frame(maxWidth: 170, alignment: .leading)
                        .padding(.trailing, 18)
                        .padding(.bottom, sheetOverlap(width: width) + 120)
                        .transition(.scale(scale: 0.85, anchor: .bottomLeading).combined(with: .opacity))
                }
            }
            .overlay(alignment: .top) {
                HStack(spacing: 10) {
                    Button(action: back) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.white.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back")

                    Spacer()

                    Text("Focus with Goj")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 40)
                        .background(Capsule().fill(Color(hex: 0x173A66, opacity: 0.85)))
                        .accessibilityAddTraits(.isHeader)

                    Spacer()

                    Button {
                        Haptics.tap()
                        rain.toggle()
                    } label: {
                        Image("icon-rain")
                            .resizable()
                            .frame(width: 28, height: 28)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(rain.isPlaying ? Theme.skyWash : Color.white))
                            .overlay(Circle().stroke(rain.isPlaying ? Theme.sky : .clear, lineWidth: 2.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(rain.isPlaying ? "Stop rain sound" : "Play rain sound")
                }
                .padding(.horizontal, 16)
                .padding(.top, topInset + 4)
            }
    }

    // MARK: Sheet

    @ViewBuilder
    private var sheet: some View {
        VStack(alignment: .leading, spacing: 22) {
            if let summary {
                summaryCard(summary)
            } else {
                workingOn
                if store.focusSession == nil { durationPicker }
                timerRow
                if store.focusSession != nil { parkedThoughts.id("thoughts") }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private var currentTask: String {
        store.focusSession?.task ?? (task.isEmpty ? "One thing at a time" : task)
    }

    private var workingOn: some View {
        HStack(spacing: 14) {
            Image("icon-notebook").resizable().frame(width: 40, height: 40).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow(text: "Working on")
                Text(currentTask)
                    .font(Theme.font(20, .heavy))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            if store.focusSession == nil {
                Button("Change") {
                    Haptics.tap()
                    showPicker = true
                }
                .font(Theme.font(16, .bold))
                .foregroundStyle(Theme.link)
                .frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(hex: 0xF0F8FC)))
        .accessibilityElement(children: .combine)
    }

    private var durationPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(text: "How long")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { durationPills(compact: true) }
                FlowLayout(spacing: 8) { durationPills(compact: false) }
            }
        }
    }

    @ViewBuilder
    private func durationPills(compact: Bool) -> some View {
        ForEach(Self.durations, id: \.self) { m in
            ChoicePill(label: "\(m) min", selected: minutes == m, compact: compact) {
                Haptics.tap()
                minutes = m
            }
        }
    }

    private var timerRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                ring.frame(width: 160, height: 160)
                buttons
            }
            VStack(spacing: 18) {
                ring.frame(width: 180, height: 180)
                buttons
            }
        }
    }

    private var ring: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let session = store.focusSession
            let total = session?.total ?? TimeInterval(minutes * 60)
            let left = session?.remaining(at: context.date) ?? total
            ZStack {
                TimerRing(fraction: CGFloat(left / max(total, 1)))
                VStack(spacing: 0) {
                    Text(Self.clock(left))
                        .font(Theme.font(38, .heavy))
                        .monospacedDigit()
                        .foregroundStyle(Theme.ink)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text(session?.isFinished(at: context.date) == true ? "Time's up" : "of \(Int(total / 60)) min")
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.muted)
                }
                .padding(24)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(Int(ceil(left / 60))) minutes left of \(Int(total / 60))")
        }
    }

    @ViewBuilder
    private var buttons: some View {
        VStack(spacing: 12) {
            if let session = store.focusSession {
                didItButton
                if session.isFinished() {
                    Button("Done for now") { finish(didIt: false) }
                        .buttonStyle(OutlinePill())
                } else {
                    Button(session.isPaused ? "Resume" : "Pause") {
                        Haptics.tap()
                        if session.isPaused { store.resumeFocus() } else { store.pauseFocus() }
                    }
                    .buttonStyle(OutlinePill())
                }
            } else {
                Button(action: start) {
                    HStack(spacing: 8) {
                        Text("Start")
                        Image(systemName: "play.fill").font(.system(size: 15, weight: .heavy))
                    }
                }
                .buttonStyle(PrimaryPill())
                Text("Goj will sit with you.")
                    .font(Theme.font(13, .semibold))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            if showPaws {
                PawsBadge(amount: store.pawsPerHabit)
                    .offset(y: -34)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
    }

    private var didItButton: some View {
        Button { finish(didIt: true) } label: {
            HStack(spacing: 8) {
                Text("I did it!")
                Image("icon-paw").resizable().frame(width: 26, height: 26)
            }
        }
        .buttonStyle(PrimaryPill())
    }

    // MARK: Parked thoughts

    private var parkedThoughts: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image("icon-thoughts").resizable().frame(width: 36, height: 36).accessibilityHidden(true)
                Text("Parked thoughts").font(Theme.font(19, .heavy)).foregroundStyle(Theme.ink)
                Spacer()
                Text("for later").font(Theme.font(14, .bold)).foregroundStyle(Theme.muted)
            }
            if !store.parkedThoughts.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(Array(store.parkedThoughts.enumerated()), id: \.offset) { i, t in
                        TextChip(text: t) { store.removeThought(at: i) }
                    }
                }
            }
            TextField("Random thought? Park it here...", text: $thoughtDraft)
                .font(Theme.font(16, .bold))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color(hex: 0xF2DB8A), style: StrokeStyle(lineWidth: 2.5, dash: [8, 6]))
                )
                .focused($thoughtFocused)
                .submitLabel(.done)
                .onSubmit {
                    store.parkThought(thoughtDraft)
                    thoughtDraft = ""
                    Haptics.tap()
                    thoughtFocused = true   // keep the keyboard up for the next one
                }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color(hex: 0xFFF6DC)))
    }

    // MARK: Summary

    private func summaryCard(_ s: Summary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                Image(s.didIt ? "PoseCheer" : "PoseCalm")
                    .resizable().scaledToFit().frame(width: 80)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.didIt ? "You did it." : "Nice focus.")
                        .font(Theme.font(24, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text(s.minutes > 0
                         ? "\(s.minutes) min with Goj on \(s.task)."
                         : "Starting is the hard part. You started.")
                        .font(Theme.font(15, .semibold))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !store.parkedThoughts.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image("icon-thoughts").resizable().frame(width: 32, height: 32).accessibilityHidden(true)
                        Text("Your parked thoughts").font(Theme.font(18, .heavy)).foregroundStyle(Theme.ink)
                    }
                    FlowLayout(spacing: 8) {
                        ForEach(Array(store.parkedThoughts.enumerated()), id: \.offset) { i, t in
                            TextChip(text: t) { store.removeThought(at: i) }
                        }
                    }
                    HStack(spacing: 10) {
                        Button("Save to brain dump") {
                            Haptics.success()
                            store.moveThoughtsToBrainDump()
                        }
                        .buttonStyle(PrimaryPill())
                        Button("Clear") { store.clearThoughts() }
                            .buttonStyle(OutlinePill())
                            .frame(maxWidth: 110)
                    }
                }
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color(hex: 0xFFF6DC)))
            }

            Button("Start another") {
                Haptics.tap()
                withAnimation { summary = nil }
                task = ""
                habitID = nil
                pickDefaultTask()
            }
            .buttonStyle(OutlinePill())
        }
    }

    // MARK: Actions

    private func setUp() {
        if store.focusSession == nil && summary == nil { pickDefaultTask() }
        applyPreset()
        checkFinished()
    }

    private func applyPreset() {
        guard let preset = nav.focusPreset else { return }
        if store.focusSession == nil {
            minutes = preset
            summary = nil
        }
        nav.focusPreset = nil
    }

    private func pickDefaultTask() {
        guard task.isEmpty, let next = store.currentBatch.first(where: { !$0.isDoneToday }) ?? store.unfinishedToday.first else { return }
        task = next.title
        habitID = next.id
    }

    private func start() {
        Haptics.success()
        finishAnnounced = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            store.startFocus(task: currentTask, habitID: habitID, minutes: minutes)
        }
        say("Cool. Just this one thing.")
    }

    private func checkFinished() {
        guard let s = store.focusSession, s.isFinished(), !finishAnnounced else { return }
        finishAnnounced = true
        Haptics.success()
        Chime.shared.play()
        say("Time. How'd it go?")
    }

    private func finish(didIt: Bool) {
        guard let session = store.focusSession else { return }
        var ticked = false
        if didIt, let id = session.habitID, let habit = store.habits.first(where: { $0.id == id }), !habit.isDoneToday {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { _ = store.toggle(habit) }
            ticked = true
        }
        let logged = store.endFocus()
        if didIt { celebrate(withPaws: ticked) } else { Haptics.tap() }
        if rain.isPlaying { rain.stop() }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            summary = Summary(minutes: logged, didIt: didIt, task: session.task)
        }
    }

    private func celebrate(withPaws: Bool) {
        Haptics.success()
        Chime.shared.play()
        confetti += 1
        say(store.cheerLine())
        if withPaws {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { showPaws = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation(.easeIn(duration: 0.4)) { showPaws = false }
            }
        }
    }

    private func say(_ line: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { bubble = line }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            if bubble == line { withAnimation(.easeInOut) { bubble = nil } }
        }
    }

    private func back() {
        Haptics.tap()
        if store.focusSession != nil {
            if store.focusSession?.isFinished() == true { finish(didIt: false) } else { confirmStop = true }
        } else {
            summary = nil
            nav.leaveFocus()
        }
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let s = Int(ceil(seconds))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// MARK: - Pick what to work on

struct FocusTaskPicker: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Binding var task: String
    @Binding var habitID: UUID?
    @State private var typed = ""

    var body: some View {
        ToolSheet(title: "Working on", pose: "PoseThink", line: "Pick one. Just one.", tint: Color(hex: 0xB5ECFF)) {
            if !store.unfinishedToday.isEmpty {
                Eyebrow(text: "From today")
                ForEach(store.unfinishedToday) { habit in
                    Button {
                        Haptics.tap()
                        task = habit.title
                        habitID = habit.id
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            IconTile(icon: habit.icon, tile: habit.tile, size: 48)
                            Text(habit.title)
                                .font(Theme.font(16, .bold))
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            if habit.id == habitID {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(Theme.sky)
                            }
                        }
                        .padding(10)
                        .card(radius: 20)
                    }
                    .buttonStyle(.plain)
                }
            }
            Eyebrow(text: "Or type a task")
            HStack(spacing: 8) {
                TextField("Answer 3 emails", text: $typed)
                    .font(Theme.font(16, .semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.chipLine, lineWidth: 2.5))
                    .submitLabel(.done)
                    .onSubmit(useTyped)
            }
            Button("Use this", action: useTyped)
                .buttonStyle(PrimaryPill(enabled: !typed.trimmingCharacters(in: .whitespaces).isEmpty))
                .disabled(typed.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func useTyped() {
        let t = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        task = t
        habitID = nil
        dismiss()
    }
}
