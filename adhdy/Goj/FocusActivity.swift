import ActivityKit
import Foundation

/// The Lock Screen and Dynamic Island timer for Sit with Mei (owner picked it, 2026-12-15).
/// The same struct is in `GojWidget/FocusLiveActivity.swift`: keep both the same.
struct FocusActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var endDate: Date
        var pausedLeft: TimeInterval?     // set while paused
        var onBreak: Bool
        var task: String
    }
    var coat: String                       // "" for white, else Black, Orange, Grey, Pink
}

/// Starts, updates and ends the one Live Activity. Does nothing where Live Activities are off.
enum FocusActivity {
    private static var current: Activity<FocusActivityAttributes>? {
        Activity<FocusActivityAttributes>.activities.first
    }

    static func show(end: Date, pausedLeft: TimeInterval?, onBreak: Bool, task: String) {
        let state = FocusActivityAttributes.ContentState(endDate: end, pausedLeft: pausedLeft, onBreak: onBreak, task: task)
        let content = ActivityContent(state: state, staleDate: end.addingTimeInterval(60))
        if let activity = current {
            Task { await activity.update(content) }
        } else {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            _ = try? Activity.request(attributes: FocusActivityAttributes(coat: GojCoat.current.suffix),
                                      content: content, pushType: nil)
        }
    }

    static func end() {
        for activity in Activity<FocusActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
