import WidgetKit
import SwiftUI

struct JipJipUpWidgetEntry: TimelineEntry {
    let date: Date
    let xp: Int
    let level: Int
    let username: String
    let moodEmoji: String
}

struct JipJipUpWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> JipJipUpWidgetEntry {
        JipJipUpWidgetEntry(date: Date(), xp: 120, level: 3, username: "You", moodEmoji: "😊")
    }

    func getSnapshot(in context: Context, completion: @escaping (JipJipUpWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<JipJipUpWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func loadEntry() -> JipJipUpWidgetEntry {
        if let snapshot = WidgetDataStore.snapshot() {
            return JipJipUpWidgetEntry(
                date: Date(),
                xp: snapshot.xp,
                level: snapshot.level,
                username: snapshot.username,
                moodEmoji: snapshot.moodEmoji
            )
        } else {
            return JipJipUpWidgetEntry(
                date: Date(),
                xp: 0,
                level: 0,
                username: "You",
                moodEmoji: "⚡"
            )
        }
    }
}

struct JipJipUpWidgetEntryView: View {
    var entry: JipJipUpWidgetEntry

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.purple.opacity(0.9), .indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("JipJipUp")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                    Text(entry.moodEmoji)
                        .font(.title2)
                }

                Spacer()

                Text("\(entry.username)")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text("Level \(entry.level)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))

                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text("\(entry.xp)")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("XP")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .padding(12)
        }
    }
}

@main
struct JipJipUpWidget: Widget {
    let kind: String = "JipJipUpWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: JipJipUpWidgetProvider()) { entry in
            JipJipUpWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("JipJipUp Stats")
        .description("Quick glance at your current level, XP and vibe.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    JipJipUpWidget()
} timeline: {
    JipJipUpWidgetEntry(date: .now, xp: 120, level: 3, username: "You", moodEmoji: "😊")
}

