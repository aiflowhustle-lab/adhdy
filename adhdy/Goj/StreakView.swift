import SwiftUI

/// Goj's streak screen (owner, 2026-12-08): the streak as a big number with a badge, Goj's line,
/// the longest streak, the weekly rest day, and a month calendar where kept days join into pills.
/// Opens from Home's streak label and week strip.
struct StreakView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var monthOffset = 0
    @State private var popped = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                hero
                    .padding(.top, 10)
                Text(store.streak > 0 ? "One tiny thing a day keeps it going. No rush." : "Tick one tiny thing today and we start a streak.")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 32)
                    .padding(.top, 14)
                Text(store.longestStreak == 1 ? "Longest: 1 day" : "Longest: \(store.longestStreak) days")
                    .font(Theme.font(15, .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.top, 6)
                restDayCard
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                gojOnHill
                    .padding(.top, 18)
                MonthCalendar(monthOffset: $monthOffset)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                    .background(Color.white)
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .background(alignment: .top) {
                VStack(spacing: 0) {
                    LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                        .frame(height: 420)
                    Theme.peri
                }
            }
        }
        .background {
            // Only seen when the page is pulled past its ends: periwinkle above, white below.
            VStack(spacing: 0) { Theme.periLight; Color.white }
                .ignoresSafeArea()
        }
        .overlay(alignment: .top) {
            // Keeps the page from scrolling under the clock.
            Color.clear.frame(height: 0)
                .background(Theme.periLight.ignoresSafeArea(edges: .top))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .onAppear {
            guard !reduceMotion else { popped = true; return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.15)) { popped = true }
        }
    }

    // MARK: Top bar

    private var topBar: some View {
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
            ShareLink(item: store.streak == 1 ? "I'm on a 1 day streak with Mei." : "I'm on a \(store.streak) day streak with Mei.") {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 44)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.22)))
            }
            .accessibilityLabel("Share your streak")
        }
    }

    // MARK: Hero: badge and number

    private var hero: some View {
        HStack(spacing: 20) {
            StreakBadge(size: 132)
                .scaleEffect(popped ? 1 : 0.6)
                .rotationEffect(.degrees(popped ? 0 : -20))
            VStack(alignment: .leading, spacing: -16) {
                Text("\(store.streak)")
                    .font(Theme.font(84, .black, scales: false))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text("day streak!")
                    .font(Theme.font(24, .heavy, scales: false))
                    .foregroundStyle(.white)
            }
            .shadow(color: Theme.periShadow, radius: 8, y: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.streak == 1 ? "1 day streak" : "\(store.streak) day streak")
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Rest day

    private var restDayCard: some View {
        let left = store.restDaysLeftThisWeek
        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Rest day")
                    .font(Theme.font(19, .heavy))
                    .foregroundStyle(.white)
                Text("Miss one day a week and your streak stays. Mei gets it.")
                    .font(Theme.font(14, .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Rectangle()
                .fill(.white.opacity(0.35))
                .frame(width: 1.5)
                .padding(.vertical, 4)
            VStack(spacing: 8) {
                Image("glossy-moon")
                    .resizable().scaledToFit()
                    .frame(width: 44, height: 44)
                    .opacity(left > 0 ? 1 : 0.45)
                Text("\(left)/1 THIS WEEK")
                    .font(Theme.font(11, .black, scales: false))
                    .tracking(0.8)
                    .foregroundStyle(.white)
            }
            .frame(width: 96)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.white.opacity(0.18))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(.white.opacity(0.28), lineWidth: 1))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(left > 0 ? "Rest day: one left this week. Miss one day a week and your streak stays."
                                      : "Rest day used this week. Miss one day a week and your streak stays.")
    }

    // MARK: Goj peeking over the hill

    private var gojOnHill: some View {
        ZStack(alignment: .bottom) {
            PeekGoj(greeting: .cheer)
                .frame(width: 150)
                .offset(x: 18, y: 26)              // his lower half hides behind the hill
            HillShape()
                .fill(Color.white)
                .frame(height: 54)
        }
        .frame(height: 150, alignment: .bottom)
        .clipped()
    }
}

// MARK: - Badge

/// The streak badge: the streak celebration's glossy paw with a white edge and a white tick on its pad.
struct StreakBadge: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            PawEdge(width: size * 0.075)
                .shadow(color: Theme.periShadow, radius: 10, y: 6)
            GlossyPaw(deep: true)
            TickShape()
                .stroke(.white, style: StrokeStyle(lineWidth: size * 0.07, lineCap: .round, lineJoin: .round))
                .frame(width: size * 0.24, height: size * 0.17)
                .offset(y: size * 0.235)
            Sparkle().fill(.white)
                .frame(width: size * 0.15, height: size * 0.15)
                .offset(x: size * 0.52, y: -size * 0.44)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A cat paw: one big pad and four toe beans. `grow` widens every pad by that fraction of the size,
/// so a grown white paw behind a plain one makes the white edge.
struct PawShape: Shape {
    var grow: CGFloat = 0

    /// Centre x, centre y, width, height, tilt in degrees, all in a unit square.
    static let pads: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0.50, 0.68, 0.52, 0.42, 0),      // main pad
        (0.16, 0.40, 0.19, 0.24, -24),
        (0.36, 0.20, 0.20, 0.25, -8),
        (0.64, 0.20, 0.20, 0.25, 8),
        (0.84, 0.40, 0.19, 0.24, 24),
    ]

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let ox = rect.midX - side / 2, oy = rect.midY - side / 2
        var p = Path()
        for (i, pad) in Self.pads.enumerated() {
            let w = (pad.2 + grow * 2) * side, h = (pad.3 + grow * 2) * side
            let r = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
            let shape: Path = i == 0
                ? Path(roundedRect: r, cornerRadius: min(w, h) * 0.46, style: .continuous)
                : Path(ellipseIn: r)
            let t = CGAffineTransform(translationX: ox + pad.0 * side, y: oy + pad.1 * side)
                .rotated(by: pad.4 * .pi / 180)
            p.addPath(shape, transform: t)
        }
        return p
    }
}

