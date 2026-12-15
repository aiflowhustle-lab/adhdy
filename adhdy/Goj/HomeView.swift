import StoreKit
import SwiftUI

/// Home, in the periwinkle style (owner, 2026-12-07): the white status card and Goj's scene on a bold
/// periwinkle page, then the day's title and the tiny things as calm, straight white cards grouped by
/// time of day, each with a chunky check that turns green and "+5 paws". "Add a goal" ends the list.
struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false
    @State private var editingHabit: Habit?
    @State private var showStreak = false
    @State private var showJourney = false
    @State private var showMore = false
    @State private var showAllGoals = false
    @State private var showCloset = false
    @State private var showSettings = false
    @State private var showJar = false
    @State private var showMood = false
    @State private var showFriends = false
    @State private var newFriend: Friend?
    @State private var showFocus = false
    @State private var focusHabit: Habit?
    @Environment(\.requestReview) private var requestReview
    /// Asked once, after the 7-day streak moment closes: a good day, never in the middle of a task.
    @AppStorage("goj.rating.asked") private var ratingAsked = false
    @State private var shortcut: HomeShortcut?
    /// The red dot on the Calendar chip shows until it's opened once.
    @AppStorage("goj.calendarSeen") private var calendarSeen = false

    // Goj and the celebration
    @State private var breathing = false
    @State private var cheering = false
    @State private var bounce = false
    @State private var cheer: String?
    @State private var confetti = 0
    @State private var shownPaws: Int?           // holds the old number until the "+5" lands
    @State private var flyers: [Flyer] = []
    @State private var buttonFrames: [UUID: CGRect] = [:]
    @State private var counterFrame: CGRect = .zero
    @State private var celebrationID = 0
    @State private var moment: GojMoment?
    @State private var recap: WeekRecap?
    @AppStorage("goj.moment.firstHabit") private var sawFirstHabit = false
    @State private var cheerFace: GojPet.Face = .cheer
    @State private var playID = 0
    @State private var playSteps: [(GojPet.Face, Double)] = []
    @State private var greetedDay = 0.0          // start of the day Goj last said hello in this run
    @AppStorage("goj.lastOpenDay") private var lastOpenDay = 0.0

    // Swing and jiggle: one start time per card / chain, so a new tap restarts instead of queueing.
    @State private var cardKicks: [UUID: Kick] = [:]
    @State private var chainKicks: [UUID: Kick] = [:]     // keyed by the card above the chain
    @State private var kickCounts: [String: Int] = [:]    // flips the direction on each trigger

    static let space = "home"

    @State private var dayPart = DayPart.now
    @State private var showSouvenirs = false
    /// Goj's place on Home (owner's eight pictures, 2026-12-09): the cloud room or the cloud island.
    @AppStorage(HomePlace.key) private var placeName = HomePlace.room.rawValue
    private var place: HomePlace { HomePlace(rawValue: placeName) ?? .room }
    @State private var scrolledHome = false

    private var cal: Calendar { Calendar.current }
    private var isToday: Bool { cal.isDateInToday(day) }
    private var isPast: Bool { day < cal.startOfDay(for: Date()) }

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    topSection
                    header
                    board
                        .padding(.horizontal, 20)
                }
                .frame(maxWidth: 560)                    // big phones and iPad keep a calm column
                .frame(maxWidth: .infinity)
                .padding(.bottom, 24)
                .background(alignment: .top) { HomePlaceArt(place: place, part: dayPart) }
                .background(GeometryReader { g in
                    Color.clear.preference(key: HomeScroll.self, value: g.frame(in: .named(Self.space)).minY)
                })
            }
        }
        .coordinateSpace(name: Self.space)
        .onPreferenceChange(HomeScroll.self) { y in
            let moved = y < 40          // the content starts at the safe area's top (47 to 62 pt)
            if moved != scrolledHome { scrolledHome = moved }
        }
        .background(HomeBackground(top: place.top(dayPart)).ignoresSafeArea())
        // The picture runs up under the clock, so the cover only comes in once the page is scrolled.
        .overlay(alignment: .top) {
            StatusBarCover(top: place.top(dayPart))
                .opacity(scrolledHome ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: scrolledHome)
        }
        .overlay { flyerLayer }
        .onPreferenceChange(PawButtonFrames.self) { buttonFrames = $0 }
        .onPreferenceChange(CounterFrame.self) { counterFrame = $0 }
        .fullScreenCover(isPresented: $showAdd) {
            // "Can't pick?" closes the sheet and opens Quests (the wheel or the Lucky Paw card).
            AddHabitView(onSpin: { nav.go(.wheel) }).environmentObject(store)
        }
        .fullScreenCover(isPresented: $showAllGoals) { AllGoalsView().environmentObject(store) }
        .fullScreenCover(item: $editingHabit) { AddHabitView(editing: $0).environmentObject(store) }
        .fullScreenCover(isPresented: $showStreak) { StreakView().environmentObject(store) }
        .fullScreenCover(isPresented: $showJourney) { JourneyView().environmentObject(store) }
        .sheet(isPresented: $showSouvenirs) { SouvenirShelfView().environmentObject(store) }
        .fullScreenCover(isPresented: $showCloset) { ClosetView().environmentObject(store) }
        .fullScreenCover(isPresented: $showSettings) { SettingsView().environmentObject(store) }
        .fullScreenCover(isPresented: $showJar) { MeiJarView().environmentObject(store) }
        .fullScreenCover(isPresented: $showMood) { MoodCheckInView(go: { nav.go($0) }).environmentObject(store) }
        .fullScreenCover(isPresented: $showFriends) { FriendsView().environmentObject(store) }
        .fullScreenCover(item: $newFriend) { f in
            FriendMomentView(friend: f) { store.greeted(f); newFriend = nil }
        }
        .fullScreenCover(isPresented: $showFocus) { SitWithMeiView(startWith: focusHabit).environmentObject(store) }
        .onReceive(NotificationCenter.default.publisher(for: .openMeiJar)) { _ in showJar = true }
        .sheet(item: $shortcut) { item in
            switch item {
            case .calendar:
                DayPickerSheet(day: $day)
                    .presentationDetents([.large])
                    .presentationCornerRadius(34)
            case .closet: ClosetView().environmentObject(store)
            }
        }
        .fullScreenCover(item: $recap) { WeekRecapView(recap: $0) }
        .fullScreenCover(item: $moment) { m in
            GojMomentView(moment: m, openGift: { store.openGifts() }, done: {
                moment = nil
                if case .streak(let days) = m, days >= 7 { askForRating() }
                welcomeFriend(after: 0.8)
            })
        }
        .onAppear {
            greet()
            offerRecap()
            welcomeFriend(after: 6)        // one who came with a tick made on the widget
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "debug.recap") { recap = store.weekSoFar }
            switch UserDefaults.standard.string(forKey: "debug.gojMoment") {
            case "first": moment = .firstHabit
            case "trip": moment = .trip(level: 2, stars: 20, levelName: "Curious cat", souvenir: Souvenir.all[0])
            case "gift": moment = .trip(level: 12, stars: 20, levelName: "Legend", souvenir: nil)
            case "streak7": moment = .streak(7)
            case "streak30": moment = .streak(30)
            case "hug": moment = .hug
            default: break
            }
            #endif
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { breathing = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            greet()
            offerRecap()
            withAnimation(.easeInOut(duration: 0.6)) { dayPart = .now }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            day = cal.startOfDay(for: Date())     // midnight: back to the new today
        }
        .onChange(of: store.currentBatch.map(\.id)) { showMore = false }
    }

    // MARK: Top: status card, scene

    private var topSection: some View {
        VStack(spacing: 0) {
            Button {
                Haptics.tap()
                showStreak = true
            } label: {
                // The week strip left Home on 2026-12-09 so Goj is the first thing on the page
                // (`WeekStrip` is kept in its file); the streak screen has the calendar.
                streakLabel
                    .padding(.leading, 22)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(CardPress(animate: !reduceMotion))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")
            .accessibilityHint("Opens your streak calendar")
            .accessibilityAddTraits(.isButton)
            .padding(.top, 6)                  // the streak stays at the top (owner, 2026-12-09)
            // The owner's menu icon at the top right opens Settings (2026-12-11).
            .overlay(alignment: .trailing) {
                Button {
                    Haptics.tap()
                    showSettings = true
                } label: {
                    Image("icon-menu")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 33, height: 33)   // bare on the wall; 28 first, then "a little bit" more (owner, 2026-12-11)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("Settings")
                .padding(.trailing, 14)
                .padding(.top, 6)
            }
            .zIndex(1)
            scene
                .frame(height: Self.sceneHeight)
                .padding(.top, Self.roomAir)   // upper wall or high sky, so Goj stands near the middle
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            levelBar
                .padding(.top, 8)                // on the plain floor, clear of the rug
                .padding(.bottom, 12)
            Text(cheer ?? line)
                .font(Theme.font(16, .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .id(cheer ?? line)
                .transition(.opacity)
                .accessibilityLabel("Mei says: \(cheer ?? line)")
                .padding(.bottom, 6)
        }
        .overlay {
            ConfettiBurst(trigger: confetti)
                .allowsHitTesting(false)
        }
    }

    /// "N day streak" above the week strip.
    private var streakLabel: some View {
        HStack(spacing: 6) {
            PawShape().fill(.white).frame(width: 15, height: 15)
            Text(store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")
                .font(Theme.font(14, .heavy, scales: false))
                .foregroundStyle(.white)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(.white.opacity(0.8))
        }
        .shadow(color: Color(hex: 0x2F45A8, opacity: 0.45), radius: 3, x: 0, y: 1)   // the room's pale wall
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")
        .accessibilityAddTraits(.isHeader)
    }

    /// Goj's level, under his feet (owner, 2026-12-08): a slim frosted bar with "Lv.N", the paws
    /// toward the next trip and the gift button at its end.
    private var levelBar: some View {
        let level = store.tripIndex + 1
        let value = shownPaws ?? store.paws
        let fraction = store.pawsPerTrip > 0 ? min(1, CGFloat(value) / CGFloat(store.pawsPerTrip)) : 0
        return HStack(spacing: 8) {
          // The bar opens Goj's journey: the same paws, as a walk on the map.
          Button {
            Haptics.tap()
            showJourney = true
          } label: {
            HStack(spacing: 8) {
                Text("Lv.\(level)")
                    .font(Theme.font(14, .black, scales: false))
                    .foregroundStyle(.white)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.3))
                        // Paws are the page's one warm colour: the bar fills in gold.
                        Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD27A), Theme.paw],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(10, g.size.width * fraction))
                            .opacity(fraction > 0 ? 1 : 0)
                    }
                }
                .frame(height: 14)
                HStack(spacing: 3) {
                    Text("\(value)/\(store.pawsPerTrip)")
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(value)))
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 15, height: 15)
                        .background(GeometryReader { p in
                            Color.clear.preference(key: CounterFrame.self, value: p.frame(in: .named(Self.space)))
                        })
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 40)                   // medium: was 32 tall in a 270 pt row (owner, 2026-12-11)
            .background(
                Capsule().fill(Color.white.opacity(0.18))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
            )
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)
            .frame(minHeight: 44)                // touch target
            .contentShape(Rectangle())
            .padding(.vertical, -2)
          }
          .buttonStyle(PressScale())
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("Level \(level). \(store.paws) of \(store.pawsPerTrip) paws to the next trip")
          .accessibilityHint("Opens Mei's journey")

            Button {
                Haptics.tap()
                if store.giftsReady > 0 {
                    moment = tripMoment()
                } else {
                    showCloset = true
                }
            } label: {
                // The owner's shopping bag (2026-12-11) when the button opens the closet; the gift
                // only while one waits to be opened.
                Image(store.giftsReady > 0 ? "icon-gift" : "icon-shop")
                    .resizable()
                    .scaledToFit()
                    .frame(width: store.giftsReady > 0 ? 21 : 26, height: store.giftsReady > 0 ? 21 : 26)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.92)))
                    .overlay(alignment: .topTrailing) {
                        if store.giftsReady > 0 {
                            Circle().fill(Theme.badge).frame(width: 8, height: 8).offset(x: 1, y: -1)
                        }
                    }
                    .padding(2)                     // 44 pt touch target
                    .contentShape(Rectangle())
                    .padding(-2)
            }
            .buttonStyle(PressScale())
            .accessibilityLabel(store.giftsReady > 0 ? "Open your gift" : "Shop: Mei's closet")
        }
        .frame(width: 330)
    }

    // MARK: Scene

    /// Goj on Home: 20% smaller than the first 175 x 185 (owner, 2026-12-08).
    static let gojSize = CGSize(width: 140, height: 148)
    static let sceneHeight: CGFloat = 172
    /// The room's upper wall (high shelf, skylight) or high sky above the streak label, so Goj stands
    /// near the middle of the screen and two habits show (owner's own pulled-down screenshot).
    static let roomAir: CGFloat = 146

    private var scene: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let sx = w / 390
            let sy = Self.sceneHeight / 214                // the scene was laid out 214 pt tall
            let floorY = 186 * sy - 4                    // feet clear the level bar tucked under the scene
            ZStack(alignment: .topLeading) {
                // A soft light behind Goj and a pale floor under his feet.
                // The glow, clouds and stars drawn in code left when the painted places came
                // (`SkyDrift` is kept below); the picture behind the page has its own sky.

                Ellipse()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: Self.gojSize.width * 0.86, height: 12)
                    .position(x: w / 2, y: floorY)

                // The flower pot left with the painted places (2026-12-09): it stood on top of the
                // room's window and the island's house, and both have their own flowers.

                // The newest souvenir stands at his other side; tapping it opens the shelf.
                if let latest = store.souvenirs.last {
                    Button {
                        Haptics.tap()
                        showSouvenirs = true
                    } label: {
                        VStack(spacing: 0) {
                            Image(latest.asset).resizable().scaledToFit().frame(width: 58, height: 58)
                            Ellipse().fill(Color.white.opacity(0.18)).frame(width: 46, height: 8).padding(.top, -5)
                        }
                        .frame(width: 64, height: 66)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .position(x: w - 30 * sx - 30, y: floorY - 27)
                    .accessibilityLabel("Souvenir shelf, \(store.souvenirs.count) of \(Souvenir.all.count)")
                }

                // A tiny friend visiting today (2026-12-15): on the floor at the side without the mood's
                // props, or in the air between the window and the lantern.
                if isToday, let friend = store.visitor {
                    FriendVisitor(friend: friend) { showFriends = true }
                        .position(x: w / 2 + (friend.spot == .floor && MeiMood.of().propsOnLeft ? 88 : -88),
                                  y: friend.spot == .air ? 44 : floorY - 18)
                        .id(friend.id)
                }

                // Mei's mood of the day: its props beside Mei (pack 25), today only, not at night.
                if isToday && !isNight && !store.today.isEmpty {
                    MoodProps(mood: MeiMood.of(), met: store.doneTodayCount > 0)
                        .frame(width: Self.gojSize.width, height: Self.gojSize.height)
                        .position(x: w / 2, y: floorY + 6 - Self.gojSize.height / 2)
                        .animation(.spring(response: 0.45, dampingFraction: 0.7), value: store.doneTodayCount > 0)
                }
                GojPet(cheering: cheering, cheerFace: cheerFace, playID: playID, playSteps: playSteps,
                       sleepy: isToday && isNight,
                       resting: isPast && store.status(of: day) == .rest,
                       nudge: isToday && store.currentBatch.contains { !$0.isDoneToday },
                       wearing: store.worn)
                    .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
                    .scaleEffect(x: 1, y: breathing && !cheering ? 1.02 : 1, anchor: .bottom)
                    .offset(y: bounce ? -18 : 0)
                    .frame(width: Self.gojSize.width, height: Self.gojSize.height)
                    .position(x: w / 2, y: floorY + 6 - Self.gojSize.height / 2)
            }
        }
    }

    // MARK: Goj notices the day

    private var isNight: Bool {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "debug.gojGreet") == "night" { return true }
        #endif
        let h = cal.component(.hour, from: Date())
        return h >= 22 || h < 5
    }

    private func play(_ steps: [(GojPet.Face, Double)]) {
        playSteps = steps
        playID += 1
    }

    /// Once a day, a moment after Home shows: a yawn and stretch in the morning, a wave later,
    /// open arms after two or more days away. At night he is asleep instead. Never guilt.
    /// Goj coming back from the trip that just finished (or whose gift is still waiting).
    private func tripMoment() -> GojMoment {
        .trip(level: store.tripIndex + 1, stars: store.giftsReady * store.starsPerTrip,
              levelName: MeFacts(store: store).levelName,
              souvenir: (1...Souvenir.all.count).contains(store.tripIndex) ? Souvenir.all[store.tripIndex - 1] : nil)
    }

    /// The week's recap, once, a moment after Home shows and only if nothing else is up.
    private func offerRecap() {
        guard store.recapDue != nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            guard isToday, moment == nil, recap == nil, !showStreak, shortcut == nil, !cheering,
                  let due = store.recapDue else { return }
            store.markRecapSeen(due)
            recap = due
        }
    }

    /// A new tiny friend gets its own small screen, after anything bigger has closed.
    private func welcomeFriend(after wait: Double) {
        guard store.friendToGreet != nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            guard isToday, moment == nil, recap == nil, newFriend == nil, shortcut == nil, !cheering,
                  !showAdd, !showStreak, !showJourney, !showAllGoals, !showCloset, !showSettings, !showJar,
                  !showMood, !showFriends, !showFocus, editingHabit == nil else { return }
            newFriend = store.friendToGreet
        }
    }

    private func greet() {
        let today = cal.startOfDay(for: Date())
        guard greetedDay != today.timeIntervalSinceReferenceDate else { return }
        greetedDay = today.timeIntervalSinceReferenceDate
        let last = lastOpenDay > 0 ? Date(timeIntervalSinceReferenceDate: lastOpenDay) : nil
        lastOpenDay = today.timeIntervalSinceReferenceDate
        var away = last.map { cal.dateComponents([.day], from: $0, to: today).day ?? 0 } ?? 1
        var morning = cal.component(.hour, from: Date()) < 11
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "debug.gojGreet") {
        case "back": away = 3
        case "week": away = 8
        case "morning": away = 1; morning = true
        case "hello": away = 1; morning = false
        default: break
        }
        #endif
        guard !isNight, away >= 1 else { return }

        var steps: [(GojPet.Face, Double)]
        let words: String
        if away >= 7 {
            // A week or more away: the hug gets its own screen.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { if isToday, moment == nil { moment = .hug } }
            return
        } else if away >= 2 {
            steps = [(.miss, 2.6)]; words = "You're back. Good to see you."
        } else if morning {
            steps = [(.yawn, 1.1), (.stretch, 1.2), (.wave, 1.3)]; words = "Morning. One thing."
        } else if store.doneTodayCount == 0, !store.today.isEmpty {
            let mood = MeiMood.of()
            steps = [(.wave, 1.0), (mood.face, 1.8)]; words = mood.ask
        } else {
            steps = [(.wave, 1.6)]; words = "Hey. Good to see you."
        }
        if store.giftsReady > 0 { steps.append((.surprised, 1.2)) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {      // after the opening screen has gone
            guard isToday, !cheering else { return }
            play(steps)
            celebrationID += 1
            let cid = celebrationID
            withAnimation(.easeInOut(duration: 0.25)) { cheer = words }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
            }
        }
    }

    // MARK: Goj's line

    private var line: String {
        if isToday { return store.idleLine }
        let list = store.habits(on: day)
        if isPast {
            if store.status(of: day) == .rest { return "Rest day. That still counts." }
            if list.contains(where: { store.isDone($0, on: day) }) { return "Look at that day. You showed up." }
            return "That day's done. No need to fix it."
        }
        return list.isEmpty ? "Nothing planned. Nice and open." : "Here's what's planned. No rush."
    }

    // MARK: The day's board

    private var dayTitle: String {
        if cal.isDateInToday(day) { return "Today" }
        if cal.isDateInYesterday(day) { return "Yesterday" }
        if cal.isDateInTomorrow(day) { return "Tomorrow" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f.string(from: day)
    }

    private var rows: [Habit] {
        if isToday { return store.currentBatch + (showMore ? store.waitingForLater : []) }
        return store.habits(on: day)
    }

    // MARK: Title

    private var header: some View {
        HStack(alignment: .center, spacing: 4) {
            Button {
                guard !isToday else { return }
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.25)) { day = cal.startOfDay(for: Date()) }
            } label: {
                Text(dayTitle)
                    .font(Theme.font(38, .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isToday ? "Today" : "\(dayTitle). Back to today")
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 8)

            // The mood check-in: Mei's face for today, or a quiet one with a dot until you pick.
            if isToday {
                Button {
                    Haptics.tap()
                    showMood = true
                } label: {
                    MoodFace(mood: store.moodToday ?? .okay, size: 34)
                        .saturation(store.moodToday == nil ? 0.15 : 1)
                        .offset(y: -1)
                        .overlay(alignment: .topTrailing) {
                            if store.moodToday == nil {
                                Circle().fill(Theme.badge).frame(width: 8, height: 8).offset(x: 1, y: 3)
                            }
                        }
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(store.moodToday.map { "Today's mood: \($0.rawValue). Change it" } ?? "Check in with your mood")
            }

            // Mei's jar (brain dump, 2026-12-15): the shelf's own star jar, with how many notes wait.
            Button {
                Haptics.tap()
                showJar = true
            } label: {
                Image("icon-jar").resizable().scaledToFit()
                    .frame(width: 24, height: 24)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                    .overlay(alignment: .topTrailing) {
                        if !store.brainDump.isEmpty {
                            Text("\(min(store.brainDump.count, 99))")
                                .font(Theme.font(10, .black, scales: false))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .frame(minWidth: 16, minHeight: 16)
                                .background(Capsule().fill(Theme.action))
                                .offset(x: 5, y: -4)
                        }
                    }
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .accessibilityLabel(store.brainDump.isEmpty ? "Mei's jar. Drop a thought in"
                                : "Mei's jar, \(store.brainDump.count) notes")

            Button {
                Haptics.tap()
                calendarSeen = true
                shortcut = .calendar
            } label: {
                CalendarGlyph()
                    .stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(width: 17, height: 17)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                .overlay(alignment: .topTrailing) {
                    if !calendarSeen {
                        Circle().fill(Theme.badge).frame(width: 8, height: 8).offset(x: -2, y: 1)
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Calendar. Pick a day")
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Cards

    private var board: some View {
        let later = isToday ? store.waitingForLater.count : 0
        return VStack(alignment: .leading, spacing: 10) {
            if rows.isEmpty {
                emptyState
            } else {
                chainList(rows)
            }

            if !isPast && !rows.isEmpty {
                addGoalRow.padding(.top, 6)
                if isToday && rows.contains(where: { !$0.isDoneToday }) { sitRow }
            }

            // Under everything (owner, 2026-12-09), so the three habits get the room: a quiet
            // frosted pill, not a white one between the cards and "Add a goal".
            if !store.habits.isEmpty {
              HStack(spacing: 10) {
               if later > 0 {
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showMore.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Text(showMore ? "Show less" : "\(later) more later")
                            .font(Theme.font(14, .heavy))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .heavy))
                            .rotationEffect(.degrees(showMore ? 180 : 0))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(Color.white.opacity(0.18)))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
               }
                // Every goal in one place: Home only shows three at a time.
                Button {
                    Haptics.tap()
                    showAllGoals = true
                } label: {
                    HStack(spacing: 6) {
                        Text("All goals").font(Theme.font(14, .heavy))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .heavy))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(Color.white.opacity(0.18)))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityHint("Shows every goal, to change, delete or reorder")
              }
              .frame(maxWidth: .infinity)
              .padding(.top, 2)
            }

        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: rows.map(\.id))
    }

    /// The tilt pattern from the design: -2°, 1.5°, -1.5°, 2°, then repeat.
    /// Straight since 2026-12-09 (owner vs Finch: a calmer list); the design's were -2, 1.5, -1.5, 2.
    static let tilts: [Double] = [0, 0, 0, 0]

    /// The chore chain: tilted cards hanging from each other by short white chains.
    private func chainList(_ list: [Habit]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.element.id) { i, habit in
                ChainCard(habit: habit,
                          done: store.isDone(habit, on: day),
                          editable: isToday,
                          tilt: Self.tilts[i % Self.tilts.count],
                          kick: cardKicks[habit.id]) {
                    kick(card: habit.id)
                    if i > 0 { kick(chain: list[i - 1].id) }
                    if i < list.count - 1 { kick(chain: habit.id) }
                    if isToday { tick(habit) } else { Haptics.tap() }
                }
                // Hold a card to change or delete it.
                .contextMenu {
                    if isToday && !habit.isDoneToday {
                        Button { focusHabit = habit; showFocus = true } label: { Label("Sit with Mei", systemImage: "timer") }
                    }
                    Button { editingHabit = habit } label: { Label("Edit", systemImage: "pencil") }
                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.delete(habit) }
                    } label: { Label("Delete", systemImage: "trash") }
                }
                .accessibilityAction(named: "Edit") { editingHabit = habit }
                .zIndex(2)
                if i < list.count - 1 {
                    ChainLinks(kick: chainKicks[habit.id],
                               label: "Shake the chain under \(habit.title)") {
                        Haptics.tap()
                        kick(chain: habit.id)
                        kick(card: habit.id)
                        kick(card: list[i + 1].id)
                    }
                    .zIndex(1)
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 6)
    }

    private func kick(card id: UUID) {
        guard !reduceMotion else { return }
        let k = nextKick("card-\(id)")
        cardKicks[id] = k
        DispatchQueue.main.asyncAfter(deadline: .now() + Keyframes.swingDuration + 0.05) {
            if cardKicks[id] == k { cardKicks[id] = nil }
        }
    }

    private func kick(chain id: UUID) {
        guard !reduceMotion else { return }
        let k = nextKick("chain-\(id)")
        chainKicks[id] = k
        DispatchQueue.main.asyncAfter(deadline: .now() + Keyframes.jiggleDuration + 0.05) {
            if chainKicks[id] == k { chainKicks[id] = nil }
        }
    }

    private func nextKick(_ key: String) -> Kick {
        let n = (kickCounts[key] ?? 0) + 1
        kickCounts[key] = n
        return Kick(start: Date(), sign: n % 2 == 1 ? 1 : -1)
    }

    /// Under "Add a goal": focus together (Sit with Mei, 2026-12-15).
    private var sitRow: some View {
        Button {
            Haptics.tap()
            focusHabit = nil
            showFocus = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "timer")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sit with Mei")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                    Text("Hard to start? Mei works beside you.")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periInset))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPress(animate: !reduceMotion))
        .accessibilityLabel("Sit with Mei. Focus together")
    }

    /// The last row of the list: a pressed-in row on the page that opens Quick add.
    private var addGoalRow: some View {
        Button {
            Haptics.tap()
            showAdd = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .accessibilityHidden(true)
                Text("Add a goal")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periInset))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPress(animate: !reduceMotion))
        .accessibilityLabel("Add a goal")
    }

    @ViewBuilder
    private var emptyState: some View {
        Group {
            if isPast {
                Text("Nothing was planned. That's fine.")
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                VStack(spacing: 12) {
                    Text("What's one tiny thing?")
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(Theme.ink)
                    Button("Add a goal") { showAdd = true }
                        .buttonStyle(PrimaryPill())
                }
                .padding(.vertical, 12)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
        .shadow(color: Theme.periShadow, radius: 12, x: 0, y: 6)
    }

    // MARK: Ticking + celebration

    private func tick(_ habit: Habit) {
        let wasDone = habit.isDoneToday
        let before = store.paws
        let totalBefore = store.tripIndex * store.pawsPerTrip + store.paws
        let streakBefore = store.streak
        let left = store.currentBatch.filter { !$0.isDoneToday }
        let finishesSet = left.count == 1 && left[0].id == habit.id
        var finishedTrip = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            finishedTrip = store.toggle(habit)
        }
        if wasDone {
            Haptics.tap()        // un-ticked: no party
            return
        }
        // After the cheer: a dance and a proud pose for the whole set, or the badge when the streak grew.
        var after: [(GojPet.Face, Double)] = []
        if finishesSet {
            if !reduceMotion {
                for _ in 0..<3 { after += [(.dance1, 0.3), (.dance2, 0.3)] }
            }
            after.append((.proud, 1.6))
        } else if store.streak > streakBefore {
            after = [(.streak, 2.0)]
        } else if store.doneTodayCount == 1 {
            after = [(MeiMood.of().thanksFace, 1.6)]     // the mood of the day, taken care of
        }
        // A big moment gets its own screen once the cheer is over: a finished trip first, then a
        // streak milestone, then the very first habit.
        var big: GojMoment?
        if finishedTrip {
            big = tripMoment()
        } else if store.streak > streakBefore, GojMoment.streakDays.contains(store.streak) {
            big = .streak(store.streak)
        } else if !sawFirstHabit, store.tripIndex == 0, store.completions.count == 1 {
            big = .firstHabit
        }
        if big == .firstHabit || store.completions.count > 1 { sawFirstHabit = true }
        // What this tick really earned: 5 for the habit, more when it also finished a daily bonus.
        let earned = store.tripIndex * store.pawsPerTrip + store.paws - totalBefore
        celebrate(from: habit.id, pawsBefore: before, earned: max(earned, store.pawsPerHabit),
                  bigger: finishedTrip, then: after, big: big)
    }

    private func celebrate(from id: UUID, pawsBefore: Int, earned: Int, bigger: Bool,
                           then after: [(GojPet.Face, Double)] = [], big: GojMoment? = nil) {
        celebrationID += 1
        let cid = celebrationID

        Haptics.success()
        Chime.shared.play()
        confetti += 1
        withAnimation(.easeInOut(duration: 0.25)) {
            // A daily bonus is named, so the extra paws are felt and not a mystery.
            let bonus = earned - store.pawsPerHabit
            cheer = bigger ? "Trip done. Gift's waiting. So cool."
                : bonus > 0 ? "Nice run. \(bonus) bonus paws." : store.cheerLine()
        }
        cheerFace = [.cheer, .cheer2, .cheer3].filter { $0 != cheerFace }.randomElement() ?? .cheer
        cheering = true
        if !reduceMotion {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { bounce = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) { bounce = false }
            }
        }

        // "+5" floats from the check button up to the level bar, then the number counts up.
        let flight = reduceMotion ? 0.0 : 0.8
        shownPaws = pawsBefore
        if let from = buttonFrames[id], counterFrame != .zero {
            let f = Flyer(from: CGPoint(x: from.midX, y: from.midY),
                          to: CGPoint(x: counterFrame.midX, y: counterFrame.midY), amount: earned)
            flyers.append(f)
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: max(flight, 0.01))) {
                    if let i = flyers.firstIndex(where: { $0.id == f.id }) { flyers[i].landed = true }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.05) {
                flyers.removeAll { $0.id == f.id }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.05) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { cheering = false }
            if !after.isEmpty { play(after) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            guard cid == celebrationID else { return }
            withAnimation(.easeInOut) { cheer = nil }
            if let big { moment = big } else { welcomeFriend(after: 0) }
        }
    }

    private var flyerLayer: some View {
        ZStack {
            ForEach(flyers) { f in
                HStack(spacing: 3) {
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 16, height: 16)
                    Text("+\(f.amount)").font(Theme.font(17, .heavy, scales: false))
                }
                .foregroundStyle(Theme.action)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Capsule().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                .scaleEffect(f.landed ? 0.7 : 1.1)
                .position(f.landed ? f.to : f.from)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    struct Flyer: Identifiable {
        let id = UUID()
        var from: CGPoint
        var to: CGPoint
        var amount: Int
        var landed = false
    }
}

extension HomeView {
    /// Apple's own rating card (iOS shows it at most three times a year and may skip it).
    func askForRating() {
        guard !ratingAsked else { return }
        ratingAsked = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { requestReview() }
    }
}

// MARK: - Shortcuts

enum HomeShortcut: String, CaseIterable, Identifiable {
    case calendar, closet
    var id: String { rawValue }

    var title: String {
        switch self {
        case .calendar: return "Calendar"
        case .closet: return "Closet"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .calendar: return "Pick a day"
        case .closet: return "Mei's closet"
        }
    }
}

// MARK: - Chore chain pieces

/// One tiny thing as a card in the chain: pink, thick white border, soft white glow, a slight tilt.
/// The whole card is the button. Icon in a white circle, the name in heavy rounded text, and a
/// check circle that fills black (the check pops in). Each tap swings the card from just above it.
struct ChainCard: View {
    let habit: Habit
    let done: Bool
    let editable: Bool
    let tilt: Double
    let kick: Kick?
    let onTap: () -> Void


    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popStart: Date?

    var body: some View {
        Button(action: onTap) { face }
            .buttonStyle(CardPress(animate: !reduceMotion))
            .modifier(KickRotation(kick: kick, keys: Keyframes.swing,
                                   duration: Keyframes.swingDuration, pivotY: -24))
            .accessibilityLabel(editable ? (done ? "Mark not done: \(habit.title)" : "Mark done: \(habit.title)")
                                         : "\(habit.title), \(done ? "done" : "not done")")
            .onChange(of: done) { _, now in
                guard now, !reduceMotion else { return }
                let start = Date()
                popStart = start
                DispatchQueue.main.asyncAfter(deadline: .now() + Keyframes.popDuration + 0.05) {
                    if popStart == start { popStart = nil }
                }
            }
    }

    private var face: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(habit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 25, height: 25)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(habit.tile))
                    .opacity(done ? 0.6 : 1)
            }
            Text(habit.title)
                .font(Theme.font(18, .heavy))
                .strikethrough(done, color: Theme.muted)
                .foregroundStyle(done ? Theme.muted : Theme.ink)
                .multilineTextAlignment(.leading)
                .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.82)   // one line beside the "+5" when it nearly fits
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !done, editable, !typeSize.isAccessibilitySize {
                // What this tick earns, in the paws' gold.
                HStack(spacing: 3) {
                    Text("+5")
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 14, height: 14)
                }
                .accessibilityHidden(true)
            }
            check
        }
        .padding(.leading, 14)
        .padding(.trailing, 14)
        .padding(.vertical, 10)          // about 20% lower than the first 80 pt cards (owner, 2026-12-09)
        .frame(minHeight: 44)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white))
        .shadow(color: Theme.periShadow, radius: 12, x: 0, y: 6)
        .rotationEffect(.degrees(tilt))
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var check: some View {
        TimelineView(.animation(paused: popStart == nil)) { tl in
            ZStack {
                if done {
                    Circle().fill(Theme.doneGreen.shadow(.inner(color: .black.opacity(0.2), radius: 2, x: 0, y: -2)))
                    SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .frame(width: 20, height: 20)
                } else {
                    Circle().fill(Theme.checkWell.shadow(.inner(color: Color(hex: 0x2F45A8, opacity: 0.35), radius: 3, x: 0, y: 3)))
                    // A faint tick, so the well reads as the button to press.
                    SVGShape(d: "M5 12.5l4.5 4.5L19 7.5", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                        .stroke(Color(hex: 0x6E82C9, opacity: 0.55), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 18)
                }
            }
            .frame(width: 40, height: 40)
            .scaleEffect(popScale(at: tl.date))
        }
        .frame(width: 44, height: 44)
        .background(GeometryReader { g in
            Color.clear.preference(key: PawButtonFrames.self,
                                   value: [habit.id: g.frame(in: .named(HomeView.space))])
        })
    }

    private func popScale(at date: Date) -> CGFloat {
        guard let start = popStart else { return 1 }
        let t = date.timeIntervalSince(start) / Keyframes.popDuration
        return CGFloat(Keyframes.value(t, Keyframes.pop))
    }
}


