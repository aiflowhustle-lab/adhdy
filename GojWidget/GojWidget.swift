import SwiftUI
import WidgetKit
import CoreText
import AppIntents
import UserNotifications

// The widgets: Goj, the streak and today's three habits, on the Home Screen (small, medium) and the
// Lock Screen. A habit can be ticked on the medium one. The app writes `GojWidgetSnapshot` into the
// shared app group (adhdy/Goj/WidgetBridge.swift) and takes the widget's ticks in when it next opens.

/// A copy of the app's struct: keep the stored fields the same.
struct GojWidgetSnapshot: Codable, Equatable {
    struct Item: Codable, Equatable {
        var id: String
        var title: String
        var done: Bool
    }
    var day: Date
    var batch: [Item]
    var fresh: [Item]
    var doneToday: Int
    var streak: Int
    var worn: [String]
    var coat: String?
    var ahead: [[Item]]?

    static let group = "group.com.adhdy.app"
    static let key = "goj.widget.v2"
    static let ticksKey = "goj.widget.ticks"

    /// A tick made on the widget: shown at once, and left for the app to take in (paws, streak).
    static func tick(_ id: String) {
        guard let shared = UserDefaults(suiteName: group), var snap = load()?.rolled(to: Date()),
              let i = snap.batch.firstIndex(where: { $0.id == id }), !snap.batch[i].done else { return }
        snap.batch[i].done = true
        if snap.doneToday == 0 { snap.streak += 1 }       // the day's first tick keeps the streak going
        snap.doneToday += 1
        if let data = try? JSONEncoder().encode(snap) { shared.set(data, forKey: key) }
        var ticks = shared.array(forKey: ticksKey) as? [[String: Any]] ?? []
        ticks.append(["id": id, "at": Date().timeIntervalSinceReferenceDate])
        shared.set(ticks, forKey: ticksKey)
    }

    static func load() -> GojWidgetSnapshot? {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(GojWidgetSnapshot.self, from: data)
    }

    /// The same state on a later day: nothing ticked yet, the day's first three.
    func rolled(to day: Date) -> GojWidgetSnapshot {
        let cal = Calendar.current
        guard !cal.isDate(day, inSameDayAs: self.day) else { return self }
        let away = cal.dateComponents([.day], from: self.day, to: cal.startOfDay(for: day)).day ?? 0
        var s = self
        s.day = cal.startOfDay(for: day)
        s.batch = ahead.flatMap { $0.indices.contains(away - 1) ? $0[away - 1] : nil } ?? fresh
        s.ahead = ahead.map { Array($0.dropFirst(max(0, away))) }
        s.fresh = s.ahead?.first ?? fresh
        s.doneToday = 0
        if away > 1 { s.streak = 0 }      // not sure any more: say nothing rather than something wrong
        return s
    }

    static let sample = GojWidgetSnapshot(day: Date(), batch: [
        Item(id: "1", title: "Drink water", done: true), Item(id: "2", title: "Make the bed", done: false),
        Item(id: "3", title: "Stretch for 1 minute", done: false),
    ], fresh: [], doneToday: 1, streak: 3, worn: [])

    var allDone: Bool { !batch.isEmpty && batch.allSatisfy(\.done) }
    var next: Item? { batch.first { !$0.done } }
    /// Nothing to do today, but there is on another day.
    var freeDay: Bool { batch.isEmpty && ahead?.contains { !$0.isEmpty } == true }
}

/// Ticks one habit from the widget. Un-ticking stays in the app, so a stray tap can't undo anything.
struct TickHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Tick a habit"
    static var isDiscoverable = false

    @Parameter(title: "Habit") var habitID: String

    init() {}
    init(habitID: String) { self.habitID = habitID }

    func perform() async throws -> some IntentResult {
        GojWidgetSnapshot.tick(habitID)
        // Something is ticked now, so today's message from Mei and this habit's own reminder are not
        // needed any more (the same ids as in the app's `GojReminders`).
        let stamp = Int(Calendar.current.startOfDay(for: Date()).timeIntervalSinceReferenceDate)
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["goj.hello.\(stamp)", "goj.habit.\(habitID).\(stamp)"])
        return .result()
    }
}

struct GojEntry: TimelineEntry {
    let date: Date
    let snap: GojWidgetSnapshot?
}

