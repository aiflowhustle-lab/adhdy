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

/// Full-width tab bar in the pale sky of the house, edge to edge, so it reads as part of the scene.
/// Big full-colour icons with labels under them; a soft white tile sits behind the selected tab.
/// Goj's head is the Focus button in the middle, lifted a little above the bar.
struct GojTabBar: View {
    @Binding var selection: AppTab
    /// The home-indicator inset; the bar's colour runs down under it.
    var bottomInset: CGFloat

    /// Height of the bar above the home indicator.
    static let height: CGFloat = 78
    /// Distance from the bottom of the screen to the top of the bar's content area.
    static func bottomGap(safeBottom: CGFloat) -> CGFloat { safeBottom }

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                if tab == .focus { focusButton } else { tabButton(tab) }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: Self.height)
        .padding(.bottom, bottomInset)
        .frame(maxWidth: .infinity)
        .background(
            Theme.skyTop
                .overlay(alignment: .top) { Rectangle().fill(Theme.skySoft).frame(height: 1.5) }
        )
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selection == tab
        return Button {
            Haptics.tap()
            selection = tab
        } label: {
            VStack(spacing: 4) {
                Image(tab.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34)
                    .scaleEffect(selected ? 1.06 : 1)
                Text(tab.rawValue)
                    .font(Theme.font(13, .heavy))
                    .foregroundStyle(selected ? Theme.link : Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(selected ? 0.75 : 0))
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
            VStack(spacing: 3) {
                Image("GojHead")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 52)
                    .offset(y: 13)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Theme.sky))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 4))
                    .scaleEffect(selected ? 1.06 : 1)
                Text("Focus")
                    .font(Theme.font(13, .heavy))
                    .foregroundStyle(selected ? Theme.link : Theme.muted)
            }
            .offset(y: -12)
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
