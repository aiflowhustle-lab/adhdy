import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home", wheel = "Quests", me = "Me"
    /// Focus is no longer in the bar (the Chore Wheel took its place, owner 2026-12-07).
    /// Its code stays; nothing opens it for now.
    case focus = "Focus"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "tab-home"
        case .wheel, .focus: return ""
        case .me: return "tab-me"
        }
    }

    /// `tab-<name>-on` (blue gradient) when selected, `-off` (soft grey) otherwise.
    func icon(selected: Bool) -> String { "\(icon)-\(selected ? "on" : "off")" }
}

/// Goj's main app after onboarding: the three tabs over a full-width tab bar.
struct GojRootView: View {
    @EnvironmentObject private var store: HabitStore
    @StateObject private var nav = GojNav()

    /// Focus hides the tab bar while a session is running. Quests hides it the whole time
    /// (owner, 2026-12-08); its back arrow at the top left returns to Home.
    private var hideTabBar: Bool { (nav.tab == .focus && store.focusSession != nil) || nav.tab == .wheel }

    static let barTabs: [AppTab] = [.home, .wheel, .me]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch nav.tab {
                case .home: HomeView()
                case .wheel: ChoresView()
                case .focus: FocusView()
                case .me: MeView()
                }
            }
            .environmentObject(nav)
            // Keeps scrolling content clear of the bar.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !hideTabBar {
                    Color.clear.frame(height: GojTabBar.height + 8)
                }
            }

            if !hideTabBar {
                // The bar sits on the safe area; its white runs on down under the home indicator,
                // so it reaches the bottom edge on every iPhone.
                GojTabBar(selection: Binding(get: { nav.tab }, set: { nav.go($0) }))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .animation(.easeInOut(duration: 0.25), value: hideTabBar)
    }
}

/// White tab bar with a soft top shadow, edge to edge (runs under the home indicator).
/// Grey icons; the selected tab gets the blue icon on a pale tile. The raised middle button opens the Chore Wheel.
struct GojTabBar: View {
    @Binding var selection: AppTab

    /// Height of the bar above the home indicator (about 96 with it).
    static let height: CGFloat = 64

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(GojRootView.barTabs) { tab in
                tabButton(tab)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                if onPeri {
                    // Home's bar is the page's own periwinkle, a touch lighter, so the screen is one
                    // colour world (owner vs Finch, 2026-12-09). Me keeps the white bar.
                    Theme.peri.overlay(Color.white.opacity(0.12))
                        .shadow(color: Color(hex: 0x2F45A8, opacity: 0.18), radius: 14, x: 0, y: -4)
                } else {
                    Color.white
                        .shadow(color: Theme.accentBottom.opacity(0.10), radius: 16, x: 0, y: -4)
                }
            }
            .ignoresSafeArea(.container, edges: .bottom)
        )
        .animation(.easeInOut(duration: 0.2), value: onPeri)
    }

    private var onPeri: Bool { selection == .home }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selection == tab
        return Button {
            Haptics.tap()
            selection = tab
        } label: {
            VStack(spacing: 3) {
                // Quests has one picture (the owner's sparkle), greyed when it isn't selected.
                Image(tab == .wheel ? "tab-chores" : tab.icon(selected: selected))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .saturation(tab == .wheel && !selected ? 0.15 : 1)
                    .opacity(tab == .wheel && !selected ? 0.8 : 1)
                    .brightness(onPeri && !selected ? 0.35 : 0)      // pale on the periwinkle bar
                Text(tab.rawValue)
                    .font(Theme.font(13, selected ? .heavy : .bold, scales: false))
                    .foregroundStyle(onPeri ? Color.white.opacity(selected ? 1 : 0.85)
                                     : (selected ? Theme.action : Theme.muted))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill((onPeri ? Color.white.opacity(0.24) : Theme.periWash).opacity(selected ? 1 : 0))
            )
            .contentShape(Rectangle())
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab == .wheel ? "Chore wheel" : tab.rawValue)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// Me: your profile, this week, Goj's closet and mood.
struct MeView: View {
    var body: some View { ProgressTab() }
}

#Preview {
    GojRootView().environmentObject(HabitStore())
}
