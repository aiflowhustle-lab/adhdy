import SwiftUI

/// "Your week with Goj" (2026-12-09): one calm page about a week, Monday to Sunday, with a picture to
/// share. Home shows it once, from Sunday 5 pm on, for a week that had at least one tick; Me opens
/// the week so far at any time. Every number is real saved state, and the words never count misses.
struct WeekRecap: Identifiable, Equatable {
    enum Day: Equatable { case kept, rest, open }

    var start: Date               // the Monday
    var days: [Day]
    var ticks: Int
    var favourite: String?        // the habit ticked most that week, if it still exists
    var streak: Int
    var wearing: [OutfitID]
    var goodThings = 0

    var id: Double { start.timeIntervalSinceReferenceDate }
    var keptDays: Int { days.filter { $0 == .kept }.count }

    var line: String {
        switch keptDays {
        case 7: return "Every single day. So cool."
        case 5...6: return "Most days. That's a rhythm."
        case 3...4: return "Half the week. That counts."
        case 1...2: return "You showed up. That counts."
        default: return "A quiet week. No catching up."
        }
    }

    var range: String {
        let end = Calendar.current.date(byAdding: .day, value: 6, to: start) ?? start
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMd")
        return "\(f.string(from: start)) to \(f.string(from: end))"
    }
}

extension HabitStore {
    static let recapSeenKey = "goj.recap.seen"

    func weekRecap(startingAt start: Date) -> WeekRecap {
        let cal = weekCalendar
        let end = cal.date(byAdding: .day, value: 7, to: start) ?? start
        let week = completions.filter { $0.date >= start && $0.date < end }
        let days: [WeekRecap.Day] = (0..<7).map { offset in
            guard let day = cal.date(byAdding: .day, value: offset, to: start) else { return .open }
            switch status(of: day) {
            case .done: return .kept
            case .today(let n): return n > 0 ? .kept : .open
            case .rest: return .rest
            case .missed, .future: return .open
            }
        }
        let counts = Dictionary(grouping: week, by: \.habitID).mapValues(\.count)
        let top = counts.max { $0.value < $1.value }
        let favourite = top.flatMap { best in best.value >= 2 ? habits.first { $0.id == best.key }?.title : nil }
        return WeekRecap(start: start, days: days, ticks: week.count, favourite: favourite, streak: streak, wearing: worn,
                         goodThings: goodThings(from: start, to: end).count)
    }

    /// The week so far, for Me.
    var weekSoFar: WeekRecap {
        weekRecap(startingAt: weekCalendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date())
    }

    /// The recap Home should show now, if there is one it has not shown yet: this week from Sunday
    /// 5 pm, otherwise the week before. Nothing for a week without a tick.
    var recapDue: WeekRecap? {
        let cal = weekCalendar
        guard let thisStart = cal.dateInterval(of: .weekOfYear, for: Date())?.start,
              let sundayEvening = cal.date(byAdding: .hour, value: 6 * 24 + 17, to: thisStart),
              let lastStart = cal.date(byAdding: .day, value: -7, to: thisStart) else { return nil }
        let start = Date() >= sundayEvening ? thisStart : lastStart
        guard UserDefaults.standard.double(forKey: Self.recapSeenKey) < start.timeIntervalSinceReferenceDate else { return nil }
        let recap = weekRecap(startingAt: start)
        return recap.ticks > 0 ? recap : nil
    }

    func markRecapSeen(_ recap: WeekRecap) {
        UserDefaults.standard.set(recap.start.timeIntervalSinceReferenceDate, forKey: Self.recapSeenKey)
    }
}

// MARK: - The card (also the share picture)

struct WeekRecapCard: View {
    var recap: WeekRecap

