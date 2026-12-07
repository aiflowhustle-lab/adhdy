import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home", wheel = "Chores", me = "Me"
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

    /// Focus hides the tab bar while a session is running.
    private var hideTabBar: Bool { nav.tab == .focus && store.focusSession != nil }

    static let barTabs: [AppTab] = [.home, .wheel, .me]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch nav.tab {
                case .home: HomeView()
                case .wheel: ChoreWheelView()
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
                if tab == .wheel { wheelButton } else { tabButton(tab) }
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(
            Color.white
                .shadow(color: Theme.accentBottom.opacity(0.10), radius: 16, x: 0, y: -4)
                .ignoresSafeArea(.container, edges: .bottom)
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
                    .foregroundStyle(selected ? Theme.action : Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.periWash.opacity(selected ? 1 : 0))
            )
            .contentShape(Rectangle())
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.rawValue)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var wheelButton: some View {
        let selected = selection == .wheel
        return Button {
            Haptics.tap()
            selection = .wheel
        } label: {
            VStack(spacing: 2) {
                WheelGlyph()
                    .stroke(.white, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .frame(width: 30, height: 30)
                    .frame(width: 62, height: 62)
                    .background(
                        Circle().fill(RadialGradient(colors: [Color(hex: 0x9DB4FF), Theme.action],
                                                     center: .init(x: 0.35, y: 0.3), startRadius: 2, endRadius: 44))
                    )
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 4))
                    .shadow(color: Theme.action.opacity(0.35), radius: 10, x: 0, y: 6)
                    .scaleEffect(selected ? 1.05 : 1)
                Text("Chores")
                    .font(Theme.font(13, selected ? .heavy : .bold, scales: false))
                    .foregroundStyle(selected ? Theme.action : Theme.muted)
            }
            .offset(y: -16)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Chore wheel")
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