/// The card shrinks to 95% while pressed and springs back on release (no scaling with Reduce Motion).
private struct CardPress: ButtonStyle {
    var animate: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(animate && configuration.isPressed ? 0.95 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.12)
                                               : .spring(response: 0.3, dampingFraction: 0.55),
                       value: configuration.isPressed)
    }
}

/// Keyframes: the cards' swing, the chains' jiggle and the check pop here; Goj's hop and hearts in GojPet.
enum Keyframes {
    static let swing: [(Double, Double)] = [(0, 0), (0.2, 4), (0.45, -3), (0.7, 1.5), (1, 0)]
    static let swingDuration = 0.8
    static let jiggle: [(Double, Double)] = [(0, 0), (0.15, 10), (0.35, -8), (0.55, 5), (0.75, -2), (1, 0)]
    static let jiggleDuration = 0.9
    static let pop: [(Double, Double)] = [(0, 0.4), (0.6, 1.25), (1, 1)]
    static let popDuration = 0.35

    /// The value at progress t (0...1), eased out between keyframes like CSS keyframes with ease-out.
    static func value(_ t: Double, _ keys: [(Double, Double)]) -> Double {
        guard t > 0 else { return keys[0].1 }
        guard t < 1 else { return keys[keys.count - 1].1 }
        for i in 1..<keys.count where t <= keys[i].0 {
            let a = keys[i - 1], b = keys[i]
            let u = (t - a.0) / (b.0 - a.0)
            let eased = 1 - (1 - u) * (1 - u)
            return a.1 + (b.1 - a.1) * eased
        }
        return keys[keys.count - 1].1
    }
}

