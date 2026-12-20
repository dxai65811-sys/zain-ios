import SwiftUI
import WidgetKit

struct PrayerEntry: TimelineEntry {
    let date: Date
    let cityName: String
    let nextPrayer: Prayer
    let nextTime: Date
    let today: DayPrayerTimes
}

struct PrayerTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        makeEntry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        var entries: [PrayerEntry] = [makeEntry(at: now)]

        // تحديث عند كل صلاة قادمة خلال اليومين التاليين.
        let calculator = makeCalculator()
        for dayOffset in 0...1 {
            guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            for (_, time) in calculator.times(on: day).ordered where time > now {
                entries.append(makeEntry(at: time.addingTimeInterval(60)))
            }
        }
        entries.sort { $0.date < $1.date }

        let refresh = Calendar.current.date(byAdding: .hour, value: 6, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private func makeCalculator() -> PrayerCalculator {
        let location = SharedStore.savedLocation
        return PrayerCalculator(
            latitude: location.latitude,
            longitude: location.longitude,
            method: SharedStore.savedMethod,
            madhab: SharedStore.savedMadhab
        )
    }

    private func makeEntry(at date: Date) -> PrayerEntry {
        let calculator = makeCalculator()
        let (next, _) = calculator.nextAndPrevious(at: date)
        return PrayerEntry(
            date: date,
            cityName: SharedStore.savedLocation.cityName,
            nextPrayer: next.0,
            nextTime: next.1,
            today: calculator.times(on: date)
        )
    }
}

struct ZainWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    private let gold = Color(red: 0.85, green: 0.68, blue: 0.35)

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                VStack(spacing: 1) {
                    Image(systemName: entry.nextPrayer.systemImage)
                    Text(entry.nextPrayer.name)
                        .font(.caption2.bold())
                    Text(entry.nextTime, style: .time)
                        .font(.caption2)
                }
            case .accessoryRectangular:
                HStack(spacing: 8) {
                    Image(systemName: entry.nextPrayer.systemImage)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("الصلاة القادمة: \(entry.nextPrayer.name)")
                            .font(.headline)
                        Text(entry.nextTime, style: .timer)
                            .font(.subheadline)
                            .monospacedDigit()
                    }
                    Spacer()
                }
            case .systemMedium:
                mediumView
            default:
                smallView
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.14, blue: 0.12),
                    Color(red: 0.03, green: 0.25, blue: 0.20)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("زيـن", systemImage: "moon.stars.fill")
                    .font(.caption.bold())
                    .foregroundStyle(gold)
                Spacer()
                Text(entry.cityName)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Text("الصلاة القادمة")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
            Text(entry.nextPrayer.name)
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            HStack {
                Text(entry.nextTime.timeText)
                    .font(.subheadline.bold())
                    .foregroundStyle(gold)
                Text("• متبقي")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                Text(entry.nextTime, style: .timer)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var mediumView: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Label("زيـن — \(entry.cityName)", systemImage: "moon.stars.fill")
                    .font(.caption.bold())
                    .foregroundStyle(gold)
                Text(entry.nextPrayer.name)
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text(entry.nextTime.timeText)
                    .font(.headline)
                    .foregroundStyle(gold)
                HStack(spacing: 4) {
                    Text("متبقي")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                    Text(entry.nextTime, style: .timer)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
            }

            Divider().overlay(Color.white.opacity(0.2))

            VStack(alignment: .leading, spacing: 5) {
                ForEach(entry.today.ordered, id: \.prayer) { item in
                    HStack {
                        Image(systemName: item.prayer.systemImage)
                            .font(.caption)
                            .frame(width: 18)
                        Text(item.prayer.name)
                            .font(.caption.weight(item.prayer == entry.nextPrayer ? .bold : .regular))
                        Spacer()
                        Text(item.time.timeText)
                            .font(.caption)
                            .monospacedDigit()
                    }
                    .foregroundStyle(item.prayer == entry.nextPrayer ? gold : .white.opacity(0.85))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct ZainPrayerWidget: Widget {
    let kind = "ZainPrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerTimelineProvider()) { entry in
            ZainWidgetView(entry: entry)
        }
        .configurationDisplayName("مواقيت الصلاة — زيـن")
        .description("الصلاة القادمة والعدّاد التنازلي على شاشتك الرئيسية.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryCircular, .accessoryRectangular
        ])
    }
}

