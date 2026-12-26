import StoreKit
import SwiftUI

/// Home, in the periwinkle style (owner, 2026-12-07): the white status card and Goj's scene on a bold
/// periwinkle page, then the day's title and the tiny things as calm, straight white cards grouped by
/// time of day, each with a chunky check that turns green and "+5 paws". "Add a goal" ends the list.
struct HomeView: View {
    @EnvironmentObject var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared      // redraws the "Plus" tag when it changes
    @EnvironmentObject private var nav: GojNav
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    @State var day = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false
    @State private var landing: UUID?                // a new goal whose card is still on its way here
    @State var spots = FrameBox()
    @State private var pillBeat: [String: Int] = [:]
    @State private var editingHabit: Habit?
    @State private var showStreak = false
    @State var showJourney = false
    @State private var showMore = false
    @State private var showAllGoals = false
    @State private var showCloset = false
    @State private var showSettings = false
    @State var showPlus = false
    @State var showTaste = false            // Mei's gift of two days of Plus
    @State private var closetOnSets = false
    @State var keepsake: KeepsakeGift?      // Mei brings the month's keepsake
    @State private var shelfOnKeepsakes = false
    @State var hadExtra = false             // the week, a keepsake or a gift: one a visit
    @State var extraWaited = false
    @State var nextTurn = 0
    @State var onHome = false
    @State var undoFor: Habit?              // the goal just ticked, while "Undo" shows
    @State var undoTurn = 0
    @State var peek: UUID?                  // Mei looks over this card
    @State var crouch = false
    @AppStorage(OutfitSet.seenKey) private var seenSet = ""
    @State private var wantsGoal = false        // the paywall was opened by "Add a goal"
    @State private var showJar = false
    // The day's first mood check-in (`DailyMood.swift` has the rule).
    @ObservedObject var daily = DailyMood.shared
    @State var dailyMood: DailyMoodShow?
    @State var moodLanded = 0           // the picked face reached its place beside "Today"
    @State var moodPaws = 0             // what that check-in earned, flown when Home is back
    @State var awayDays = 0
    @State private var meiAwake = false     // woken up at night
    @State var toTop = 0
    @State var calmWait: Task<Void, Never>?
    @State private var showGood = false
    @State private var showMood = false
    @State var showFocus = false
    @State private var focusHabit: Habit?
    @State private var focusMinutes = 10
    @State var openSteps: UUID?          // the habit showing its tiny steps
    @Environment(\.requestReview) var requestReview
    /// Asked once, after the 7-day streak moment closes: a good day, never in the middle of a task.
    @AppStorage("goj.rating.asked") var ratingAsked = false
    @State var shortcut: HomeShortcut?

    /// Another screen is over Home, or the page is scrolled past the scene: everything that moves
    /// there stops until it can be seen again.
    @State private var scenePassed = false
    var coverUp: Bool {
        showAdd || showAllGoals || editingHabit != nil || showStreak || showJourney || showCloset || showSettings
            || showJar || showGood || showMood || showFocus || recap != nil || moment != nil || dayDone != nil || dailyMood != nil || showPlus || showTaste || keepsake != nil
    }

    // Goj and the celebration
    @State var cheering = false
    @State var bounce = false
    @State var cheer: String?
    @State var confetti = 0
    @State var shownPaws: Int?           // holds the old number until the "+5" lands
    @State var shownTrip: Int?           // and the old trip, when that tick finished it
    @State var flyers: [PawFlyer] = []
    @State var pawLanded = 0                  // each "+5" that reaches the level bar
    @State var journeyFrom: CGRect?
    @State var journeyArrives = false             // opened by the tick that finished a trip
    @State var celebrationID = 0
    @State var moment: GojMoment?
    @State var dayDone: DayDoneShow?             // "Day done": the day's three, posted
    @State var recap: WeekRecap?
    @State var cheerFace: GojPet.Face = .cheer
    @State var playID = 0
    @State var playSteps: [(GojPet.Face, Double)] = []
    @State var greetedDay = 0.0          // start of the day Goj last said hello in this run
    @AppStorage("goj.lastOpenDay") var lastOpenDay = 0.0