/// Two short white chains (one near each side) joining a card to the next, pinned at the top.
/// The gap between the cards is a button that shakes them. The chain is 50 pt tall and tucked
/// 13 pt behind each card, so the cards sit 24 pt apart (owner, 2026-12-07: the old 44 pt gap was too big).
private struct ChainLinks: View {
    let kick: Kick?
    let label: String
    let onTap: () -> Void

    static let height: CGFloat = 50
    static let tuck: CGFloat = 13

    var body: some View {
        Button(action: onTap) {
            HStack {
                link(sign: 1)
                Spacer(minLength: 0)
                link(sign: -1)          // the right chain swings the other way
            }
            .padding(.horizontal, 56)
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, -Self.tuck)
        .accessibilityLabel(label)
    }

    /// Two interlocking oval links with a short stub into each card.
    private func link(sign: Double) -> some View {
        ZStack {
            Path { p in
                p.addEllipse(in: CGRect(x: 3.5, y: 9, width: 11, height: 17))
                p.addEllipse(in: CGRect(x: 3.5, y: 24, width: 11, height: 17))
            }
            .stroke(Color.white, lineWidth: 3.4)
            Path { p in
                p.move(to: CGPoint(x: 9, y: 0)); p.addLine(to: CGPoint(x: 9, y: 10))
                p.move(to: CGPoint(x: 9, y: 40)); p.addLine(to: CGPoint(x: 9, y: 50))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
        }
        .frame(width: 18, height: Self.height)
        .shadow(color: Theme.periShadow, radius: 1.5, x: 0, y: 1)
        .modifier(KickRotation(kick: kick.map { Kick(start: $0.start, sign: $0.sign * sign) },
                               keys: Keyframes.jiggle, duration: Keyframes.jiggleDuration, pivotY: 0))
    }
}

/// One swing or jiggle: when it started and which way it goes first.

struct Kick: Equatable {
    let start: Date
    let sign: Double
}


/// Rotates a view through a keyframed kick, frame by frame, around (centre x, pivotY).
private struct KickRotation: ViewModifier {
    let kick: Kick?
    let keys: [(Double, Double)]
    let duration: Double
    let pivotY: CGFloat

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: kick == nil)) { tl in
            content.modifier(PivotRotation(degrees: angle(at: tl.date), pivotY: pivotY))
        }
    }

    private func angle(at date: Date) -> Double {
        guard let k = kick else { return 0 }
        let t = date.timeIntervalSince(k.start) / duration
        guard t > 0, t < 1 else { return 0 }
        return Keyframes.value(t, keys) * k.sign
    }
}

