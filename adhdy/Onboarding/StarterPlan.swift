import Foundation

/// The first plan, made from the welcome's answers (review number 4, 2026-12-23). Before this, three Yes
/// cards pushed every other answer out. Now each question has its own say, so changing one answer always
/// changes something the person can see:
/// - getting up picks the first goal of the day, "what would make life better" picks one more
/// - the "Do you relate?" cards answered Yes count most: up to two goals. With none, the rest of the
///   answers pick one (`need`)
/// - energy sets how big every goal is
/// - sleep picks when Mei says hi, and short nights keep the evening free
/// - "No plan for the day" gives every goal a time; all the blockers and the support are in `words`
///
/// Three goals, four with two Yes cards. Every reason is something the person said. Never "Take my meds":
/// only they can add that one (`ownHint`).
struct StarterPlan: Equatable {
    struct Goal: Equatable {
        var title: String
        var duration: String
        var icon: String
        var tile: UInt32
        var time: TimeOfDay
        /// Why it is here, from an answer. Nil if that question was not answered: never made up.
        var reason: String?
        /// Its picture on "Here's how we'll make it easier", if it has one.
        var picture: String?

        var asHabit: Habit { Habit(title: title, duration: duration, icon: icon, tileHex: tile, time: time) }
    }

    var goals: [Goal]
    /// Mei's words under the title: what gets in the way, and who is there.
    var words: String
    /// When Mei says hi, picked from the sleep answer, and why.
    var hello: TimeOfDay
    var helloWhy: String?
    /// Mei's line on Home on the first day. A goal it names is in the plan.
    var firstDay: String?
    var ownHint: String

    var habits: [Habit] { goals.map(\.asHabit) }
    /// The fix pictures of the goals that are in the plan, with the words the plan uses.
    var cards: [StarterFix] {
        goals.compactMap { goal in
            StarterFix.ready.first { $0.image == goal.picture }.map { var fix = $0; fix.habit = goal.title; return fix }
        }
    }

    /// The cards answered Yes, as the welcome saves them (`adhdy.answer.relate_chair` = yes).
    static func yesCards(in answers: [String: String]) -> [String] {
        RelateStatement.all.map(\.id).filter { answers[$0] == "yes" }
    }

