import SwiftUI

/// Every goal in one place (owner said yes, 2026-12-09): Home only shows three at a time, so this
/// is where a person sees all of them, changes one, deletes one, or moves it up and down.
struct AllGoalsView: View {
    @EnvironmentObject private var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared      // redraws the "Plus" tag when it changes
    @Environment(\.dismiss) private var dismiss

    @State private var editing: Habit?
    @State private var adding = false
    @State private var showPlus = false
    @State private var sorting = false

    private var groups: [(time: TimeOfDay, habits: [Habit])] {
        TimeOfDay.allCases.compactMap { time in
            let list = store.habits.filter { $0.time == time }
            return list.isEmpty ? nil : (time, list)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header.padding(.bottom, 18)

                if store.habits.isEmpty {
                    empty
                } else {
                    ForEach(groups, id: \.time) { group in
                        HStack(spacing: 8) {
                            Image(group.time.icon).resizable().frame(width: 22, height: 22)
                                .accessibilityHidden(true)
                            Text(group.time.rawValue.uppercased())
                                .font(Theme.font(13, .black))
                                .kerning(1.2)
                                .foregroundStyle(.white.opacity(0.9))
                                .accessibilityAddTraits(.isHeader)
                        }
                        .padding(.top, 6)
                        .padding(.bottom, 10)
                        ForEach(group.habits) { habit in
                            row(habit, in: group.habits).padding(.bottom, 10)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 120)
        }
        .background(
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .overlay(alignment: .bottom) { addButton }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(34)
        .fullScreenCover(item: $editing) { AddHabitView(editing: $0).environmentObject(store) }
        .fullScreenCover(isPresented: $adding) { AddHabitView().environmentObject(store) }
        .fullScreenCover(isPresented: $showPlus, onDismiss: { if !store.goalsFull { adding = true } }) {
            PaywallView().environmentObject(store)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("My goals")
                    .font(Theme.font(30, .black))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text(store.habits.count == 1 ? "1 tiny thing. Tap it to change it."
                     : "\(store.habits.count) tiny things. Tap one to change it.")
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if store.habits.count > 1 {
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { sorting.toggle() }
                } label: {
                    Text(sorting ? "Done" : "Order")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(sorting ? Theme.action : .white)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(.white.opacity(sorting ? 1 : 0.22)))
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(sorting ? "Done changing the order" : "Change the order")
            }
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.22)))
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Close")
        }
    }

    private func detail(_ habit: Habit) -> String {
        var parts = [habit.repeatText]
        if let minutes = habit.remindAt {
            let date = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
            parts.append("Reminder " + date.formatted(date: .omitted, time: .shortened))
        }
        if !habit.steps.isEmpty { parts.append("\(habit.steps.count) steps") }
        return parts.joined(separator: " · ")
    }

    private func row(_ habit: Habit, in list: [Habit]) -> some View {
        let index = list.firstIndex(of: habit) ?? 0
        return HStack(spacing: 12) {
            Image(habit.icon).resizable().frame(width: 30, height: 30)
                .frame(width: 46, height: 46)
                .background(Circle().fill(habit.tile))
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.title)
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail(habit))
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if sorting {
                arrow("chevron.up", label: "Move \(habit.title) up", off: index == 0) { store.move(habit, up: true) }
                arrow("chevron.down", label: "Move \(habit.title) down", off: index == list.count - 1) { store.move(habit, up: false) }
            } else {
                if habit.isDoneToday {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color(hex: 0x2FBF71)))
                        .accessibilityLabel("Done today")
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(minHeight: 70)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.white)
                .shadow(color: Color(hex: 0x2F45A8, opacity: 0.16), radius: 10, x: 0, y: 5)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            guard !sorting else { return }
            Haptics.tap()
            editing = habit
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(sorting ? [] : .isButton)
        .accessibilityHint(sorting ? "" : "Opens this goal to change or delete it")
    }

    private func arrow(_ symbol: String, label: String, off: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Theme.action)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.periWash))
                .opacity(off ? 0.35 : 1)
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .disabled(off)
        .accessibilityLabel(label)
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image("GojEmpty").resizable().scaledToFit().frame(width: 96)
                .accessibilityHidden(true)
            Text("Nothing here yet. Add one tiny thing.")
                .font(Theme.font(16, .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private var addButton: some View {
        Button {
            Haptics.tap()
            if store.goalsFull { showPlus = true } else { adding = true }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus").font(.system(size: 16, weight: .black))
                Text("Add a goal").font(Theme.font(18, .black))
                if store.goalsFull { PlusTag() }
            }
            .foregroundStyle(Theme.action)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(
                Capsule(style: .continuous)
                    .fill(.white)
                    .shadow(color: Color(hex: 0x2F45A8, opacity: 0.3), radius: 12, x: 0, y: 6)
            )
        }
        .buttonStyle(PressScale())
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 8)
        .background(
            LinearGradient(colors: [Theme.peri.opacity(0), Theme.peri], startPoint: .top, endPoint: .center)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
