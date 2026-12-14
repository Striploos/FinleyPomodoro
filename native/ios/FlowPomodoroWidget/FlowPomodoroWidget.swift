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
}

struct FlowProvider: TimelineProvider {
    private let appGroup = "group.com.flowpomodoro.app"

    func placeholder(in context: Context) -> FlowEntry {
        FlowEntry(date: Date(), streak: 3, focusToday: 25, dailyGoal: 50, fishAlive: 8, fishDead: 0, sharkName: "Finley")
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
            sharkName: d?.string(forKey: "fp_sharkName") ?? "Finley"
        )
    }
}

struct FlowPomodoroWidgetEntryView: View {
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
        .widgetURL(URL(string: "flowpomodoro://focus?focus=start"))
    }
}

@main
struct FlowPomodoroWidget: Widget {
    let kind: String = "FlowPomodoroWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FlowProvider()) { entry in
            FlowPomodoroWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("FlowPomodoro")
        .description("Suivez votre série avec Finley et lancez un Pomodoro.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
