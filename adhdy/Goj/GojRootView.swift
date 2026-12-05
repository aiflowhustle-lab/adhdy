import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case today = "Today", tools = "Tools", focus = "Focus", quests = "Quests", progress = "Progress"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .today: return "icon-home"
        case .tools: return "icon-boxes"
        case .focus: return "GojHead"
        case .quests: return "icon-map"
        case .progress: return "icon-trophy"
        }
    }
}

/// Goj's main app after onboarding: the five tabs.
struct GojRootView: View {
    @EnvironmentObject private var store: HabitStore
    @StateObject private var nav = GojNav()

    /// Focus hides the tab bar while a session is running.
    private var hideTabBar: Bool { nav.tab == .focus && store.focusSession != nil }

    var body: some View {
        Group {
            switch nav.tab {
            case .today: TodayView()
            case .tools: ToolsView()
            case .focus: FocusView()
            case .quests: QuestsView()
            default: ComingSoonView(tab: nav.tab)
            }
        }
        .environmentObject(nav)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !hideTabBar {
                GojTabBar(selection: Binding(get: { nav.tab }, set: { nav.go($0) }))
                    .transition(.move(edge: .bottom))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: hideTabBar)
    }
}

/// Tab bar with drawn icons. Goj's head is the big Focus button in the middle.
struct GojTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                if tab == .focus {
                    focusButton
                } else {
                    Button {
                        Haptics.tap()
                        selection = tab
                    } label: {
                        VStack(spacing: 2) {
                            Image(tab.icon)
                                .resizable()
                                .frame(width: 28, height: 28)
                                .frame(width: 46, height: 34)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(selection == tab ? Theme.skyWash : Color.clear)
                                )
                            Text(tab.rawValue)
                                .font(Theme.font(11, .bold))
                                .foregroundStyle(selection == tab ? Theme.link : Theme.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 6)
        .background(
            Color.white
                .overlay(alignment: .top) { Rectangle().fill(Color(hex: 0xDDEFF8)).frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var focusButton: some View {
        Button {
            Haptics.tap()
            selection = .focus
        } label: {
            VStack(spacing: 2) {
                Image("GojHead")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50)
                    .offset(y: 6)
                    .frame(width: 64, height: 64)
                    .background(Circle().fill(Theme.sky))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 4))
                    .shadow(color: Theme.sky.opacity(0.45), radius: 8, x: 0, y: 5)
                Text("Focus")
                    .font(Theme.font(11, .bold))
                    .foregroundStyle(selection == .focus ? Theme.link : Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .offset(y: -24)
            .padding(.bottom, -24)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Focus with Goj")
    }
}

/// Placeholder for the screens that come next (see CLAUDE_CODE_PROMPT.md).
struct ComingSoonView: View {
    var tab: AppTab

    var body: some View {
        VStack(spacing: 14) {
            Image("GojThink").resizable().scaledToFit().frame(height: 160)
            Text(tab.rawValue)
                .font(Theme.font(26, .heavy))
                .foregroundStyle(Theme.ink)
            Text("Goj is still building this one.")
                .font(Theme.font(15, .medium))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(colors: [Theme.skyTop, Theme.skyMid, .white], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }
}

#Preview {
    GojRootView().environmentObject(HabitStore())
}
