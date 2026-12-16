import SwiftUI

/// The shared clock of everything that moves by itself (2026-12-15). Every slow animation asks for
/// frames on the same beat (whole thirtieths of a second), so a screen with a cat, a lantern, clouds
/// and dust is redrawn 30 times a second at most. With a timeline each, at their own rates and
/// starting points, their frames fell between one another and the screen was redrawn up to twice as
/// often. Use 30 for a moving figure, 15 for anything slow, 10 for what only creeps.
struct Beat: TimelineSchedule {
    var fps: Double = 30
    var paused = false

    func entries(from start: Date, mode: TimelineScheduleMode) -> AnyIterator<Date> {
        var n = (start.timeIntervalSinceReferenceDate * fps).rounded(.up)
        var first = true
        let fps = fps, paused = paused
        return AnyIterator {
            // The moment it starts (or stops) is always drawn; a paused beat has nothing after it.
            if first { first = false; return start }
            guard !paused else { return nil }
            defer { n += 1 }
            return Date(timeIntervalSinceReferenceDate: n / fps)
        }
    }
}

// MARK: - Hidden means still

/// True while a screen's moving figures can't be seen (another screen is over it, or they are
/// scrolled away). `GojHomeRig` and everything in Home's scene stop for it.
private struct StageCoveredKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var stageCovered: Bool {
        get { self[StageCoveredKey.self] }
        set { self[StageCoveredKey.self] = newValue }
    }
}

private struct StageStops: ViewModifier {
    var covered: Bool
    var passed: Bool
    @State private var hidden = false

    func body(content: Content) -> some View {
        content
            .environment(\.stageCovered, hidden || passed)
            .task(id: covered) {
                // Stops once the other screen has slid over, starts again as soon as it begins to leave.
                if covered {
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    guard !Task.isCancelled else { return }
                }
                hidden = covered
            }
    }
}

extension View {
    /// Put this on any screen with a moving Mei that opens full-screen covers. It must come BEFORE
    /// the `.fullScreenCover` lines: a cover takes over the environment it is attached to, and the
    /// Mei inside it would stand still too.
    func stageStops(covered: Bool, passed: Bool = false) -> some View {
        modifier(StageStops(covered: covered, passed: passed))
    }
}