/// A softer paw (from the streak film, 2026-12-16): a three-lobed pad and plump toes.
struct SoftPaw: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height), ox = rect.midX - s / 2, oy = rect.midY - s / 2
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
        var p = Path()
        p.move(to: q(0.50, 0.47))
        p.addCurve(to: q(0.785, 0.77), control1: q(0.655, 0.47), control2: q(0.725, 0.615))
        p.addCurve(to: q(0.635, 0.905), control1: q(0.86, 0.88), control2: q(0.75, 0.955))
        p.addCurve(to: q(0.365, 0.905), control1: q(0.55, 0.87), control2: q(0.45, 0.87))
        p.addCurve(to: q(0.215, 0.77), control1: q(0.25, 0.955), control2: q(0.14, 0.88))
        p.addCurve(to: q(0.50, 0.47), control1: q(0.275, 0.615), control2: q(0.345, 0.47))
        p.closeSubpath()
        let toes: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (0.135, 0.475, 0.20, 0.27, -24), (0.36, 0.225, 0.215, 0.30, -7),
            (0.64, 0.225, 0.215, 0.30, 7), (0.865, 0.475, 0.20, 0.27, 24)]
        for t in toes {
            let at = q(t.0, t.1)
            p.addPath(Path(ellipseIn: CGRect(x: -t.2 * s / 2, y: -t.3 * s / 2, width: t.2 * s, height: t.3 * s)),
                      transform: CGAffineTransform(translationX: at.x, y: at.y).rotated(by: t.4 * .pi / 180))
        }
        return p
    }
}

/// The white edge behind a `SoftPaw`.
struct PawEdge: View {
    var width: CGFloat

    var body: some View {
        ZStack {
            SoftPaw().stroke(.white, style: StrokeStyle(lineWidth: width * 2, lineJoin: .round))
            SoftPaw().fill(.white)
            // Closes the small gaps between the toes and the pad.
            GeometryReader { box in
                Ellipse().fill(.white)
                    .frame(width: box.size.width * 0.5, height: box.size.height * 0.24)
                    .position(x: box.size.width * 0.5, y: box.size.height * 0.45)
            }
        }
        .compositingGroup()
    }
}

/// A circle with soft round bumps around its edge.
struct Scallop: Shape {
    var bumps: Int
    var depth: CGFloat   // fraction of the radius

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        let steps = 360
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let rr = r * (1 - depth * (0.5 - 0.5 * cos(Double(bumps) * t)))
            let pt = CGPoint(x: c.x + rr * cos(t - .pi / 2), y: c.y + rr * sin(t - .pi / 2))
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }
}

private struct TickShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.55))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return p
    }
}

/// A gentle hill: white below a soft wave.
private struct HillShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + 22))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY + 14),
                   control1: CGPoint(x: rect.width * 0.35, y: rect.minY - 10),
                   control2: CGPoint(x: rect.width * 0.7, y: rect.minY + 30))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Month calendar

/// A month of days, Monday first. Kept days (ticked, or the week's rest day) next to each other in a
/// week join into one blue pill; today wears the badge.
private struct MonthCalendar: View {
    @EnvironmentObject private var store: HabitStore
    @Binding var monthOffset: Int

    private var cal: Calendar { store.weekCalendar }

    private var monthStart: Date {
        let thisMonth = cal.dateInterval(of: .month, for: Date())?.start ?? Date()
        return cal.date(byAdding: .month, value: monthOffset, to: thisMonth) ?? thisMonth
    }

    private var earliestOffset: Int {
        let first = cal.dateInterval(of: .month, for: store.startDate)?.start ?? Date()
        let now = cal.dateInterval(of: .month, for: Date())?.start ?? Date()
        return -max(0, cal.dateComponents([.month], from: first, to: now).month ?? 0)
    }

