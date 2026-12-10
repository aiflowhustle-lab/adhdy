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

    var tile: Color { Color(hex: tileHex) }

    var isDoneToday: Bool {
        guard let d = doneOn else { return false }
        return Calendar.current.isDateInToday(d)
    }

    var isDueToday: Bool {
        switch repeatRule {
        case .daily: return true
        case .weekdays: return !Calendar.current.isDateInWeekend(Date())
        case .once: return doneOn == nil || isDoneToday
        }
    }
}

struct Completion: Codable {
    var habitID: UUID
    var date: Date
}

// MARK: - Store

final class HabitStore: ObservableObject {
    @Published private(set) var habits: [Habit] = []
    @Published private(set) var completions: [Completion] = []
    @Published private(set) var paws = 0              // points toward the current trip
    @Published private(set) var tripIndex = 0         // which adventure Goj is on
    @Published private(set) var giftsReady = 0        // finished trips not opened yet

    // Added for Focus, Brain tools, Quests and Progress
    @Published private(set) var startDate = Date()    // first launch, so days before it aren't "missed"
    @Published private(set) var stars = 0             // spent in Goj's closet
    @Published private(set) var focusSession: FocusSession? = nil
    @Published private(set) var focusLogs: [FocusLog] = []
    @Published private(set) var parkedThoughts: [String] = []
    /// Chore Wheel: spins left in this window, when they come back, and chores marked done.
    @Published private(set) var wheelSpinsLeft: Int = HabitStore.wheelSpinsPerWindow
    @Published private(set) var wheelRefreshAt: Date? = nil
    @Published private(set) var choreLogs: [ChoreLog] = []
    /// Lucky Paw cards: cards left in this window (its own counter), when they come back, and the card on the table.
    @Published private(set) var scratchCardsLeft: Int = HabitStore.scratchCardsPerWindow
    @Published private(set) var scratchRefreshAt: Date? = nil
    @Published private(set) var scratchCard: ScratchCard? = nil
    @Published private(set) var moods: [MoodEntry] = []
    @Published var brainDump: [ListItem] = [] { didSet { save() } }
    @Published var funMenu: [ListItem] = [] { didSet { save() } }
    @Published var windDown: [ListItem] = [] { didSet { save() } }
    @Published private(set) var questClaims: [String: [QuestKind]] = [:]   // day key -> claimed quests
    @Published private(set) var joinedEvents: [String] = []
    @Published private(set) var eventDays: [String: [String]] = [:]        // event id -> day keys with all quests done
    @Published private(set) var eventsWon: [String] = []
    @Published private(set) var ownedOutfits: [OutfitID] = []
    /// What Goj has on: at most one piece per slot (head, neck, floor).
    @Published private(set) var worn: [OutfitID] = []

    let pawsPerHabit = 5
    let pawsPerTrip = 25
    let starsPerTrip = 20
    let batchSize = 3                                 // habits shown at once
    let trips = Souvenir.all.map(\.place)

    /// Souvenirs on the shelf: one per finished trip whose gift has been opened, up to all ten.
    var souvenirs: [Souvenir] {
        #if DEBUG
        if let forced = UserDefaults.standard.object(forKey: "debug.souvenirs") as? String, let n = Int(forced) {
            return Array(Souvenir.all.prefix(max(0, n)))
        }
        #endif
        return Array(Souvenir.all.prefix(max(0, tripIndex - giftsReady)))
    }

    private let saveKey = "goj.habits.v1"
    private var loading = false

