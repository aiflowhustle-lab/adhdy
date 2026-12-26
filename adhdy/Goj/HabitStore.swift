import Combine
import SwiftUI

// MARK: - Models

enum TimeOfDay: String, CaseIterable, Identifiable, Codable {
    case morning = "Morning", afternoon = "Afternoon", evening = "Evening", anytime = "Anytime"
    var id: String { rawValue }

    /// Icon asset shown next to the section title.
    var icon: String {
        switch self {
        case .morning: return "icon-sun"
        case .afternoon: return "icon-cloudsun"
        case .evening: return "icon-moon"
        case .anytime: return "icon-star"
        }
    }
}

enum RepeatRule: String, CaseIterable, Identifiable, Codable {
    case once = "Once", daily = "Every day", weekdays = "Weekdays"
    case days = "Pick days", perWeek = "Times a week"      // 2026-12-21, see HabitDays.swift
    var id: String { rawValue }
}

struct Habit: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var duration: String = ""            // e.g. "2 min"
    var icon: String = "icon-star"       // asset name
    var tileHex: UInt32 = 0xDDF2FD       // pastel tile behind the icon
    var time: TimeOfDay = .anytime
    var repeatRule: RepeatRule = .daily
    var steps: [String] = []
    var doneOn: Date? = nil
    var remindAt: Int? = nil             // minutes after midnight; nil = no reminder (added 2026-12-09)
    var stepsTaken: Int? = nil           // tiny steps done, in order, and the day they were (2026-12-21)
    var stepsOn: Date? = nil
    var weekdays: [Int]? = nil           // for "Pick days": 1 = Sunday (2026-12-21)
    var timesAWeek: Int? = nil           // for "Times a week"
    var addedOn: Date? = nil             // the day it was added; days before it never list it (2026-12-21)

    var tile: Color { Color(hex: tileHex) }

    var isDoneToday: Bool {
        guard let d = doneOn else { return false }
        return Calendar.current.isDateInToday(d)
    }
}

struct Completion: Codable {
    var habitID: UUID
    var date: Date
}

// MARK: - Store

final class HabitStore: ObservableObject {
    @Published private(set) var habits: [Habit] = []
    @Published private(set) var completions: [Completion] = [] { didSet { history = nil } }
    @Published private(set) var paws = 0              // points toward the current trip
    @Published private(set) var tripIndex = 0         // which adventure Goj is on
    @Published private(set) var giftsReady = 0        // finished trips not opened yet
    /// Stars inside the gifts not opened yet (already counted in `stars`; the trip screen shows them).
    @Published private(set) var giftStars = 0
    /// Every paw ever earned. Trips have different lengths, so it can't be worked out from them.
    @Published private(set) var pawsEver = 0
    /// Dots of the current trip already found. Un-ticking never takes a find back or gives it twice.
    @Published private(set) var dotsFound = 0
    /// The newest find Home has not told yet.
    @Published private(set) var freshFind: RoadFind?
    struct MoreSets: Codable { var day: String, count: Int }
    @Published private var moreSets: MoreSets?
    private var tickUndos: [TickUndo] = []

    // Added for Focus, Brain tools, Quests and Progress
    @Published private(set) var startDate = Date() { didSet { history = nil } }   // first launch, so days before it aren't "missed"
    @Published private(set) var stars = 0             // spent in Goj's closet
    @Published private(set) var focusSession: FocusSession? = nil
    @Published private(set) var focusLogs: [FocusLog] = []
    @Published private(set) var parkedThoughts: [String] = []
    /// Chore Wheel: spins left in this window, when they come back, and chores marked done.
    @Published private(set) var questDay: QuestDay? = nil
    /// The quest being won right now, saved but not yet shown as waiting.
    @Published private(set) var arriving: String? = nil
    @Published private(set) var choreLogs: [ChoreLog] = []
    @Published private(set) var waitingQuests: [WaitingQuest] = []
    private var lastWheelChore: Int?
    /// Lucky Paw cards: cards left in this window (its own counter), when they come back, and the card on the table.
    @Published private(set) var scratchCard: ScratchCard? = nil
    @Published private(set) var moods: [MoodEntry] = []
    @Published var brainDump: [ListItem] = [] { didSet { save() } }
    /// One good thing a day, written at the end of the day (2026-12-18). Never on the wheel.
    @Published private(set) var goodThings: [GoodThing] = []
    @Published var funMenu: [ListItem] = [] { didSet { save() } }
    @Published var windDown: [ListItem] = [] { didSet { save() } }
    @Published private(set) var questClaims: [String: [QuestKind]] = [:]   // day key -> claimed quests
    @Published private(set) var joinedEvents: [String] = []
    @Published private(set) var eventDays: [String: [String]] = [:]        // event id -> day keys with all quests done
    @Published private(set) var eventsWon: [String] = []
    @Published private(set) var ownedOutfits: [OutfitID] = []
    /// What Goj has on: at most one piece per slot (head, neck, floor).
    @Published private(set) var worn: [OutfitID] = []
    /// Room decor (pack 24): pieces bought with stars, and the ones up in the room (one per spot).
    @Published private(set) var ownedDecor: [String] = []
    @Published private(set) var placedDecor: [String] = []
    /// Outfit sets finished at least once (their bonus is given once).
    @Published private(set) var setsDone: [String] = []

    let pawsPerHabit = 5
    /// Paws the current trip takes (`Trip.costs`: short at first, longer later).
    /// The place Mei walks to now; nil once all are reached.
    var nextPlace: String? { Souvenir.all.indices.contains(tripIndex) ? Souvenir.all[tripIndex].place : nil }
    var pawsPerTrip: Int { Trip.cost(tripIndex) }
    let batchSize = 3                                 // habits shown at once
    let trips = Souvenir.all.map(\.place)

    /// Souvenirs on the shelf: one per finished trip whose gift has been opened, up to all twenty.
    var souvenirs: [Souvenir] {
        #if DEBUG
        if let forced = UserDefaults.standard.object(forKey: "debug.souvenirs") as? String, let n = Int(forced) {
            return Array(Souvenir.all.prefix(max(0, n)))
        }
        #endif
        return Array(Souvenir.all.prefix(max(0, tripIndex - giftsReady)))
    }

    static let saveKey = "goj.habits.v1"
    /// The last save that could not be read in full, kept as it was.
    static let unreadableKey = "goj.habits.unreadable"
    /// The app's own store, for a tick from a notification's Done button (not in tests).
    static weak var live: HabitStore?
    /// When "Start over" was last used: an older life in iCloud must not come back.
    static let startedOverKey = "goj.startedOverAt"
    private var saveKey: String { Self.saveKey }
    private var loading = false
    /// Where the progress is saved: the app's own defaults, or a scratch suite in tests.
    private let defaults: UserDefaults
    /// False in tests: no widget, reminders or iCloud.
    private let live: Bool

    /// The first day's line, made from the welcome's answers.
    var firstDayWords: String? { defaults.string(forKey: Self.firstDayLineKey) }
    /// What Mei says on Home, one line for each visit.
    let lines: MeiLines

