import Foundation

/// The first plan, made from the welcome's answers (review number 4, 2026-12-23). Before this, three Yes
/// cards pushed every other answer out. Now each question has its own say, so changing one answer always
/// changes something the person can see:
/// - getting up picks the first goal of the day, "what would make life better" picks one more
/// - the "Sound like you?" cards answered Yes count most: up to two goals. With none, the rest of the
///   answers pick one (`need`)
/// - energy sets how big every goal is
/// - getting up also picks when Mei says hi
/// - "No plan for the day" gives every goal a time; all the blockers are in `words`
/// - blockers, goal, energy and getting up pick which "Sound like you?" cards show (`cardsToShow`)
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
    /// Mei's words under the title: what gets in the way.
    var words: String
    /// When Mei says hi, picked from how they get up, and why.
    var hello: TimeOfDay
    var helloWhy: String?
    /// Mei's line on Home on the first day. A goal it names is in the plan.
    var firstDay: String?
    var ownHint: String

    var habits: [Habit] { goals.map(\.asHabit) }
    /// The fix pictures for the Yes cards that are in the plan, with the words the plan uses.
    var cards: [StarterFix] {
        goals.compactMap { goal in
            StarterFix.ready.first { $0.image == goal.picture && $0.answers != nil }.map { var fix = $0; fix.habit = goal.title; return fix }
        }
    }

    /// Which "Sound like you?" cards to show, the most telling first: two to four, from what was said
    /// before them. Two for someone who is ready and has nothing in the way.
    static func cardsToShow(answers a: [String: String], blockers: Set<String>, of all: [RelateStatement] = RelateStatement.ready) -> [RelateStatement] {
        var score: [String: Int] = [:]
        func add(_ points: Int, _ cards: String...) { for c in cards { score["relate_" + c, default: 0] += points } }
        if blockers.contains("adhd") { add(6, "tabs"); add(2, "doorway", "hyperfocus") }
        if blockers.contains("motivation") { add(6, "chair"); add(2, "time") }
        if blockers.contains("plan") { add(6, "doorway"); add(2, "tabs") }
        if blockers.contains("time") { add(6, "coffee"); add(2, "hyperfocus", "time") }
        switch a["goal"] {
        case "productive": add(2, "tabs")
        case "active": add(2, "time", "hyperfocus")
        case "consistent": add(2, "chair")
        case "calm": add(2, "doorway")
        default: add(1, "coffee")
        }
        if a["energy"] == "low" { add(1, "chair") }
        if a["energy"] == "high" { add(1, "hyperfocus") }
        if ["20to30", "gt30"].contains(a["wakeup"] ?? "") { add(1, "coffee") }
        let ranked = all.enumerated().sorted {
            let l = score[$0.element.id] ?? 0, r = score[$1.element.id] ?? 0
            return l == r ? $0.offset < $1.offset : l > r
        }.map(\.element)
        let telling = ranked.filter { (score[$0.id] ?? 0) > 1 }.count
        return Array(ranked.prefix(blockers.subtracting(["nothing"]).isEmpty ? 2 : min(4, max(3, telling))))
    }

    /// The cards answered Yes, as the welcome saves them (`adhdy.answer.relate_chair` = yes), in the
    /// order they were shown. Home makes the same plan from these as the plan screen did.
    static func yesCards(in answers: [String: String], blockers: Set<String>) -> [String] {
        let order = cardsToShow(answers: answers, blockers: blockers).map(\.id)
        let yes = RelateStatement.all.map(\.id).filter { answers[$0] == "yes" }
        return order.filter(yes.contains) + yes.filter { !order.contains($0) }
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
            start = goal([("Open the curtains", "10 sec"), ("Curtains open, look outside", "1 min"), ("Open curtains and window", "1 min")],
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
            wish = goal([("Write down one thing to do", "1 min"), ("One task for 2 minutes", "2 min"), ("One task for 5 minutes", "5 min")],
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
            wish = goal([("Notice one nice thing", "10 sec"), ("Do one thing I like", "2 min"), ("Do something I like", "5 min")],
                        "icon-heart", 0xFFE7E1, .anytime, a["goal"] == "unsure" ? "Because you're not sure yet" : nil)
        }

        /// What helps with a card answered Yes.
        func fix(_ card: String) -> Goal? {
            switch card {
            case "relate_chair":
                return goal([("Put 1 thing away", "10 sec"), ("Put 5 things away", "2 min"), ("Clear the clothes chair", "5 min")],
                            "icon-laundry", 0xEEE8FC, .evening, "Because clothes pile up", picture: "fix_chair")
            case "relate_tabs":
                return goal([("Close one tab", "10 sec"), ("One tab, one task", "1 min"), ("One tab, one task", "5 min")],
                            "icon-tabs", 0xE3E6FB, .anytime, "Because one task becomes twenty", picture: "fix_tabs")
            case "relate_coffee":
                return goal([("One warm sip of coffee", "10 sec"), ("Coffee while it's warm", "5 min"), ("Coffee while it's warm", "5 min")],
                            "icon-coffee", 0xFFE7E1, .morning, "Because your coffee goes cold", picture: "fix_coffee")
            case "relate_doorway":
                return goal([("Say it out loud first", "10 sec"), ("Say it out loud first", "10 sec"), ("Say it out loud first", "10 sec")],
                            "icon-chat", 0xDDF2FD, .anytime, "Because you forget why you came", picture: "fix_doorway")
            case "relate_time":
                return goal([("Phone face down for 1 minute", "1 min"), ("Phone face down for 5 minutes", "5 min"), ("Phone in another room", "5 min")],
                            "icon-phone", 0xE3E6FB, .afternoon, "Because phone minutes add up", picture: "fix_phone")
            case "relate_hyperfocus":
                return goal([("One sip of water", "10 sec"), ("Drink a glass of water", "1 min"), ("Drink a glass of water", "1 min")],
                            "icon-water", 0xDDF2FD, .morning, "Because you forget to eat", picture: "fix_water")
            default: return nil
            }
        }

        /// Without a Yes card: what the other answers ask for most.
        func need() -> Goal {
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
        // No plan for the day: every goal gets its time.
        if blockers.contains("plan") {
            for i in picked.indices where picked[i].time == .anytime { picked[i].time = .afternoon }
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
        words = kept.map { "I kept it \($0)." } ?? (blockers.contains("nothing") ? "You're ready, so let's start." : "Small steps, picked for you.")

        // After a slow morning there is room for a hello; a quick one is up at nine.
        let slow = ["20to30", "gt30"].contains(a["wakeup"] ?? "")
        hello = slow ? .afternoon : .morning
        let up = ["0to10": "you get up quickly", "10to20": "getting up takes a moment", "20to30": "getting up takes a while", "gt30": "mornings are slow"]
        helloWhy = up[a["wakeup"] ?? ""].map { [hello] in "\(hello.rawValue), because \($0)" }

        if slow { firstDay = "Slow mornings are OK. First: \(start.title.prefix(1).lowercased() + start.title.dropFirst())." }
        else if a["energy"] == "low" { firstDay = "Low energy? One tiny thing is plenty." }
        else if a["goal"] == "calm" { firstDay = "No rush here. One calm thing." }
        else { firstDay = nil }

        ownHint = blockers.contains("adhd") ? "Something small, like take my meds" : "Something small, like stretch"
    }

    /// The answers one by one, in a few words each, for "Making your plan".
    static func said(yes: [String] = [], answers a: [String: String], blockers: Set<String>) -> [String] {
        let words: [String: [String: String]] = [
            "wakeup": ["0to10": "Up in 10 minutes", "10to20": "Up in 20 minutes", "20to30": "Up in 30 minutes", "gt30": "Slow mornings"],
            "energy": ["high": "High energy", "medium": "Medium energy", "low": "Low energy"],
            "goal": ["productive": "Getting more done", "active": "Moving more", "consistent": "More consistent", "calm": "Feeling calmer", "unsure": "Not sure yet"],
        ]
        var out = ["wakeup", "energy", "goal"].compactMap { q in a[q].flatMap { words[q]?[$0] } }
        let names = [("adhd", "My ADHD brain"), ("motivation", "Low motivation"), ("plan", "No plan"), ("time", "Not enough time"), ("nothing", "I'm ready")]
            .filter { blockers.contains($0.0) }.map(\.1)
        if let first = names.first { out.append(names.count > 1 ? "\(first) +\(names.count - 1)" : first) }
        return out + yes.prefix(2).compactMap { id in RelateStatement.all.first { $0.id == id }?.short }
    }
}