/// Rotation around a point at the horizontal centre and `pivotY` from the top (negative = above).
private struct PivotRotation: GeometryEffect {
    var degrees: Double
    var pivotY: CGFloat

    var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let px = size.width / 2
        let t = CGAffineTransform(translationX: px, y: pivotY)
            .rotated(by: CGFloat(degrees * .pi / 180))
            .translatedBy(x: -px, y: -pivotY)
        return ProjectionTransform(t)
    }
}

/// The design's white four-point sparkle.
private struct ChainSparkle: View {
    var size: CGFloat
    var body: some View {
        SVGShape(d: "M12 1c.7 6 2 8.6 11 11-9 2.4-10.3 5-11 11-.7-6-2-8.6-11-11 9-2.4 10.3-5 11-11z",
                 viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .fill(Color.white.opacity(0.9))
            .frame(width: size, height: size)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Page pieces

/// Home's page: periwinkle, a touch lighter at the top.
/// Home's sky follows the clock (2026-12-09): the top of the page and the scene change a little
/// through the day; the page under the cards stays the same periwinkle. Morning: a soft warm glow.
/// Sunset: a violet top. Night: a deeper top, stars and a crescent moon, fainter clouds.
enum DayPart: String, CaseIterable {
    case morning, day, sunset, night

    static var now: DayPart {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.dayPart"), let p = DayPart(rawValue: forced) { return p }
        #endif
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11: return .morning
        case 11..<17: return .day
        case 17..<20: return .sunset
        default: return .night
        }
    }

    /// The colour at the very top of the page (white text stays readable on all of them).
    var top: Color {
        switch self {
        case .morning, .day: return Theme.periLight
        case .sunset: return Color(hex: 0x9F8CF2)
        case .night: return Color(hex: 0x4F66D8)
        }
    }
}

/// Where Goj lives on Home (owner's eight pictures, 2026-12-09, design/goj-homes-AB): a cloud room
/// or a cloud island, each in four lights. Saved; the room unless Me's setting says otherwise.
enum HomePlace: String, CaseIterable, Identifiable {
    case room, island
    static let key = "goj.home.place"
    var id: String { rawValue }
    var title: String { self == .room ? "Room" : "Island" }

    func asset(_ part: DayPart) -> String {
        "GojCloud" + (self == .room ? "Room" : "Island") + part.rawValue.capitalized
    }

    /// The colour of the picture's top edge, for the page behind it and the status bar cover.
    func top(_ part: DayPart) -> Color {
        guard self == .room else {
            return part == .morning ? Color(hex: 0x9DB0F6) : part.top
        }
        switch part {
        case .morning: return Color(hex: 0xB2BEF3)
        case .day: return Color(hex: 0xA3B6FB)
        case .sunset: return Color(hex: 0xAB9ADD)
        case .night: return Color(hex: 0x4D61C8)
        }
    }
}

/// The place's picture behind the top of Home's page. It is drawn for a 402 pt wide screen whose
/// content starts 59 pt down (1206 x 1320 px = 402 x 440 pt from the very top of the screen), with
/// the ground under Goj's feet 256 pt from the picture's top. On other widths it is scaled to the
/// screen's width around that ground line, so he still stands on it. Its bottom is `Theme.peri`.
private struct HomePlaceArt: View {
    var place: HomePlace
    var part: DayPart

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let scale = w / 402
            ZStack(alignment: .top) {
                ForEach(DayPart.allCases, id: \.self) { p in
                    if p == part {
                        // The picture, and above it its own top edge stretched far up (the wall or sky,
                        // and the lamp's cord), so pulling the page down shows more of the place
                        // and never a seam (owner, 2026-12-09).
                        Group {
                            if place == .room {
                                RoomLayers(part: p, scale: scale)
                            } else {
                                Image(place.asset(p)).resizable().allowsHitTesting(false)
                            }
                        }
                            .frame(width: w, height: w * 2400 / 1206)
                            .overlay(alignment: .top) {
                                Image(place.asset(p) + "Top")
                                    .resizable()
                                    .frame(width: w, height: 900)
                                    .offset(y: -899)
                                    .allowsHitTesting(false)
                            }
                            .overlay(alignment: .topLeading) {
                                if place == .room { RoomLife(scale: w / 402, night: p == .night) }
                            }
                            .transition(.opacity)
                    }
                }
            }
            // The tall pictures (owner, 2026-12-09) are 2400 px: the first 1080 px (360 pt) are the
            // ceiling or high sky that only shows when the page is pulled down.
            .offset(y: 197 + HomeView.roomAir - (256 + 360) * scale)
        }
        .frame(width: UIScreen.main.bounds.width)
    }
}

