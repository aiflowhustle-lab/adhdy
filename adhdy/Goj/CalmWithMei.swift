import SwiftUI
import UIKit

/// A one-minute calm with Mei (owner, 2026-12-18, after comparing with Finch's About page; our own
/// take): Mei herself breathes, six slow breaths of 4 s in and 6 s out. No growing circle: Mei swells
/// a little on the way in, closes her eyes on the way out, and a soft light behind her follows. The
/// phone fills with soft bumps on the way in and empties on the way out, so it works with eyes closed.
/// Opened from the mood check-in (Stressed) and from Me. Nothing is scored: it is care, not a task.
struct CalmWithMeiView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: HabitStore

    @State private var start: Date?            // nil before Start
    @State private var finishedAt: Date?
    @State private var lastBump = -1

    static let breathIn = 4.0, breathOut = 6.0, breaths = 6
    static var cycle: Double { breathIn + breathOut }
    static var length: Double { cycle * Double(breaths) }

    var body: some View {
        TimelineView(Beat(fps: 30, paused: start == nil || finishedAt != nil)) { tl in
            let t = start.map { min(Self.length, tl.date.timeIntervalSince($0)) } ?? -1
            screen(t)
                .onChange(of: Int(max(0, t) * 30)) { _, _ in step(t) }
        }
        .background(LinearGradient(colors: [Theme.periLight, Theme.peri, Color(hex: 0x5F7EEF)],
                                   startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    // MARK: Where in the minute we are

    /// 0 at the bottom of a breath, 1 at the top.
    private func fill(_ t: Double) -> Double {
        guard t >= 0 else { return 0 }
        if t >= Self.length { return 0 }
        let c = t.truncatingRemainder(dividingBy: Self.cycle)
        if c < Self.breathIn { return easeInOut(c / Self.breathIn) }
        return 1 - easeInOut((c - Self.breathIn) / Self.breathOut)
    }
    private func inhaling(_ t: Double) -> Bool { t >= 0 && t.truncatingRemainder(dividingBy: Self.cycle) < Self.breathIn }
    private func secondsLeftInPhase(_ t: Double) -> Int {
        let c = t.truncatingRemainder(dividingBy: Self.cycle)
        return Int(ceil(c < Self.breathIn ? Self.breathIn - c : Self.cycle - c))
    }
    private func breathsDone(_ t: Double) -> Int { t < 0 ? 0 : min(Self.breaths, Int(t / Self.cycle)) }
    private func easeInOut(_ x: Double) -> Double { let x = min(1, max(0, x)); return 0.5 - 0.5 * cos(x * .pi) }

    // MARK: The screen

    @ViewBuilder private func screen(_ t: Double) -> some View {
        let done = finishedAt != nil
        let b = reduceMotion ? 0.5 : fill(t)
        VStack(spacing: 0) {
            HStack {
                Button {
                    Haptics.tap()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.22)))
                }
                .accessibilityLabel("Close")
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)

            Spacer(minLength: 8)
            words(t, done: done)
                .frame(height: 104)
            Spacer(minLength: 8)

            mei(b, t: t, done: done)
                .frame(height: Phone.small ? 230 : 300)

            progress(t, done: done)
                .padding(.top, 22)
            Spacer(minLength: 12)
            buttons(done: done)
                .frame(height: 120, alignment: .bottom)     // the same height before and after, so nothing jumps
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func words(_ t: Double, done: Bool) -> some View {
        VStack(spacing: 8) {
            if done {
                Text("That was one minute.")
                    .font(Theme.font(30, .black))
                Text("Just for you. Nice.")
                    .font(Theme.font(17, .bold)).opacity(0.9)
            } else if t < 0 {
                Text("Breathe with \(MeiName.shown)")
                    .font(Theme.font(32, .black))
                Text("One minute. Follow the slow breaths.")
                    .font(Theme.font(17, .bold)).opacity(0.9)
            } else {
                Text(inhaling(t) ? "Breathe in" : "Breathe out")
                    .font(Theme.font(34, .black))
                    .id(inhaling(t))
                    .transition(.opacity)
                Text("\(secondsLeftInPhase(t))")
                    .font(Theme.font(20, .heavy))
                    .monospacedDigit()
                    .opacity(0.75)
            }
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .animation(.easeInOut(duration: 0.5), value: t >= 0 ? inhaling(t) : false)
        .accessibilityElement(children: .combine)
    }

    /// Mei swells a little on the way in (taller more than wider, from the feet), the light behind
    /// her grows with it, and her eyes close on the way out.
    private func mei(_ b: Double, t: Double, done: Bool) -> some View {
        let eyes: GojHomeRig.Eyes = done ? .happy : t < 0 ? .open : (inhaling(t) ? (b > 0.6 ? .half : .open) : (b < 0.75 ? .closed : .half))
        return ZStack {
            // A soft light, never a ring.
            Ellipse()
                .fill(RadialGradient(colors: [.white.opacity(0.42), .white.opacity(0)], center: .center, startRadius: 10, endRadius: 170))
                .frame(width: 340, height: 300)
                .scaleEffect(0.78 + 0.32 * b)
                .opacity(0.55 + 0.45 * b)
            Ellipse()
                .fill(Theme.action.opacity(0.22))
                .frame(width: 150 - 14 * b, height: 16)
                .offset(y: 128)
                .blur(radius: 4)
            GojHomeRig(eyes: eyes, act: done ? .cheer(0) : .stand, wear: store.worn.map(\.layer), happy: done)
                .frame(width: 240, height: 254)
                .compositingGroup()
                .scaleEffect(x: 1 + 0.03 * b, y: 1 + 0.075 * b, anchor: .bottom)
                .offset(y: 8 - 6 * b)
        }
        .scaleEffect(Phone.small ? 0.8 : 1)
        .accessibilityHidden(true)
    }

    /// Six paws, one for each breath.
    private func progress(_ t: Double, done: Bool) -> some View {
        let n = done ? Self.breaths : breathsDone(t)
        return HStack(spacing: 10) {
            ForEach(0..<Self.breaths, id: \.self) { i in
                SoftPaw()
                    .fill(.white.opacity(i < n ? 1 : 0.3))
                    .frame(width: 18, height: 18)
                    .scaleEffect(i == n - 1 && !done ? 1.15 : 1)
                    .animation(.spring(response: 0.35, dampingFraction: 0.5), value: n)
            }
        }
        .opacity(t < 0 && !done ? 0 : 1)
        .accessibilityElement()
        .accessibilityLabel("\(n) of \(Self.breaths) breaths")
    }

    @ViewBuilder private func buttons(done: Bool) -> some View {
        if done {
            VStack(spacing: 12) {
                bigButton("Done") { dismiss() }
                Button {
                    Haptics.tap()
                    begin()
                } label: {
                    Text("One more minute")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                }
            }
        } else if start == nil {
            bigButton("Start") { begin() }
        } else {
            Button {
                Haptics.tap()
                finish()
            } label: {
                Text("I feel better")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
            }
        }
    }

    private func bigButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.typeTick()
            action()
        } label: {
            Text(title)
                .font(Theme.font(19, .heavy))
                .foregroundStyle(Theme.action)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .background(Capsule().fill(.white))
        }
        .buttonStyle(PressScale())
    }

    // MARK: Time and touch

    private func begin() {
        finishedAt = nil
        lastBump = -1
        Haptics.prepareSlice()
        UIApplication.shared.isIdleTimerDisabled = true      // the screen stays on for the minute
        withAnimation(.easeInOut(duration: 0.4)) { start = Date() }
    }

    private func finish() {
        UIApplication.shared.isIdleTimerDisabled = false
        Haptics.success()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { finishedAt = Date() }
    }

    /// Soft bumps that grow while breathing in and fade while breathing out, one every 0.4 s in and
    /// 0.6 s out, so the rhythm can be felt with the eyes closed.
    private func step(_ t: Double) {
        guard start != nil, finishedAt == nil else { return }
        if t >= Self.length { return finish() }
        let c = t.truncatingRemainder(dividingBy: Self.cycle)
        let tick = c < Self.breathIn ? Int(c / 0.4) : 100 + Int((c - Self.breathIn) / 0.6)
        let id = Int(t / Self.cycle) * 1000 + tick
        guard id != lastBump else { return }
        lastBump = id
        let strength = c < Self.breathIn ? 0.25 + 0.65 * (c / Self.breathIn) : 0.75 * (1 - (c - Self.breathIn) / Self.breathOut)
        if strength > 0.08 { Haptics.soft(strength) }
    }
}