    init(yes: [String], answers a: [String: String], blockers: Set<String>) {
        let size = ["low": 0, "high": 2][a["energy"] ?? ""] ?? 1
        /// Three sizes of the same thing: low, medium and high energy.
        func goal(_ sizes: [(String, String)], _ icon: String, _ tile: UInt32, _ time: TimeOfDay, _ reason: String?,
                  picture: String? = nil) -> Goal {
            Goal(title: sizes[size].0, duration: sizes[size].1, icon: icon, tile: tile, time: time, reason: reason, picture: picture)
        }

        let start: Goal
        switch a["wakeup"] {
        case "0to10":
            start = goal([("Open the curtains", "10 sec"), ("Curtains open, look outside", "1 min"), ("Open the curtains and window", "1 min")],
                         "icon-curtains", 0xFFF2D2, .morning, "Because you get up quickly")
        case "10to20":
            start = goal([("One stretch in bed", "10 sec"), ("Stretch in bed", "1 min"), ("Get up and stretch", "2 min")],
                         "icon-stretch", 0xEEE8FC, .morning, "Because getting up takes a moment")
        case "20to30":
            start = goal([("Feet on the floor", "10 sec"), ("Get out of bed", "1 min"), ("Out of bed, curtains open", "2 min")],
                         "icon-sun", 0xFFF2D2, .morning, "Because getting up takes a while", picture: "fix_bed")
        case "gt30":
            start = goal([("Sit up in bed", "10 sec"), ("Sit up, feet on the floor", "1 min"), ("Get up and wash my face", "2 min")],
                         "icon-sun", 0xFFF2D2, .morning, "Because mornings are slow", picture: "fix_bed")
        default:
            start = goal([("Open the curtains", "10 sec"), ("Open the curtains", "10 sec"), ("Open the curtains", "10 sec")],
                         "icon-curtains", 0xFFF2D2, .morning, nil)
        }

        let wish: Goal
        switch a["goal"] {
        case "productive":
            wish = goal([("Write down one thing to do", "1 min"), ("Start one task for 2 minutes", "2 min"), ("Do one task for 5 minutes", "5 min")],
                        "icon-target", 0xFFE7E1, .anytime, "Because you want to get more done")
        case "active":
            wish = goal([("Walk to the window", "10 sec"), ("Walk to the mailbox", "3 min"), ("Walk for 5 minutes", "5 min")],
                        "icon-sneaker", 0xFFE7E1, .afternoon, "Because you want to move more")
        case "consistent":
            wish = goal([("Say tomorrow's one thing", "10 sec"), ("Write tomorrow's one thing", "1 min"), ("Plan tomorrow in 3 lines", "2 min")],
                        "icon-checklist", 0xE3E6FB, .evening, "Because you want to be consistent")
        case "calm":
            wish = goal([("One slow breath", "10 sec"), ("Three slow breaths", "30 sec"), ("Sit quietly for 2 minutes", "2 min")],
                        "icon-wind", 0xDDF2FD, .anytime, "Because you want to feel calmer")
        default:
            wish = goal([("Notice one nice thing", "10 sec"), ("Do one thing I like", "2 min"), ("Do something I like for 5 minutes", "5 min")],
                        "icon-heart", 0xFFE7E1, .anytime, a["goal"] == "unsure" ? "Because you're not sure yet" : nil)
        }

        /// What helps with a card answered Yes.
        func fix(_ card: String) -> Goal? {
            switch card {
            case "relate_chair":
                return goal([("Put 1 thing away", "10 sec"), ("Put 5 things away", "2 min"), ("Clear the clothes chair", "5 min")],
                            "icon-laundry", 0xEEE8FC, .evening, "Because clothes pile up on your chair", picture: "fix_chair")
            case "relate_tabs":
                return goal([("Close one tab", "10 sec"), ("One tab, one task", "1 min"), ("One tab, one task", "5 min")],
                            "icon-tabs", 0xE3E6FB, .anytime, "Because one task becomes twenty", picture: "fix_tabs")
            case "relate_coffee":
                return goal([("One warm sip of coffee", "10 sec"), ("Coffee while it's warm", "5 min"), ("Coffee while it's warm", "5 min")],
                            "icon-coffee", 0xFFE7E1, .morning, "Because your coffee goes cold", picture: "fix_coffee")
            case "relate_doorway":
                return goal([("Say it out loud first", "10 sec"), ("Say it out loud first", "10 sec"), ("Say it out loud first", "10 sec")],
                            "icon-chat", 0xDDF2FD, .anytime, "Because you forget why you walked in", picture: "fix_doorway")
            case "relate_time":
                return goal([("Phone face down for 1 minute", "1 min"), ("Phone face down for 5 minutes", "5 min"), ("Phone in another room", "5 min")],
                            "icon-phone", 0xE3E6FB, .afternoon, "Because minutes on your phone add up", picture: "fix_phone")
            case "relate_hyperfocus":
                return goal([("One sip of water", "10 sec"), ("Drink a glass of water", "1 min"), ("Drink a glass of water", "1 min")],
                            "icon-water", 0xDDF2FD, .morning, "Because you forget to eat when focused", picture: "fix_water")
            default: return nil
            }
        }

        /// Without a Yes card: what the other answers ask for most.
        func need() -> Goal {
            if a["sleep"] == "lt6" {
                return goal([("Phone away at bedtime", "10 sec"), ("Phone on the charger at bedtime", "1 min"), ("Lights low before bed", "5 min")],
                            "icon-moon", 0xE3E6FB, .evening, "Because your nights are short")
            }
            if a["support"] == "few" {
                return goal([("Reply with one word", "10 sec"), ("Reply to one text", "1 min"), ("Text someone I like", "2 min")],
                            "icon-chat", 0xE3E6FB, .afternoon, "Because you often feel on your own")
            }
            if blockers.contains("adhd") {
                return goal([("Write down one thought", "10 sec"), ("Empty my head on paper", "2 min"), ("Empty my head on paper", "5 min")],
                            "icon-notebook", 0xEEE8FC, .evening, "Because of your ADHD brain")
            }
            if blockers.contains("motivation") {
                return goal([("Press play on one song", "10 sec"), ("Play one song I love", "3 min"), ("Dance to one song", "3 min")],
                            "icon-headphones", 0xDDF2FD, .afternoon, "Because motivation runs low")
            }
            if blockers.contains("plan") {
                return goal([("Pick one thing for today", "10 sec"), ("Write today's one thing", "1 min"), ("Write today's three things", "2 min")],
                            "icon-map", 0xE3E6FB, .morning, "Because your day has no plan yet")
            }
            if blockers.contains("time") {
                return goal([("Do one 10 second thing", "10 sec"), ("Do one 2 minute thing", "2 min"), ("Do the quickest task first", "2 min")],
                            "icon-hourglass", 0xFFF2D2, .afternoon, "Because time is tight")
            }
            let why = ["low": "Because your energy is low", "medium": "Because your energy fades later", "high": "Because you have plenty of energy"]
            return goal([("One sip of water", "10 sec"), ("Drink a glass of water", "1 min"), ("Fill a bottle and drink", "2 min")],
                        "icon-water", 0xDDF2FD, .morning, why[a["energy"] ?? ""])
        }

        let fixes = yes.compactMap(fix).prefix(2)
        var picked = [start, wish] + (fixes.isEmpty ? [need()] : Array(fixes))
        let bedtime = "Because your nights are short"
        for i in picked.indices {
            // Short nights: the evening is for bed, so nothing else waits there.
            if a["sleep"] == "lt6", picked[i].time == .evening, picked[i].reason != bedtime { picked[i].time = .afternoon }
            // No plan for the day: every goal gets its time.
            if blockers.contains("plan"), picked[i].time == .anytime { picked[i].time = .afternoon }
        }
        // As Home lists them, so the first one here is the first one there.
        let order = TimeOfDay.allCases
        goals = picked.enumerated().sorted {
            let l = order.firstIndex(of: $0.element.time)!, r = order.firstIndex(of: $1.element.time)!
            return l == r ? $0.offset < $1.offset : l < r
        }.map(\.element)

        let ways = [("time", "short"), ("motivation", "easy to start"), ("adhd", "simple"), ("plan", "planned out")]
            .filter { blockers.contains($0.0) }.map(\.1)
        let kept = ways.count < 2 ? ways.first : ways.dropLast().joined(separator: ", ") + " and " + ways.last!
        let start1 = kept.map { "I kept it \($0)." } ?? (blockers.contains("nothing") ? "You're ready, so let's start." : "Small steps, picked for you.")
        let there = ["few": "You're not doing this alone.", "some": "You can count on me too.", "strong": "One more on your team: me."]
        words = [start1, there[a["support"] ?? ""]].compactMap { $0 }.joined(separator: " ")

        let sleep = ["lt6": "less than 6 hours", "6to8": "6 to 8 hours", "8to10": "8 to 10 hours", "gt10": "more than 10 hours"][a["sleep"] ?? ""]
        hello = ["lt6", "gt10"].contains(a["sleep"] ?? "") ? .afternoon : .morning
        helloWhy = sleep.map { [hello] in "\(hello.rawValue), because you sleep \($0)." }

        if ["20to30", "gt30"].contains(a["wakeup"] ?? "") { firstDay = "Slow mornings are OK. First: \(start.title.prefix(1).lowercased() + start.title.dropFirst())." }
        else if a["energy"] == "low" { firstDay = "Low energy? One tiny thing is plenty." }
        else if a["goal"] == "calm" { firstDay = "No rush here. One calm thing." }
        else { firstDay = nil }

        ownHint = blockers.contains("adhd") ? "Something small, like take my meds" : "Something small, like stretch"
    }

