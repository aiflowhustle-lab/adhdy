import SwiftUI

/// Home's week strip (owner's design, WeekStrip/Mockups, 2026-12-08): the 5 days before today, today
/// and tomorrow. Each day is a tile with its date and Goj's head: blue and pleased when at least one
/// habit was ticked, lighter blue with a white ring for today, see-through and sad for a missed day,
/// see-through and calm for tomorrow. Tapping a day does nothing for now.
struct WeekStrip: View {
    @EnvironmentObject private var store: HabitStore

    enum State { case done, today, missed, future }

    private var days: [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (-5...1).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
    }

    private func state(of day: Date) -> State {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return .today }
        if day > Date() { return .future }
        return store.wins(on: day) > 0 ? .done : .missed
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.self) { day in
                DayColumn(day: day, state: state(of: day))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 6)
        .frame(height: 104)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white.opacity(0.18))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
        )
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

private struct DayColumn: View {
    let day: Date
    let state: WeekStrip.State

    private static let weekday: DateFormatter = {
        let f = DateFormatter(); f.setLocalizedDateFormatFromTemplate("EEE"); return f
    }()
    private static let fullWeekday: DateFormatter = {
        let f = DateFormatter(); f.setLocalizedDateFormatFromTemplate("EEEE"); return f
    }()

    private var date: Int { Calendar.current.component(.day, from: day) }
    private var faded: Bool { state == .missed || state == .future }

    var body: some View {
        VStack(spacing: 4) {
            Text(Self.weekday.string(from: day))
                .font(Theme.font(10.5, .bold, scales: false))
                .foregroundStyle(.white.opacity(state == .today ? 1 : 0.8))
            tile
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var tile: some View {
        ZStack(alignment: .top) {
            fill
            Image(head)
                .resizable().gojCoat()
                .scaledToFit()
                .frame(width: 50)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .offset(y: 3)
            Text("\(date)")
                .font(Theme.font(15, .heavy, scales: false))
                .foregroundStyle(.white.opacity(faded ? 0.8 : 1))
                .padding(.top, 3)
            if state == .done {
                Sparkle()
                    .fill(.white)
                    .frame(width: 9, height: 9)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 5)
                    .padding(.top, 7)
            }
        }
        .frame(width: 42, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            if state == .today {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(.white, lineWidth: 2.5)
            }
        }
        .shadow(color: state == .today ? Theme.periShadow : .clear, radius: 8, x: 0, y: 4)
    }

    @ViewBuilder
    private var fill: some View {
        switch state {
        case .done:
            LinearGradient(colors: [Color(hex: 0x5C74F2), Color(hex: 0x4357E0)], startPoint: .top, endPoint: .bottom)
        case .today:
            LinearGradient(colors: [Color(hex: 0x86A6FF), Color(hex: 0x6A86F7)], startPoint: .top, endPoint: .bottom)
        case .missed, .future:
            Color.white.opacity(0.22)
        }
    }

    private var head: String {
        switch state {
        case .done, .today: return "GojDayPleased"
        case .missed: return "GojDayMissed"
        case .future: return "GojDayFuture"
        }
    }

    private var label: String {
        let name = "\(Self.fullWeekday.string(from: day)) \(date)"
        switch state {
        case .today: return "Today, \(name)"
        case .done: return "\(name), done"
        case .missed: return "\(name), missed"
        case .future: return "\(name), coming up"
        }
    }
}
