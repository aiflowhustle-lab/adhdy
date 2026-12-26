import SwiftUI

// MARK: - Chore chain pieces

/// One tiny thing as a card in the chain: pink, thick white border, soft white glow, a slight tilt.
/// The whole card is the button. Icon in a white circle, the name in heavy rounded text, and a
/// check circle that fills black (the check pops in). Each tap swings the card from just above it.
struct ChainCard: View {
    let habit: Habit
    let done: Bool
    let editable: Bool
    let tilt: Double
    let kick: Kick?
    var onHold: (() -> Void)? = nil
    /// The small play button on the icon, today's cards only.
    var onStart: (() -> Void)? = nil
    /// Only for a habit split into tiny steps and not done: a tap opens the card, the check ticks it all.
    var steps: Steps? = nil
    /// "1 of 3 this week", for a habit done some times a week.
    var note: String? = nil
    /// Where the check is, for the "+5" that leaves it.
    var spots: FrameBox? = nil
    let onTap: () -> Void

    private struct CheckSpot: ViewModifier {
        var id: UUID
        var spots: FrameBox?
        func body(content: Content) -> some View {
            if let spots { content.remembers("check-\(id)", in: spots) } else { content }
        }
    }

    struct Steps {
        var open: Bool
        var toggle: () -> Void
        var done: () -> Void
        var undo: () -> Void
    }

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pressed = false

    /// A tap ticks; holding half a second opens the card to edit, with a tap of vibration.
    @ViewBuilder private var pressable: some View {
        if let onHold {
            face
                .scaleEffect(!reduceMotion && pressed ? 0.95 : 1)
                .animation(pressed ? .easeOut(duration: 0.12) : .spring(response: 0.3, dampingFraction: 0.55), value: pressed)
                .contentShape(Rectangle())
                .onTapGesture(perform: steps?.toggle ?? onTap)
                .onLongPressGesture(minimumDuration: 0.45, perform: {
                    Haptics.typeTick()
                    onHold()
                }, onPressingChanged: { pressed = $0 })
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { onTap() }
                .accessibilityActions {
                    if let steps {
                        Button("Step done", action: steps.done)
                        if habit.stepsDone() > 0 { Button("Back to the step before", action: steps.undo) }
                    }
                }
        } else {
            Button(action: onTap) { face }
                .buttonStyle(CardPress(animate: !reduceMotion))
        }
    }

    var body: some View {
        pressable
            // The play button lies over the card as a button of its own: far from the tick, and VoiceOver
            // finds it by itself.
            .overlayPreferenceValue(StartSpot.self) { spot in
                if let onStart, !done, let spot {
                    GeometryReader { g in
                        let at = g[spot]
                        Button(action: onStart) { Color.clear.contentShape(Rectangle()) }
                            .buttonStyle(.plain)
                            .frame(width: 52, height: 52)
                            .position(x: at.midX + 9, y: at.midY + 2)      // over the blue mark, not the drawing
                            .accessibilityLabel("Start \(habit.title) with \(MeiName.shown)")
                    }
                }
            }
            .modifier(KickRotation(kick: kick, keys: Keyframes.swing,
                                   duration: Keyframes.swingDuration, pivotY: -24))
            .accessibilityLabel(editable ? (done ? "Mark not done: \(habit.title)" : "Mark done: \(habit.title)\(note.map { ", \($0)" } ?? "")\(stepWords)")
                                         : "\(habit.title), \(done ? "done" : "not done")")
    }

    private var stepWords: String {
        guard steps != nil, let s = habit.currentStep else { return "" }
        return ". Step \(s.index + 1) of \(habit.steps.count): \(s.text)"
    }

