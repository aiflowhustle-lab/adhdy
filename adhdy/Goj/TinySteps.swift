import SwiftUI

// MARK: - Tiny steps (2026-12-21)
// "Split into tiny steps" used to save the steps and never show them. Now a habit opens into its steps
// on Home and in Sit with Mei, one at a time. The last step ticks the habit; the steps themselves give
// no paws, so splitting a habit up never pays more than doing it.

extension Habit {
    /// Steps done so far. A repeating habit begins again each day; a one-time habit keeps its place.
    func stepsDone(on now: Date = Date()) -> Int {
        guard !steps.isEmpty, let taken = stepsTaken else { return 0 }
        guard repeatRule == .once || stepsOn.map({ Calendar.current.isDate($0, inSameDayAs: now) }) == true else { return 0 }
        return min(max(0, taken), steps.count - 1)
    }

    /// The step to do now: its place and its words. Nil without steps or once the habit is ticked.
    var currentStep: (index: Int, text: String)? {
        guard !steps.isEmpty, !isDoneToday else { return nil }
        let i = stepsDone()
        return (i, steps[i])
    }

    /// The quiet line under the title on Home.
    var stepsLine: String {
        let n = steps.count, done = stepsDone()
        if done > 0 { return "\(done) of \(n) steps done" }
        return n == 1 ? "1 tiny step" : "\(n) tiny steps"
    }
}

extension HabitStore {
    /// One step done. Returns false on the last one: then the whole habit is to be ticked. The count
    /// stays on the last step, so un-ticking the habit shows that step again.
    @discardableResult
    func takeStep(_ habit: Habit, now: Date = Date()) -> Bool {
        guard let h = habits.first(where: { $0.id == habit.id }), !h.steps.isEmpty else { return false }
        let next = h.stepsDone(on: now) + 1
        guard next < h.steps.count else { return false }
        setSteps(h.id, taken: next, on: now)
        return true
    }

    /// Back to the step before (a tap by mistake).
    func undoStep(_ habit: Habit, now: Date = Date()) {
        guard let h = habits.first(where: { $0.id == habit.id }) else { return }
        let done = h.stepsDone(on: now)
        guard done > 0 else { return }
        setSteps(h.id, taken: done - 1, on: now)
    }
}

/// The step to do now, and nothing after it: small bars for how far you are, the words, and "Did it".
struct StepBox: View {
    let habit: Habit
    let onDone: () -> Void
    let onUndo: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let step = habit.currentStep {
            let count = habit.steps.count
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 5) {
                    ForEach(0..<count, id: \.self) { i in
                        Capsule()
                            .fill(i < step.index ? Theme.doneGreen : i == step.index ? Theme.action : Color(hex: 0xC9D3F5))
                            .frame(width: i == step.index ? 22 : 12, height: 6)
                    }
                    Text("Step \(step.index + 1) of \(count)")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(Theme.muted)
                        .padding(.leading, 5)
                    Spacer(minLength: 0)
                    if step.index > 0 {
                        Button {
                            Haptics.tap()
                            move(onUndo)
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(Theme.action)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                                .padding(.vertical, -13)
                                .padding(.trailing, -8)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Back to the step before")
                    }
                }
                let line = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                                                        : AnyLayout(HStackLayout(spacing: 10))
                line {
                    Text(step.text)
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id(step.index)
                        .transition(reduceMotion ? .opacity
                                    : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                    Button {
                        Haptics.typeTick()
                        move(onDone)
                    } label: {
                        Text("Did it")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(Capsule().fill(Theme.action))
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Step done: \(step.text)")
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.periWash))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func move(_ change: () -> Void) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.85), change)
    }
}