@main
struct ZainWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ZainPrayerWidget()
        ZainDhikrWidget()
        ZainHijriWidget()
    }
}

extension Date {
    var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_EG")
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: self)
    }
}

// MARK: - ويدجت الأذكار

struct DhikrEntry: TimelineEntry {
    let date: Date
    let text: String
    let title: String
}

struct DhikrProvider: TimelineProvider {
    private let adhkar = [
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
        "لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ",
        "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
        "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
        "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
        "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ"
    ]

    func placeholder(in context: Context) -> DhikrEntry { makeEntry(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (DhikrEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DhikrEntry>) -> Void) {
        let now = Date()
        var entries: [DhikrEntry] = []
        for hour in 0..<12 {
            if let date = Calendar.current.date(byAdding: .hour, value: hour, to: now) {
                entries.append(makeEntry(at: date))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func makeEntry(at date: Date) -> DhikrEntry {
        let hour = Calendar.current.component(.hour, from: date)
        let isMorning = hour >= 4 && hour < 16
        return DhikrEntry(
            date: date,
            text: adhkar[hour % adhkar.count],
            title: isMorning ? "أذكار الصباح" : "أذكار المساء"
        )
    }
}

struct DhikrWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DhikrEntry
    private let gold = Color(red: 0.85, green: 0.68, blue: 0.35)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(entry.title, systemImage: "book.fill")
                .font(.caption.bold()).foregroundStyle(gold)
            Spacer()
            Text(entry.text)
                .font(.system(size: family == .systemMedium ? 24 : 19, weight: .bold, design: .serif))
                .foregroundStyle(.white)
                .lineSpacing(6)
            Spacer()
            Text("زيـن | Zain")
                .font(.caption2).foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(red: 0.10, green: 0.04, blue: 0.22),
                         Color(red: 0.28, green: 0.12, blue: 0.48)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }
}

struct ZainDhikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainDhikrWidget", provider: DhikrProvider()) { entry in
            DhikrWidgetView(entry: entry)
        }
        .configurationDisplayName("ذكر اليوم — زيـن")
        .description("ذكر متجدد كل ساعة من أذكار الصباح والمساء.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - ويدجت التاريخ الهجري

struct HijriEntry: TimelineEntry {
    let date: Date
    let hijri: String
    let gregorian: String
}

struct HijriProvider: TimelineProvider {
    func placeholder(in context: Context) -> HijriEntry { makeEntry(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (HijriEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<HijriEntry>) -> Void) {
        let now = Date()
        let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86400))
        completion(Timeline(entries: [makeEntry(at: now)], policy: .after(midnight)))
    }

    private func makeEntry(at date: Date) -> HijriEntry {
        let hijriFormatter = DateFormatter()
        hijriFormatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        hijriFormatter.locale = Locale(identifier: "ar_EG")
        hijriFormatter.dateFormat = "d MMMM yyyy"
        let gregFormatter = DateFormatter()
        gregFormatter.locale = Locale(identifier: "ar_EG")
        gregFormatter.dateFormat = "EEEE، d MMMM yyyy"
        return HijriEntry(
            date: date,
            hijri: hijriFormatter.string(from: date) + " هـ",
            gregorian: gregFormatter.string(from: date)
        )
    }
}

struct HijriWidgetView: View {
    let entry: HijriEntry
    private let gold = Color(red: 0.85, green: 0.68, blue: 0.35)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("التاريخ الهجري", systemImage: "moon.stars.fill")
                .font(.caption.bold()).foregroundStyle(gold)
            Spacer()
            Text(entry.hijri)
                .font(.system(size: 24, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            Text(entry.gregorian)
                .font(.caption).foregroundStyle(.white.opacity(0.75))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(red: 0.02, green: 0.02, blue: 0.02),
                         Color(red: 0.10, green: 0.08, blue: 0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }
}

struct ZainHijriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainHijriWidget", provider: HijriProvider()) { entry in
            HijriWidgetView(entry: entry)
        }
        .configurationDisplayName("التاريخ الهجري — زيـن")
        .description("التاريخ الهجري والميلادي على شاشتك.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
