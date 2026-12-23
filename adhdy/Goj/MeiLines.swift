import Foundation

/// What Mei says on Home (review number 5, 2026-12-23). `group(_:)` says which kind of line fits the
/// moment, `Group.lines` holds the words, and `MeiLines` keeps one line for the whole visit, uses up
/// a group before anything in it comes back, and never says the same thing on two visits in a row.
/// Rules for a new line: everyday words, no guilt, nothing about the person's day that the app does
/// not know, and one row on a small iPhone (there is a test). {name}, {She}, {days} and {next} are filled in.
final class MeiLines {
    enum Part: String, CaseIterable {
        case morning, midday, evening, night

        init(_ date: Date) {
            switch Calendar.current.component(.hour, from: date) {
            case 5..<11: self = .morning
            case 11..<17: self = .midday
            case 17..<22: self = .evening
            default: self = .night          // Mei goes to sleep at 10 pm
            }
        }

        static var now: Part {
            #if DEBUG
            if UserDefaults.standard.string(forKey: "debug.gojGreet") == "night" { return .night }
            switch UserDefaults.standard.string(forKey: "debug.dayPart") {
            case "morning": return .morning
            case "day": return .midday
            case "sunset": return .evening
            case "night": return .night
            default: break
            }
            #endif
            return Part(Date())
        }
    }

    /// What is true right now.
    struct Moment {
        var part = Part.midday
        var asleep = false              // Mei is asleep in the scene
        var mood: Mood?
        var onBreak = false
        var lowDay = false              // a low energy day is on
        var hasGoals = true             // any goal at all
        var due = 3                     // goals on today's list
        var done = 0
        var setDone = false             // the goals on screen are done, more are waiting
        var streak = 0
        var firstOfDay = true           // the first visit of the day
        var firstDay = false            // nothing was ever ticked and it is day one
        var daysAway = 0

        var allDone: Bool { due > 0 && done >= due }
        /// Stressed, Sad or Tired: nothing cheerful then.
        var low: Bool { mood == .stressed || mood == .sad || mood == .foggy }
    }

    enum Group: String, CaseIterable {
        case onBreak, lowMood, lowMoodRest, lowDay, lowDayDone, noGoals, freeDay, firstDay, back, streak
        case morningNone, morningSome, morningDone
        case middayNone, middaySome, middayDone
        case eveningNone, eveningSome, eveningDone
        case nightNone, nightSome, nightDone, nightLow, nightAwake
        case setDone
        case tick, tickSet, tickAll, tickLow

