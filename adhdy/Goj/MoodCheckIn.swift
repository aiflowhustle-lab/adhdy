import SwiftUI

// MARK: - Mood with Mei's face (owner, 2026-12-15)

/// Mei's face for a mood, in the saved coat: one circle, one head and one eye line for all four
/// (`design/mood-faces/make_mood_faces.py`). `size` is the circle; the ears stand a little above it.
struct MoodFace: View {
    var mood: Mood
    var size: CGFloat
    @AppStorage(GojCoat.key) private var coatName = GojCoat.white.rawValue     // redraws when the coat changes

    var body: some View {
        Image("MoodFace" + mood.rawValue + GojCoat.current.suffix)
            .resizable()
            .scaledToFit()
            .frame(width: size * 412 / 404)
            .accessibilityHidden(true)
    }
}

/// What may be behind a mood. Optional, one tap, never asked twice.
enum MoodWhy: String, CaseIterable, Identifiable {
    case sleptWell, goodNews, goodPeople, gotMoving, gotItDone
    case sleptBadly, tooMuch, tooLoud, noFood, hardTalk, noIdea
    var id: String { rawValue }

    var title: String {
        switch self {
        case .sleptWell: return "Slept well"
        case .goodNews: return "Good news"
        case .goodPeople: return "Good people"
        case .gotMoving: return "Moved a bit"
        case .gotItDone: return "Got something done"
        case .sleptBadly: return "Slept badly"
        case .tooMuch: return "Too much to do"
        case .tooLoud: return "Too much noise"
        case .noFood: return "Forgot to eat"
        case .hardTalk: return "A hard talk"
        case .noIdea: return "No idea"
        }
    }

    /// Mei's answer. Short and kind, never advice about health.
    var line: String {
        switch self {
        case .sleptWell: return "Good sleep. Love that for you."
        case .goodNews: return "Ooh. Keep that one close."
        case .goodPeople: return "Good people help. Noted."
        case .gotMoving: return "A little moving goes far."
        case .gotItDone: return "Look at you."
        case .sleptBadly: return "Then today gets a smaller list."
        case .tooMuch: return "We only need one of them."
        case .tooLoud: return "Loud out there. Quiet in here."
        case .noFood: return "Snack first. The rest can wait."
        case .hardTalk: return "That takes a lot. Go slow."
        case .noIdea: return "That's fine. No reason needed."
        }
    }

    static func choices(for mood: Mood) -> [MoodWhy] {
        switch mood {
        case .sparky, .okay: return [.sleptWell, .goodNews, .goodPeople, .gotMoving, .gotItDone]
        case .scattered, .foggy: return [.sleptBadly, .tooMuch, .tooLoud, .noFood, .hardTalk, .noIdea]
        }
    }
}

private extension Mood {
    var act: GojHomeRig.Act {
        switch self {
        case .sparky: return .cheer(0)
        case .okay: return .proud
        case .scattered: return .surprised
        case .foggy: return .rest
        }
    }
    var eyes: GojHomeRig.Eyes {
        switch self {
        case .sparky: return .sparkle
        case .okay: return .happy
        case .scattered: return .squint
        case .foggy: return .closed
        }
    }
    var line: String {
        switch self {
        case .sparky: return "Sparky. Let's use it."
        case .okay: return "Okay is a good place to be."
        case .scattered: return "Same. Let's put some of it down."
        case .foggy: return "Foggy days count too. Go slow."
        }
    }
}

/// "How's your brain today?": four faces, Mei copies the one you pick, then (both optional) what's
/// behind it and one small thing that fits. The pick is saved at once, so closing right after it is fine.
struct MoodCheckInView: View {
    /// Leaves for another tab (the next habit on Home, the Quests).
    var go: (AppTab) -> Void = { _ in }

    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mood: Mood?
    @State private var why: MoodWhy?
    @State private var line = "No wrong answers."
    @State private var hop = false
    @State private var showJar = false
    @State private var showSit = false

