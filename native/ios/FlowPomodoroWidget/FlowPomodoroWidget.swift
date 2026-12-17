import WidgetKit
import SwiftUI
import UIKit
import AppIntents
import ActivityKit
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
    var theme: String = "ocean"
    var lastFocusDate: String = ""

    /// Finley smiles once today's Pomodoro is done (or one is running), and is sad until then.
    var doneToday: Bool {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return lastFocusDate == f.string(from: date)
    }
    var finleyHappy: Bool { doneToday || isRunning }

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
            remainingSeconds: stored > 0 ? stored : max(1, planned) * 60,
            theme: d?.string(forKey: "fp_theme") ?? "ocean",
            lastFocusDate: d?.string(forKey: "fp_lastFocusDate") ?? ""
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
        // At midnight a new day starts with nothing done: Finley turns sad again.
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(86400)
        entries.append(FlowEntry.load(at: midnight))
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

// Runs inside the widget process (iOS 17+): starts or pauses the countdown without opening the app.
struct ToggleTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "Lancer ou arrêter le Pomodoro"
    static var description = IntentDescription("Démarre ou met en pause le minuteur Finley Pomodoro.")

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
            content.body = entry.isBreak ? "On replonge ?" : "Ouvre Finley Pomodoro pour accueillir ton poisson."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, seconds)), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: FlowShared.notificationId, content: content, trigger: trigger))
        }
        d.set(nowMs, forKey: "fp_timerChangedAtMs")
        return .result()
    }
}

private func hex(_ v: UInt32) -> Color {
    Color(red: Double(v >> 16 & 0xff) / 255, green: Double(v >> 8 & 0xff) / 255, blue: Double(v & 0xff) / 255)
}

private let streakOrange = hex(0xff9a3d)
private let breakMint = hex(0x5eead4)

/// The widget wears the app's theme (Océan, Abysses, Corail, Lagon); the break is always the sunlit teal.
struct FlowPalette {
    let bg: Color, bg2: Color, text: Color, muted: Color, accent: Color, chip: Color, onAccent: Color

    static func of(_ entry: FlowEntry) -> FlowPalette {
        if entry.isBreak {
            return FlowPalette(bg: hex(0x1d5961), bg2: hex(0x2b7f84), text: .white, muted: .white.opacity(0.8), accent: breakMint, chip: breakMint, onAccent: hex(0x062b2a))
        }
        switch entry.theme {
        case "abyss": return FlowPalette(bg: hex(0x0b1226), bg2: hex(0x0f172a), text: .white, muted: .white.opacity(0.7), accent: hex(0x60a5fa), chip: .white.opacity(0.16), onAccent: hex(0x04122b))
        case "coral": return FlowPalette(bg: hex(0x1d1027), bg2: hex(0x261336), text: .white, muted: .white.opacity(0.7), accent: hex(0xfb7185), chip: .white.opacity(0.16), onAccent: hex(0x2a0712))
        case "light": return FlowPalette(bg: hex(0xd9f4f1), bg2: hex(0xb3e8e3), text: hex(0x0f172a), muted: hex(0x0f172a).opacity(0.62), accent: hex(0x0e7490), chip: hex(0x0f172a).opacity(0.1), onAccent: .white)
        default: return FlowPalette(bg: hex(0x161e28), bg2: hex(0x1c2632), text: .white, muted: .white.opacity(0.7), accent: hex(0x4aa3df), chip: .white.opacity(0.18), onAccent: hex(0x06223a))
        }
    }

    var background: LinearGradient { LinearGradient(colors: [bg, bg2], startPoint: .top, endPoint: .bottom) }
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
        // The app's own drawing, kept in colour even when iOS tints or clears the widget
        if let img = UIImage(named: "fp_finley_\(species)_\(happy ? "happy" : "sad")") {
            if #available(iOS 18.0, *) {
                Image(uiImage: img).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFit().accessibilityHidden(true)
            } else {
                Image(uiImage: img).resizable().scaledToFit().accessibilityHidden(true)
            }
        } else {
            shapes
        }
    }

    private var shapes: some View {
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
                if happy {
                    Capsule().fill(Color(red: 0.055, green: 0.133, blue: 0.2)).frame(width: 16 * u, height: 8 * u).offset(y: 9 * u)
                } else {
                    // frown and a tear
                    Frown().stroke(Color(red: 0.055, green: 0.133, blue: 0.2), style: StrokeStyle(lineWidth: 3.5 * u, lineCap: .round))
                        .frame(width: 16 * u, height: 6 * u).offset(y: 11 * u)
                    Capsule().fill(hex(0x5ab4ff)).frame(width: 5 * u, height: 12 * u).offset(x: -14 * u, y: 4 * u)
                }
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

private struct Frown: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height))
        return p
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

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

