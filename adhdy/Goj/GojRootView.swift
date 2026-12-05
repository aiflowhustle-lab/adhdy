import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home", tools = "Tools", focus = "Focus", quests = "Quests", me = "Me"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "tab-home"
        case .tools: return "tab-tools"
        case .focus: return "GojHead"
        case .quests: return "tab-quests"
        case .me: return "tab-me"
        }
    }
}

/// Goj's main app after onboarding: the five tabs under a floating tab bar.
struct GojRootView: View {
    @EnvironmentObject private var store: HabitStore
    @StateObject private var nav = GojNav()

    /// Focus hides the tab bar while a session is running.
    private var hideTabBar: Bool { nav.tab == .focus && store.focusSession != nil }

    var body: some View {
        GeometryReader { geo in
            let gap = GojTabBar.bottomGap(safeBottom: geo.safeAreaInsets.bottom)
            Group {
                switch nav.tab {
                case .home: HomeView()
                case .tools: ToolsView()
                case .focus: FocusView()
                case .quests: QuestsView()
                case .me: MeView()
                }
            }
            .environmentObject(nav)
            // Keeps scrolling content clear of the floating bar on the other tabs.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !hideTabBar && nav.tab != .home {
                    Color.clear.frame(height: max(0, GojTabBar.height + gap - geo.safeAreaInsets.bottom) + 8)
                }
            }
            .overlay(alignment: .bottom) {
                if !hideTabBar {
                    GojTabBar(selection: Binding(get: { nav.tab }, set: { nav.go($0) }))
                        .padding(.horizontal, 12)
                        .padding(.bottom, gap)
                        .ignoresSafeArea(.container, edges: .bottom)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: hideTabBar)
        }
    }
}

/// Floating white tab bar (option A). Goj's head is the raised Focus button in the middle.
struct GojTabBar: View {
    @Binding var selection: AppTab

    static let height: CGFloat = 84
    /// Distance from the bottom of the screen to the bar (sits inside the home-indicator area like the mockups).
    static func bottomGap(safeBottom: CGFloat) -> CGFloat { max(safeBottom - 12, 10) }

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                if tab == .focus { focusButton } else { tabButton(tab) }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: Self.height)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white)
                .shadow(color: Theme.sky.opacity(0.18), radius: 16, x: 0, y: 6)
        )
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selection == tab
        return Button {
            Haptics.tap()
            selection = tab
        } label: {
            VStack(spacing: 3) {
                Image(tab.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                    .saturation(selected ? 1 : 0.25)
                    .opacity(selected ? 1 : 0.75)
                Text(tab.rawValue)
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(selected ? Theme.link : Theme.doneText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(width: 64, height: 64)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(selected ? Theme.skyWash : Color.clear)
            )
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.rawValue)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var focusButton: some View {
        let selected = selection == .focus
        return Button {
            Haptics.tap()
            selection = .focus
        } label: {
            VStack(spacing: 2) {
                Image("GojHead")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54)
                    .offset(y: 14)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(Theme.sky))
                    .clipShape(Circle())
                    .padding(4)
                    .background(Circle().fill(Color.white))
                    .shadow(color: Theme.sky.opacity(0.35), radius: 10, x: 0, y: 4)
                Text("Focus")
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(selected ? Theme.link : Theme.doneText)
            }
            .offset(y: -14)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Focus with Goj")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// Me: your progress (wins, streak, mood) plus settings.
struct MeView: View {
    @State private var showSettings = false

    var body: some View {
        ProgressTab()
            .overlay(alignment: .topTrailing) {
                Button {
                    Haptics.tap()
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .outlinedRound()
                }
                .buttonStyle(.plain)
                .padding(.trailing, 16)
                .padding(.top, 4)
                .accessibilityLabel("Settings")
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
    }
}

#Preview {
    GojRootView().environmentObject(HabitStore())
}