    private var next: Habit? { store.currentBatch.first { !$0.isDoneToday } }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topRow
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        Text("How's your brain today?")
                            .font(Theme.font(28, .black))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        mei.padding(.top, mood == nil ? 60 : 10)
                        faces.padding(.top, 20)
                        if let mood {
                            VStack(spacing: 14) {
                                whyCard(mood)
                                offer(mood)
                            }
                            .padding(.top, 22)
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear {
            guard mood == nil, let today = store.moodToday else { return }
            mood = today
            why = store.whyToday
            line = why?.line ?? today.line
        }
        .fullScreenCover(isPresented: $showJar) { MeiJarView().environmentObject(store) }
        .fullScreenCover(isPresented: $showSit) { SitWithMeiView(startMinutes: 5).environmentObject(store) }
    }

    private var topRow: some View {
        HStack {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.22)))
            }
            .accessibilityLabel("Close")
            Spacer()
            if mood != nil {
                Button {
                    Haptics.tap()
                    dismiss()
                } label: {
                    Text("Done")
                        .font(Theme.font(16, .black))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 22)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressScale())
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private var mei: some View {
        VStack(spacing: 10) {
            GojDressed(wearing: store.worn, act: mood?.act ?? .stand, eyes: mood?.eyes ?? .open,
                       happy: mood == .sparky)
                .frame(width: mood == nil ? 238 : 156, height: mood == nil ? 252 : 165)
                .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
                .offset(y: hop ? -12 : 0)
            Text(line)
                .font(Theme.font(17, .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 24)
                .id(line)
                .transition(.opacity)
        }
    }

    private var faces: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Mood.allCases) { m in
                let on = mood == m
                Button { pick(m) } label: {
                    VStack(spacing: 8) {
                        MoodFace(mood: m, size: 68)
                            .scaleEffect(on && !reduceMotion ? 1.06 : 1)
                            .opacity(mood == nil || on ? 1 : 0.6)
                        Text(m.rawValue)
                            .font(Theme.font(14, on ? .black : .heavy))
                            .foregroundStyle(on ? Theme.action : Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(on ? Theme.periWash : .clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("\(m.rawValue). \(m.blurb)")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(.white))
    }

    private func whyCard(_ mood: Mood) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("What's behind it?")
                    .font(Theme.font(18, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Only if you want")
                    .font(Theme.font(13, .bold))
                    .foregroundStyle(Theme.muted)
            }
            FlowLayout(spacing: 8) {
                ForEach(MoodWhy.choices(for: mood)) { w in
                    let on = why == w
                    Button {
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            why = on ? nil : w
                            line = on ? mood.line : w.line
                        }
                        store.checkIn(mood, why: why)
                    } label: {
                        Text(w.title)
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(on ? .white : Theme.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(Capsule().fill(on ? Theme.action : Theme.periWash))
                    }
                    .buttonStyle(PressScale())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white))
    }

    /// One small thing that fits the mood. Nothing when there is nothing honest to offer.
    @ViewBuilder
    private func offer(_ mood: Mood) -> some View {
        switch mood {
        case .scattered:
            offerRow(icon: "icon-jar", title: "Empty your head", note: "Drop it all in Mei's jar") { showJar = true }
        case .foggy:
            offerRow(icon: "icon-clock", title: "Sit with Mei, 5 minutes", note: "One small thing, side by side") { showSit = true }
        case .sparky:
            offerRow(icon: "tab-chores", title: "Use the spark", note: "Spin for a quick surprise") { leave(.wheel) }
        case .okay:
            if let next {
                offerRow(icon: next.icon, title: next.title, note: "Your next tiny thing") { leave(.home) }
            }
        }
    }

    private func offerRow(icon: String, title: String, note: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(icon).resizable().scaledToFit().frame(width: 34, height: 34)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Theme.periWash))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.font(17, .heavy)).foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(note).font(Theme.font(14, .bold)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Theme.muted)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white))
        }
        .buttonStyle(PressScale())
    }

    private func leave(_ tab: AppTab) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { go(tab) }
    }

    private func pick(_ m: Mood) {
        guard m != mood else { return }
        Haptics.success()
        let earned = store.checkIn(m)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.4, dampingFraction: 0.8)) {
            mood = m
            why = nil
            line = earned > 0 ? "\(m.line) +\(earned) paws." : m.line
        }
        guard !reduceMotion else { return }
        withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) { hop = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { hop = false }
        }
    }
}

// MARK: - The month on Me

