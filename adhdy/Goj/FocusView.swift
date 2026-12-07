import Combine
import SwiftUI

/// Focus with Goj: pick one thing, pick a time, Goj sits with you.
/// The tab bar hides while a session is running.
struct FocusView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav
    @ObservedObject private var rain = RainSound.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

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
                                TopRoundedShape(radius: 34)
                                    .fill(Color.white)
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
        .onChange(of: task) { _, new in
            if store.focusSession != nil, !new.isEmpty { store.changeFocusTask(new, habitID: habitID) }
        }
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
                            .font(.system(size: 19, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(Self.nightGlass))
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Back")

                    Spacer(minLength: 0)

                    Text("Focus with Goj")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 42)
                        .background(Capsule().fill(Self.nightGlass))
                        .accessibilityAddTraits(.isHeader)

                    Spacer(minLength: 0)

                    Button {
                        Haptics.tap()
                        rain.toggle()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: rain.isPlaying ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundStyle(rain.isPlaying ? Color(hex: 0x6EE7B7) : Color.white.opacity(0.7))
                                .frame(width: 22)
                            Text("Rain")
                                .font(Theme.font(16, .heavy))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 46)
                        .background(Capsule().fill(rain.isPlaying ? Color.white.opacity(0.32) : Self.nightGlass))
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Rain sound")
                    .accessibilityValue(rain.isPlaying ? "On" : "Off")
                    .accessibilityAddTraits(rain.isPlaying ? .isSelected : [])
                }
                .padding(.horizontal, 16)
                .padding(.top, topInset + 6)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
    }

    /// See-through white over the night scene.
    static let nightGlass = Color.white.opacity(0.2)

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
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 14))
        return layout {
            GlossyIcon(name: "glossy-note", size: 34).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow(text: "Working on")
                Text(currentTask)
                    .font(Theme.font(20, .heavy))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 6)
            Button("Change") {
                Haptics.tap()
                showPicker = true
            }
            .font(Theme.font(16, .heavy))
            .foregroundStyle(Theme.link)
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityLabel("Change task")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .padding(.vertical, 12)
        .rowFill(radius: 24)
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
        VStack(spacing: 22) {
            ring
                .frame(width: 210, height: 210)
                .frame(maxWidth: .infinity)
            buttons
        }
    }

    private var ring: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let session = store.focusSession
            let total = session?.total ?? TimeInterval(minutes * 60)
            let left = session?.remaining(at: context.date) ?? total
            let finished = session?.isFinished(at: context.date) == true
            ZStack {
                GradientTimerRing(fraction: CGFloat(left / max(total, 1)))
                VStack(spacing: 2) {
                    Text(Self.clock(left))
                        .font(Theme.font(52, .heavy))
                        .monospacedDigit()
                        .foregroundStyle(Theme.ink)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text(finished ? "Time's up" : (session?.isPaused == true ? "Paused" : "of \(Int(total / 60)) minutes"))
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(30)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(finished ? "Time's up" : "\(Int(ceil(left / 60))) minutes left of \(Int(total / 60))")
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Group {
            if let session = store.focusSession {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { secondaryButton(session).frame(width: 140); didItButton }
                    VStack(spacing: 12) { didItButton; secondaryButton(session) }
                }
            } else {
                VStack(spacing: 10) {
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

    @ViewBuilder
    private func secondaryButton(_ session: FocusSession) -> some View {
        if session.isFinished() {
            Button("Done") { finish(didIt: false) }
                .buttonStyle(OutlinePill())
        } else {
            Button(session.isPaused ? "Resume" : "Pause") {
                Haptics.tap()
                if session.isPaused { store.resumeFocus() } else { store.pauseFocus() }
            }
            .buttonStyle(OutlinePill())
        }
    }

    private var didItButton: some View {
        Button { finish(didIt: true) } label: {
            HStack(spacing: 10) {
                Text("I did it!")
                Image("icon-paw").renderingMode(.template).resizable().scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(PrimaryPill())
    }

    // MARK: Parked thoughts

    private var parkedThoughts: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                GlossyIcon(name: "glossy-spark", size: 28).accessibilityHidden(true)
                Text("Parked thoughts").font(Theme.font(19, .heavy)).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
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
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.7)))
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
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Self.cream))
    }

    static let cream = Color(hex: 0xFFF7E6)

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
                        GlossyIcon(name: "glossy-spark", size: 26).accessibilityHidden(true)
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
                .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Self.cream))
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

/// Time-left ring: soft track, blue gradient arc with round caps.
struct GradientTimerRing: View {
    var fraction: CGFloat
    var lineWidth: CGFloat = 20

    /// Dark at the head, lighter toward the tail. A full ring uses a plain gradient so there is no seam.
    private var arcStyle: AnyShapeStyle {
        if fraction >= 0.995 { return AnyShapeStyle(Theme.accent) }
        return AnyShapeStyle(AngularGradient(colors: [Theme.accentBottom, Theme.accentTop, Color(hex: 0x8FD6FF)],
                                             center: .center, startAngle: .degrees(0),
                                             endAngle: .degrees(360 * Double(max(fraction, 0.01)))))
    }

    var body: some View {
        ZStack {
            Circle().stroke(Theme.secondaryFill, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, fraction))
                .stroke(arcStyle, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.3), value: fraction)
        }
    }
}
