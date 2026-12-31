import SwiftUI
import WidgetKit

let violet = Color(red: 205/255, green: 234/255, blue: 58/255)
let coral = Color(red: 16/255, green: 16/255, blue: 16/255)

struct ZainEntry: TimelineEntry {
    let date: Date
    let city: String
    let next: Prayer
    let nextTime: Date
    let today: DayPrayerTimes
}

struct ZainProvider: TimelineProvider {
    func makeEntry(at date: Date) -> ZainEntry {
        let loc = SharedStore.savedLocation
        let calc = PrayerCalculator(latitude: loc.latitude, longitude: loc.longitude,
                                    method: SharedStore.savedMethod,
                                    madhab: SharedStore.savedMadhab,
                                    timeZone: SharedStore.savedTimeZone)
        let pair = calc.nextAndPrevious(at: date)
        return ZainEntry(date: date, city: loc.cityName, next: pair.next.0,
                         nextTime: pair.next.1, today: calc.times(on: date))
    }
    func placeholder(in context: Context) -> ZainEntry { makeEntry(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (ZainEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ZainEntry>) -> Void) {
        let now = Date()
        var entries = [makeEntry(at: now)]
        for offset in 1...6 {
            entries.append(makeEntry(at: now.addingTimeInterval(Double(offset) * 3600)))
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(6 * 3600))))
    }
}

func widgetTimeText(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "ar_EG")
    f.timeZone = SharedStore.savedTimeZone
    f.dateFormat = "h:mm a"
    return f.string(from: date)
}

struct PrayerWidgetView: View {
    var entry: ZainEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("الصلاة القادمة").font(.caption.bold()).foregroundColor(.white.opacity(0.85))
            Text(entry.next.name).font(.title.bold()).foregroundColor(.white)
            Text(widgetTimeText(entry.nextTime)).font(.headline).foregroundColor(.white)
            if family != .systemSmall {
                Text(entry.city).font(.caption).foregroundColor(.white.opacity(0.85))
                Text(entry.nextTime, style: .relative).font(.caption.bold()).foregroundColor(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [coral, Color(red: 29/255, green: 29/255, blue: 31/255)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

struct DhikrWidgetView: View {
    var entry: ZainEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("ذكر اليوم").font(.caption.bold()).foregroundColor(violet)
            Text("سبحان الله وبحمده").font(.headline.bold())
            Text("١٠٠ مرة").font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color(red: 244/255, green: 244/255, blue: 242/255) }
    }
}

struct TimesWidgetView: View {
    var entry: ZainEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("مواقيت اليوم — \(entry.city)").font(.caption.bold()).foregroundColor(violet)
            HStack(spacing: 6) {
                ForEach(entry.today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                    VStack(spacing: 2) {
                        Text(item.prayer.name).font(.caption2.bold())
                            .foregroundColor(item.prayer == entry.next ? coral : .secondary)
                        Text(widgetTimeText(item.time)).font(.caption.bold())
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color(red: 244/255, green: 244/255, blue: 242/255) }
    }
}

struct ZainPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainPrayerWidget", provider: ZainProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName("الصلاة القادمة")
        .description("الصلاة القادمة ووقتها في زين")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
struct ZainDhikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainDhikrWidget", provider: ZainProvider()) { entry in
            DhikrWidgetView(entry: entry)
        }
        .configurationDisplayName("ذكر اليوم")
        .description("ذكر اليوم من زين")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
struct ZainTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainTimesWidget", provider: ZainProvider()) { entry in
            TimesWidgetView(entry: entry)
        }
        .configurationDisplayName("مواقيت اليوم")
        .description("مواقيت الصلاة الخمس اليوم")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

@main
struct ZainWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ZainPrayerWidget()
        ZainDhikrWidget()
        ZainTimesWidget()
    }
}