    init(defaults: UserDefaults = .standard, live: Bool = true) {
        self.defaults = defaults
        self.live = live
        lines = MeiLines(defaults: defaults)
        loading = true
        // A new phone or a reinstall: nothing saved here yet, so take the copy in iCloud (2026-12-15).
        if !load() {
            if live, restoreFromCloud() {} else { seedStarterContent() }
        }
        loading = false
        moreSets = defaults.data(forKey: Self.setsKey).flatMap { try? JSONDecoder().decode(MoreSets.self, from: $0) }
        // Trips from before this was remembered: their gift is on Home's button, no late arrival.
        if defaults.object(forKey: Self.tripShownKey) == nil { arrivalWasShown() }
        guard live else { return }
        HabitStore.live = self
        #if DEBUG
        // -debug.goodThings clear (Home asks again) sample (a week of them, for screenshots)
        // or kept (the same with today's).
        switch UserDefaults.standard.string(forKey: "debug.goodThings") {
        case "clear": goodThings.removeAll { Calendar.current.isDateInToday($0.date) }
        case "sample", "kept":
            let lines = ["Tea with a friend", "The sun came out after lunch", "Finished the laundry",
                         "A long hot shower", "My sister called", "Ate a real breakfast"]
            goodThings = lines.enumerated().map { i, t in
                GoodThing(text: t, date: Calendar.current.date(byAdding: .day, value: -(lines.count - i), to: Date()) ?? Date())
            }
            if UserDefaults.standard.string(forKey: "debug.goodThings") == "kept" {
                goodThings.append(GoodThing(text: "The sun came out", date: Date()))
            }
        case let n?:
            // A number: a garden that big. `-debug.goodWaiting YES`: today's is not written yet.
            if let count = Int(n) { goodThings = GardenWorld.sample(count, waiting: UserDefaults.standard.bool(forKey: "debug.goodWaiting")) }
        default: break
        }
        #endif
        takeWidgetTicks()
        settleFocus()
        noticeLostStreak()
        // Nothing on screen needs iCloud, the widget or the reminders, so they wait until the app
        // has opened (2026-12-15). With no save of our own, iCloud's copy matters: listen at once.
        if isFresh { startCloud() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            self?.startCloud()
            self?.updateOutside()
        }
        // Leaving the app: whatever is still waiting goes out now.
        for name in [UIApplication.willResignActiveNotification, UIApplication.willTerminateNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.flush() }
        }
        // Coming back to the front: take in what was ticked on the widget, clear the widget's ticks
        // if a new day began, and top up the next days' reminders.
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.objectWillChange.send()
            self?.lines.newVisit()
            self?.takeWidgetTicks()
            self?.noticeLostStreak()
            self?.publishWidget()
            self?.syncReminders()
        }
    }

    // MARK: Today

    /// Today's habits. On a low energy day only the one picked, and any already ticked.
    var today: [Habit] {
        let list = dueToday
        guard let lowDay, Calendar.current.isDateInToday(lowDay.day),
              list.contains(where: { $0.id == lowDay.habit }) else { return list }
        return list.filter { $0.id == lowDay.habit || $0.isDoneToday }
    }

    /// The low energy day, if one was asked for (`LowEnergyDay.swift`).
    @Published private(set) var lowDay: LowDay?
    func setLowDay(_ low: LowDay?) {
        lowDay = low
        save()
    }

    /// Every habit due today, sorted by time of day (then the order they were added).
    var dueToday: [Habit] { due(on: Date()) }

    private func due(on day: Date) -> [Habit] {
        let order = TimeOfDay.allCases
        return habits.enumerated()
            .filter { isDue($0.element, on: day) }
            .sorted {
                let a = order.firstIndex(of: $0.element.time) ?? 0
                let b = order.firstIndex(of: $1.element.time) ?? 0
                return a == b ? $0.offset < $1.offset : a < b
            }
            .map { $0.element }
    }

    /// The batch of up to 3 on screen. Ticked ones stay; the next 3 come once all 3 are done.
    /// Since 2026-12-26 a finished set stays, green, until more is asked for (`showNextSet`): the next three
    /// coming by themselves looked like starting over.
    var currentBatch: [Habit] {
        let list = today
        guard !list.isEmpty else { return [] }
        let start = min(openSet, setsOpened) * batchSize
        return Array(list[start..<min(start + batchSize, list.count)])
    }

    /// The first set of three with something left to do, or the last one.
    private var openSet: Int {
        let list = today
        return (list.firstIndex { !$0.isDoneToday } ?? list.count - 1) / batchSize
    }

    /// How many more sets were asked for today.
    private var setsOpened: Int { moreSets.map { $0.day == Self.dayKey(Date()) ? $0.count : 0 } ?? 0 }
    static let setsKey = "goj.sets.opened"

    func showNextSet() {
        moreSets = MoreSets(day: Self.dayKey(Date()), count: openSet)
        defaults.set(try? JSONEncoder().encode(moreSets), forKey: Self.setsKey)
    }

    /// The set on screen is done and something is left: how many the next one has.
    var nextSetSize: Int {
        guard lowHabit == nil, !currentBatch.isEmpty, currentBatch.allSatisfy(\.isDoneToday) else { return 0 }
        return min(batchSize, unfinishedToday.count)
    }

    /// The next thing to do, on screen or after it.
    var nextGoal: Habit? { currentBatch.first { !$0.isDoneToday } ?? unfinishedToday.first }

    /// Not-done habits that aren't in the current batch.
    var waitingForLater: [Habit] {
        let ids = Set(currentBatch.map(\.id))
        return today.filter { !ids.contains($0.id) && !$0.isDoneToday }
    }

    var unfinishedToday: [Habit] { today.filter { !$0.isDoneToday } }
    var doneTodayCount: Int { today.filter(\.isDoneToday).count }
    var allDoneToday: Bool { !today.isEmpty && today.allSatisfy(\.isDoneToday) }
    var tripName: String { trips[tripIndex % trips.count] }

    // MARK: Other days (Home's day switcher)

    /// Habits for any day: today's list for today; for other days, what was due (past) or is planned (future).
    func habits(on day: Date) -> [Habit] {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return today }
        return due(on: day)
    }

    /// Whether a habit was ticked on that day.
    func isDone(_ habit: Habit, on day: Date) -> Bool {
        if Calendar.current.isDateInToday(day) { return habit.isDoneToday }
        return completions.contains { $0.habitID == habit.id && Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    // MARK: Actions

    /// Ticks or un-ticks a habit. Returns true if Goj just finished a trip.
    @discardableResult
    func toggle(_ habit: Habit) -> Bool {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return false }
        noticeLostStreak()
        var finishedTrip = false
        if habits[i].isDoneToday {
            habits[i].doneOn = nil
            // Taken back before anything else was earned or spent: all of it goes, a finished trip too.
            let undo = tickUndos.last.flatMap { $0.id == habit.id && $0.after == wallet ? $0 : nil }
            if let j = completions.lastIndex(where: { $0.habitID == habit.id && Calendar.current.isDateInToday($0.date) }) {
                completions.remove(at: j)
            }
            if let undo {
                tickUndos.removeLast()
                wallet = undo.before
                freshFind = nil
            } else {
                let back = min(paws, pawsPerHabit)
                paws -= back
                pawsEver -= back
            }
        } else {
            let before = wallet
            defer { tickUndos = tickUndos.suffix(9) + [TickUndo(id: habit.id, before: before, after: wallet)] }
            habits[i].doneOn = Date()
            completions.append(Completion(habitID: habit.id, date: Date()))
            finishedTrip = addPaws(pawsPerHabit)
            if checkQuests() { finishedTrip = true }
        }
        save()
        return finishedTrip
    }

    /// Everything a tick can change besides the tick itself.
    private struct Wallet: Equatable {
        var paws: Int, pawsEver: Int, trip: Int, dots: Int, gifts: Int, giftStars: Int, stars: Int
        var claims: [String: [QuestKind]]
    }
    private struct TickUndo { var id: UUID, before: Wallet, after: Wallet }
    private var wallet: Wallet {
        get {
            Wallet(paws: paws, pawsEver: pawsEver, trip: tripIndex, dots: dotsFound, gifts: giftsReady, giftStars: giftStars,
                   stars: stars, claims: questClaims)
        }
        set {
            paws = newValue.paws; pawsEver = newValue.pawsEver; tripIndex = newValue.trip; dotsFound = newValue.dots
            giftsReady = newValue.gifts; giftStars = newValue.giftStars; stars = newValue.stars; questClaims = newValue.claims
        }
    }

    // MARK: What Home still owes

    /// A finished trip whose arrival was not seen yet, however it was finished (a tick, Sit with Mei, the widget).
    static let tripShownKey = "goj.trip.shown"
    var owesArrival: Bool { giftsReady > 0 && defaults.integer(forKey: Self.tripShownKey) < tripIndex }
    func arrivalWasShown() { defaults.set(tripIndex, forKey: Self.tripShownKey) }

    /// "Day done": the day's first three are done and were not posted yet.
    static let dayDoneKey = "goj.dayDone.day"
    var owedDayDone: [Habit]? {
        let first = Array(today.prefix(batchSize))
        guard !first.isEmpty, first.allSatisfy(\.isDoneToday), defaults.string(forKey: Self.dayDoneKey) != Self.dayKey(Date()) else { return nil }
        return first
    }
    func dayDoneWasShown() { defaults.set(Self.dayKey(Date()), forKey: Self.dayDoneKey) }

    /// The very first goal, on the first day of ticking and before the first trip is over.
    static let firstTickKey = "goj.moment.firstHabit"
    var owesFirstTick: Bool {
        !defaults.bool(forKey: Self.firstTickKey) && tripIndex == 0 && !completions.isEmpty
            && completions.allSatisfy { Calendar.current.isDateInToday($0.date) }
    }
    func firstTickWasShown() { defaults.set(true, forKey: Self.firstTickKey) }

    /// Ticks that happened outside the app (the widget), each at its own time: today's are ticked as
    /// usual, an earlier day's is written into that day. Returns true if a trip finished.
    @discardableResult
    func applyTicks(_ ticks: [(UUID, Date)]) -> Bool {
        let cal = Calendar.current
        var finishedTrip = false
        for (id, at) in ticks {
            guard let i = habits.firstIndex(where: { $0.id == id }) else { continue }
            if cal.isDateInToday(at) {
                guard !habits[i].isDoneToday else { continue }
                habits[i].doneOn = at
            } else if habits[i].repeatRule == .once {
                guard habits[i].doneOn == nil else { continue }
                habits[i].doneOn = at              // a one-time habit stays done on later days too
            } else if completions.contains(where: { $0.habitID == id && cal.isDate($0.date, inSameDayAs: at) }) {
                continue
            }
            completions.append(Completion(habitID: id, date: at))
            if addPaws(pawsPerHabit) { finishedTrip = true }
        }
        if checkQuests() { finishedTrip = true }
        if !ticks.isEmpty { save() }
        return finishedTrip
    }

    // MARK: Yesterday (2026-12-21)

    /// Yesterday can still be ticked: doing it and forgetting to tap must not cost the streak. One day
    /// back only, and never a day before the first one.
    func canFix(_ day: Date, now: Date = Date()) -> Bool {
        let cal = Calendar.current
        guard let yesterday = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: now)) else { return false }
        return cal.isDate(day, inSameDayAs: yesterday) && yesterday >= cal.startOfDay(for: startDate)
    }

    /// Home offers it only while yesterday has no tick at all, had something to do and was not a day off.
    func offersYesterday(now: Date = Date()) -> Bool {
        guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now), canFix(yesterday, now: now),
              wins(on: yesterday) == 0, !isOnBreak(Calendar.current.startOfDay(for: yesterday)) else { return false }
        return !habits(on: yesterday).isEmpty
    }

    /// Ticks or un-ticks a habit for yesterday, with the same paws as any tick. Today's own tick stays
    /// as it is. Returns true if a trip finished.
    @discardableResult
    func toggleYesterday(_ habit: Habit, now: Date = Date()) -> Bool {
        let cal = Calendar.current
        guard let yesterday = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: now)), canFix(yesterday, now: now),
              let i = habits.firstIndex(where: { $0.id == habit.id }) else { return false }
        var finishedTrip = false
        if let j = completions.lastIndex(where: { $0.habitID == habit.id && cal.isDate($0.date, inSameDayAs: yesterday) }) {
            completions.remove(at: j)
            if habits[i].repeatRule == .once { habits[i].doneOn = nil }
            let back = min(paws, pawsPerHabit)
            paws -= back
            pawsEver -= back
        } else {
            let at = cal.date(bySettingHour: 12, minute: 0, second: 0, of: yesterday) ?? yesterday
            if habits[i].repeatRule == .once { habits[i].doneOn = at }
            let place = completions.lastIndex { $0.date <= at }.map { $0 + 1 } ?? 0    // ticks stay in order
            completions.insert(Completion(habitID: habit.id, date: at), at: place)
            finishedTrip = addPaws(pawsPerHabit)
            // The run is whole again: the big days it had before yesterday were celebrated already.
            if wins(on: yesterday) == 1 {
                streakShown = max(streakShown, streak(asOf: now) - 1 - (didWin(on: now) ? 1 : 0))
            }
        }
        save()
        return finishedTrip
    }

    /// The tiny steps done on a habit (`takeStep` and `undoStep` in TinySteps.swift).
    func setSteps(_ id: UUID, taken: Int, on now: Date) {
        guard let i = habits.firstIndex(where: { $0.id == id }) else { return }
        habits[i].stepsTaken = taken
        habits[i].stepsOn = now
        save()
    }

    /// No room for another goal without Mei Plus. A one-time goal that is done no longer takes a place.
    var goalsFull: Bool {
        MeiPlus.goalsFull(habits.filter { $0.repeatRule != .once || $0.doneOn == nil }.count)
    }

    func add(_ habit: Habit) {
        var habit = habit
        if habit.addedOn == nil { habit.addedOn = Date() }
        habits.append(habit)
        save()
    }

    /// Saves changes to a habit's name, icon, time and steps. Whether it is ticked stays as it is.
    func update(_ habit: Habit) {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        var changed = habit
        changed.doneOn = habits[i].doneOn
        // Steps already done stay done as long as they still read the same.
        let same = zip(changed.steps, habits[i].steps).prefix { $0 == $1 }.count
        changed.stepsTaken = habits[i].stepsTaken.map { min($0, same) }
        changed.stepsOn = habits[i].stepsOn
        changed.addedOn = habits[i].addedOn
        habits[i] = changed
        save()
    }

    /// Moves a habit one place up or down among the habits of its own time of day (Home lists by
    /// time of day first, then in this order).
    func move(_ habit: Habit, up: Bool) {
        let same = habits.indices.filter { habits[$0].time == habit.time }
        guard let at = same.firstIndex(where: { habits[$0].id == habit.id }) else { return }
        let to = up ? at - 1 : at + 1
        guard same.indices.contains(to) else { return }
        habits.swapAt(same[at], same[to])
        save()
    }

    func delete(_ habit: Habit) {
        habits.removeAll { $0.id == habit.id }
        save()
    }

    func openGifts() {
        giftsReady = 0
        giftStars = 0
        save()
    }

    /// Home has told the newest find.
    func takeFind() -> RoadFind? {
        defer { if freshFind != nil { freshFind = nil } }
        return freshFind
    }

    /// Adds paws. Returns true if that finished a trip (which also gives stars).
    @discardableResult
    func addPaws(_ amount: Int) -> Bool {
        paws += amount
        pawsEver += amount
        var finished = false
        while paws >= pawsPerTrip {
            // Dots jumped over on the way in: their stars go into the gift.
            let jumped = max(0, (tripIndex < Trip.costs.count ? Trip.dots : 0) - dotsFound)
            let gift = (Trip.stars(tripIndex) + jumped * (pawsPerTrip / 25)) * MeiPlus.starTimes
            paws -= pawsPerTrip
            tripIndex += 1
            dotsFound = 0
            giftsReady += 1
            giftStars += gift
            stars += gift
            freshFind = nil
            finished = true
        }
        let reached = Trip.dotsPassed(paws: paws, trip: tripIndex)
        while dotsFound < reached {
            let find = RoadFind(trip: tripIndex, dot: dotsFound, times: MeiPlus.starTimes)
            stars += find.stars
            freshFind = find
            dotsFound += 1
        }
        return finished
    }

    // MARK: Days and weeks

    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Weeks start on Monday.
    var weekCalendar: Calendar {
        var cal = Calendar.current
        cal.firstWeekday = 2
        return cal
    }

    /// Monday to Sunday of this week.
    var thisWeek: [Date] {
        let cal = weekCalendar
        guard let start = cal.dateInterval(of: .weekOfYear, for: Date())?.start else { return [] }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    /// What the streak, the calendar and Me ask for, worked out once from all the ticks and kept until
    /// a tick changes (2026-12-15). Before, every question read the whole history again for every
    /// day, and Home froze for seconds after half a year of use.
    private struct History {
        let zone: TimeZone                  // a new time zone moves the midnights: count again
        var wins: [Date: Int] = [:]         // start of day -> ticks
        var days: [UUID: Set<Date>] = [:]   // habit -> the days it was ticked
        var streak: [Date: Int] = [:]       // start of "now"'s day -> answer
        var longest: [Date: Int] = [:]
    }
    private var history: History?
    private var outside: DispatchWorkItem?      // the widget and reminders update that is waiting

    private func ready() {
        let cal = Calendar.current
        if let history, history.zone == cal.timeZone { return }
        var h = History(zone: cal.timeZone)
        var day: DateInterval?              // ticks come in order, so most share the last one's day
        for c in completions {
            if day == nil || c.date < day!.start || c.date >= day!.end { day = cal.dateInterval(of: .day, for: c.date) }
            let start = day?.start ?? cal.startOfDay(for: c.date)
            h.wins[start, default: 0] += 1
            h.days[c.habitID, default: []].insert(start)
        }
        history = h
    }

    func wins(on day: Date) -> Int {
        ready()
        return history?.wins[Calendar.current.startOfDay(for: day)] ?? 0
    }

    // MARK: Monthly keepsakes (`Keepsake`): worked out from the ticks, so nothing extra is saved

    /// Days with a tick in that month.
    func keepsakeDays(inMonthOf day: Date) -> Int {
        ready()
        let cal = Keepsake.calendar
        return history?.wins.keys.filter { cal.isDate($0, equalTo: day, toGranularity: .month) }.count ?? 0
    }

    /// The months (1 to 12) whose keepsake is theirs, from any year before `before`.
    func keepsakes(before: Date = .distantFuture) -> Set<Int> {
        ready()
        var days: [DateComponents: Int] = [:]
        for day in (history?.wins.keys).map(Array.init) ?? [] where day < before {
            days[Keepsake.calendar.dateComponents([.year, .month], from: day), default: 0] += 1
        }
        return Set(days.filter { $0.value >= Keepsake.daysNeeded }.compactMap(\.key.month))
    }

    /// This month's keepsake has been reached and Mei has not given it yet. One they already have
    /// from an earlier year is not given again.
    func owedKeepsake(asOf now: Date = Date()) -> Int? {
        let cal = Keepsake.calendar, month = cal.component(.month, from: now)
        guard defaults.string(forKey: Keepsake.shownKey) != Keepsake.key(now), keepsakeDays(inMonthOf: now) >= Keepsake.daysNeeded,
              let first = cal.dateInterval(of: .month, for: now)?.start, !keepsakes(before: first).contains(month) else { return nil }
        return month
    }
    func keepsakeWasGiven(on now: Date = Date()) { defaults.set(Keepsake.key(now), forKey: Keepsake.shownKey) }

    /// Whether a habit has a tick on that day, from the kept counts.
    func ticked(_ id: UUID, on day: Date) -> Bool {
        ready()
        return history?.days[id]?.contains(Calendar.current.startOfDay(for: day)) ?? false
    }

    private func didWin(on day: Date) -> Bool { wins(on: day) > 0 }

    /// Every tick from Monday to Sunday of `now`'s week. The one count of "this week": Me and the
    /// week recap both use it, so they always say the same number.
    func ticks(inWeekOf now: Date = Date()) -> [Completion] {
        guard let week = weekCalendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        return completions.filter { $0.date >= week.start && $0.date < week.end }
    }

    // MARK: Free days

    /// When every repeating habit is "Weekdays", Saturday and Sunday have nothing to tick, so they can't
    /// be missed: they are rest days and leave the weekly one alone (2026-12-16; before, such a
    /// streak broke every weekend). Kept as spans, so adding a daily habit later does not change
    /// the weekends that were free. Since 2026-12-21 a span can also free other weekdays, or a number
    /// of days a week (`freeDaysNow`). The saved name is still `weekendsOff`.
    private(set) var weekendsOff: [DaySpan] = []

    // MARK: Taking a break (2026-12-18)

    /// Days off the person asked for in Settings: no messages, and the days count as rest days.
    private(set) var breaks: [DaySpan] = []

    func isOnBreak(_ day: Date) -> Bool {
        let d = Calendar.current.startOfDay(for: day)
        return breaks.contains { $0.holds(d) }
    }

    /// The first day back, while a break is on.
    var breakUntil: Date? {
        let today = Calendar.current.startOfDay(for: Date())
        return breaks.last.flatMap { span in span.holds(today) ? span.to : nil }
    }

    /// From today, for `days` days (today counts as the first).
    func takeBreak(days: Int, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        guard let end = cal.date(byAdding: .day, value: max(1, days), to: today) else { return }
        if let last = breaks.last, last.holds(today) { breaks[breaks.count - 1].to = end }
        else { breaks.append(DaySpan(from: today, to: end)) }
        history = nil
        objectWillChange.send()
        save()
        syncReminders(force: true)
    }

    /// Back early: the break ends before today (the days already taken stay rest days).
    func endBreak(now: Date = Date()) {
        let today = Calendar.current.startOfDay(for: now)
        guard let last = breaks.last, last.holds(today) else { return }
        if last.from >= today { breaks.removeLast() } else { breaks[breaks.count - 1].to = today }
        history = nil
        objectWillChange.send()
        save()
        syncReminders(force: true)
    }

    /// A weekday with nothing to do.
    func isDayOff(_ day: Date) -> Bool {
        let cal = Calendar.current
        return weekendsOff.contains { span in
            guard span.holds(day) else { return false }
            return span.weekdays.map { $0.contains(cal.component(.weekday, from: day)) } ?? cal.isDateInWeekend(day)
        }
    }

    /// Opens or closes the span when the habits change. `start` is for an old save without spans.
    private func noteWeekends(from start: Date? = nil) {
        let new = freeDaysNow
        let open = weekendsOff.last.flatMap { $0.to == nil ? $0 : nil }
        guard new?.weekdays != open?.weekdays || new?.free != open?.free || (new == nil) != (open == nil) else { return }
        let today = Calendar.current.startOfDay(for: Date())
        if open != nil {
            weekendsOff[weekendsOff.count - 1].to = today
            weekendsOff.removeAll { span in span.to.map { $0 <= span.from } ?? false }
        }
        if var new {
            new.from = start ?? today
            weekendsOff.append(new)
        }
        history = nil
    }

    // MARK: Streak (one missed day a week counts as a rest day)

    /// The rest day of the week that holds `day`: the first missed day of that week
    /// (between your first day and yesterday). Missing another day that week breaks the streak.
    func restDay(inWeekOf day: Date, asOf now: Date = Date()) -> Date? {
        rests(inWeekOf: day, asOf: now).weekly
    }

    /// The very first day with Mei: "0 day streak" is no hello.
    var isFirstDay: Bool { Calendar.current.isDateInToday(startDate) }

    /// Home's streak pill. Never a zero, and never about a streak that ended (2026-12-23).
    var streakWords: String {
        switch streak {
        case 0: return isFirstDay ? "Day 1 with \(MeiName.shown)" : "One tick starts it"
        case 1: return "1 day streak"
        default: return "\(streak) day streak"
        }
    }

    /// The days of that week without a tick that keep the streak: first the free ones a "3 times a week"
    /// habit leaves, then the weekly rest day.
    private func rests(inWeekOf day: Date, asOf now: Date) -> (free: [Date], weekly: Date?) {
        let cal = weekCalendar
        var free: [Date] = [], weekly: Date?
        guard let week = cal.dateInterval(of: .weekOfYear, for: day) else { return (free, weekly) }
        let first = cal.startOfDay(for: startDate)
        let todayStart = cal.startOfDay(for: now)
        var d = week.start
        while d < week.end && d < todayStart {
            if d >= first && !didWin(on: d) && !isDayOff(d) && !isOnBreak(d) {
                let allowed = weekendsOff.last { $0.holds(d) }?.free ?? 0
                if free.count < allowed { free.append(d) } else if weekly == nil { weekly = d }
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        return (free, weekly)
    }

    func status(of day: Date, asOf now: Date = Date()) -> DayStatus {
        let cal = Calendar.current
        let d = cal.startOfDay(for: day)
        let todayStart = cal.startOfDay(for: now)
        if d == todayStart { return .today(wins(on: d)) }
        if d > todayStart || d < cal.startOfDay(for: startDate) { return .future }
        if didWin(on: d) { return .done }
        if isDayOff(d) || isOnBreak(d) { return .rest }
        let rest = rests(inWeekOf: d, asOf: now)
        if rest.weekly == d || rest.free.contains(d) { return .rest }
        return .missed
    }

    /// Rest days still free this week (0 or 1).
    var restDaysLeftThisWeek: Int { restDay(inWeekOf: Date()) == nil ? 1 : 0 }

    var streak: Int { streak(asOf: Date()) }

    func streak(asOf now: Date) -> Int {
        ready()
        let key = Calendar.current.startOfDay(for: now)
        if let known = history?.streak[key] { return known }
        let answer = countStreak(asOf: now)
        history?.streak[key] = answer
        return answer
    }

    private func countStreak(asOf now: Date) -> Int {
        let cal = Calendar.current
        var count = didWin(on: now) ? 1 : 0
        guard var day = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: now)) else { return count }
        let first = cal.startOfDay(for: startDate)
        while day >= first {
            switch status(of: day, asOf: now) {
            case .done: count += 1
            case .rest: break
            default: return count
            }
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    // MARK: Big streak days

    /// The streak already celebrated (or the one this save started with), and the day it was shown.
    /// Kept here and not on Home, because a streak also grows from the widget and from Sit with Mei.
    private(set) var streakShown = 0
    private(set) var streakShownOn: Date?

    /// The streak to celebrate, if it reached a big day that was not shown yet.
    func owedStreak(asOf now: Date = Date()) -> Int? {
        let days = streak(asOf: now)
        guard days > streakShown, (streakShown + 1...days).contains(where: GojMoment.isStreakDay) else { return nil }
        return days
    }

    /// Fresh start: today's tick began a new run (streak 1) after earlier days with a tick, so a run
    /// was lost. Once a day (`goj.freshStart.day`); Home asks after a tick.
    static let freshStartKey = "goj.freshStart.day"
    func owesFreshStart(asOf now: Date = Date()) -> Bool {
        guard streak(asOf: now) == 1, didWin(on: now),
              let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: now)),
              longestStreak(asOf: yesterday) > 0 else { return false }
        return defaults.string(forKey: Self.freshStartKey) != Self.dayKey(now)
    }
    func freshStartWasShown(on now: Date = Date()) { defaults.set(Self.dayKey(now), forKey: Self.freshStartKey) }

    func streakWasShown(_ days: Int, on now: Date = Date()) {
        streakShown = max(streakShown, days)
        streakShownOn = now
        save()
    }

    /// A streak that was lost can be celebrated again when it is rebuilt. Not on the day of the
    /// celebration itself: un-ticking and ticking again must not play it twice.
    /// Call it only once the widget's ticks are in, or a streak kept from the widget looks lost.
    func noticeLostStreak(asOf now: Date = Date()) {
        if let on = streakShownOn, Calendar.current.isDate(on, inSameDayAs: now) { return }
        let days = streak(asOf: now)
        guard days < streakShown else { return }
        streakShown = days
        save()
    }

    /// The longest run of days ever, counted the same way as `streak` (rest days keep a run going).
    var longestStreak: Int { longestStreak(asOf: Date()) }

    func longestStreak(asOf now: Date) -> Int {
        ready()
        let key = Calendar.current.startOfDay(for: now)
        if let known = history?.longest[key] { return known }
        let answer = countLongest(asOf: now)
        history?.longest[key] = answer
        return answer
    }

    private func countLongest(asOf now: Date) -> Int {
        let cal = Calendar.current
        var day = cal.startOfDay(for: startDate)
        let todayStart = cal.startOfDay(for: now)
        var run = 0, best = 0
        while day <= todayStart {
            switch status(of: day, asOf: now) {
            case .done: run += 1
            case .today(let n): if n > 0 { run += 1 }
            case .missed: run = 0
            case .rest, .future: break
            }
            best = max(best, run)
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return max(best, streak(asOf: now))
    }

    // MARK: Focus

    func startFocus(task: String, habitID: UUID?, minutes: Int) {
        let now = Date()
        focusSession = FocusSession(task: task, habitID: habitID, minutes: minutes,
                                    startedAt: now, endDate: now.addingTimeInterval(TimeInterval(minutes * 60)))
        save()
    }

    /// Switch what the running session is for, without touching the timer.
    func changeFocusTask(_ task: String, habitID: UUID?) {
        guard var s = focusSession else { return }
        s.task = task
        s.habitID = habitID
        focusSession = s
        save()
    }

    #if DEBUG
    /// For filming Sit with Mei: only this much time left.
    func hurryFocus(left: TimeInterval) { focusSession?.endDate = Date().addingTimeInterval(left) }
    #endif

    func pauseFocus() {
        guard var s = focusSession, !s.isPaused else { return }
        let now = Date()
        s.pausedRemaining = s.remaining(at: now)
        focusSession = s
        save()
    }

    func resumeFocus() {
        guard var s = focusSession, let left = s.pausedRemaining else { return }
        s.endDate = Date().addingTimeInterval(left)
        s.pausedRemaining = nil
        focusSession = s
        save()
    }

    /// Ends the session and logs the minutes spent; `done` also ticks its habit. Both land on the day
    /// the time was up, even if the app is opened later. Returns the minutes and the habit ticked.
    @discardableResult
    func endFocus(done: Bool = false, now: Date = Date()) -> (minutes: Int, ticked: String?) {
        guard let s = focusSession else { return (0, nil) }
        let end = s.isPaused ? now : min(now, s.endDate)
        let minutes = Int((s.elapsed(at: now) / 60).rounded())
        focusSession = nil
        if minutes > 0 {
            focusLogs.append(FocusLog(date: end, minutes: minutes))
            checkQuests()
        }
        var ticked: String?
        if done, let habit = habits.first(where: { $0.id == s.habitID }), !isDone(habit, on: end) {
            applyTicks([(habit.id, end)])
            ticked = habit.title
        }
        save()
        return (minutes, ticked)
    }

    /// "Tick it off" after a round: the habit, on the day the time was up. False when it was ticked
    /// meanwhile (the widget, a reminder), so it never pays twice.
    @discardableResult
    func tickAfterFocus(_ id: UUID, at end: Date) -> Bool {
        guard let habit = habits.first(where: { $0.id == id }), !isDone(habit, on: end) else { return false }
        applyTicks([(id, end)])
        return true
    }

    /// The app was closed during Sit with Mei. Home opens a round that still runs, and one whose time is
    /// up, to ask whether the habit is done: nothing is ticked by itself (2026-12-23). One left for hours,
    /// or on pause for hours, ends quietly with its minutes.
    func settleFocus(now: Date = Date()) {
        if let s = focusSession {
            if s.isPaused {
                if now.timeIntervalSince(s.startedAt) > 6 * 3600 { endFocus(now: now) }
            } else if now.timeIntervalSince(s.endDate) > 6 * 3600 {
                endFocus(now: now)
            }
        }
        // Its timer (or a break's) must not stay behind on the Lock Screen.
        if live, focusSession == nil { FocusActivity.end() }
    }

    func focusMinutes(on day: Date) -> Int {
        focusLogs.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.minutes }
    }

    var focusMinutesThisWeek: Int {
        guard let week = weekCalendar.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return focusLogs.filter { week.contains($0.date) }.reduce(0) { $0 + $1.minutes }
    }

    func parkThought(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        parkedThoughts.append(t)
        save()
    }

    func removeThought(at index: Int) {
        guard parkedThoughts.indices.contains(index) else { return }
        parkedThoughts.remove(at: index)
        save()
    }

    func clearThoughts() {
        parkedThoughts = []
        save()
    }

    /// Moves parked thoughts into the brain dump list.
    func moveThoughtsToBrainDump() {
        brainDump.append(contentsOf: parkedThoughts.map { ListItem(text: $0) })
        clearThoughts()
    }

    // MARK: Mood

    var moodToday: Mood? { mood(on: Date()) }
    var whyToday: MoodWhy? {
        moods.last { Calendar.current.isDateInToday($0.date) }?.why.flatMap(MoodWhy.init)
    }

    /// The habit that most often comes first on good days: said only for Sparky and Okay, only after
    /// four such days with a tick, and only if it opened at least half of them (three or more).
    /// Nothing is ever said about hard days.
    var moodPattern: (mood: Mood, habit: String)? {
        let cal = Calendar.current
        var first: [Date: Completion] = [:]
        for c in completions {
            let d = cal.startOfDay(for: c.date)
            if let have = first[d], have.date <= c.date { continue }
            first[d] = c
        }
        for mood in [Mood.sparky, .okay] {
            let starts = moods.filter { $0.mood == mood }.compactMap { first[cal.startOfDay(for: $0.date)]?.habitID }
            guard starts.count >= 4 else { continue }
            let counts = Dictionary(starts.map { ($0, 1) }, uniquingKeysWith: +)
            let best = habits.compactMap { h in counts[h.id].map { (h.title, $0) } }.max { $0.1 < $1.1 }
            if let best, best.1 >= 3, best.1 * 2 >= starts.count { return (mood, best.0) }
        }
        return nil
    }

    func mood(on day: Date) -> Mood? {
        moods.last { Calendar.current.isDate($0.date, inSameDayAs: day) }?.mood
    }

    /// One check-in a day; checking in again changes today's mood. Returns the paws it earned
    /// (the day's first check-in gives a bonus; later ones give none).
    @discardableResult
    func checkIn(_ mood: Mood, why: MoodWhy? = nil) -> Int {
        let before = pawsEver
        moods.removeAll { Calendar.current.isDateInToday($0.date) }
        moods.append(MoodEntry(date: Date(), mood: mood, why: why?.rawValue))
        checkQuests()
        save()
        return pawsEver - before
    }

    // MARK: Lists

    func toggleDone(_ item: ListItem, in keyPath: ReferenceWritableKeyPath<HabitStore, [ListItem]>) {
        guard let i = self[keyPath: keyPath].firstIndex(where: { $0.id == item.id }) else { return }
        self[keyPath: keyPath][i].doneOn = self[keyPath: keyPath][i].isDoneToday ? nil : Date()
    }

    // MARK: Quests (3 a day, new ones at midnight)

    var todaysQuests: [Quest] {
        let claimed = questClaims[Self.dayKey(Date())] ?? []
        let habitGoal = max(1, min(3, today.count))
        return [
            Quest(kind: .tickHabits, title: "Tick \(habitGoal) \(habitGoal == 1 ? "goal" : "goals")",
                  icon: "icon-paw", tile: Theme.tileBlue,
                  progress: min(habitGoal, wins(on: Date())), goal: habitGoal, reward: 10,
                  claimed: claimed.contains(.tickHabits)),
            Quest(kind: .focusMinutes, title: "Focus with Mei for 10 min",
                  icon: "icon-clock", tile: Theme.tileCoral,
                  progress: min(10, focusMinutes(on: Date())), goal: 10, reward: 15,
                  claimed: claimed.contains(.focusMinutes)),
            Quest(kind: .moodCheckIn, title: "Check in with your mood",
                  icon: "icon-heart", tile: Color(hex: 0xFFE6EE),
                  progress: moodToday == nil ? 0 : 1, goal: 1, reward: 5,
                  claimed: claimed.contains(.moodCheckIn)),
        ]
    }

    /// Gives paws for quests that just got done. Returns true if that finished a trip.
    @discardableResult
    private func checkQuests() -> Bool {
        let key = Self.dayKey(Date())
        var claimed = questClaims[key] ?? []
        var finishedTrip = false
        for q in todaysQuests where q.isDone && !claimed.contains(q.kind) {
            claimed.append(q.kind)
            if addPaws(q.reward) { finishedTrip = true }
        }
        questClaims[key] = claimed
        if claimed.count == QuestKind.allCases.count { recordEventDay(key) }
        return finishedTrip
    }

    // MARK: Events

    func hasJoined(_ event: SeasonalEvent) -> Bool { joinedEvents.contains(event.id) }
    func hasWon(_ event: SeasonalEvent) -> Bool { eventsWon.contains(event.id) }
    func eventProgress(_ event: SeasonalEvent) -> Int { eventDays[event.id]?.count ?? 0 }

    func join(_ event: SeasonalEvent) {
        guard !hasJoined(event) else { return }
        joinedEvents.append(event.id)
        // Today counts if all three quests are already done.
        if (questClaims[Self.dayKey(Date())] ?? []).count == QuestKind.allCases.count {
            recordEventDay(Self.dayKey(Date()))
        }
        save()
    }

    private func recordEventDay(_ key: String) {
        guard let event = SeasonalEvent.current(), event.isRunning(), hasJoined(event), !hasWon(event) else { return }
        var days = eventDays[event.id] ?? []
        if !days.contains(key) { days.append(key) }
        eventDays[event.id] = days
        if days.count >= event.daysNeeded {
            eventsWon.append(event.id)
            if let outfit = event.prizeOutfit, !ownedOutfits.contains(outfit) {
                ownedOutfits.append(outfit)
            } else {
                stars += max(event.prizeStars, event.prizeOutfit?.price ?? 0)
            }
        }
    }

    // MARK: Closet

    func owns(_ outfit: OutfitID) -> Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "debug.ownAll") { return true }   // try every outfit without stars
        #endif
        return ownedOutfits.contains(outfit) || (MeiPlus.unlocked && MeiPlus.outfits.contains(outfit) && outfit.isOpen())
    }

    // MARK: Today's deal (Mei Plus, `ShopDeal`)

    func outfitDeal(on now: Date = Date(), plus: Bool = MeiPlus.unlocked) -> OutfitID? {
        let day = Self.dayKey(now)
        guard plus, defaults.string(forKey: ShopDeal.closetKey) != day else { return nil }
        return ShopDeal.pick(OutfitID.inShop.filter { !MeiPlus.outfits.contains($0) && !owns($0) }, id: \.rawValue, day: day)
    }
    func decorDeal(on now: Date = Date(), plus: Bool = MeiPlus.unlocked) -> Decor? {
        let day = Self.dayKey(now)
        guard plus, defaults.string(forKey: ShopDeal.roomKey) != day else { return nil }
        return ShopDeal.pick(Decor.inShop.filter { !MeiPlus.decor.contains($0) && !owns($0) }, id: \.rawValue, day: day)
    }
    /// What a piece costs right now.
    func price(of outfit: OutfitID) -> Int { outfitDeal() == outfit ? ShopDeal.half(outfit.price) : outfit.price }
    func price(of piece: Decor) -> Int { decorDeal() == piece ? ShopDeal.half(piece.price) : piece.price }

    private func pay(for outfit: OutfitID) {
        let price = price(of: outfit)
        if price != outfit.price { defaults.set(Self.dayKey(Date()), forKey: ShopDeal.closetKey) }
        stars -= price
        ownedOutfits.append(outfit)
    }

    /// Buys with stars. Returns false if there aren't enough.
    @discardableResult
    func buy(_ outfit: OutfitID) -> Bool {
        guard !owns(outfit), !MeiPlus.locks(outfit), stars >= price(of: outfit) else { return false }
        pay(for: outfit)
        save()
        return true
    }

    func isWearing(_ outfit: OutfitID) -> Bool { worn.contains(outfit) }

    // MARK: Outfit sets (2026-12-15)

    /// Wears every piece of a set (owned pieces only), swapping out what was in those places.
    func wear(set: OutfitSet) {
        for piece in set.pieces where owns(piece) && !isWearing(piece) { wear(piece) }
    }

    /// Stars still needed for the pieces of a set not owned yet.
    func cost(ofRest set: OutfitSet) -> Int { set.pieces.filter { !owns($0) }.reduce(0) { $0 + price(of: $1) } }

    /// Buys the pieces of a set not owned yet, if there are stars for all of them.
    @discardableResult
    func buyRest(of set: OutfitSet) -> Bool {
        let rest = set.pieces.filter { !owns($0) }
        guard !rest.isEmpty, !rest.contains(where: MeiPlus.locks), stars >= cost(ofRest: set) else { return false }
        for piece in rest { pay(for: piece) }
        save()
        return true
    }

    /// If a whole set is on and owned for the first time, gives its bonus stars and returns it.
    func finishSetIfWorn() -> OutfitSet? {
        guard let set = OutfitSet.available.first(where: { s in
            !setsDone.contains(s.id) && s.pieces.allSatisfy { isWearing($0) && owns($0) }
        }) else { return nil }
        setsDone.append(set.id)
        stars += set.bonus * MeiPlus.starTimes
        save()
        return set
    }

    // MARK: Room decor (pack 24)

    func owns(_ piece: Decor) -> Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "debug.ownAll") { return true }
        #endif
        return ownedDecor.contains(piece.rawValue) || (MeiPlus.unlocked && MeiPlus.decor.contains(piece) && piece.isOpen())
    }

    func isPlaced(_ piece: Decor) -> Bool { placedDecor.contains(piece.rawValue) }

    /// The pieces up in the room, in a fixed order.
    var roomDecor: [Decor] { Decor.allCases.filter { isPlaced($0) } }

    /// Buys with stars and puts it up at once. Returns false if there aren't enough.
    @discardableResult
    func buy(_ piece: Decor) -> Bool {
        guard !owns(piece), !MeiPlus.locks(piece), stars >= price(of: piece) else { return false }
        let price = price(of: piece)
        if price != piece.price { defaults.set(Self.dayKey(Date()), forKey: ShopDeal.roomKey) }
        stars -= price
        ownedDecor.append(piece.rawValue)
        place(piece)
        return true
    }

    /// Puts it up (in place of whatever was in that spot), or takes it down if it is up.
    func place(_ piece: Decor) {
        guard owns(piece) || isPlaced(piece) else { return }     // after Mei Plus ends it stays up until taken down
        if isPlaced(piece) {
            placedDecor.removeAll { $0 == piece.rawValue }
        } else {
            placedDecor.removeAll { Decor(rawValue: $0)?.spot == piece.spot }
            placedDecor.append(piece.rawValue)
        }
        save()
    }

    /// Clears one spot.
    func clear(_ spot: Decor.Spot) {
        placedDecor.removeAll { Decor(rawValue: $0)?.spot == spot }
        save()
    }

    /// The welcome's gift: his to keep, and on him from the first minute. Costs nothing.
    func takeWelcomeGift(_ outfit: OutfitID) {
        if !ownedOutfits.contains(outfit) { ownedOutfits.append(outfit) }
        worn.removeAll { $0.slot == outfit.slot }
        worn.append(outfit)
        save()
    }

    /// Puts it on (in place of whatever was in that slot), or takes it off if he has it on.
    func wear(_ outfit: OutfitID) {
        guard owns(outfit) || isWearing(outfit) else { return }     // after Mei Plus ends it stays on until taken off
        if isWearing(outfit) {
            worn.removeAll { $0 == outfit }
        } else {
            worn.removeAll { $0.slot == outfit.slot }
            worn.append(outfit)
        }
        save()
    }

    // MARK: Chore Wheel

    /// Three turns a day, wheel and cards together, as many as pay (2026-12-23; before: three spins and
    /// three cards every half hour, with a countdown).
    static let turnsPerDay = 3

    func turnsLeft(now: Date = Date()) -> Int {
        guard let day = questDay, day.day == Self.dayKey(now) else { return Self.turnsPerDay }
        return max(0, Self.turnsPerDay - day.used)
    }

    private func useTurn(_ now: Date) {
        questDay = QuestDay(day: Self.dayKey(now), used: Self.turnsPerDay - turnsLeft(now: now) + 1)
    }

    /// A new day: the turns are back. Sets it only then, so whatever watches it hears about it.
    func startQuestDay(now: Date = Date()) {
        if questDay?.day != Self.dayKey(now) { questDay = QuestDay(day: Self.dayKey(now), used: 0) }
    }

    /// One turn on the wheel. The quest is saved at once, so an app closed in the middle of a spin loses
    /// nothing; the screen shows it as waiting only from `questArrived`.
    func spin(_ chores: [Chore], now: Date = Date()) -> (index: Int, quest: WaitingQuest)? {
        guard turnsLeft(now: now) > 0, !chores.isEmpty else { return nil }
        let waiting = Set(waitingQuests.compactMap(\.mine?.ref))
        let skip = Set(chores.filter { $0.mine.map { waiting.contains($0.ref) } ?? false }.map(\.id))
        let id = pickWheelChore(from: chores.map(\.id), skip: skip)
        let index = chores.firstIndex { $0.id == id } ?? 0, chore = chores[index]
        useTurn(now)
        let quest = chore.mine.map { keepMine($0) } ?? keepQuest(chore: chore.id, prize: Self.wheelPrize)
        arriving = quest.id
        return (index, quest)
    }

    func questArrived() { arriving = nil }

    /// The quests to show as waiting: not the one that is just being won.
    var waitingShown: [WaitingQuest] { waitingQuests.filter { $0.id != arriving } }

    /// "Not this one": another quest in its place, once for each turn. Nil when it had its swap, or
    /// there is nothing else to give.
    func swapQuest(_ quest: WaitingQuest) -> WaitingQuest? {
        guard quest.swapped != true, let i = waitingQuests.firstIndex(where: { $0.id == quest.id }) else { return nil }
        let pick = freshChore(from: Chore.all.map(\.id), not: quest.mine == nil ? quest.chore : nil)
        guard !waitingQuests.contains(where: { $0.chore == pick }) else { return nil }
        let new = WaitingQuest(chore: pick, prize: quest.mine == nil ? waitingQuests[i].prize : Self.wheelPrize, swapped: true)
        waitingQuests[i] = new
        lastWheelChore = pick
        save()
        return new
    }

    /// Testing helper, with the reset arrow: all of today's turns and paid quests again.
    func resetQuestDay() {
        questDay = QuestDay(day: Self.dayKey(Date()), used: 0)
        for i in choreLogs.indices where Calendar.current.isDateInToday(choreLogs[i].date) { choreLogs[i].paws = 0; choreLogs[i].goal = nil }
        scratchCard = nil
        save()
        dealScratchCard()
    }

    /// The quest the wheel lands on: never the last one again, and not one that is waiting or done today.
    /// `skip`: slices of your own already waiting, so the wheel does not land on them again.
    func pickWheelChore(from ids: [Int], skip: Set<Int> = []) -> Int {
        let open = ids.filter { !skip.contains($0) }
        let pick = freshChore(from: open.isEmpty ? ids : open, not: lastWheelChore)
        lastWheelChore = pick
        save()
        return pick
    }

    private func freshChore(from ids: [Int], not last: Int?) -> Int {
        let today = Calendar.current.startOfDay(for: Date())
        let done = Set(choreLogs.reversed().prefix { $0.date >= today }.compactMap { Chore.index(named: $0.chore) })
        let others = ids.filter { $0 != last }
        let notWaiting = others.filter { i in !waitingQuests.contains { $0.chore == i } }
        let free = notWaiting.filter { !done.contains($0) }
        return free.randomElement() ?? notWaiting.randomElement() ?? others.randomElement() ?? 0
    }

    // MARK: Quests and their paws (2026-12-16)

    /// A wheel chore pays the same as a habit; a card pays its own prize.
    static let wheelPrize = 5
    /// Only the first few quests of a day pay, wheel and cards together. Without this, tapping through
    /// cards earned more in half an hour than a whole day of habits.
    static let paidQuestsPerDay = 3

    func paidQuests(on day: Date = Date()) -> Int {
        // The newest are last, so only this day's are looked at: the card asks every second.
        let start = Calendar.current.startOfDay(for: day)
        return choreLogs.reversed().prefix { $0.date >= start }
            .filter { ($0.paws ?? 0) > 0 && Calendar.current.isDate($0.date, inSameDayAs: day) }.count
    }

    /// Of the day's three, for the screen: the paid ones and goals of your own done from Quests.
    func questsDone(on day: Date = Date()) -> Int {
        let start = Calendar.current.startOfDay(for: day)
        let goals = choreLogs.reversed().prefix { $0.date >= start }
            .filter { $0.goal == true && Calendar.current.isDate($0.date, inSameDayAs: day) }.count
        return min(Self.paidQuestsPerDay, paidQuests(on: day) + goals)
    }

    func questPays(on day: Date = Date()) -> Bool { paidQuests(on: day) < Self.paidQuestsPerDay }

    /// Puts a quest on the waiting list as soon as it is won, so closing the screen, "Do It Later" or
    /// the app being killed never loses it. The same chore twice waits once, with the better prize.
    @discardableResult
    func keepQuest(chore: Int, prize: Int) -> WaitingQuest {
        var quest = WaitingQuest(chore: chore, prize: prize)
        if let i = waitingQuests.firstIndex(where: { $0.chore == chore }) {
            quest.prize = max(prize, waitingQuests[i].prize)
            waitingQuests.remove(at: i)
        }
        waitingQuests.append(quest)
        save()
        return quest
    }

    /// Marks a waiting quest done and returns the paws it paid (0 once today's paid ones are used up).
    @discardableResult
    func finishQuest(_ quest: WaitingQuest, name: String, now: Date = Date()) -> Int {
        guard let i = waitingQuests.firstIndex(where: { $0.id == quest.id }) else { return 0 }
        let earned = questPays(on: now) ? waitingQuests[i].prize : 0
        waitingQuests.remove(at: i)
        choreLogs.append(ChoreLog(date: now, chore: name, paws: earned))
        if earned > 0 { addPaws(earned) }
        save()
        return earned
    }

    // MARK: Your own things on the wheel (2026-12-16)

    /// Up to five of your own things for the wheel (owner, 2026-12-17, was three): habits not ticked
    /// today (the ones on Home first) and notes in Mei's jar (newest first); three habits and two
    /// notes when there are both, and one kind fills the places the other leaves.
    var mineForWheel: [MineTask] {
        let batch = Set(currentBatch.map(\.id))
        let open = unfinishedToday.sorted { batch.contains($0.id) && !batch.contains($1.id) }
        let habits = open.map { MineTask(kind: .habit, ref: $0.id, text: $0.title, picture: $0.icon) }
        let notes = brainDump.reversed().filter { $0.doneOn == nil }
            .map { MineTask(kind: .note, ref: $0.id, text: $0.text) }
        let max = Chore.mineMax
        let noteCount = min(notes.count, Swift.max(2, max - habits.count))
        let take = Array(habits.prefix(max - noteCount)) + notes.prefix(noteCount)
        return Array(take.prefix(max))
    }

    /// Whether one of your own things is still there to do: the habit not ticked today, the note in the jar.
    func isOpen(_ task: MineTask) -> Bool {
        switch task.kind {
        case .habit: return habits.contains { $0.id == task.ref && !$0.isDoneToday }
        case .note: return brainDump.contains { $0.id == task.ref }
        }
    }

    @discardableResult
    func keepMine(_ task: MineTask) -> WaitingQuest {
        let prize = task.kind == .habit ? pawsPerHabit : Self.wheelPrize
        let quest = WaitingQuest(chore: -1, prize: prize, mine: task)
        waitingQuests.removeAll { $0.mine?.ref == task.ref }
        waitingQuests.append(quest)
        save()
        return quest
    }

    /// Done from the wheel. A habit is ticked as on Home (its own paws, not one of the paid quests);
    /// a note pays like a quest and leaves the jar. Returns the paws it gave.
    @discardableResult
    func finishMine(_ quest: WaitingQuest, now: Date = Date()) -> Int {
        guard let task = quest.mine, let i = waitingQuests.firstIndex(where: { $0.id == quest.id }) else { return 0 }
        waitingQuests.remove(at: i)
        switch task.kind {
        case .habit:
            guard let habit = habits.first(where: { $0.id == task.ref }), !habit.isDoneToday else { save(); return 0 }
            let before = pawsEver
            toggle(habit)
            choreLogs.append(ChoreLog(date: now, chore: task.text, goal: true))
            save()
            return pawsEver - before
        case .note:
            let earned = questPays(on: now) ? quest.prize : 0
            brainDump.removeAll { $0.id == task.ref }
            choreLogs.append(ChoreLog(date: now, chore: task.text, paws: earned))
            if earned > 0 { addPaws(earned) }
            save()
            return earned
        }
    }

    /// Takes off the waiting list your own things that are gone or done elsewhere.
    func pruneMine() {
        let before = waitingQuests.count
        waitingQuests.removeAll { q in q.mine.map { !isOpen($0) } ?? false }
        if waitingQuests.count != before { save() }
    }

    func letQuestsGo() {
        waitingQuests.removeAll { $0.id != arriving }
        save()
    }

    // MARK: Lucky Paw cards

    static let scratchBonuses = [5, 10, 10, 15, 20]

    /// Lays a new silver card on the table, with a different quest than the last one. Free: only
    /// opening it takes a turn.
    @discardableResult
    func dealScratchCard(now: Date = Date()) -> Bool {
        guard turnsLeft(now: now) > 0 else { return false }
        let pick = freshChore(from: Chore.all.map(\.id), not: scratchCard?.chore)
        scratchCard = ScratchCard(chore: pick, bonus: Self.scratchBonuses.randomElement() ?? 10)
        save()
        return true
    }

    /// Opens the card: takes a turn and keeps its quest, as a spin does.
    @discardableResult
    func revealScratchCard(now: Date = Date()) -> WaitingQuest? {
        guard let card = scratchCard, !card.revealed, turnsLeft(now: now) > 0 else { return nil }
        scratchCard?.revealed = true
        useTurn(now)
        let quest = keepQuest(chore: card.chore, prize: card.bonus)
        arriving = quest.id
        return quest
    }

    // MARK: Saving

    struct Snapshot: Codable {
        var habits: [Habit]
        var completions: [Completion]
        var paws: Int
        var tripIndex: Int
        var giftsReady: Int
        // Added later. Optional so saves from the first version still load.
        var startDate: Date?
        var stars: Int?
        var focusSession: FocusSession?
        var focusLogs: [FocusLog]?
        var parkedThoughts: [String]?
        var moods: [MoodEntry]?
        var brainDump: [ListItem]?
        var funMenu: [ListItem]?
        var windDown: [ListItem]?
        var questClaims: [String: [QuestKind]]?
        var joinedEvents: [String]?
        var eventDays: [String: [String]]?
        var eventsWon: [String]?
        var ownedOutfits: [OutfitID]?
        var wearing: OutfitID?         // the one piece, before slots; still written for older builds
        var worn: [OutfitID]?
        var questDay: QuestDay?        // the half-hour spins and cards of older saves are not read any more
        var choreLogs: [ChoreLog]?
        var waitingQuests: [WaitingQuest]?
        var lastWheelChore: Int?
        var scratchCard: ScratchCard?
        var ownedDecor: [String]?
        var placedDecor: [String]?
        var setsDone: [String]?
        // Longer trips (2026-12-16). A save without `pawsEver` is from when every trip was 25 paws.
        var pawsEver: Int?
        var dotsFound: Int?
        var streakShown: Int?
        var streakShownOn: Date?
        var giftStars: Int?
        var weekendsOff: [DaySpan]?
        var goodThings: [GoodThing]?
        var breaks: [DaySpan]?
        var lowDay: LowDay?
    }

    /// `replacing` is "Start over": the only fresh save allowed on top of real progress in iCloud.
    private func save(replacing: Bool = false) {
        guard !loading else { return }
        noteWeekends()
        let snap = Snapshot(habits: habits, completions: completions, paws: paws, tripIndex: tripIndex,
                            giftsReady: giftsReady, startDate: startDate, stars: stars,
                            focusSession: focusSession, focusLogs: focusLogs, parkedThoughts: parkedThoughts,
                            moods: moods, brainDump: brainDump, funMenu: funMenu, windDown: windDown,
                            questClaims: questClaims, joinedEvents: joinedEvents, eventDays: eventDays,
                            eventsWon: eventsWon, ownedOutfits: ownedOutfits, wearing: worn.first, worn: worn,
                            questDay: questDay, choreLogs: choreLogs,
                            waitingQuests: waitingQuests, lastWheelChore: lastWheelChore,
                            scratchCard: scratchCard,
                            ownedDecor: ownedDecor, placedDecor: placedDecor, setsDone: setsDone,
                            pawsEver: pawsEver, dotsFound: dotsFound,
                            streakShown: streakShown, streakShownOn: streakShownOn, giftStars: giftStars,
                            weekendsOff: weekendsOff, goodThings: goodThings, breaks: breaks, lowDay: lowDay)
        let defaults = self.defaults, key = saveKey, live = self.live
        let young = isYoung, fresh = isFresh, total = pawsEver, start = startDate
        let write = {
            guard let data = try? JSONEncoder().encode(snap) else { return }
            defaults.set(data, forKey: key)
            guard live else { return }
            guard let cloudData = try? JSONEncoder().encode(snap.forCloud) else { return }
            // In a phone's first days, an older life in iCloud is waiting to be taken in, not replaced.
            if young, !replacing, let old = CloudBackup.saved.flatMap({ Snapshot.read($0)?.save }),
               old.hasProgress, fresh || Self.belongs(old, ahead: total, since: start, defaults: defaults) { return }
            CloudBackup.push(cloudData)
        }
        guard live else { return write() }
        // Off the main thread, in order, so a tick never waits for the disk (2026-12-15).
        Self.writer.async(execute: write)
        outside?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.updateOutside() }
        outside = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    private static let writer = DispatchQueue(label: "goj.save", qos: .userInitiated)

    /// The widget and the reminders, once for a run of changes.
    private func updateOutside() {
        outside?.cancel()
        outside = nil
        publishWidget()
        syncReminders()
    }

    /// Everything still waiting is written before the app can be put to sleep.
    private func flush() {
        if outside != nil { updateOutside() }
        Self.writer.sync {}
    }

    private func startCloud() { CloudBackup.start { [weak self] in self?.cloudArrived() } }

    // MARK: iCloud backup (2026-12-15)

    /// Nothing worth keeping yet: no ticks, no paws, no trips, no outfits.
    var isFresh: Bool { completions.isEmpty && paws == 0 && tripIndex == 0 && ownedOutfits.isEmpty }

    /// Loads the iCloud copy if it holds real progress. Returns true if it did.
    @discardableResult
    private func restoreFromCloud() -> Bool {
        Self.writer.sync {}                 // an older save must not land on top of the restored one
        guard let data = CloudBackup.saved,
              takeIn(data) else { return false }
        CloudBackup.restorePrefs()
        // Their Goj is back: no need for the welcome again.
        defaults.set(true, forKey: "adhdy.didOnboard")
        return true
    }

    /// This phone's progress is at most a week old.
    private var isYoung: Bool { Date().timeIntervalSince(startDate) < 7 * 86_400 }

    /// Whether a copy is the same person's longer life: it began at least a day earlier, has more paws,
    /// and is not from before "Start over".
    private static func belongs(_ s: Snapshot, ahead total: Int, since start: Date, defaults: UserDefaults) -> Bool {
        guard let first = s.firstDay else { return false }
        if let erased = defaults.object(forKey: startedOverKey) as? Date, first < erased { return false }
        return s.totalPaws > total && first < start.addingTimeInterval(-86_400)
    }

    /// Loads a copy if it holds real progress that this phone does not have. Ticks and paws from this
    /// phone's first days are added to it, so nobody loses the day they just had.
    @discardableResult
    func takeIn(_ data: Data) -> Bool {
        guard let s = Snapshot.read(data)?.save, s.hasProgress else { return false }
        let fresh = isFresh
        if let erased = defaults.object(forKey: Self.startedOverKey) as? Date, let first = s.firstDay, first < erased { return false }
        guard fresh || (isYoung && Self.belongs(s, ahead: pawsEver, since: startDate, defaults: defaults)) else { return false }
        let ownTicks = completions, ownPaws = pawsEver, ownHabits = habits
        let ownOutfits = ownedOutfits, ownDecor = ownedDecor, ownMoods = moods, ownLow = lowDay
        let ownCheckIns = questClaims.filter { $0.value.contains(.moodCheckIn) }.map(\.key)
        defaults.set(data, forKey: saveKey)
        let was = loading
        loading = true
        _ = load()
        loading = was
        // The iCloud copy says nothing about how they feel (`forCloud`), so this phone's own stays.
        if moods.isEmpty { moods = ownMoods }
        if lowDay == nil { lowDay = ownLow }
        for day in ownCheckIns where !(questClaims[day] ?? []).contains(.moodCheckIn) { questClaims[day, default: []].append(.moodCheckIn) }
        guard !fresh else { return true }
        completions = (completions + ownTicks).sorted { $0.date < $1.date }
        for done in ownHabits where done.doneOn != nil {
            if let i = habits.firstIndex(where: { $0.title == done.title }) { habits[i].doneOn = done.doneOn }
        }
        ownedOutfits += ownOutfits.filter { !ownedOutfits.contains($0) }
        ownedDecor += ownDecor.filter { !ownedDecor.contains($0) }
        addPaws(ownPaws)
        save()
        return true
    }

    /// iCloud's copy came down after launch (a new phone's first minutes, or days without a
    /// connection). `takeIn` decides, so it never replaces more than it brings.
    private func cloudArrived() {
        guard restoreFromCloud() else { return }
        objectWillChange.send()
        publishWidget()
        syncReminders()
    }

    private func load() -> Bool {
        guard let data = defaults.data(forKey: saveKey) else { return false }
        let found = Snapshot.read(data)
        // Something in it could not be read: keep it as it is, next to the part that could.
        if found?.whole != true { defaults.set(data, forKey: Self.unreadableKey) }
        guard let s = found?.save else { return false }
        habits = s.habits
        completions = s.completions
        paws = s.paws
        tripIndex = s.tripIndex
        giftsReady = s.giftsReady
        // Old saves have no start date: use the first tick, or today.
        startDate = s.startDate ?? s.completions.map(\.date).min() ?? Date()
        stars = s.stars ?? s.tripIndex * 20
        freshFind = nil
        if let ever = s.pawsEver {
            pawsEver = ever
            dotsFound = s.dotsFound ?? Trip.dotsPassed(paws: paws, trip: tripIndex)
            giftStars = s.giftStars ?? 0
        } else {
            // From when every trip took 25 paws and gave 20 stars: every place reached stays reached,
            // and Mei keeps the same spot on the road (20 of 25 becomes 80 of 100).
            pawsEver = s.tripIndex * 25 + s.paws
            paws = s.paws * pawsPerTrip / 25
            dotsFound = Trip.dotsPassed(paws: paws, trip: tripIndex)
            giftStars = s.giftsReady * 20
        }
        focusSession = s.focusSession
        focusLogs = s.focusLogs ?? []
        parkedThoughts = s.parkedThoughts ?? []
        moods = s.moods ?? []
        brainDump = s.brainDump ?? []
        goodThings = s.goodThings ?? []
        breaks = s.breaks ?? []
        lowDay = s.lowDay
        funMenu = s.funMenu ?? Self.starterFunMenu
        windDown = s.windDown ?? Self.starterWindDown
        questClaims = s.questClaims ?? [:]
        joinedEvents = s.joinedEvents ?? []
        eventDays = s.eventDays ?? [:]
        eventsWon = s.eventsWon ?? []
        ownedOutfits = s.ownedOutfits ?? []
        worn = s.worn ?? s.wearing.map { [$0] } ?? []
        choreLogs = s.choreLogs ?? []
        waitingQuests = s.waitingQuests ?? []
        lastWheelChore = s.lastWheelChore
        scratchCard = s.scratchCard
        // From before the three turns a day: what was done today has used its turns; what waits stays.
        questDay = s.questDay ?? QuestDay(day: Self.dayKey(Date()), used: questsDone())
        ownedDecor = s.ownedDecor ?? []
        placedDecor = s.placedDecor ?? []
        setsDone = s.setsDone ?? []
        weekendsOff = s.weekendsOff ?? []
        if s.weekendsOff == nil { noteWeekends(from: Calendar.current.startOfDay(for: startDate)) }
        // A save from before this was kept: its big days up to now have been celebrated.
        streakShown = s.streakShown ?? streak(asOf: Date())
        streakShownOn = s.streakShownOn
        return true
    }

    // MARK: Starter content (first launch only)

    static let starterFunMenu: [ListItem] = [
        "Dance to one song", "Doodle for 5 minutes", "Make a fancy drink",
        "Step outside and look at the sky", "Build something tiny", "Text a friend a meme",
    ].map { ListItem(text: $0) }

    static let starterWindDown: [ListItem] = [
        "Dim the lights", "Put my phone on the charger", "Write tomorrow's one thing",
        "Wash my face", "Stretch like a cat",
    ].map { ListItem(text: $0) }

    static let firstDayLineKey = "goj.firstDayLine"

    /// First run only: Home starts with the plan from the welcome's answers instead of the
    /// built-in list. Does nothing once anything has been ticked.
    func useStarterPlan(answers: [String: String], blockers: Set<String>) {
        guard completions.isEmpty, habits.allSatisfy({ $0.doneOn == nil }) else { return }
        let made = StarterPlan(yes: StarterPlan.yesCards(in: answers, blockers: blockers), answers: answers, blockers: blockers)
        let own = (UserDefaults.standard.stringArray(forKey: StarterFix.ownKey) ?? []).map {
            Habit(title: $0, icon: "icon-star", tileHex: 0xE8EDFE, time: .anytime)
        }
        habits = made.habits + own
        defaults.set(made.firstDay, forKey: Self.firstDayLineKey)
        save()
    }

    /// "Start over" on Me: forgets everything saved and begins again like a fresh install.
    func eraseEverything() {
        defaults.removeObject(forKey: saveKey)
        defaults.removeObject(forKey: Self.unreadableKey)
        defaults.removeObject(forKey: Self.firstDayLineKey)
        lines.forget()
        defaults.removeObject(forKey: ShopDeal.closetKey)
        defaults.removeObject(forKey: ShopDeal.roomKey)
        defaults.removeObject(forKey: OutfitSet.seenKey)
        defaults.removeObject(forKey: Keepsake.shownKey)
        defaults.removeObject(forKey: JourneyView.seenKey)
        defaults.removeObject(forKey: Self.tripShownKey)
        defaults.removeObject(forKey: Self.setsKey)
        moreSets = nil
        tickUndos = []
        defaults.removeObject(forKey: GardenThing.key)
        defaults.set(Date(), forKey: Self.startedOverKey)
        if live {
            UserDefaults(suiteName: GojWidgetSnapshot.group)?.removeObject(forKey: GojWidgetSnapshot.ticksKey)
            FocusActivity.end()
        }
        loading = true
        weekendsOff = []; breaks = []; lowDay = nil
        completions = []; paws = 0; tripIndex = 0; giftsReady = 0; stars = 0
        streakShown = 0; streakShownOn = nil
        pawsEver = 0; dotsFound = 0; giftStars = 0; freshFind = nil
        focusSession = nil; focusLogs = []; parkedThoughts = []
        questDay = nil; arriving = nil; choreLogs = []
        waitingQuests = []; lastWheelChore = nil
        scratchCard = nil
        moods = []; brainDump = []; goodThings = []
        questClaims = [:]; joinedEvents = []; eventDays = [:]; eventsWon = []
        ownedOutfits = []; worn = []
        ownedDecor = []; placedDecor = []; setsDone = []
        seedStarterContent(replacing: true)
    }

    private func seedStarterContent(replacing: Bool = false) {
        startDate = Date()
        habits = [
            Habit(title: "Drink a glass of water", duration: "1 min", icon: "icon-water", tileHex: 0xDDF2FD, time: .morning),
            Habit(title: "Stretch like a cat", duration: "2 min", icon: "icon-stretch", tileHex: 0xEEE8FC, time: .morning),
            Habit(title: "Open the curtains", duration: "10 sec", icon: "icon-curtains", tileHex: 0xFFF2D2, time: .morning),
            Habit(title: "Take my meds", duration: "10 sec", icon: "icon-pills", tileHex: 0xE0F7EE, time: .morning),
            Habit(title: "Walk to the mailbox", duration: "5 min", icon: "icon-sneaker", tileHex: 0xFFE7E1, time: .afternoon),
            Habit(title: "Reply to one text", duration: "1 min", icon: "icon-phone", tileHex: 0xE3E6FB, time: .afternoon),
            Habit(title: "Brain dump for 2 min", duration: "2 min", icon: "icon-notebook", tileHex: 0xEEE8FC, time: .evening),
        ]
        funMenu = Self.starterFunMenu
        windDown = Self.starterWindDown
        paws = 0
        loading = false
        save(replacing: replacing)
    }
}