    // Swing and jiggle: one start time per card / chain, so a new tap restarts instead of queueing.
    @State private var cardKicks: [UUID: Kick] = [:]
    @State private var chainKicks: [UUID: Kick] = [:]     // keyed by the card above the chain
    @State private var kickCounts: [String: Int] = [:]    // flips the direction on each trigger

    #if DEBUG
    @State var filmStep = 0
    #endif

    static let space = "home"

    @State private var dayPart = DayPart.now
    @State var showSouvenirs = false
    /// Goj's place on Home (owner's eight pictures, 2026-12-09): the cloud room or the cloud island.
    @AppStorage(HomePlace.key) private var placeName = HomePlace.room.rawValue
    var place: HomePlace { HomePlace(rawValue: placeName) ?? .room }
    @State private var scrolledHome = false
    @State private var pillFade = 1.0            // the streak pill and the menu, gone before they reach the clock

    var cal: Calendar { Calendar.current }
    var isToday: Bool { cal.isDateInToday(day) }
    private var isPast: Bool { day < cal.startOfDay(for: Date()) }
    /// Yesterday can still be ticked (2026-12-21).
    private var canFix: Bool { store.canFix(day) }

    var body: some View {
        ScrollViewReader { page in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    topSection.id("top")
                    header
                    if isToday, daily.hasCard(), store.moodToday == nil {
                        MoodInviteCard(open: { openMood(.home) },
                                       close: { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { daily.dropCard() } })
                            .padding(.horizontal, 24)
                            .padding(.top, 4)
                            .padding(.bottom, 8)
                            .transition(reduceMotion ? .opacity : .scale(scale: 0.86, anchor: .top).combined(with: .opacity))
                    }
                    board
                        .padding(.horizontal, 24)
                }
                .frame(maxWidth: 560)                    // big phones and iPad keep a calm column
                .frame(maxWidth: .infinity)
                .padding(.bottom, 24)
                .background(alignment: .top) { HomePlaceArt(place: place, part: dayPart) }
                .background(GeometryReader { g in
                    Color.clear.preference(key: HomeScroll.self, value: g.frame(in: .global).minY)
                })
            }
            .onChange(of: toTop) { page.scrollTo("top", anchor: .top) }
            // The place a new goal goes to is brought into view while the New goal page clears.
            .onChange(of: landing) {
                guard let id = landing else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { bringIntoView(id, page: page) }
            }
        }
        .coordinateSpace(name: Self.space)
        .remembers("page", in: spots)
        .onPreferenceChange(HomeScroll.self) { y in
            let moved = y < Phone.top - 7       // the content starts at the safe area's top (20 to 62 pt)
            if moved != scrolledHome { scrolledHome = moved }
            let fade = min(1, max(0, (y + 28 - Phone.top) / 16))      // the row's middle is 28 pt into the page
            if fade != pillFade { pillFade = fade }
            let passed = y < -560
            if passed != scenePassed { scenePassed = passed }
        }
        .stageStops(covered: coverUp && landing == nil,      // Mei looks on while a new goal flies in
                    passed: scenePassed)
        .background(HomeBackground(top: place.top(dayPart)).ignoresSafeArea())
        // The picture runs up under the clock, so the cover only comes in once the page is scrolled.
        .overlay(alignment: .top) {
            StatusBarCover(top: place.top(dayPart))
                .opacity(scrolledHome ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: scrolledHome)
        }
        .overlay { PawFlyers(flyers: flyers) }
        .onDisappear { onHome = false }
        .fullScreenCover(isPresented: $showAdd) {
            // "Can't pick?" closes the sheet and opens Quests (the wheel or the Lucky Paw card).
            AddHabitView(onSpin: { nav.go(.wheel) }, home: .init(add: addGoal, place: place, landed: goalLanded)).environmentObject(store)
                .presentationBackground(.clear)         // Home shows through as the page clears
        }
        .fullScreenCover(isPresented: $showAllGoals) { AllGoalsView().environmentObject(store) }
        .fullScreenCover(item: $editingHabit) { AddHabitView(editing: $0).environmentObject(store) }
        .fullScreenCover(isPresented: $showStreak) {
            // One calendar (owner, 2026-12-18): a tap on a day in the streak screen's month takes Home there.
            StreakView(shownDay: day, onPickDay: { day = Calendar.current.startOfDay(for: $0) }).environmentObject(store)
        }
        .fullScreenCover(isPresented: $showJourney, onDismiss: { journeyArrives = false }) {
            JourneyView(from: journeyFrom, arriving: journeyArrives)
                .environmentObject(store)
                .presentationBackground(.clear)         // it grows out of the paws bar, over Home
        }
        .sheet(isPresented: $showSouvenirs, onDismiss: { shelfOnKeepsakes = false }) {
            SouvenirShelfView(keepsakesFirst: shelfOnKeepsakes).environmentObject(store)
        }
        .fullScreenCover(item: $keepsake, onDismiss: { if shelfOnKeepsakes { showSouvenirs = true } }) { gift in
            KeepsakeMomentView(month: gift.id, open: { store.keepsakeWasGiven() },
                               toShelf: { shelfOnKeepsakes = true; keepsake = nil }, done: { keepsake = nil })
        }
        .fullScreenCover(isPresented: $showCloset) { ClosetView(startsOnSets: closetOnSets).environmentObject(store) }
        .fullScreenCover(isPresented: $showTaste, onDismiss: { if closetOnSets { showCloset = true } }) {
            PlusTasteView(open: { plus.startTaste() }, toCloset: { closetOnSets = true; showTaste = false }, done: { showTaste = false })
        }
        .onChange(of: showCloset) { if !showCloset { closetOnSets = false } }
        .fullScreenCover(isPresented: $showSettings) { SettingsView().environmentObject(store) }
        .fullScreenCover(isPresented: $showJar) { MeiJarView().environmentObject(store) }
        .fullScreenCover(isPresented: $showMood) { MoodCheckInView(go: { nav.go($0) }).environmentObject(store) }
        .fullScreenCover(isPresented: $showGood) { GoodThingView().environmentObject(store) }
        .fullScreenCover(isPresented: $showFocus) { SitWithMeiView(startWith: focusHabit, startMinutes: focusMinutes).environmentObject(store) }
        .onReceive(NotificationCenter.default.publisher(for: .openMeiJar)) { _ in showJar = true }
        .sheet(item: $shortcut) { item in
            switch item {
            case .calendar: EmptyView()     // a full-screen cover now (showDays)
            case .closet: ClosetView().environmentObject(store)
            }
        }
        .fullScreenCover(isPresented: $showPlus, onDismiss: {
            // Came for one more goal and got Plus: straight on to it.
            if wantsGoal, !store.goalsFull { showAdd = true }
            wantsGoal = false
        }) { PaywallView().environmentObject(store) }
        .fullScreenCover(item: $recap) { WeekRecapView(recap: $0) }
        .fullScreenCover(item: $dayDone) { show in
            DayDoneView(habits: show.habits) {
                var quiet = Transaction()
                quiet.disablesAnimations = true
                withTransaction(quiet) { dayDone = nil }
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { cheering = false }
                play([(.proud, 1.8)])
            }
            .presentationBackground(.clear)
        }
        .fullScreenCover(item: $dailyMood) { show in
            DailyMoodView(show: show, worn: store.worn,
                          nextIcon: store.currentBatch.first { !$0.isDoneToday }?.icon,
                          save: savedMood, onDone: moodDone)
                .presentationBackground(.clear)
        }
        .fullScreenCover(item: $moment) { m in
            GojMomentView(moment: m, openGift: { store.openGifts() }, done: {
                moment = nil
                if case .streak(let days) = m {
                    // One ask at most: Apple's rating card, or Mei Plus, never both.
                    if days >= 7, !ratingAsked { askForRating() } else { offerPlus(streak: days) }
                }
            })
            .onAppear {
                switch m {
                case .streak(let days): store.streakWasShown(days)
                case .trip: store.arrivalWasShown()
                case .freshStart: store.freshStartWasShown()
                case .firstHabit: store.firstTickWasShown()
                default: break
                }
            }
        }
        .onAppear {
            greet()
            askMood(after: 0.7)         // while the opening logo is still there: Mei comes out of it
            tellWaitingFind()
            onHome = true
            showNext(after: 3)
            reopenFocus()
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "debug.recap") { recap = store.weekSoFar }
            playForCamera()
            switch UserDefaults.standard.string(forKey: "debug.gojMoment") {
            case "first": moment = .firstHabit
            case "trip": moment = .trip(trips: 1, stars: 20, souvenir: Souvenir.all[0])
            case "gift": moment = .trip(trips: 21, stars: 20, souvenir: nil)
            case "hug": moment = .hug
            case "fresh": moment = .freshStart
            case let name? where name.hasPrefix("streak"): moment = Int(name.dropFirst(6)).map { .streak($0) }   // streak7, streak30, any number
            default: break
            }
            #endif
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            greet()
            askMood(after: 0.4)         // a tap on a reminder or the widget arrives before this
            tellWaitingFind()
            hadExtra = false
            extraWaited = false
            showNext(after: 3)
            withAnimation(.easeInOut(duration: 0.6)) { dayPart = .now }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            day = cal.startOfDay(for: Date())     // midnight: back to the new today
        }
        .onChange(of: store.currentBatch.map(\.id)) { showMore = false }
        .onChange(of: day) { openSteps = nil }
        .onChange(of: day) { undoFor = nil }
        .onChange(of: plus.onSale) { showNext(after: 6) }      // the prices can arrive after Home did
        .onChange(of: coverUp) {
            if !coverUp { tellWaitingFind(); showNext() }
        }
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
                StreakPill(words: store.streakWords)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(CardPress(animate: !reduceMotion))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(store.streakWords)
            .accessibilityHint("Opens your streak calendar")
            .accessibilityAddTraits(.isButton)
            // Beside the menu, not at the left: with the shorter wall the pieces over the window hang there.
            .padding(.trailing, 64)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.top, 6)                  // the streak stays at the top (owner, 2026-12-09)
            // The owner's menu icon at the top right opens Settings (2026-12-11).
            .overlay(alignment: .trailing) {
                Button {
                    Haptics.tap()
                    showSettings = true
                } label: {
                    // Bare on the wall, as the owner wanted; three plain bars since 2026-12-26, because the
                    // icon's pale lines could hardly be seen in the morning and at sunset.
                    MenuBars()
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("Settings")
                .padding(.trailing, 15)
                .padding(.top, 6)
            }
            // Gone before it reaches the clock, so no slice of the menu icon stays there (2026-12-23).
            // Not with `.visualEffect`: on iOS 27.2 that stopped the whole page from being drawn again, so a
            // tick was saved but never seen (2026-12-25).
            .opacity(pillFade)
            .zIndex(1)
            scene
                .frame(height: Self.sceneHeight)
                .padding(.top, Self.roomAir(typeSize))   // upper wall or high sky, so Goj stands near the middle
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            MeiWords(words: cheer ?? line)
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .padding(.top, UpBubble.tail)
                // Her words, not another bar (2026-12-26): a white bubble pointing up at her.
                .background(UpBubble().fill(Color.white))
                .padding(.horizontal, 24)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .id(cheer ?? line)
                // The old words are gone before the new ones show, so two lines never mix.
                .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.2).delay(0.12)),
                                        removal: .opacity.animation(.easeOut(duration: 0.1))))
                .accessibilityLabel("\(MeiName.shown) says: \(cheer ?? line)")
            PawsBar(trip: shownTrip ?? store.tripIndex, paws: shownPaws ?? store.paws, left: store.pawsPerTrip - store.paws,
                    nextPlace: store.nextPlace, giftWaits: store.giftsReady > 0,
                    newOutfit: OutfitSet.ofMonth().flatMap { $0.id == seenSet ? nil : $0.name }, landed: pawLanded, name: MeiName.shown, spots: spots,
                    openJourney: { openJourney() }, openGift: { moment = tripMoment() }, openCloset: { showCloset = true })
                .padding(.top, 10)
                .padding(.bottom, 4)
        }
    }

    // MARK: Scene

    /// Goj on Home: 20% smaller than the first 175 x 185 (owner, 2026-12-08).
    static let gojSize = CGSize(width: 140, height: 148)
    static let sceneHeight: CGFloat = 172
    /// The wall or sky between the streak pill and the scene. Goals come first (2026-12-23): only as much
    /// as leaves three of them whole above the tab bar (two on a small phone); it was 146 and 98.
    static let roomAir: CGFloat = Phone.small ? 38 : min(104, max(40, UIScreen.main.bounds.height - 808))
    /// With the largest text sizes the words need the room more.
    static func roomAir(_ size: DynamicTypeSize) -> CGFloat { size.isAccessibilitySize ? 6 : roomAir }
    @Environment(\.dynamicTypeSize) private var typeSize

    private var scene: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let sx = w / 390
            let sy = Self.sceneHeight / 214                // the scene was laid out 214 pt tall
            let floorY = 186 * sy - 4                    // feet clear the level bar tucked under the scene
            ZStack(alignment: .topLeading) {
                // A soft light behind Goj and a pale floor under his feet.
                // The glow, clouds and stars drawn in code left when the painted places came;
                // the picture behind the page has its own sky.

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
                    .accessibilityLabel("Souvenir shelf")
                }

                // Behind her, so no piece crosses her face.
                ConfettiBurst(trigger: confetti)
                    .frame(width: w, height: 330)
                    .position(x: w / 2, y: 70)
                    .allowsHitTesting(false)

                // Mei's mood of the day: its props beside Mei (pack 25), today only, not at night.
                if isToday && !isNight && !store.today.isEmpty {
                    // The bowl fills, the yarn rolls: when the paws are there, not at the tap.
                    MoodProps(mood: MeiMood.of(), met: moodMet)
                        .frame(width: Self.gojSize.width, height: Self.gojSize.height)
                        .position(x: w / 2, y: floorY + 6 - Self.gojSize.height / 2)
                        .animation(.spring(response: 0.45, dampingFraction: 0.7), value: moodMet)
                }
                GojPet(cheering: cheering, cheerFace: cheerFace, playID: playID, playSteps: playSteps,
                       sleepy: isToday && isNight,
                       resting: isPast && store.status(of: day) == .rest,
                       nudge: isToday && store.currentBatch.contains { !$0.isDoneToday },
                       onWake: { meiAwake = $0 },
                       wearing: store.worn)
                    .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
                    .scaleEffect(x: crouch ? 1.03 : 1, y: crouch ? 0.93 : 1, anchor: .bottom)
                    .offset(y: bounce ? -18 : 0)
                    .frame(width: Self.gojSize.width, height: Self.gojSize.height)
                    .remembers("mei", in: spots)
                    .opacity(dailyMood == nil ? 1 : 0)      // Mei is up there, asking
                    .position(x: w / 2, y: floorY + 6 - Self.gojSize.height / 2)
            }
        }
    }

    /// The day's first goal took care of Mei's mood, and its paws have arrived.
    private var moodMet: Bool { store.doneTodayCount > (shownPaws != nil && store.doneTodayCount == 1 ? 1 : 0) }

    // MARK: Goj notices the day

    var isNight: Bool {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "debug.gojGreet") == "night" { return true }
        if let part = UserDefaults.standard.string(forKey: "debug.dayPart") { return part == "night" }
        #endif
        let h = cal.component(.hour, from: Date())
        return h >= 22 || h < 5
    }

    // MARK: Goj's line

    var line: String {
        if isToday { return store.idleLine(asleep: isNight && !meiAwake) }
        let list = store.habits(on: day)
        return HomeHello.line(past: isPast, planned: !list.isEmpty, canFix: canFix, wins: store.wins(on: day),
                              rest: store.status(of: day) == .rest, didOne: list.contains { store.isDone($0, on: day) })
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
                    .font(Theme.font(Phone.small ? 31 : 38, .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isToday ? "Today" : "\(dayTitle). Back to today")
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 8)

            if undoFor != nil {
                undoPill
            } else if isToday && (store.canGoLow || store.lowHabit != nil) { lowButton }

            // The mood check-in: Mei's face for today, or a quiet one with a dot until you pick.
            if isToday {
                MoodButton(mood: store.moodToday, coat: GojCoat.current, landed: moodLanded, hidden: dailyMood != nil, spots: spots) {
                    showMood = true
                }
            }

            // Mei's jar (brain dump, 2026-12-15): the shelf's own star jar, with how many notes wait.
            JarButton(notes: store.brainDump.count, name: MeiName.shown) { showJar = true }

        }
        .padding(.leading, 24)
        .padding(.trailing, 20)              // the circles are 36 pt in 44: their edge is the cards' edge
        .padding(.top, 2)
        .padding(.bottom, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Low energy day (2026-12-21)

    /// One tap leaves one tiny habit for today; a tap again brings the list back.
    private var lowButton: some View {
        let on = store.lowHabit != nil
        return LowEnergyButton(on: on) {
            if on { endLow() } else {
                Haptics.tap()
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.startLowDay() }
                openSteps = nil
                say("That's okay. Just this one. It counts as a full day.", face: .rest, for: 4)
            }
        }
        .allowsHitTesting(!cheering)
    }

    func endLow() {
        Haptics.tap()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.endLowDay() }
    }

    /// Mei says a few words with a face, then goes back to the usual line.
    func say(_ words: String, face: GojPet.Face, for seconds: Double = 2.6, spoken: Bool = true) {
        celebrationID += 1
        let cid = celebrationID
        play([(face, min(seconds, 2.4))])
        withAnimation(.easeInOut(duration: 0.25)) { cheer = words }
        if spoken { UIAccessibility.post(notification: .announcement, argument: words) }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            guard cid == celebrationID else { return }
            withAnimation(.easeInOut) { cheer = nil }
        }
    }

    // MARK: Cards

    private var board: some View {
        let later = isToday ? store.waitingForLater.count : 0
        let low = isToday ? store.lowHabit : nil
        return VStack(alignment: .leading, spacing: 10) {
            if rows.isEmpty {
                emptyState
            } else {
                chainList(rows)
            }

            // The three are done and stay: more only when asked for, and the day's good thing right here.
            let more = isToday ? store.nextSetSize : 0
            if more > 0 {
                quietPill(more == 1 ? "1 more, if you want" : "\(more) more, if you want", icon: "chevron.down") {
                    showMore = false
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.showNextSet() }
                }
                .padding(.top, 4)
                .allowsHitTesting(!cheering)
                goodRow
            }

            if !isPast && !rows.isEmpty {
                if let low {
                    // Nothing to add or look through on a low energy day.
                    HStack(spacing: 10) {
                        if !low.isDoneToday {
                            quietPill("Another one", icon: "arrow.triangle.2.circlepath") {
                                openSteps = nil
                                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.swapLowHabit() }
                            }
                        }
                        quietPill(low.isDoneToday ? "I want to do more" : "Show all", icon: "chevron.down") { endLow() }
                    }
                    .padding(.top, 6)
                    .allowsHitTesting(!cheering)
                } else {
                    addGoalRow.padding(.top, 6)
                }
                if isToday && rows.contains(where: { !$0.isDoneToday }) { sitRow }
                if more == 0 { goodRow }
            }

            if isToday, plus.onSale, PlusTaste.isJustOver(end: MeiPlus.tasteEnd, active: plus.active) {
                quietPill("My gift is over. Keep Plus?", icon: "chevron.right") { showPlus = true }
                    .allowsHitTesting(!cheering)
            }
            if low == nil && isToday && store.offersYesterday() {
                quietPill("Did one yesterday? Tick it", icon: "chevron.right") {
                    if let y = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date())) { go(to: y) }
                }
                .accessibilityHint("Shows yesterday, so you can tick what you did")
                .allowsHitTesting(!cheering)
            } else if !isToday {
                quietPill("Back to today", icon: "chevron.right") { go(to: cal.startOfDay(for: Date())) }
            }

            // Under everything (owner, 2026-12-09), so the three habits get the room: a quiet
            // frosted pill, not a white one between the cards and "Add a goal".
            if low == nil && !store.habits.isEmpty {
              HStack(spacing: 10) {
               if later > 0, more == 0 {
                QuietPillButton(title: showMore ? "Show less" : "\(later) more later", icon: "chevron.down", turned: showMore) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showMore.toggle() }
                }
                .modifier(GoalPop(beat: pillBeat["later"] ?? 0))
                .remembers("later", in: spots)
                .id("later")
               }
                // Every goal in one place: Home only shows three at a time.
                QuietPillButton(title: "All goals", icon: "chevron.right") { showAllGoals = true }
                .modifier(GoalPop(beat: pillBeat["all"] ?? 0))
                .remembers("all", in: spots)
                .id("all")
                .accessibilityHint("Shows every goal, to change, delete or reorder")
              }
              .frame(maxWidth: .infinity)
              .padding(.top, 2)
            }

        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: rows.map(\.id))
    }

    @ViewBuilder private var goodRow: some View {
        if isToday && store.asksForGoodThing && !cheering {
            GoodThingRow { showGood = true }
                .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    /// Six seconds after a tick, beside the day's title: over the page it covered a goal.
    @ViewBuilder private var undoPill: some View {
        if let habit = undoFor {
            UndoPill(goal: habit.title, action: undo)
            .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
        }
    }

    // MARK: A new goal comes home (`GoalFlight.swift`)

    private func spot(of id: UUID) -> GoalSpot {
        if rows.contains(where: { $0.id == id }) { return .card }
        return isToday && store.waitingForLater.contains { $0.id == id } ? .later : .all
    }

    /// "Add" was tapped: the goal is saved at once, and the list opens a place for its card.
    private func addGoal(_ habit: Habit) {
        guard !reduceMotion else {
            store.add(habit)
            say(spot(of: habit.id).words, face: .happy)
            return
        }
        landing = habit.id
        play([(.lookDown, GoalGather.seconds + GoalFlightView.seconds + 0.2)])
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { store.add(habit) }
    }

    private func bringIntoView(_ id: UUID, page: ScrollViewProxy) {
        let spot = spot(of: id)
        let frame = spots[spot == .card ? id.uuidString : spot.key]
        let screen = UIScreen.main.bounds.height
        if let frame, frame.minY > 110, frame.maxY < screen - 120 { return }
        withAnimation(.easeInOut(duration: 0.26)) {
            if spot == .card { page.scrollTo(id, anchor: .center) } else { page.scrollTo(spot.key, anchor: .center) }
        }
    }

    func place(for habit: Habit) -> (at: CGPoint, spot: GoalSpot)? {
        let spot = spot(of: habit.id)
        return spots[spot == .card ? habit.id.uuidString : spot.key].map { (CGPoint(x: $0.midX, y: $0.midY), spot) }
    }

    /// The card is there: Home's own takes over and the clear New goal page goes.
    private func goalLanded(_ habit: Habit) {
        let spot = spot(of: habit.id)
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            landing = nil
            showAdd = false
        }
        Haptics.typeTick()
        if spot == .card { kick(card: habit.id) } else { pillBeat[spot.key, default: 0] += 1 }
        if !cheering { say(spot.words, face: .happy) }
    }

    func go(to d: Date) { withAnimation(.easeInOut(duration: 0.25)) { day = d } }

    /// A quiet frosted pill on its own row, like "N more later".
    private func quietPill(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        QuietPillButton(title: title, icon: icon, action: action)
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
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
                          editable: isToday || canFix,
                          tilt: Self.tilts[i % Self.tilts.count],
                          kick: cardKicks[habit.id],
                          // Hold a card to change it (owner, 2026-12-19: straight to edit, no menu).
                          onHold: { editingHabit = habit },
                          onStart: isToday ? { startWithMei(habit) } : nil,
                          steps: stepsControl(habit),
                          note: isToday || canFix ? store.weekLine(habit, on: day) : nil, spots: spots) {
                    kick(card: habit.id)
                    if i > 0 { kick(chain: list[i - 1].id) }
                    if i < list.count - 1 { kick(chain: habit.id) }
                    if isToday { tick(habit) } else if canFix { tickYesterday(habit) } else { Haptics.tap() }
                }
                .accessibilityAction(named: "Edit") { editingHabit = habit }
                .background(alignment: .top) {
                    if peek == habit.id {
                        CoatImage("GojPeekCheer").scaledToFit().frame(width: 96)
                            .offset(x: -44, y: -50)         // clear of "Undo"
                            .transition(reduceMotion ? .opacity : .offset(y: 60))
                            .accessibilityHidden(true)
                    }
                }
                .zIndex(2)
                .opacity(landing == habit.id ? 0 : 1)
                .remembers(habit.id.uuidString, in: spots)
                .id(habit.id)
                .transition(landing == habit.id ? .identity : arrive(i))
                if i < list.count - 1 {
                    ChainLinks(kick: chainKicks[habit.id],
                               label: "Shake the chain under \(habit.title)") {
                        Haptics.tap()
                        kick(chain: habit.id)
                        kick(card: habit.id)
                        kick(card: list[i + 1].id)
                    }
                    .zIndex(1)
                    .transition(reduceMotion ? .opacity
                                : .asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.2).delay(0.16 + 0.07 * Double(i % 3))),
                                              removal: .opacity.animation(.easeOut(duration: 0.12))))
                }
            }
        }
        .padding(.top, 6)
    }

    /// The play button on a card: Sit with Mei for that goal, two minutes picked. Starting is the hard part.
    private func startWithMei(_ habit: Habit) {
        // Right after a tick too: the cheer ends here, and what it still owes waits for Home.
        if cheering || undoFor != nil { stopParty() } else { Haptics.tap() }
        focusHabit = habit
        focusMinutes = 2
        showFocus = true
    }

    /// New cards rise into place one after another, from the top; old ones step aside at once.
    private func arrive(_ i: Int) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .offset(y: 26).combined(with: .scale(scale: 0.92, anchor: .top)).combined(with: .opacity)
                .animation(.spring(response: 0.42, dampingFraction: 0.74).delay(0.07 * Double(i % 3))),
            removal: .scale(scale: 0.96).combined(with: .opacity).animation(.easeOut(duration: 0.14)))
    }

    /// A split habit on today's list: a tap opens it into its steps instead of ticking it.
    private func stepsControl(_ habit: Habit) -> ChainCard.Steps? {
        guard isToday, habit.currentStep != nil else { return nil }
        return ChainCard.Steps(open: openSteps == habit.id, toggle: {
            Haptics.tap()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { openSteps = openSteps == habit.id ? nil : habit.id }
        }, done: { stepDone(habit) }, undo: { store.undoStep(habit) })
    }

    /// One step is a small win: Mei looks happy and says how many are left. The last one ticks the habit.
    private func stepDone(_ habit: Habit) {
        guard store.takeStep(habit) else {
            openSteps = nil
            kick(card: habit.id)
            tick(habit)
            return
        }
        guard !cheering, let left = store.habits.first(where: { $0.id == habit.id }).map({ $0.steps.count - $0.stepsDone() }) else { return }
        say(left == 1 ? "Nice. One step left." : "Nice. \(left) steps left.", face: .happy)
    }

    func kick(card id: UUID) {
        guard !reduceMotion else { return }
        let k = nextKick("card-\(id)")
        cardKicks[id] = k
        DispatchQueue.main.asyncAfter(deadline: .now() + Keyframes.swingDuration + 0.05) {
            if cardKicks[id] == k { cardKicks[id] = nil }
        }
    }

    func kick(chain id: UUID) {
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
        SitRow(name: MeiName.shown, animate: !reduceMotion) {
            focusHabit = nil
            focusMinutes = 10
            showFocus = true
        }
    }

    /// With the free goals all in use this opens Mei Plus instead (the row says so with its tag).
    func addTapped() {
        if store.goalsFull { wantsGoal = true; showPlus = true } else { showAdd = true }
    }

    private var addGoalRow: some View { AddGoalRow(full: store.goalsFull, animate: !reduceMotion, action: addTapped) }

    private var emptyState: some View { EmptyDay(past: isPast, noGoals: store.habits.isEmpty, add: addTapped) }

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
        case .closet: return "\(MeiName.shown)'s closet"
        }
    }
}

private struct HomeScroll: PreferenceKey {
    static var defaultValue: CGFloat = 59
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = min(value, nextValue()) }
}

/// One showing of "Day done", with the three habits it posts.
struct DayDoneShow: Identifiable {
    let id = UUID()
    var habits: [Habit]
}

struct KeepsakeGift: Identifiable { let id: Int }      // the month, 1 to 12