    init() {
        loading = true
        if !load() { seedStarterContent() }
        loading = false
        takeWidgetTicks()
        publishWidget()
        syncReminders()
        // Coming back to the front: take in what was ticked on the widget, clear the widget's ticks
        // if a new day began, and top up the next days' reminders.
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.takeWidgetTicks()
            self?.publishWidget()
            self?.syncReminders()
        }
    }

    // MARK: Today

    /// Today's habits, sorted by time of day (then the order they were added).
    var today: [Habit] {
        let order = TimeOfDay.allCases
        return habits.enumerated()
            .filter { $0.element.isDueToday }
            .sorted {
                let a = order.firstIndex(of: $0.element.time) ?? 0
                let b = order.firstIndex(of: $1.element.time) ?? 0
                return a == b ? $0.offset < $1.offset : a < b
            }
            .map { $0.element }
    }

    /// The batch of up to 3 on screen. Ticked ones stay; the next 3 come once all 3 are done.
    var currentBatch: [Habit] {
        let list = today
        var start = 0
        while start < list.count {
            let chunk = Array(list[start..<min(start + batchSize, list.count)])
            if chunk.contains(where: { !$0.isDoneToday }) { return chunk }
            start += batchSize
        }
        return Array(list.suffix(min(batchSize, list.count)))   // everything done: show the last batch
    }

    /// Not-done habits that aren't in the current batch.
    var waitingForLater: [Habit] {
        let ids = Set(currentBatch.map(\.id))
        return today.filter { !ids.contains($0.id) && !$0.isDoneToday }
    }

    var unfinishedToday: [Habit] { today.filter { !$0.isDoneToday } }
    var doneTodayCount: Int { today.filter(\.isDoneToday).count }
    var allDoneToday: Bool { !today.isEmpty && today.allSatisfy(\.isDoneToday) }
    var tripName: String { trips[tripIndex % trips.count] }

    /// What Goj says when nothing is happening. Chill and cool.
    var idleLine: String {
        if today.isEmpty { return "Add one tiny thing. I'll be here." }
        if allDoneToday { return "Done for today. Rest is part of it." }
        if currentBatch.allSatisfy(\.isDoneToday) { return "All three. Take a breather." }
        // The same line all hour, so it never flickers; it changes with the time of day and the streak.
        let hour = Calendar.current.component(.hour, from: Date())
        if doneTodayCount == 0 {
            if streak >= 3 { return "Day \(streak + 1) is waiting. One thing keeps it." }
            if hour < 5 { return "Quiet hours. One thing, or sleep." }   // not "Morning" at 1 am
            if hour < 11 { return "Morning. One tiny thing first." }
            if hour >= 18 { return "Evening counts too. One thing." }
            return "No rush. One thing. You got this."
        }
        if hour >= 18 { return "Nice day. One more, or call it." }
        return "Smooth. One more when you're ready."
    }

    /// What Goj says right after a tick.
    func cheerLine() -> String {
        if allDoneToday { return "That's everything. So cool." }
        if currentBatch.allSatisfy(\.isDoneToday) { return "All three. Take a breather." }
        return ["Nice. That's one. Easy.", "Smooth. Keep it chill.", "Look at you. Cool.", "Yep. You did that."].randomElement()!
    }

    // MARK: Other days (Home's day switcher)

    /// Habits for any day: today's list for today; for other days, what was due (past) or is planned (future).
    func habits(on day: Date) -> [Habit] {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return today }
        let past = cal.startOfDay(for: day) < cal.startOfDay(for: Date())
        let order = TimeOfDay.allCases
        return habits.enumerated()
            .filter { pair in
                let h = pair.element
                switch h.repeatRule {
                case .daily: return true
                case .weekdays: return !cal.isDateInWeekend(day)
                case .once: return past ? isDone(h, on: day) : h.doneOn == nil
                }
            }
            .sorted {
                let a = order.firstIndex(of: $0.element.time) ?? 0
                let b = order.firstIndex(of: $1.element.time) ?? 0
                return a == b ? $0.offset < $1.offset : a < b
            }
            .map { $0.element }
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
        var finishedTrip = false
        if habits[i].isDoneToday {
            habits[i].doneOn = nil
            if let j = completions.lastIndex(where: { $0.habitID == habit.id && Calendar.current.isDateInToday($0.date) }) {
                completions.remove(at: j)
            }
            paws = max(0, paws - pawsPerHabit)
        } else {
            habits[i].doneOn = Date()
            completions.append(Completion(habitID: habit.id, date: Date()))
            finishedTrip = addPaws(pawsPerHabit)
            if checkQuests() { finishedTrip = true }
        }
        save()
        return finishedTrip
    }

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

    func add(_ habit: Habit) {
        habits.append(habit)
        save()
    }

    /// Saves changes to a habit's name, icon, time and steps. Whether it is ticked stays as it is.
    func update(_ habit: Habit) {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        var changed = habit
        changed.doneOn = habits[i].doneOn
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
        save()
    }

    /// Adds paws. Returns true if that finished a trip (which also gives stars).
    @discardableResult
    private func addPaws(_ amount: Int) -> Bool {
        paws += amount
        var finished = false
        while paws >= pawsPerTrip {
            paws -= pawsPerTrip
            tripIndex += 1
            giftsReady += 1
            stars += starsPerTrip
            finished = true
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

    func wins(on day: Date) -> Int {
        completions.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }.count
    }

    private func didWin(on day: Date) -> Bool {
        completions.contains { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    var winsThisWeek: Int {
        guard let week = weekCalendar.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return completions.filter { week.contains($0.date) }.count
    }

    // MARK: Streak (one missed day a week counts as a rest day)

    /// The rest day of the week that holds `day`: the first missed day of that week
    /// (between your first day and yesterday). Missing another day that week breaks the streak.
    func restDay(inWeekOf day: Date) -> Date? {
        let cal = weekCalendar
        guard let week = cal.dateInterval(of: .weekOfYear, for: day) else { return nil }
        let first = cal.startOfDay(for: startDate)
        let todayStart = cal.startOfDay(for: Date())
        var d = week.start
        while d < week.end && d < todayStart {
            if d >= first && !didWin(on: d) { return d }
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        return nil
    }

    func status(of day: Date) -> DayStatus {
        let cal = Calendar.current
        let d = cal.startOfDay(for: day)
        let todayStart = cal.startOfDay(for: Date())
        if d == todayStart { return .today(wins(on: d)) }
        if d > todayStart || d < cal.startOfDay(for: startDate) { return .future }
        if didWin(on: d) { return .done }
        if let rest = restDay(inWeekOf: d), cal.isDate(rest, inSameDayAs: d) { return .rest }
        return .missed
    }

    /// Rest days still free this week (0 or 1).
    var restDaysLeftThisWeek: Int { restDay(inWeekOf: Date()) == nil ? 1 : 0 }

    var streak: Int {
        let cal = Calendar.current
        var count = didWin(on: Date()) ? 1 : 0
        guard var day = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date())) else { return count }
        let first = cal.startOfDay(for: startDate)
        while day >= first {
            switch status(of: day) {
            case .done: count += 1
            case .rest: break
            default: return count
            }
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    /// The longest run of days ever, counted the same way as `streak` (rest days keep a run going).
    var longestStreak: Int {
        let cal = Calendar.current
        var day = cal.startOfDay(for: startDate)
        let todayStart = cal.startOfDay(for: Date())
        var run = 0, best = 0
        while day <= todayStart {
            switch status(of: day) {
            case .done: run += 1
            case .today(let n): if n > 0 { run += 1 }
            case .missed: run = 0
            case .rest, .future: break
            }
            best = max(best, run)
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return max(best, streak)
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

    /// Ends the session and logs the minutes spent. Returns the minutes logged.
    @discardableResult
    func endFocus() -> Int {
        guard let s = focusSession else { return 0 }
        let minutes = Int((s.elapsed() / 60).rounded())
        focusSession = nil
        if minutes > 0 {
            focusLogs.append(FocusLog(date: Date(), minutes: minutes))
            checkQuests()
        }
        save()
        return minutes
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

    func mood(on day: Date) -> Mood? {
        moods.last { Calendar.current.isDate($0.date, inSameDayAs: day) }?.mood
    }

    /// One check-in a day; checking in again changes today's mood. Returns the paws it earned
    /// (the day's first check-in gives a bonus; later ones give none).
    @discardableResult
    func checkIn(_ mood: Mood) -> Int {
        let before = tripIndex * pawsPerTrip + paws
        moods.removeAll { Calendar.current.isDateInToday($0.date) }
        moods.append(MoodEntry(date: Date(), mood: mood))
        checkQuests()
        save()
        return tripIndex * pawsPerTrip + paws - before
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
            Quest(kind: .tickHabits, title: "Tick \(habitGoal) tiny \(habitGoal == 1 ? "thing" : "things")",
                  icon: "icon-paw", tile: Theme.tileBlue,
                  progress: min(habitGoal, wins(on: Date())), goal: habitGoal, reward: 10,
                  claimed: claimed.contains(.tickHabits)),
            Quest(kind: .focusMinutes, title: "Focus with Goj for 10 min",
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
        return ownedOutfits.contains(outfit)
    }

    /// Buys with stars. Returns false if there aren't enough.
    @discardableResult
    func buy(_ outfit: OutfitID) -> Bool {
        guard !owns(outfit), stars >= outfit.price else { return false }
        stars -= outfit.price
        ownedOutfits.append(outfit)
        save()
        return true
    }

    func isWearing(_ outfit: OutfitID) -> Bool { worn.contains(outfit) }

    /// The welcome's gift: his to keep, and on him from the first minute. Costs nothing.
    func takeWelcomeGift(_ outfit: OutfitID) {
        if !ownedOutfits.contains(outfit) { ownedOutfits.append(outfit) }
        worn.removeAll { $0.slot == outfit.slot }
        worn.append(outfit)
        save()
    }

    /// Puts it on (in place of whatever was in that slot), or takes it off if he has it on.
    func wear(_ outfit: OutfitID) {
        guard owns(outfit) else { return }
        if isWearing(outfit) {
            worn.removeAll { $0 == outfit }
        } else {
            worn.removeAll { $0.slot == outfit.slot }
            worn.append(outfit)
        }
        save()
    }

    // MARK: Chore Wheel

    static let wheelSpinsPerWindow = 3
    static let wheelRefreshSeconds: TimeInterval = 30 * 60

    /// Gives the spins back once the refresh time has passed.
    func refreshWheelIfNeeded(now: Date = Date()) {
        guard let at = wheelRefreshAt, now >= at else { return }
        wheelSpinsLeft = Self.wheelSpinsPerWindow
        wheelRefreshAt = nil
        save()
    }

    /// Uses one spin. The refresh countdown starts with the first spin of a window.
    @discardableResult
    func useWheelSpin(now: Date = Date()) -> Bool {
        refreshWheelIfNeeded(now: now)
        guard wheelSpinsLeft > 0 else { return false }
        wheelSpinsLeft -= 1
        if wheelRefreshAt == nil { wheelRefreshAt = now.addingTimeInterval(Self.wheelRefreshSeconds) }
        save()
        return true
    }

    /// Testing helper: all spins back, no countdown.
    func resetWheel() {
        wheelSpinsLeft = Self.wheelSpinsPerWindow
        wheelRefreshAt = nil
        save()
    }

    func logChore(_ name: String) {
        choreLogs.append(ChoreLog(date: Date(), chore: name))
        save()
    }

    // MARK: Lucky Paw cards

    static let scratchCardsPerWindow = 3
    static let scratchRefreshSeconds: TimeInterval = 30 * 60
    static let scratchBonuses = [5, 10, 10, 15, 20]

    /// Gives the cards back once the refresh time has passed.
    func refreshScratchIfNeeded(now: Date = Date()) {
        guard let at = scratchRefreshAt, now >= at else { return }
        scratchCardsLeft = Self.scratchCardsPerWindow
        scratchRefreshAt = nil
        save()
    }

    /// Deals a new card with a different chore than the last one. Uses one card; the refresh
    /// countdown starts with the first card of a window. `choreCount` is how many chores there are.
    @discardableResult
    func dealScratchCard(choreCount: Int, now: Date = Date()) -> Bool {
        refreshScratchIfNeeded(now: now)
        guard scratchCardsLeft > 0, choreCount > 0 else { return false }
        var pick = Int.random(in: 0..<choreCount)
        if choreCount > 1, let last = scratchCard?.chore {
            while pick == last { pick = Int.random(in: 0..<choreCount) }
        }
        scratchCard = ScratchCard(chore: pick, bonus: Self.scratchBonuses.randomElement() ?? 10)
        scratchCardsLeft -= 1
        if scratchRefreshAt == nil { scratchRefreshAt = now.addingTimeInterval(Self.scratchRefreshSeconds) }
        save()
        return true
    }

    func revealScratchCard() {
        guard scratchCard != nil, scratchCard?.revealed == false else { return }
        scratchCard?.revealed = true
        save()
    }

    /// A Lucky Paw chore was marked done: log it like the wheel does and add the card's bonus paws.
    func finishScratchChore(_ name: String, bonus: Int) {
        choreLogs.append(ChoreLog(date: Date(), chore: name))
        addPaws(bonus)
        save()
    }

    /// Testing helper: all cards back, no countdown, and a fresh card.
    func resetScratch(choreCount: Int) {
        scratchCardsLeft = Self.scratchCardsPerWindow
        scratchRefreshAt = nil
        save()
        dealScratchCard(choreCount: choreCount)
    }

    // MARK: Saving

    private struct Snapshot: Codable {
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
        var wheelSpinsLeft: Int?
        var wheelRefreshAt: Date?
        var choreLogs: [ChoreLog]?
        var scratchCardsLeft: Int?
        var scratchRefreshAt: Date?
        var scratchCard: ScratchCard?
    }

    private func save() {
        guard !loading else { return }
        let snap = Snapshot(habits: habits, completions: completions, paws: paws, tripIndex: tripIndex,
                            giftsReady: giftsReady, startDate: startDate, stars: stars,
                            focusSession: focusSession, focusLogs: focusLogs, parkedThoughts: parkedThoughts,
                            moods: moods, brainDump: brainDump, funMenu: funMenu, windDown: windDown,
                            questClaims: questClaims, joinedEvents: joinedEvents, eventDays: eventDays,
                            eventsWon: eventsWon, ownedOutfits: ownedOutfits, wearing: worn.first, worn: worn,
                            wheelSpinsLeft: wheelSpinsLeft, wheelRefreshAt: wheelRefreshAt, choreLogs: choreLogs,
                            scratchCardsLeft: scratchCardsLeft, scratchRefreshAt: scratchRefreshAt, scratchCard: scratchCard)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
        publishWidget()
        syncReminders()
    }

    private func load() -> Bool {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return false }
        habits = s.habits
        completions = s.completions
        paws = s.paws
        tripIndex = s.tripIndex
        giftsReady = s.giftsReady
        // Old saves have no start date: use the first tick, or today.
        startDate = s.startDate ?? s.completions.map(\.date).min() ?? Date()
        stars = s.stars ?? s.tripIndex * starsPerTrip
        focusSession = s.focusSession
        focusLogs = s.focusLogs ?? []
        parkedThoughts = s.parkedThoughts ?? []
        moods = s.moods ?? []
        brainDump = s.brainDump ?? []
        funMenu = s.funMenu ?? Self.starterFunMenu
        windDown = s.windDown ?? Self.starterWindDown
        questClaims = s.questClaims ?? [:]
        joinedEvents = s.joinedEvents ?? []
        eventDays = s.eventDays ?? [:]
        eventsWon = s.eventsWon ?? []
        ownedOutfits = s.ownedOutfits ?? []
        worn = s.worn ?? s.wearing.map { [$0] } ?? []
        wheelSpinsLeft = s.wheelSpinsLeft ?? Self.wheelSpinsPerWindow
        wheelRefreshAt = s.wheelRefreshAt
        choreLogs = s.choreLogs ?? []
        scratchCardsLeft = s.scratchCardsLeft ?? Self.scratchCardsPerWindow
        scratchRefreshAt = s.scratchRefreshAt
        scratchCard = s.scratchCard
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

    /// The tiny tasks offered on onboarding's last screen, by their id there.
    private static let starterTasks: [(id: String, habit: Habit)] = [
        ("bed", Habit(title: "Get out of bed", duration: "1 min", icon: "icon-sun", tileHex: 0xFFF2D2, time: .morning)),
        ("water", Habit(title: "Drink a glass of water", duration: "1 min", icon: "icon-water", tileHex: 0xDDF2FD, time: .morning)),
        ("teeth", Habit(title: "Brush teeth", duration: "2 min", icon: "icon-star", tileHex: 0xE0F7EE, time: .morning)),
        ("face", Habit(title: "Wash face", duration: "1 min", icon: "icon-rain", tileHex: 0xE3E6FB, time: .morning)),
        ("stretch", Habit(title: "Stretch for 1 minute", duration: "1 min", icon: "icon-stretch", tileHex: 0xEEE8FC, time: .morning)),
        ("breathe", Habit(title: "Take a deep breath", duration: "10 sec", icon: "icon-wind", tileHex: 0xDDF2FD, time: .anytime)),
        ("joy", Habit(title: "Do one thing that brings me joy", duration: "5 min", icon: "icon-heart", tileHex: 0xFFE7E1, time: .anytime)),
    ]

    /// First run only: Home starts with the tasks the person picked in onboarding instead of the
    /// built-in list. Does nothing once anything has been ticked or added.
    func useStarterTasks(_ ids: [String]) {
        let picked = Self.starterTasks.filter { ids.contains($0.id) }.map(\.habit)
        guard !picked.isEmpty, completions.isEmpty, habits.allSatisfy({ $0.doneOn == nil }) else { return }
        habits = picked
        save()
    }

    /// "Start over" on Me: forgets everything saved and begins again like a fresh install.
    func eraseEverything() {
        UserDefaults.standard.removeObject(forKey: saveKey)
        loading = true
        completions = []; paws = 0; tripIndex = 0; giftsReady = 0; stars = 0
        focusSession = nil; focusLogs = []; parkedThoughts = []
        wheelSpinsLeft = Self.wheelSpinsPerWindow; wheelRefreshAt = nil; choreLogs = []
        scratchCardsLeft = Self.scratchCardsPerWindow; scratchRefreshAt = nil; scratchCard = nil
        moods = []; brainDump = []
        questClaims = [:]; joinedEvents = []; eventDays = [:]; eventsWon = []
        ownedOutfits = []; worn = []
        seedStarterContent()
    }

    private func seedStarterContent() {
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
        save()
    }
}
