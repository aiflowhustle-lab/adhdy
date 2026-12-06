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

    struct Tool: Identifiable {
        let id: String
        let feeling: String
        let title: String
        let subtitle: String
        let icon: String
        let pose: String
        let action: Action
        enum Action { case sheet(Sheet), focus(Int) }
    }

    private let tools: [Tool] = [
        Tool(id: "overwhelmed", feeling: "Overwhelmed", title: "Breathe", subtitle: "1 minute with Goj",
             icon: "icon-wind", pose: "PoseDizzy", action: .sheet(.breathe)),
        Tool(id: "thoughts", feeling: "Too many thoughts", title: "Brain dump", subtitle: "Get it out",
             icon: "icon-thoughts", pose: "PoseThink", action: .sheet(.brainDump)),
        Tool(id: "bored", feeling: "Bored", title: "Fun menu", subtitle: "Goj picks one",
             icon: "icon-bolt", pose: "PoseWow", action: .sheet(.funMenu)),
        Tool(id: "huge", feeling: "Task feels huge", title: "Split it", subtitle: "Tiny steps",
             icon: "icon-boxes", pose: "PoseCheer", action: .sheet(.split)),
        Tool(id: "time", feeling: "Lost track of time", title: "Focus", subtitle: "10 minutes",
             icon: "icon-clock", pose: "PoseCalm", action: .focus(10)),
        Tool(id: "switchoff", feeling: "Can't switch off", title: "Wind down", subtitle: "Slow it down",
             icon: "icon-moon", pose: "PoseSleepy", action: .sheet(.windDown)),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: "Brain tools", subtitle: "Help for right now", pose: "PoseWave")
                    .padding(.top, 8)

                stuckCard
                    .padding(.horizontal, 16)

                SectionHeading(title: "How does your brain feel?")

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(tools) { tool in
                        ToolCard(tool: tool) { open(tool) }
                    }
                }
                .padding(.horizontal, 16)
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
    }

    private var columns: [GridItem] {
        typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
    }

    /// The blue banner: Goj's head peeks in from the left edge.
    private var stuckCard: some View {
        Button {
            Haptics.tap()
            nav.openFocus(minutes: 2)
        } label: {
            HStack(spacing: 12) {
                if !typeSize.isAccessibilitySize {
                    Image("GojHead")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 104)
                        .offset(x: -14, y: 12)
                        .frame(width: 78, height: 104, alignment: .leading)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Stuck?")
                        .font(Theme.font(26, .heavy))
                        .foregroundStyle(.white)
                    Text("Start with Goj for 2 minutes")
                        .font(Theme.font(16, .bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 22)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.trailing, 22)
                    .accessibilityHidden(true)
            }
            .padding(.leading, typeSize.isAccessibilitySize ? 22 : 0)
            .frame(minHeight: 104)
            .background(
                LinearGradient(colors: [Theme.sky, Theme.skyLight], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: Theme.sky.opacity(0.28), radius: 16, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Stuck? Start with Goj for 2 minutes")
    }

    private func open(_ tool: Tool) {
        Haptics.tap()
        switch tool.action {
        case .sheet(let s): sheet = s
        case .focus(let m): nav.openFocus(minutes: m)
        }
    }
}

// MARK: - Card

/// A white dashboard card: icon and feeling on top, the tool in big type, Goj tucked in the corner.
struct ToolCard: View {
    var tool: ToolsView.Tool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                CardLabel(icon: tool.icon, title: tool.feeling)
                Text(tool.title)
                    .font(Theme.font(27, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(tool.subtitle)
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.doneText)
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 222, alignment: .topLeading)
            .overlay(alignment: .bottomTrailing) {
                CornerGoj(pose: tool.pose, size: 76)
                    .padding(12)
            }
            .card(radius: 30)
            .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(tool.feeling). \(tool.title), \(tool.subtitle)")
        .accessibilityAddTraits(.isButton)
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
