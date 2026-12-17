import SwiftUI

/// The 30 quests (owner's list, 2026-12-16): small enough for two minutes, and almost anyone can do
/// them without buying anything. `Chore` is the old name from when all of them were chores.
/// A quest's place in `all` is saved (waiting quests, the card on the table): only add at the end,
/// and change a quest in its own place.
struct Chore: Identifiable {
    enum Group: CaseIterable {
        case home, body, phone, people, calm        // the order around the wheel

        var fill: Color {
            switch self {
            case .home: return Color(hex: 0xE3F6EC)
            case .body: return Color(hex: 0xFDE6D6)
            case .phone: return Color(hex: 0xDCF4FB)
            case .people: return Color(hex: 0xFBE4F3)
            case .calm: return Color(hex: 0xFFF3C4)
            }
        }
        var ink: Color {
            switch self {
            case .home: return Color(hex: 0x2F8A5B)
            case .body: return Color(hex: 0xB0562A)
            case .phone: return Color(hex: 0x2A7FA0)
            case .people: return Color(hex: 0xB33F86)
            case .calm: return Color(hex: 0x9A7410)
            }
        }

        /// The group's quests, two neighbours for each day's wheel, so a pair is never twice the same kind of thing.
        fileprivate var turns: [Int] {
            switch self {
            case .home: return [0, 29, 7, 3, 9, 28, 1, 6, 5, 2, 8, 4]
            case .body: return [10, 11, 12, 13, 14]
            case .calm: return [15, 16, 17, 18, 19]
            case .people: return [20, 21, 22, 23]
            case .phone: return [24, 25, 26, 27]
            }
        }
    }

    let id: Int
    let group: Group
    let label: String       // on the wheel: 11 letters at most
    let sentence: String    // on the action card
    let icon: String        // SVG path, 24x24 line icon
    var mine: MineTask? = nil   // one of your own things, not one of the 30

    var fill: Color { mine == nil ? group.fill : Color(hex: 0xECE6FF) }
    var ink: Color { mine == nil ? group.ink : Color(hex: 0x5B47C9) }

