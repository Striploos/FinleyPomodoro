import WidgetKit
import SwiftUI
import AppIntents
import UserNotifications

// Keys shared with FlowBridges.swift (app) through the App Group.
enum FlowShared {
    static let group = "group.com.flowpomodoro.app"
    static var defaults: UserDefaults? { UserDefaults(suiteName: group) }
    static let notificationId = "fp-widget-timer-end"
}

struct FlowEntry: TimelineEntry {
    let date: Date
    let streak: Int
    let focusToday: Int
    let dailyGoal: Int
    let fishAlive: Int
    let sharkName: String
    let species: String
    let activeCategory: String
    let plannedMinutes: Int
    let isRunning: Bool
    let isBreak: Bool
    let endsAt: Date
    let remainingSeconds: Int

    var finished: Bool { isRunning && endsAt <= date }

    static func load(at date: Date = Date()) -> FlowEntry {
        let d = FlowShared.defaults
        let planned = d?.object(forKey: "fp_plannedMinutes") as? Int ?? 25
        let stored = d?.integer(forKey: "fp_remainingSec") ?? 0
        return FlowEntry(
            date: date,
            streak: d?.integer(forKey: "fp_streak") ?? 0,
            focusToday: d?.integer(forKey: "fp_focusToday") ?? 0,
            dailyGoal: max(1, d?.object(forKey: "fp_dailyGoal") as? Int ?? 50),
            fishAlive: d?.integer(forKey: "fp_fishAlive") ?? 0,
            sharkName: d?.string(forKey: "fp_sharkName") ?? "Finley",
            species: d?.string(forKey: "fp_finleySpecies") ?? "lagon",
            activeCategory: d?.string(forKey: "fp_activeCategory") ?? "Focus",
            plannedMinutes: max(1, planned),
            isRunning: d?.bool(forKey: "fp_isRunning") ?? false,
            isBreak: d?.bool(forKey: "fp_isBreak") ?? false,
            endsAt: Date(timeIntervalSince1970: (d?.double(forKey: "fp_endsAtMs") ?? 0) / 1000),
            remainingSeconds: stored > 0 ? stored : max(1, planned) * 60
        )
    }
}

struct FlowProvider: TimelineProvider {
    func placeholder(in context: Context) -> FlowEntry {
        FlowEntry(date: Date(), streak: 4, focusToday: 25, dailyGoal: 50, fishAlive: 8, sharkName: "Finley", species: "lagon",
                  activeCategory: "Focus", plannedMinutes: 25, isRunning: false, isBreak: false,
                  endsAt: Date(), remainingSeconds: 1500)
    }

    func getSnapshot(in context: Context, completion: @escaping (FlowEntry) -> Void) {
        completion(FlowEntry.load())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FlowEntry>) -> Void) {
        let now = Date()
        let entry = FlowEntry.load(at: now)
        var entries = [entry]
        // A second entry at the end time flips the widget to "Terminé" without the app running.
        if entry.isRunning && entry.endsAt > now {
            entries.append(FlowEntry.load(at: entry.endsAt))
        }
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

// Runs inside the widget process (iOS 17+): starts or pauses the countdown without opening the app.
struct ToggleTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "Lancer ou arrêter le Pomodoro"
    static var description = IntentDescription("Démarre ou met en pause le minuteur FlowPomodoro.")

    func perform() async throws -> some IntentResult {
        guard let d = FlowShared.defaults else { return .result() }
        let entry = FlowEntry.load()
        let nowMs = Date().timeIntervalSince1970 * 1000
        let center = UNUserNotificationCenter.current()

        if entry.finished {
            // Session already over: the app records it (fish, streak) when it opens.
            return .result()
        }
        if entry.isRunning {
            let left = max(0, Int(ceil(entry.endsAt.timeIntervalSinceNow)))
            d.set(false, forKey: "fp_isRunning")
            d.set(left, forKey: "fp_remainingSec")
            center.removePendingNotificationRequests(withIdentifiers: [FlowShared.notificationId])
        } else {
            let seconds = entry.remainingSeconds
            d.set(true, forKey: "fp_isRunning")
            d.set(nowMs + Double(seconds) * 1000, forKey: "fp_endsAtMs")
            let content = UNMutableNotificationContent()
            content.title = entry.isBreak ? "Pause terminée" : "Pomodoro terminé"
            content.body = entry.isBreak ? "On replonge ?" : "Ouvre FlowPomodoro pour accueillir ton poisson."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, seconds)), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: FlowShared.notificationId, content: content, trigger: trigger))
        }
        d.set(nowMs, forKey: "fp_timerChangedAtMs")
        return .result()
    }
}

// Piste D: dark water, rounded heavy type, Finley in the corner.
private let deepWater = LinearGradient(
    colors: [Color(red: 0.051, green: 0.071, blue: 0.098), Color(red: 0.106, green: 0.145, blue: 0.192)],
    startPoint: .top, endPoint: .bottom)
private let surfaceWater = LinearGradient(
    colors: [Color(red: 0.07, green: 0.20, blue: 0.22), Color(red: 0.106, green: 0.145, blue: 0.192)],
    startPoint: .top, endPoint: .bottom)
private let streakOrange = Color(red: 1, green: 0.54, blue: 0.24)
private let breakTeal = Color(red: 0.37, green: 0.92, blue: 0.83)

private func hex(_ v: UInt32) -> Color {
    Color(red: Double(v >> 16 & 0xff) / 255, green: Double(v >> 8 & 0xff) / 255, blue: Double(v & 0xff) / 255)
}

/// Finley seen from the front, same shapes and colours as the app (index.html FIN_POSES), simplified for small sizes.
struct FinleyMini: View {
    var species: String
    var happy = false

