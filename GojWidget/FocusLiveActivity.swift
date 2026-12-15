import ActivityKit
import SwiftUI
import WidgetKit

/// Same as `adhdy/Goj/FocusActivity.swift`: keep both the same.
struct FocusActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var endDate: Date
        var pausedLeft: TimeInterval?
        var onBreak: Bool
        var task: String
    }
    var coat: String
}

/// Sit with Mei on the Lock Screen and in the Dynamic Island: Mei, what you are doing and the
/// time left counting down by itself (2026-12-15).
struct FocusLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            HStack(spacing: 14) {
                Image("GojHomeIdle" + context.attributes.coat).resizable().scaledToFit()
                    .frame(width: 58, height: 62)
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.onBreak ? "Break with Mei" : "Sitting with Mei")
                        .font(Look.font(13, "ExtraBold"))
                        .foregroundStyle(.white.opacity(0.85))
                    Text(context.state.task)
                        .font(Look.font(17))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                FocusTime(state: context.state, size: 30)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .activityBackgroundTint(Look.peri)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image("GojHomeIdle" + context.attributes.coat).resizable().scaledToFit()
                        .frame(width: 44, height: 47)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    FocusTime(state: context.state, size: 26)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.onBreak ? "Break. Stretch, sip some water." : context.state.task)
                        .font(Look.font(15, "ExtraBold"))
                        .lineLimit(1)
                }
            } compactLeading: {
                Image("GojHomeIdle" + context.attributes.coat).resizable().scaledToFit()
                    .frame(width: 22, height: 23)
            } compactTrailing: {
                FocusTime(state: context.state, size: 14).frame(maxWidth: 52)
            } minimal: {
                Image("GojHomeIdle" + context.attributes.coat).resizable().scaledToFit()
                    .frame(width: 22, height: 23)
            }
        }
    }
}

/// The time left: counts down by itself, or stands still while paused.
private struct FocusTime: View {
    var state: FocusActivityAttributes.ContentState
    var size: CGFloat

    var body: some View {
        Group {
            if let left = state.pausedLeft {
                Text(String(format: "%d:%02d", Int(left) / 60, Int(left) % 60))
            } else {
                Text(timerInterval: Date()...max(Date(), state.endDate), countsDown: true)
            }
        }
        .font(Look.font(size))
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .foregroundStyle(.white)
    }
}
