import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home", wheel = "Quests", me = "Me"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "tab-home"
        case .wheel: return ""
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

    /// Quests hides the tab bar the whole time (owner, 2026-12-08); its X at the top left returns to Home.
    private var hideTabBar: Bool { nav.tab == .wheel }

    static let barTabs: [AppTab] = [.home, .wheel, .me]

    private static let fade = 0.13          // short, or two pages of words show at once
    /// Home keeps its place under the screen that fades in, then goes.
    private static let stays = AnyTransition.modifier(active: Held(gone: 1), identity: Held(gone: 0))
        .animation(.linear(duration: fade))
    private struct Held: ViewModifier, Animatable {
        var gone: Double
        var animatableData: Double { get { gone } set { gone = newValue } }
        func body(content: Content) -> some View { content.opacity(1 - gone * 0.001) }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // The other tabs fade in over Home and out again, so Home is never see-through and no
            // white shows between two screens.
            ZStack {
                switch nav.tab {
                case .home: HomeView().transition(.asymmetric(insertion: .identity, removal: Self.stays))
                case .wheel: ChoresView().zIndex(1).transition(.opacity.animation(.easeOut(duration: Self.fade)))
                case .me: MeView().zIndex(2).transition(.opacity.animation(.easeOut(duration: Self.fade)))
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
        #if DEBUG
        .onAppear {     // -debug.play tabs: Me, Home, Quests, Home, to film the change of screens
            if FilmCue.name == "me" { DispatchQueue.main.asyncAfter(deadline: .now() + 9) { nav.go(.me) } }
            guard FilmCue.name == "tabs" else { return }
            FilmCue.wait {
                for (i, tab) in [AppTab.me, .home, .wheel, .home].enumerated() {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 + 1.2 * Double(i)) { nav.go(tab) }
                }
            }
        }
        #endif
    }
}

/// White tab bar with a soft top shadow, edge to edge (runs under the home indicator).
/// Grey icons; the selected tab gets the blue icon on a pale tile. The raised middle button opens the Chore Wheel.
struct GojTabBar: View {
    @Binding var selection: AppTab
    @Namespace private var bar
    @State private var hops: [AppTab: Int] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Height of the bar above the home indicator (about 96 with it).
    static let height: CGFloat = 64

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(GojRootView.barTabs) { tab in
                tabButton(tab)
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(onPeri ? Color.white.opacity(0.92) : Theme.periWash)
                .matchedGeometryEffect(id: selection, in: bar, isSource: false)
                .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.78), value: selection)
        }
        .onChange(of: selection) { _, new in if !reduceMotion { hops[new, default: 0] += 1 } }
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                // Home's bar is the page's own periwinkle, a touch lighter, so the screen is one
                // colour world (owner vs Finch, 2026-12-09). Me keeps the white bar, which fades in
                // over the blue one: two half-clear bars would let the page show through.
                Theme.peri.overlay(Color.white.opacity(0.12))
                    .shadow(color: Color(hex: 0x2F45A8, opacity: 0.18), radius: 14, x: 0, y: -4)
                if !onPeri {
                    Color.white
                        .shadow(color: Theme.accentBottom.opacity(0.10), radius: 16, x: 0, y: -4)
                }
            }
            .ignoresSafeArea(.container, edges: .bottom)
        )
        .animation(.easeInOut(duration: 0.2), value: onPeri)
    }

    private var onPeri: Bool { selection == .home }

    private struct Hop {
        var tall = 1.0
        var wide = 1.0
        var up = 0.0
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selection == tab
        return Button {
            Haptics.tap()
            selection = tab
        } label: {
            VStack(spacing: 3) {
                // Quests has one picture (the owner's sparkle), greyed when it isn't selected.
                Image(tab == .wheel ? "tab-chores" : tab.icon(selected: selected))
                    .renderingMode(onPeri && !selected ? .template : .original)     // plain navy on Home's blue bar
                    .resizable()
                    .foregroundStyle(Theme.ink)
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .saturation(tab == .wheel && !selected && !onPeri ? 0.15 : 1)
                    .opacity(tab == .wheel && !selected && !onPeri ? 0.8 : 1)
                    .colorMultiply(onPeri && selected ? Theme.peri : .white)      // the pale house, deep enough for its white tile
                    // A picked icon ducks and hops once.
                    .keyframeAnimator(initialValue: Hop(), trigger: hops[tab, default: 0]) { icon, h in
                        icon.scaleEffect(x: h.wide, y: h.tall, anchor: .bottom).offset(y: h.up)
                    } keyframes: { _ in
                        KeyframeTrack(\.tall) {
                            CubicKeyframe(0.82, duration: 0.08)
                            CubicKeyframe(1.08, duration: 0.12)
                            CubicKeyframe(0.95, duration: 0.14)
                            SpringKeyframe(1, duration: 0.2)
                        }
                        KeyframeTrack(\.wide) {
                            CubicKeyframe(1.1, duration: 0.08)
                            CubicKeyframe(0.96, duration: 0.12)
                            CubicKeyframe(1.04, duration: 0.14)
                            SpringKeyframe(1, duration: 0.2)
                        }
                        KeyframeTrack(\.up) {
                            CubicKeyframe(0, duration: 0.08)
                            CubicKeyframe(-5, duration: 0.13)
                            CubicKeyframe(0, duration: 0.13)
                        }
                    }
                Text(tab.rawValue)
                    .font(Theme.font(13, selected ? .heavy : .bold, scales: false))
                    .foregroundStyle(onPeri ? Theme.ink : (selected ? Theme.action : Theme.muted))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            // One tile that slides from tab to tab.
            .matchedGeometryEffect(id: tab, in: bar)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab == .wheel ? "Quests" : tab.rawValue)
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
