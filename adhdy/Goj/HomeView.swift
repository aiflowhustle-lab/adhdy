import SwiftUI
import UIKit

// MARK: - Room layout (Rooms/room-bedroom.json)

/// A room of Goj's cloud house: art, where Goj stands and every tappable object, in the room's own points.
struct RoomLayout: Decodable {
    struct Size: Decodable { let w: CGFloat; let h: CGFloat }
    struct Frame: Decodable {
        let x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat
        func scaled(_ s: CGFloat) -> CGRect { CGRect(x: x * s, y: y * s, width: w * s, height: h * s) }
    }
    struct Point: Decodable { let x: CGFloat; let y: CGFloat }
    struct Goj: Decodable { let frame: Frame; let images: [String: String] }
    struct Object: Decodable, Identifiable {
        let id: String
        let label: String
        let icon: String
        let action: String
        let frame: Frame
        let labelAnchor: Point
    }

    let room: String
    let image: String
    let size: Size
    let startOffsetX: CGFloat
    let goj: Goj
    let objects: [Object]

    static let bedroom: RoomLayout = load("room-bedroom")

    private static func load(_ name: String) -> RoomLayout {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let layout = try? JSONDecoder().decode(RoomLayout.self, from: data) else {
            fatalError("\(name).json is missing from the app bundle or doesn't match RoomLayout")
        }
        return layout
    }
}

/// What tapping a room object does (the `action` field in the JSON).
enum RoomAction: String {
    case closet, moodCheck, breathe, openTaskDrawer, windDown, brainDump, focus, quests
}

enum RoomSheet: String, Identifiable {
    case closet, mood, breathe, windDown, brainDump
    var id: String { rawValue }
}

/// The rooms of the house. Only the bedroom is open for now.
enum HouseRoom: String, CaseIterable {
    case bedroom = "Bedroom", kitchen = "Kitchen", garden = "Garden"
    var unlocked: Bool { self == .bedroom }
}

// MARK: - Home