/// Live countdown while running, the frozen time otherwise.
struct TimeLeft: View {
    var entry: FlowEntry
    var body: some View {
        if entry.finished {
            Text("00:00")
        } else if entry.isRunning {
            Text(timerInterval: entry.date...entry.endsAt, countsDown: true)
        } else {
            Text(clock(entry.remainingSeconds))
        }
    }
}

/// "Arrêter" on a grey pill while it runs, "Lancer" on the accent otherwise; the app opens once a session is over.
struct TimerButton: View {
    @Environment(\.widgetRenderingMode) private var mode
    var entry: FlowEntry
    var label: String? = nil
    var body: some View {
        let p = FlowPalette.of(entry)
        if entry.finished {
            Link(destination: URL(string: "com.flowpomodoro.app://open")!) {
                pill("Ouvrir", bg: p.accent, fg: p.onAccent)
            }
        } else {
            Button(intent: ToggleTimerIntent()) {
                if entry.isRunning { pill("Arrêter", bg: p.chip, fg: p.text) }
                else { pill(label ?? "Lancer", bg: p.accent, fg: p.onAccent) }
            }
            .buttonStyle(.plain)
        }
    }

    // Tinted / clear widgets draw everything in one colour: a filled pill would swallow its label,
    // so there the pill is a faint glass and the label keeps the full tint.
    @ViewBuilder private func pill(_ t: String, bg: Color, fg: Color) -> some View {
        if mode == .fullColor {
            Text(t).font(rounded(15)).foregroundStyle(fg)
                .frame(maxWidth: .infinity).frame(height: 38)
                .background(Capsule().fill(bg))
        } else {
            Text(t).font(rounded(15)).widgetAccentable()
                .frame(maxWidth: .infinity).frame(height: 38)
                .background(Capsule().fill(.white.opacity(0.18)))
        }
    }
}

// MARK: Streak widget

struct FlowStreakView: View {
    @Environment(\.widgetFamily) private var family
    var entry: FlowEntry

    var body: some View {
        let p = FlowPalette.of(FlowEntry.withoutBreak(entry))
        switch family {
        case .accessoryCircular:
            Gauge(value: Double(min(entry.focusToday, entry.dailyGoal)), in: 0...Double(entry.dailyGoal)) {
                Image(systemName: "flame.fill")
            } currentValueLabel: {
                VStack(spacing: 0) {
                    Image(systemName: "flame.fill").font(.system(size: 11))
                    Text("\(entry.streak)").font(rounded(17))
                }
            }
            .gaugeStyle(.accessoryCircularCapacity)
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
                    FinleyMini(species: entry.species, happy: entry.finleyHappy).frame(width: 46)
                    Spacer(minLength: 0)
                    Image(systemName: "flame.fill").font(.system(size: 14)).foregroundStyle(streakOrange)
                }
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(entry.streak)").font(rounded(38).monospacedDigit()).foregroundStyle(p.text)
                    Text(entry.streak > 1 ? "jours" : "jour").font(rounded(15)).foregroundStyle(p.text)
                }
                ProgressView(value: Double(min(entry.focusToday, entry.dailyGoal)), total: Double(entry.dailyGoal))
                    .tint(p.accent)
                Text("\(entry.focusToday) / \(entry.dailyGoal) min, \(entry.fishAlive) poissons")
                    .font(rounded(11, .bold)).foregroundStyle(p.muted)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .containerBackground(for: .widget) { p.background }
        }
    }
}

