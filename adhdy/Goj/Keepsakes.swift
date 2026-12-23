import SwiftUI

/// One small thing a month to keep (the owner's 12 pictures, pack 31, 2026-12-22), free for everyone:
/// Mei brings it on the tenth day with a tick in that month. The days need not be in a row, and a
/// month without one is never mentioned. Worked out from the ticks (`HabitStore.keepsakes`).
enum Keepsake {
    static let daysNeeded = 10
    /// "2027-1": the month whose keepsake was given last.
    static let shownKey = "goj.keepsake.shown"
    static let calendar = Calendar(identifier: .gregorian)

    static let names = ["Cocoa mug", "Love letter", "Little sprout", "Rain boot", "Honey jar", "Pearl shell",
                        "Big sundae", "Tiny tent", "Good books", "Happy pumpkin", "Red mushroom", "Gingerbread cat"]

    static func asset(_ month: Int) -> String { String(format: "Keepsake%02d", month) }
    static func name(_ month: Int) -> String { names[month - 1] }
    static func monthName(_ month: Int) -> String {
        var cal = calendar
        cal.locale = .current
        return cal.standaloneMonthSymbols[month - 1]
    }
    /// The shelf's order: the ones they have, newest month first, then the months still to come.
    static func order(_ kept: Set<Int>, now: Date = Date()) -> [Int] {
        let m = calendar.component(.month, from: now)
        return kept.sorted { (m - $0 + 12) % 12 < (m - $1 + 12) % 12 }
            + (1...12).filter { !kept.contains($0) }.sorted { ($0 - m + 12) % 12 < ($1 - m + 12) % 12 }
    }
    static func key(_ day: Date) -> String { "\(calendar.component(.year, from: day))-\(calendar.component(.month, from: day))" }
}

/// Mei brings the month's keepsake.
struct KeepsakeMomentView: View {
    let month: Int
    var open: () -> Void
    var toShelf: () -> Void
    var done: () -> Void

    var body: some View {
        GiftMomentView(line: "\(Keepsake.daysNeeded) good days in \(Keepsake.monthName(month)).", openTitle: Keepsake.name(month),
                       openLine: "Your keepsake from \(Keepsake.monthName(month)).", button: "Put it on the shelf", count: 1, cue: "keepsake",
                       open: open, go: toShelf, later: done) { out in
            Image(Keepsake.asset(month)).resizable().scaledToFit()
                .frame(width: Phone.small ? 104 : 132, height: Phone.small ? 104 : 132)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(.white))
                .leavesBox(out > 0)
                .accessibilityLabel(Keepsake.name(month))
        }
    }
}

/// Under the streak screen's month: that month's keepsake, on its way or theirs. A past month without
/// one shows nothing.
struct KeepsakeCard: View {
    @EnvironmentObject private var store: HabitStore
    let day: Date
    var action: () -> Void

    var body: some View {
        let month = Keepsake.calendar.component(.month, from: day), days = store.keepsakeDays(inMonthOf: day)
        let got = days >= Keepsake.daysNeeded
        if got || Keepsake.calendar.isDate(day, equalTo: Date(), toGranularity: .month) {
            Button { Haptics.tap(); action() } label: {
                HStack(spacing: 14) {
                    KeepsakePicture(month: month, got: got).frame(width: 62, height: 62)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(got ? Keepsake.name(month) : "\(Keepsake.monthName(month)) keepsake")
                            .font(Theme.font(17, .black))
                            .foregroundStyle(Theme.ink)
                        if !got {
                            GeometryReader { bar in
                                Capsule().fill(Theme.action.opacity(0.14))
                                    .overlay(alignment: .leading) {
                                        Capsule().fill(Theme.action)
                                            .frame(width: days == 0 ? 0 : max(10, bar.size.width * CGFloat(days) / CGFloat(Keepsake.daysNeeded)))
                                    }
                            }
                            .frame(height: 10)
                        }
                        Text(got ? "Your \(Keepsake.monthName(month)) keepsake" : "\(days) of \(Keepsake.daysNeeded) days")
                            .font(Theme.font(14, .bold))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                    MeArrow()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: 0xF5F7FD)))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens your keepsakes")
        }
    }
}

/// In colour once it is theirs, a pale shape before.
struct KeepsakePicture: View {
    let month: Int
    let got: Bool
    var body: some View {
        Group {
            if got {
                Image(Keepsake.asset(month)).resizable().scaledToFit()
            } else {
                Image(Keepsake.asset(month)).renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(Color(hex: 0xD6DEF8))
            }
        }
        .accessibilityHidden(true)
    }
}
