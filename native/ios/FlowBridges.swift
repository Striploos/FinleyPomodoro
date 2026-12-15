import Foundation
import UIKit
import WebKit
import HealthKit
import EventKit
import WidgetKit
import AVFoundation
import Capacitor

final class FlowNativeBridge: NSObject, WKScriptMessageHandler {
    static let shared = FlowNativeBridge()

    private let healthStore = HKHealthStore()
    private let eventStore = EKEventStore()
    private let appGroup = "group.com.flowpomodoro.app"
    private weak var attachedWebView: WKWebView?

    func configureAudioSession() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func attach(to window: UIWindow?) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self,
                  let vc = window?.rootViewController as? CAPBridgeViewController,
                  let webView = vc.webView,
                  self.attachedWebView !== webView else { return }

            let ucc = webView.configuration.userContentController
            for name in ["FlowHealthBridge", "FlowCalendarBridge", "FlowWidgetBridge"] {
                ucc.removeScriptMessageHandler(forName: name)
                ucc.add(self, name: name)
            }
            self.attachedWebView = webView
        }
    }

    private func notifyJS(type: String, ok: Bool, message: String) {
        DispatchQueue.main.async { [weak self] in
            let safeMsg = message.replacingOccurrences(of: "'", with: "\\'")
            let js = "window.dispatchEvent(new CustomEvent('fp-native-status', { detail: { type: '\(type)', ok: \(ok ? "true" : "false"), message: '\(safeMsg)' } }));"
            self?.attachedWebView?.evaluateJavaScript(js, completionHandler: nil)
        }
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
              let mindfulType = HKObjectType.categoryType(forIdentifier: .mindfulSession) else {
            notifyJS(type: "health", ok: false, message: "Apple Santé indisponible sur cet appareil.")
            return
        }

        healthStore.requestAuthorization(toShare: [mindfulType], read: []) { [weak self] granted, error in
            guard let self = self else { return }
            if !granted {
                let reason = error?.localizedDescription ?? "Autorisation Apple Santé requise (certificat développeur payant requis pour HealthKit)."
                self.notifyJS(type: "health", ok: false, message: reason)
                return
            }
            let end = Date()
            let start = end.addingTimeInterval(-max(1.0, minutes) * 60.0)
            let sample = HKCategorySample(type: mindfulType, value: HKCategoryValue.notApplicable.rawValue, start: start, end: end)
            self.healthStore.save(sample) { success, saveErr in
                if success {
                    self.notifyJS(type: "health", ok: true, message: "Apple Santé mis à jour (+\(Int(minutes)) min).")
                } else {
                    self.notifyJS(type: "health", ok: false, message: saveErr?.localizedDescription ?? "Erreur écriture Apple Santé.")
                }
            }
        }
    }

    private func addAppleCalendarEvent(title: String, startIso: String, endIso: String) {
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let start = fmt.date(from: startIso) ?? ISO8601DateFormatter().date(from: startIso)
        let end = fmt.date(from: endIso) ?? ISO8601DateFormatter().date(from: endIso)
        guard let s = start, let e = end else {
            notifyJS(type: "calendar", ok: false, message: "Date de session invalide.")
            return
        }

        let saveEventBlock: (Bool, Error?) -> Void = { [weak self] granted, err in
            guard let self = self else { return }
            guard granted else {
                self.notifyJS(type: "calendar", ok: false, message: err?.localizedDescription ?? "Accès au calendrier refusé dans Réglages iOS.")
                return
            }
            let event = EKEvent(eventStore: self.eventStore)
            event.title = title
            event.startDate = s
            event.endDate = e
            event.calendar = self.eventStore.defaultCalendarForNewEvents
            do {
                try self.eventStore.save(event, span: .thisEvent)
                self.notifyJS(type: "calendar", ok: true, message: "Session ajoutée à Apple Calendrier !")
            } catch {
                self.notifyJS(type: "calendar", ok: false, message: error.localizedDescription)
            }
        }

        if #available(iOS 17.0, *) {
            eventStore.requestWriteOnlyAccessToEvents(completion: saveEventBlock)
        } else {
            eventStore.requestAccess(to: .event, completion: saveEventBlock)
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
        defaults.set(payload["activeCategory"] as? String ?? "Focus", forKey: "fp_activeCategory")
        defaults.set(payload["plannedMinutes"] as? Int ?? 25, forKey: "fp_plannedMinutes")
        defaults.set(payload["isRunning"] as? Bool ?? false, forKey: "fp_isRunning")
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