    private static let rows: [(Group, String, String, String)] = [
        (.home, "Small Sweep", "Sweep one small spot", "M17 2l-6 10M5 12h10l2 9H3z"),
        (.home, "Clear Chair", "Take the clothes off one chair", "M7 3v9h10V3M5 12h14v3H5zM7 15v6M17 15v6"),
        (.home, "Make Bed", "Pull the covers up on your bed", "M3 18v-6h18v6M3 21v-3M21 21v-3M3 12V7h7v5M14 9h5a2 2 0 0 1 2 2v1"),
        (.home, "Put Away", "Put five things back where they go", "M3 8l9-5 9 5v8l-9 5-9-5zM3 8l9 5 9-5M12 13v8"),
        (.home, "Dishes", "Wash three dishes", "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 16a4 4 0 1 0 0-8 4 4 0 0 0 0 8z"),
        (.home, "Desk Reset", "Clear one corner of your desk", "M3 8h18M5 8v12M19 8v12M5 13h14"),
        (.home, "Sink Wipe", "Wipe the bathroom sink", "M3 13h18v2a5 5 0 0 1-5 5H8a5 5 0 0 1-5-5zM9 13V6.5a3 3 0 0 1 6 0V8"),
        (.home, "Laundry", "Put dirty clothes in the basket", "M4 9h16l-2 11H6zM8 9l4-5 4 5"),
        (.home, "Fridge Tidy", "Throw out one old thing from the fridge", "M6 2h12v20H6zM6 9h12M9.5 5v1.5M9.5 12v3"),
        (.home, "One Counter", "Wipe one counter", "M12 3l2 5 5 2-5 2-2 5-2-5-5-2 5-2z"),
        (.body, "Drink Water", "Drink a glass of water", "M6 4h12l-1.6 16H7.6zM6.9 11c2-1.4 3.4 1.2 5.1 0s3.1-1.4 5.1 0"),
        (.body, "Big Stretch", "Stretch your arms up high",
         "M12 8a2.2 2.2 0 1 0 0-4.4A2.2 2.2 0 0 0 12 8zM4.5 4l5 7h5l5-7M9.5 11v5l-2 5.5M14.5 11v5l2 5.5M9.5 16h5"),
        (.body, "Short Walk", "Walk for two minutes, anywhere", "M3 7v9h18v-2c0-2-3-2.5-5-3.5L11 6.5c-1 2-4 2-8 .5zM3 20h18M13 12l1.5-2M10 10.5l1.5-2"),
        (.body, "Shoulders", "Roll your shoulders ten times", "M4 12a8 8 0 0 1 14-5.3M18 2.7v4h-4M20 12a8 8 0 0 1-14 5.3M6 21.3v-4h4"),
        (.body, "Wash Face", "Wash your face", "M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11zM9 14a3 3 0 0 0 3 3"),
        (.calm, "Breathe", "Take five slow breaths", "M3 9h11a3 3 0 1 0-3-3M3 13h15a3 3 0 1 1-3 3M3 17h7"),
        (.calm, "Window Time", "Look out a window for one minute", "M5 3h14v18H5zM12 3v18M5 12h14"),
        (.calm, "One Song", "Listen to one song you love",
         "M9 18V5l11-2v13M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0zM20 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0z"),
        (.calm, "Fresh Air", "Step outside for a minute",
         "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.4 1.4M17.6 17.6L19 19M19 5l-1.4 1.4M6.4 17.6L5 19"),
        (.calm, "Good Thing", "Write down one good thing from today", "M4 20l1-5L16 4l4 4L9 19zM13.5 6.5l4 4"),
        (.people, "Text Hello", "Text a friend just to say hi", "M4 5h16v11h-9l-5 4v-4H4zM8.5 10.5h.01M12 10.5h.01M15.5 10.5h.01"),
        (.people, "One Reply", "Reply to one message", "M10 5l-6 6 6 6M4 11h10a6 6 0 0 1 6 6v2"),
        (.people, "Say Thanks", "Say thank you to someone", "M12 20C5 15.5 3 12 3 8.8A4.8 4.8 0 0 1 12 6.5A4.8 4.8 0 0 1 21 8.8C21 12 19 15.5 12 20z"),
        (.people, "Send Photo", "Send someone a photo that made you smile", "M4 5h16v14H4zM4 16l5-5 4 4 2.5-2.5L20 17M15.5 9h.01"),
        (.phone, "Old Photos", "Delete five old photos", "M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14M10 11v6M14 11v6"),
        (.phone, "Close Tabs", "Close the tabs you don't need", "M3 4h18v16H3zM3 8.5h18M10 12l4 4M14 12l-4 4"),
        (.phone, "Charge Up", "Put your phone on the charger", "M13 2L5 13h6l-1 9 9-12h-6z"),
        (.phone, "Tomorrow", "Look at tomorrow's plan", "M4 6h16v15H4zM4 10.5h16M8 3v4M16 3v4M9 15.5l2 2 4-4"),
        (.home, "Toss Three", "Throw away three things", "M4 9l2 12h12l2-12M12 2.5V15M8.5 11.5L12 15l3.5-3.5"),
        (.home, "Shoes Away", "Put your shoes where they go", "M3 16h18v-2l-7-2-2-4H8L3 12zM3 19h18"),
    ]

    static let all: [Chore] = rows.enumerated().map { i, q in
        Chore(id: i, group: q.0, label: q.1, sentence: q.2, icon: q.3)
    }

    static func at(_ index: Int) -> Chore { all[min(max(index, 0), all.count - 1)] }

    /// The four quests changed on 2026-12-16, under the words old logs still have.
    static let oldNames = ["Sweep the room": 0, "Clean the shower caddy": 6, "Organize the spice rack": 8, "Clean the appliances": 9,
        // Rewritten on 2026-12-17 so every quest is a real, quick win (owner: "not cringe").
        "Organize the remotes": 1, "Wipe the door knobs": 2, "Put items back where they go": 3, "Wipe down the kettle": 4,
        "Arrange the bookshelf": 5, "Wipe your phone": 7, "Walk around the room once": 12, "Look out of a window for a minute": 16,
        "Write down one good thing": 19, "Text a friend hello": 20, "Send someone a photo": 23, "Put one cup in the sink": 29]

    static func index(named name: String) -> Int? { all.firstIndex { $0.sentence == name } ?? oldNames[name] }

    /// The wheel's ten for a day: two from every group, others the next day, never all cleaning.
    /// Neighbours on the wheel are always from different groups, so their colours differ.
    /// Up to three of your own things (`mine`) take places spread around the wheel (2026-12-16).
    static func wheel(on date: Date = Date(), mine: [MineTask] = [], calendar: Calendar = .current) -> [Chore] {
        let midnight = calendar.startOfDay(for: date)
        let day = Int((midnight.timeIntervalSinceReferenceDate + Double(calendar.timeZone.secondsFromGMT(for: midnight))) / 86_400)
        var ten = (0..<2).flatMap { half in
            Group.allCases.map { g in
                let n = g.turns.count
                return all[g.turns[(((day * 2 + half) % n) + n) % n]]
            }
        }
        for (n, task) in mine.prefix(mineSlots.count).enumerated() {
            ten[mineSlots[n]] = Chore(mine: task, number: n)
        }
        // Never the same thing twice: a quest that says what one of yours says gives way to
        // another quest of its group.
        let yours = Set(ten.compactMap(\.mine).map { short($0.text).lowercased() })
        for i in ten.indices where ten[i].mine == nil && yours.contains(ten[i].label.lowercased()) {
            let g = ten[i].group
            if let other = g.turns.map({ all[$0] }).first(where: { q in !ten.contains { $0.id == q.id } }) { ten[i] = other }
        }
        return ten
    }