    private var face: some View {
        VStack(spacing: 10) {
            row
            if let steps, steps.open {
                StepBox(habit: habit, onDone: steps.done, onUndo: steps.undo)
                    // In once the card has room for it, out before the card closes: it never spills over.
                    .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.18).delay(0.14)),
                                            removal: .opacity.animation(.easeOut(duration: 0.07))))
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 14)
        .padding(.top, 10)               // about 20% lower than the first 80 pt cards (owner, 2026-12-09)
        .padding(.bottom, steps?.open == true ? 14 : 10)
        .frame(minHeight: 44)
        // The shadow comes from the white shape alone, or the icon and the tick cast grey ones on it.
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white)
            .shadow(color: Theme.periShadow, radius: 12, x: 0, y: 6))
        .rotationEffect(.degrees(tilt))
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var row: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(habit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .offset(x: onStart != nil && !done ? -2 : 0, y: onStart != nil && !done ? -2 : 0)     // clear of the play mark
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(habit.tile))
                    .opacity(done ? 0.6 : 1)
                    .overlay(alignment: .bottomTrailing) {
                        if onStart != nil {
                            playMark(20)
                                .offset(x: 4, y: 3)
                                .scaleEffect(done && !reduceMotion ? 0.4 : 1)
                                .opacity(done ? 0 : 1)
                                .animation(.easeOut(duration: 0.18), value: done)
                        }
                    }
                    .anchorPreference(key: StartSpot.self, value: .bounds) { $0 }
            } else if onStart != nil, !done {
                playMark(28)                // no icon at the largest text sizes, so the mark stands alone
                    .padding(.horizontal, -4)
                    .anchorPreference(key: StartSpot.self, value: .bounds) { $0 }
            }
            VStack(alignment: .leading, spacing: 1) {
              Text(habit.title)
                .font(Theme.font(18, .heavy))
                .foregroundStyle(done ? Theme.muted : Theme.ink)
                .multilineTextAlignment(.leading)
                .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.82)   // one line beside the "+5" when it nearly fits
                .fixedSize(horizontal: false, vertical: true)
                // The line is drawn through the words from the left, just after the tick.
                .overlay(alignment: .topLeading) {
                    Text(habit.title)
                        .font(Theme.font(18, .heavy))
                        .strikethrough(true, color: Theme.muted)
                        .foregroundStyle(.clear)
                        .multilineTextAlignment(.leading)
                        .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.82)
                        .fixedSize(horizontal: false, vertical: true)
                        .mask(alignment: .leading) { Rectangle().scaleEffect(x: done ? 1 : 0, anchor: .leading) }
                        .animation(reduceMotion ? nil : done ? .easeInOut(duration: 0.34).delay(0.16) : nil, value: done)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
              if let note {
                Text(note).font(Theme.font(13, .bold)).foregroundStyle(Theme.muted)
              }
              if let steps {
                HStack(spacing: 5) {
                    Text(habit.stepsLine).font(Theme.font(13, .bold))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .heavy))
                        .rotationEffect(.degrees(steps.open ? 180 : 0))
                }
                .foregroundStyle(Theme.action)
              }
            }
            if editable, !typeSize.isAccessibilitySize {
                // What this tick earns, in the paws' gold. Its room stays once ticked, or a title on two
                // lines would jump to one while the line is drawn through it.
                HStack(spacing: 3) {
                    Text("+5")
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 14, height: 14)
                }
                .opacity(done ? 0 : 1)
                .accessibilityHidden(true)
            }
            // One check in every state, or ticking a split habit would swap it for another and the tick
            // could not be drawn. On a split card it has its own button: the whole habit at once.
            check
                .overlay {
                    if steps != nil {
                        Button(action: onTap) { Color.clear.contentShape(Rectangle()) }
                            .buttonStyle(.plain)
                    }
                }
        }
    }

    private func playMark(_ size: CGFloat) -> some View {
        Image(systemName: "play.fill")
            .font(.system(size: size * 0.42, weight: .black))
            .foregroundStyle(.white)
            .offset(x: size * 0.03)
            .frame(width: size, height: size)
            .background(Circle().fill(Theme.action))
            .background(Circle().fill(.white).padding(-2))
            .accessibilityHidden(true)
    }

    private var check: some View {
        TickMark(p: done ? 1 : 0, done: done)
            // Straight time: the curves are inside. Un-ticking is quick and quiet.
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .linear(duration: done ? TickMark.duration : 0.16), value: done)
            .frame(width: 44, height: 44)
            .modifier(CheckSpot(id: habit.id, spots: spots))
    }
}

