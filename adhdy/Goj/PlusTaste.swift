import SwiftUI

/// Mei's gift (owner: "yes", 2026-12-22): from the third day, once ever, two whole days of Mei Plus. No
/// card, no App Store, nothing to cancel: it ends by itself, and what Mei wears then stays on. Only
/// while Mei Plus is on sale; the days start when the box is opened, so nobody loses them.
enum PlusTaste {
    static let endKey = "goj.plus.tasteEnd"
    static let days = 2

    static var end: Date? {
        let t = UserDefaults.standard.double(forKey: endKey)
        return t > 0 ? Date(timeIntervalSinceReferenceDate: t) : nil
    }

    /// The rest of today, then two whole days.
    static func end(from now: Date, calendar cal: Calendar = .current) -> Date {
        cal.date(byAdding: .day, value: days + 1, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(Double(days) * 86_400)
    }

    /// `ticked`: something was ticked at least once, so the gift goes to someone who uses the app.
    static func isDue(start: Date, ticked: Bool, selling: Bool, active: Bool, end: Date?, hardDay: Bool,
                      now: Date = Date(), calendar cal: Calendar = .current) -> Bool {
        guard selling, !active, end == nil, ticked, !hardDay else { return false }
        return (cal.dateComponents([.day], from: cal.startOfDay(for: start), to: cal.startOfDay(for: now)).day ?? 0) >= 2
    }

    @MainActor static func isDue(store: HabitStore) -> Bool {
        let plus = MeiPlus.shared
        return isDue(start: store.startDate, ticked: !store.completions.isEmpty, selling: plus.onSale, active: plus.active,
                     end: end, hardDay: PlusOffer.isHardDay(store))
    }

    /// The day after it ended, Home has a quiet "Keep Plus?" and then never again.
    static func isJustOver(end: Date?, active: Bool, now: Date = Date()) -> Bool {
        guard let end, !active else { return false }
        return now >= end && now < end.addingTimeInterval(86_400)
    }

    /// "Thursday": the last day it works.
    static func lastDay(_ end: Date) -> String { end.addingTimeInterval(-60).formatted(.dateTime.weekday(.wide)) }
}

/// The gift's own screen.
struct PlusTasteView: View {
    /// Called when the box is opened; gives the days and returns when they end.
    var open: () -> Date
    var toCloset: () -> Void
    var done: () -> Void
    @State private var end: Date?

    private let inside: [(icon: String, name: String)] = [
        ("icon-strawberrybonnet", "Extra outfits"), ("glossy-star", "Twice the stars"), ("icon-checklist", "No goal limit"),
    ]

    var body: some View {
        GiftMomentView(line: "A little thank you for being here.", openTitle: "\(PlusTaste.days) days of Mei Plus",
                       openLine: end.map { "Yours until \(PlusTaste.lastDay($0)) night, then it ends by itself.\nNothing to pay or cancel." } ?? "",
                       button: "Pick an outfit", count: inside.count, cue: "taste",
                       open: { end = open() }, go: toCloset, later: done) { out in
            HStack(spacing: 10) {
                ForEach(inside.indices, id: \.self) { i in
                    VStack(spacing: 5) {
                        Image(inside[i].icon).resizable().scaledToFit().frame(width: 42, height: 42)
                        Text(inside[i].name)
                            .font(Theme.font(14, .heavy, scales: false))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                            .lineLimit(2, reservesSpace: true)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
                    .leavesBox(out > i)
                }
            }
            .padding(.horizontal, 22)
            .accessibilityElement(children: .combine)
        }
    }
}
