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

/// The gift's own screen: Mei hops in with a shaking box, one tap opens it. Vibration only.
struct PlusTasteView: View {
    /// Called when the box is opened; gives the days and returns when they end.
    var open: () -> Date
    var toCloset: () -> Void
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var meiIn = false
    @State private var textIn = false
    @State private var buttonIn = false
    @State private var end: Date?
    @State private var chips = 0
    @State private var burst = false
    @State private var confetti = 0

    private var opened: Bool { end != nil }
    private let inside: [(icon: String, name: String)] = [
        ("icon-strawberrybonnet", "Extra outfits"), ("glossy-star", "Twice the stars"), ("icon-checklist", "No goal limit"),
    ]

    var body: some View {
        GeometryReader { geo in
            let k = Phone.small ? 0.74 : min(1, max(0.74, geo.size.height / 740))
            ZStack {
                momentBackground
                VStack(spacing: 0) {
                    Spacer(minLength: 4)
                    mei(k)
                    words
                    if opened {
                        chipRow
                            .padding(.top, 18)
                            .padding(.horizontal, 22)
                    }
                    Spacer(minLength: 10)
                    VStack(spacing: 2) {
                        MomentButton(title: opened ? "Pick an outfit" : "Open") {
                            if opened { Haptics.tap(); toCloset() } else { unwrap() }
                        }
                        Button { Haptics.tap(); done() } label: {
                            Text("Later")
                                .font(Theme.font(16, .heavy, scales: false))
                                .foregroundStyle(.white)
                                .frame(minWidth: 88, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .padding(.top, -18)
                        .opacity(opened ? 1 : 0)
                        .disabled(!opened)
                        .accessibilityHidden(!opened)
                    }
                    .opacity(buttonIn ? 1 : 0)
                    .allowsHitTesting(buttonIn)
                }
                ConfettiBurst(trigger: confetti)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear(perform: arrive)
    }

    private func mei(_ k: CGFloat) -> some View {
        Button(action: unwrap) {
            GojRig(pose: .gift(opened: opened), delay: 0.2)
                .frame(height: 270 * k * (opened ? 1 : 1.12))
        }
        .buttonStyle(QuietPress())
        .allowsHitTesting(!opened)
        .offset(y: meiIn ? 0 : 420)
        .opacity(meiIn ? 1 : 0)
        .background { ZStack { MomentRays(); BurstRing(fired: burst) }.opacity(meiIn ? 1 : 0) }
        .overlay { MomentSparkles().opacity(opened ? 1 : 0) }
        .accessibilityLabel(opened ? "\(MeiName.shown) with the open gift" : "Open the gift")
    }

    private var words: some View {
        VStack(spacing: 6) {
            Text(opened ? "\(PlusTaste.days) days of Mei Plus" : "I have a gift for you")
                .font(Theme.font(32, .black))
                .minimumScaleFactor(0.8)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Text(end.map { "Yours until \(PlusTaste.lastDay($0)) night, then it ends by itself.\nNothing to pay or cancel." }
                 ?? "A little thank you for being here.")
                .font(Theme.font(17, .heavy))
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .id(opened)
        .transition(.opacity)
        .foregroundStyle(.white)
        .padding(.top, 14)
        .padding(.horizontal, 24)
        .opacity(textIn ? 1 : 0)
        .offset(y: textIn ? 0 : 14)
    }

    private var chipRow: some View {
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
                .scaleEffect(chips > i ? 1 : 0.3)
                .offset(y: chips > i ? 0 : -70)
                .opacity(chips > i ? 1 : 0)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func arrive() {
        #if DEBUG
        if FilmCue.name == "taste" { FilmCue.wait { if opened { toCloset() } else { unwrap() } } }
        #endif
        guard !reduceMotion else { meiIn = true; textIn = true; buttonIn = true; return }
        later(0.25) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.58)) { meiIn = true }
            Haptics.tap()
        }
        later(0.6) { withAnimation(.easeOut(duration: 0.35)) { textIn = true } }
        later(0.95) { withAnimation(.easeOut(duration: 0.3)) { buttonIn = true } }
    }

    private func unwrap() {
        guard !opened else { return }
        let until = open()
        Haptics.success()
        confetti += 1
        burst = true
        withAnimation(.easeOut(duration: 0.15)) { buttonIn = false }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { end = until }
        for i in inside.indices {
            later(0.4 + (reduceMotion ? 0.1 : 0.26) * Double(i)) {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.62)) { chips = i + 1 }
                Haptics.slice()
            }
        }
        later(1.4) { withAnimation(.easeOut(duration: 0.3)) { buttonIn = true } }
    }

    private func later(_ s: Double, _ run: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: run)
    }
}
