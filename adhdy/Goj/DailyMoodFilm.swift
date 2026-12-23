#if DEBUG
import SwiftUI

/// Debug builds only: draws the mood moment frame by frame into a folder, the same on a slow computer as
/// on a fast one, to look at every instant (`-debug.moodFrames <folder>`). Options: `-debug.moodPick Sad`,
/// `-debug.moodFrom 0 -debug.moodTo 6 -debug.moodFps 10`, `-debug.moodSize 375x667`, `-debug.moodHover YES`
/// (slides over all six first), `-debug.moodStart home`, `-debug.moodSkip YES`, `-debug.moodType 1.3`.
enum DailyMoodFilm {
    static var folder: String? { UserDefaults.standard.string(forKey: "debug.moodFrames") }

    @MainActor static func run() {
        guard let folder else { return }
        let d = UserDefaults.standard
        func number(_ key: String, _ other: Double) -> Double { d.object(forKey: key) == nil ? other : d.double(forKey: key) }
        let side = (d.string(forKey: "debug.moodSize") ?? "402x874").split(separator: "x").compactMap { Double($0) }
        let size = CGSize(width: side[0], height: side[1])
        let small = size.height < 700
        let plan = MoodLayout(size: size, top: small ? 20 : 59, bottom: small ? 0 : 34, type: number("debug.moodType", 1))
        let show = DailyMoodShow(start: d.string(forKey: "debug.moodStart") == "home" ? .home : .splash,
                                 button: CGRect(x: size.width - 136, y: size.height * 0.60, width: 44, height: 44),
                                 mei: CGRect(x: size.width / 2 - 70, y: size.height * 0.33, width: 140, height: 148))
        let picks = Mood(rawValue: d.string(forKey: "debug.moodPick") ?? "") ?? .sparky
        let hovers = d.bool(forKey: "debug.moodHover")
        let skip = d.bool(forKey: "debug.moodSkip")
        let still = d.bool(forKey: "debug.moodStill")
        let pickAt = number("debug.moodPickAt", hovers ? 4.7 : 2.4)
        let worn = OutfitID.allCases.filter { (d.string(forKey: "debug.moodWear") ?? "").split(separator: ",").map(String.init).contains($0.rawValue) }
        let springs = MoodSprings()
        let fps = number("debug.moodFps", 10), from = number("debug.moodFrom", 0), to = number("debug.moodTo", pickAt + picks.leaves + 1)
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        var frame = 0, next = from
        while Double(frame) / 60 <= to {
            let t = Double(frame) / 60
            frame += 1
            let order = Mood.allCases.filter { $0 != picks } + [picks]
            let i = Int((t - 2) / 0.42)
            var hover: Mood?, since = 1.0
            if hovers, t >= 2, t < pickAt { hover = order[min(5, i)]; since = t - 2 - 0.42 * Double(min(5, i)) }
            else if !hovers, t >= pickAt - 0.12, t < pickAt, !skip { hover = picks; since = t - pickAt + 0.12 }
            let r = skip ? 0 : max(0, t - pickAt)
            let q = skip ? max(0, min(1, (t - pickAt) / MoodClock.skipping)) : max(0, min(1, (r - picks.leaves) / MoodClock.leaving))
            let clock = still
                ? MoodClock(t: 3, wait: 0, hover: hover, hoverFor: 1, pet: nil, pick: r > 0 ? picks : nil, r: r > 0 ? picks.settled : 0, q: 0, skipping: false, still: true, morning: false)
                : MoodClock(t: t, wait: max(0, t - MoodClock.ready), hover: hover, hoverFor: since, held: hovers ? 0.3 : 0.12, pet: nil,
                            pick: r > 0 ? picks : nil, r: r, q: q, skipping: skip && t >= pickAt, still: false, morning: d.bool(forKey: "debug.moodMorning"))
            springs.step(to: Date(timeIntervalSinceReferenceDate: 1000 + t), clock: clock, plan: plan, show: show, still: still)
            guard t + 1e-6 >= next else { continue }
            next += 1 / fps
            autoreleasepool {
                let page = MoodScene(plan: plan, c: clock, springs: springs, show: show, worn: worn, nextIcon: "icon-water", hearts: 0)
                    .background(Color(hex: 0x4759B8))
                let draw = ImageRenderer(content: page)
                draw.scale = number("debug.moodScale", 1)
                if let png = draw.uiImage?.pngData() {
                    try? png.write(to: URL(fileURLWithPath: String(format: "%@/f%06.3f.png", folder, t)))
                }
            }
        }
        try? "done".write(toFile: folder + "/done.txt", atomically: true, encoding: .utf8)
        exit(0)
    }
}
#endif