struct GojProvider: TimelineProvider {
    func placeholder(in context: Context) -> GojEntry { GojEntry(date: Date(), snap: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (GojEntry) -> Void) {
        completion(GojEntry(date: Date(), snap: context.isPreview ? .sample : GojWidgetSnapshot.load()?.rolled(to: Date())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GojEntry>) -> Void) {
        let now = Date()
        let cal = Calendar.current
        let saved = GojWidgetSnapshot.load()
        var entries = [GojEntry(date: now, snap: saved?.rolled(to: now))]
        // Goj changes with the day (asleep at night, a wave in the morning), and at midnight the
        // ticks clear, all without the app being opened.
        let start = cal.startOfDay(for: now)
        for hour in [5, 11, 22, 24] {
            guard let at = cal.date(byAdding: .hour, value: hour, to: start), at > now else { continue }
            entries.append(GojEntry(date: at, snap: saved?.rolled(to: at)))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Look

enum Look {
    static let peri = Color(red: 0x6C / 255, green: 0x8C / 255, blue: 0xF5 / 255)
    static let periLight = Color(red: 0x86 / 255, green: 0xA2 / 255, blue: 0xF8 / 255)
    static let green = Color(red: 0x2F / 255, green: 0xBF / 255, blue: 0x71 / 255)

    static func font(_ size: CGFloat, _ face: String = "Black") -> Font {
        UIFont(name: "Nunito-\(face)", size: size) != nil
            ? .custom("Nunito-\(face)", fixedSize: size)
            : .system(size: size, weight: .heavy, design: .rounded)
    }

    static func registerFonts() {
        for face in ["Bold", "ExtraBold", "Black"] {
            guard UIFont(name: "Nunito-\(face)", size: 12) == nil,
                  let url = Bundle.main.url(forResource: "Nunito-\(face)", withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

/// Goj as on Home, in what he has on: proud once the three are done, asleep from 10 pm to 5 am,
/// waving in the morning while nothing is ticked yet.
private struct WidgetGoj: View {
    var snap: GojWidgetSnapshot?
    var date: Date

    /// The pose in his coat (pictures put together from the owner's coat parts, 2026-12-10).
    private var face: String { pose + (snap?.coat ?? "") }

    private var pose: String {
        let hour = Calendar.current.component(.hour, from: date)
        if snap?.allDone == true { return "GojHomeProud" }
        if hour >= 22 || hour < 5 { return "GojHomeSleep" }
        if hour < 11, snap?.doneToday == 0 { return "GojHomeWave" }
        return "GojHomeIdle"
    }

    /// The layers that lie under his feet (keep in step with `OutfitID.Slot.floor` in the app).
    private static let floor: Set<String> = ["WearRug", "WearCloudCushion", "WearGrassPatch", "WearStarRug", "WearPicnicBlanket", "WearPuddle", "WearLilyPad",
                                                     "WearStrawberryPicnic", "WearMoonRug", "WearCafeMat", "WearPetalMat", "WearLemonTowel", "WearLeafPile",
                                                     "WearCocoaBlanket", "WearLetterRug", "WearGardenPatch",
                                                     "WearRainMat", "WearHoneyRug", "WearBeachMat", "WearSundaeRug", "WearCampRug", "WearPageRug", "WearPumpkinRug", "WearMossRug", "WearGingerRug"]

    var body: some View {
        ZStack {
            if let snap {                                // what lies under his feet is drawn first
                ForEach(snap.worn.filter { Self.floor.contains($0) }, id: \.self) { Image($0).resizable().scaledToFit() }
            }
            Image(face).resizable().scaledToFit()
            if let snap, pose != "GojHomeSleep" {        // his clothes only fit the standing poses
                ForEach(snap.worn.filter { !Self.floor.contains($0) }, id: \.self) { layer in
                    Image(layer).resizable().scaledToFit()
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct StreakLine: View {
    var streak: Int
    var body: some View {
        Text(streak > 0 ? "\(streak) day streak" : "Mei")
            .font(Look.font(12, "ExtraBold"))
            .foregroundStyle(.white.opacity(0.9))
            .lineLimit(1)
    }
}

/// The big words: what is done today, or one calm nudge. Never a zero.
private struct Headline: View {
    var snap: GojWidgetSnapshot?
    var size: CGFloat

    var body: some View {
        let done = snap?.doneToday ?? 0
        VStack(alignment: .leading, spacing: 0) {
            Text(snap == nil ? "Hi." : done > 0 ? "\(done) done" : snap?.freeDay == true ? "Free day." : "One thing.")
                .font(Look.font(size))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(snap == nil ? "Open Mei." : done > 0 ? "today" : snap?.freeDay == true ? "Enjoy it." : "No rush.")
                .font(Look.font(12, "Bold"))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

private struct SmallView: View {
    var snap: GojWidgetSnapshot?
    var date: Date
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            WidgetGoj(snap: snap, date: date)
                .frame(width: 84, height: 89)
                .offset(x: 10, y: 11)
            VStack(alignment: .leading, spacing: 3) {
                StreakLine(streak: snap?.streak ?? 0)
                Headline(snap: snap, size: 25)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct HabitRow: View {
    var item: GojWidgetSnapshot.Item
    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle().fill(item.done ? Look.green : Color.white.opacity(0.28))
                if item.done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 20, height: 20)
            Text(item.title)
                .font(Look.font(14, "ExtraBold"))
                .foregroundStyle(.white.opacity(item.done ? 0.65 : 1))
                .strikethrough(item.done, color: .white.opacity(0.65))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(.white.opacity(0.16)))
    }
}

private struct MediumView: View {
    var snap: GojWidgetSnapshot?
    var date: Date
    var body: some View {
        HStack(spacing: 12) {
            // The rows say what is done, so this side is only Goj under his streak.
            VStack(alignment: .leading, spacing: 0) {
                StreakLine(streak: snap?.streak ?? 0)
                Spacer(minLength: 0)
                WidgetGoj(snap: snap, date: date)
                    .frame(width: 100, height: 106)
                    .offset(y: 12)
            }
            .frame(width: 104, alignment: .leading)

            VStack(alignment: .leading, spacing: 7) {
                if let snap, !snap.batch.isEmpty {
                    ForEach(Array(snap.batch.prefix(3).enumerated()), id: \.offset) { _, item in
                        if item.done {
                            // A done one is not a button: un-ticking stays in the app.
                            HabitRow(item: item)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("\(item.title), done")
                        } else {
                            Button(intent: TickHabitIntent(habitID: item.id)) { HabitRow(item: item) }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Mark done: \(item.title)")
                        }
                    }
                } else {
                    Text(snap?.freeDay == true ? "Nothing to do today. Enjoy it." : "Open Mei and pick one tiny habit.")
                        .font(Look.font(14, "ExtraBold"))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
        }
    }
}

// MARK: - Lock Screen

/// The Lock Screen ones are plain system text: the system draws them in one tint over the wallpaper.
private struct LockView: View {
    @Environment(\.widgetFamily) private var family
    var snap: GojWidgetSnapshot?

    private var done: Int { snap?.batch.filter(\.done).count ?? 0 }
    private var total: Int { max(1, snap?.batch.count ?? 3) }
    private var nextLine: String {
        if snap?.freeDay == true { return "Nothing to do today" }
        guard let snap, !snap.batch.isEmpty else { return "Open Mei to start" }
        return snap.next?.title ?? "All done. So cool."
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: Double(done), in: 0...Double(total)) {
                Text("Mei")
            } currentValueLabel: {
                Text("\(done)/\(total)").font(.system(size: 13, weight: .heavy, design: .rounded))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .accessibilityLabel("Mei, \(done) of \(total) done")
        case .accessoryInline:
            Text(snap?.next.map { "Next: \($0.title)" } ?? nextLine)
        default:
            VStack(alignment: .leading, spacing: 1) {
                Text((snap?.streak ?? 0) > 0 ? "Mei · \(snap?.streak ?? 0) day streak" : "Mei")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .widgetAccentable()
                Text(nextLine)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .lineLimit(1)
                Text(snap?.allDone == true ? "Rest easy." : snap?.freeDay == true ? "Enjoy it." : "\(done) of \(total) done. No rush.")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .opacity(0.8)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct GojWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: GojEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumView(snap: entry.snap, date: entry.date)
            case .systemSmall: SmallView(snap: entry.snap, date: entry.date)
            default: LockView(snap: entry.snap)
            }
        }
        .widgetURL(URL(string: "mei-widget://today"))       // the app knows the widget opened it
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Look.periLight, Look.peri], startPoint: .top, endPoint: .bottom)
        }
    }
}

struct GojWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GojWidget", provider: GojProvider()) { entry in
            GojWidgetView(entry: entry)
        }
        .configurationDisplayName("Mei")
        .description("Mei, your streak and today's three. Tick them on the wide one.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct GojWidgetBundle: WidgetBundle {
    init() { Look.registerFonts() }
    var body: some Widget {
        GojWidget()
        FocusLiveActivity()
    }
}
