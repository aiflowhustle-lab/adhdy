import ActivityKit
import Foundation
import UIKit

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
        waiting?.cancel()                 // a break or a new round goes on with the same timer
        waiting = nil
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

    private static var waiting: DispatchWorkItem?
    private static var leaving: NSObjectProtocol?

    /// The end of a round: taking the timer down makes the system hold the screen still for about a
    /// second, right in Mei's landing. So it waits until the cheer is over, or until the app is left.
    static func endSoon() {
        waiting?.cancel()
        let work = DispatchWorkItem { end() }
        waiting = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 6, execute: work)
        if leaving == nil {
            leaving = NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification,
                                                             object: nil, queue: .main) { _ in
                if waiting != nil { end() }
            }
        }
    }

    static func end() {
        waiting?.cancel()
        waiting = nil
        for activity in Activity<FocusActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