extension FlowEntry {
    /// The streak card keeps the theme even during a break.
    static func withoutBreak(_ e: FlowEntry) -> FlowEntry {
        FlowEntry(date: e.date, streak: e.streak, focusToday: e.focusToday, dailyGoal: e.dailyGoal, fishAlive: e.fishAlive,
                  sharkName: e.sharkName, species: e.species, activeCategory: e.activeCategory, plannedMinutes: e.plannedMinutes,
                  isRunning: e.isRunning, isBreak: false, endsAt: e.endsAt, remainingSeconds: e.remainingSeconds, theme: e.theme,
                  lastFocusDate: e.lastFocusDate)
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
    @Environment(\.widgetFamily) private var family
    var entry: FlowEntry

    private var title: String { entry.isBreak ? "Pause" : entry.activeCategory }

    var body: some View {
        let p = FlowPalette.of(entry)
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.isRunning ? "\(title), \(entry.sharkName) nage" : title).font(rounded(13, .bold)).lineLimit(1)
                TimeLeft(entry: entry).font(rounded(26).monospacedDigit()).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { Color.clear }
        case .systemMedium:
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.isRunning ? "\(title) en cours" : title).font(rounded(13, .bold)).foregroundStyle(p.muted)
                    TimeLeft(entry: entry).font(rounded(46).monospacedDigit()).foregroundStyle(p.text)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    TimerButton(entry: entry, label: "Lancer \(title)").frame(maxWidth: 140)
                }
                Spacer(minLength: 0)
                VStack(spacing: 8) {
                    FinleyMini(species: entry.species, happy: entry.finleyHappy).frame(width: 64)
                    Label("\(entry.streak)", systemImage: "flame.fill").font(rounded(14)).foregroundStyle(streakOrange)
                }
            }
            .containerBackground(for: .widget) { p.background }
        default:
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text(title).font(rounded(13, .bold)).foregroundStyle(p.text)
                    Spacer(minLength: 0)
                    if !entry.isBreak { FinleyMini(species: entry.species, happy: entry.finleyHappy).frame(width: 24) }
                }
                Spacer(minLength: 0)
                TimeLeft(entry: entry).font(rounded(40).monospacedDigit()).foregroundStyle(p.text)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                TimerButton(entry: entry)
            }
            .containerBackground(for: .widget) { p.background }
        }
    }
}

struct FlowTimerWidget: Widget {
    let kind = "FlowTimerControlWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FlowProvider()) { entry in
            FlowTimerView(entry: entry)
        }
        .configurationDisplayName("Minuteur")
        .description("Un appui lance ou arrête le Pomodoro, le temps défile sur le widget.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

// MARK: Live Activity (lock screen, Dynamic Island, StandBy)

struct FlowLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FlowTimerAttributes.self) { ctx in
            let s = ctx.state
            HStack(spacing: 14) {
                FinleyMini(species: ctx.attributes.species, happy: s.isRunning).frame(width: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.isRunning ? "\(s.label), Finley nage" : "\(s.label) en pause").font(rounded(14, .bold)).foregroundStyle(.white.opacity(0.75))
                    LiveTime(state: s).font(rounded(40).monospacedDigit()).foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .activityBackgroundTint(s.isBreak ? hex(0x1d5961) : hex(0x161e28))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            let s = ctx.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    FinleyMini(species: ctx.attributes.species, happy: s.isRunning).frame(width: 44).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    LiveTime(state: s).font(rounded(30).monospacedDigit()).frame(maxWidth: 120, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(s.isRunning ? "\(s.label), Finley nage avec toi" : "\(s.label) en pause").font(rounded(14, .bold)).foregroundStyle(.secondary)
                }
            } compactLeading: {
                FinleyMini(species: ctx.attributes.species, happy: s.isRunning).frame(width: 20)
            } compactTrailing: {
                LiveTime(state: s).font(rounded(14).monospacedDigit()).frame(maxWidth: 52)
            } minimal: {
                LiveTime(state: s).font(rounded(11).monospacedDigit()).frame(maxWidth: 34)
            }
        }
    }
}

struct LiveTime: View {
    var state: FlowTimerAttributes.ContentState
    var body: some View {
        if state.isRunning && state.endsAt > Date() {
            Text(timerInterval: Date()...state.endsAt, countsDown: true).multilineTextAlignment(.trailing)
        } else {
            Text(clock(state.remaining))
        }
    }
}

@main
struct FlowPomodoroWidgets: WidgetBundle {
    var body: some Widget {
        FlowStreakWidget()
        FlowTimerWidget()
        FlowLiveActivityWidget()
    }
}