    /// Where your own things go: never side by side, and each takes a different group's place.
    static let mineSlots = [0, 6, 2, 8, 4]
    /// How many of your own things the wheel holds at most.
    static let mineMax = 5

    /// A slice for one of your own things. Its id is outside the 30 (1000 and up).
    init(mine task: MineTask, number: Int) {
        id = 1000 + number
        group = .home
        label = Self.short(task.text)
        sentence = task.text
        icon = task.kind == .habit
            ? "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM8 12.5l2.7 2.7L16.5 9.5"            // a ticked circle
            : "M6 3h9l4 4v14H6zM15 3v4h4M9 12h7M9 16h5"                                  // a note
        mine = task
    }

    init(id: Int, group: Group, label: String, sentence: String, icon: String) {
        self.id = id; self.group = group; self.label = label; self.sentence = sentence; self.icon = icon
    }

    /// Words that fit on a slice: whole words up to 11 letters, else the first 10 and a dot dot dot.
    /// Small words are left out first ("Take my meds" is "Take meds"); when it still doesn't fit, the
    /// first and last words ("Drink a glass of water" is "Drink water").
    /// What a slice shows: a quest's name, or your own words whole on up to two even lines
    /// (owner, 2026-12-17: cut words like "Call…" or "Like cat" looked cringe). Each line fits
    /// the slice (11 letters); only when two lines are not enough is it shortened to one.
    var wheelLines: [String] { mine.map { Self.lines($0.text) } ?? [label] }

    static func lines(_ text: String, max: Int = 11) -> [String] {
        let all = text.split(whereSeparator: \.isWhitespace).map(String.init)
        if all.joined(separator: " ").count <= max { return [all.joined(separator: " ")] }
        let articles: Set<String> = ["a", "an", "the", "my", "your", "some"]
        for words in [all, all.filter { !articles.contains($0.lowercased()) }] where words.count > 1 {
            let splits = (1..<words.count).map { (words[..<$0].joined(separator: " "), words[$0...].joined(separator: " ")) }
                .filter { $0.0.count <= max && $0.1.count <= max }
            if let best = splits.min(by: { Swift.max($0.0.count, $0.1.count) < Swift.max($1.0.count, $1.1.count) }) {
                return [best.0, best.1]
            }
        }
        return [short(text, max: max)]
    }

    static func short(_ text: String, max: Int = 11) -> String {
        let all = text.split(whereSeparator: \.isWhitespace).map(String.init)
        if all.joined(separator: " ").count <= max { return all.joined(separator: " ") }
        // Articles first ("Take my meds" is "Take meds"), then the verb ("Get out of bed" is
        // "Out of bed"), so the words still read as words.
        let articles: Set<String> = ["a", "an", "the", "my", "your", "some"]
        let plain = all.filter { !articles.contains($0.lowercased()) }
        if plain.joined(separator: " ").count <= max { return plain.joined(separator: " ") }
        if plain.count > 2 {
            let rest = plain.dropFirst().joined(separator: " ")
            if rest.count <= max, !articles.contains(plain[1].lowercased()) { return rest.prefix(1).uppercased() + rest.dropFirst() }
        }
        let small: Set<String> = ["a", "an", "the", "my", "your", "of", "some", "to", "for", "and", "with"]
        let words = all.filter { !small.contains($0.lowercased()) }
        if words.joined(separator: " ").count <= max { return words.joined(separator: " ") }
        if words.count > 2, let f = words.first, let l = words.last, f.count + 1 + l.count <= max { return f + " " + l }
        var out = ""
        for w in words {
            let next = out.isEmpty ? w : out + " " + w
            if next.count > max { break }
            out = next
        }
        if out.isEmpty { out = String(text.trimmingCharacters(in: .whitespaces).prefix(max - 1)) + "\u{2026}" }
        else if out.count < words.joined(separator: " ").count, out.count <= max - 1 { out += "\u{2026}" }
        return out
    }
}
