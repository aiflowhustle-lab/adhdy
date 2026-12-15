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
        case .goodPeople: return "Time with people"
        case .gotMoving: return "Moved my body"
        case .gotItDone: return "Got something done"
        case .sleptBadly: return "Slept badly"
        case .tooMuch: return "Too much to do"
        case .tooLoud: return "Too noisy"
        case .noFood: return "Forgot to eat"
        case .hardTalk: return "A hard conversation"
        case .noIdea: return "Not sure"
        }
    }

    /// Mei's answer. Short and kind, never advice about health.
    var line: String {
        switch self {
        case .sleptWell: return "Nice. Sleep helps a lot."
        case .goodNews: return "That's great. Happy for you!"
        case .goodPeople: return "Nice. Good company helps."
        case .gotMoving: return "Great. Moving helps."
        case .gotItDone: return "Well done!"
        case .sleptBadly: return "Then let's keep today simple."
        case .tooMuch: return "Pick just one. The rest can wait."
        case .tooLoud: return "Noise is tiring. Take a quiet minute."
        case .noFood: return "Eat something first. Then we start."
        case .hardTalk: return "That's hard. Take your time."
        case .noIdea: return "That's fine too."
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
        case .sparky: return "Yay! Happy to hear that."
        case .okay: return "Okay is good enough."
        case .scattered: return "It happens. One thing at a time."
        case .foggy: return "Then take it easy today."
        }
    }
}

/// "How do you feel today?": four faces, Mei copies the one you pick, then (both optional) what's
/// behind it and one small thing that fits. The pick is saved at once, so closing right after it is fine.
struct MoodCheckInView: View {
    /// Leaves for another tab (the next habit on Home, the Quests).
    var go: (AppTab) -> Void = { _ in }

    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mood: Mood?
    @State private var why: MoodWhy?
    @State private var line = Self.hint
    @State private var hop = false
    @State private var picked = false           // saved; while a finger slides across the faces only `mood` changes
    @State private var rowWidth: CGFloat = 0
    @State private var sliding: Bool?           // nil = no drag yet, false = it went up or down (the page scrolls)
    @State private var petted = false
    @State private var hearts = 0
    @State private var beckon: Mood?            // the face hopping to say "tap me"
    @State private var look: GojHomeRig.Eyes = .open
    private static let hint = "Tap a face, or slide across them."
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
                        Text("How do you feel today?")
                            .font(Theme.font(28, .black))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        mei.padding(.top, picked ? 10 : 50)
                        faces.padding(.top, 20)
                        if picked, let mood {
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
            picked = true
            why = store.whyToday
            line = why?.line ?? today.line
        }
        .task { await beckonFaces() }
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
            if picked {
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
            ZStack {
                // The mood's colour glows behind Mei and changes as you slide.
                Circle()
                    .fill(RadialGradient(colors: [(mood?.color ?? .white).opacity(mood == nil ? 0.22 : 0.85), (mood?.color ?? .white).opacity(0)],
                                         center: .center, startRadius: 10, endRadius: picked ? 130 : 190))
                    .frame(width: picked ? 260 : 380, height: picked ? 260 : 380)
                    .frame(width: 10, height: 10)
                GojDressed(wearing: store.worn, act: petted ? .cheer(0) : mood?.act ?? .stand,
                           eyes: petted ? .happy : mood?.eyes ?? look, happy: petted || mood == .sparky)
                    .frame(width: picked ? 156 : 238, height: picked ? 165 : 252)
                    .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
                    .offset(y: hop ? -14 : 0)
                    .onTapGesture(perform: pet)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Pets Mei")
                RisingHearts(trigger: hearts).offset(y: -40)
            }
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
        let cell = rowWidth / CGFloat(Mood.allCases.count)
        let index = mood.flatMap { Mood.allCases.firstIndex(of: $0) }
        return HStack(alignment: .top, spacing: 0) {
            ForEach(Mood.allCases) { m in
                let on = mood == m
                Button { pick(m) } label: {
                    VStack(spacing: 8) {
                        MoodFace(mood: m, size: 66)
                            .scaleEffect(on && !reduceMotion ? 1.12 : 1, anchor: .bottom)
                            .offset(y: beckon == m ? -9 : 0)
                            .opacity(mood == nil || on ? 1 : 0.55)
                        Text(m.label)
                            .font(Theme.font(14, on ? .black : .heavy))
                            .foregroundStyle(on ? Theme.action : Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .padding(.horizontal, 2)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(m.label)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .background(alignment: .leading) {
            // One tile that slides under the faces.
            if let index {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.periWash)
                    .frame(width: cell)
                    .offset(x: cell * CGFloat(index))
                    .transition(.opacity)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { rowWidth = $0 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 10)
                .onChanged { drag in
                    if sliding == nil { sliding = abs(drag.translation.width) > abs(drag.translation.height) }
                    guard sliding == true, cell > 0 else { return }
                    let i = min(max(Int(drag.location.x / cell), 0), Mood.allCases.count - 1)
                    show(Mood.allCases[i])
                }
                .onEnded { _ in
                    if sliding == true, let mood { save(mood) }
                    sliding = nil
                }
        )
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(.white))
    }

    private func whyCard(_ mood: Mood) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text("What made you feel this way?")
                    .font(Theme.font(18, .black))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Optional")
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
            offerRow(icon: "icon-jar", title: "Write it down", note: "Put your thoughts in Mei's jar") { showJar = true }
        case .foggy:
            offerRow(icon: "icon-clock", title: "5 minutes with Mei", note: "Do one small thing together") { showSit = true }
        case .sparky:
            offerRow(icon: "tab-chores", title: "Try a quick quest", note: "Spin the wheel for a small task") { leave(.wheel) }
        case .okay:
            if let next {
                offerRow(icon: next.icon, title: next.title, note: "Next on your list") { leave(.home) }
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
        show(m)
        save(m)
    }

    /// Mei copies the face at once; a bump in the hand for every face the finger passes.
    private func show(_ m: Mood) {
        guard m != mood else { return }
        Haptics.typeTick()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.32, dampingFraction: 0.72)) {
            mood = m
            why = nil
            petted = false
            line = m.line
        }
        guard !reduceMotion else { return }
        withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { hop = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { hop = false }
        }
    }

    private func save(_ m: Mood) {
        guard m != store.moodToday else { return }
        Haptics.success()
        let earned = store.checkIn(m)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.82)) {
            picked = true
            if earned > 0 { line = "\(m.line) +\(earned) paws" }
        }
    }

