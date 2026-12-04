import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case today = "Today", journal = "Journal", garden = "Garden", insights = "Insights", me = "Me"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .today: return "clock.fill"
        case .journal: return "book.closed.fill"
        case .garden: return "leaf.fill"
        case .insights: return "chart.bar.fill"
        case .me: return "person.fill"
        }
    }

    var tint: Color {
        switch self {
        case .today: return Theme.sky
        case .journal: return Color(hex: 0xFFC85C)
        case .garden: return Theme.mint
        case .insights: return Theme.skySoft
        case .me: return Color(hex: 0x9FD8EA)
        }
    }
}

/// The main app after onboarding: Today screen + tab bar.
struct MainTabsView: View {
    @State private var tab: AppTab = .today

    var body: some View {
        Group {
            switch tab {
            case .today: HomeView()
            default: PlaceholderView(tab: tab)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            TabBar(selection: $tab)
        }
    }
}

struct TabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { t in
                let selected = t == selection
                Button {
                    selection = t
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: t.symbol)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(t.tint)
                        Text(t.rawValue)
                            .font(Theme.font(12))
                            .foregroundStyle(selected ? Theme.skyDeep : Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(selected ? Theme.skyWash : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .background(
            Color.white
                .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

struct PlaceholderView: View {
    var tab: AppTab

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: tab.symbol)
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(tab.tint)
            Text(tab.rawValue)
                .font(Theme.font(26, .bold))
                .foregroundStyle(Theme.ink)
            Text("Coming soon")
                .font(Theme.font(16, .medium))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }
}