/// A month of Mei's faces, with arrows back to the first month that has one. Under it how often each
/// face came, and one kind line once there is enough to say something true. An empty day is only a date.
struct MoodMonthCard: View {
    @EnvironmentObject private var store: HabitStore
    var onCheckIn: () -> Void
    @State private var back = 0            // months before this one

    private var cal: Calendar { store.weekCalendar }
    private var month: Date {
        cal.date(byAdding: .month, value: -back, to: cal.dateInterval(of: .month, for: Date())?.start ?? Date()) ?? Date()
    }
    private var monthsBack: Int {
        guard let first = store.moods.map(\.date).min(), let start = cal.dateInterval(of: .month, for: first)?.start,
              let now = cal.dateInterval(of: .month, for: Date())?.start else { return 0 }
        return max(0, cal.dateComponents([.month], from: start, to: now).month ?? 0)
    }
    /// The month's days with empty places before the 1st, Monday first.
    private var cells: [Date?] {
        let count = cal.range(of: .day, in: .month, for: month)?.count ?? 30
        let lead = (cal.component(.weekday, from: month) - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + (0..<count).map { cal.date(byAdding: .day, value: $0, to: month) }
    }

    var body: some View {
        let byDay = Dictionary(store.moods.map { (cal.startOfDay(for: $0.date), $0.mood) }, uniquingKeysWith: { _, b in b })
        let days = cells
        let shown = days.compactMap { $0.flatMap { byDay[$0] } }
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 0) {
                Text(month.formatted(.dateTime.month(.wide)))
                    .font(Theme.font(22, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if monthsBack > 0 {
                    arrow("chevron.left", "Month before", on: back < monthsBack) { back += 1 }
                    arrow("chevron.right", "Month after", on: back > 0) { back -= 1 }
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 8) {
                ForEach(0..<7, id: \.self) { i in
                    Text(cal.veryShortStandaloneWeekdaySymbols[(i + cal.firstWeekday - 1) % 7])
                        .font(Theme.font(12, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .accessibilityHidden(true)
                }
                ForEach(days.indices, id: \.self) { i in
                    if let day = days[i] { cell(day, byDay[day]) } else { Color.clear.frame(height: 38).accessibilityHidden(true) }
                }
            }

            if !shown.isEmpty {
                HStack(spacing: 0) {
                    ForEach(Mood.allCases) { m in
                        let n = shown.filter { $0 == m }.count
                        HStack(spacing: 6) {
                            MoodFace(mood: m, size: 24)
                            Text("\(n)").font(Theme.font(16, .heavy)).foregroundStyle(Theme.ink)
                        }
                        .opacity(n == 0 ? 0.45 : 1)
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(m.rawValue), \(n) \(n == 1 ? "day" : "days")")
                    }
                }
            }

            if let p = store.moodPattern {
                HStack(alignment: .center, spacing: 12) {
                    MoodFace(mood: p.mood, size: 38)
                    Text("\(p.mood.rawValue) days often start with \u{201C}\(p.habit)\u{201D}.")
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periWash))
                .accessibilityElement(children: .combine)
            }

            if store.moodToday == nil {
                Button("Check in for today", action: onCheckIn)
                    .buttonStyle(MePill())
            }
        }
        .padding(20)
        .meSoftCard(radius: 36)
    }

    private func arrow(_ symbol: String, _ label: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.2), action)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Theme.action)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!on)
        .opacity(on ? 1 : 0.25)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func cell(_ day: Date, _ mood: Mood?) -> some View {
        let today = cal.isDateInToday(day)
        let face = ZStack {
            if let mood {
                MoodFace(mood: mood, size: 36)
            } else {
                Text("\(cal.component(.day, from: day))")
                    .font(Theme.font(14, today ? .black : .bold, scales: false))
                    .foregroundStyle(today ? Theme.action : Theme.muted)
                    .frame(width: 36, height: 36)
                    .overlay { if today { Circle().strokeBorder(Theme.action, lineWidth: 2) } }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 38)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.formatted(.dateTime.month(.wide).day())): \(mood?.rawValue ?? (today ? "not yet" : "no check-in"))")
        if today {
            Button { Haptics.tap(); onCheckIn() } label: { face.contentShape(Rectangle()) }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens the mood check-in")
        } else {
            face
        }
    }
}
