import SwiftUI
import WidgetKit

// ويدجت سكينة — وجهان: «الأقوى» (قوس الشمس) و«الهدوء»، يختارهما المستخدم من الإعدادات ← الويدجت.
// البيانات حقيقية ومحسوبة على الجهاز نفسه بمعادلات المواقيت؛ لا بيانات وهمية.
// الإعدادات تصل عبر App Group، ولو انقطعت المشاركة (توقيع مجاني) يحسب الويدجت بنفسه
// على الافتراضي (القاهرة/الطريقة المصرية) بدل أن يعرض بيانات مزيفة أو ينهار.

enum WidgetStore {
    static let appGroup = "group.com.dx.sakina"
    static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }

    static var city: CityPreset {
        let name = defaults?.string(forKey: "sakina.cityName") ?? CityPreset.cairo.name
        // Stored zone (written when the city is picked) wins; preset
        // cities carry their own zone; unknown names derive from the
        // name table. The widget must never fall back to the device
        // zone for another city (build 91 #12).
        let storedTZ = defaults?.string(forKey: "sakina.timeZoneID")
            .flatMap { TimeZone(identifier: $0) != nil ? $0 : nil }
        if let preset = CityPreset.all.first(where: { $0.name == name }) {
            // Preset zone is authoritative (a stale stored zone from
            // a previously picked custom city must not override it).
            return preset
        }
        let lat = defaults?.object(forKey: "sakina.latitude") as? Double
        let lon = defaults?.object(forKey: "sakina.longitude") as? Double
        if let lat, let lon {
            return CityPreset(name: name, latitude: lat, longitude: lon,
                              timeZoneID: storedTZ
                                  ?? CityPreset.timeZoneID(forCityName: name))
        }
        return .cairo
    }
    static var calculator: PrayerCalculator {
        let method = CalculationMethod(rawValue: defaults?.string(forKey: "sakina.method") ?? "") ?? .egyptian
        let madhab = AsrMadhab(rawValue: defaults?.string(forKey: "sakina.madhab") ?? "") ?? .standard
        return PrayerCalculator(latitude: city.latitude, longitude: city.longitude,
                                method: method, madhab: madhab,
                                timeZone: city.timeZone,
                                minuteAdjustment: defaults?.integer(forKey: "sakina.minuteAdjust") ?? 0)
    }
    /// "strong" = الأقوى (الافتراضي) ، "calm" = الهدوء
    static var face: String { defaults?.string(forKey: "sakina.widgetFace") ?? "strong" }
    /// "emerald" | "blackGold" | "glass"
    static var style: String { defaults?.string(forKey: "sakina.widgetStyle") ?? "emerald" }
    static var todayKey: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
    /// Completed adhkar sections today; a count published on an
    /// earlier day reads as 0, so it resets at midnight even if
    /// the app is not opened (timeline refreshes after midnight).
    static var adhkarDone: Int {
        defaults?.string(forKey: "sakina.adhkarDoneDate") == todayKey
            ? (defaults?.integer(forKey: "sakina.adhkarDone") ?? 0) : 0
    }
}

extension Prayer {
    var localizedName: String {
        let v = L10n.t(rawValue)
        return v == rawValue ? name : v
    }
}

enum WTheme {
    static let emerald = Color(red: 0.05, green: 0.42, blue: 0.32)
    static let emeraldDeep = Color(red: 0.02, green: 0.26, blue: 0.20)
    static let gold = Color(red: 0.78, green: 0.60, blue: 0.22)
    static let goldLight = Color(red: 0.95, green: 0.80, blue: 0.42)

