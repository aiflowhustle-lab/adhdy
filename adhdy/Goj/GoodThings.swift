import SwiftUI

/// One good thing a day (owner, 2026-12-18, after Finch's About page; our own take: one line,
/// no journal, no list of questions). Home asks for it in a quiet row once the day's first three
/// are ticked, or from 6 pm after any tick. Mei listens, keeps it, and the lines collect below as
/// handwritten notes. Me opens the same screen any time. Nothing is scored and nothing is owed:
/// a day without one is never mentioned.
struct GoodThingView: View {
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

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var today: GoodThing? { store.goodThingToday }
    private var asking: Bool { today == nil || editing }
    /// The ones before today, newest first.
    private var past: [GoodThing] { store.goodThings.filter { !Calendar.current.isDateInToday($0.date) }.reversed() }

    var body: some View {
        ZStack {
            Theme.bluePage
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    topRow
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
                    card
                        .padding(.top, 16)
                    if !past.isEmpty { history.padding(.top, 26) }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear {
            #if DEBUG
            // `-debug.goodText "The sun came out"`: the line already written, no keyboard (for pictures).
            if let given = UserDefaults.standard.string(forKey: "debug.goodText") { text = given; return }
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
    private var mei: some View {
        let eyes: GojHomeRig.Eyes = happy ? .happy : (typing ? .down : .open)
        return ZStack {
            GojHomeRig(eyes: eyes, act: act, wear: store.worn.map(\.layer), happy: happy, autoBlink: !typing && !happy)
                .frame(width: Phone.small ? 130 : 160, height: Phone.small ? 138 : 170)
                .compositingGroup()
            RisingHearts(trigger: hearts)
                .offset(y: -40)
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
        guard !trimmed.isEmpty else { return }
        store.keepGoodThing(trimmed)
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
