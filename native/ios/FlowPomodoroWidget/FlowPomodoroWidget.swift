import WidgetKit
import SwiftUI

struct FlowEntry: TimelineEntry {
    let date: Date
    let streak: Int
    let focusToday: Int
    let dailyGoal: Int
    let fishAlive: Int
    let fishDead: Int
    let sharkName: String
    let activeCategory: String
    let plannedMinutes: Int
    let isRunning: Bool
}

struct FlowProvider: TimelineProvider {
    private let appGroup = "group.com.flowpomodoro.app"

    func placeholder(in context: Context) -> FlowEntry {
        FlowEntry(date: Date(), streak: 3, focusToday: 25, dailyGoal: 50, fishAlive: 8, fishDead: 0, sharkName: "Finley", activeCategory: "Focus", plannedMinutes: 25, isRunning: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (FlowEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FlowEntry>) -> Void) {
        let entry = loadEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> FlowEntry {
        let d = UserDefaults(suiteName: appGroup)
        return FlowEntry(
            date: Date(),
            streak: d?.integer(forKey: "fp_streak") ?? 0,
            focusToday: d?.integer(forKey: "fp_focusToday") ?? 0,
            dailyGoal: max(1, d?.integer(forKey: "fp_dailyGoal") ?? 50),
            fishAlive: d?.integer(forKey: "fp_fishAlive") ?? 0,
            fishDead: d?.integer(forKey: "fp_fishDead") ?? 0,
            sharkName: d?.string(forKey: "fp_sharkName") ?? "Finley",
            activeCategory: d?.string(forKey: "fp_activeCategory") ?? "Focus",
            plannedMinutes: max(1, d?.integer(forKey: "fp_plannedMinutes") ?? 25),
            isRunning: d?.bool(forKey: "fp_isRunning") ?? false
        )
    }
}

struct FlowSharkStreakView: View {
    var entry: FlowProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("🦈 \(entry.sharkName)")
                    .font(.caption.bold())
                    .foregroundColor(.cyan)
                Spacer()
                Text("🔥 \(entry.streak)j")
                    .font(.caption.bold())
                    .foregroundColor(.orange)
            }
            Text("\(entry.focusToday) / \(entry.dailyGoal) min")
                .font(.headline.bold())
                .foregroundColor(.white)
            HStack(spacing: 10) {
                Text("🐠 \(entry.fishAlive)")
                Text("💀 \(entry.fishDead)")
            }
            .font(.caption2)
            .foregroundColor(.white.opacity(0.85))
        }
        .padding()
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.03, green: 0.11, blue: 0.18), Color(red: 0.05, green: 0.25, blue: 0.38)], startPoint: .top, endPoint: .bottom)
        }
        .widgetURL(URL(string: "flowpomodoro://streak"))
    }
}

struct FlowTimerControlView: View {
    var entry: FlowProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.activeCategory.capitalized)
                    .font(.caption.bold())
                    .foregroundColor(.cyan)
                Spacer()
                Text("⏱️")
            }
            Text("\(entry.plannedMinutes):00")
                .font(.title2.bold().monospacedDigit())
                .foregroundColor(.white)
            Link(destination: URL(string: "flowpomodoro://focus?action=toggle")!) {
                Text(entry.isRunning ? "⏸ Arrêter" : "▶ Lancer")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(entry.isRunning ? Color.red.opacity(0.85) : Color.cyan)
                    .foregroundColor(entry.isRunning ? .white : .black)
                    .cornerRadius(12)
            }
        }
        .padding()
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.04, green: 0.16, blue: 0.26), Color(red: 0.02, green: 0.09, blue: 0.16)], startPoint: .top, endPoint: .bottom)
        }
    }
}

struct FlowSharkStreakWidget: Widget {
    let kind: String = "FlowSharkStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FlowProvider()) { entry in
            FlowSharkStreakView(entry: entry)
        }
        .configurationDisplayName("Série & Requin Finley")
        .description("Suivez votre série quotidienne et votre aquarium avec Finley.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct FlowTimerControlWidget: Widget {
    let kind: String = "FlowTimerControlWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FlowProvider()) { entry in
            FlowTimerControlView(entry: entry)
        }
        .configurationDisplayName("Contrôle Pomodoro")
        .description("Lancez ou arrêtez votre session Pomodoro avec le temps affiché.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct FlowPomodoroWidgets: WidgetBundle {
    var body: some Widget {
        FlowSharkStreakWidget()
        FlowTimerControlWidget()
    }
}