        var lines: [String] {
            switch self {
            case .onBreak: return ["You're on a break. Rest well.", "Break time. I'll be here.", "Your streak is safe. Rest well."]
            case .lowMood: return ["I'm close by. No rush.", "Go gently today. I'm here.", "Just being here is enough.",
                                   "One tiny thing, or none. Both are fine.", "I'm glad you're here.", "Want to sit with me for a bit?"]
            case .lowMoodRest: return ["Nothing more for today. I'm here.", "Rest now. I'm staying close.", "You can rest. I've got you."]
            case .lowDay: return ["Small day. That's okay.", "Just this one. It's a full day.", "Low energy? One is plenty."]
            case .lowDayDone: return ["That was enough. Rest well.", "A full day. Time to rest.", "One was all we needed."]
            case .noGoals: return ["Add one tiny thing. I'll be here.", "What's one tiny thing for today?", "Nothing here yet. Want to add one?"]
            case .freeDay: return ["Nothing to do today. Enjoy it.", "Free day. Let's do nothing.", "No goals today. Nice and open."]
            case .firstDay: return ["First day. One tiny thing is plenty.", "Hi, I'm {name}. Which one is easiest?", "Day one. Let's go easy."]
            case .back: return ["You're back. Good to see you.", "Hi again. I kept your spot.", "There you are. One tiny thing?", "Good to have you here."]
            case .streak: return ["{days} days together. I like this.", "{days} days in a row. Look at us.", "One goal today makes it {next} days.",
                                  "{days} days. You and me.", "{days} days so far. No rush today."]

            case .morningNone: return ["Morning. Which one is easiest?", "Good morning. Let's start small.", "Morning. One tiny thing first?",
                                       "New day. No rush.", "Good morning. Ready when you are."]
            case .morningSome: return ["Good start. I saw that.", "Already started. I like it.", "Nice morning. One more, or a break?"]
            case .morningDone: return ["All done, and it's still morning.", "All done already. The day is yours.", "Everything's done. Go enjoy your day."]

            case .middayNone: return ["Hi. Which one is easiest?", "Time for one small thing?", "No rush. Pick one.",
                                      "Start anywhere. I'm with you.", "Hey. Want to do one together?"]
            case .middaySome: return ["Nice going. One more, or a break?", "You started. That's the hard part.", "Good work so far."]
            case .middayDone: return ["All done. Enjoy your afternoon.", "All done. Want to just hang out?", "That's everything. Nice work."]

            case .eveningNone: return ["Good evening. Something easy?", "Still time. Just one.", "Evening. One tiny thing, or just sit?",
                                       "Good evening. No rush at all.", "One small thing, then we rest?"]
            case .eveningSome: return ["Good work today. One more, or rest?", "You did something today. It counts.", "Nice work. We can slow down now."]
            case .eveningDone: return ["All done. Time to get cozy.", "All done for today. Time to rest.", "That's everything. Come sit with me."]

            case .nightNone: return ["Zzz. See you tomorrow.", "Shh. {She}'s asleep. Good night.", "Zzz. It can wait. Sleep well.", "It's late. Let's both rest."]
            case .nightSome: return ["Zzz. Nice work today.", "Zzz. Today was enough. Good night.", "Shh. {She}'s asleep. You did well."]
            case .nightDone: return ["Zzz. All done. Sleep well.", "All done today. Good night.", "Shh. {She}'s asleep. All done."]
            case .nightLow: return ["Zzz. I'm right here.", "Rest well. I'm close by.", "Zzz. Tomorrow is a new day."]
            case .nightAwake: return ["Oh, hi. I'm up now.", "Hi. Let's be quiet together.", "A quiet moment. Just us."]

            case .setDone: return ["That's a good set. Take a break.", "Those are done. Rest a bit?", "Nice set. The others can wait."]

            case .tick: return ["Nice one!", "Well done!", "You did it!", "Look at you go!", "I saw that. Nice.", "Yes! That counts."]
            case .tickSet: return ["Good set. Take a break.", "Those are done. Nice work!", "Look at that. Break time?"]
            case .tickAll: return ["All done for today. Amazing!", "That's everything. I'm proud of you.", "All done! Come rest with me."]
            case .tickLow: return ["That counts. Really.", "You did it. I'm proud of you.", "Nice and gentle. Well done."]
            }
        }
    }

    /// Which kind of line fits. What is special wins over the hour; a hard mood wins over anything cheerful.
    static func group(_ m: Moment) -> Group {
        if m.asleep {
            if m.low { return .nightLow }
            return m.allDone ? .nightDone : m.done > 0 ? .nightSome : .nightNone
        }
        if m.onBreak, m.done == 0 { return .onBreak }
        if m.low { return m.allDone || (m.due == 0 && m.hasGoals) ? .lowMoodRest : .lowMood }
        if m.lowDay { return m.allDone ? .lowDayDone : .lowDay }
        if m.due == 0 { return m.hasGoals ? .freeDay : .noGoals }
        if m.done == 0 {
            if m.daysAway >= 2 { return .back }
            if m.firstDay { return .firstDay }
            // Once a day, or someone with a streak would never hear anything else.
            if m.streak >= 3, m.firstOfDay, m.part != .night { return .streak }
        }
        if m.part == .night { return .nightAwake }
        if m.setDone, !m.allDone { return .setDone }
        switch m.part {
        case .morning: return m.allDone ? .morningDone : m.done > 0 ? .morningSome : .morningNone
        case .midday: return m.allDone ? .middayDone : m.done > 0 ? .middaySome : .middayNone
        default: return m.allDone ? .eveningDone : m.done > 0 ? .eveningSome : .eveningNone
        }
    }

    /// Right after a tick.
    static func tickGroup(_ m: Moment) -> Group {
        if m.low || m.lowDay { return .tickLow }
        return m.allDone ? .tickAll : m.setDone ? .tickSet : .tick
    }

    // MARK: One line for each visit

    static let usedKey = "goj.lines.used", lastKey = "goj.lines.last", dayKey = "goj.lines.day"