/// Home: Goj's cloud house. A room you swipe left and right, Goj on his rug, and today's habits in a pull-up drawer.
struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let layout = RoomLayout.bedroom
    private static let anchorStep: CGFloat = 10

    @State private var sheet: RoomSheet?
    /// The invisible 10 pt column at the screen's left edge; drives the opening position and the arrows.
    @State private var anchor: Int?
    @State private var drawerDrag: CGFloat = 0
    @State private var pillDrag: CGFloat = 0
    @State private var squished: String?

    // Goj
    @State private var cheering = false
    @State private var blinking = false
    @State private var breathing = false
    @State private var cheer: String?
    @State private var confetti = 0
    @State private var showPaws = false
    @State private var celebrationID = 0
    @State private var showGift = false
    @State private var showRoomList = false

    var body: some View {
        GeometryReader { geo in
            let m = Metrics(geo: geo, room: layout.size)
            ZStack(alignment: .topLeading) {
                Theme.skyTop   // the colour of the room's top band

                roomScroller(m)
                    .offset(y: m.roomTop)
                    .accessibilityHidden(nav.drawerOpen)

                arrows(m)
                    .accessibilityHidden(nav.drawerOpen)

                drawerPill
                    .accessibilityHidden(nav.drawerOpen)
                    .frame(width: m.screenW)
                    .offset(y: m.barTop - 14 - 64 + (nav.drawerOpen ? 0 : max(0, -pillDrag) * -0.3))
                    .opacity(nav.drawerOpen ? 0 : 1)
                    .simultaneousGesture(openDrag)

                // Dimmed room behind the open drawer; tap it to close.
                Theme.ink
                    .opacity(nav.drawerOpen ? 0.28 * dimFraction(m) : 0)
                    .frame(width: m.screenW, height: m.screenH)
                    .allowsHitTesting(nav.drawerOpen)
                    .onTapGesture { closeDrawer() }
                    .accessibilityHidden(true)

                if nav.drawerOpen {
                    TaskDrawer(bottomClearance: m.screenH - m.barTop,
                               dragOffset: $drawerDrag,
                               onClose: closeDrawer,
                               onTick: tick)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        .frame(width: m.screenW, height: drawerHeight(m))
                        .offset(y: m.screenH - drawerHeight(m) + drawerDrag)
                        .transition(.move(edge: .bottom))
                        .zIndex(1)
                }

                topBar
                    .padding(.horizontal, 14)
                    .padding(.top, m.safeTop + 2)
                    .frame(width: m.screenW, alignment: .top)
                    .zIndex(2)

                ConfettiBurst(trigger: confetti)
                    .frame(width: m.screenW, height: m.screenH * 0.75)
                    .allowsHitTesting(false)
                    .zIndex(3)
            }
            .animation(.spring(response: 0.42, dampingFraction: 0.86), value: nav.drawerOpen)
            .frame(width: m.screenW, height: m.screenH, alignment: .topLeading)
            .position(x: m.screenW / 2, y: m.screenH / 2 - m.safeTop)
            .onAppear {
                guard anchor == nil else { return }
                anchor = anchorID(layout.startOffsetX * m.scale)
            }
        }
        .sheet(item: $sheet) { s in
            switch s {
            case .closet: ClosetView().environmentObject(store)
            case .mood: MoodCheckInView().environmentObject(store)
            case .breathe: BreatheView()
            case .windDown: WindDownView().environmentObject(store)
            case .brainDump: BrainDumpView().environmentObject(store)
            }
        }
        .sheet(isPresented: $showRoomList) {
            RoomListSheet(objects: layout.objects) { obj in
                showRoomList = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { run(obj.action) }
            }
            .presentationDetents([.medium, .large])
        }
        .alert("Goj brought you a gift!", isPresented: $showGift) {
            Button("Open") { store.openGifts() }
        } message: {
            Text("You finished a trip. Gifts go in Goj's closet.")
        }
        .task { await blinkLoop() }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    // MARK: Layout numbers

    struct Metrics {
        let safeTop: CGFloat, safeBottom: CGFloat
        let screenW: CGFloat, screenH: CGFloat
        let roomTop: CGFloat, roomH: CGFloat, roomW: CGFloat
        let barTop: CGFloat
        let scale: CGFloat

        init(geo: GeometryProxy, room: RoomLayout.Size) {
            safeTop = geo.safeAreaInsets.top
            safeBottom = geo.safeAreaInsets.bottom
            screenW = geo.size.width
            screenH = geo.size.height + safeTop + safeBottom
            // The room starts near the top of the screen, placed like the mockup (drawn for a 47 pt status bar),
            // so the scalloped edge sits behind the top pills.
            roomTop = max(0, safeTop - 47)
            barTop = screenH - GojTabBar.bottomGap(safeBottom: safeBottom) - GojTabBar.height
            // It fills the whole screen height, like the mockup (the floor runs on under the tab bar).
            roomH = screenH - roomTop
            scale = roomH / room.h
            roomW = room.w * scale
        }

        var maxOffset: CGFloat { max(0, roomW - screenW) }
        var floorH: CGFloat { screenH - roomTop - roomH }
    }

    private func anchorID(_ x: CGFloat) -> Int { max(0, Int((x / Self.anchorStep).rounded())) }
    private var offset: CGFloat { CGFloat(anchor ?? 0) * Self.anchorStep }

    // MARK: Room

    private func roomScroller(_ m: Metrics) -> some View {
        let count = max(1, Int((m.roomW / Self.anchorStep).rounded(.up)))
        let height = m.screenH - m.roomTop
        return ScrollView(.horizontal, showsIndicators: false) {
            // A row of invisible 10 pt columns is the scroll content, so the scroll position can be read and set
            // as a column id (iOS 17). The room is drawn on top of it.
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    Color.clear
                        .frame(width: i == count - 1 ? m.roomW - CGFloat(count - 1) * Self.anchorStep : Self.anchorStep,
                               height: height)
                        .id(i)
                }
            }
            .scrollTargetLayout()
            .overlay(alignment: .topLeading) {
                VStack(spacing: 0) {
                    room(m)
                    RoomFloorFill(image: layout.image, roomHeight: layout.size.h, scale: m.scale, height: m.floorH)
                        .frame(width: m.roomW, height: m.floorH)
                        .clipped()
                        .accessibilityHidden(true)
                }
            }
        }
        .scrollPosition(id: $anchor, anchor: .leading)
        .frame(width: m.screenW, height: height)
    }

    private func room(_ m: Metrics) -> some View {
        let s = m.scale
        return ZStack(alignment: .topLeading) {
            Image(layout.image)
                .resizable()
                .frame(width: m.roomW, height: m.roomH)
                .accessibilityHidden(true)

            // Invisible buttons over each object (at least 44 pt).
            ForEach(layout.objects) { obj in
                let r = obj.frame.scaled(s)
                Button { tap(obj) } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: max(44, r.width), height: max(44, r.height))
                .position(x: r.midX, y: r.midY)
                .accessibilityLabel(obj.label)
                .accessibilityHint(hint(for: obj))
            }

            goj(s)

            // Name tags (tap them too).
            ForEach(layout.objects) { obj in
                RoomTag(icon: obj.icon, label: obj.label, squished: squished == obj.id) { tap(obj) }
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .pinned(at: CGPoint(x: obj.labelAnchor.x * s, y: obj.labelAnchor.y * s))
                    .accessibilityHidden(true)
            }

            // Speech bubble to Goj's left, its tail corner pointing at him.
            // Pinned to the art, so its text stops growing at xLarge.
            SpeechBubbleOutlined(name: "Goj", text: cheer ?? store.idleLine)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(width: 130)
                .pinned(at: CGPoint(x: 562 * s, y: 458 * s), alignment: .bottomTrailing)
                .allowsHitTesting(false)
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: cheer ?? store.idleLine)
        }
        .frame(width: m.roomW, height: m.roomH, alignment: .topLeading)
    }

    private func goj(_ s: CGFloat) -> some View {
        let r = layout.goj.frame.scaled(s)
        let name = cheering ? (layout.goj.images["cheer"] ?? "GojCheer")
                 : blinking ? (layout.goj.images["blink"] ?? "GojBlink")
                 : (layout.goj.images["idle"] ?? "GojIdle")
        return Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: r.width, height: r.height)
            .scaleEffect(x: breathing ? 1.012 : 1, y: breathing ? 0.982 : 1, anchor: .bottom)
            .scaleEffect(cheering ? 1.05 : 1, anchor: .bottom)
            .offset(y: cheering ? -18 * s : 0)
            .offset(x: r.minX, y: r.minY)
            .allowsHitTesting(false)
            .accessibilityLabel(cheering ? "Goj, cheering" : "Goj")
    }

    private func hint(for obj: RoomLayout.Object) -> String {
        switch RoomAction(rawValue: obj.action) {
        case .openTaskDrawer: return "Opens today's tiny things"
        case .focus: return "Opens Focus"
        case .quests: return "Opens Quests"
        case .closet: return "Opens Goj's closet"
        case .moodCheck: return "Check in with your mood"
        case .breathe: return "A short breathing break"
        case .windDown: return "Your wind-down list"
        case .brainDump: return "Write down what's on your mind"
        case nil: return ""
        }
    }

    // MARK: Edge arrows

    @ViewBuilder
    private func arrows(_ m: Metrics) -> some View {
        let y = m.roomTop + m.roomH * 0.38
        if offset > 4 {
            EdgeArrow(left: true) { scroll(to: max(0, offset - m.screenW)) }
                .position(x: 8 + 22, y: y)
                .transition(.opacity)
        }
        if offset < m.maxOffset - 4 {
            EdgeArrow(left: false) { scroll(to: min(m.maxOffset, offset + m.screenW)) }
                .position(x: m.screenW - 8 - 22, y: y)
                .transition(.opacity)
        }
    }

    // MARK: Drawer

    private func drawerHeight(_ m: Metrics) -> CGFloat {
        // Leaves the top bar and the top of the room in view, like the mockup.
        m.screenH - max(m.safeTop + 230, m.screenH * 0.34)
    }

    private func dimFraction(_ m: Metrics) -> CGFloat {
        max(0, 1 - drawerDrag / max(1, drawerHeight(m)))
    }

    private var openDrag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { v in pillDrag = min(0, v.translation.height) }
            .onEnded { v in
                pillDrag = 0
                if v.translation.height < -24 || v.predictedEndTranslation.height < -120 { openDrawer() }
            }
    }

    private func openDrawer() {
        Haptics.tap()
        drawerDrag = 0
        nav.drawerOpen = true
    }

    private func closeDrawer() {
        nav.drawerOpen = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { drawerDrag = 0 }
    }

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

    private func scroll(to x: CGFloat) {
        withAnimation(.easeInOut(duration: 0.45)) { anchor = anchorID(x) }
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                Haptics.tap()
                showRoomList = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Theme.accent))
                        .accessibilityHidden(true)
                    Text(HouseRoom.bedroom.rawValue)
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    HStack(spacing: 5) {
                        ForEach(HouseRoom.allCases, id: \.self) { room in
                            Circle()
                                .fill(room == .bedroom ? Theme.link : Theme.tabOff.opacity(0.45))
                                .frame(width: 7, height: 7)
                        }
                    }
                    .padding(.leading, 2)
                }
                .padding(.leading, 7)
                .padding(.trailing, 14)
                .frame(height: 46)
                .glassPill()
            }
            .buttonStyle(PressScale())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bedroom. \(HouseRoom.allCases.filter { !$0.unlocked }.count) more rooms locked")
            .accessibilityHint("Lists everything in the room")
            .accessibilityAddTraits(.isButton)

            Spacer(minLength: 4)

            statPill(icon: "glossy-star", value: store.streak)
                .accessibilityLabel(store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")

            statPill(icon: "glossy-paw", value: store.paws)
                .accessibilityLabel("\(store.paws) paws")
                .overlay(alignment: .bottomTrailing) {
                    if showPaws {
                        PawsBadge(amount: store.pawsPerHabit)
                            .fixedSize()
                            .offset(y: 48)
                            .transition(.asymmetric(insertion: .scale(scale: 0.4).combined(with: .opacity),
                                                    removal: .move(edge: .top).combined(with: .opacity)))
                    }
                }
        }
    }

    private func statPill(icon: String, value: Int) -> some View {
        HStack(spacing: 7) {
            GlossyIcon(name: icon, size: 24)
            Text("\(value)")
                .font(Theme.font(17, .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: value)
        }
        .padding(.horizontal, 14)
        .frame(minWidth: 44)
        .frame(height: 46)
        .glassPill()
        .accessibilityElement(children: .ignore)
    }

    // MARK: Drawer pill (closed drawer)

    /// Closed drawer: a white card above the tab bar with a paw tile, the title, one dot per habit and an up chevron.
    private var drawerPill: some View {
        let batch = store.currentBatch
        let left = batch.filter { !$0.isDoneToday }.count
        let title = batch.isEmpty ? "Add a tiny thing" : "\(batch.count) tiny \(batch.count == 1 ? "thing" : "things")"
        return Button {
            openDrawer()
        } label: {
            HStack(spacing: 14) {
                GlossyIcon(name: "glossy-paw", size: 28)
                    .frame(width: 42, height: 42)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(LinearGradient(colors: [Theme.tabTile, Theme.skyWash], startPoint: .top, endPoint: .bottom))
                    )
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(Theme.font(19, .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if !batch.isEmpty {
                        HStack(spacing: 5) {
                            ForEach(batch) { h in
                                Circle()
                                    .fill(h.isDoneToday ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.secondaryFill))
                                    .frame(width: 9, height: 9)
                            }
                        }
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.up")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Theme.link)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Theme.rowFill))
            }
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .frame(height: 64)
            .card(radius: 26)
            .padding(.horizontal, 18)
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(batch.isEmpty ? "Add a tiny thing" : "\(title), \(left) left. Open")
    }

    // MARK: Actions

    private func tap(_ obj: RoomLayout.Object) {
        Haptics.tap()
        withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { squished = obj.id }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { squished = nil }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { run(obj.action) }
    }

    private func run(_ action: String) {
        switch RoomAction(rawValue: action) {
        case .openTaskDrawer: openDrawer()
        case .focus: nav.go(.focus)
        case .quests: nav.go(.quests)
        case .closet: sheet = .closet
        case .moodCheck: sheet = .mood
        case .breathe: sheet = .breathe
        case .windDown: sheet = .windDown
        case .brainDump: sheet = .brainDump
        case nil: break
        }
    }

    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64.random(in: 2_800_000_000...5_200_000_000))
            guard !cheering else { continue }
            blinking = true
            try? await Task.sleep(nanoseconds: 150_000_000)
            blinking = false
        }
    }

    // MARK: Ticking + celebration (called by the task drawer)

    func celebrate(bigger: Bool) {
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

// MARK: - Pieces

/// Everything in the room as a plain list: the quick way to reach objects with VoiceOver, without swiping the room.
struct RoomListSheet: View {
    var objects: [RoomLayout.Object]
    var onPick: (RoomLayout.Object) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("In the bedroom")
                    .font(Theme.font(24, .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                CloseButton { dismiss() }
            }
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(objects) { obj in
                        Button { onPick(obj) } label: {
                            HStack(spacing: 12) {
                                GlossyIcon(name: obj.icon, size: 26)
                                    .accessibilityHidden(true)
                                Text(obj.label)
                                    .font(Theme.font(17, .bold))
                                    .foregroundStyle(Theme.ink)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(Theme.muted)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 54)
                            .rowFill(radius: 20)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(obj.label)
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .padding(20)
        .background(Color.white.ignoresSafeArea())
    }
}

/// Small glass label over a room object: glossy icon and name. Squishes when tapped.
struct RoomTag: View {
    var icon: String
    var label: String
    var squished: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(icon).resizable().scaledToFit().frame(width: 20, height: 20)
                Text(label)
                    .font(Theme.font(14, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
            }
            .padding(.leading, 9)
            .padding(.trailing, 12)
            .frame(height: 30)
            .glassPill()
            .scaleEffect(x: squished ? 1.08 : 1, y: squished ? 0.86 : 1, anchor: .bottom)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Round outlined arrow at the screen edge: scrolls one screen.
struct EdgeArrow: View {
    var left: Bool
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: left ? "chevron.left" : "chevron.right")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Theme.link)
                .frame(width: 36, height: 36)
                .glass(Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(left ? "Look left in the room" : "Look right in the room")
    }
}

/// Outlined speech bubble with a sharp bottom-right corner that points at Goj.
struct SpeechBubbleOutlined: View {
    var name: String
    var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name.uppercased()).font(Theme.font(12, .heavy)).tracking(0.6).foregroundStyle(Theme.sky)
            Text(text)
                .font(Theme.font(15, .bold))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .id(text)
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottomTrailing)))
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                TailBubbleShape().fill(Color.white)
                    .shadow(color: Theme.softShadow.opacity(1.6), radius: 12, x: 0, y: 5)
            }
        )
        .accessibilityElement(children: .combine)
    }
}

