import SwiftUI
import WidgetKit
import CoreText

// The Home Screen widget: Goj, the streak and today's three habits. It only shows; tapping it opens
// the app. The app writes `GojWidgetSnapshot` into the shared app group (adhdy/Goj/WidgetBridge.swift).

/// A copy of the app's struct: keep the two the same.
struct GojWidgetSnapshot: Codable, Equatable {
    struct Item: Codable, Equatable {
        var title: String
        var done: Bool
    }
    var day: Date
    var batch: [Item]
    var fresh: [String]
    var doneToday: Int
    var streak: Int
    var worn: [String]

    static let group = "group.com.adhdy.app"
    static let key = "goj.widget.v1"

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
        s.batch = fresh.map { Item(title: $0, done: false) }
        s.doneToday = 0
        if away > 1 { s.streak = 0 }      // not sure any more: say nothing rather than something wrong
        return s
    }

    static let sample = GojWidgetSnapshot(day: Date(), batch: [
        Item(title: "Drink water", done: true), Item(title: "Make the bed", done: false),
        Item(title: "Stretch for 1 minute", done: false),
    ], fresh: [], doneToday: 1, streak: 3, worn: [])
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
        // At midnight the ticks clear, without the app being opened.
        if let midnight = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)) {
            entries.append(GojEntry(date: midnight, snap: saved?.rolled(to: midnight)))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Look

private enum Look {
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

/// Goj as on Home, in what he has on; proud once the three are done.
private struct WidgetGoj: View {
    var snap: GojWidgetSnapshot?

    private var allDone: Bool { snap.map { !$0.batch.isEmpty && $0.batch.allSatisfy(\.done) } ?? false }

    var body: some View {
        ZStack {
            if let snap, snap.worn.contains("WearRug") { Image("WearRug").resizable().scaledToFit() }
            Image(allDone ? "GojHomeProud" : "GojHomeIdle").resizable().scaledToFit()
            if let snap {
                ForEach(snap.worn.filter { $0 != "WearRug" }, id: \.self) { layer in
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
        Text(streak > 0 ? "\(streak) day streak" : "Goj")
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
            Text(snap == nil ? "Hi." : done > 0 ? "\(done) done" : "One thing.")
                .font(Look.font(size))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(snap == nil ? "Open Goj." : done > 0 ? "today" : "No rush.")
                .font(Look.font(12, "Bold"))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

private struct SmallView: View {
    var snap: GojWidgetSnapshot?
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            WidgetGoj(snap: snap)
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

private struct MediumView: View {
    var snap: GojWidgetSnapshot?
    var body: some View {
        HStack(spacing: 12) {
            // The rows say what is done, so this side is only Goj under his streak.
            VStack(alignment: .leading, spacing: 0) {
                StreakLine(streak: snap?.streak ?? 0)
                Spacer(minLength: 0)
                WidgetGoj(snap: snap)
                    .frame(width: 100, height: 106)
                    .offset(y: 12)
            }
            .frame(width: 104, alignment: .leading)

            VStack(alignment: .leading, spacing: 7) {
                if let snap, !snap.batch.isEmpty {
                    ForEach(Array(snap.batch.prefix(3).enumerated()), id: \.offset) { _, item in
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
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(item.done ? "\(item.title), done" : item.title)
                    }
                } else {
                    Text("Open Goj and pick one tiny habit.")
                        .font(Look.font(14, "ExtraBold"))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct GojWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: GojEntry

    var body: some View {
        Group {
            if family == .systemMedium { MediumView(snap: entry.snap) } else { SmallView(snap: entry.snap) }
        }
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
        .configurationDisplayName("Goj")
        .description("Goj, your streak and today's three.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct GojWidgetBundle: WidgetBundle {
    init() { Look.registerFonts() }
    var body: some Widget { GojWidget() }
}
