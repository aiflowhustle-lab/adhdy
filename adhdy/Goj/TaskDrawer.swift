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
    @ScaledMetric(relativeTo: .title) private var titleSize: CGFloat = 28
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
            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous)
                .fill(Theme.wallBottom)
                .shadow(color: Theme.ink.opacity(0.12), radius: 14, x: 0, y: -4)
                .ignoresSafeArea(edges: .bottom)
        )
        .sheet(isPresented: $showAdd) { AddHabitView().environmentObject(store) }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onClose() }
    }

    // MARK: Header

    private var grabber: some View {
        Capsule()
            .fill(Theme.muted)
            .frame(width: 46, height: 5)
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
                        .font(Theme.font(titleSize, .heavy))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(Theme.font(subtitleSize, .bold))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    Haptics.tap()
                    showAdd = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .outlinedRound(fill: Theme.sky)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quick add a habit")
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 6)
        }
    }

    private var subtitle: String {
        let later = store.waitingForLater.count
        if store.allDoneToday { return "All done today. Nice." }
        if store.today.isEmpty { return "Add one tiny thing to start" }
        return later > 0 ? "\(later) more waiting for later" : "That's all for today"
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

/// "Morning" with its icon and a dashed line.
struct DrawerSection: View {
    var time: TimeOfDay
    var size: CGFloat

    var body: some View {
        HStack(spacing: 10) {
            Image(time.icon).resizable().scaledToFit().frame(width: 24, height: 24)
            Text(time.rawValue)
                .font(Theme.font(size, .bold))
                .foregroundStyle(Theme.muted)
                .fixedSize()
            Line()
                .stroke(Theme.skySoft, style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
                .frame(height: 2)
        }
        .padding(.horizontal, 2)
        .padding(.top, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(time.rawValue)
        .accessibilityAddTraits(.isHeader)
    }

    private struct Line: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.minX, y: r.midY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            return p
        }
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
                    .font(Theme.font(titleSize, .heavy))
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
        .padding(14)
        .outlinedCard(fill: isNext ? Theme.skyWash : .white)
        .overlay(alignment: .topLeading) {
            if isNext {
                Text("UP NEXT")
                    .font(Theme.font(13, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .outlined(.tag, fill: Theme.sky, edge: false)
                    .offset(x: 18, y: -14)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityHidden(true)
            }
        }
        .padding(.top, isNext ? 10 : 0)
        .padding(.bottom, 5)   // room for the edge underneath
        .accessibilityElement(children: .contain)
        .accessibilityLabel(isNext ? "Up next: \(habit.title)" : habit.title)
    }

    private var iconTile: some View {
        Image(habit.icon)
            .resizable()
            .scaledToFit()
            .frame(width: 34, height: 34)
            .frame(width: 52, height: 52)
            .outlined(.tile(16), fill: habit.tile, edge: false)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var meta: some View {
        Text(habit.isDoneToday ? "Done" : (habit.duration.isEmpty ? habit.time.rawValue : habit.duration))
            .font(Theme.font(metaSize, .bold))
            .foregroundStyle(Theme.muted)
        HStack(spacing: 4) {
            Image("icon-paw").resizable().scaledToFit().frame(width: 16, height: 16)
            Text("+5").font(Theme.font(metaSize, .heavy)).foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 8)
        .frame(minHeight: 24)
        .outlined(.tag, fill: Theme.skyWash, edge: false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Earns 5 paws")
    }
}

/// Outlined square paw button; turns into a blue check when done.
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
                    Image(systemName: "checkmark")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image("icon-paw").resizable().scaledToFit().frame(width: 26, height: 26)
                }
            }
            .frame(width: 50, height: 50)
            .outlined(.tile(18), fill: done ? Theme.sky : Theme.skyWash, edge: false)
            .scaleEffect(pop ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: pop)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: done)
        }
        .buttonStyle(.plain)
    }
}
