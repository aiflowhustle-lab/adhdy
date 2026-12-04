import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @State private var collapsed: Set<DaySection> = []
    @State private var showingAdd = false
    @State private var showingSettings = false

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    SceneHeader(topInset: geo.safeAreaInsets.top) { showingSettings = true }

                    ProgressCard(level: store.level, leaves: store.leaves, goal: store.leavesPerLevel)
                        .padding(.horizontal, 20)

                    todayHeader
                        .padding(.horizontal, 24)
                        .padding(.top, 6)

                    ForEach(DaySection.allCases) { section in
                        let items = store.habits(in: section)
                        if !items.isEmpty {
                            SectionHeader(section: section, isCollapsed: collapsed.contains(section)) {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    if collapsed.contains(section) { collapsed.remove(section) }
                                    else { collapsed.insert(section) }
                                }
                            }
                            .padding(.horizontal, 24)

                            if !collapsed.contains(section) {
                                ForEach(items) { habit in
                                    HabitRow(habit: habit) {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                            store.toggle(habit)
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 32)
            }
            .ignoresSafeArea(edges: .top)
            .background(Theme.background.ignoresSafeArea())
        }
        .sheet(isPresented: $showingSettings) { SettingsView() }
        .sheet(isPresented: $showingAdd) {
            AddHabitSheet()
                .environmentObject(store)
        }
    }

    private var todayHeader: some View {
        HStack(spacing: 12) {
            Text(store.habitsLeft == 0 ? "All done today!" : "\(store.habitsLeft) habits left today")
                .font(Theme.font(26, .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer()
            CircleButton(symbol: "calendar", tint: Theme.ink, size: 46) {}
            CircleButton(symbol: "plus", tint: .white, fill: Theme.sky, size: 46) {
                showingAdd = true
            }
        }
    }
}

// MARK: - Room scene with the cat

struct SceneHeader: View {
    var topInset: CGFloat
    var onProfile: () -> Void = {}

    var body: some View {
        Image("RoomScene")            // asset: room + cool cat (1125 x 1010)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .overlay(alignment: .top) {
                HStack(spacing: 12) {
                    CircleButton(symbol: "line.3.horizontal", tint: Theme.ink) {}
                    Spacer()
                    CircleButton(symbol: "bell.fill", tint: Theme.bell, showBadge: true) {}
                    CircleButton(symbol: "person.fill", tint: Theme.mint, action: onProfile)
                        .accessibilityLabel("Settings")
                }
                .padding(.horizontal, 20)
                .padding(.top, topInset + 6)
            }
    }
}

// MARK: - Progress card

struct ProgressCard: View {
    var level: Int
    var leaves: Int
    var goal: Int

    private var fraction: CGFloat { CGFloat(leaves) / CGFloat(max(goal, 1)) }

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(Theme.skyWash)
                Image(systemName: "leaf.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Theme.mint)
            }
            .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Sprout · Level \(level)")
                        .font(Theme.font(18, .bold))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text("\(leaves) / \(goal) leaves")
                        .font(Theme.font(14, .medium))
                        .foregroundStyle(Theme.muted)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.track)
                        Capsule().fill(Theme.sky)
                            .frame(width: max(geo.size.height * 1.6, geo.size.width * fraction))
                    }
                }
                .frame(height: 18)
            }
        }
        .padding(20)
        .cardStyle()
    }
}

// MARK: - Section header

struct SectionHeader: View {
    var section: DaySection
    var isCollapsed: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: section.symbol)
                Text(section.rawValue)
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .rotationEffect(.degrees(isCollapsed ? -90 : 0))
                Rectangle()
                    .fill(Theme.line)
                    .frame(height: 2)
                    .padding(.leading, 8)
            }
            .font(Theme.font(17))
            .foregroundStyle(Theme.muted)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Habit row

struct HabitRow: View {
    let habit: Habit
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(habit.tile)
                Image(systemName: habit.symbol)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(habit.tint)
            }
            .frame(width: 58, height: 58)

            Text(habit.title)
                .strikethrough(habit.isDone, color: Theme.muted)
                .font(Theme.font(18, .bold))
                .foregroundStyle(Theme.ink)
                .opacity(habit.isDone ? 0.45 : 1)
                .lineLimit(2)

            Spacer(minLength: 6)

            HStack(spacing: 3) {
                Text("+\(habit.reward)")
                    .font(Theme.font(15))
                    .foregroundStyle(Theme.muted)
                Image(systemName: "leaf.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.mint)
            }

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onToggle()
            } label: {
                ZStack {
                    Circle().fill(habit.isDone ? Theme.sky : Color.clear)
                    Circle().strokeBorder(habit.isDone ? Theme.sky : Theme.skySoft, lineWidth: 3)
                    if habit.isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(habit.isDone ? "Mark not done" : "Mark done")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .cardStyle()
    }
}

// MARK: - Round button

struct CircleButton: View {
    var symbol: String
    var tint: Color
    var fill: Color = .white
    var size: CGFloat = 52
    var showBadge = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(fill)
                    .shadow(color: Theme.shadow, radius: 8, x: 0, y: 4)
                    .overlay(
                        Image(systemName: symbol)
                            .font(.system(size: size * 0.4, weight: .bold))
                            .foregroundStyle(tint)
                    )
                if showBadge {
                    Circle().fill(Theme.badge)
                        .frame(width: 12, height: 12)
                        .offset(x: -6, y: 6)
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    HomeView().environmentObject(HabitStore())
}
