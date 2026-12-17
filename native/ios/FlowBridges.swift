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

    // JSON-encoded detail: system messages may contain quotes, backslashes or line breaks.
    private func dispatch(_ name: String, _ detail: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: detail),
              let json = String(data: data, encoding: .utf8) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.attachedWebView?.evaluateJavaScript("window.dispatchEvent(new CustomEvent('\(name)', { detail: \(json) }));", completionHandler: nil)
        }
    }

    private func notifyJS(type: String, ok: Bool, message: String) {
        dispatch("fp-native-status", ["type": type, "ok": ok, "message": message])
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        switch message.name {
        case "FlowHealthBridge":
            if (body["action"] as? String) == "authorize" {
                authorizeHealth()
            } else if let minutes = body["minutes"] as? Double {
                saveMindfulMinutes(minutes: minutes)
            }
        case "FlowCalendarBridge":
            if (body["action"] as? String) == "list" {
                listCalendarEvents(days: (body["days"] as? NSNumber)?.intValue ?? 7)
            } else if let title = body["title"] as? String,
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

    // Only asks; nothing is written until a session ends
    private func authorizeHealth() {
        guard HKHealthStore.isHealthDataAvailable(),
              let mindfulType = HKObjectType.categoryType(forIdentifier: .mindfulSession) else {
            notifyJS(type: "health", ok: false, message: "Apple Santé indisponible sur cet appareil.")
            return
        }
        healthStore.requestAuthorization(toShare: [mindfulType], read: []) { [weak self] _, error in
            guard let self = self else { return }
            if let error = error {
                self.notifyJS(type: "health", ok: false, message: error.localizedDescription)
            } else if self.healthStore.authorizationStatus(for: mindfulType) == .sharingAuthorized {
                self.notifyJS(type: "health", ok: true, message: "Apple Santé autorisé : chaque séance terminée compte en pleine conscience.")
            } else {
                self.notifyJS(type: "health", ok: false, message: "Accès refusé. Réglages, Santé, Accès aux données, Finley Pomodoro.")
            }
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

        requestCalendarAccess { [weak self] granted, err in
            guard let self = self else { return }
            guard granted else {
                self.notifyJS(type: "calendar", ok: false, message: err?.localizedDescription ?? "Accès au calendrier refusé dans Réglages iOS.")
                self.dispatch("fp-calendar-created", ["ok": false])
                return
            }
            let event = EKEvent(eventStore: self.eventStore)
            event.title = title
            event.startDate = s
            event.endDate = e
            event.calendar = self.eventStore.defaultCalendarForNewEvents
            do {
                try self.eventStore.save(event, span: .thisEvent)
                self.notifyJS(type: "calendar", ok: true, message: "Ajouté à Apple Calendrier.")
                self.dispatch("fp-calendar-created", ["ok": true])
            } catch {
                self.notifyJS(type: "calendar", ok: false, message: error.localizedDescription)
                self.dispatch("fp-calendar-created", ["ok": false])
            }
        }
    }

    // Reading the agenda needs full access (iOS 17+); one prompt then covers reading and adding.
    private func requestCalendarAccess(_ done: @escaping (Bool, Error?) -> Void) {
        if #available(iOS 17.0, *) {
            eventStore.requestFullAccessToEvents(completion: done)
        } else {
            eventStore.requestAccess(to: .event, completion: done)
        }
    }

    private func listCalendarEvents(days: Int) {
        requestCalendarAccess { [weak self] granted, err in
            guard let self = self else { return }
            guard granted else {
                self.notifyJS(type: "calendar", ok: false, message: err?.localizedDescription ?? "Autorisez l'accès complet au calendrier dans Réglages iOS.")
                self.dispatch("fp-calendar-events", ["ok": false, "events": []])
                return
            }
            let start = Calendar.current.startOfDay(for: Date())
            let end = Calendar.current.date(byAdding: .day, value: max(1, min(31, days)), to: start) ?? start
            let predicate = self.eventStore.predicateForEvents(withStart: start, end: end, calendars: nil)
            let iso = ISO8601DateFormatter()
            let events: [[String: Any]] = self.eventStore.events(matching: predicate)
                .sorted { $0.startDate < $1.startDate }
                .prefix(50)
                .map { e in
                    ["id": e.eventIdentifier ?? UUID().uuidString,
                     "title": e.title ?? "",
                     "start": iso.string(from: e.startDate),
                     "end": iso.string(from: e.endDate),
                     "allDay": e.isAllDay]
                }
            self.dispatch("fp-calendar-events", ["ok": true, "events": events])
        }
    }

    private func number(_ v: Any?) -> Double { (v as? NSNumber)?.doubleValue ?? 0 }

    // The widget's ToggleTimerIntent writes the same keys; fp_timerChangedAtMs decides who is newer.
    private func pushTimerState(_ d: UserDefaults) {
        dispatch("fp-widget-timer", [
            "isRunning": d.bool(forKey: "fp_isRunning"),
            "isBreak": d.bool(forKey: "fp_isBreak"),
            "endsAt": d.double(forKey: "fp_endsAtMs"),
            "remainingSeconds": d.integer(forKey: "fp_remainingSec"),
            "plannedMinutes": d.integer(forKey: "fp_plannedMinutes"),
            "changedAt": d.double(forKey: "fp_timerChangedAtMs")
        ])
    }

    private func updateWidgetDefaults(payload: [String: Any]) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        if (payload["action"] as? String) == "pull" {
            pushTimerState(defaults)
            return
        }
        defaults.set(payload["streak"] as? Int ?? 0, forKey: "fp_streak")
        defaults.set(payload["focusMinutesToday"] as? Int ?? 0, forKey: "fp_focusToday")
        defaults.set(payload["dailyGoalMinutes"] as? Int ?? 50, forKey: "fp_dailyGoal")
        defaults.set(payload["fishAlive"] as? Int ?? 0, forKey: "fp_fishAlive")
        defaults.set(payload["fishDead"] as? Int ?? 0, forKey: "fp_fishDead")
        defaults.set(payload["sharkName"] as? String ?? "Finley", forKey: "fp_sharkName")
        defaults.set(payload["finleySpecies"] as? String ?? "lagon", forKey: "fp_finleySpecies")
        defaults.set(payload["theme"] as? String ?? "ocean", forKey: "fp_theme")
        defaults.set(payload["lastFocusDate"] as? String ?? "", forKey: "fp_lastFocusDate")
        let changedAt = number(payload["timerChangedAt"])
        if changedAt >= defaults.double(forKey: "fp_timerChangedAtMs") {
            defaults.set(changedAt, forKey: "fp_timerChangedAtMs")
            defaults.set(payload["activeCategory"] as? String ?? "Focus", forKey: "fp_activeCategory")
            defaults.set(payload["plannedMinutes"] as? Int ?? 25, forKey: "fp_plannedMinutes")
            defaults.set(payload["isRunning"] as? Bool ?? false, forKey: "fp_isRunning")
            defaults.set(payload["isBreak"] as? Bool ?? false, forKey: "fp_isBreak")
            defaults.set(number(payload["endsAt"]), forKey: "fp_endsAtMs")
            defaults.set(Int(number(payload["remainingSeconds"])), forKey: "fp_remainingSec")
            if #available(iOS 16.2, *) {
                let running = payload["isRunning"] as? Bool ?? false
                let remaining = Int(number(payload["remainingSeconds"]))
                let planned = (payload["plannedMinutes"] as? Int ?? 25) * 60
                FlowLiveActivity.sync(
                    active: running || (remaining > 0 && remaining < planned),
                    state: .init(endsAt: Date(timeIntervalSince1970: number(payload["endsAt"]) / 1000), remaining: remaining,
                                 isRunning: running, isBreak: payload["isBreak"] as? Bool ?? false,
                                 label: payload["activeCategory"] as? String ?? "Focus"),
                    species: payload["finleySpecies"] as? String ?? "lagon")
            }
        }
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
