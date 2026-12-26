import StoreKit
import SwiftUI

/// Home, in the periwinkle style (owner, 2026-12-07): the white status card and Goj's scene on a bold
/// periwinkle page, then the day's title and the tiny things as calm, straight white cards grouped by
/// time of day, each with a chunky check that turns green and "+5 paws". "Add a goal" ends the list.
struct HomeView: View {
    @EnvironmentObject private var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared      // redraws the "Plus" tag when it changes
    @EnvironmentObject private var nav: GojNav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false
    @State private var landing: UUID?                // a new goal whose card is still on its way here
    @State private var spots = FrameBox()
    @State private var pillBeat: [String: Int] = [:]
    @State private var editingHabit: Habit?
    @State private var showStreak = false
    @State private var showJourney = false
    @State private var showMore = false
    @State private var showAllGoals = false
    @State private var showCloset = false
    @State private var showSettings = false
    @State private var showPlus = false
    @State private var showTaste = false            // Mei's gift of two days of Plus
    @State private var closetOnSets = false
    @State private var keepsake: KeepsakeGift?      // Mei brings the month's keepsake
    @State private var shelfOnKeepsakes = false
    @State private var hadExtra = false             // the week, a keepsake or a gift: one a visit
    @State private var extraWaited = false
    @State private var nextTurn = 0
    @State private var onHome = false
    @State private var undoFor: Habit?              // the goal just ticked, while "Undo" shows
    @State private var undoTurn = 0
    @State private var peek: UUID?                  // Mei looks over this card
    @State private var crouch = false
    @AppStorage(OutfitSet.seenKey) private var seenSet = ""
    @State private var wantsGoal = false        // the paywall was opened by "Add a goal"
    @State private var showJar = false
    // The day's first mood check-in (`DailyMood.swift` has the rule).
    @ObservedObject private var daily = DailyMood.shared
    @State private var dailyMood: DailyMoodShow?
    @State private var moodLanded = 0           // the picked face reached its place beside "Today"
    @State private var moodPaws = 0             // what that check-in earned, flown when Home is back
    @State private var awayDays = 0
    @State private var meiAwake = false     // woken up at night
    @State private var toTop = 0
    @State private var calmWait: Task<Void, Never>?
    @State private var showGood = false
    @State private var showMood = false
    @State private var showFocus = false
    @State private var focusHabit: Habit?
    @State private var focusMinutes = 10
    @State private var openSteps: UUID?          // the habit showing its tiny steps
    @Environment(\.requestReview) private var requestReview
    /// Asked once, after the 7-day streak moment closes: a good day, never in the middle of a task.
    @AppStorage("goj.rating.asked") private var ratingAsked = false
    @State private var shortcut: HomeShortcut?

    /// Another screen is over Home, or the page is scrolled past the scene: everything that moves
    /// there stops until it can be seen again.
    @State private var scenePassed = false
    private var coverUp: Bool {
        showAdd || showAllGoals || editingHabit != nil || showStreak || showJourney || showCloset || showSettings
            || showJar || showGood || showMood || showFocus || recap != nil || moment != nil || dayDone != nil || dailyMood != nil || showPlus || showTaste || keepsake != nil
    }

    // Goj and the celebration
    @State private var cheering = false
    @State private var bounce = false
    @State private var cheer: String?
    @State private var confetti = 0
    @State private var shownPaws: Int?           // holds the old number until the "+5" lands
    @State private var shownTrip: Int?           // and the old trip, when that tick finished it
    @State private var flyers: [Flyer] = []
    @State private var pawLanded = 0                  // each "+5" that reaches the level bar
    @State private var journeyFrom: CGRect?
    @State private var journeyArrives = false             // opened by the tick that finished a trip
    @State private var celebrationID = 0
    @State private var moment: GojMoment?
    @State private var dayDone: DayDoneShow?             // "Day done": the day's three, posted
    @State private var recap: WeekRecap?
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
    @State private var pillFade = 1.0            // the streak pill and the menu, gone before they reach the clock

