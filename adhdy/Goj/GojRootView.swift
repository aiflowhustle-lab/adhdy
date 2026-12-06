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

    /// `tab-<name>-on` (blue gradient) when selected, `-off` (soft grey) otherwise.
    func icon(selected: Bool) -> String { "\(icon)-\(selected ? "on" : "off")" }
}

/// Goj's main app after onboarding: the five tabs over a full-width tab bar.
struct GojRootView: View {
    @EnvironmentObject private var store: HabitStore
    @StateObject private var nav = GojNav()

    /// Focus hides the tab bar while a session is running.
    private var hideTabBar: Bool { nav.tab == .focus && store.focusSession != nil }

    var body: some View {
        GeometryReader { geo in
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
            // Keeps scrolling content clear of the bar on the other tabs (Home lays itself out around it).
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !hideTabBar && nav.tab != .home {
                    Color.clear.frame(height: GojTabBar.height + 8)
                }
            }
            .overlay(alignment: .bottom) {
                if !hideTabBar {
                    GojTabBar(selection: Binding(get: { nav.tab }, set: { nav.go($0) }),
                              bottomInset: geo.safeAreaInsets.bottom)
                        .ignoresSafeArea(.container, edges: .bottom)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: hideTabBar)
        }
    }
}

/// White tab bar with a soft top shadow, edge to edge (runs under the home indicator).
/// Grey icons; the selected tab gets the blue icon on a pale tile. Goj's head is the raised Focus button.
struct GojTabBar: View {
    @Binding var selection: AppTab
    /// The home-indicator inset; the bar's white runs down under it.
    var bottomInset: CGFloat

    /// Height of the bar above the home indicator (about 96 with it).
    static let height: CGFloat = 64
    /// Distance from the bottom of the screen to the top of the bar's content area.
    static func bottomGap(safeBottom: CGFloat) -> CGFloat { safeBottom }

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                if tab == .focus { focusButton } else { tabButton(tab) }
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .padding(.bottom, bottomInset)
        .frame(maxWidth: .infinity)
        .background(
            Color.white
                .shadow(color: Theme.accentBottom.opacity(0.10), radius: 16, x: 0, y: -4)
        )
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selection == tab
        return Button {
            Haptics.tap()
            selection = tab
        } label: {
            VStack(spacing: 3) {
                Image(tab.icon(selected: selected))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                Text(tab.rawValue)
                    .font(Theme.font(13, selected ? .heavy : .bold, scales: false))
                    .foregroundStyle(selected ? Theme.link : Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.tabTile.opacity(selected ? 1 : 0))
            )
            .contentShape(Rectangle())
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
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
                    .frame(width: 56)
                    .offset(y: 13)
                    .frame(width: 62, height: 62)
                    .background(
                        Circle().fill(RadialGradient(colors: [Color(hex: 0x8FD6FF), Theme.sky],
                                                     center: .init(x: 0.35, y: 0.3), startRadius: 2, endRadius: 44))
                    )
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 4))
                    .shadow(color: Theme.sky.opacity(0.35), radius: 10, x: 0, y: 6)
                    .scaleEffect(selected ? 1.05 : 1)
                Text("Focus")
                    .font(Theme.font(13, selected ? .heavy : .bold, scales: false))
                    .foregroundStyle(selected ? Theme.link : Theme.muted)
            }
            .offset(y: -16)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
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
        ProgressTab(onSettings: { showSettings = true })
            .sheet(isPresented: $showSettings) { SettingsView() }
    }
}

#Preview {
    GojRootView().environmentObject(HabitStore())
}