    private let letters = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(recap.ticks)")
                        .font(Theme.font(64, .black, scales: false))
                        .foregroundStyle(Theme.action)
                        .padding(.vertical, -10)        // the big digits carry a lot of line space
                    Text(recap.ticks == 1 ? "tiny thing done" : "tiny things done")
                        .font(Theme.font(17, .heavy, scales: false))
                        .foregroundStyle(Theme.ink)
                }
                Spacer(minLength: 0)
                ZStack {
                    ForEach(recap.wearing.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit() }
                    CoatImage(recap.keptDays >= 5 ? "GojHomeProud" : "GojHomeIdle").scaledToFit()
                    if recap.keptDays < 5 {       // his clothes only fit the standing pose
                        ForEach(recap.wearing.filter { $0.slot != .floor }) { Image($0.layer).resizable().scaledToFit() }
                    }
                }
                .frame(width: 112, height: 119)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(recap.ticks == 1 ? "1 tiny thing done" : "\(recap.ticks) tiny things done")

            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 6) {
                        dot(recap.days[i])
                        Text(letters[i])
                            .font(Theme.font(12, .heavy, scales: false))
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 18)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(recap.keptDays == 1 ? "You showed up on 1 day" : "You showed up on \(recap.keptDays) days")

            VStack(spacing: 0) {
                row("glossy-paw", "Days you showed up", "\(recap.keptDays)")      // never "of 7": no counting misses
                if let favourite = recap.favourite { row("glossy-heart", "Most ticked", favourite) }
                if recap.goodThings > 0 { row("glossy-note", "Good things", "\(recap.goodThings)") }
                if recap.streak > 0 { row("glossy-spark", "Streak", recap.streak == 1 ? "1 day" : "\(recap.streak) days") }
            }
            .padding(.top, 14)

            Text(recap.line)
                .font(Theme.font(15, .bold, scales: false))
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 12)
        }
        .padding(22)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(.white))
    }

    @ViewBuilder private func dot(_ day: WeekRecap.Day) -> some View {
        switch day {
        case .kept:
            Circle().fill(Theme.periSoft).frame(width: 32, height: 32)
                .overlay(Image(systemName: "checkmark").font(.system(size: 13, weight: .black)).foregroundStyle(.white))
        case .rest:
            Circle().fill(Color(hex: 0xEEF1FB)).frame(width: 32, height: 32)
                .overlay(GlossyIcon(name: "glossy-moon", size: 18))
        case .open:
            Circle().fill(Color(hex: 0xEEF1FB)).frame(width: 32, height: 32)
        }
    }

    private func row(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            GlossyIcon(name: icon, size: 26)
            Text(title)
                .font(Theme.font(16, .heavy, scales: false))
                .foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            Text(value)
                .font(Theme.font(16, .bold, scales: false))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

/// The picture that gets shared: the card on the periwinkle with a heading.
private struct WeekRecapPoster: View {
    var recap: WeekRecap
    var body: some View {
        VStack(spacing: 4) {
            Text("My week with Mei")
                .font(Theme.font(28, .black, scales: false))
                .foregroundStyle(.white)
            Text(recap.range)
                .font(Theme.font(15, .bold, scales: false))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.bottom, 14)
            WeekRecapCard(recap: recap)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 30)
        .frame(width: 390)
        .background(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom))
    }
}

// MARK: - The screen

struct WeekRecapView: View {
    let recap: WeekRecap
    var soFar = false             // opened from Me in the middle of a week
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false
    @State private var poster: URL?          // the share picture, as a file so every share target takes it

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(.white.opacity(0.22)))
                    }
                    .accessibilityLabel("Close")
                    Spacer()
                    if let poster {
                        ShareLink(item: poster, preview: SharePreview("My week with Mei", image: Image("GojHead"))) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 44)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.22)))
                        }
                        .accessibilityLabel("Share your week")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                Spacer(minLength: 12)
                Text(soFar ? "Your week so far" : "Your week with \(MeiName.shown)")
                    .font(Theme.font(32, .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(recap.range)
                    .font(Theme.font(16, .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.top, 2)
                    .padding(.bottom, 18)
                WeekRecapCard(recap: recap)
                    .padding(.horizontal, 22)
                    .scaleEffect(popped || reduceMotion ? 1 : 0.92)
                    .opacity(popped || reduceMotion ? 1 : 0)
                Spacer(minLength: 12)

                Button {
                    Haptics.tap()
                    dismiss()
                } label: {
                    Text("Nice")
                        .font(Theme.font(19, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressScale())
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7).delay(0.1)) { popped = true }
            let renderer = ImageRenderer(content: WeekRecapPoster(recap: recap))
            renderer.scale = 3
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("My week with Mei.png")
            if let data = renderer.uiImage?.pngData(), (try? data.write(to: file, options: .atomic)) != nil { poster = file }
        }
    }
}