/// The room from the owner's layers (2026-12-09, `design/goj-homes-AB/layers/`, numbers in its
/// `layers.txt`): the base picture, clouds drifting behind the window's frame, the alarm clock's hands
/// at the real time, the cat lantern swaying on its cord and the star jar. A tap swings the lantern or
/// shakes the jar. Stacked at rest they are the finished picture to the pixel. All positions are
/// pixels of the 1206 x 2400 picture, drawn at `scale / 3`. Reduce Motion: nothing sways or drifts.
private struct RoomLayers: View {
    var part: DayPart
    var scale: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var lanternTap = Date.distantPast
    @State private var jarTap = Date.distantPast
    @EnvironmentObject private var store: HabitStore

    private var name: String { "GojRoom" + part.rawValue.capitalized }
    private var k: CGFloat { scale / 3 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(name + "Base").resizable()
                .accessibilityHidden(true)
            RoomDecorLayer(pieces: store.roomDecor, part: part, k: k)
            if reduceMotion {
                TimelineView(.everyMinute) { line in moving(line.date, still: true) }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: phase != .active)) { line in
                    moving(line.date, still: false)
                }
            }
            tapArea(x: 603, y: 1334, label: "Swing the lantern") {
                lanternTap = Date()
                WheelSounds.shared.pet()
            }
            tapArea(x: 1078, y: 1505, label: "Open Mei's jar") {
                jarTap = Date()
                // The jar rocks, then opens (2026-12-15: it holds the brain dump now).
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    NotificationCenter.default.post(name: .openMeiJar, object: nil)
                }
            }
        }
    }

    /// An image whose top left corner sits at (x, y) px of the picture.
    private func piece(_ layer: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        Image(name + layer).resizable().frame(width: w * k, height: h * k)
            .frame(width: 1206 * k, height: 2400 * k, alignment: .topLeading)
            .offset(x: x * k, y: y * k)
    }

    @ViewBuilder
    private func moving(_ now: Date, still: Bool) -> some View {
        let t = now.timeIntervalSinceReferenceDate

        // Clouds: the 672 px band slides right once every 100 s, with a second copy behind it.
        let slide = still ? 0 : CGFloat((t / 100).truncatingRemainder(dividingBy: 1)) * 672
        ZStack(alignment: .topLeading) {
            piece("Clouds", x: slide, y: 1296, w: 672, h: 224)
            piece("Clouds", x: slide - 672, y: 1296, w: 672, h: 224)
        }
        .mask(alignment: .topLeading) {
            Circle().frame(width: 224 * k, height: 224 * k).offset(x: (215 - 112) * k, y: (1408 - 112) * k)
        }
        piece("Window", x: 60, y: 1232, w: 312, h: 327)

        clockHands(now)

        // The lantern hangs from (603, 1280): a small sway all the time, a damped swing after a tap.
        let sinceLantern = now.timeIntervalSince(lanternTap)
        let kick = sinceLantern < 6 ? 11 * exp(-0.9 * sinceLantern) * sin(sinceLantern * 2 * .pi / 1.5) : 0
        let sway = still ? 0 : 1.4 * sin(t * 2 * .pi / 4.6) + kick
        piece("Lantern", x: 528, y: 1252, w: 150, h: 165)
            .rotationEffect(.degrees(sway), anchor: UnitPoint(x: 603.0 / 1206, y: 1280.0 / 2400))

        // The jar rocks on its base after a tap.
        let sinceJar = now.timeIntervalSince(jarTap)
        let rock = !still && sinceJar < 2 ? 9 * exp(-2.4 * sinceJar) * sin(sinceJar * 2 * .pi / 0.32) : 0
        piece("Jar", x: 1042, y: 1456, w: 72, h: 99)
            .rotationEffect(.degrees(rock), anchor: UnitPoint(x: 1078.0 / 1206, y: 1552.0 / 2400))
    }

    /// Hands as in the drawing: centre (900, 1640), long 20 px, short 16 px, 4 px thick, round ends.
    private func clockHands(_ now: Date) -> some View {
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let minute = Double(c.minute ?? 0), hour = Double((c.hour ?? 0) % 12) + minute / 60
        return Canvas { ctx, _ in
            let centre = CGPoint(x: 900 * k, y: 1640 * k)
            for (turn, length) in [(minute / 60, 20.0), (hour / 12, 16.0)] {
                let a = turn * 2 * .pi
                var hand = Path()
                hand.move(to: centre)
                hand.addLine(to: CGPoint(x: centre.x + sin(a) * length * k, y: centre.y - cos(a) * length * k))
                ctx.stroke(hand, with: .color(Color(hex: 0x1E2147).opacity(part == .night ? 0.75 : 1)),
                           style: StrokeStyle(lineWidth: 4 * k, lineCap: .round))
            }
        }
        .frame(width: 1206 * k, height: 2400 * k)
        .allowsHitTesting(false)
    }

    private func tapArea(x: CGFloat, y: CGFloat, label: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.slice()
            action()
        } label: {
            Color.clear.frame(width: 56, height: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .offset(x: x * k - 28, y: y * k - 28)
        .accessibilityLabel(label)
    }
}