    static func background(style: String, scheme: ColorScheme, face: String = "strong") -> LinearGradient {
        if face == "calm" {
            return LinearGradient(colors: scheme == .dark
                                  ? [Color(red: 0.07, green: 0.16, blue: 0.13), Color(red: 0.04, green: 0.10, blue: 0.08)]
                                  : [.white, Color(red: 0.98, green: 0.96, blue: 0.92)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        switch style {
        case "blackGold":
            return LinearGradient(colors: [Color(red: 0.08, green: 0.08, blue: 0.08), .black],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        case "glass":
            // زجاجي شفاف: تدرّج فاتح شبه شفاف فوق الخلفية، بلا طبقة معتمة.
            let base = scheme == .dark ? Color.white : Color(red: 0.05, green: 0.42, blue: 0.32)
            return LinearGradient(colors: [base.opacity(0.28), base.opacity(0.10)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        default: // emerald
            return LinearGradient(colors: [emerald, emeraldDeep],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    static func foreground(style: String, scheme: ColorScheme, face: String = "strong") -> Color {
        if face == "calm" { return scheme == .dark ? .white : emeraldDeep }
        if style == "glass" { return scheme == .dark ? .white : emeraldDeep }
        return .white
    }
    static func secondary(style: String, scheme: ColorScheme, face: String = "strong") -> Color {
        foreground(style: style, scheme: scheme, face: face).opacity(0.75)
    }
}

struct SakinaEntry: TimelineEntry {
    let date: Date
    let cityName: String
    let nextPrayer: Prayer
    let nextTime: Date
    let previousTime: Date?
    let today: DayPrayerTimes
    let face: String
    let style: String
}

struct SakinaProvider: TimelineProvider {
    func placeholder(in context: Context) -> SakinaEntry { makeEntry(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (SakinaEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SakinaEntry>) -> Void) {
        let now = Date()
        let calculator = WidgetStore.calculator
        var entries: [SakinaEntry] = [makeEntry(at: now, calculator: calculator)]
        // مدخل عند كل صلاة خلال اليومين التاليين حتى يتجدد «القادمة» في لحظتها.
        var cityCal = Calendar(identifier: .gregorian)
        cityCal.timeZone = calculator.timeZone
        for dayOffset in 0...1 {
            guard let day = cityCal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            for (_, time) in calculator.times(on: day).ordered where time > now {
                entries.append(makeEntry(at: time.addingTimeInterval(60), calculator: calculator))
            }
        }
        entries.sort { $0.date < $1.date }
        let refresh = Calendar.current.date(byAdding: .hour, value: 6, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
    private func makeEntry(at date: Date, calculator: PrayerCalculator? = nil) -> SakinaEntry {
        let calculator = calculator ?? WidgetStore.calculator
        let (next, previous) = calculator.nextAndPrevious(at: date)
        return SakinaEntry(date: date, cityName: WidgetStore.city.name,
                           nextPrayer: next.0, nextTime: next.1, previousTime: previous?.1,
                           today: calculator.times(on: date),
                           face: WidgetStore.face, style: WidgetStore.style)
    }
}

enum WFmt {
    static func time(_ date: Date) -> String {
        // City wall time, not device wall time (#12).
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang)
        f.timeZone = WidgetStore.city.timeZone
        f.timeStyle = .short; f.dateStyle = .none
        return f.string(from: date)
    }
    static func hijri(_ date: Date) -> String {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: L10n.lang); f.dateStyle = .long
        f.timeZone = WidgetStore.city.timeZone
        return f.string(from: date)
    }
    static func hijriShort(_ date: Date) -> String {
        let cal = Calendar(identifier: .islamicUmmAlQura)
        let day = cal.component(.day, from: date)
        let month = cal.component(.month, from: date)
        let year = cal.component(.year, from: date)
        if L10n.lang != "ar" {
            let f = DateFormatter(); f.calendar = cal
            f.locale = Locale(identifier: L10n.lang); f.dateFormat = "d MMMM yyyy"
            return f.string(from: date)
        }
        let names = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
                     "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
        let name = (1...12).contains(month) ? names[month - 1] : ""
        return "\(L10n.num(day)) \(name) \(L10n.num(year))"
    }
    static var verseOfDay: (String, String) {
        let verses = [
            ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", "الشرح ٦"),
            ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", "الرعد ٢٨"),
            ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", "طه ١١٤"),
            ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", "البقرة ١٥٣"),
            ("﴿فَاذْكُرُونِي أَذْكُرْكُمْ﴾", "البقرة ١٥٢")
        ]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return verses[day % verses.count]
    }
    static var dhikrOfDay: String {
        let list = ["سبحان الله", "الحمد لله", "الله أكبر", "أستغفر الله", "لا إله إلا الله"]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return list[day % list.count]
    }
}

/// قوس الشمس: نقاط الصلوات الخمس على قوس ذهبي وقرص الشمس عند موضع اليوم الحالي.
struct SunArc: View {
    let entry: SakinaEntry
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let prayers = entry.today.ordered.filter { $0.prayer.isPrayer }
            let start = prayers.first?.time ?? entry.date
            let end = prayers.last?.time ?? entry.date
            let span = max(1, end.timeIntervalSince(start))
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 4, y: h - 4))
                    path.addQuadCurve(to: CGPoint(x: w - 4, y: h - 4),
                                      control: CGPoint(x: w / 2, y: -h * 0.55))
                }
                .stroke(WTheme.gold.opacity(0.85), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                ForEach(prayers, id: \.prayer) { item in
                    let t = min(1, max(0, item.time.timeIntervalSince(start) / span))
                    let point = arcPoint(t: t, w: w, h: h)
                    Circle()
                        .fill(item.prayer == entry.nextPrayer ? WTheme.goldLight : Color.clear)
                        .overlay(Circle().stroke(WTheme.goldLight, lineWidth: 1.5))
                        .frame(width: item.prayer == entry.nextPrayer ? 13 : 7,
                               height: item.prayer == entry.nextPrayer ? 13 : 7)
                        .position(point)
                }
                let nowT = min(1, max(0, entry.date.timeIntervalSince(start) / span))
                Circle().fill(WTheme.goldLight)
                    .frame(width: 16, height: 16)
                    .shadow(color: WTheme.gold.opacity(0.8), radius: 6)
                    .position(arcPoint(t: nowT, w: w, h: h))
            }
        }
    }
    private func arcPoint(t: Double, w: CGFloat, h: CGFloat) -> CGPoint {
        // نقطة على منحنى تربيعي من (4,h-4) إلى (w-4,h-4) بنقطة تحكم (w/2,-0.55h)
        let x0: CGFloat = 4, y0: CGFloat = h - 4
        let cx: CGFloat = w / 2, cy: CGFloat = -h * 0.55
        let x1: CGFloat = w - 4, y1: CGFloat = h - 4
        let u = CGFloat(1 - t), tt = CGFloat(t)
        return CGPoint(x: u * u * x0 + 2 * u * tt * cx + tt * tt * x1,
                       y: u * u * y0 + 2 * u * tt * cy + tt * tt * y1)
    }
}

struct PrayerRow: View {
    let entry: SakinaEntry
    let fg: Color
    var body: some View {
        HStack(spacing: 4) {
            ForEach(entry.today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                let isNext = item.prayer == entry.nextPrayer
                VStack(spacing: 1) {
                    Text(item.prayer.name).font(.caption2.weight(isNext ? .bold : .regular))
                    Text(WFmt.time(item.time)).font(.caption2.weight(.semibold))
                }
                .foregroundStyle(isNext ? Color.black.opacity(0.85) : fg)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(isNext ? WTheme.goldLight : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }
}

struct CountdownText: View {
    let entry: SakinaEntry
    var size: CGFloat = 30
    var body: some View {
        if entry.nextTime > entry.date {
            Text(timerInterval: entry.date...entry.nextTime, countsDown: true)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
        } else {
            Text(WFmt.time(entry.nextTime))
                .font(.system(size: size, weight: .bold, design: .rounded))
        }
    }
}

struct SakinaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: SakinaEntry

    private var fg: Color { WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face) }
    private var sub: Color { WTheme.secondary(style: entry.style, scheme: scheme, face: WidgetStore.face) }
    private var strong: Bool { entry.face != "calm" }

    var body: some View {
        content
            .environment(\.layoutDirection, .rightToLeft)
            .containerBackground(for: .widget) {
                WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face)
            }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Text("\(entry.nextPrayer.name) \(WFmt.time(entry.nextTime))")
        case .accessoryCircular:
            VStack(spacing: 0) {
                Image(systemName: "moon.fill").font(.caption2).foregroundStyle(WTheme.goldLight)
                Text(entry.nextPrayer.name).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                CountdownText(entry: entry, size: 13)
            }
            .widgetAccentable()
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: "moon.fill").foregroundStyle(WTheme.goldLight)
                    Text("\(entry.nextPrayer.name) \(WFmt.time(entry.nextTime))").font(.headline).lineLimit(1)
                }
                HStack(spacing: 4) {
                    Text(L10n.t("remainingWord")).font(.caption)
                    CountdownText(entry: entry, size: 14)
                }
                Text(WFmt.hijriShort(entry.date)).font(.caption2).foregroundStyle(.secondary)
            }
            .widgetAccentable()
        case .systemSmall:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.t("nextPrayer")).font(.caption).foregroundStyle(sub)
                    Spacer()
                    Image(systemName: "moon.fill").foregroundStyle(WTheme.goldLight)
                }
                Text(entry.nextPrayer.name).font(.title.bold()).foregroundStyle(fg)
                Text(WFmt.time(entry.nextTime)).font(.headline).foregroundStyle(WTheme.goldLight)
                CountdownText(entry: entry, size: 20).foregroundStyle(fg)
                Spacer(minLength: 0)
                Text(WFmt.hijriShort(entry.date)).font(.caption2).foregroundStyle(sub).lineLimit(1)
            }
            .padding(4)
        case .systemMedium:
            if strong { strongMedium } else { calmMedium }
        default: // systemLarge
            if strong { strongLarge } else { calmLarge }
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 4) {
                Image(systemName: "moon.fill").foregroundStyle(WTheme.goldLight)
                Text(L10n.t("nextPrayer")).font(.subheadline).foregroundStyle(sub)
            }
            Spacer()
            Text(entry.cityName).font(.subheadline).foregroundStyle(sub)
        }
    }

    private var strongMedium: some View {
        VStack(spacing: 2) {
            header
            SunArc(entry: entry).frame(height: 52)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.nextPrayer.name).font(.title.bold()).foregroundStyle(fg)
                CountdownText(entry: entry, size: 26).foregroundStyle(WTheme.goldLight)
                Text(L10n.t("remainingWord")).font(.caption).foregroundStyle(sub)
            }
            PrayerRow(entry: entry, fg: fg)
        }
        .padding(4)
    }

    private var strongLarge: some View {
        VStack(spacing: 8) {
            header
            SunArc(entry: entry).frame(height: 84)
            Text(entry.nextPrayer.name).font(.system(size: 40, weight: .bold)).foregroundStyle(fg)
            CountdownText(entry: entry, size: 34).foregroundStyle(WTheme.goldLight)
            Text("\(L10n.t("remainingWord")) • \(WFmt.time(entry.nextTime))").font(.subheadline).foregroundStyle(sub)
            PrayerRow(entry: entry, fg: fg)
            Divider().overlay(WTheme.gold.opacity(0.4))
            VStack(spacing: 2) {
                Text(L10n.t("verseOfDayW")).font(.caption).foregroundStyle(sub)
                Text(WFmt.verseOfDay.0).font(.headline).foregroundStyle(fg)
                    .multilineTextAlignment(.center).lineLimit(2)
                Text(WFmt.verseOfDay.1).font(.caption).foregroundStyle(WTheme.goldLight)
            }
            Text(WFmt.hijri(entry.date)).font(.caption).foregroundStyle(sub).lineLimit(1)
        }
        .padding(6)
    }

    private var calmMedium: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.nextPrayer.name).font(.largeTitle.bold()).foregroundStyle(fg)
                Text(WFmt.time(entry.nextTime)).font(.title3).foregroundStyle(WTheme.goldLight)
            }
            HStack(spacing: 6) {
                Text(L10n.t("afterWord")).font(.subheadline).foregroundStyle(sub)
                CountdownText(entry: entry, size: 24).foregroundStyle(fg)
            }
            Text(WFmt.hijri(entry.date)).font(.caption).foregroundStyle(sub).lineLimit(1)
        }
        .padding(6)
    }

    private var calmLarge: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("todayTimesW")).font(.title3.bold()).foregroundStyle(fg)
                Spacer()
                Text(entry.cityName).font(.subheadline).foregroundStyle(sub)
            }
            HStack(spacing: 6) {
                Text("\(entry.nextPrayer.localizedName) \(L10n.t("afterWord"))").font(.subheadline).foregroundStyle(sub)
                CountdownText(entry: entry, size: 20).foregroundStyle(WTheme.goldLight)
            }
            ForEach(entry.today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                let isNext = item.prayer == entry.nextPrayer
                HStack {
                    Text(item.prayer.name).font(.body.weight(isNext ? .bold : .regular))
                    if isNext {
                        Text(L10n.t("nextWord")).font(.caption2.bold())
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(WTheme.goldLight).foregroundStyle(.black).clipShape(Capsule())
                    }
                    Spacer()
                    Text(WFmt.time(item.time)).font(.body.weight(.semibold))
                }
                .foregroundStyle(isNext ? WTheme.goldLight : fg)
                .padding(.vertical, 3)
            }
            Divider().overlay(WTheme.gold.opacity(0.4))
            Text(WFmt.verseOfDay.0).font(.subheadline).foregroundStyle(fg).lineLimit(2)
            Text("\(WFmt.hijriShort(entry.date)) • \(L10n.t("dhikrOfDayW")): \(WFmt.dhikrOfDay)")
                .font(.caption).foregroundStyle(sub).lineLimit(1)
        }
        .padding(6)
    }
}