    private let defaults: UserDefaults
    private var shown: [Group: String] = [:]        // this visit's lines
    private(set) var firstOfDay = true
    private(set) var daysAway = 0
    /// Swapped in tests.
    var choose: ([String]) -> String? = { $0.randomElement() }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        newVisit()
    }

    /// The app opened or came back to the front.
    func newVisit(at now: Date = Date()) {
        shown = [:]
        let today = Calendar.current.startOfDay(for: now)
        let before = defaults.double(forKey: Self.dayKey)
        firstOfDay = before != today.timeIntervalSinceReferenceDate
        daysAway = before > 0 ? max(0, Calendar.current.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: before), to: today).day ?? 0) : 0
        defaults.set(today.timeIntervalSinceReferenceDate, forKey: Self.dayKey)
        #if DEBUG
        if UserDefaults.standard.string(forKey: "debug.gojGreet") == "back" { daysAway = 3 }
        #endif
    }

    /// The visit's line for `group`. `more` joins the group's own lines (Mei's mood of the day);
    /// `first` is said before any of them.
    func line(_ group: Group, more: [String] = [], first: String? = nil) -> String {
        if let line = shown[group] { return line }
        let line = next(group, more: more, first: first)
        shown[group] = line
        return line
    }

    /// The next unused line of `group`, never the one said last.
    func next(_ group: Group, more: [String] = [], first: String? = nil) -> String {
        var used = defaults.dictionary(forKey: Self.usedKey) as? [String: [String]] ?? [:]
        let last = defaults.string(forKey: Self.lastKey)
        let all = group.lines + more
        var gone = used[group.rawValue] ?? []
        let pick: String
        if let first, !gone.contains(first), first != last {
            pick = first
        } else {
            var left = all.filter { !gone.contains($0) && $0 != last }
            if left.isEmpty { gone = []; left = all.filter { $0 != last } }
            pick = choose(left) ?? all[0]
        }
        used[group.rawValue] = gone + [pick]
        defaults.set(used, forKey: Self.usedKey)
        defaults.set(pick, forKey: Self.lastKey)
        return pick
    }

    func forget() {
        for key in [Self.usedKey, Self.lastKey, Self.dayKey] { defaults.removeObject(forKey: key) }
        newVisit()
    }

    /// The real words.
    static func filled(_ line: String, streak: Int) -> String {
        line.replacingOccurrences(of: "{name}", with: MeiName.shown)
            .replacingOccurrences(of: "{She}", with: MeiPronoun.subject)
            .replacingOccurrences(of: "{days}", with: "\(streak)")
            .replacingOccurrences(of: "{next}", with: "\(streak + 1)")
    }
}

extension HabitStore {
    func meiMoment(asleep: Bool, part: MeiLines.Part = .now) -> MeiLines.Moment {
        MeiLines.Moment(part: part, asleep: asleep, mood: moodToday, onBreak: isOnBreak(Date()), lowDay: lowHabit != nil,
                        hasGoals: habits.contains { $0.repeatRule != .once }, due: today.count, done: doneTodayCount,
                        setDone: !currentBatch.isEmpty && currentBatch.allSatisfy(\.isDoneToday), streak: streak,
                        firstOfDay: lines.firstOfDay,
                        firstDay: completions.isEmpty && Calendar.current.isDateInToday(startDate), daysAway: lines.daysAway)
    }

    /// What Mei says when nothing is happening. The same all visit, until something changes.
    func idleLine(asleep: Bool, part: MeiLines.Part = .now) -> String {
        let m = meiMoment(asleep: asleep, part: part)
        let group = MeiLines.group(m)
        var more: [String] = []
        // Mei's mood of the day is one of the lines: its props are beside Mei then.
        switch group {
        case .morningNone, .middayNone, .eveningNone: more = [MeiMood.of().ask]
        case .morningSome, .middaySome, .eveningSome: more = [MeiMood.of().after]
        default: break
        }
        let first = group == .firstDay ? firstDayWords : nil     // from the welcome's answers
        return MeiLines.filled(lines.line(group, more: more, first: first), streak: m.streak)
    }

    /// The first tick of the day looks after Mei's mood of the day, when that is what the scene shows.
    var tickHelpsMei: Bool {
        let m = meiMoment(asleep: false)
        return m.done == 1 && !m.setDone && !m.allDone && !m.low && !m.lowDay && m.part != .night
    }

    /// What Mei says right after a tick.
    func cheerLine() -> String {
        if tickHelpsMei { return MeiMood.of().thanks }
        return MeiLines.filled(lines.next(MeiLines.tickGroup(meiMoment(asleep: false))), streak: streak)
    }
}