/// Where a card's play button is.
private struct StartSpot: PreferenceKey {
    static var defaultValue: Anchor<CGRect>?
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// The well fills with green from its middle, the tick is drawn, and a few sparks leave it (2026-12-21;
/// before, the finished green circle was simply there). One number drives it all, so it never flashes.
struct TickMark: View, Animatable {
    var p: Double
    var done: Bool
    static let duration = 0.62
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var animatableData: Double {
        get { p }
        set { p = newValue }
    }

    private static let tick = "M5 12.5l4.5 4.5L19 7.5"
    private static let box = CGRect(x: 0, y: 0, width: 24, height: 24)

    /// 0...1 of the part between `a` and `b`, slowing down at its end.
    private func part(_ a: Double, _ b: Double) -> Double {
        let u = min(1, max(0, (p - a) / (b - a)))
        return 1 - (1 - u) * (1 - u)
    }

    var body: some View {
        let fill = Keyframes.value(p / 0.55, [(0, 0), (0.55, 1.16), (0.8, 0.96), (1, 1)])
        ZStack {
            Circle().fill(Theme.checkWell.shadow(.inner(color: Color(hex: 0x2F45A8, opacity: 0.35), radius: 3, x: 0, y: 3)))
                .overlay(Circle().strokeBorder(Theme.tabIcon, lineWidth: 1.6))      // a line that can be seen: 3.4 to 1
                .opacity(p < 1 ? 1 : 0)
            // A faint tick, so the well reads as the button to press.
            SVGShape(d: Self.tick, viewBox: Self.box)
                .stroke(Color(hex: 0x6E82C9, opacity: 0.8), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .frame(width: 18, height: 18)
                .opacity(1 - part(0, 0.15))
            if done, p < 1, !reduceMotion { sparks }
            Circle().fill(Theme.doneGreen.shadow(.inner(color: .black.opacity(0.2), radius: 2, x: 0, y: -2)))
                .scaleEffect(max(0.001, fill))
            SVGShape(d: Self.tick, viewBox: Self.box)
                .trim(from: 0, to: part(0.24, 0.62))
                .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .frame(width: 20, height: 20)
                .opacity(p > 0.24 ? 1 : 0)
        }
        .frame(width: 40, height: 40)
    }

    /// Eight short dashes, green and gold in turn, leaving the circle's edge.
    private var sparks: some View {
        let out = part(0.3, 1), fade = min(1, max(0, (p - 0.3) / 0.7))
        return ForEach(0..<8, id: \.self) { i in
            Capsule()
                .fill(i.isMultiple(of: 2) ? Theme.doneGreen : Theme.paw)
                .frame(width: 3.5, height: 9 * (1 - 0.6 * fade))
                .offset(y: -(18 + 15 * out))
                .rotationEffect(.degrees(Double(i) * 45 + 22.5))
        }
        .opacity(p < 0.3 ? 0 : 1 - fade * fade)
    }
}


/// The card shrinks to 95% while pressed and springs back on release (no scaling with Reduce Motion).
struct CardPress: ButtonStyle {
    var animate: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(animate && configuration.isPressed ? 0.95 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.12)
                                               : .spring(response: 0.3, dampingFraction: 0.55),
                       value: configuration.isPressed)
    }
}

/// Keyframes: the cards' swing and the chains' jiggle here; Goj's hop and hearts in GojPet.
enum Keyframes {
    static let swing: [(Double, Double)] = [(0, 0), (0.2, 4), (0.45, -3), (0.7, 1.5), (1, 0)]
    static let swingDuration = 0.8
    static let jiggle: [(Double, Double)] = [(0, 0), (0.15, 10), (0.35, -8), (0.55, 5), (0.75, -2), (1, 0)]
    static let jiggleDuration = 0.9

