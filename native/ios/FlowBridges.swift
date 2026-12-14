import Foundation
import WebKit
import HealthKit
import EventKit
import WidgetKit
import AVFoundation

final class FlowNativeBridge: NSObject, WKScriptMessageHandler {
    private let healthStore = HKHealthStore()
    private let eventStore = EKEventStore()
    private let appGroup = "group.com.flowpomodoro.app"

    func configureAudioSession() {
        // Respecte le mode silencieux matériel iOS
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        switch message.name {
        case "FlowHealthBridge":
            if let minutes = body["minutes"] as? Double {
                saveMindfulMinutes(minutes: minutes)
            }
        case "FlowCalendarBridge":
            if let title = body["title"] as? String,
               let startIso = body["startDate"] as? String,
               let endIso = body["endDate"] as? String {
                addAppleCalendarEvent(title: title, startIso: startIso, endIso: endIso)
            }
        case "FlowWidgetBridge":
            updateWidgetDefaults(payload: body)
        default:
            break
        }
    }

    private func saveMindfulMinutes(minutes: Double) {
        guard HKHealthStore.isHealthDataAvailable(),
              let mindfulType = HKObjectType.categoryType(forIdentifier: .mindfulSession) else { return }

        healthStore.requestAuthorization(toShare: [mindfulType], read: []) { [weak self] granted, _ in
            guard granted, let self = self else { return }
            let end = Date()
            let start = end.addingTimeInterval(-minutes * 60.0)
            let sample = HKCategorySample(type: mindfulType, value: HKCategoryValue.notApplicable.rawValue, start: start, end: end)
            self.healthStore.save(sample) { _, _ in }
        }
    }

    private func addAppleCalendarEvent(title: String, startIso: String, endIso: String) {
        let fmt = ISO8601DateFormatter()
        guard let start = fmt.date(from: startIso), let end = fmt.date(from: endIso) else { return }

        eventStore.requestFullAccessToEvents { [weak self] granted, _ in
            guard granted, let self = self else { return }
            let event = EKEvent(eventStore: self.eventStore)
            event.title = title
            event.startDate = start
            event.endDate = end
            event.calendar = self.eventStore.defaultCalendarForNewEvents
            try? self.eventStore.save(event, span: .thisEvent)
        }
    }

    private func updateWidgetDefaults(payload: [String: Any]) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        defaults.set(payload["streak"] as? Int ?? 0, forKey: "fp_streak")
        defaults.set(payload["focusMinutesToday"] as? Int ?? 0, forKey: "fp_focusToday")
        defaults.set(payload["dailyGoalMinutes"] as? Int ?? 50, forKey: "fp_dailyGoal")
        defaults.set(payload["fishAlive"] as? Int ?? 0, forKey: "fp_fishAlive")
        defaults.set(payload["fishDead"] as? Int ?? 0, forKey: "fp_fishDead")
        defaults.set(payload["sharkName"] as? String ?? "Finley", forKey: "fp_sharkName")
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