/// The room breathes (owner, 2026-12-09: "so it feels alive"): the lantern's glow swells and fades and
/// a few specks of dust float up through its light. Drawn over the picture in the picture's own
/// points (402 wide); nothing in the art is changed. Still with Reduce Motion or in the background.
private struct RoomLife: View {
    var scale: CGFloat
    var night: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    /// The lantern's centre and the rug's line, in points of the 402 pt wide picture.
    private static let lantern = CGPoint(x: 201, y: 444)
    private static let rugY: CGFloat = 618

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion || phase != .active)) { line in
            Canvas { ctx, _ in
                let t = line.date.timeIntervalSinceReferenceDate
                let c = CGPoint(x: Self.lantern.x * scale, y: Self.lantern.y * scale)

                // Glow: one slow breath every 5 s.
                let breath = 0.5 + 0.5 * sin(t * 2 * .pi / 5)
                let r = (night ? 74 : 56) * scale * (1 + 0.1 * breath)
                let strength = (night ? 0.2 : 0.12) + 0.1 * breath
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                         with: .radialGradient(Gradient(colors: [Color(hex: 0xFFF3C4, opacity: strength), Color(hex: 0xFFF3C4, opacity: 0)]),
                                               center: c, startRadius: 0, endRadius: r))

                // Dust in the light: each speck rises slowly, sways, and fades in and out.
                for i in 0..<9 {
                    let k = Double(i)
                    let life = 9 + k.truncatingRemainder(dividingBy: 4) * 2
                    let u = ((t + k * 3.7) / life).truncatingRemainder(dividingBy: 1)
                    let depth = 0.25 + 0.7 * (1 - u)                      // 1 = at the rug, 0 = at the lantern
                    let spread = (0.5 - ((k * 0.37).truncatingRemainder(dividingBy: 1))) * 2
                    let x = c.x + spread * 120 * depth * scale + sin(t * 0.6 + k) * 5 * scale
                    let y = c.y + (Self.rugY - Self.lantern.y) * depth * scale
                    let fade = sin(u * .pi)
                    let size = (1.6 + k.truncatingRemainder(dividingBy: 3) * 0.7) * scale
                    ctx.fill(Path(ellipseIn: CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size)),
                             with: .color(.white.opacity((night ? 0.75 : 0.55) * fade)))
                }
            }
        }
        .frame(width: 402 * scale, height: 800 * scale, alignment: .topLeading)
        .allowsHitTesting(false)
    }
}

