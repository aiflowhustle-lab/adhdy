import SwiftUI

/// Brain tools: quick help for how your brain feels right now.
struct ToolsView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav
    @Environment(\.dynamicTypeSize) private var typeSize

    enum Sheet: String, Identifiable {
        case breathe, brainDump, funMenu, split, windDown
        var id: String { rawValue }
    }
    @State private var sheet: Sheet? = nil

    @State private var showMood = false
    @State private var funPick: String? = nil
    /// Wind-down time, minutes after midnight. Local setting for now (default 9:30 pm).
    @AppStorage("goj.windDownMinutes") private var windDownMinutes = 21 * 60 + 30

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Brain tools")
                        .font(Theme.font(Theme.titleSize, .heavy))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("How's your brain right now?")
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.trailing, typeSize.isAccessibilitySize ? 0 : 110)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                stuckCard
                    .padding(.horizontal, 20)
                    .padding(.top, typeSize.isAccessibilitySize ? 20 : 34)

                Text("Pick a tool")
                    .font(Theme.font(20, .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 20)
                    .padding(.top, 28)
                    .padding(.bottom, 12)

                LazyVGrid(columns: columns, spacing: 14) {
                    moodCell
                    breatheCell
                    brainDumpCell
                    focusCell
                    funCell
                    windDownCell
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 30)
        }
        .background(GojPageBackground())
        .sheet(item: $sheet) { s in
            switch s {
            case .breathe: BreatheView()
            case .brainDump: BrainDumpView().environmentObject(store)
            case .funMenu: FunMenuView().environmentObject(store)
            case .split: AddHabitView(startSplit: true).environmentObject(store)
            case .windDown: WindDownView().environmentObject(store)
            }
        }
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
    }

    private var columns: [GridItem] {
        typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
    }

    /// The blue "Stuck?" card. GojPoint stands behind it so the card's top edge hides his feet.
    private var stuckCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("STUCK?")
                .font(Theme.font(12, .heavy))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.85))
            Text("Start with Goj for 2 minutes")
                .font(Theme.font(23, .heavy))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 240, alignment: .leading)
                .padding(.bottom, 10)
            Button {
                Haptics.tap()
                nav.openFocus(minutes: 2)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill").font(.system(size: 13, weight: .heavy))
                    Text("Start").font(Theme.font(16, .heavy))
                }
                .foregroundStyle(Theme.link)
                .padding(.leading, 15)
                .padding(.trailing, 19)
                .frame(height: 44)
                .background(Capsule().fill(Color.white))
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Start 2 minutes of focus with Goj")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(colors: [Theme.sky, Theme.accentBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color(hex: 0x9FDCFF), Color(hex: 0x9FDCFF, opacity: 0)],
                               center: UnitPoint(x: 0.85, y: 0), startRadius: 0, endRadius: 190)
                Circle().fill(Color.white.opacity(0.08))
                    .frame(width: 200, height: 200)
                    .offset(x: 130, y: 50)
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: Theme.accentBottom.opacity(0.35), radius: 15, x: 0, y: 14)
        )
        .background(alignment: .topTrailing) {
            if !typeSize.isAccessibilitySize {
                Image("GojPoint")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 118)
                    .offset(x: -6, y: -92)
                    .accessibilityHidden(true)
            }
        }
    }

    // MARK: Bento cells

    private func cell<Content: View>(icon: String, title: String, plus: (() -> Void)? = nil,
                                     tap: @escaping () -> Void,
                                     @ViewBuilder content: () -> Content) -> some View {
        Button(action: tap) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    GlossyIcon(name: icon, size: 22)
                    Text(title)
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
                .frame(height: 34)
                .padding(.trailing, plus == nil ? 0 : 30)
                content()
                Spacer(minLength: 0)
            }
            .padding(.leading, 18)
            .padding([.top, .trailing, .bottom], 16)
            .frame(maxWidth: .infinity, minHeight: 176, alignment: .topLeading)
            .card(radius: 30)
            .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(PressScale())
        .overlay(alignment: .topTrailing) {
            if let plus {
                MiniPlusButton(label: "Add to \(title.lowercased())", action: plus)
                    .padding(.top, 8)
                    .padding(.trailing, 8)
            }
        }
    }

    private func big(_ value: String, unit: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(value)
                .font(Theme.font(Theme.valueSize, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let unit {
                Text(unit).font(Theme.font(15, .bold)).foregroundStyle(Theme.muted)
            }
        }
        .padding(.top, 12)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(13, .bold))
            .foregroundStyle(Theme.muted)
            .padding(.top, 2)
    }

    private var moodEntryToday: MoodEntry? {
        store.moods.last { Calendar.current.isDateInToday($0.date) }
    }

    private var moodCell: some View {
        let entry = moodEntryToday
        return cell(icon: "glossy-heart", title: "Mood", plus: { Haptics.tap(); showMood = true },
                    tap: { Haptics.tap(); showMood = true }) {
            big(entry?.mood.rawValue ?? "Not yet")
            caption(entry.map { $0.date.formatted(date: .omitted, time: .shortened) } ?? "--:--")
        }
        .overlay(alignment: .bottomTrailing) {
            Group {
                if let entry {
                    Image(entry.mood.pose).resizable().scaledToFit().frame(width: 78)
                        .offset(y: 14)
                } else {
                    Image("GojEmpty").resizable().scaledToFit().frame(width: 86).opacity(0.75)
                        .offset(x: -2, y: 4)
                }
            }
            .clipShape(UnevenRoundedRectangle(bottomTrailingRadius: 30, style: .continuous))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .accessibilityLabel(entry.map { "Mood today: \($0.mood.rawValue)" } ?? "Mood: not checked in yet")
    }

    private var breatheCell: some View {
        cell(icon: "glossy-wind", title: "Breathe", tap: { Haptics.tap(); sheet = .breathe }) {
            big("1 min")
            caption("With Goj")
        }
        .overlay(alignment: .bottomTrailing) {
            ZStack {
                Circle().fill(Color(hex: 0xE6FAF2)).frame(width: 68, height: 68)
                Circle().fill(Color(hex: 0xC9F3E2)).frame(width: 48, height: 48)
                Circle().fill(Color(hex: 0x7EDFB9)).frame(width: 26, height: 26)
            }
            .padding(14)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .accessibilityLabel("Breathe for 1 minute with Goj")
    }

    private var brainDumpCell: some View {
        let open = store.brainDump.filter { !$0.isDoneToday }
        let chipColors: [(Color, Color)] = [(Color(hex: 0xF1ECFF), Color(hex: 0x5B45B8)), (Color(hex: 0xEAF6FF), Theme.link)]
        return cell(icon: "glossy-note", title: "Brain dump", plus: { Haptics.tap(); sheet = .brainDump },
                    tap: { Haptics.tap(); sheet = .brainDump }) {
            big("\(open.count)", unit: open.count == 1 ? "thought" : "thoughts")
            if open.isEmpty {
                caption("Clear head")
            }
            ForEach(Array(open.prefix(2).enumerated()), id: \.offset) { i, item in
                Text(item.text)
                    .font(Theme.font(12, .heavy))
                    .foregroundStyle(chipColors[i].1)
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(chipColors[i].0))
                    .padding(.top, 6)
            }
        }
        .accessibilityLabel("Brain dump, \(open.count) \(open.count == 1 ? "thought" : "thoughts")")
    }

    private var focusCell: some View {
        let minutes = store.focusMinutes(on: Date())
        let goal = 40.0
        return cell(icon: "glossy-timer", title: "Focus", tap: { Haptics.tap(); nav.go(.focus) }) {
            big("\(minutes)", unit: "min")
            caption("Today")
        }
        .overlay(alignment: .bottomTrailing) {
            ZStack {
                Circle().stroke(Color(hex: 0xEAF2FA), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: max(0.02, min(1, Double(minutes) / goal)))
                    .stroke(LinearGradient(colors: [Color(hex: 0x7FD0FF), Theme.accentBottom], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 56, height: 56)
            .padding(21)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .accessibilityLabel("Focus, \(minutes) minutes today")
    }

    private var funCell: some View {
        cell(icon: "glossy-spark", title: "Fun menu", tap: { Haptics.tap(); sheet = .funMenu }) {
            Text(funPick ?? "Bored?")
                .font(Theme.font(funPick == nil ? Theme.valueSize : 19, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .padding(.top, 12)
                .padding(.bottom, 60)
        }
        .overlay(alignment: .bottom) {
            Button {
                Haptics.success()
                let options = store.funMenu.map(\.text).filter { $0 != funPick }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    funPick = options.randomElement() ?? store.funMenu.first?.text
                }
            } label: {
                Text("Pick for me")
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(.white)
                    .shadow(color: Color(hex: 0xA05A00, opacity: 0.3), radius: 1, x: 0, y: 1)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD866), Color(hex: 0xFFB21E)],
                                                              startPoint: .top, endPoint: .bottom)))
            }
            .buttonStyle(PressScale())
            .disabled(store.funMenu.isEmpty)
            .padding(.leading, 18)
            .padding([.trailing, .bottom], 16)
        }
        .accessibilityLabel(funPick.map { "Fun menu. Goj picked: \($0)" } ?? "Fun menu")
    }

    private var windDownCell: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var at = cal.date(byAdding: .minute, value: windDownMinutes, to: today) ?? Date()
        if at < Date().addingTimeInterval(-3600) { at = cal.date(byAdding: .day, value: 1, to: at) ?? at }
        let time = at.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
        let ampm = cal.component(.hour, from: at) < 12 ? "am" : "pm"
        let mins = Int(at.timeIntervalSinceNow / 60)
        let note: String = mins <= 0 ? "Now's good" : (mins < 60 ? "In \(mins) min" : "In \(Int((Double(mins) / 60).rounded())) hours")
        return cell(icon: "glossy-moon", title: "Wind-down", tap: { Haptics.tap(); sheet = .windDown }) {
            big(time, unit: ampm)
            caption(note)
        }
        .overlay(alignment: .bottomTrailing) {
            GlossyIcon(name: "glossy-moon", size: 30)
                .frame(width: 54, height: 54)
                .background(Circle().fill(Color(hex: 0xEEF0FF)))
                .padding(16)
                .allowsHitTesting(false)
        }
        .accessibilityLabel("Wind-down at \(time) \(ampm). \(note)")
    }
}