// MARK: - One good thing (2026-12-18)

extension HabitStore {
    /// Today's good thing, if one is written.
    var goodThingToday: GoodThing? {
        goodThings.last { Calendar.current.isDateInToday($0.date) }
    }

    /// Writes today's good thing, or changes it. One a day; an empty line takes it away.
    func keepGoodThing(_ text: String, now: Date = Date()) {
        let words = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(GoodThing.maxLength))
        goodThings.removeAll { Calendar.current.isDate($0.date, inSameDayAs: now) }
        if !words.isEmpty { goodThings.append(GoodThing(text: words, date: now)) }
        save()
    }

    /// Home asks once the day's first three are ticked, or from 6 pm after any tick, until it is written.
    var asksForGoodThing: Bool {
        guard goodThingToday == nil else { return false }
        let done = doneTodayCount
        guard done > 0 else { return false }
        return done >= min(batchSize, today.count) || Calendar.current.component(.hour, from: Date()) >= 18
    }

    func goodThings(from start: Date, to end: Date) -> [GoodThing] {
        goodThings.filter { $0.date >= start && $0.date < end }
    }
}

extension HabitStore.Snapshot {
    /// The save as it goes to iCloud: without anything about how someone feels. Apple's rule 5.1.3 keeps health
    /// information out of iCloud, so moods, low energy days and the mark of a mood check-in stay on this phone.
    var forCloud: Self {
        var s = self
        s.moods = nil
        s.lowDay = nil
        s.questClaims = questClaims?.compactMapValues { let rest = $0.filter { $0 != .moodCheckIn }; return rest.isEmpty ? nil : rest }
        return s
    }
}