    /// Rows of 7, with nil for the blank cells before the 1st and after the last day.
    private var weeks: [[Date?]] {
        let days = cal.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        let weekday = cal.component(.weekday, from: monthStart)
        let lead = (weekday - cal.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: lead)
        for i in 0..<days { cells.append(cal.date(byAdding: .day, value: i, to: monthStart)) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    private var weekdayLetters: [String] {
        let symbols = cal.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[(cal.firstWeekday - 1 + $0) % 7] }
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                arrow("chevron.left", label: "Previous month", enabled: monthOffset > earliestOffset) { monthOffset -= 1 }
                Spacer()
                Text(monthStart.formatted(.dateTime.month(.abbreviated).year()))
                    .font(Theme.font(26, .black))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                arrow("chevron.right", label: "Next month", enabled: monthOffset < 0) { monthOffset += 1 }
            }
            .padding(.horizontal, 6)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(weekdayLetters[i])
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 8)
            .accessibilityHidden(true)
            VStack(spacing: 10) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                    WeekRow(days: week)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: monthOffset)
    }

    private func arrow(_ name: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: name)
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Theme.action)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.periWash))
                .frame(width: 44, height: 44)
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}

/// One Monday-first week of the calendar. Also used by the streak card on Me.
struct WeekRow: View {
    @EnvironmentObject private var store: HabitStore
    let days: [Date?]
    /// The Me card's version: today's paw is smaller and sits around the date, so every date
    /// stays on one line (owner, 2026-12-08). The calendar keeps the big paw with the date on its pad.
    var inLine = false
    private let rowHeight: CGFloat = 50

    private func kept(_ day: Date?) -> Bool {
        guard let day else { return false }
        switch store.status(of: day) {
        case .done, .rest: return true
        case .today(let n): return n > 0
        default: return false
        }
    }

    /// Runs of kept days in this row, as (first index, last index).
    private var runs: [(Int, Int)] {
        var out: [(Int, Int)] = []
        var start: Int?
        for i in 0...7 {
            if i < 7 && kept(days[i]) {
                if start == nil { start = i }
            } else if let s = start {
                out.append((s, i - 1)); start = nil
            }
        }
        return out
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width / 7
            ZStack(alignment: .topLeading) {
                ForEach(Array(runs.enumerated()), id: \.offset) { _, run in
                    Capsule()
                        .fill(LinearGradient(colors: [Color(hex: 0x6F8BF0), Theme.action], startPoint: .top, endPoint: .bottom))
                        .frame(width: CGFloat(run.1 - run.0 + 1) * w - 4, height: rowHeight - 4)
                        .offset(x: CGFloat(run.0) * w + 2, y: 2)
                }
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { i in
                        cell(days[i])
                            .frame(width: w, height: rowHeight)
                    }
                }
            }
        }
        .frame(height: rowHeight)
    }

    @ViewBuilder
    private func cell(_ day: Date?) -> some View {
        if let day {
            let n = Calendar.current.component(.day, from: day)
            let status = store.status(of: day)
            ZStack {
                if case .today = status {
                    // In line: the big pad (centred 18% below the paw's middle) sits on the date.
                    let paw: CGFloat = inLine ? 44 : 60
                    Group {
                        PawEdge(width: paw * 0.07)
                            .shadow(color: Theme.periShadow, radius: inLine ? 3 : 5, y: inLine ? 2 : 3)
                        SoftPaw()
                            .fill(kept(day) ? Theme.action : Theme.periWash)
                    }
                    .frame(width: paw, height: paw)
                    .offset(y: inLine ? -paw * 0.18 : 0)
                }
                Text("\(n)")
                    .font(Theme.font(status.isToday ? (inLine ? 14 : 15) : 18, .heavy, scales: false))
                    .offset(y: status.isToday && !inLine ? 10 : 0)
                    .foregroundStyle(color(for: status, kept: kept(day)))
                if status == .rest {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .offset(y: 15)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label(day, status))
        } else {
            Color.clear
        }
    }

    private func color(for status: DayStatus, kept: Bool) -> Color {
        switch status {
        case .today: return kept ? .white : Theme.action
        case .done, .rest: return .white
        case .missed: return Theme.muted
        case .future: return Theme.muted.opacity(0.5)
        }
    }

    private func label(_ day: Date, _ status: DayStatus) -> String {
        let date = day.formatted(.dateTime.weekday(.wide).month(.wide).day())
        switch status {
        case .today(let n): return "Today, \(date), \(n > 0 ? "kept" : "not yet")"
        case .done: return "\(date), kept"
        case .rest: return "\(date), rest day"
        case .missed: return "\(date), missed"
        case .future: return date
        }
    }
}

private extension DayStatus {
    var isToday: Bool { if case .today = self { return true } else { return false } }
}
