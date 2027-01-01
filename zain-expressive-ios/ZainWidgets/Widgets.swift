import SwiftUI
import WidgetKit

struct ZainEntry: TimelineEntry {
    let date: Date
    let city: String
    let next: Prayer
    let nextTime: Date
    let today: DayPrayerTimes
    let accent: Color
    let dhikr: (String, String)
}

struct ZainProvider: TimelineProvider {
    static let adhkar: [(String, String)] = [
        ("سبحان الله وبحمده", "١٠٠ مرة"),
        ("أستغفر الله وأتوب إليه", "١٠٠ مرة"),
        ("لا إله إلا الله وحده لا شريك له", "١٠ مرات"),
        ("اللهم صلِّ وسلم على نبينا محمد", "١٠ مرات"),
        ("حسبنا الله ونعم الوكيل", "٧ مرات"),
        ("رضيت بالله ربًا وبالإسلام دينًا", "٣ مرات"),
        ("بسم الله الذي لا يضر مع اسمه شيء", "٣ مرات"),
        ("سبحان الله", "٣٣ مرة"),
        ("الحمد لله", "٣٣ مرة"),
        ("الله أكبر", "٣٣ مرة"),
        ("يا حي يا قيوم برحمتك أستغيث", "مرة"),
        ("حسبي الله لا إله إلا هو", "٧ مرات"),
        ("اللهم إني أسألك العافية", "٣ مرات"),
        ("لا حول ولا قوة إلا بالله", "١٠ مرات")
    ]

    func makeEntry(at date: Date) -> ZainEntry {
        let loc = SharedStore.savedLocation
        let calc = PrayerCalculator(latitude: loc.latitude, longitude: loc.longitude,
                                    method: SharedStore.savedMethod,
                                    madhab: SharedStore.savedMadhab,
                                    timeZone: SharedStore.savedTimeZone,
                                    minuteAdjustment: SharedStore.savedMinuteAdjustment)
        let pair = calc.nextAndPrevious(at: date)
        let rgb = SharedStore.savedAccent
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = SharedStore.savedTimeZone
        let day = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        return ZainEntry(date: date, city: loc.cityName, next: pair.next.0,
                         nextTime: pair.next.1, today: calc.times(on: date),
                         accent: Color(red: rgb.0, green: rgb.1, blue: rgb.2),
                         dhikr: Self.adhkar[(day - 1) % Self.adhkar.count])
    }
    func placeholder(in context: Context) -> ZainEntry { makeEntry(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (ZainEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ZainEntry>) -> Void) {
        let now = Date()
        let loc = SharedStore.savedLocation
        let calc = PrayerCalculator(latitude: loc.latitude, longitude: loc.longitude,
                                    method: SharedStore.savedMethod,
                                    madhab: SharedStore.savedMadhab,
                                    timeZone: SharedStore.savedTimeZone,
                                    minuteAdjustment: SharedStore.savedMinuteAdjustment)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = SharedStore.savedTimeZone
        // Entries at every prayer boundary (today + tomorrow) and at
        // midnight, so "next prayer" flips the moment it passes —
        // never an hour late.
        var dates: [Date] = [now]
        for offset in 0...1 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            dates.append(cal.startOfDay(for: day))
            for item in calc.times(on: day).ordered where item.prayer.isPrayer {
                dates.append(item.time.addingTimeInterval(5))
            }
        }
        let future = Array(Set(dates.filter { $0 > now })).sorted()
        let entries = [makeEntry(at: now)] + future.prefix(11).map { makeEntry(at: $0) }
        let reload = future.dropFirst(11).first ?? now.addingTimeInterval(6 * 3600)
        completion(Timeline(entries: entries, policy: .after(reload)))
    }
}

private var widgetFormatters: [String: DateFormatter] = [:]
func widgetTimeText(_ date: Date) -> String {
    let tz = SharedStore.savedTimeZone
    if let f = widgetFormatters[tz.identifier] { return f.string(from: date) }
    let f = DateFormatter()
    f.locale = Locale(identifier: "ar_EG")
    f.timeZone = tz
    f.dateFormat = "h:mm a"
    widgetFormatters[tz.identifier] = f
    return f.string(from: date)
}

