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
        let calculator = makeCalculator()
        var entries: [PrayerEntry] = [makeEntry(at: now, calculator: calculator)]

        // تحديث عند كل صلاة قادمة خلال اليومين التاليين.
        for dayOffset in 0...1 {
            guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            for (_, time) in calculator.times(on: day).ordered where time > now {
                entries.append(makeEntry(at: time.addingTimeInterval(60), calculator: calculator))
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

    private func makeEntry(at date: Date, calculator: PrayerCalculator? = nil) -> PrayerEntry {
        let calculator = calculator ?? makeCalculator()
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
            .overlay(.ultraThinMaterial.opacity(0.35))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.2)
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
        ZainClockWidget()
    }
}

/// منسّقات مخزّنة للويدجت.
enum WidgetFormatters {
    private static let lock = NSLock()
    private static var cache: [String: DateFormatter] = [:]

    static func string(from date: Date, format: String, locale: String,
                       islamic: Bool = false) -> String {
        let key = "\(format)|\(locale)|\(islamic)"
        lock.lock()
        defer { lock.unlock() }
        if let formatter = cache[key] { return formatter.string(from: date) }
        let formatter = DateFormatter()
        if islamic { formatter.calendar = Calendar(identifier: .islamicUmmAlQura) }
        formatter.locale = Locale(identifier: locale)
        formatter.dateFormat = format
        cache[key] = formatter
        return formatter.string(from: date)
    }
}

extension Date {
    var timeText: String {
        WidgetFormatters.string(from: self, format: "h:mm a", locale: "ar_EG")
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
            .overlay(.ultraThinMaterial.opacity(0.35))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.2)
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
        HijriEntry(
            date: date,
            hijri: WidgetFormatters.string(from: date, format: "d MMMM yyyy",
                                           locale: "ar_EG", islamic: true) + " هـ",
            gregorian: WidgetFormatters.string(from: date, format: "EEEE، d MMMM yyyy",
                                               locale: "ar_EG")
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
            .overlay(.ultraThinMaterial.opacity(0.35))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.2)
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

// MARK: - ويدجت الساعة والشحن (ليكود جلاس)

struct ClockEntry: TimelineEntry {
    let date: Date
    let batteryLevel: Double?   // 0...1 من App Group، nil لو غير متاحة
    let batteryUpdatedAt: Date?
    let nextPrayerName: String
    let nextPrayerTime: Date
    let hijri: String
}

struct ClockProvider: TimelineProvider {
    func placeholder(in context: Context) -> ClockEntry { makeEntries(from: Date(), count: 1)[0] }
    func getSnapshot(in context: Context, completion: @escaping (ClockEntry) -> Void) {
        completion(makeEntries(from: Date(), count: 1)[0])
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ClockEntry>) -> Void) {
        // مدخل كل دقيقة لمدة ساعة، بحساب المواقيت مرة واحدة لا ستين مرة.
        let now = Date()
        let entries = makeEntries(from: now, count: 60)
        let refresh = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private func makeEntries(from now: Date, count: Int) -> [ClockEntry] {
        let location = SharedStore.savedLocation
        let calculator = PrayerCalculator(
            latitude: location.latitude, longitude: location.longitude,
            method: SharedStore.savedMethod, madhab: SharedStore.savedMadhab
        )
        // مواقيت اليوم والغد مرة واحدة، والصلاة القادمة تُشتق منها لكل دقيقة.
        var upcoming: [(Prayer, Date)] = []
        for dayOffset in 0...1 {
            if let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: now) {
                upcoming += calculator.times(on: day).ordered
            }
        }
        upcoming.sort { $0.1 < $1.1 }
        let defaults = SharedStore.defaults
        let level = defaults.object(forKey: "zain.batteryLevel") as? Double
        let updated = defaults.object(forKey: "zain.batteryUpdatedAt") as? Double
        let hijri = WidgetFormatters.string(from: now, format: "d MMMM yyyy",
                                            locale: "ar_EG", islamic: true) + " هـ"
        return (0..<count).compactMap { minute in
            guard let date = Calendar.current.date(byAdding: .minute, value: minute, to: now),
                  let next = upcoming.first(where: { $0.1 > date }) else { return nil }
            return ClockEntry(
                date: date,
                batteryLevel: level,
                batteryUpdatedAt: updated.map { Date(timeIntervalSince1970: $0) },
                nextPrayerName: next.0.name,
                nextPrayerTime: next.1,
                hijri: hijri
            )
        }
    }
}

