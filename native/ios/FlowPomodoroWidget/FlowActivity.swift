import ActivityKit
import Foundation

// Compiled into both the app and the widget extension: the app starts and updates the
// Live Activity, the extension draws it (lock screen, Dynamic Island, StandBy).
@available(iOS 16.2, *)
struct FlowTimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var endsAt: Date
        var remaining: Int
        var isRunning: Bool
        var isBreak: Bool
        var label: String
    }
    var species: String
}

@available(iOS 16.2, *)
enum FlowLiveActivity {
    /// One activity while a session is under way (running or paused); none when the timer is idle.
    static func sync(active: Bool, state: FlowTimerAttributes.ContentState, species: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        Task {
            let current = Activity<FlowTimerAttributes>.activities
            if !active {
                for a in current { await a.end(nil, dismissalPolicy: .immediate) }
                return
            }
            let content = ActivityContent(state: state, staleDate: state.isRunning ? state.endsAt : nil)
            if let a = current.first {
                await a.update(content)
            } else {
                _ = try? Activity.request(attributes: FlowTimerAttributes(species: species), content: content)
            }
        }
    }
}