struct VerseEntry: TimelineEntry {
    let date: Date
    let style: String
}

struct VerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> VerseEntry { VerseEntry(date: Date(), style: WidgetStore.style) }
    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        completion(VerseEntry(date: Date(), style: WidgetStore.style))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        let now = Date()
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(24 * 3600)
        completion(Timeline(entries: [VerseEntry(date: now, style: WidgetStore.style)],
                            policy: .after(midnight)))
    }
}

struct VerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: VerseEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: WidgetStore.face)
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "moon.fill").foregroundStyle(WTheme.goldLight)
                Text(L10n.t("verseOfDayW")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            if family == .systemSmall {
                Spacer(minLength: 0)
                Text(WFmt.verseOfDay.0).font(.headline.bold()).foregroundStyle(fg)
                    .multilineTextAlignment(.center).lineLimit(4)
                Text(WFmt.verseOfDay.1).font(.caption2.bold()).foregroundStyle(WTheme.goldLight)
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                Text(WFmt.verseOfDay.0).font(.title3.bold()).foregroundStyle(fg)
                    .multilineTextAlignment(.center).lineLimit(3)
                Text(WFmt.verseOfDay.1).font(.caption.bold())
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(WTheme.goldLight).foregroundStyle(.black).clipShape(Capsule())
                Spacer(minLength: 0)
            }
        }
        .padding(6)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face)
        }
    }
}

