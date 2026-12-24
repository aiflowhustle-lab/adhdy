import SwiftUI

/// One good thing a day (owner, 2026-12-18, after Finch's About page; our own take: one line,
/// no journal, no list of questions). Home asks for it in a quiet row once the day's first three
/// are ticked, or from 6 pm after any tick. Mei listens, keeps it, and the lines collect below as
/// handwritten notes. Me opens the same screen any time. Nothing is scored and nothing is owed:
/// a day without one is never mentioned.
///
/// Keeping the day's first one plays the garden (`GoodThingGarden.swift`): its flower and up to three
/// from before then stay beside Mei. With Reduce Motion or VoiceOver, and after "Change", it is kept
/// calmly as before.
struct GoodThingView: View {
    /// Test animations: nothing is saved.
    var demo = false

    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var text = ""
    @State private var editing = false
    @State private var hearts = 0
    @State private var happy = false
    @State private var act: GojHomeRig.Act = .stand
    @State private var line = ""
    @FocusState private var typing: Bool

    // The garden.
    @State private var run: Run?
    @State private var shown = Shown()
    @State private var pieces = Pieces()
    @State private var demoToday: GoodThing?

    /// One playing of the garden.
    private struct Run {
        let id = UUID(), show: GardenShow, clock = GardenClock()
        var skipAt: Double?, early = false
        var time: Double { clock.time }
    }
    /// What of the screen itself can be seen while the garden plays.
    private struct Shown {
        var top = true, mei = true, pill = true, card = true, list = true
        var grown = true, first = true
        static let none = Shown(top: false, mei: false, pill: false, card: false, list: false, grown: false, first: false)
    }
    /// Where the screen's pieces are, on the whole screen.
    private struct Pieces { var page = CGRect.zero, content = CGRect.zero, mei = CGRect.zero, card = CGRect.zero, field = CGRect.zero, button = CGRect.zero }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var today: GoodThing? { demo ? demoToday : store.goodThingToday }
    private var asking: Bool { today == nil || editing }
    /// The ones before today, newest first.
    private var past: [GoodThing] { store.goodThings.filter { !Calendar.current.isDateInToday($0.date) }.reversed() }