    /// The value at progress t (0...1), eased out between keyframes like CSS keyframes with ease-out.
    static func value(_ t: Double, _ keys: [(Double, Double)]) -> Double {
        guard t > 0 else { return keys[0].1 }
        guard t < 1 else { return keys[keys.count - 1].1 }
        for i in 1..<keys.count where t <= keys[i].0 {
            let a = keys[i - 1], b = keys[i]
            let u = (t - a.0) / (b.0 - a.0)
            let eased = 1 - (1 - u) * (1 - u)
            return a.1 + (b.1 - a.1) * eased
        }
        return keys[keys.count - 1].1
    }
}

/// Two short white chains (one near each side) joining a card to the next, pinned at the top.
/// The gap between the cards is a button that shakes them. The chain is 50 pt tall and tucked
/// 13 pt behind each card, so the cards sit 24 pt apart (owner, 2026-12-07: the old 44 pt gap was too big).
struct ChainLinks: View {
    let kick: Kick?
    let label: String
    let onTap: () -> Void

    static let height: CGFloat = 50
    static let tuck: CGFloat = 13

    var body: some View {
        Button(action: onTap) {
            HStack {
                link(sign: 1)
                Spacer(minLength: 0)
                link(sign: -1)          // the right chain swings the other way
            }
            .padding(.horizontal, 56)
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, -Self.tuck)
        .accessibilityHidden(true)          // only for fun: VoiceOver goes from goal to goal
        .accessibilityLabel(label)
    }

    /// Two interlocking oval links with a short stub into each card.
    private func link(sign: Double) -> some View {
        ZStack {
            Path { p in
                p.addEllipse(in: CGRect(x: 3.5, y: 9, width: 11, height: 17))
                p.addEllipse(in: CGRect(x: 3.5, y: 24, width: 11, height: 17))
            }
            .stroke(Color.white, lineWidth: 3.4)
            Path { p in
                p.move(to: CGPoint(x: 9, y: 0)); p.addLine(to: CGPoint(x: 9, y: 10))
                p.move(to: CGPoint(x: 9, y: 40)); p.addLine(to: CGPoint(x: 9, y: 50))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
        }
        .frame(width: 18, height: Self.height)
        .shadow(color: Theme.periShadow, radius: 1.5, x: 0, y: 1)
        .modifier(KickRotation(kick: kick.map { Kick(start: $0.start, sign: $0.sign * sign) },
                               keys: Keyframes.jiggle, duration: Keyframes.jiggleDuration, pivotY: 0))
    }
}

/// One swing or jiggle: when it started and which way it goes first.

struct Kick: Equatable {
    let start: Date
    let sign: Double
}


/// Rotates a view through a keyframed kick, frame by frame, around (centre x, pivotY).
private struct KickRotation: ViewModifier {
    let kick: Kick?
    let keys: [(Double, Double)]
    let duration: Double
    let pivotY: CGFloat

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: kick == nil)) { tl in
            content.modifier(PivotRotation(degrees: angle(at: tl.date), pivotY: pivotY))
        }
    }

    private func angle(at date: Date) -> Double {
        guard let k = kick else { return 0 }
        let t = date.timeIntervalSince(k.start) / duration
        guard t > 0, t < 1 else { return 0 }
        return Keyframes.value(t, keys) * k.sign
    }
}

/// Rotation around a point at the horizontal centre and `pivotY` from the top (negative = above).
private struct PivotRotation: GeometryEffect {
    var degrees: Double
    var pivotY: CGFloat

    var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let px = size.width / 2
        let t = CGAffineTransform(translationX: px, y: pivotY)
            .rotated(by: CGFloat(degrees * .pi / 180))
            .translatedBy(x: -px, y: -pivotY)
        return ProjectionTransform(t)
    }
}
