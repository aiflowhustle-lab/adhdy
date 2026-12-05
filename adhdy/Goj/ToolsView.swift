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
        let title: String
        let subtitle: String
        let icon: String
        let pose: String
        let tile: Color
        let action: Action
        enum Action { case sheet(Sheet), focus(Int) }
    }

    private let tools: [Tool] = [
        Tool(id: "overwhelmed", title: "Overwhelmed", subtitle: "Breathe with Goj", icon: "icon-wind",
             pose: "PoseDizzy", tile: Color(hex: 0xD3F3E6), action: .sheet(.breathe)),
        Tool(id: "thoughts", title: "Too many thoughts", subtitle: "Brain dump", icon: "icon-thoughts",
             pose: "PoseThink", tile: Color(hex: 0xE8DDF8), action: .sheet(.brainDump)),
        Tool(id: "bored", title: "Bored and restless", subtitle: "Fun menu", icon: "icon-bolt",
             pose: "PoseWow", tile: Color(hex: 0xFFF0C4), action: .sheet(.funMenu)),
        Tool(id: "huge", title: "Task feels huge", subtitle: "Split it up", icon: "icon-boxes",
             pose: "PoseCheer", tile: Color(hex: 0xFFE1DA), action: .sheet(.split)),
        Tool(id: "time", title: "Lost track of time", subtitle: "Focus for 10 min", icon: "icon-clock",
             pose: "PoseCalm", tile: Color(hex: 0xDDEEFC), action: .focus(10)),
        Tool(id: "switchoff", title: "Can't switch off", subtitle: "Wind down", icon: "icon-moon",
             pose: "PoseSleepy", tile: Color(hex: 0xE3E6FB), action: .sheet(.windDown)),
    ]

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header(width: geo.size.width, topInset: geo.safeAreaInsets.top)

                    stuckCard
                        .padding(.horizontal, 16)
                        .offset(y: -18)
                        .padding(.bottom, -18)

                    ScreenSectionTitle(title: "How does your brain feel?")
                        .padding(.horizontal, 20)
                        .padding(.top, 26)
                        .padding(.bottom, 14)

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(tools) { tool in
                            ToolCard(tool: tool) { open(tool) }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 30)
            }
            .ignoresSafeArea(edges: .top)
            .background(Theme.background.ignoresSafeArea())
        }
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
            : [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
    }

    private func header(width: CGFloat, topInset: CGFloat) -> some View {
        SceneImage(name: "SceneCloudGarden", aspect: 780 / 1170, width: width)
            .overlay(alignment: .topLeading) {
                Text("Brain tools")
                    .font(Theme.font(36, .heavy))
                    .foregroundStyle(Theme.ink)
                    .padding(.leading, 20)
                    .padding(.top, topInset + 4)
                    .accessibilityAddTraits(.isHeader)
            }
    }

    private var stuckCard: some View {
        Button {
            Haptics.tap()
            nav.openFocus(minutes: 2)
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: "Stuck?", color: .white.opacity(0.9))
                    Text("Start with Goj for 2 minutes")
                        .font(Theme.font(22, .heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Goj sits with you while you begin")
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "play.fill")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(Theme.sky)
                    .offset(x: 2)
                    .frame(width: 62, height: 62)
                    .background(Circle().fill(Color.white))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.sky, Color(hex: 0x5DB8F7)], startPoint: .leading, endPoint: .trailing))
                    .shadow(color: Theme.sky.opacity(0.35), radius: 12, x: 0, y: 8)
            )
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

struct ToolCard: View {
    var tool: ToolsView.Tool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 26, style: .continuous).fill(tool.tile)

                Image(tool.pose)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 92)
                    .offset(x: 6, y: 30)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(tool.title)
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(tool.subtitle)
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.muted)
                    Spacer(minLength: 8)
                    Image(tool.icon)
                        .resizable()
                        .frame(width: 34, height: 34)
                        .accessibilityHidden(true)
                }
                .padding(16)
            }
            .frame(minHeight: 160)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(tool.title). \(tool.subtitle)")
        .accessibilityAddTraits(.isButton)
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
