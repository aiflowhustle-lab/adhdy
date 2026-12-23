import SwiftUI

struct AddHabitView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var icon = "icon-water"
    @State private var time: TimeOfDay = .morning
    @State private var repeatRule: RepeatRule = .daily
    @State private var weekdays: Set<Int> = []
    @State private var timesAWeek = 3
    @State private var split = false
    @State private var steps: [String] = ["", ""]
    @State private var duration = ""
    @State private var remind = false
    @State private var remindMinutes = 9 * 60
    @State private var remindBlocked = false
    @FocusState private var titleFocused: Bool

    /// The habit being changed; nil when adding a new one.
    private let editing: Habit?
    /// Opens Quests for a surprise task; nil where the sheet is not opened from Home.
    private var onSpin: (() -> Void)? = nil
    /// Runs after a new habit is added (Mei's jar removes the note it came from).
    private var onSaved: (() -> Void)? = nil
    /// From Home: `add` saves the goal and opens a place for it, `place` says where that is, and
    /// `landed` runs when its card has flown there.
    struct Home {
        var add: (Habit) -> Void
        var place: (Habit) -> (at: CGPoint, spot: GoalSpot)?
        var landed: (Habit) -> Void
    }
    private var home: Home? = nil
    @State private var confirmDelete = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var box = FrameBox()
    @State private var leaving: (habit: Habit, from: CGRect)?
    @State private var flight: GoalFlight?
    @State private var flown = false            // nothing is left on this page: it slides away unseen
    @State private var iconFlights: [ShopFlight] = []
    @State private var iconBeat = 0
    @State private var addBeat = 0

    /// Brain tools' "Task feels huge" opens this with Split it up already on.
    init(startSplit: Bool = false, onSpin: (() -> Void)? = nil,
         home: Home? = nil) {
        editing = nil
        self.onSpin = onSpin
        self.home = home
        _split = State(initialValue: startSplit)
    }

    /// A new habit with its words already typed in (from a note in Mei's jar, 2026-12-15).
    init(prefill text: String, onSaved: @escaping () -> Void) {
        editing = nil
        self.onSaved = onSaved
        _title = State(initialValue: String(text.prefix(60)))
    }

    /// Opens the same form filled in with a habit, to change or delete it.
    init(editing habit: Habit) {
        editing = habit
        _title = State(initialValue: habit.title)
        _icon = State(initialValue: habit.icon)
        _time = State(initialValue: habit.time)
        _repeatRule = State(initialValue: habit.repeatRule)
        _weekdays = State(initialValue: Set(habit.weekdays ?? []))
        _timesAWeek = State(initialValue: habit.weeklyGoal)
        _duration = State(initialValue: habit.duration)
        _remind = State(initialValue: habit.remindAt != nil)
        _remindMinutes = State(initialValue: habit.remindAt ?? 9 * 60)
        _split = State(initialValue: !habit.steps.isEmpty)
        _steps = State(initialValue: habit.steps.count >= 2 ? habit.steps : habit.steps + Array(repeating: "", count: 2 - habit.steps.count))
    }

    private struct IconChoice: Identifiable {
        let icon: String
        let tile: UInt32
        var id: String { icon }
    }

    private let iconChoices: [IconChoice] = [
        IconChoice(icon: "icon-water", tile: 0xDDF2FD), IconChoice(icon: "icon-curtains", tile: 0xFFF2D2),
        IconChoice(icon: "icon-stretch", tile: 0xEEE8FC), IconChoice(icon: "icon-pills", tile: 0xE0F7EE),
        IconChoice(icon: "icon-sneaker", tile: 0xFFE7E1), IconChoice(icon: "icon-phone", tile: 0xE3E6FB),
        IconChoice(icon: "icon-notebook", tile: 0xEEE8FC), IconChoice(icon: "icon-heart", tile: 0xFFE6EE),
    ]

    private struct Idea: Identifiable {
        let id = UUID()
        let title: String, duration: String, icon: String, tile: UInt32
    }

    /// Mei's ideas by area of life (owner, 2026-12-15, replaces four word chips): each area is a card
    /// with Mei acting it out, built from Home's parts and the closet's clothes. Four tiny ideas each.
    private enum IdeaGroup: String, CaseIterable, Identifiable {
        case easy = "Easy wins", sleep = "Sleep", food = "Food", move = "Move"
        case tidy = "Tidy", calm = "Calm", people = "People", focus = "Focus"
        var id: String { rawValue }

        var act: GojHomeRig.Act {
            switch self {
            case .easy: return .cheer(0)
            case .sleep: return .sleep
            case .food: return .proud
            case .move: return .stretch
            case .tidy: return .point
            case .calm: return .rest
            case .people: return .wave
            case .focus: return .stand
            }
        }
        var eyes: GojHomeRig.Eyes {
            switch self {
            case .easy: return .sparkle
            case .sleep, .calm: return .closed
            case .food, .people: return .happy
            case .move: return .squint
            case .tidy: return .open
            case .focus: return .down
            }
        }
        var wear: [String] {
            switch self {
            case .sleep: return ["WearSleepCap"]
            case .food: return ["WearChefHat"]
            case .tidy: return ["WearBandana"]
            case .focus: return ["WearHeadphones"]
            default: return []
            }
        }
        var tile: Color {
            switch self {
            case .easy: return Color(hex: 0xFFF2D2)
            case .sleep: return Color(hex: 0xE3E6FB)
            case .food: return Color(hex: 0xFFE7E1)
            case .move: return Color(hex: 0xE0F7EE)
            case .tidy: return Color(hex: 0xDDF2FD)
            case .calm: return Color(hex: 0xEEE8FC)
            case .people: return Color(hex: 0xFFE6EE)
            case .focus: return Color(hex: 0xE2ECFF)
            }
        }
    }

    private let ideaGroups: [IdeaGroup: [Idea]] = [
        .easy: [
            Idea(title: "Drink a glass of water", duration: "1 min", icon: "icon-water", tile: 0xDDF2FD),
            Idea(title: "Open the curtains", duration: "30 sec", icon: "icon-curtains", tile: 0xFFF2D2),
            Idea(title: "Put one thing back", duration: "30 sec", icon: "icon-boxes", tile: 0xFFF2D2),
            Idea(title: "Take my meds", duration: "1 min", icon: "icon-pills", tile: 0xE0F7EE),
        ],
        .sleep: [
            Idea(title: "Phone on the charger", duration: "10 sec", icon: "icon-phone", tile: 0xE3E6FB),
            Idea(title: "Dim the lights", duration: "10 sec", icon: "icon-moon", tile: 0xE3E6FB),
            Idea(title: "Put pyjamas on early", duration: "2 min", icon: "icon-sleepcap", tile: 0xEEE8FC),
            Idea(title: "Write tomorrow's one thing", duration: "1 min", icon: "icon-notebook", tile: 0xEEE8FC),
        ],
        .food: [
            Idea(title: "Eat something small", duration: "5 min", icon: "icon-chefhat", tile: 0xFFE7E1),
            Idea(title: "Put a snack where I can see it", duration: "1 min", icon: "icon-star", tile: 0xFFF2D2),
            Idea(title: "Fill my water bottle", duration: "1 min", icon: "icon-water", tile: 0xDDF2FD),
            Idea(title: "Pick what's for dinner", duration: "2 min", icon: "icon-clock", tile: 0xFFE7E1),
        ],
        .move: [
            Idea(title: "Stretch for 1 minute", duration: "1 min", icon: "icon-stretch", tile: 0xEEE8FC),
            Idea(title: "Walk to the mailbox", duration: "5 min", icon: "icon-sneaker", tile: 0xFFE7E1),
            Idea(title: "Step outside for air", duration: "2 min", icon: "icon-wind", tile: 0xDDF2FD),
            Idea(title: "Dance to one song", duration: "3 min", icon: "icon-headphones", tile: 0xEEE8FC),
        ],
        .tidy: [
            Idea(title: "Clear one surface", duration: "2 min", icon: "icon-home", tile: 0xE3E6FB),
            Idea(title: "Take out the trash", duration: "3 min", icon: "icon-boxes", tile: 0xFFF2D2),
            Idea(title: "Water one plant", duration: "1 min", icon: "icon-rain", tile: 0xDDF2FD),
            Idea(title: "Put my keys in the bowl", duration: "10 sec", icon: "icon-star", tile: 0xFFF2D2),
        ],
        .calm: [
            Idea(title: "Three slow breaths", duration: "30 sec", icon: "icon-wind", tile: 0xDDF2FD),
            Idea(title: "Brain dump for 2 min", duration: "2 min", icon: "icon-notebook", tile: 0xEFE8FB),
            Idea(title: "Headphones on, one song", duration: "3 min", icon: "icon-headphones", tile: 0xEEE8FC),
            Idea(title: "Look out of the window", duration: "1 min", icon: "icon-cloudsun", tile: 0xDDF2FD),
        ],
        .people: [
            Idea(title: "Reply to one text", duration: "1 min", icon: "icon-phone", tile: 0xE3E6FB),
            Idea(title: "Text someone I like", duration: "1 min", icon: "icon-heart", tile: 0xFFE6EE),
            Idea(title: "Say thanks to someone", duration: "1 min", icon: "icon-heart", tile: 0xFFE6EE),
            Idea(title: "Send a friend a meme", duration: "1 min", icon: "icon-star", tile: 0xFFF2D2),
        ],
        .focus: [
            Idea(title: "Start one task for 2 minutes", duration: "2 min", icon: "icon-bolt", tile: 0xFFF2D2),
            Idea(title: "Phone in another room", duration: "10 sec", icon: "icon-phone", tile: 0xE3E6FB),
            Idea(title: "Open the thing I'm avoiding", duration: "1 min", icon: "icon-telescope", tile: 0xDDF2FD),
            Idea(title: "Pick today's one thing", duration: "1 min", icon: "icon-map", tile: 0xE0F7EE),
        ],
    ]
    private var ideas: [Idea] { ideaGroups.values.flatMap { $0 } }

    @State private var group: IdeaGroup = .easy
    @State private var open: Row? = nil
    @State private var showIcons = false
    @State private var pickedTile: UInt32?
    private enum Row { case icon, when, often }

    private var trimmed: String { title.trimmingCharacters(in: .whitespaces) }
    private var tileFor: UInt32 {
        pickedTile ?? iconChoices.first(where: { $0.icon == icon })?.tile ?? ideas.first(where: { $0.icon == icon })?.tile ?? 0xDDF2FD
    }

    var body: some View {
        ScrollViewReader { page in form(page) }
            .overlay(alignment: .top) { StatusBarCover().opacity(leaving == nil ? 1 : 0) }      // the card never runs under the clock
            .background(
                LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                    .opacity(leaving == nil ? 1 : 0)
            )
            .overlay {
                GeometryReader { g in
                    let zero = g.frame(in: .global).origin
                    ForEach(iconFlights) { ShopFlightView(flight: $0) }
                        .offset(x: -zero.x, y: -zero.y)
                }
                .allowsHitTesting(false)
            }
            .overlay {
                if flown {
                    EmptyView()
                } else if let flight {
                    GoalFlightView(flight: flight)
                } else if let leaving {
                    GoalGather(habit: leaving.habit, from: leaving.from).transition(.identity)
                }
            }
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(34)
            .fullScreenCover(isPresented: $showIcons) {
                IconPickerView(current: icon) { picked, tile in
                    icon = picked
                    pickedTile = tile
                    iconBeat += 1
                }
            }
            .onChange(of: trimmed.isEmpty) { if !trimmed.isEmpty { addBeat += 1 } }
            #if DEBUG
            .onReceive(NotificationCenter.default.publisher(for: Self.filmTap)) { film($0.object as? Int ?? 0) }
            #endif
    }

    #if DEBUG
    static let filmTap = Notification.Name("goj.film.goal")
    /// `-debug.play goal`: 1 picks another area, 2 an idea, 3 taps "Add".
    private func film(_ step: Int) {
        switch step {
        case 1: withAnimation(.easeInOut(duration: 0.2)) { group = .move }
        case 2:
            if let idea = ideaGroups[group]?[1] { pick(idea, page: nil) }
            switch UserDefaults.standard.string(forKey: "debug.goalFor") {
            case "later": time = .evening
            case "otherday": repeatRule = .days; weekdays = [Calendar.current.component(.weekday, from: Date()) % 7 + 1]
            default: break
            }
        default: save()
        }
    }
    #endif

    /// An idea's icon hops from its row onto the card. When the card is scrolled away the page goes
    /// back up to it instead, so you always see what the tap did.
    private func pick(_ idea: Idea, page: ScrollViewProxy?) {
        Haptics.tap()
        titleFocused = false
        let away = (box["card"]?.minY ?? 0) < 30
        if away { withAnimation(.easeInOut(duration: 0.35)) { page?.scrollTo("top", anchor: .top) } }
        func fill() {
            title = idea.title
            icon = idea.icon
            pickedTile = idea.tile
            duration = idea.duration
            iconBeat += 1
        }
        guard !reduceMotion, !away, let from = box[idea.title], let to = box["icon"] else { return fill() }
        let flight = ShopFlight(image: idea.icon, from: CGPoint(x: from.minX + 35, y: from.midY),
                                to: CGPoint(x: to.midX, y: to.midY), size: 34, endScale: 1.1, duration: 0.42)
        iconFlights.append(flight)
        DispatchQueue.main.asyncAfter(deadline: .now() + flight.duration) {
            iconFlights.removeAll { $0.id == flight.id }
            fill()
            Haptics.tap()
        }
    }

    private func form(_ page: ScrollViewProxy) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header.padding(.bottom, 16)
                    .id("top")
                    .opacity(leaving == nil ? 1 : 0)
                goalCard
                    .remembers("card", in: box)
                    .opacity(leaving == nil ? 1 : 0)
                    .animation(nil, value: leaving == nil)      // `GoalGather` takes its place at once

                if editing != nil {
                    Button {
                        Haptics.tap()
                        confirmDelete = true
                    } label: {
                        Text("Delete this goal")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Capsule(style: .continuous).fill(Theme.pill))
                    }
                    .buttonStyle(PressScale())
                    .padding(.top, 16)
                    .confirmationDialog("Delete this goal?", isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button("Delete", role: .destructive) {
                            if let editing { store.delete(editing) }
                            dismiss()
                        }
                        Button("Keep it", role: .cancel) {}
                    } message: {
                        Text("Your paws and streak stay.")
                    }
                } else {
                    ideasSection(page).padding(.top, 22)
                        .opacity(leaving == nil ? 1 : 0)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .allowsHitTesting(leaving == nil)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(editing == nil ? "New goal" : "Edit goal")
                    .font(Theme.font(30, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Keep it tiny. One small thing.")
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.pill))
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Close")
        }
    }

    /// The one white card: the icon, the words, and three quiet rows that open in place.
    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 0) {
          HStack(alignment: .top) {
            Button {
                Haptics.tap()
                titleFocused = false
                showIcons = true
            } label: {
                IconTile(icon: icon, tile: Color(hex: tileFor), size: 60)
                    .remembers("icon", in: box)
                    .modifier(GoalPop(beat: iconBeat))
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "pencil")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(Theme.action)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(Theme.periWash))
                            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                            .offset(x: 5, y: 5)
                    }
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Change the icon")
            Spacer(minLength: 0)
            addButton.modifier(GoalPop(beat: addBeat))
          }

            TextField("One tiny thing...", text: $title, axis: .vertical)
                .font(Theme.font(24, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1...2)
                .focused($titleFocused)
                .submitLabel(.done)
                .onChange(of: title) { _, new in
                    if new.contains("\n") { title = new.replacingOccurrences(of: "\n", with: ""); titleFocused = false }
                }
                .frame(minHeight: 44)
                .padding(.top, 12)
                .padding(.bottom, 8)

            quietRow(.when, icon: "clock.fill", text: time.rawValue) {
                FlowLayout(spacing: 8) {
                    ForEach([TimeOfDay.morning, .afternoon, .evening, .anytime]) { t in
                        periPill(t.rawValue, selected: time == t) {
                            Haptics.tap()
                            time = t
                        }
                    }
                }
            }
            quietRow(.often, icon: "repeat", text: Habit.repeatText(repeatRule, days: Array(weekdays), times: timesAWeek)) {
                FlowLayout(spacing: 8) {
                    ForEach(RepeatRule.allCases) { r in
                        periPill(r.rawValue, selected: repeatRule == r) {
                            Haptics.tap()
                            // Picking days starts with today's, so there is always one.
                            if r == .days, weekdays.isEmpty { weekdays = [Calendar.current.component(.weekday, from: Date())] }
                            withAnimation(.easeInOut(duration: 0.2)) { repeatRule = r }
                        }
                    }
                }
                if repeatRule == .days { dayPicker }
                if repeatRule == .perWeek { timesPicker }
            }

            remindBox
            splitBox
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(.white)
                .shadow(color: Color(hex: 0x2F45A8, opacity: 0.22), radius: 16, x: 0, y: 8)
        )
    }

    /// The week as seven round buttons, Monday first. The last one picked stays picked.
    private var dayPicker: some View {
        HStack(spacing: 0) {
            ForEach(Habit.weekOrder, id: \.self) { d in
                let on = weekdays.contains(d)
                Button {
                    guard !(on && weekdays.count == 1) else { return }
                    Haptics.tap()
                    if on { weekdays.remove(d) } else { weekdays.insert(d) }
                } label: {
                    Text(Calendar.current.veryShortStandaloneWeekdaySymbols[d - 1])
                        .font(Theme.font(15, .heavy, scales: false))
                        .foregroundStyle(on ? .white : Theme.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(on ? Theme.action : Theme.periWash))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(Calendar.current.standaloneWeekdaySymbols[d - 1])
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .transition(.opacity)
    }

    private var timesPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
                ForEach(1...6, id: \.self) { n in
                    let on = timesAWeek == n
                    Button {
                        Haptics.tap()
                        timesAWeek = n
                    } label: {
                        Text("\(n)")
                            .font(Theme.font(16, .heavy, scales: false))
                            .foregroundStyle(on ? .white : Theme.ink)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(on ? Theme.action : Theme.periWash))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel(n == 1 ? "Once a week" : "\(n) times a week")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            Text("On any days you like.")
                .font(Theme.font(14, .bold))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .transition(.opacity)
    }

    /// All seven days picked is simply every day.
    private func setRepeat(_ habit: inout Habit) {
        habit.repeatRule = repeatRule == .days && weekdays.count == 7 ? .daily : repeatRule
        habit.weekdays = habit.repeatRule == .days ? weekdays.sorted() : nil
        habit.timesAWeek = habit.repeatRule == .perWeek ? timesAWeek : nil
    }

    /// A row that says what is picked and opens its choices under itself.
    private func quietRow<Choices: View>(_ row: Row, icon: String, text: String,
                                         @ViewBuilder choices: () -> Choices) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                Haptics.tap()
                titleFocused = false
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { open = open == row ? nil : row }
            } label: {
                HStack(spacing: 12) {
                    rowMark(icon)
                    Text(text)
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Theme.muted)
                        .rotationEffect(.degrees(open == row ? 180 : 0))
                }
                .frame(minHeight: 46)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows the choices")
            if open == row {
                choices().padding(.bottom, 6).transition(.opacity)
            }
        }
    }

    private func ideasSection(_ page: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("IDEAS FROM MEI")
                .font(Theme.font(13, .black))
                .kerning(1.2)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(IdeaGroup.allCases) { g in areaCard(g) }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()
            if let onSpin {
                Button {
                    Haptics.tap()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onSpin() }
                } label: {
                    HStack(spacing: 12) {
                        Image("tab-chores").resizable().scaledToFit().frame(width: 30, height: 30)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(Theme.periWash))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Can't pick?")
                                .font(Theme.font(13, .bold))
                                .foregroundStyle(Theme.muted)
                            Text("Let \(MeiName.shown) surprise you")
                                .font(Theme.font(17, .heavy))
                                .foregroundStyle(Theme.ink)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Theme.muted)
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 66)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white))
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("Can't pick? Let \(MeiName.shown) surprise you. Opens Quests.")
            }
            ForEach(Array((ideaGroups[group] ?? []).enumerated()), id: \.element.title) { n, idea in
                Button {
                    pick(idea, page: page)
                } label: {
                    HStack(spacing: 12) {
                        Image(idea.icon).resizable().frame(width: 34, height: 34)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(.white))
                        Text(idea.title)
                            .font(Theme.font(17, .heavy))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Text(idea.duration)
                            .font(Theme.font(13, .bold))
                            .foregroundStyle(Theme.ink)
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 66)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Theme.pill))
                }
                .buttonStyle(PressScale())
                .remembers(idea.title, in: box)
                .arrives(n, after: 0.03)            // again for every area picked
                .transition(.identity)
            }
        }
    }

    /// Mei moves only on the picked card: eight moving cats in a row would be a lot.
    private func areaCard(_ g: IdeaGroup) -> some View {
        let on = group == g
        return Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.2)) { group = g }
        } label: {
            VStack(spacing: 0) {
                GojHomeRig(eyes: g.eyes, act: g.act, wear: g.wear, moving: on)
                    .frame(width: 78, height: 83)
                    .compositingGroup()
                    .frame(width: 104, height: 96, alignment: .bottom)
                    .background(g.tile)
                Text(g.rawValue)
                    .font(Theme.font(14, .black))
                    .foregroundStyle(on ? .white : Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .frame(width: 104, height: 36)
                    .background(on ? Theme.action : .white)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(on ? Theme.action : .clear, lineWidth: 3))
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(g.rawValue)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func iconButton(_ choice: IconChoice) -> some View {
        let selected = icon == choice.icon
        return Button {
            Haptics.tap()
            icon = choice.icon
        } label: {
            IconTile(icon: choice.icon, tile: Color(hex: choice.tile), size: 52)
                .shadow(color: selected ? Theme.accentBottom.opacity(0.3) : .clear, radius: 8, x: 0, y: 5)
                .scaleEffect(selected ? 1.06 : 1)
                .overlay(alignment: .topTrailing) {
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Theme.accent))
                            .offset(x: 5, y: -5)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.icon.replacingOccurrences(of: "icon-", with: "") + " icon")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// In the card's corner, so nothing floats over Goj's ideas (owner, 2026-12-09: the first
    /// version's bottom button cut the list off and looked sloppy).
    private var addButton: some View {
        Button(action: save) {
            Text(editing == nil ? "Add" : "Save")
                .font(Theme.font(16, .black))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .frame(minHeight: 44)
                .background(Capsule(style: .continuous).fill(trimmed.isEmpty ? Color(hex: 0xC9D2F4) : Theme.action))
        }
        .buttonStyle(PressScale())
        .disabled(trimmed.isEmpty)
        .accessibilityLabel(editing == nil ? "Add goal" : "Save changes")
    }

    private func periPill(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(Theme.font(15, .heavy))
                .foregroundStyle(selected ? .white : Theme.ink)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Capsule().fill(selected ? Theme.action : Theme.periWash))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Every row in the card starts with the same mark: one colour, one size.
    private func rowMark(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(Theme.quietIcon)
            .frame(width: 36, height: 36)
            .background(Circle().fill(Theme.periWash))
            .accessibilityHidden(true)
    }

    private var remindTime: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: remindMinutes / 60, minute: remindMinutes % 60, second: 0, of: Date()) ?? Date() },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                remindMinutes = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
            }
        )
    }

    /// A reminder for this habit, off until asked for. Turning it on is when the system asks to allow
    /// notifications.
    private var remindBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(get: { remind }, set: { on in
                remindBlocked = false
                guard on else { withAnimation(.easeInOut) { remind = false }; return }
                GojReminders.askPermission { granted in
                    withAnimation(.easeInOut) { remind = granted; remindBlocked = !granted }
                }
            })) {
                HStack(spacing: 12) {
                    rowMark("bell.fill")
                    Text("Remind me").font(Theme.font(16, .heavy)).foregroundStyle(Theme.ink)
                }
            }
            .tint(Theme.action)
            .frame(minHeight: 46)

            if remind {
                HStack {
                    Text("One nudge at").font(Theme.font(15, .bold)).foregroundStyle(Theme.muted)
                    Spacer(minLength: 8)
                    DatePicker("Reminder time", selection: remindTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(Theme.action)
                }
                .padding(.leading, 48)
                .transition(.opacity)
            }
            if remindBlocked {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Text("Notifications are off for Mei. Open Settings")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.leading, 48)
            }
        }
    }

    private var splitBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $split.animation(.easeInOut)) {
                HStack(spacing: 12) {
                    rowMark("list.bullet")
                    Text("Split into tiny steps").font(Theme.font(16, .heavy)).foregroundStyle(Theme.ink)
                }
            }
            .tint(Theme.action)
            .frame(minHeight: 46)

            if split {
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 8) {
                        Text("\(i + 1)")
                            .font(Theme.font(13, .heavy, scales: false))
                            .foregroundStyle(Theme.action)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(Theme.periWash))
                            .accessibilityHidden(true)
                        TextField(i == 0 ? "First tiny step" : "Next step", text: $steps[i])
                            .font(Theme.font(15, .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.rowFill))
                            .accessibilityLabel("Step \(i + 1)")
                    }
                    .padding(.leading, 10)
                }
                if steps.count < 5 {
                    Button {
                        steps.append("")
                    } label: {
                        Label("Add a step", systemImage: "plus")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(Theme.action)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 10)
                }
            }
        }
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        if var changed = editing {
            changed.title = trimmed
            changed.duration = duration
            if changed.icon != icon { changed.icon = icon; changed.tileHex = tileFor }
            changed.time = time
            setRepeat(&changed)
            changed.steps = split ? steps.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } : []
            changed.remindAt = remind ? remindMinutes : nil
            store.update(changed)
            Haptics.success()
            dismiss()
            return
        }
        var habit = Habit(title: trimmed, duration: duration, icon: icon, tileHex: tileFor, time: time)
        setRepeat(&habit)
        if let idea = ideas.first(where: { $0.title == trimmed }) {
            habit.tileHex = idea.tile
        }
        if split {
            habit.steps = steps.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        habit.remindAt = remind ? remindMinutes : nil
        if let home {
            guard leaving == nil else { return }
            Haptics.success()
            home.add(habit)
            guard !reduceMotion, let from = box["card"] else { return dismiss() }
            titleFocused = false
            withAnimation(.easeOut(duration: 0.24)) { leaving = (habit, from) }
            DispatchQueue.main.asyncAfter(deadline: .now() + GoalGather.seconds) {
                func land() {
                    var quiet = Transaction()
                    quiet.disablesAnimations = true
                    withTransaction(quiet) { flown = true }
                    home.landed(habit)
                }
                guard let place = home.place(habit) else { return land() }
                flight = GoalFlight(habit: habit, from: CGPoint(x: from.midX, y: from.midY), to: place.at, spot: place.spot)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                    withAnimation(.linear(duration: GoalFlightView.seconds)) { flight?.gone = true }      // its curve is inside
                }
                // Home's page may still have been moving when the card left: steer to where it settled.
                for t in [0.14, 0.28, 0.42] {
                    DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                        guard let now = home.place(habit)?.at, let to = flight?.to, hypot(now.x - to.x, now.y - to.y) > 1 else { return }
                        withAnimation(.easeOut(duration: 0.16)) { flight?.to = now }
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.03 + GoalFlightView.seconds) { land() }
            }
            return
        }
        store.add(habit)
        Haptics.success()
        onSaved?()
        dismiss()
    }
}

/// A small bounce in place each time `beat` goes up.
struct GoalPop: ViewModifier {
    var beat: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 1.0, trigger: reduceMotion ? 0 : beat) { view, s in
            view.scaleEffect(s)
        } keyframes: { _ in
            CubicKeyframe(1.16, duration: 0.12)
            CubicKeyframe(0.95, duration: 0.12)
            SpringKeyframe(1, duration: 0.35, spring: .bouncy)
        }
    }
}

/// Rectangle with only the top corners rounded (iOS 16 friendly).
struct TopRoundedShape: Shape {
    var radius: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + radius))
        p.addQuadCurve(to: CGPoint(x: r.minX + radius, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - radius, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + radius), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Wraps chips onto new lines (iOS 16+).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    AddHabitView().environmentObject(HabitStore())
}
