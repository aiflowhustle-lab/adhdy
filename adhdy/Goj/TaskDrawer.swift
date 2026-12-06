import SwiftUI

/// Today's tiny things in a pull-up sheet over the room. A custom sheet, so the tab bar stays on top.
struct TaskDrawer: View {
    @EnvironmentObject private var store: HabitStore
    /// Space to leave at the bottom for the floating tab bar.
    var bottomClearance: CGFloat
    /// Live drag on the handle area (positive = pulled down).
    @Binding var dragOffset: CGFloat
    var onClose: () -> Void
    var onTick: (Habit) -> Void

    @State private var showAdd = false
    @ScaledMetric(relativeTo: .title) private var titleSize: CGFloat = 30
    @ScaledMetric(relativeTo: .subheadline) private var subtitleSize: CGFloat = 15
    @ScaledMetric(relativeTo: .headline) private var sectionSize: CGFloat = 16

    var body: some View {
        VStack(spacing: 0) {
            grabber
                .contentShape(Rectangle())
                .gesture(closeDrag)

            // The title scrolls with the list, so big text sizes still leave room for the cards.
            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    titleRow
                    list.padding(.horizontal, 16)
                }
                .padding(.top, 2)
                .padding(.bottom, bottomClearance + 16)
            }
        }
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous)
                .fill(Color.white)
                .shadow(color: Theme.accentBottom.opacity(0.12), radius: 18, x: 0, y: -4)
                .ignoresSafeArea(edges: .bottom)
        )
        .sheet(isPresented: $showAdd) { AddHabitView().environmentObject(store) }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onClose() }
    }

    // MARK: Header

    private var grabber: some View {
        Capsule()
            .fill(Theme.secondaryFill)
            .frame(width: 40, height: 5)
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .accessibilityElement()
            .accessibilityLabel("Close tiny things")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onClose() }
    }

    private var titleRow: some View {
        let batch = store.currentBatch
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(batch.isEmpty ? "Nothing yet" : "\(batch.count) tiny \(batch.count == 1 ? "thing" : "things")")
                        .font(Theme.font(titleSize, .heavy, scales: false))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(Theme.font(subtitleSize, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    Haptics.tap()
                    showAdd = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(Theme.accent))
                        .shadow(color: Theme.accentBottom.opacity(0.3), radius: 10, x: 0, y: 6)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quick add a habit")
            }
            .padding(.horizontal, 20)

            if !batch.isEmpty {
                GojProgressBar(fraction: CGFloat(batch.filter(\.isDoneToday).count) / CGFloat(batch.count), height: 10)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .accessibilityHidden(true)
            }
        }
        .padding(.bottom, 6)
    }

    private var subtitle: String {
        let later = store.waitingForLater.count
        if store.allDoneToday { return "All done today. Nice." }
        if store.today.isEmpty { return "Add one tiny thing to start" }
        let done = store.currentBatch.filter(\.isDoneToday).count
        let rest = later > 0 ? "\(later) more waiting for later" : "That's all for today"
        return done > 0 ? "\(done) done · \(rest)" : rest
    }

    private var closeDrag: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { v in dragOffset = max(0, v.translation.height) }
            .onEnded { v in
                if v.translation.height > 90 || v.predictedEndTranslation.height > 220 {
                    onClose()
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { dragOffset = 0 }
                }
            }
    }

    // MARK: List

    @ViewBuilder
    private var list: some View {
        let batch = store.currentBatch
        let nextID = batch.first(where: { !$0.isDoneToday })?.id
        if batch.isEmpty {
            EmptyToday { showAdd = true }
        } else {
            VStack(spacing: 14) {
                ForEach(TimeOfDay.allCases) { time in
                    let items = batch.filter { $0.time == time }
                    if !items.isEmpty {
                        DrawerSection(time: time, size: sectionSize)
                        ForEach(items) { habit in
                            DrawerHabitCard(habit: habit, isNext: habit.id == nextID) { onTick(habit) }
                        }
                    }
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: batch.map(\.id))
        }
    }
}