    /// The answers one by one, in a few words each, for "Making your plan".
    static func said(answers a: [String: String], blockers: Set<String>) -> [String] {
        let words: [String: [String: String]] = [
            "sleep": ["lt6": "Under 6 hours of sleep", "6to8": "6 to 8 hours of sleep", "8to10": "8 to 10 hours of sleep", "gt10": "Over 10 hours of sleep"],
            "wakeup": ["0to10": "Up in 10 minutes", "10to20": "Up in 20 minutes", "20to30": "Up in 30 minutes", "gt30": "Slow mornings"],
            "energy": ["high": "High energy", "medium": "Medium energy", "low": "Low energy"],
            "goal": ["productive": "Getting more done", "active": "Moving more", "consistent": "More consistent", "calm": "Feeling calmer", "unsure": "Not sure yet"],
            "support": ["strong": "Lots of people", "some": "A few people", "few": "Not many people"],
        ]
        var out = ["sleep", "wakeup", "energy", "goal", "support"].compactMap { q in a[q].flatMap { words[q]?[$0] } }
        let names = [("adhd", "My ADHD brain"), ("motivation", "Low motivation"), ("plan", "No plan"), ("time", "Not enough time"), ("nothing", "I'm ready")]
            .filter { blockers.contains($0.0) }.map(\.1)
        if let first = names.first { out.append(names.count > 1 ? "\(first) +\(names.count - 1)" : first) }
        return out
    }
}