    private func pet() {
        Haptics.purr()
        hearts += 1
        withAnimation(.easeInOut(duration: 0.15)) { petted = true }
        let id = hearts
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            if id == hearts { withAnimation(.easeInOut(duration: 0.2)) { petted = false } }
        }
    }

    /// Until a face is picked they hop one after another and Mei glances down at them.
    private func beckonFaces() async {
        try? await Task.sleep(for: .seconds(0.9))
        while mood == nil, !Task.isCancelled {
            look = .down
            if !reduceMotion {
                for m in Mood.allCases where mood == nil {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { beckon = m }
                    try? await Task.sleep(for: .seconds(0.17))
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { beckon = nil }
            }
            try? await Task.sleep(for: .seconds(0.7))
            look = .open
            try? await Task.sleep(for: .seconds(2.6))
        }
        beckon = nil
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
                        .accessibilityLabel("\(m.label), \(n) \(n == 1 ? "day" : "days")")
                    }
                }
            }

            if let p = store.moodPattern {
                HStack(alignment: .center, spacing: 12) {
                    MoodFace(mood: p.mood, size: 38)
                    Text("\(p.mood == .sparky ? "Great" : "Okay") days often start with \u{201C}\(p.habit)\u{201D}.")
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
        .accessibilityLabel("\(day.formatted(.dateTime.month(.wide).day())): \(mood?.label ?? (today ? "not yet" : "no check-in"))")
        if today {
            Button { Haptics.tap(); onCheckIn() } label: { face.contentShape(Rectangle()) }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens the mood check-in")
        } else {
            face
        }
    }
}