struct SakinaPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaPrayerWidget", provider: SakinaProvider()) { entry in
            SakinaWidgetView(entry: entry)
        }
        .configurationDisplayName("مواقيت سكينة")
        .description("الصلاة القادمة والعدّاد ومواقيت اليوم والتاريخ الهجري")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct SakinaVerseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaVerseWidget", provider: VerseProvider()) { entry in
            VerseWidgetView(entry: entry)
        }
        .configurationDisplayName("آية اليوم")
        .description("آية اليوم تتجدد كل يوم")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - سبحة / أيام بيض / تقويم هجري (من معاينة الموقع، بيانات حقيقية)

struct SimpleEntry: TimelineEntry { let date: Date; let style: String }
struct SimpleProvider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry { SimpleEntry(date: Date(), style: WidgetStore.style) }
    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(SimpleEntry(date: Date(), style: WidgetStore.style))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let now = Date()
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(24 * 3600)
        completion(Timeline(entries: [SimpleEntry(date: now, style: WidgetStore.style)],
                            policy: .after(midnight)))
    }
}

struct TasbeehWidgetView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family
    let entry: SimpleEntry
    var body: some View {
        if family == .accessoryCircular {
            let count = WidgetStore.defaults?.integer(forKey: "sakina.tasbeehCount") ?? 0
            return AnyView(ZStack {
                Circle().stroke(Color.white.opacity(0.35), lineWidth: 5)
                Circle().trim(from: 0, to: Double(count % 33) / 33)
                    .stroke(WTheme.goldLight, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(count)").font(.headline.bold()).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(L10n.t("tasbeehW")).font(.caption2)
                }
            }
            .padding(2)
            .containerBackground(for: .widget) { Color.clear })
        }
        return AnyView(tasbeehBody)
    }
    var tasbeehBody: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let count = WidgetStore.defaults?.integer(forKey: "sakina.tasbeehCount") ?? 0
        let total = WidgetStore.defaults?.integer(forKey: "sakina.tasbeehTotal") ?? 0
        return VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "circle.grid.cross.fill").foregroundStyle(WTheme.goldLight)
                Text(L10n.t("tasbeeh")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            ZStack {
                Circle().stroke(WTheme.gold.opacity(0.35), lineWidth: 6)
                Circle().trim(from: 0, to: Double(count % 33) / 33)
                    .stroke(WTheme.goldLight, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(count)").font(.title2.bold()).foregroundStyle(fg).monospacedDigit()
            }
            .frame(width: 74, height: 74)
            Text("\(L10n.t("totalWord")) \(L10n.num(total))").font(.caption2).foregroundStyle(sub)
            Spacer(minLength: 0)
        }
        .padding(6)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) { WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face) }
    }
}