struct PrayerWidgetView: View {
    var entry: ZainEntry
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) var systemScheme
    var scheme: ColorScheme {
        switch SharedStore.savedAppearance {
        case "light": return .light
        case "dark": return .dark
        default: return systemScheme
        }
    }
    var body: some View {
        Group {
            if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 2) {
                    Text("صلاة \(entry.next.name)").font(.headline)
                    Text("\(widgetTimeText(entry.nextTime)) · \(entry.city)")
                        .font(.caption)
                }
            } else if family == .accessoryCircular {
                VStack(spacing: 1) {
                    Image(systemName: entry.next.systemImage)
                    Text(entry.next.name).font(.caption2.bold())
                }
            } else if family == .accessoryInline {
                Text("صلاة \(entry.next.name) \(widgetTimeText(entry.nextTime))")
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("الصلاة القادمة").font(.caption.bold())
                        .foregroundColor(entry.accent)
                    Text(entry.next.name).font(.title.bold())
                        .foregroundColor(scheme == .dark ? .white : Color(red: 13/255, green: 13/255, blue: 13/255))
                    Text(widgetTimeText(entry.nextTime)).font(.headline)
                        .foregroundColor(scheme == .dark ? .white : Color(red: 13/255, green: 13/255, blue: 13/255))
                    if family != .systemSmall {
                        Text(entry.city).font(.caption)
                            .foregroundColor(scheme == .dark ? .white.opacity(0.8) : Color(red: 111/255, green: 111/255, blue: 106/255))
                        Text(entry.nextTime, style: .relative)
                            .font(.caption.bold()).foregroundColor(entry.accent)
                    }
                    if family == .systemLarge {
                        ForEach(entry.today.ordered.filter { $0.prayer.isPrayer },
                                id: \.prayer) { item in
                            HStack {
                                Text(item.prayer.name).font(.subheadline.bold())
                                    .foregroundColor(item.prayer == entry.next
                                                     ? entry.accent
                                                     : scheme == .dark ? .white.opacity(0.75)
                                                     : Color(red: 111/255, green: 111/255, blue: 106/255))
                                Spacer()
                                Text(widgetTimeText(item.time))
                                    .font(.subheadline.bold())
                                    .foregroundColor(scheme == .dark ? .white : Color(red: 13/255, green: 13/255, blue: 13/255))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(URL(string: "zain://times"))
        .containerBackground(for: .widget) {
            LinearGradient(colors: scheme == .dark
                ? [Color(red: 16/255, green: 16/255, blue: 16/255),
                   Color(red: 29/255, green: 29/255, blue: 31/255)]
                : [Color(red: 244/255, green: 244/255, blue: 242/255),
                   Color.white],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

struct DhikrWidgetView: View {
    var entry: ZainEntry
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) var systemScheme
    var scheme: ColorScheme {
        switch SharedStore.savedAppearance {
        case "light": return .light
        case "dark": return .dark
        default: return systemScheme
        }
    }
    var titleColor: Color {
        scheme == .dark ? entry.accent
            : Color(red: SharedStore.savedAccent.0 * 0.52,
                    green: SharedStore.savedAccent.1 * 0.52,
                    blue: SharedStore.savedAccent.2 * 0.52)
    }
    var body: some View {
        Group {
            if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ذكر اليوم").font(.caption.bold())
                    Text(entry.dhikr.0).font(.subheadline.bold()).lineLimit(2)
                }
            } else if family == .accessoryInline {
                Text(entry.dhikr.0)
            } else if family == .accessoryCircular {
                VStack(spacing: 1) {
                    Image(systemName: "book.fill")
                    Text("ذكر اليوم").font(.caption2.bold())
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ذكر اليوم").font(.caption.bold()).foregroundColor(titleColor)
                    Text(entry.dhikr.0).font(.headline.bold())
                        .foregroundColor(scheme == .dark ? .white : Color(red: 13/255, green: 13/255, blue: 13/255))
                        .lineLimit(3)
                    Text(entry.dhikr.1).font(.caption)
                        .foregroundColor(scheme == .dark ? .white.opacity(0.7)
                                         : Color(red: 111/255, green: 111/255, blue: 106/255))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(URL(string: "zain://adhkar"))
        .containerBackground(for: .widget) {
            scheme == .dark ? Color(red: 29/255, green: 29/255, blue: 31/255)
                            : Color(red: 244/255, green: 244/255, blue: 242/255)
        }
    }
}

struct TimesWidgetView: View {
    var entry: ZainEntry
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) var systemScheme
    var scheme: ColorScheme {
        switch SharedStore.savedAppearance {
        case "light": return .light
        case "dark": return .dark
        default: return systemScheme
        }
    }
    var ink: Color {
        scheme == .dark ? .white : Color(red: 13/255, green: 13/255, blue: 13/255)
    }
    var muted: Color {
        scheme == .dark ? .white.opacity(0.7)
                        : Color(red: 111/255, green: 111/255, blue: 106/255)
    }
    var titleColor: Color {
        scheme == .dark ? entry.accent
            : Color(red: SharedStore.savedAccent.0 * 0.52,
                    green: SharedStore.savedAccent.1 * 0.52,
                    blue: SharedStore.savedAccent.2 * 0.52)
    }
    var body: some View {
        Group {
            if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 2) {
                    Text("مواقيت اليوم — \(entry.city)").font(.caption.bold())
                    Text(entry.today.ordered.filter { $0.prayer.isPrayer }
                        .map { "\($0.prayer.name) \(widgetTimeText($0.time))" }
                        .joined(separator: " · "))
                        .font(.caption2).lineLimit(2).minimumScaleFactor(0.7)
                }
            } else if family == .accessoryInline {
                Text("صلاة \(entry.next.name) \(widgetTimeText(entry.nextTime))")
            } else if family == .accessoryCircular {
                VStack(spacing: 1) {
                    Image(systemName: entry.next.systemImage)
                    Text(entry.next.name).font(.caption2.bold())
                }
            } else if family == .systemSmall {
                VStack(alignment: .leading, spacing: 4) {
                    Text("مواقيت اليوم").font(.caption.bold()).foregroundColor(titleColor)
                    ForEach(entry.today.ordered.filter { $0.prayer.isPrayer },
                            id: \.prayer) { item in
                        HStack {
                            Text(item.prayer.name).font(.caption.bold())
                                .foregroundColor(item.prayer == entry.next ? titleColor : muted)
                            Spacer()
                            Text(widgetTimeText(item.time)).font(.caption.bold())
                                .foregroundColor(ink)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("مواقيت اليوم — \(entry.city)")
                        .font(.caption.bold()).foregroundColor(titleColor)
                    HStack(spacing: 6) {
                        ForEach(entry.today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                            VStack(spacing: 2) {
                                Text(item.prayer.name).font(.caption2.bold())
                                    .foregroundColor(item.prayer == entry.next ? titleColor : muted)
                                Text(widgetTimeText(item.time)).font(.caption.bold())
                                    .foregroundColor(ink)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(URL(string: "zain://times"))
        .containerBackground(for: .widget) {
            scheme == .dark ? Color(red: 29/255, green: 29/255, blue: 31/255)
                            : Color(red: 244/255, green: 244/255, blue: 242/255)
        }
    }
}

struct ZainPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainPrayerWidget", provider: ZainProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName("الصلاة القادمة")
        .description("الصلاة القادمة ووقتها في زين")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
struct ZainDhikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainDhikrWidget", provider: ZainProvider()) { entry in
            DhikrWidgetView(entry: entry)
        }
        .configurationDisplayName("ذكر اليوم")
        .description("ذكر اليوم من زين")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
struct ZainTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainTimesWidget", provider: ZainProvider()) { entry in
            TimesWidgetView(entry: entry)
        }
        .configurationDisplayName("مواقيت اليوم")
        .description("مواقيت الصلاة الخمس اليوم")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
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
