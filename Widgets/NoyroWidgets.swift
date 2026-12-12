import WidgetKit
import SwiftUI

@main
struct NoyroWidgets: WidgetBundle {
    var body: some Widget {
        NowWidget()
        DayWidget()
        TimerWidget()
    }
}

struct Entry: TimelineEntry {
    var date: Date
    var data: WidgetSnapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        let today = Calendar.current.startOfDay(for: .now)
        let plan = Plan(items: ["Wasser trinken", "Spaziergang", "Einkaufen"].map { NoyroItem(title: $0, day: today) })
        return Entry(date: .now, data: WidgetSnapshot(plan: plan))
    }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : Entry(date: .now, data: .read()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date()
        let data = WidgetSnapshot.read(at: now)
        let tomorrow = Calendar.current.startOfDay(for: now).shifted(1)
        var dates = [now] + (0..<7).map { tomorrow.shifted($0) }
        if let end = data.session?.end, end > now { dates.append(end) }
        let entries = dates.sorted().map { Entry(date: $0, data: data.projected(to: $0)) }
        // The protected App Group file may be unavailable while iOS is locked.
        // Retry before midnight rather than keeping an empty timeline all day.
        let readable = WidgetSnapshot.sharedFile.map { FileManager.default.isReadableFile(atPath: $0.path) } ?? false
        let reload = readable ? tomorrow : min(tomorrow, now.addingTimeInterval(30 * 60))
        completion(Timeline(entries: entries, policy: .after(reload)))
    }
}

private struct WidgetHeader: View {
    let title: String
    let data: WidgetSnapshot
    var body: some View {
        HStack {
            Text(title).font(.caption.bold()).tracking(1).textCase(.uppercase)
            Spacer()
            Orbit(size: 22, completed: data.rows.filter(\.done).count).widgetAccentable()
        }
    }
}

struct NowWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NoyroNow", provider: Provider()) { entry in
            let row = entry.data.rows.first { !$0.done }
            VStack(alignment: .leading) {
                WidgetHeader(title: "Jetzt", data: entry.data)
                Spacer()
                Text(row?.title ?? "Heute ist frei.").font(.headline).lineLimit(3).privacySensitive()
                Spacer()
                HStack {
                    Text(row.map { $0.time?.dateText("HH:mm") ?? "\($0.minutes) Min" } ?? "Erfassen").font(.caption)
                    Spacer()
                    Image(systemName: row == nil ? "plus" : "play.fill").font(.caption.bold())
                }
            }.foregroundStyle(Color.ink).containerBackground(Color.canvas, for: .widget)
                .widgetURL(URL(string: row.map { "noyro://focus/\($0.id)" } ?? "noyro://capture"))
        }
        .configurationDisplayName("Jetzt").description("Nur die nächste Aufgabe.").supportedFamilies([.systemSmall])
    }
}

struct DayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NoyroDay", provider: Provider()) { entry in
            VStack(alignment: .leading, spacing: 6) {
                WidgetHeader(title: "Heute", data: entry.data)
                ForEach(entry.data.rows) { row in
                    if let url = URL(string: "noyro://item/\(row.id)") {
                        Link(destination: url) {
                            HStack {
                                Image(systemName: row.done ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(row.done ? Color.done : Color.muted)
                                Text(row.title).font(.subheadline.weight(.medium)).lineLimit(1).strikethrough(row.done)
                                    .privacySensitive()
                                Spacer()
                                Text(row.time?.dateText("HH:mm") ?? "\(row.minutes) Min").font(.caption).foregroundStyle(Color.muted)
                            }.frame(maxHeight: .infinity)
                        }
                    }
                }
                if entry.data.rows.count < 3, let url = URL(string: "noyro://capture") {
                    Link(destination: url) {
                        Label("Gedanke festhalten", systemImage: "plus").font(.subheadline)
                            .frame(maxHeight: .infinity)
                    }
                }
            }.foregroundStyle(Color.ink).containerBackground(Color.canvas, for: .widget)
                .widgetURL(URL(string: "noyro://today"))
        }
        .configurationDisplayName("Deine drei Dinge").description("Dein Tag auf einen Blick.").supportedFamilies([.systemMedium])
    }
}

struct TimerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NoyroFocus", provider: Provider()) { entry in
            VStack(alignment: .leading) {
                HStack {
                    Image(systemName: "timer").foregroundStyle(Color.signal).widgetAccentable()
                    Spacer()
                    Text("FOKUS").font(.caption.bold()).tracking(1)
                }
                Spacer()
                Group {
                    if let s = entry.data.session {
                        if let end = s.end, end > entry.date {
                            Text(timerInterval: entry.date...end, countsDown: true)
                        } else if s.end == nil {
                            let seconds = Int(ceil(s.pausedSeconds))
                            Text(String(format: "%02d:%02d", seconds/60, seconds%60))
                        } else { Text("Fertig") }
                    } else { Image(systemName: "play.fill") }
                }.font(.largeTitle.bold().monospacedDigit()).minimumScaleFactor(0.65)
                Text(entry.data.focusTitle ?? (entry.data.session == nil ? "Fokus starten" : "Freier Fokus"))
                    .font(.caption).lineLimit(2).privacySensitive()
            }.foregroundStyle(.white).containerBackground(Color.coal, for: .widget)
                .widgetURL(URL(string: "noyro://focus"))
        }
        .configurationDisplayName("Fokus").description("Deine verbleibende Zeit.").supportedFamilies([.systemSmall])
    }
}
