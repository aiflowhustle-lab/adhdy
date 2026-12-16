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