struct WhiteDaysWidgetView: View {
    @Environment(\.colorScheme) private var scheme
    let entry: SimpleEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let cal = Calendar(identifier: .islamicUmmAlQura)
        let day = cal.component(.day, from: entry.date)
        let inside = (13...15).contains(day)
        var left = 0
        if !inside {
            for offset in 1...32 where cal.component(.day, from: entry.date.addingTimeInterval(Double(offset) * 86400)) == 13 {
                left = offset; break
            }
        }
        return VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "moon.stars.fill").foregroundStyle(WTheme.goldLight)
                Text(L10n.t("whiteDaysW")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                ForEach([13, 14, 15], id: \.self) { d in
                    Text("\(d)").font(.headline.bold())
                        .frame(width: 38, height: 38)
                        .background(day == d ? WTheme.goldLight : Color.white.opacity(0.14))
                        .foregroundStyle(day == d ? .black : fg)
                        .clipShape(Circle())
                }
            }
            Text(inside ? "\(L10n.t("whiteDaysW")) 🌕" : "\(L10n.t("remainingWord")) \(L10n.num(left)) \(L10n.t("daysWord"))")
                .font(.subheadline.bold()).foregroundStyle(fg)
            Text(WFmt.hijriShort(entry.date)).font(.caption2).foregroundStyle(sub)
            Spacer(minLength: 0)
        }
        .padding(6)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) { WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face) }
    }
}

