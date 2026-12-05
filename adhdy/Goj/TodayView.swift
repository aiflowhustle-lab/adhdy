import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: HabitStore

    @State private var showLater = false
    @State private var showAdd = false
    @State private var showGift = false
    @State private var showSettings = false

    // Celebration state
    @State private var cheering = false
    @State private var cheer: String? = nil
    @State private var confetti = 0
    @State private var showPaws = false
    @State private var celebrationID = 0

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    RoomHeader(width: geo.size.width,
                               topInset: geo.safeAreaInsets.top,
                               cheering: cheering,
                               bubble: cheer ?? store.idleLine,
                               confetti: confetti,
                               streak: store.streak,
                               gifts: store.giftsReady,
                               onGift: { showGift = true },
                               onMenu: { showSettings = true })

                    AdventureCard(trip: store.tripName, paws: store.paws, goal: store.pawsPerTrip)
                        .overlay(alignment: .top) {
                            if showPaws {
                                PawsBadge(amount: store.pawsPerHabit)
                                    .offset(x: 50, y: -22)
                                    .transition(.asymmetric(insertion: .scale(scale: 0.4).combined(with: .opacity),
                                                            removal: .move(edge: .top).combined(with: .opacity)))
                            }
                        }
                        .padding(.horizontal, 16)
                        .offset(y: -30)
                        .padding(.bottom, -30)
                        .zIndex(1)

                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 22)
                        .padding(.bottom, 6)

                    batchList
                        .padding(.horizontal, 16)

                    laterSection
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                }
                .padding(.bottom, 30)
            }
            .ignoresSafeArea(edges: .top)
            .background(Theme.background.ignoresSafeArea())
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showAdd) {
            AddHabitView().environmentObject(store)
        }
        .alert("Goj brought you a gift!", isPresented: $showGift) {
            Button("Open") { store.openGifts() }
        } message: {
            Text(store.giftsReady > 0
                 ? "You finished a trip. Gifts will go in Goj's closet."
                 : "Finish a trip with Goj to earn a gift.")
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.today.isEmpty ? "Nothing yet" : "\(store.currentBatch.count) tiny things")
                    .font(Theme.font(23, .heavy))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(Theme.font(13, .semibold))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Button {
                Haptics.tap()
                showAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.sky).shadow(color: Theme.sky.opacity(0.4), radius: 8, x: 0, y: 5))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add a habit")
        }
    }

    private var subtitle: String {
        let batch = store.currentBatch
        let done = batch.filter(\.isDoneToday).count
        let later = store.waitingForLater.count
        if store.allDoneToday { return "All done today" }
        let laterText = later > 0 ? "\(later) more later" : "nothing after these"
        return done == 0 ? (later > 0 ? "\(later) more waiting for later" : "That's all for today")
                         : "\(done) of \(batch.count) done · \(laterText)"
    }

    @ViewBuilder
    private var batchList: some View {
        let batch = store.currentBatch
        let nextID = batch.first(where: { !$0.isDoneToday })?.id
        if batch.isEmpty {
            EmptyToday { showAdd = true }
        } else {
            VStack(spacing: 12) {
                ForEach(TimeOfDay.allCases) { time in
                    let items = batch.filter { $0.time == time }
                    if !items.isEmpty {
                        SectionTitle(time: time)
                        ForEach(items) { habit in
                            HabitCard(habit: habit, isNext: habit.id == nextID) { tick(habit) }
                        }
                    }
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: batch.map(\.id))
        }
    }

    @ViewBuilder
    private var laterSection: some View {
        let later = store.waitingForLater
        if !later.isEmpty {
            VStack(spacing: 12) {
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) { showLater.toggle() }
                } label: {
                    HStack(spacing: 8) {
                        Text(showLater ? "Hide later ones" : "\(later.count) more waiting for later")
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .heavy))
                            .rotationEffect(.degrees(showLater ? 180 : 0))
                    }
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(Theme.link)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Theme.skySoft, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    )
                }
                .buttonStyle(.plain)

                if showLater {
                    ForEach(later) { habit in
                        HabitCard(habit: habit, isNext: false) { tick(habit) }
                            .opacity(0.85)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }
    }

    // MARK: Ticking + celebration

    private func tick(_ habit: Habit) {
        let wasDone = habit.isDoneToday
        var finishedTrip = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            finishedTrip = store.toggle(habit)
        }
        if wasDone {
            Haptics.tap()        // un-ticked: no party
            return
        }
        celebrate(bigger: finishedTrip)
    }

    private func celebrate(bigger: Bool) {
        celebrationID += 1
        let id = celebrationID

        Haptics.success()
        Chime.shared.play()
        confetti += 1
        cheer = bigger ? "Trip done. Gift's waiting. So cool." : store.cheerLine()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { cheering = true }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { showPaws = true }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            guard id == celebrationID else { return }
            withAnimation(.easeIn(duration: 0.4)) { showPaws = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            guard id == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { cheering = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            guard id == celebrationID else { return }
            withAnimation(.easeInOut) { cheer = nil }
            if bigger { showGift = true }
        }
    }
}