/// Cards squish a little when pressed.
struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Breathe with Goj (1 minute)

struct BreatheView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt: Date? = nil
    @State private var finished = false

    private let total: TimeInterval = 60
    private let inhale: TimeInterval = 4
    private let exhale: TimeInterval = 6

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                CloseButton { dismiss() }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Text(finished ? "Nice. A bit calmer?" : "Breathe with Goj")
                .font(Theme.font(26, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)

            TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil || finished)) { context in
                let phase = phaseInfo(at: context.date)
                ZStack {
                    Circle()
                        .fill(Color(hex: 0xD3F3E6))
                        .frame(width: 260, height: 260)
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0x9BE3C9), Theme.skyLight], startPoint: .top, endPoint: .bottom))
                        .frame(width: 260, height: 260)
                        .scaleEffect(0.45 + 0.55 * phase.scale)
                    Image("PoseCalm")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 110)
                        .accessibilityHidden(true)
                }
                .overlay(alignment: .bottom) {
                    Text(phase.label)
                        .font(Theme.font(20, .heavy))
                        .foregroundStyle(Theme.ink)
                        .offset(y: 44)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(phase.label)
            }
            .frame(height: 320)

            if let startedAt, !finished {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, total - context.date.timeIntervalSince(startedAt))
                    Text("\(Int(ceil(left))) seconds")
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(Theme.muted)
                        .onChange(of: left <= 0) { _, done in
                            if done { finish() }
                        }
                }
            } else {
                Text(finished ? "You can come back any time." : "One minute. In through the nose, slow out.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
            }

            Spacer()

            Button(startedAt == nil || finished ? (finished ? "Again" : "Start") : "Stop") {
                Haptics.tap()
                if startedAt == nil || finished {
                    finished = false
                    startedAt = Date()
                } else {
                    startedAt = nil
                }
            }
            .buttonStyle(PrimaryPill())
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .background(LinearGradient(colors: [Theme.skyTop, .white], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }

    private func phaseInfo(at date: Date) -> (label: String, scale: CGFloat) {
        guard let startedAt, !finished else { return (finished ? "Done" : "Ready", 0.3) }
        let t = date.timeIntervalSince(startedAt).truncatingRemainder(dividingBy: inhale + exhale)
        if t < inhale {
            let p = t / inhale
            return ("Breathe in", CGFloat(ease(p)))
        } else {
            let p = (t - inhale) / exhale
            return ("Breathe out", CGFloat(1 - ease(p)))
        }
    }

    private func ease(_ x: Double) -> Double { 0.5 - cos(x * .pi) / 2 }

    private func finish() {
        guard !finished else { return }
        finished = true
        Haptics.success()
        Chime.shared.play()
    }
}

// MARK: - Brain dump

struct BrainDumpView: View {
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        ToolSheet(title: "Brain dump", pose: "PoseThink", line: "Get it out of your head. I'll hold it.",
                  tint: Color(hex: 0xE8DDF8)) {
            EditableList(items: $store.brainDump, placeholder: "What's buzzing around?", tickable: true) { item in
                store.toggleDone(item, in: \.brainDump)
            }
            if store.brainDump.isEmpty {
                Text("Nothing here yet. Type anything, big or small.")
                    .font(Theme.font(14, .semibold))
                    .foregroundStyle(Theme.muted)
            }
        }
    }
}