    private var palette: (main: Color, light: Color, dark: Color, feet: Color) {
        switch species {
        case "baleine": return (hex(0x23aa9d), hex(0x80dcd1), hex(0x15786f), hex(0xffc145))
        case "gris": return (hex(0x7d96ad), hex(0xbccbd8), hex(0x566d83), hex(0xff7a6b))
        default: return (hex(0x3d9be0), hex(0x8ccdf5), hex(0x2477b8), hex(0xff8a5c))
        }
    }

    var body: some View {
        GeometryReader { g in
            let u = g.size.width / 100
            let c = palette
            ZStack {
                Triangle().fill(c.main).frame(width: 22 * u, height: 22 * u).offset(x: 6 * u, y: -50 * u)
                HStack(spacing: 14 * u) {
                    Ellipse().fill(c.feet)
                    Ellipse().fill(c.feet)
                }.frame(width: 40 * u, height: 9 * u).offset(y: 46 * u)
                RoundedRectangle(cornerRadius: 30 * u, style: .continuous).fill(c.main)
                    .frame(width: 82 * u, height: 92 * u)
                Ellipse().fill(c.light).frame(width: 46 * u, height: 30 * u).offset(y: 24 * u)
                Capsule().fill(c.light).frame(width: 62 * u, height: 30 * u).offset(y: -12 * u)
                HStack(spacing: 6 * u) { eye(u); eye(u) }.offset(y: -12 * u)
                Capsule().fill(Color(red: 0.055, green: 0.133, blue: 0.2))
                    .frame(width: (happy ? 16 : 12) * u, height: (happy ? 8 : 4) * u).offset(y: 9 * u)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .aspectRatio(0.95, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func eye(_ u: CGFloat) -> some View {
        ZStack {
            Circle().fill(.white).frame(width: 22 * u, height: 22 * u)
            Circle().fill(Color(red: 0.055, green: 0.133, blue: 0.2)).frame(width: 11 * u, height: 11 * u).offset(y: 2 * u)
        }
    }
}

private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.minX + r.width * 0.2, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.9, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

private func clock(_ seconds: Int) -> String {
    String(format: "%02d:%02d", seconds / 60, seconds % 60)
}

// MARK: Streak widget

struct FlowStreakView: View {
    @Environment(\.widgetFamily) private var family
    var entry: FlowEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Text("\(entry.streak)").font(.title2.bold().monospacedDigit())
                    Text("jours").font(.caption2)
                }
            }
            .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("Série de \(entry.streak) j").font(.headline)
                Text("\(entry.focusToday) / \(entry.dailyGoal) min aujourd'hui").font(.caption)
            }
            .containerBackground(for: .widget) { Color.clear }
        default:
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text("Série").font(.system(.caption, design: .rounded).weight(.heavy)).foregroundStyle(.white.opacity(0.7))
                    Spacer(minLength: 0)
                    FinleyMini(species: entry.species, happy: entry.focusToday > 0).frame(width: 42)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.streak)")
                        .font(.system(size: 48, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(streakOrange)
                    Text(entry.streak > 1 ? "jours" : "jour").font(.system(.subheadline, design: .rounded).weight(.heavy)).foregroundStyle(streakOrange.opacity(0.85))
                }
                Spacer(minLength: 0)
                ProgressView(value: Double(min(entry.focusToday, entry.dailyGoal)), total: Double(entry.dailyGoal))
                    .tint(hex(0x3d9be0))
                Text("\(entry.focusToday) / \(entry.dailyGoal) min, \(entry.fishAlive) poissons")
                    .font(.caption2).foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .containerBackground(for: .widget) { deepWater }
        }
    }
}

struct FlowStreakWidget: Widget {
    let kind = "FlowSharkStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FlowProvider()) { entry in
            FlowStreakView(entry: entry)
        }
        .configurationDisplayName("Série")
        .description("Ta série de jours et ton objectif du jour.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}

// MARK: Timer widget

struct FlowTimerView: View {
    var entry: FlowEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text(entry.isBreak ? "Pause" : entry.activeCategory)
                    .font(.system(.caption, design: .rounded).weight(.heavy))
                    .foregroundStyle(entry.isBreak ? breakTeal : .white.opacity(0.75))
                Spacer(minLength: 0)
                FinleyMini(species: entry.species, happy: entry.isRunning).frame(width: 34)
            }
            Group {
                if entry.finished {
                    Text("Terminé")
                } else if entry.isRunning {
                    Text(timerInterval: entry.date...entry.endsAt, countsDown: true)
                } else {
                    Text(clock(entry.remainingSeconds))
                }
            }
            .font(.system(size: 38, weight: .heavy, design: .rounded).monospacedDigit())
            .foregroundStyle(.white)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            Spacer(minLength: 0)
            if entry.finished {
                Text("Ouvre l'app").font(.caption.bold()).foregroundStyle(.white.opacity(0.8))
            } else {
                Button(intent: ToggleTimerIntent()) {
                    Label(entry.isRunning ? "Arrêter" : "Lancer", systemImage: entry.isRunning ? "pause.fill" : "play.fill")
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(entry.isRunning ? streakOrange : (entry.isBreak ? breakTeal : hex(0x3d9be0)))
            }
        }
        .containerBackground(for: .widget) { entry.isBreak ? surfaceWater : deepWater }
    }
}

struct FlowTimerWidget: Widget {
    let kind = "FlowTimerControlWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FlowProvider()) { entry in
            FlowTimerView(entry: entry)
        }
        .configurationDisplayName("Minuteur")
        .description("Lance ou arrête le Pomodoro, le temps défile sur le widget.")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct FlowPomodoroWidgets: WidgetBundle {
    var body: some Widget {
        FlowStreakWidget()
        FlowTimerWidget()
    }
}