struct HijriWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: SimpleEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let cal = Calendar(identifier: .islamicUmmAlQura)
        let day = cal.component(.day, from: entry.date)
        let month = cal.component(.month, from: entry.date)
        let year = cal.component(.year, from: entry.date)
        let names = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
                     "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
        if family == .accessoryRectangular {
            return AnyView(VStack(alignment: .leading, spacing: 1) {
                Text("\(day) \((1...12).contains(month) ? names[month - 1] : "")")
                    .font(.headline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                Text("\(L10n.num(year)) \(L10n.t("hijriShortW"))").font(.caption).foregroundStyle(sub)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
            .containerBackground(for: .widget) { Color.clear })
        }
        return AnyView(VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "calendar").foregroundStyle(WTheme.goldLight)
                Text(L10n.t("hijriCalendar")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            Text("\(day)").font(.system(size: family == .systemSmall ? 44 : 56, weight: .bold))
                .foregroundStyle(WTheme.goldLight).monospacedDigit()
            Text((1...12).contains(month) ? names[month - 1] : "").font(.headline).foregroundStyle(fg)
            Text("\(L10n.num(year)) \(L10n.t("hijriShortW"))").font(.subheadline).foregroundStyle(sub)
            if family != .systemSmall {
                Text(WFmt.hijri(entry.date)).font(.caption).foregroundStyle(sub).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) { WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face) })
    }
}

struct SakinaTasbeehWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaTasbeehWidget", provider: SimpleProvider()) { entry in
            TasbeehWidgetView(entry: entry)
        }
        .configurationDisplayName("سبحة سكينة")
        .description("عدّاد السبحة الحالي والمجموع من التطبيق")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}
struct SakinaWhiteDaysWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaWhiteDaysWidget", provider: SimpleProvider()) { entry in
            WhiteDaysWidgetView(entry: entry)
        }
        .configurationDisplayName("الأيام البيض")
        .description("أيام ١٣ و١٤ و١٥ من الشهر الهجري")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