// MARK: - Room with Goj

struct RoomHeader: View {
    var width: CGFloat
    var topInset: CGFloat
    var cheering: Bool
    var bubble: String
    var confetti: Int
    var streak: Int
    var gifts: Int
    var onGift: () -> Void
    var onMenu: () -> Void = {}

    // Room art is 1125 x 1010.
    private var imageHeight: CGFloat { width * 1010 / 1125 }
    private var height: CGFloat { imageHeight + max(22, topInset - 30) }

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.skyTop

            Image("RoomEmpty")
                .resizable()
                .frame(width: width, height: imageHeight)

            // Goj sits on the same canvas as the room, so the frames line up.
            Image(cheering ? "GojCheer" : "GojWave")
                .resizable()
                .frame(width: width, height: imageHeight)
                .scaleEffect(cheering ? 1.06 : 1, anchor: UnitPoint(x: 0.51, y: 0.9))
                .offset(y: cheering ? -14 : 0)
                .accessibilityLabel(cheering ? "Goj cheering" : "Goj waving")

            ConfettiBurst(trigger: confetti)
                .frame(width: width, height: height)
        }
        .frame(width: width, height: height)
        .clipped()
        .overlay(alignment: .topLeading) {
            SpeechBubble(name: "Goj", text: bubble)
                .frame(width: min(150, width * 0.38), alignment: .leading)
                .offset(x: width * 0.6, y: height - imageHeight + imageHeight * 0.53)
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: bubble)
        }
        .overlay(alignment: .top) {
            HStack(spacing: 10) {
                RoundButton(label: "Menu", action: onMenu) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Theme.ink)
                }
                Spacer()
                HStack(spacing: 6) {
                    Image("icon-star").resizable().frame(width: 26, height: 26)
                    Text(streak > 0 ? "\(streak) \(streak == 1 ? "day" : "days")" : "Day 1")
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.leading, 8)
                .padding(.trailing, 14)
                .frame(height: 40)
                .background(Capsule().fill(Color.white).shadow(color: Theme.shadow, radius: 8, x: 0, y: 4))
                .accessibilityLabel("\(streak) day streak")

                RoundButton(label: "Gifts", action: onGift) {
                    Image("icon-gift").resizable().frame(width: 28, height: 28)
                }
                .overlay(alignment: .topTrailing) {
                    if gifts > 0 {
                        Text("\(gifts)")
                            .font(Theme.font(11, .bold))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Theme.badge))
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, topInset + 4)
        }
    }
}

struct SpeechBubble: View {
    var name: String
    var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).font(Theme.font(11, .heavy)).foregroundStyle(Theme.link)
            Text(text)
                .font(Theme.font(13, .bold))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .id(text)
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottomLeading)))
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(
            BubbleShape()
                .fill(Color.white)
                .shadow(color: Theme.shadow, radius: 10, x: 0, y: 5)
        )
    }
}

/// Rounded rectangle with a small bottom-left corner, pointing at Goj.
struct BubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let big: CGFloat = 18, small: CGFloat = 4
        var p = Path()
        p.move(to: CGPoint(x: r.minX + big, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - big, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + big), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - big))
        p.addQuadCurve(to: CGPoint(x: r.maxX - big, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + small, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - small), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + big))
        p.addQuadCurve(to: CGPoint(x: r.minX + big, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Goj's adventure

struct AdventureCard: View {
    var trip: String
    var paws: Int
    var goal: Int

    private var fraction: CGFloat { min(1, CGFloat(paws) / CGFloat(max(goal, 1))) }

    var body: some View {
        HStack(spacing: 12) {
            IconTile(icon: "icon-map", tile: Theme.tileMint, size: 50)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Goj's adventure").font(Theme.font(12, .semibold)).foregroundStyle(Theme.muted)
                    Spacer()
                    HStack(spacing: 3) {
                        Text("\(paws) / \(goal)")
                            .font(Theme.font(13, .bold))
                            .contentTransition(.numericText())
                        Image("icon-paw").resizable().frame(width: 15, height: 15)
                    }
                }
                Text("Trip to the \(trip)")
                    .font(Theme.font(16, .bold))
                    .padding(.top, 1)
                    .padding(.bottom, 8)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.track)
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.skyLight, Theme.sky], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(12, geo.size.width * fraction))
                        Image("GojHead")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32)
                            .offset(x: geo.size.width * fraction - 16, y: -2)
                    }
                }
                .frame(height: 12)
                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: paws)
            }
            .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .card()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Goj's adventure, trip to the \(trip), \(paws) of \(goal) paws")
    }
}