/// Rounded rectangle with a small bottom-right corner.
struct TailBubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let big: CGFloat = 20, small: CGFloat = 8
        var p = Path()
        p.move(to: CGPoint(x: r.minX + big, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - big, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + big), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - small))
        p.addQuadCurve(to: CGPoint(x: r.maxX - small, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + big, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - big), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + big))
        p.addQuadCurve(to: CGPoint(x: r.minX + big, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.closeSubpath()
        return p
    }
}

/// Continues the room's floor under the tab bar by repeating the bottom band of the room art.
struct RoomFloorFill: View {
    var image: String
    var roomHeight: CGFloat     // room height in room points
    var scale: CGFloat
    var height: CGFloat

    private static let bandPoints: CGFloat = 39   // about one row of floorboards
    private static var cache: [String: UIImage] = [:]

    var body: some View {
        let bandH = Self.bandPoints * scale
        VStack(spacing: 0) {
            if let band = Self.band(of: image), bandH > 0 {
                ForEach(0..<max(1, Int((height / bandH).rounded(.up))), id: \.self) { _ in
                    Image(uiImage: band).resizable().frame(height: bandH)
                }
            }
        }
        .frame(height: height, alignment: .top)
    }

    private static func band(of name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        guard let ui = UIImage(named: name), let cg = ui.cgImage else { return nil }
        let px = Int(bandPoints * ui.scale)
        guard let cut = cg.cropping(to: CGRect(x: 0, y: cg.height - px, width: cg.width, height: px)) else { return nil }
        let img = UIImage(cgImage: cut, scale: ui.scale, orientation: .up)
        cache[name] = img
        return img
    }
}

extension View {
    /// Places this view (at its own size) so that its `alignment` point sits at `point` in the parent.
    func pinned(at point: CGPoint, alignment: Alignment = .center) -> some View {
        Color.clear
            .frame(width: 0, height: 0)
            .overlay(alignment: alignment) { self.fixedSize(horizontal: true, vertical: true) }
            .position(point)
    }
}