struct SakinaHijriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaHijriWidget", provider: SimpleProvider()) { entry in
            HijriWidgetView(entry: entry)
        }
        .configurationDisplayName("التقويم الهجري")
        .description("التاريخ الهجري اليوم")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct CounterWidgetView: View {
    let entry: SimpleEntry
    let title: String
    let icon: String
    let key: String
    let suffix: String
    var ringTotal: Int = 0
    /// When set, the value only counts if this date key is today.
    var dateKey: String? = nil
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family
    private var calm: Bool { WidgetStore.face == "calm" }
    private var value: Int {
        if let dateKey,
           WidgetStore.defaults?.string(forKey: dateKey) != WidgetStore.todayKey {
            return 0
        }
        return WidgetStore.defaults?.integer(forKey: key) ?? 0
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: icon).foregroundStyle(WTheme.goldLight)
                Text(title).font(.caption.bold()).lineLimit(1)
            }
            if ringTotal > 0, family != .accessoryCircular {
                ZStack {
                    Circle().stroke(WTheme.gold.opacity(0.30), lineWidth: 7)
                    Circle().trim(from: 0, to: Double(value) / Double(ringTotal))
                        .stroke(WTheme.goldLight, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(value * 100 / ringTotal)٪").font(.title3.bold()).monospacedDigit()
                        Text("\(value)/\(ringTotal)").font(.caption2).monospacedDigit()
                    }
                }
                .frame(width: 82, height: 82)
            } else {
                Text("\(value)").font(.system(size: family == .accessoryCircular ? 20 : 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            if !suffix.isEmpty { Text(suffix).font(.caption2).opacity(0.8).lineLimit(2) }
            Spacer(minLength: 0)
        }
        .padding(6)
        .foregroundStyle(calm && scheme != .dark ? WTheme.emeraldDeep
                         : WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face))
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            if calm {
                LinearGradient(colors: scheme == .dark ? [Color(red: 0.08, green: 0.16, blue: 0.13)] : [.white],
                               startPoint: .top, endPoint: .bottom)
            } else {
                WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face)
            }
        }
    }
}
struct SakinaAdhkarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaAdhkarWidget", provider: SimpleProvider()) { entry in
            CounterWidgetView(entry: entry, title: "الأذكار", icon: "hands.sparkles.fill",
                              key: "sakina.adhkarDone", suffix: "أقسام منجزة اليوم",
                              dateKey: "sakina.adhkarDoneDate")
        }
        .configurationDisplayName("أذكار سكينة")
        .description("أقسام أذكارك المنجزة اليوم")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}
struct SakinaSalawatWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaSalawatWidget", provider: SimpleProvider()) { entry in
            CounterWidgetView(entry: entry, title: "الصلاة على النبي ﷺ", icon: "heart.fill",
                              key: "sakina.salawatCount", suffix: "اليوم")
        }
        .configurationDisplayName("الصلاة على النبي ﷺ")
        .description("عدّاد صلواتك اليوم من سكينة")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}
struct SakinaKhatmaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaKhatmaWidget", provider: SimpleProvider()) { entry in
            CounterWidgetView(entry: entry, title: "الختمة", icon: "book.pages.fill",
                              key: "sakina.khatmaPages", suffix: "صفحة من ٦٠٤", ringTotal: 604)
        }
        .configurationDisplayName("ختمة سكينة")
        .description("تقدم ختمتك من ٦٠٤ صفحات")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}


struct DhikrWidgetView: View {
    @Environment(\.colorScheme) private var scheme
    let entry: SimpleEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: WidgetStore.face)
        let done = WidgetStore.adhkarDone
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "hands.sparkles.fill").foregroundStyle(WTheme.goldLight)
                Text(L10n.t("dhikrOfDayW")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            Text(WFmt.dhikrOfDay).font(.title3.bold()).foregroundStyle(fg)
                .multilineTextAlignment(.center).lineLimit(2)
            Text("أقسام منجزة اليوم: \(done)").font(.caption2).foregroundStyle(sub)
            Spacer(minLength: 0)
        }
        .padding(6)
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            WTheme.background(style: entry.style, scheme: scheme, face: WidgetStore.face)
        }
    }
}
struct SakinaDhikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaDhikrWidget", provider: SimpleProvider()) { entry in
            DhikrWidgetView(entry: entry)
        }
        .configurationDisplayName("ذكر اليوم")
        .description("ذكر اليوم وأقسام أذكارك المنجزة")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct SakinaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        SakinaPrayerWidget()
        SakinaVerseWidget()
        SakinaTasbeehWidget()
        SakinaWhiteDaysWidget()
        SakinaHijriWidget()
        SakinaAdhkarWidget()
        SakinaSalawatWidget()
        SakinaKhatmaWidget()
        SakinaDhikrWidget()
    }
}