struct ClockWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ClockEntry
    private let gold = Color(red: 0.90, green: 0.72, blue: 0.38)
    private let emerald = Color(red: 0.25, green: 0.85, blue: 0.62)

    private var hourMinute: String {
        WidgetFormatters.string(from: entry.date, format: "h:mm", locale: "en_US_POSIX")
    }
    private var ampm: String {
        WidgetFormatters.string(from: entry.date, format: "a", locale: "ar_EG")
    }
    /// مؤشر قدم نسبة الشحن: تظهر لو آخر تحديث من أكثر من ساعتين.
    private var batteryStaleText: String? {
        guard let updated = entry.batteryUpdatedAt else { return nil }
        let hours = Int(entry.date.timeIntervalSince(updated) / 3600)
        guard hours >= 2 else { return nil }
        return "آخر تحديث قبل \(hours) س"
    }
    private var countdown: String {
        let remaining = max(0, Int(entry.nextPrayerTime.timeIntervalSince(entry.date)))
        return String(format: "%d:%02d:%02d", remaining / 3600, (remaining % 3600) / 60, remaining % 60)
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(hourMinute)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        if let level = entry.batteryLevel {
                            Text("\(Int(level * 100))٪")
                                .font(.caption2.bold())
                        }
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(hourMinute)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(ampm).font(.caption.bold())
                    }
                    batteryLine
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .systemMedium:
                HStack(alignment: .center, spacing: 18) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(hourMinute)
                                .font(.system(size: 62, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(LinearGradient(colors: [.white, gold],
                                                                startPoint: .top, endPoint: .bottom))
                                .shadow(color: gold.opacity(0.45), radius: 12)
                            Text(ampm)
                                .font(.headline.bold())
                                .foregroundStyle(gold)
                        }
                        Text(entry.hijri)
                            .font(.caption).foregroundStyle(.white.opacity(0.85))
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 9) {
                        batteryRing(size: 54)
                        Label("\(entry.nextPrayerName) \(entry.nextPrayerTime.timeText)",
                              systemImage: "moon.stars.fill")
                            .font(.caption.bold()).foregroundStyle(.white)
                        Text("متبقي \(countdown)")
                            .font(.caption.monospacedDigit()).foregroundStyle(gold)
                    }
                }
                .padding(.horizontal, 4)
            default: // systemSmall
                VStack(spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(hourMinute)
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(LinearGradient(colors: [.white, gold],
                                                            startPoint: .top, endPoint: .bottom))
                            .shadow(color: gold.opacity(0.45), radius: 12)
                        Text(ampm)
                            .font(.subheadline.bold())
                            .foregroundStyle(gold)
                    }
                    Text(entry.hijri)
                        .font(.caption2).foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1).minimumScaleFactor(0.8)
                    batteryLine
                    Label("\(entry.nextPrayerName) \(entry.nextPrayerTime.timeText)",
                          systemImage: "moon.stars.fill")
                        .font(.caption2.bold()).foregroundStyle(.white.opacity(0.92))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) { glassBackground }
    }

    /// زجاج شفاف: خامة رقيقة جدًا مع لمعة حافة، من غير خلفية معتمة.
    private var glassBackground: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            LinearGradient(
                colors: [.white.opacity(0.20), gold.opacity(0.10), emerald.opacity(0.12), .clear],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            Circle().fill(gold.opacity(0.28)).frame(width: 120, height: 120)
                .blur(radius: 44).offset(x: -62, y: -66)
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(LinearGradient(colors: [.white.opacity(0.85), gold.opacity(0.45), .white.opacity(0.15)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1.5)
        }
    }

    private func batteryRing(size: CGFloat) -> some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.28), lineWidth: 5)
            if let level = entry.batteryLevel {
                Circle().trim(from: 0, to: level)
                    .stroke(level < 0.2 ? Color.red : emerald,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11)).foregroundStyle(gold)
                    Text("\(Int(level * 100))٪")
                        .font(.caption.bold()).monospacedDigit().foregroundStyle(.white)
                }
            } else {
                Image(systemName: "battery.50percent").foregroundStyle(gold)
            }
        }
        .frame(width: size, height: size)
    }

    private var batteryLine: some View {
        HStack(spacing: 7) {
            batteryRing(size: 28)
            if let level = entry.batteryLevel {
                VStack(alignment: .leading, spacing: 1) {
                    Text("الشحن \(Int(level * 100))٪")
                        .font(.caption.bold()).foregroundStyle(.white)
                    if let stale = batteryStaleText {
                        Text(stale)
                            .font(.caption2).foregroundStyle(.orange.opacity(0.95))
                    }
                }
            } else {
                Text("افتح زيـن لتحديث الشحن")
                    .font(.caption2).foregroundStyle(.white.opacity(0.8))
            }
        }
    }
}

struct ZainClockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ZainClockWidget", provider: ClockProvider()) { entry in
            ClockWidgetView(entry: entry)
        }
        .configurationDisplayName("الساعة والشحن — زيـن")
        .description("ساعة أنيقة ليكود جلاس مع نسبة شحن البطارية والصلاة القادمة.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}