private struct HomeScroll: PreferenceKey {
    static var defaultValue: CGFloat = 59
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = min(value, nextValue()) }
}

private struct HomeBackground: View {
    var top: Color = Theme.periLight
    var body: some View {
        LinearGradient(stops: [
            .init(color: top, location: 0),
            .init(color: Theme.peri, location: 0.45),
            .init(color: Theme.peri, location: 1),
        ], startPoint: .top, endPoint: .bottom)
        .accessibilityHidden(true)
    }
}

/// Covers the status bar so cards scroll under a clean edge instead of under the clock: a zero-height
/// view at the top of the safe area whose fill runs up under the status bar, then a short fade.
private struct StatusBarCover: View {
    var top: Color = Theme.periLight
    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 0)
                .background(top.ignoresSafeArea(edges: .top))
            LinearGradient(colors: [top, top.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 14)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Scene pieces

/// Clouds, 4-point sparkles and small dots, drifting slowly (still with Reduce Motion).
private struct SkyDrift: View {
    var width: CGFloat
    var scaleX: CGFloat
    var scaleY: CGFloat = 1
    var animate: Bool
    var part: DayPart = .day

    // Night: small stars across the scene (x, y, radius) and a crescent moon at the top right.
    private let stars: [(CGFloat, CGFloat, CGFloat)] = [
        (30, 20, 1.6), (66, 60, 1.2), (104, 8, 1.8), (150, 40, 1.2), (196, -6, 1.5), (232, 34, 1.1),
        (270, 6, 1.7), (312, 44, 1.2), (350, 86, 1.5), (16, 130, 1.3), (372, 30, 1.2), (92, 96, 1.1),
    ]

    // x, y (scene points, mockup layout), width, opacity
    private let clouds: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (-20, 46, 70, 0.8), (48, 78, 150, 0.85), (220, 28, 110, 0.8),
        (262, 66, 130, 0.75), (300, 102, 90, 0.7), (120, 110, 70, 0.6),
    ]
    // x, y (top-left), size, opacity, paler blue
    private let sparkles: [(CGFloat, CGFloat, CGFloat, Double, Bool)] = [
        (78, 10, 24, 0.9, false), (276, -8, 22, 0.8, false), (330, 132, 14, 0.7, false), (40, 162, 12, 0.6, true),
    ]
    // x, y (top-left), radius, opacity
    private let dots: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (130, -8, 4, 0.9), (240, -28, 3.5, 0.8), (360, 2, 3, 0.7), (18, 102, 3, 0.7), (290, 50, 4, 0.8),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animate)) { tl in
            let t = animate ? tl.date.timeIntervalSinceReferenceDate : 0
            ZStack(alignment: .topLeading) {
                if part == .morning {
                    // A soft warm light from the top left.
                    EllipticalGradient(colors: [Color(hex: 0xFFE9A8).opacity(0.38), Color(hex: 0xFFE9A8).opacity(0)],
                                       center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
                        .frame(width: 220 * scaleX, height: 220 * scaleX)
                        .position(x: 40 * scaleX, y: 20 * scaleY)
                }
                if part == .night {
                    ForEach(stars.indices, id: \.self) { i in
                        let s = stars[i]
                        Circle()
                            .fill(Color.white)
                            .frame(width: s.2 * 2, height: s.2 * 2)
                            .opacity(0.55 + 0.4 * sin(t * 0.9 + Double(i) * 1.9))
                            .position(x: s.0 * scaleX, y: s.1 * scaleY)
                    }
                    // Crescent moon: a pale disc with a bite taken out.
                    Circle()
                        .fill(Color(hex: 0xFFF3C4))
                        .frame(width: 30, height: 30)
                        .mask(
                            Rectangle().overlay(alignment: .center) {
                                Circle().frame(width: 28, height: 28).offset(x: 9, y: -5).blendMode(.destinationOut)
                            }
                            .compositingGroup()
                        )
                        .shadow(color: Color(hex: 0xFFF3C4).opacity(0.6), radius: 8)
                        .position(x: 332 * scaleX, y: 22 * scaleY)
                }
                ForEach(clouds.indices, id: \.self) { i in
                    let c = clouds[i]
                    Capsule()
                        .fill(Color.white.opacity((part == .night ? 0.16 : 0.32) * c.3))
                        .frame(width: c.2 * scaleX, height: 30 * max(scaleY, 0.7))
                        .blur(radius: 1.5)
                        .position(x: (c.0 + c.2 / 2) * scaleX + CGFloat(sin(t / 7 + Double(i))) * 6, y: (c.1 + 15) * scaleY)
                }
                ForEach(sparkles.indices, id: \.self) { i in
                    let s = sparkles[i]
                    Sparkle()
                        .fill(Color.white.opacity(s.4 ? 0.55 : 0.8))
                        .frame(width: s.2, height: s.2)
                        .opacity(s.3 * (0.75 + 0.25 * sin(t * 1.3 + Double(i) * 2)))
                        .position(x: (s.0 + s.2 / 2) * scaleX,
                                  y: (s.1 + s.2 / 2) * scaleY + CGFloat(sin(t / 1.8 + Double(i) * 1.7)) * 4)
                }
                ForEach(dots.indices, id: \.self) { i in
                    let d = dots[i]
                    Circle()
                        .fill(Color.white.opacity(0.6 * d.3))
                        .frame(width: d.2 * 2, height: d.2 * 2)
                        .position(x: (d.0 + d.2) * scaleX, y: (d.1 + d.2) * scaleY + CGFloat(sin(t / 2.3 + Double(i) * 1.1)) * 3)
                }
            }
            .frame(width: width, alignment: .topLeading)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A soft 4-point star.
struct Sparkle: Shape {
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height) / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var path = Path()
        path.move(to: p(12, 0))
        path.addCurve(to: p(24, 12), control1: p(13, 8), control2: p(16, 11))
        path.addCurve(to: p(12, 24), control1: p(16, 13), control2: p(13, 16))
        path.addCurve(to: p(0, 12), control1: p(11, 16), control2: p(8, 13))
        path.addCurve(to: p(12, 0), control1: p(8, 11), control2: p(11, 8))
        path.closeSubpath()
        return path
    }
}