// MARK: - Fun menu

struct FunMenuView: View {
    @EnvironmentObject private var store: HabitStore
    @State private var picked: ListItem? = nil

    var body: some View {
        ToolSheet(title: "Fun menu", pose: "PoseWow", line: picked.map { "Try this: \($0.text)." } ?? "Bored? Let's pick something fun.",
                  tint: Color(hex: 0xFFF0C4)) {
            Button {
                Haptics.success()
                let options = store.funMenu.filter { $0.id != picked?.id }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    picked = options.randomElement() ?? store.funMenu.first
                }
            } label: {
                HStack(spacing: 8) {
                    Image("icon-bolt").resizable().frame(width: 24, height: 24)
                    Text("Pick one for me")
                }
            }
            .buttonStyle(PrimaryPill(enabled: !store.funMenu.isEmpty))
            .disabled(store.funMenu.isEmpty)

            if let picked {
                HStack(spacing: 12) {
                    Image("icon-star").resizable().frame(width: 30, height: 30)
                    Text(picked.text)
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: 0xFFF6DC)))
                .transition(.scale.combined(with: .opacity))
            }

            Eyebrow(text: "Your menu")
            EditableList(items: $store.funMenu, placeholder: "Add something fun", tickable: false)
        }
    }
}

// MARK: - Wind down

struct WindDownView: View {
    @EnvironmentObject private var store: HabitStore

    private var doneCount: Int { store.windDown.filter(\.isDoneToday).count }

    var body: some View {
        ToolSheet(title: "Wind down", pose: "PoseSleepy",
                  line: doneCount > 0 && doneCount == store.windDown.count ? "All set. Sleepy time." : "Slow it down. One step at a time.",
                  tint: Color(hex: 0xE3E6FB)) {
            if !store.windDown.isEmpty {
                HStack {
                    Text("\(doneCount) of \(store.windDown.count) tonight")
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                }
                GojProgressBar(fraction: CGFloat(doneCount) / CGFloat(max(1, store.windDown.count)))
            }
            EditableList(items: $store.windDown, placeholder: "Add a step", tickable: true) { item in
                store.toggleDone(item, in: \.windDown)
            }
        }
    }
}