// MARK: - Habit card

struct HabitCard: View {
    let habit: Habit
    let isNext: Bool
    let onTick: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            IconTile(icon: habit.icon, tile: habit.tile, size: 58)

            VStack(alignment: .leading, spacing: 2) {
                Text(habit.title)
                    .strikethrough(habit.isDoneToday, color: Theme.doneText)
                    .font(Theme.font(17, .bold))
                    .foregroundStyle(habit.isDoneToday ? Theme.doneText : Theme.ink)
                    .lineLimit(2)
                HStack(spacing: 10) {
                    Text(habit.isDoneToday ? "Done" : (habit.duration.isEmpty ? habit.time.rawValue : habit.duration))
                        .font(Theme.font(13, .semibold))
                        .foregroundStyle(Theme.muted)
                    HStack(spacing: 3) {
                        Text("+5").font(Theme.font(13, .bold)).foregroundStyle(Theme.muted)
                        Image("icon-paw").resizable().frame(width: 15, height: 15)
                    }
                }
                if !habit.steps.isEmpty && !habit.isDoneToday {
                    Text(habit.steps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "   "))
                        .font(Theme.font(11, .medium))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }

            Spacer(minLength: 4)

            PawCheck(done: habit.isDoneToday, action: onTick)
                .accessibilityLabel(habit.isDoneToday ? "Undo \(habit.title)" : "Mark \(habit.title) done")
        }
        .padding(12)
        .card()
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(isNext ? Theme.sky : Color.clear, lineWidth: 2.5)
        )
        .overlay(alignment: .topLeading) {
            if isNext {
                Text("Up next")
                    .font(Theme.font(11, .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.sky))
                    .offset(x: 18, y: -10)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.top, isNext ? 6 : 0)
    }
}

/// The paw button: empty paw print, turns into a blue check when done.
struct PawCheck: View {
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
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(done ? Theme.sky : Color(hex: 0xF4FAFE))
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(done ? Theme.sky : Theme.chipLine, lineWidth: 2.5)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image("icon-paw")
                        .resizable()
                        .frame(width: 26, height: 26)
                        .saturation(0)
                        .opacity(0.35)
                }
            }
            .frame(width: 48, height: 48)
            .shadow(color: done ? Theme.sky.opacity(0.35) : .clear, radius: 6, x: 0, y: 4)
            .scaleEffect(pop ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: pop)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: done)
        }
        .buttonStyle(.plain)
    }
}

struct SectionTitle: View {
    var time: TimeOfDay

    var body: some View {
        HStack(spacing: 8) {
            Image(time.icon).resizable().frame(width: 22, height: 22)
            Text(time.rawValue)
                .font(Theme.font(14, .bold))
                .foregroundStyle(Theme.muted)
            Rectangle().fill(Theme.line).frame(height: 2).padding(.leading, 6)
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }
}

struct EmptyToday: View {
    var onAdd: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image("GojThink").resizable().scaledToFit().frame(height: 110)
            Text("What's one tiny thing for today?")
                .font(Theme.font(16, .bold))
                .foregroundStyle(Theme.ink)
            Button("Add a habit", action: onAdd)
                .font(Theme.font(15, .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .frame(height: 46)
                .background(Capsule().fill(Theme.sky))
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .card()
    }
}

// MARK: - Small shared views

struct IconTile: View {
    var icon: String
    var tile: Color
    var size: CGFloat

    var body: some View {
        Image(icon)
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.66, height: size * 0.66)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.34, style: .continuous).fill(tile))
            .accessibilityHidden(true)
    }
}

struct RoundButton<Content: View>: View {
    var label: String
    var action: () -> Void = {}
    @ViewBuilder var content: () -> Content

    var body: some View {
        Button(action: action) {
            content()
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.white).shadow(color: Theme.shadow, radius: 8, x: 0, y: 4))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