/// The calendar outline from the mockup (rounded box, header line, two rings).
private struct CalendarGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 24
        var path = Path()
        path.addRoundedRect(in: CGRect(x: r.minX + 3.5 * s, y: r.minY + 5 * s, width: 17 * s, height: 15.5 * s),
                            cornerSize: CGSize(width: 4 * s, height: 4 * s))
        path.move(to: CGPoint(x: r.minX + 3.5 * s, y: r.minY + 10 * s))
        path.addLine(to: CGPoint(x: r.minX + 20.5 * s, y: r.minY + 10 * s))
        for x in [8.0, 16.0] as [CGFloat] {
            path.move(to: CGPoint(x: r.minX + x * s, y: r.minY + 3 * s))
            path.addLine(to: CGPoint(x: r.minX + x * s, y: r.minY + 7 * s))
        }
        return path
    }
}

// MARK: - Frames for the "+5" flight

private struct PawButtonFrames: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct CounterFrame: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let n = nextValue()
        if n != .zero { value = n }
    }
}

// MARK: - Calendar sheet

/// A simple month picker. Picking a day takes Home there.
struct DayPickerSheet: View {
    @Binding var day: Date
    @Environment(\.dismiss) private var dismiss
    @State private var pick: Date

    init(day: Binding<Date>) {
        _day = day
        _pick = State(initialValue: day.wrappedValue)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Pick a day")
                        .font(Theme.font(26, .heavy))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    CloseButton { dismiss() }
                }
                DatePicker("Day", selection: $pick, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(Theme.link)
                    .padding(12)
                    .rowFill()
                HStack(spacing: 12) {
                    Button("Today") {
                        day = Calendar.current.startOfDay(for: Date())
                        dismiss()
                    }
                    .buttonStyle(SecondaryPill())
                    Button("Go to day") {
                        day = Calendar.current.startOfDay(for: pick)
                        dismiss()
                    }
                    .buttonStyle(PrimaryPill())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 30)
        }
        .background(Color.white.ignoresSafeArea())
    }
}


/// The status card's outline: a tab on the top left that flows into the wider bar below
/// through a soft concave curve, like one piece of paper.
struct StatusCardShape: Shape {
    var tabWidth: CGFloat
    var tabHeight: CGFloat
    var radius: CGFloat = 24
    var fillet: CGFloat = 18

    func path(in rect: CGRect) -> Path {
        let r = radius
        let t = max(tabHeight, r + fillet)
        let tw = min(max(tabWidth, 2 * r), rect.width - 2 * r - fillet)
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r))
        p.addQuadCurve(to: CGPoint(x: r, y: 0), control: .zero)
        p.addLine(to: CGPoint(x: tw - r, y: 0))
        p.addQuadCurve(to: CGPoint(x: tw, y: r), control: CGPoint(x: tw, y: 0))
        p.addLine(to: CGPoint(x: tw, y: t - fillet))
        p.addQuadCurve(to: CGPoint(x: tw + fillet, y: t), control: CGPoint(x: tw, y: t))
        p.addLine(to: CGPoint(x: w - r, y: t))
        p.addQuadCurve(to: CGPoint(x: w, y: t + r), control: CGPoint(x: w, y: t))
        p.addLine(to: CGPoint(x: w, y: h - r))
        p.addQuadCurve(to: CGPoint(x: w - r, y: h), control: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: r, y: h))
        p.addQuadCurve(to: CGPoint(x: 0, y: h - r), control: CGPoint(x: 0, y: h))
        p.closeSubpath()
        return p
    }
}