    private var cal: Calendar { Calendar.current }
    private var isToday: Bool { cal.isDateInToday(day) }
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
        .overlay { flyerLayer }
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
                streakLabel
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
            meiWords(cheer ?? line)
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
            levelBar
                .padding(.top, 10)
                .padding(.bottom, 4)
        }
    }

    /// One line whenever it fits, a touch smaller if that is what it takes, so the goals start higher.
    private func meiWords(_ words: String) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(words).font(Theme.font(16, .heavy)).lineLimit(1)
            Text(words).font(Theme.font(14, .heavy)).lineLimit(1)
            Text(words).font(Theme.font(16, .heavy))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// "N day streak" at the top; words instead of a zero.
    private var streakLabel: some View {
        HStack(spacing: 6) {
            SoftPaw().fill(Theme.action).frame(width: 16, height: 16)
            Text(store.streakWords)
                .font(Theme.font(14, .heavy))
                .foregroundStyle(Theme.ink)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 32)
        .background(Capsule().fill(Theme.periWash))         // solid: the lantern's cord showed through it
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.streakWords)
        .accessibilityAddTraits(.isHeader)
    }

    /// The paws toward the next place, under Goj's feet, and the gift button at the bar's end.
    /// It said "Lv.N" too until 2026-12-23: only paws and stars are counted now.
    private var levelBar: some View {
        let trip = shownTrip ?? store.tripIndex
        let cost = Trip.cost(trip)
        let value = shownPaws ?? store.paws
        let fraction = min(1, CGFloat(value) / CGFloat(cost))
        // What the paws are for, in words (2026-12-26): how many are left, and where they lead.
        let left = max(0, cost - value)
        let next = Souvenir.all.indices.contains(trip) ? Souvenir.all[trip].place : "a gift"
        return HStack(spacing: 8) {
          // The bar opens Goj's journey: the same paws, as a walk on the map.
          Button {
            Haptics.typeTick()
            openJourney()
          } label: {
            HStack(spacing: 8) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.peri.opacity(0.28))
                        // Paws are the page's one warm colour: the bar fills in gold.
                        Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD27A), Theme.paw],
                                                      startPoint: .leading, endPoint: .trailing))
                            .overlay {          // a flash of light as the paws land in it
                                Capsule().fill(Color.white)
                                    .keyframeAnimator(initialValue: 0.0, trigger: pawLanded) { light, glow in
                                        light.opacity(glow)
                                    } keyframes: { _ in
                                        LinearKeyframe(0.75, duration: 0.08)
                                        CubicKeyframe(0, duration: 0.5)
                                    }
                            }
                            .frame(width: max(10, g.size.width * fraction))
                            .opacity(fraction > 0 ? 1 : 0)
                    }
                }
                .frame(height: 14)
                HStack(spacing: 3) {
                    Text("\(left)")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(left)))
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 15, height: 15)
                        .keyframeAnimator(initialValue: 1.0, trigger: pawLanded) { paw, size in
                            paw.scaleEffect(size)
                        } keyframes: { _ in
                            SpringKeyframe(1.7, duration: 0.14, spring: .snappy)
                            SpringKeyframe(1.0, duration: 0.4, spring: .bouncy)
                        }
                        .remembers("paw", in: spots)
                    Text("to \(next)")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.ink)
                }
                .fixedSize()
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)                   // medium: was 32 tall in a 270 pt row (owner, 2026-12-11)
            .background(
                Capsule().fill(Theme.pill)
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
            )
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)
            .frame(minHeight: 44)                // touch target
            .contentShape(Rectangle())
            .padding(.vertical, -2)
          }
          .buttonStyle(PressScale())
          .remembers("bar", in: spots)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("\(store.pawsPerTrip - store.paws) paws to \(store.nextPlace ?? "the next gift")")
          .accessibilityHint("Opens \(MeiName.shown)'s journey")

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
                        if store.giftsReady > 0 || newSet != nil {
                            Circle().fill(Theme.badge).frame(width: 8, height: 8).offset(x: 1, y: -1)
                        }
                    }
                    .padding(2)                     // 44 pt touch target
                    .contentShape(Rectangle())
                    .padding(-2)
            }
            .buttonStyle(PressScale())
            .accessibilityLabel(store.giftsReady > 0 ? "Open your gift" : "Shop: \(MeiName.shown)'s closet\(newSet.map { ". New outfit: \($0.name)" } ?? "")")
        }
        .padding(.horizontal, 24)            // the same edges as the cards under it
    }

    /// This month's outfit, until its tab in the closet was looked at once.
    private var newSet: OutfitSet? { OutfitSet.ofMonth().flatMap { $0.id == seenSet ? nil : $0 } }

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

    private var isNight: Bool {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "debug.gojGreet") == "night" { return true }
        if let part = UserDefaults.standard.string(forKey: "debug.dayPart") { return part == "night" }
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
        .trip(trips: store.tripIndex, stars: store.giftStars,
              souvenir: (1...Souvenir.all.count).contains(store.tripIndex) ? Souvenir.all[store.tripIndex - 1] : nil)
    }

    /// The journey grows out of the paws bar; with the bar scrolled away it slides up like any page.
    private func openJourney(arriving: Bool = false) {
        let barFrame = spots["bar"] ?? .zero
        let seen = barFrame.minY > 40 && barFrame.maxY < UIScreen.main.bounds.height - 60
        journeyFrom = seen && !reduceMotion ? barFrame : nil
        journeyArrives = arriving
        var quiet = Transaction()
        quiet.disablesAnimations = journeyFrom != nil
        withTransaction(quiet) { showJourney = true }
    }

    /// The app was closed while Sit with Mei was running: back to the timer, or nobody could find it.
    private func reopenFocus() {
        guard store.focusSession != nil, !coverUp else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {      // after the opening screen has gone
            if store.focusSession != nil, !coverUp, shortcut == nil { showFocus = true }
        }
    }

    private func greet() {
        awayDays = 0
        let today = cal.startOfDay(for: Date())
        guard greetedDay != today.timeIntervalSinceReferenceDate else { return }
        greetedDay = today.timeIntervalSinceReferenceDate
        let last = lastOpenDay > 0 ? Date(timeIntervalSinceReferenceDate: lastOpenDay) : nil
        lastOpenDay = today.timeIntervalSinceReferenceDate
        var away = last.map { cal.dateComponents([.day], from: $0, to: today).day ?? 0 } ?? 1
        var morning = MeiLines.Part.now == .morning
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "debug.gojGreet") {
        case "back": away = 3
        case "week": away = 8
        case "morning": away = 1; morning = true
        case "hello": away = 1; morning = false
        default: break
        }
        #endif
        awayDays = away
        guard !isNight, away >= 1 else { return }

        var steps: [(GojPet.Face, Double)]
        if away >= 7 {
            // A week or more away: the hug gets its own screen.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { if isToday, moment == nil, !coverUp { moment = .hug } }
            return
        } else if away >= 2 {
            steps = [(.miss, 2.6)]
        } else if morning {
            steps = [(.yawn, 1.1), (.stretch, 1.2), (.wave, 1.3)]
        } else {
            steps = [(.wave, 1.6)]
            // Asking for the first tick: with the pose that goes with it.
            if line == MeiMood.of().ask { steps = [(.wave, 1.0), (MeiMood.of().face, 1.8)] }
        }
        if store.giftsReady > 0 { steps.append((.surprised, 1.2)) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {      // after the opening screen has gone
            guard isToday, !cheering, dailyMood == nil else { return }     // the mood check-in is a hello of its own
            play(steps)
            celebrationID += 1
            let cid = celebrationID
            cheer = line            // the visit's own line: nothing changes when the hello is over
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
            }
        }
    }

    // MARK: The day's first mood check-in

    /// One full screen for each opening: either the mood, or what else is due. `DailyMood.door` decides.
    private func askMood(after wait: Double) {
        #if DEBUG
        if let film = FilmCue.name, !film.hasPrefix("mood") { return }
        // `-debug.play moodday`: each cue is the next tap: close the big screen, the small card, the pick.
        if FilmCue.name == "moodday" {
            FilmCue.wait {
                filmStep += 1
                if moment != nil { moment = nil }
                else if dailyMood != nil { NotificationCenter.default.post(name: DailyMoodView.filmTap, object: nil) }
                else if daily.hasCard() { openMood(.home) }
            }
        }
        #endif
        let away = awayDays
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            var facts = DailyMood.Facts()
            facts.shownOn = daily.shownOn
            facts.checkedIn = store.moodToday != nil
            facts.firstDay = cal.isDateInToday(store.startDate)
            facts.bigOneDue = bigOneDue || away >= 7
            facts.cameToDo = daily.cameToDo()
            facts.busy = coverUp || cheering || cheer != nil || shortcut != nil || showSouvenirs || !isToday || !daily.isFresh()
            facts.onBreak = store.breakUntil != nil
            facts.active = UIApplication.shared.applicationState != .background
            #if DEBUG
            if UserDefaults.standard.string(forKey: "debug.gojMoment") != nil { facts.bigOneDue = true }
            #endif
            switch DailyMood.door(facts) {
            case .full: openMood(SplashView.isUp ? .splash : .home)
            case .card: inviteWhenCalm()
            case .later, .none: break
            }
        }
    }

    /// Something with its own screen is waiting to be shown on this opening.
    private var bigOneDue: Bool {
        owesBig || extraDue || store.focusSession != nil
    }

    private func openMood(_ start: DailyMoodShow.Start) {
        guard !coverUp else { return }
        daily.markShown()
        toTop += 1                  // Home's face and Mei have to be where the ending flies to
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            guard !coverUp else { return }
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { dailyMood = DailyMoodShow(start: start, button: spots["mood"], mei: spots["mei"]) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { daily.dropCard() }
        }
    }

    /// The small card, once nothing has been open, playing or on its way for a moment. What was due
    /// goes first; if it never comes (it can wait for a better time), the card stops waiting for it.
    private func inviteWhenCalm() {
        calmWait?.cancel()
        calmWait = Task { @MainActor in
            var calm = 0, waited = 0
            while calm < 3 {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled, store.moodToday == nil, daily.shownOn != HabitStore.dayKey(Date()) else { return }
                waited += 1
                let free = isToday && !coverUp && shortcut == nil && !showSouvenirs && !cheering && cheer == nil
                    && UIApplication.shared.applicationState == .active
                calm = free && (!bigOneDue || waited > 30) ? calm + 1 : 0
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) { daily.showCard() }
        }
    }

    /// At the pick: saved at once. Home already says Mei's line behind the moment; the paws wait.
    private func savedMood(_ mood: Mood) {
        shownPaws = store.paws
        shownTrip = store.tripIndex
        moodPaws = store.checkIn(mood)
        celebrationID += 1
        cheer = mood.line
    }

    /// The picked face has landed beside "Today" and Mei is back in place.
    private func moodDone(_ mood: Mood?) {
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { dailyMood = nil }
        hadExtra = true             // nothing else big right behind it
        guard let mood else { return }
        moodLanded += 1
        say(mood.line, face: mood.homeFace, for: 3, spoken: false)
        let cid = celebrationID
        if moodPaws > 0, !mood.isHard, !reduceMotion { flyMoodPaws(cid) } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil; shownTrip = nil }
        }
        if !mood.isHard { DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { tellWaitingFind() } }
    }

    /// "+5" from the face up to the level bar, as from a tick.
    private func flyMoodPaws(_ cid: Int) {
        fly(from: spots["mood"], amount: moodPaws, for: 0.8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil; shownTrip = nil }
            pawLanded += 1
            Haptics.tap()
        }
    }

    // MARK: Goj's line

    private var line: String {
        if isToday { return store.idleLine(asleep: isNight && !meiAwake) }
        let list = store.habits(on: day)
        if isPast {
            if canFix, !list.isEmpty, store.wins(on: day) == 0 { return "Did you do one yesterday? Tap it. It still counts." }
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
                Button {
                    Haptics.tap()
                    showMood = true
                } label: {
                    Group {
                        if let mood = store.moodToday {
                            MoodFace(mood: mood, size: 34).offset(y: -1)
                        } else {            // like the jar beside it: her head on a white circle, no dot that calls
                            Image("Coat" + (GojCoat.current.suffix.isEmpty ? "White" : GojCoat.current.suffix))
                                .resizable().scaledToFit()
                                .frame(width: 27, height: 27)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                        }
                    }
                        .keyframeAnimator(initialValue: 1.0, trigger: moodLanded) { face, size in
                            face.scaleEffect(size)
                        } keyframes: { _ in
                            SpringKeyframe(1.32, duration: 0.12, spring: .snappy)
                            SpringKeyframe(1.0, duration: 0.45, spring: .bouncy)
                        }
                        .frame(width: 44, height: 44)
                        .remembers("mood", in: spots)
                        .opacity(dailyMood == nil ? 1 : 0)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(store.moodToday.map { "Today's mood: \($0.label). Change it" } ?? "Check in with your mood")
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
            .accessibilityLabel(store.brainDump.isEmpty ? "\(MeiName.shown)'s jar. Drop a thought in"
                                : "\(MeiName.shown)'s jar, \(store.brainDump.count) notes")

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
        return Button {
            if on { endLow() } else {
                Haptics.tap()
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.startLowDay() }
                openSteps = nil
                say("That's okay. Just this one. It counts as a full day.", face: .rest, for: 4)
            }
        } label: {
            // In words (2026-12-26): the battery alone looked like the phone's.
            ViewThatFits(in: .horizontal) {
                lowWords("Just one today", on: on)
                lowWords("Just one", on: on)
                lowWords(nil, on: on)
            }
        }
        .buttonStyle(PressScale())
        .allowsHitTesting(!cheering)
        .accessibilityLabel(on ? "Low energy day is on. Show all of today" : "Low energy day. Show just one tiny goal")
    }

    private func lowWords(_ words: String?, on: Bool) -> some View {
        HStack(spacing: 5) {
            Image("icon-battery").resizable().scaledToFit().frame(width: 24, height: 24)
            if let words {
                Text(words).font(Theme.font(14, .heavy)).foregroundStyle(Theme.ink).lineLimit(1).fixedSize()
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.leading, words == nil ? 6 : 8)
        .padding(.trailing, words == nil ? 6 : 12)
        .frame(height: 36)
        .background(Capsule().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
        .overlay { if on { Capsule().strokeBorder(Theme.action, lineWidth: 3) } }
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }

    private func endLow() {
        Haptics.tap()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.endLowDay() }
    }

    /// Mei says a few words with a face, then goes back to the usual line.
    private func say(_ words: String, face: GojPet.Face, for seconds: Double = 2.6, spoken: Bool = true) {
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
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(Theme.pill))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .modifier(GoalPop(beat: pillBeat["later"] ?? 0))
                .remembers("later", in: spots)
                .id("later")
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
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(Theme.pill))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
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
            Button(action: undo) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.uturn.backward").font(.system(size: 13, weight: .heavy)).accessibilityHidden(true)
                    Text("Undo").font(Theme.font(15, .heavy))
                }
                .foregroundStyle(Theme.action)
                .fixedSize()
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Capsule().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .accessibilityLabel("Undo: \(habit.title)")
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

    private func place(for habit: Habit) -> (at: CGPoint, spot: GoalSpot)? {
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

    private func go(to d: Date) { withAnimation(.easeInOut(duration: 0.25)) { day = d } }

    /// A quiet frosted pill on its own row, like "N more later".
    private func quietPill(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 6) {
                Text(title).font(Theme.font(14, .heavy))
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .heavy))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .frame(minHeight: 36)
            .background(Capsule().fill(Theme.pill))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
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
            focusMinutes = 10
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
                    Text("Sit with \(MeiName.shown)")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                    Text("Hard to start? \(MeiName.shown) works beside you.")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(.white)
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
        .accessibilityLabel("Sit with \(MeiName.shown). Focus together")
    }

    /// With the free goals all in use this opens Mei Plus instead (the row says so with its tag).
    private func addTapped() {
        if store.goalsFull { wantsGoal = true; showPlus = true } else { showAdd = true }
    }

    /// The last row of the list: a pressed-in row on the page that opens Quick add.
    private var addGoalRow: some View {
        Button {
            Haptics.tap()
            addTapped()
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
                if store.goalsFull {
                    // Why the tag is there, once every free place is taken.
                    Text("\(MeiPlus.freeGoals) free goals in use").font(Theme.font(13, .bold)).foregroundStyle(.white)
                        .multilineTextAlignment(.trailing)
                    PlusTag(onBlue: true).padding(.trailing, 4)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periInset))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPress(animate: !reduceMotion))
        .accessibilityLabel(store.goalsFull ? "Add a goal. More than \(MeiPlus.freeGoals) goals come with Mei Plus" : "Add a goal")
    }

    @ViewBuilder
    private var emptyState: some View {
        Group {
            if isPast {
                Text("Nothing was planned. That's fine.")
                    .font(Theme.font(16, .heavy))
                    .onPill()
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                VStack(spacing: 12) {
                    Text(store.habits.isEmpty ? "What's one tiny thing?" : "Nothing to do today. Enjoy it.")
                        .font(Theme.font(16, .heavy))
                        .onPill()
                    Button("Add a goal") { addTapped() }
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

    #if DEBUG
    /// `-debug.play tick|steps|low|day|goal`: does the taps by itself when `FilmCue` says so, to film the
    /// motion (`tabs` is in `GojRootView`).
    @State private var filmStep = 0
    private func playForCamera() {
        guard let name = FilmCue.name, !name.hasPrefix("mood"), name != "tabs", name != "me", name != "taste", name != "keepsake" else { return }
        FilmCue.wait {
            func at(_ t: Double, _ run: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + t, execute: run) }
            switch name {
            case "tick":
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                at(1) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } }
            case "steps":
                if var h = store.currentBatch.first {
                    if h.isDoneToday { store.toggle(h) }
                    h = store.habits.first { $0.id == h.id } ?? h
                    h.steps = ["Find the glass", "Fill it up", "Drink it"]
                    store.update(h)
                    for _ in 0..<2 { store.undoStep(h) }
                    at(0.5) { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { openSteps = h.id } }
                }
                for i in 0..<3 { at(1.5 + Double(i) * 1.3) { NotificationCenter.default.post(name: StepBox.filmTap, object: nil) } }
            case "low":
                for h in store.habits where h.isDoneToday { store.toggle(h) }
                at(0.5) { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.startLowDay() } }
                at(2) { endLow() }
            case "goal":        // each cue is a step: open, another area, an idea, "Add"
                let step = filmStep % 4
                filmStep += 1
                if step == 0 { addTapped() } else { NotificationCenter.default.post(name: AddHabitView.filmTap, object: step) }
            case "two":                         // two goals one second apart, the first one finishing a trip
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                store.openGifts()
                store.addPaws(max(0, store.pawsPerTrip - store.paws - 5))
                for i in 0..<2 { at(1 + Double(i)) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } } }
            case "undo":                        // a tick that finishes a trip, taken back two seconds later
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                store.openGifts()
                store.addPaws(max(0, store.pawsPerTrip - store.paws - 5))
                at(1) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { tick(h) } }
                at(3) { undo() }
            case "set":                         // all three, one after the other, then three more
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                for i in 0..<3 { at(1 + 1.4 * Double(i)) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } } }
                at(17) { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.showNextSet() } }
            case "journey": openJourney()       // the next cues are the journey's own
            case "journeytrip":                 // one tick from the next place: the tick, the way there, the gift
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                store.openGifts()
                store.addPaws(max(0, store.pawsPerTrip - store.paws - 5))
                UserDefaults.standard.set(Double(store.tripIndex) + 0.55, forKey: JourneyView.seenKey)
                at(1) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } }
            case "day":
                at(0.5) { go(to: cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date()))!) }
                at(2) { go(to: cal.startOfDay(for: Date())) }
            default: break
            }
        }
    }
    #endif

    private func tick(_ habit: Habit) {
        let wasDone = habit.isDoneToday
        let before = store.paws
        let tripBefore = store.tripIndex
        let totalBefore = store.pawsEver
        let left = store.currentBatch.filter { !$0.isDoneToday }
        let finishesSet = left.count == 1 && left[0].id == habit.id
        var finishedTrip = false
        if !wasDone {
            // The bar and Mei's words hold still until the celebration changes them; without this the
            // new trip's numbers and the next idle line flash for a frame.
            shownPaws = before
            shownTrip = tripBefore
            if cheer == nil { cheer = line }
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            finishedTrip = store.toggle(habit)
        }
        if wasDone { return stopParty() }       // un-ticked: no party, and one that was on its way is off
        // After the cheer: a dance and a proud pose for the whole set, the coin on a big streak day, or
        // Mei's mood of the day, taken care of by the first tick.
        var after: [(GojPet.Face, Double)] = []
        if finishesSet {
            if store.owedDayDone == nil {       // under "Day done" the dance would happen unseen
                if !reduceMotion { for _ in 0..<3 { after += [(.dance1, 0.3), (.dance2, 0.3)] } }
                after.append((.proud, 1.6))
            }
        } else if store.owedStreak() != nil {
            after = [(.streak, 2.0)]
        } else if store.tickHelpsMei {
            // On her spot: she walked to the bowl for a day, and the owner had it taken off Home.
            after = [(MeiMood.of().thanksFace, 1.8)]
        }
        // What this tick really earned: 5 for the habit, more when it also finished a daily bonus.
        let earned = store.pawsEver - totalBefore
        celebrate(habit, pawsBefore: before, tripBefore: tripBefore, earned: max(earned, store.pawsPerHabit),
                  bigger: finishedTrip, then: after,
                  words: store.lowHabit?.id == habit.id ? "That's enough for today. It counts as a full day." : nil)
    }

    /// Everything a tick started stops: a wrong tap was taken back, or she is asked to sit down with you.
    private func stopParty() {
        Haptics.tap()
        celebrationID += 1
        undoFor = nil
        peek = nil
        flyers = []
        withAnimation(.easeOut(duration: 0.2)) {
            cheering = false
            crouch = false
            shownPaws = nil
            shownTrip = nil
            cheer = nil
        }
        play([(.lookDown, 0.8)])
        if owesBig { showNext(after: 2) }
    }

    /// A habit done yesterday and ticked now: the usual cheer, and the streak it saved.
    private func tickYesterday(_ habit: Habit) {
        let wasDone = store.isDone(habit, on: day)
        let first = store.wins(on: day) == 0
        let before = store.paws, tripBefore = store.tripIndex, totalBefore = store.pawsEver
        if !wasDone {
            shownPaws = before
            shownTrip = tripBefore
            if cheer == nil { cheer = line }
        }
        var finishedTrip = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { finishedTrip = store.toggleYesterday(habit) }
        if wasDone { return stopParty() }
        let days = store.streak
        celebrate(habit, pawsBefore: before, tripBefore: tripBefore,
                  earned: max(store.pawsEver - totalBefore, store.pawsPerHabit), bigger: finishedTrip,
                  words: first && days > 1 ? "Got it. Your streak is \(days) days." : "Got it. That counts.")
    }

    /// One chain, so the eye has one place to go at a time (2026-12-26; before, the card, the jump, the
    /// confetti and the bowl all began at once): the card is ticked, the paws fly, Mei looks down and
    /// crouches, they land, and then she jumps.
    private func celebrate(_ habit: Habit, pawsBefore: Int, tripBefore: Int, earned: Int, bigger: Bool,
                           then after: [(GojPet.Face, Double)] = [], words: String? = nil) {
        celebrationID += 1
        let cid = celebrationID
        let flight = reduceMotion ? 0.0 : 0.8
        // Worked out now, said when the paws land. A daily bonus is named, so the extra paws are felt.
        let bonus = earned - store.pawsPerHabit
        let said = bigger ? "Trip done! A gift is waiting."
            : words ?? (bonus > 0 ? "Nice run. \(bonus) bonus paws." : store.cheerLine())

        Haptics.typeTick()
        offerUndo(habit)
        if !reduceMotion, !cheering {
            play([(.lookDown, flight + 0.3)])
            withAnimation(.easeOut(duration: 0.22).delay(flight - 0.3)) { crouch = true }
        }

        // "+5" floats from the check button up to the level bar, then the number changes.
        shownPaws = pawsBefore
        shownTrip = tripBefore
        fly(from: spots["check-\(habit.id)"], amount: earned, for: flight)
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.03) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil; shownTrip = nil }
            withAnimation(.easeInOut(duration: 0.25)) { cheer = said }
            Haptics.success()
            Chime.shared.play()
            confetti += 1
            cheerFace = [.cheer, .cheer2, .cheer3].filter { $0 != cheerFace }.randomElement() ?? .cheer
            cheering = true
            guard !reduceMotion else { return }
            pawLanded += 1
            withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { bounce = true; crouch = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) { bounce = false }
            }
            peekOver(habit)
        }
        // The day's three are posted right after her jump.
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.65) {
            if cid == celebrationID, isToday, !coverUp, store.owedDayDone != nil { postDay() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 2.2) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { cheering = false }
            guard !coverUp else { return }      // a find waits until Home is back (`tellWaitingFind`)
            // A dot on the road was reached: Mei tells what was there, once the cheer is over.
            let find = store.takeFind()
            if let find { tell(find) }
            let acts = (find == nil ? [] : [(GojPet.Face.surprised, 0.9)]) + after
            if !acts.isEmpty { play(acts) }
            // A find gets time to be read before the line goes back or a big moment opens.
            DispatchQueue.main.asyncAfter(deadline: .now() + (find == nil ? 1.8 : 3.0)) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
                showNext(after: 0.1)
            }
        }
    }

    /// A pill of paws from a place on the screen to the bar's paw.
    private func fly(from: CGRect?, amount: Int, for seconds: Double) {
        guard let from, let to = spots["paw"] else { return }
        let page = spots["page"]?.origin ?? .zero
        let f = Flyer(from: CGPoint(x: from.midX - page.x, y: from.midY - page.y),
                      to: CGPoint(x: to.midX - page.x, y: to.midY - page.y), amount: amount)
        flyers.append(f)
        DispatchQueue.main.async {
            withAnimation(.linear(duration: max(seconds, 0.01))) {      // its curves are in `PawFlight`
                if let i = flyers.firstIndex(where: { $0.id == f.id }) { flyers[i].landed = true }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds + 0.05) { flyers.removeAll { $0.id == f.id } }
    }

    /// "Undo" stays for six seconds after a tick.
    private func offerUndo(_ habit: Habit) {
        undoTurn += 1
        let turn = undoTurn
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { undoFor = habit }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            if turn == undoTurn { withAnimation(.easeOut(duration: 0.25)) { undoFor = nil } }
        }
    }

    private func undo() {
        guard let habit = undoFor.flatMap({ h in store.habits.first { $0.id == h.id } }), store.isDone(habit, on: day) else { return undoFor = nil }
        kick(card: habit.id)
        if isToday { tick(habit) } else { tickYesterday(habit) }
    }

    /// Scrolled down, her jump can't be seen: she looks over the card that was ticked.
    private func peekOver(_ habit: Habit) {
        guard let mei = spots["mei"], mei.midY < Phone.top + 40 else { return }
        withAnimation(.spring(response: 0.36, dampingFraction: 0.66)) { peek = habit.id }
        let cid = celebrationID
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            if cid == celebrationID { withAnimation(.easeIn(duration: 0.22)) { peek = nil } }
        }
    }

    private func tell(_ find: RoadFind) {
        Haptics.tap()
        withAnimation(.easeInOut(duration: 0.25)) { cheer = find.line }
        UIAccessibility.post(notification: .announcement, argument: find.line)
    }

    /// A find reached away from Home (a mood check-in, a focus round, a Lucky Paw card, the widget)
    /// is told a moment after Home can be seen again.
    private func tellWaitingFind() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            guard store.freshFind != nil, !coverUp, !cheering, cheer == nil, isToday,
                  let find = store.takeFind() else { return }
            celebrationID += 1
            let cid = celebrationID
            tell(find)
            play([(.surprised, 1.2)])
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
            }
        }
    }

    /// What Home still owes, one after the other, once nothing is open, playing or on its way: the day's three
    /// posted, a trip's arrival, a big streak day, a fresh start, the first goal. The store works out what is
    /// owed (2026-12-26), so a second quick tick, another screen or a closed app never loses one, a goal done
    /// in Sit with Mei or on the widget gets its moment too, and un-ticking takes it back.
    private func showNext(after wait: Double = 1.2) {
        nextTurn += 1
        let turn = nextTurn
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            guard turn == nextTurn, onHome, isToday, !coverUp, shortcut == nil, !showSouvenirs,
                  UIApplication.shared.applicationState == .active else { return }
            guard owesBig || extraDue else { return }
            guard !cheering, cheer == nil, store.freshFind == nil else { return showNext(after: 0.8) }
            if store.owedDayDone != nil {
                postDay()
            } else if store.owesArrival {
                if store.tripIndex <= Souvenir.all.count, !reduceMotion, !UIAccessibility.isVoiceOverRunning {
                    store.arrivalWasShown()
                    openJourney(arriving: true)         // Mei is seen getting there, then the gift
                } else { moment = tripMoment() }
            } else if let days = store.owedStreak() {
                moment = .streak(days)
            } else if store.owesFreshStart() {
                moment = .freshStart
            } else if store.owesFirstTick {
                moment = .firstHabit
            } else if !extraWaited {
                extraWaited = true                      // a breath after everything else
                showNext(after: 1.6)
            } else { showExtra() }
        }
    }

    private var owesBig: Bool {
        store.owedDayDone != nil || store.owesArrival || store.owedStreak() != nil || store.owesFreshStart() || store.owesFirstTick
    }

    private func postDay() {
        guard let first = store.owedDayDone else { return }
        store.dayDoneWasShown()
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { dayDone = DayDoneShow(habits: first) }
    }

    /// The week, the month's keepsake and Mei's gift of two days: one of them for each opening, and never
    /// before the day's first goal is done.
    private var extraDue: Bool {
        !hadExtra && store.doneTodayCount > 0 && store.giftsReady == 0 && store.focusSession == nil
            && (store.recapDue != nil || store.owedKeepsake() != nil || PlusTaste.isDue(store: store))
    }

    private func showExtra() {
        guard extraDue else { return }
        hadExtra = true
        if let due = store.recapDue {
            store.markRecapSeen(due)
            recap = due
        } else if let month = store.owedKeepsake() {
            keepsake = KeepsakeGift(id: month)
        } else { showTaste = true }
    }

    /// Mei Plus shows itself at most twice, ever, after a streak celebration (`PlusOffer`). If anything
    /// else has come up by then, it waits for another streak day.
    private func offerPlus(streak: Int) {
        guard PlusOffer.isDue(streak: streak, store: store) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            guard isToday, !coverUp, shortcut == nil, !showSouvenirs, store.owedStreak() == nil,
                  UIApplication.shared.applicationState == .active else { return }
            PlusOffer.countOffer()
            showPlus = true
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
                .modifier(PawFlight(t: f.landed ? 1 : 0, from: f.from, to: f.to))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The "+5" hops out of the tick, then sweeps up and over into the level bar's paw.
    private struct PawFlight: ViewModifier, Animatable {
        var t: CGFloat
        var from: CGPoint
        var to: CGPoint
        var animatableData: CGFloat { get { t } set { t = newValue } }

        func body(content: Content) -> some View {
            let hop = min(1, t / 0.3), out = 1 - (1 - hop) * (1 - hop)
            let start = CGPoint(x: from.x - 6, y: from.y - 34)
            let go = max(0, (t - 0.3) / 0.7), u = go * go * (1.6 - 0.6 * go), v = 1 - u      // gathers speed
            let bend = CGPoint(x: start.x + 4, y: to.y - 26)
            let p = t < 0.3 ? CGPoint(x: from.x + (start.x - from.x) * out, y: from.y + (start.y - from.y) * out)
                : CGPoint(x: v * v * start.x + 2 * v * u * bend.x + u * u * to.x,
                          y: v * v * start.y + 2 * v * u * bend.y + u * u * to.y)
            content
                .scaleEffect(t < 0.3 ? 0.3 + 0.85 * out : 1.15 - 0.65 * u)
                .rotationEffect(.degrees(-10 * Double(sin(.pi * u))))
                .opacity(t <= 0 ? 0 : 1)
                .position(p)
        }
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