/// "Morning" with a glossy icon.
struct DrawerSection: View {
    var time: TimeOfDay
    var size: CGFloat

    private var icon: String {
        switch time {
        case .morning: return "glossy-spark"
        case .afternoon: return "icon-cloudsun"
        case .evening: return "glossy-moon"
        case .anytime: return "glossy-clock"
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(icon).resizable().scaledToFit().frame(width: 22, height: 22)
            Text(time.rawValue)
                .font(Theme.font(size, .heavy, scales: false))
                .foregroundStyle(Theme.muted)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
        .padding(.top, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(time.rawValue)
        .accessibilityAddTraits(.isHeader)
    }
}

/// An outlined habit card with the paw button. Up next gets a pale-sky fill and an "UP NEXT" tag.
struct DrawerHabitCard: View {
    let habit: Habit
    let isNext: Bool
    let onTick: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 18
    @ScaledMetric(relativeTo: .subheadline) private var metaSize: CGFloat = 14

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                iconTile
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(habit.title)
                    .strikethrough(habit.isDoneToday, color: Theme.doneText)
                    .font(Theme.font(titleSize, .heavy, scales: false))
                    .foregroundStyle(habit.isDoneToday ? Theme.doneText : Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { meta }
                    VStack(alignment: .leading, spacing: 4) { meta }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            PawButton(done: habit.isDoneToday, action: onTick)
                .accessibilityLabel(habit.isDoneToday ? "Undo \(habit.title)" : "Mark \(habit.title) done")
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(isNext
                      ? AnyShapeStyle(LinearGradient(colors: [Theme.tabTile, Color(hex: 0xDCEFFF)], startPoint: .top, endPoint: .bottom))
                      : AnyShapeStyle(Theme.rowFill))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(isNext ? Theme.accentRing : .clear, lineWidth: 2)
        )
        .overlay(alignment: .topLeading) {
            if isNext {
                Text("UP NEXT")
                    .font(Theme.font(12, .heavy))
                    .tracking(0.8)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 22)
                    .background(Capsule().fill(Theme.accent))
                    .offset(x: 16, y: -11)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityHidden(true)
            }
        }
        .padding(.top, isNext ? 8 : 0)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(isNext ? "Up next: \(habit.title)" : habit.title)
    }

    private var iconTile: some View {
        Image(habit.icon)
            .resizable()
            .scaledToFit()
            .frame(width: 34, height: 34)
            .frame(width: 52, height: 52)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(habit.tile))
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var meta: some View {
        Text(habit.isDoneToday ? "Done" : (habit.duration.isEmpty ? habit.time.rawValue : habit.duration))
            .font(Theme.font(metaSize, .bold, scales: false))
            .foregroundStyle(Theme.muted)
        HStack(spacing: 4) {
            GlossyIcon(name: "glossy-paw", size: 15)
            Text("+5").font(Theme.font(metaSize, .heavy, scales: false)).foregroundStyle(Theme.link)
        }
        .padding(.horizontal, 9)
        .frame(minHeight: 24)
        .background(Capsule().fill(Theme.tabTile))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Earns 5 paws")
    }
}

/// Round paw button: white with a grey paw; turns into a gradient circle with a check when done.
struct PawButton: View {
    var done: Bool
    var action: () -> Void
    @State private var pop = false

    var body: some View {
        Button {
            if !done {
                pop = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { pop = false }
            }
            action()
        } label: {
            ZStack {
                if done {
                    Circle().fill(Theme.accent)
                        .shadow(color: Theme.accentBottom.opacity(0.3), radius: 8, x: 0, y: 5)
                    Image(systemName: "checkmark")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Circle().fill(Color.white)
                        .shadow(color: Theme.softShadow, radius: 6, x: 0, y: 3)
                    GlossyIcon(name: "glossy-paw", size: 24)
                        .saturation(0)
                        .opacity(0.45)
                }
            }
            .frame(width: 50, height: 50)
            .scaleEffect(pop ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: pop)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: done)
        }
        .buttonStyle(.plain)
    }
}