    var body: some View {
        ZStack {
            Theme.bluePage
                .readFrame { pieces.page = $0 }
                .ignoresSafeArea()
            if let run { garden(run, front: false) }
            ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 0) {
                    topRow
                        .id("top")
                        .opacity(shown.top ? 1 : 0)
                        .offset(y: shown.top ? 0 : -9)
                    mei
                        .padding(.top, 4)
                    Text(line.isEmpty ? (asking ? "Big or tiny. A warm drink counts." : "I'm keeping this one safe.") : line)
                        .font(Theme.font(16, .bold))
                        .multilineTextAlignment(.center)
                        .onPill()
                        .id(line)
                        .transition(.opacity)
                        .padding(.top, 2)
                        .padding(.horizontal, 24)
                        .opacity(shown.pill ? 1 : 0)
                        .scaleEffect(shown.pill ? 1 : 0.93)
                    card
                        .readFrame { pieces.card = $0 }
                        .opacity(shown.card ? 1 : 0)
                        .offset(y: shown.card ? 0 : 60)
                        .padding(.top, 16)
                    if !past.isEmpty {
                        history
                            .opacity(shown.list ? 1 : 0)
                            .offset(y: shown.list ? 0 : 90)
                            .padding(.top, 26)
                    }
                }
                .readFrame { pieces.content = $0 }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
            .allowsHitTesting(run == nil)
            .accessibilityHidden(run != nil)
            .onChange(of: run?.id) { _, id in if id != nil { scroller.scrollTo("top", anchor: .top) } }
            }
            if let run { garden(run, front: true) }
        }
        .background { if today == nil { GardenWarmUp() } }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear {
            #if DEBUG
            if FilmCue.name == "good" { film() }
            // `-debug.goodText "The sun came out"`: the line already written, no keyboard (for pictures).
            if let given = UserDefaults.standard.string(forKey: "debug.goodText") { text = given; typing = UserDefaults.standard.bool(forKey: "debug.goodKeys"); return }
            #endif
            if today == nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { typing = true }
            }
        }
    }

    // MARK: Pieces

    private var topRow: some View {
        HStack {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.pill))
            }
            .accessibilityLabel("Close")
            Spacer()
            Text("Good things")
                .font(Theme.font(22, .black))
                .foregroundStyle(Theme.onBlue)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.top, 8)
    }

    /// Mei looks at what you type, then is glad when it is kept.
    private var meiHeight: Double { Phone.small ? 138 : 170 }
    private var mei: some View {
        let eyes: GojHomeRig.Eyes = happy ? .happy : (typing ? .down : .open)
        return ZStack {
            GojHomeRig(eyes: eyes, act: act, wear: store.worn.map(\.layer), happy: happy, autoBlink: !typing && !happy)
                .frame(width: Phone.small ? 130 : 160, height: Phone.small ? 138 : 170)
                .compositingGroup()
            RisingHearts(trigger: hearts)
                .offset(y: -40)
        }
        .readFrame { pieces.mei = $0 }
        .opacity(shown.mei ? 1 : 0)
        .background {
            if !asking, let today {
                KeptFlowers(text: today.text, before: past.count, size: meiHeight / 170, grown: shown.grown, first: shown.first)
                    .offset(y: meiHeight / 2 - 8.8 * meiHeight / 170)       // from Mei's feet
                    .transition(.opacity)
            }
        }
        .frame(height: Phone.small ? 140 : 172)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            if asking {
                Text("One good thing today?")
                    .font(Theme.font(22, .black))
                    .foregroundStyle(Theme.ink)
                TextField("The sun came out...", text: $text, axis: .vertical)
                    .font(Theme.hand(28))
                    .foregroundStyle(Theme.inkSlate)
                    .lineLimit(1...3)
                    .focused($typing)
                    .submitLabel(.done)
                    .onChange(of: text) { _, new in
                        if new.contains("\n") { text = new.replacingOccurrences(of: "\n", with: ""); keep() }
                        if text.count > GoodThing.maxLength { text = String(text.prefix(GoodThing.maxLength)) }
                    }
                    .readFrame { pieces.field = $0 }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.periWash))
                Button(action: keep) {
                    Text("Keep it")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(Capsule().fill(trimmed.isEmpty ? Color(hex: 0xC9D3FB) : Theme.action))
                }
                .buttonStyle(PressScale())
                .disabled(trimmed.isEmpty)
                .readFrame { pieces.button = $0 }
            } else if let today {
                HStack(alignment: .firstTextBaseline) {
                    Text("Today")
                        .font(Theme.font(13, .heavy))
                        .foregroundStyle(Theme.muted)
                        .textCase(.uppercase)
                    Spacer()
                    Button {
                        Haptics.tap()
                        text = today.text
                        line = ""
                        withAnimation(.easeInOut(duration: 0.2)) { editing = true; happy = false }
                        typing = true
                    } label: {
                        Text("Change")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(Theme.action)
                            .frame(minHeight: 44)
                    }
                }
                // The space at the end: Caveat's last letter leans out of its box and was cut off.
                Text(today.text + "\u{00A0}")
                    .font(Theme.hand(30))
                    .foregroundStyle(Theme.inkSlate)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white))
        .transition(.opacity)
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Before")
                .font(Theme.font(20, .heavy))
                .foregroundStyle(Theme.onBlue)
                .padding(.leading, 4)
            ForEach(past.prefix(60)) { thing in
                VStack(alignment: .leading, spacing: 2) {
                    Text(thing.text + "\u{00A0}")
                        .font(Theme.hand(25))
                        .foregroundStyle(Theme.inkSlate)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(Self.day(thing.date))
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white.opacity(0.94)))
                .accessibilityElement(children: .combine)
            }
        }
    }

    static func day(_ date: Date) -> String {
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEEMMMd")
        return f.string(from: date)
    }

    // MARK: Keeping it

    private func keep() {
        guard !trimmed.isEmpty, run == nil else { return }
        if today == nil, !reduceMotion, !UIAccessibility.isVoiceOverRunning, plant() { return }
        save()
        typing = false
        Haptics.typeTick()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            editing = false
            happy = true
            line = ["Thank you for telling me.", "That's a good one.", "I'm keeping this one safe."][store.goodThings.count % 3]
        }
        guard !reduceMotion else { return }
        hearts += 1
        act = .cheer(0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { Haptics.purr() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { act = .stand }
    }

    private func save() {
        if demo { demoToday = GoodThing(text: trimmed, date: Date()) } else { store.keepGoodThing(trimmed) }
    }

    // MARK: The garden

    /// Starts it with the card exactly where it is on the screen. False when this phone can't draw it.
    private func plant() -> Bool {
        guard pieces.card.width > 0, pieces.page.width > 0 else { return false }
        let page = pieces.page, stage = GardenStage(page.size)
        func on(_ r: CGRect) -> CGRect { stage.rect(r.offsetBy(dx: -page.minX, dy: -page.minY)) }
        var start = GardenStart()
        start.zoom = stage.scale
        start.card = on(pieces.card)
        start.field = on(pieces.field.insetBy(dx: -14, dy: -10))
        start.button = on(pieces.button)
        start.question = stage.point(CGPoint(x: pieces.card.minX + 20 - page.minX, y: pieces.card.minY + 20 - page.minY))
        let size = UIFontMetrics(forTextStyle: .title2).scaledValue(for: 28) / stage.scale, words = on(pieces.field)
        start.onCard = FlowerWords.card(trimmed, size: size, left: words.minX - start.card.midX, top: words.minY - start.card.midY, width: words.width)
        // Mei's feet on the finished screen, which opens at its top (the keyboard may have moved it now).
        let top = pieces.mei.minY - pieces.content.minY + Phone.top, drawn = min(pieces.mei.height / 540, (Phone.small ? 130.0 : 160) / 510)
        start.meiEnd = stage.point(CGPoint(x: pieces.mei.midX - 255 * drawn + 209 * drawn - page.minX,
                                           y: top + pieces.mei.height / 2 - 270 * drawn + 512 * drawn - page.minY))
        start.meiEndSize = drawn / stage.scale
        start.seen = stage.rect(CGRect(origin: .zero, size: page.size))
        guard let show = GardenShow(text: trimmed, old: past.map(\.text), start: start, wear: store.worn.clothes) else { return false }

        Haptics.prepareType()
        let next = Run(show: show)
        save()
        typing = false
        editing = false; happy = false; act = .stand
        line = "Big or tiny. A warm drink counts."       // it fades with the words it had
        shown.card = false; shown.list = false; shown.grown = false; shown.first = false
        run = next
        withAnimation(.easeInOut(duration: 0.3).delay(0.05)) { shown.top = false; shown.mei = false; shown.pill = false }
        for t in GardenShow.firstBeats { at(t) { Haptics.typeTick() } }
        at(1) { line = "" }
        at(GardenShow.ask) { if run?.early == true { bloom() } }
        return true
    }

    /// Runs something that many seconds after "Keep it", unless the garden is over by then.
    private func at(_ t: Double, _ work: @escaping () -> Void) {
        run?.clock.at(t, work)
    }

    /// The first tap helps the flower open (one that comes too early waits for its moment); a later one
    /// goes straight to the finished screen.
    private func tapped() {
        guard let run, run.skipAt == nil else { return }
        let t = run.time
        if let from = run.show.bloomAt { if t - from > 0.8, t - from < 5.6 { skip(t) } } else if t >= GardenShow.ask { bloom() } else if t > 0.6 { self.run?.early = true }
    }

    private func bloom() {
        guard let run, run.show.bloomAt == nil else { return }
        let from = run.time
        run.show.bloomAt = from
        for t in GardenShow.bloomBeats(garden: !run.show.old.isEmpty) { at(from + t) { Haptics.typeTick() } }
        at(from + 6.00) { withAnimation(.easeOut(duration: 0.3)) { shown.top = true } }
        at(from + 6.02) { shown.grown = true; withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { shown.card = true } }
        at(from + 6.09) { withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { shown.list = true } }
        at(from + 6.15) { withAnimation(.spring(response: 0.3, dampingFraction: 0.68)) { shown.pill = true } }
        // The screen's own Mei and flower are under the drawn ones, in the same place.
        at(from + 6.40) { shown.mei = true; shown.first = true }
        at(from + GardenShow.length + 0.02) { self.run = nil }
    }

    private func skip(_ t: Double) {
        run?.skipAt = t
        run?.clock.clear()
        Haptics.typeTick()
        shown.grown = true
        withAnimation(.easeInOut(duration: 0.3)) {
            shown.top = true; shown.mei = true; shown.pill = true; shown.card = true; shown.list = true; shown.first = true
        }
        let id = run?.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { if run?.id == id { run = nil } }
    }

    private func garden(_ run: Run, front: Bool) -> some View {
        TimelineView(Beat(fps: 60)) { beat in
            let t = run.clock.time(at: beat.date), gone = run.skipAt.map { QE.inOutCubic(QE.seg(t, $0, $0 + 0.3)) } ?? 0
            Canvas { g, size in
                let stage = GardenStage(size)
                let art = GardenArt(show: run.show, t: t, sharp: UIScreen.main.scale * stage.scale, leaving: gone)
                if front { art.front(GardenArt.stage(g, size)) } else { art.back(GardenArt.stage(g, size)) }
            }
            .scaleEffect(front ? 1 - 0.03 * gone : 1)
            .onChange(of: beat.date) { if front { run.clock.ring() } }
        }
        .contentShape(Rectangle())
        .ignoresSafeArea()
        .allowsHitTesting(front)
        .onTapGesture(perform: tapped)
        .accessibilityHidden(true)
    }

    #if DEBUG
    /// `-debug.play good`: the first cue keeps the line, the next ones are taps.
    private func film() {
        FilmCue.wait { if run == nil { keep() } else { tapped() } }
    }
    #endif
}

/// Home's quiet row that asks for today's good thing (under "Add a goal").
struct GoodThingRow: View {
    var action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(Color(hex: 0xFF6FA5))
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("One good thing today?")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                    Text("Tell \(MeiName.shown). One line is enough.")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periInset))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPress(animate: !reduceMotion))
        .accessibilityLabel("One good thing today? Tell \(MeiName.shown)")
    }
}
