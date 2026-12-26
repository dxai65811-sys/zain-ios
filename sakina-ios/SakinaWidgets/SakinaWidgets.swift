import SwiftUI
import WidgetKit

// ويدجت سكينة — وجهان: «الأقوى» (قوس الشمس) و«الهدوء»، يختارهما المستخدم من الإعدادات ← الويدجت.
// البيانات حقيقية ومحسوبة على الجهاز نفسه بمعادلات المواقيت؛ لا بيانات وهمية.
// الإعدادات تصل عبر App Group، ولو انقطعت المشاركة (توقيع مجاني) يحسب الويدجت بنفسه
// على الافتراضي (القاهرة/الطريقة المصرية) بدل أن يعرض بيانات مزيفة أو ينهار.

enum WidgetStore {
    /// AltStore/SideStore free-team resigning grants a
    /// team-suffixed App Group and publishes the granted ids as
    /// ALTAppGroups in this appex's Info.plist; the literal
    /// group is then not ours to open and every read silently
    /// falls back to defaults. Resolve the granted id first
    /// (build 98); other signers keep the literal group.
    static let appGroup: String = {
        if let granted = Bundle.main
            .object(forInfoDictionaryKey: "ALTAppGroups") as? [String],
           let first = granted.first(where: { $0.hasPrefix("group.") }) {
            return first
        }
        if let granted = Bundle.main
            .object(forInfoDictionaryKey: "ALTAppGroups") as? String,
           granted.hasPrefix("group.") {
            return granted
        }
        return "group.com.dx.sakina"
    }()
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
                                // Clamped like the app's
                                // Prefs.calculator (MED6).
                                minuteAdjustment: max(-30, min(30,
                                    defaults?.integer(
                                        forKey: "sakina.minuteAdjust") ?? 0)))
    }
    /// "strong" = الأقوى (الافتراضي) ، "calm" = الهدوء
    static var face: String { defaults?.string(forKey: "sakina.widgetFace") ?? "strong" }
    /// "emerald" | "blackGold" | "glass"
    static var style: String { defaults?.string(forKey: "sakina.widgetStyle") ?? "emerald" }
    /// "Today" in the selected city's zone (the app publishes with
    /// HomeData.todayKey; entries after city midnight must read the
    /// new day even if the device is in another zone).
    static func todayKey(at date: Date = Date()) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = city.timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d",
                      c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    /// Next city midnight, DST-correct (build 94): startOfDay +
    /// 24h is an hour late on spring-forward days and an hour
    /// early on fall-back days, so counters flipped at 01:00/23:00.
    static func nextMidnight(after date: Date) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = city.timeZone
        let start = cal.startOfDay(for: date)
        return cal.date(byAdding: .day, value: 1, to: start)
            ?? start.addingTimeInterval(24 * 3600)
    }
    /// True when signing actually grants the App Group container;
    /// without it every read below is a default, and the widget
    /// says so in its own UI (dataNote) instead of silently
    /// presenting Cairo defaults as the user's data.
    static var isShared: Bool {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup) != nil
    }
    static var todayKey: String { todayKey() }
    /// Visible data-state note for widget UI: default data when
    /// the App Group never delivered the user's city (incl.
    /// after a reset cleared the group), stale data when the
    /// last sync is over a day old OR from a different city-day
    /// than the entry (counters are date-gated, so yesterday's
    /// sync is already stale this morning), or when the stamp
    /// is missing entirely. Nil only when synced today.
    static func dataNote(at date: Date) -> String? {
        guard isShared,
              defaults?.string(forKey: "sakina.cityName") != nil else {
            return L10n.t("widgetDefaultNote")
        }
        guard let synced = defaults?.object(forKey: "sakina.syncedAt")
            as? Double, synced > 0 else {
            return L10n.t("widgetStaleNote")
        }
        let syncedDate = Date(timeIntervalSince1970: synced)
        if date.timeIntervalSince(syncedDate) > 86_400
            || todayKey(at: syncedDate) != todayKey(at: date) {
            return L10n.t("widgetStaleNote")
        }
        return nil
    }
    /// Completed adhkar sections today (ALL sections: the app syncs
    /// sakina.adhkarDoneTotal incl. waking/home/mosque/travel; the
    /// 6-section key is only a fallback for older syncs). A count
    /// published on an earlier day reads as 0 (build 92).
    static func adhkarDone(at date: Date = Date()) -> Int {
        let today = todayKey(at: date)
        if defaults?.string(forKey: "sakina.adhkarDoneTotalDate") == today {
            return defaults?.integer(forKey: "sakina.adhkarDoneTotal") ?? 0
        }
        return defaults?.string(forKey: "sakina.adhkarDoneDate") == today
            ? (defaults?.integer(forKey: "sakina.adhkarDone") ?? 0) : 0
    }
    static var adhkarDone: Int { adhkarDone() }
    /// Salawat count, date-gated: yesterday's count never survives
    /// midnight in the widget even if the app is not opened.
    static func salawatCount(at date: Date = Date()) -> Int {
        defaults?.string(forKey: "sakina.salawatDate") == todayKey(at: date)
            ? (defaults?.integer(forKey: "sakina.salawatCount") ?? 0) : 0
    }
    /// User's tasbeeh goal for the ring (synced; 33 only as default).
    static var tasbeehGoal: Int {
        let g = defaults?.integer(forKey: "sakina.tasbeehGoal") ?? 0
        return g > 0 ? g : 33
    }
    /// City display name in the widget language (stored names are
    /// Arabic; transliterate the known presets like the app does).
    static var cityDisplayName: String {
        let name = city.name
        if L10n.lang == "ar" || L10n.lang == "ur" { return name }
        // ar -> [en, tr, fr, id, ms], mirroring CityNames in the app
        let table: [String: [String]] = [
            "القاهرة": ["Cairo", "Kahire", "Le Caire", "Kairo", "Kaherah"],
            "الجيزة": ["Giza", "Gize", "Gizeh", "Giza", "Giza"],
            "الإسكندرية": ["Alexandria", "İskenderiye", "Alexandrie", "Iskandariyah", "Iskandariah"],
            "المنصورة": ["Mansoura", "Mansura", "Mansourah", "Mansoura", "Mansoura"],
            "طنطا": ["Tanta", "Tanta", "Tanta", "Tanta", "Tanta"],
            "أسيوط": ["Asyut", "Asyut", "Assiout", "Asyut", "Asyut"],
            "الأقصر": ["Luxor", "Luksor", "Louxor", "Luxor", "Luxor"],
            "أسوان": ["Aswan", "Asvan", "Assouan", "Aswan", "Aswan"],
            "مكة المكرمة": ["Makkah", "Mekke", "La Mecque", "Mekkah", "Makkah"],
            "المدينة المنورة": ["Madinah", "Medine", "Médine", "Madinah", "Madinah"],
            "الرياض": ["Riyadh", "Riyad", "Riyad", "Riyadh", "Riyadh"],
            "جدة": ["Jeddah", "Cidde", "Djeddah", "Jeddah", "Jeddah"],
            "دبي": ["Dubai", "Dubai", "Dubaï", "Dubai", "Dubai"],
            "أبوظبي": ["Abu Dhabi", "Abu Dabi", "Abou Dabi", "Abu Dhabi", "Abu Dhabi"],
            "الكويت": ["Kuwait City", "Kuveyt", "Koweït", "Kota Kuwait", "Bandar Kuwait"],
            "الدوحة": ["Doha", "Doha", "Doha", "Doha", "Doha"],
            "عمّان": ["Amman", "Amman", "Amman", "Amman", "Amman"],
            "القدس": ["Jerusalem", "Kudüs", "Jérusalem", "Yerusalem", "Baitulmaqdis"],
            "موقعي الحالي": ["My location", "Konumum", "Ma position", "Lokasi saya", "Lokasi saya"],
            "إسطنبول": ["Istanbul", "İstanbul", "Istanbul", "Istanbul", "Istanbul"],
            "لندن": ["London", "Londra", "Londres", "London", "London"],
        ]
        guard let names = table[name] else { return name }
        switch L10n.lang {
        case "tr": return names[1]
        case "fr": return names[2]
        case "id": return names[3]
        case "ms": return names[4]
        default: return names[0]
        }
    }
    static var layoutDirection: LayoutDirection {
        L10n.isRTL ? .rightToLeft : .leftToRight
    }
}

/// App-identical prayer times for the widget (build 98 MED6).
/// The app does NOT use the raw calculator: PrayerDayCache
/// (HomeCards.swift) zeroes the minute adjustment, applies
/// the polar nearest-latitude fallback (48.5°) whenever ANY
/// event is missing — the shared calculator only falls back
/// above |48.5°| latitude — then shifts the five prayers
/// (never sunrise) by the clamped adjustment. The widget
/// used the raw calculator, so at polar/high latitudes and
/// with an out-of-range adjustment its times diverged from
/// the app's. Mirror the app rule exactly here.
enum WidgetPrayerTimes {
    static func times(calc: PrayerCalculator,
                      on date: Date) -> DayPrayerTimes {
        var raw = calc
        raw.minuteAdjustment = 0
        var result = raw.times(on: date)
        if Prayer.allCases.contains(where: { result.times[$0] == nil }) {
            let clamped = PrayerCalculator(
                latitude: calc.latitude < 0 ? -48.5 : 48.5,
                longitude: calc.longitude, method: calc.method,
                madhab: calc.madhab, timeZone: calc.timeZone,
                minuteAdjustment: 0)
            result = clamped.times(on: date)
        }
        let adjust = max(-30, min(30, calc.minuteAdjustment))
        if adjust != 0 {
            var shifted = result.times
            for prayer in Prayer.allCases where prayer.isPrayer {
                if let time = shifted[prayer] {
                    shifted[prayer] = time.addingTimeInterval(
                        Double(adjust) * 60)
                }
            }
            result = DayPrayerTimes(date: result.date, times: shifted)
        }
        return result
    }

    /// Same next/previous rule as PrayerDayCache: strictly
    /// after `now` is next, at-or-before is previous.
    static func nextAndPrevious(
        calc: PrayerCalculator, at now: Date
    ) -> (next: (Prayer, Date), previous: (Prayer, Date)?) {
        let today = times(calc: calc, on: now)
        for entry in today.ordered
        where entry.prayer.isPrayer && entry.time > now {
            let previous = today.ordered.last {
                $0.prayer.isPrayer && $0.time <= now
            }
            if let previous {
                return ((entry.prayer, entry.time),
                        (previous.prayer, previous.time))
            }
            var cityCal = Calendar(identifier: .gregorian)
            cityCal.timeZone = calc.timeZone
            let yesterday = cityCal.date(
                byAdding: .day, value: -1, to: now) ?? now
            let isha = times(calc: calc, on: yesterday).time(for: .isha)
            return ((entry.prayer, entry.time), (.isha, isha))
        }
        var cityCal = Calendar(identifier: .gregorian)
        cityCal.timeZone = calc.timeZone
        let tomorrow = cityCal.date(
            byAdding: .day, value: 1, to: now) ?? now
        return ((.fajr, times(calc: calc, on: tomorrow).time(for: .fajr)),
                (.isha, today.time(for: .isha)))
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
    /// Dark gold for light backgrounds: goldLight on white was
    /// ~1.6:1 (build 92 contrast). Use accent(style:scheme:face:)
    /// wherever gold text/icons sit on a possibly-light surface.
    static let goldDark = Color(red: 0.48, green: 0.35, blue: 0.05)
    static func accent(style: String, scheme: ColorScheme,
                       face: String = "strong") -> Color {
        // Light surfaces: calm face, or glass style in light mode.
        if scheme == .light, face == "calm" || style == "glass" {
            return goldDark
        }
        return goldLight
    }
    /// Ring/track colour visible on light and dark alike.
    static func track(style: String, scheme: ColorScheme,
                      face: String = "strong") -> Color {
        scheme == .light && (face == "calm" || style == "glass")
            ? emerald.opacity(0.35) : gold.opacity(0.35)
    }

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
    let dataNote: String?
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
            for (prayer, time) in WidgetPrayerTimes.times(
                calc: calculator, on: day).ordered
            where prayer.isPrayer && time > now {
                // SMALL8: +1s, not +60s — the old entry left the
                // just-passed prayer showing as "next" (with a
                // dead countdown) for up to a minute after its
                // time. Next/previous treats at-or-before as
                // previous, so +1s flips it immediately.
                entries.append(makeEntry(at: time.addingTimeInterval(1), calculator: calculator))
            }
        }
        // City-midnight entry: date-gated counters (adhkar/salawat)
        // and the Hijri date flip to the new day without the app
        // being opened (build 92). +1s for the same SMALL8
        // reason: counters/Hijri flipped a minute late.
        let midnight = WidgetStore.nextMidnight(after: now)
        if midnight > now {
            entries.append(makeEntry(at: midnight.addingTimeInterval(1),
                                     calculator: calculator))
        }
        entries.sort { $0.date < $1.date }
        let refresh = min(midnight.addingTimeInterval(120),
                          Calendar.current.date(byAdding: .hour, value: 6, to: now) ?? now)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
    private func makeEntry(at date: Date, calculator: PrayerCalculator? = nil) -> SakinaEntry {
        let calculator = calculator ?? WidgetStore.calculator
        let (next, previous) = WidgetPrayerTimes.nextAndPrevious(
            calc: calculator, at: date)
        return SakinaEntry(date: date, cityName: WidgetStore.cityDisplayName,
                           nextPrayer: next.0, nextTime: next.1, previousTime: previous?.1,
                           today: WidgetPrayerTimes.times(
                               calc: calculator, on: date),
                           face: WidgetStore.face, style: WidgetStore.style,
                           dataNote: WidgetStore.dataNote(at: date))
    }
}

enum WFmt {
    /// Cached formatters (build 94): views called these in render
    /// and built a DateFormatter per call.
    private static var cache: [String: DateFormatter] = [:]
    private static let cacheLock = NSLock()
    private static func formatter(_ kind: String,
                                  _ build: (DateFormatter) -> Void)
        -> DateFormatter {
        let key = kind + "|" + L10n.lang + "|"
            + WidgetStore.city.timeZone.identifier
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let cached = cache[key] { return cached }
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang)
        f.timeZone = WidgetStore.city.timeZone
        build(f)
        cache[key] = f
        return f
    }
    static func time(_ date: Date) -> String {
        // City wall time, not device wall time (#12).
        formatter("time") { $0.timeStyle = .short; $0.dateStyle = .none }
            .string(from: date)
    }
    static func hijri(_ date: Date) -> String {
        formatter("hijri") {
            $0.calendar = Calendar(identifier: .islamicUmmAlQura)
            $0.dateStyle = .long
        }.string(from: date)
    }
    static func hijriShort(_ date: Date) -> String {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = WidgetStore.city.timeZone
        let day = cal.component(.day, from: date)
        let month = cal.component(.month, from: date)
        let year = cal.component(.year, from: date)
        if L10n.lang != "ar" {
            return formatter("hijriShort") {
                $0.calendar = Calendar(identifier: .islamicUmmAlQura)
                $0.dateFormat = "d MMMM yyyy"
            }.string(from: date)
        }
        let names = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
                     "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
        let name = (1...12).contains(month) ? names[month - 1] : ""
        return "\(L10n.num(day)) \(name) \(L10n.num(year))"
    }
    static func hijriMonthName(_ date: Date) -> String {
        formatter("hijriMonth") {
            $0.calendar = Calendar(identifier: .islamicUmmAlQura)
            $0.dateFormat = "MMMM"
        }.string(from: date)
    }
    static func verseOfDay(at date: Date) -> (String, String) {
        // Verse text stays Arabic (Quran); the reference localizes.
        let verses = [
            ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", L10n.t("verseRef1")),
            ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", L10n.t("verseRef2")),
            ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", L10n.t("verseRef3")),
            ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", L10n.t("verseRef4")),
            ("﴿فَاذْكُرُونِي أَذْكُرْكُمْ﴾", L10n.t("verseRef5"))
        ]
        var cal = Calendar.current; cal.timeZone = WidgetStore.city.timeZone
        let day = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        return verses[day % verses.count]
    }
    static func dhikrOfDay(at date: Date) -> String {
        let list = ["سبحان الله", "الحمد لله", "الله أكبر", "أستغفر الله", "لا إله إلا الله"]
        var cal = Calendar.current; cal.timeZone = WidgetStore.city.timeZone
        let day = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        return list[day % list.count]
    }
}

/// قوس الشمس: نقاط الصلوات الخمس على قوس ذهبي وقرص الشمس عند موضع اليوم الحالي.
struct SunArc: View {
    let entry: SakinaEntry
    @Environment(\.colorScheme) private var scheme
    private var dot: Color {
        WTheme.accent(style: entry.style, scheme: scheme, face: entry.face)
    }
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
                .stroke(dot.opacity(0.9), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                ForEach(prayers, id: \.prayer) { item in
                    let t = min(1, max(0, item.time.timeIntervalSince(start) / span))
                    let point = arcPoint(t: t, w: w, h: h)
                    Circle()
                        .fill(item.prayer == entry.nextPrayer ? dot : Color.clear)
                        .overlay(Circle().stroke(dot, lineWidth: 1.5))
                        .frame(width: item.prayer == entry.nextPrayer ? 13 : 7,
                               height: item.prayer == entry.nextPrayer ? 13 : 7)
                        .position(point)
                }
                let nowT = min(1, max(0, entry.date.timeIntervalSince(start) / span))
                Circle().fill(dot)
                    .frame(width: 16, height: 16)
                    .shadow(color: dot.opacity(0.8), radius: 6)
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
                    Text(item.prayer.localizedName).font(.caption2.weight(isNext ? .bold : .regular))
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

    private var fg: Color { WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face) }
    private var sub: Color { WTheme.secondary(style: entry.style, scheme: scheme, face: entry.face) }
    private var strong: Bool { entry.face != "calm" }

    var body: some View {
        content
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(L10n.t("nextPrayer")): \(entry.nextPrayer.localizedName), \(WFmt.time(entry.nextTime)), \(entry.cityName)\(entry.dataNote.map { ". " + $0 } ?? "")")
            .environment(\.layoutDirection, WidgetStore.layoutDirection)
            .containerBackground(for: .widget) {
                WTheme.background(style: entry.style, scheme: scheme, face: entry.face)
            }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            // Lock screen shows the stale/default note visibly,
            // not only in the accessibility label.
            Text(entry.dataNote.map {
                "\(entry.nextPrayer.localizedName) \(WFmt.time(entry.nextTime)) • \($0)"
            } ?? "\(entry.nextPrayer.localizedName) \(WFmt.time(entry.nextTime))")
            .lineLimit(1).minimumScaleFactor(0.7)
        case .accessoryCircular:
            VStack(spacing: 0) {
                Image(systemName: entry.dataNote == nil
                      ? "moon.fill" : "exclamationmark.triangle.fill")
                    .font(.caption2).foregroundStyle(WTheme.goldLight)
                Text(entry.nextPrayer.localizedName).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                CountdownText(entry: entry, size: 13)
                if let note = entry.dataNote {
                    Text(note).font(.system(size: 7)).lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.8)
                }
            }
            .widgetAccentable()
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: "moon.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                    Text("\(entry.nextPrayer.localizedName) \(WFmt.time(entry.nextTime))").font(.headline).lineLimit(1)
                }
                HStack(spacing: 4) {
                    Text(L10n.t("remainingWord")).font(.caption)
                    CountdownText(entry: entry, size: 14)
                }
                if let note = entry.dataNote {
                    Text(note).font(.caption2).foregroundStyle(.secondary)
                        .lineLimit(2).minimumScaleFactor(0.8)
                } else {
                    Text(WFmt.hijriShort(entry.date)).font(.caption2).foregroundStyle(.secondary)
                }
            }
            .widgetAccentable()
        case .systemSmall:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.t("nextPrayer")).font(.caption).foregroundStyle(sub)
                    Spacer()
                    Image(systemName: "moon.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                }
                Text(entry.nextPrayer.localizedName).font(.title.bold()).foregroundStyle(fg).lineLimit(1).minimumScaleFactor(0.85)
                Text(WFmt.time(entry.nextTime)).font(.headline).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                CountdownText(entry: entry, size: 20).foregroundStyle(fg)
                Spacer(minLength: 0)
                Text(WFmt.hijriShort(entry.date)).font(.caption2).foregroundStyle(sub).lineLimit(1)
                if let note = entry.dataNote {
                    Text(note).font(.caption2).foregroundStyle(sub).lineLimit(2)
                }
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
                Image(systemName: "moon.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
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
                Text(entry.nextPrayer.localizedName).font(.title.bold()).foregroundStyle(fg).lineLimit(1).minimumScaleFactor(0.85)
                CountdownText(entry: entry, size: 26).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(L10n.t("remainingWord")).font(.caption).foregroundStyle(sub)
            }
            PrayerRow(entry: entry, fg: fg)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub).lineLimit(1)
            }
        }
        .padding(4)
    }

    private var strongLarge: some View {
        VStack(spacing: 8) {
            header
            SunArc(entry: entry).frame(height: 84)
            Text(entry.nextPrayer.localizedName).font(.system(size: 40, weight: .bold)).foregroundStyle(fg)
            CountdownText(entry: entry, size: 34).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
            Text("\(L10n.t("remainingWord")) • \(WFmt.time(entry.nextTime))").font(.subheadline).foregroundStyle(sub)
            PrayerRow(entry: entry, fg: fg)
            Divider().overlay(WTheme.gold.opacity(0.4))
            VStack(spacing: 2) {
                Text(L10n.t("verseOfDayW")).font(.caption).foregroundStyle(sub)
                Text(WFmt.verseOfDay(at: entry.date).0).font(.headline).foregroundStyle(fg)
                    .multilineTextAlignment(.center).lineLimit(2)
                Text(WFmt.verseOfDay(at: entry.date).1).font(.caption).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
            }
            Text(WFmt.hijri(entry.date)).font(.caption).foregroundStyle(sub).lineLimit(1)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub).lineLimit(2)
            }
        }
        .padding(6)
    }

    private var calmMedium: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.nextPrayer.localizedName).font(.largeTitle.bold()).foregroundStyle(fg)
                Text(WFmt.time(entry.nextTime)).font(.title3).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
            }
            HStack(spacing: 6) {
                Text(L10n.t("afterWord")).font(.subheadline).foregroundStyle(sub)
                CountdownText(entry: entry, size: 24).foregroundStyle(fg)
            }
            Text(WFmt.hijri(entry.date)).font(.caption).foregroundStyle(sub).lineLimit(1)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub).lineLimit(1)
            }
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
                CountdownText(entry: entry, size: 20).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
            }
            ForEach(entry.today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                let isNext = item.prayer == entry.nextPrayer
                HStack {
                    Text(item.prayer.localizedName).font(.body.weight(isNext ? .bold : .regular))
                    if isNext {
                        Text(L10n.t("nextWord")).font(.caption2.bold())
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(WTheme.goldLight).foregroundStyle(.black).clipShape(Capsule())
                    }
                    Spacer()
                    Text(WFmt.time(item.time)).font(.body.weight(.semibold))
                }
                .foregroundStyle(isNext ? WTheme.accent(style: entry.style, scheme: scheme, face: entry.face) : fg)
                .padding(.vertical, 3)
            }
            Divider().overlay(WTheme.gold.opacity(0.4))
            Text(WFmt.verseOfDay(at: entry.date).0).font(.subheadline).foregroundStyle(fg).lineLimit(2)
            Text("\(WFmt.hijriShort(entry.date)) • \(L10n.t("dhikrOfDayW")): \(WFmt.dhikrOfDay(at: entry.date))")
                .font(.caption).foregroundStyle(sub).lineLimit(1)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub).lineLimit(2)
            }
        }
        .padding(6)
    }
}

struct VerseEntry: TimelineEntry {
    let date: Date
    let style: String
    let face: String
    let dataNote: String?
}

struct VerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> VerseEntry { makeEntry(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }
    private func makeEntry(at date: Date) -> VerseEntry {
        VerseEntry(date: date, style: WidgetStore.style,
                   face: WidgetStore.face,
                   dataNote: WidgetStore.dataNote(at: date))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        let now = Date()
        let midnight = WidgetStore.nextMidnight(after: now)
        completion(Timeline(entries: [makeEntry(at: now),
                                      makeEntry(at: midnight.addingTimeInterval(1))],
                            policy: .after(midnight.addingTimeInterval(120))))
    }
}

struct VerseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: VerseEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: entry.face)
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "moon.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(L10n.t("verseOfDayW")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            if family == .systemSmall {
                Spacer(minLength: 0)
                Text(WFmt.verseOfDay(at: entry.date).0).font(.headline.bold()).foregroundStyle(fg)
                    .multilineTextAlignment(.center).lineLimit(4)
                Text(WFmt.verseOfDay(at: entry.date).1).font(.caption2.bold()).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                Text(WFmt.verseOfDay(at: entry.date).0).font(.title3.bold()).foregroundStyle(fg)
                    .multilineTextAlignment(.center).lineLimit(3)
                Text(WFmt.verseOfDay(at: entry.date).1).font(.caption.bold())
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(WTheme.goldLight).foregroundStyle(.black).clipShape(Capsule())
                Spacer(minLength: 0)
            }
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub)
                    .multilineTextAlignment(.center).lineLimit(2)
            }
        }
        .padding(6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(L10n.t("verseOfDayW")): \(WFmt.verseOfDay(at: entry.date).0) \(WFmt.verseOfDay(at: entry.date).1)\(entry.dataNote.map { ". " + $0 } ?? "")")
        .environment(\.layoutDirection, WidgetStore.layoutDirection)
        .containerBackground(for: .widget) {
            WTheme.background(style: entry.style, scheme: scheme, face: entry.face)
        }
    }
}

struct SakinaPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaPrayerWidget", provider: SakinaProvider()) { entry in
            SakinaWidgetView(entry: entry)
                .widgetURL(URL(string: "sakina://prayer"))
        }
        .configurationDisplayName(L10n.t("prayerWidgetName"))
        .description(L10n.t("prayerWidgetDesc"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct SakinaVerseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaVerseWidget", provider: VerseProvider()) { entry in
            VerseWidgetView(entry: entry)
                .widgetURL(URL(string: "sakina://mushaf"))
        }
        .configurationDisplayName(L10n.t("verseOfDayW"))
        .description(L10n.t("verseWidgetDesc"))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - سبحة / أيام بيض / تقويم هجري (من معاينة الموقع، بيانات حقيقية)

/// Counter snapshot taken by the provider (build 94): views used
/// to read App Group defaults in render, and a post-midnight entry
/// built the day before must read date-gated counters as 0.
struct SimpleEntry: TimelineEntry {
    let date: Date
    let style: String
    let face: String
    let tasbeehCount: Int
    let tasbeehTotal: Int
    let tasbeehGoal: Int
    let adhkarDone: Int
    let adhkarTotal: Int
    let salawat: Int
    let khatmaPages: Int
    let dataNote: String?
    static func make(at date: Date) -> SimpleEntry {
        let defaults = WidgetStore.defaults
        let sections = defaults?.integer(
            forKey: "sakina.adhkarSectionsTotal") ?? 0
        return SimpleEntry(
            date: date, style: WidgetStore.style, face: WidgetStore.face,
            tasbeehCount: max(0, defaults?.integer(
                forKey: "sakina.tasbeehCount") ?? 0),
            tasbeehTotal: max(0, defaults?.integer(
                forKey: "sakina.tasbeehTotal") ?? 0),
            tasbeehGoal: WidgetStore.tasbeehGoal,
            adhkarDone: WidgetStore.adhkarDone(at: date),
            adhkarTotal: sections > 0 ? sections : 10,
            salawat: WidgetStore.salawatCount(at: date),
            khatmaPages: max(0, defaults?.integer(
                forKey: "sakina.khatmaPages") ?? 0),
            dataNote: WidgetStore.dataNote(at: date))
    }
    /// Ring fraction: exactly at the goal the ring is FULL, not
    /// empty (count % goal == 0 previously drew 0).
    var tasbeehFraction: Double {
        let goal = max(1, tasbeehGoal)
        if tasbeehCount > 0 && tasbeehCount % goal == 0 { return 1 }
        return Double(tasbeehCount % goal) / Double(goal)
    }
}
struct SimpleProvider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry { SimpleEntry.make(at: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(SimpleEntry.make(at: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let now = Date()
        let midnight = WidgetStore.nextMidnight(after: now)
        // Entry just after city midnight so date-gated counters read
        // 0 on the new day without the app being opened.
        completion(Timeline(entries: [SimpleEntry.make(at: now),
                                      SimpleEntry.make(
                                          at: midnight.addingTimeInterval(1))],
                            policy: .after(midnight.addingTimeInterval(120))))
    }
}

struct TasbeehWidgetView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family
    let entry: SimpleEntry
    var body: some View {
        if family == .accessoryCircular {
            let count = entry.tasbeehCount
            return AnyView(ZStack {
                Circle().stroke(Color.white.opacity(0.35), lineWidth: 5)
                Circle().trim(from: 0, to: entry.tasbeehFraction)
                    .stroke(WTheme.goldLight, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(L10n.num(count)).font(.headline.bold()).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.75)
                    Text(L10n.t("tasbeehW")).font(.caption2)
                    if entry.dataNote != nil {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 8))
                    }
                }
            }
            .padding(2)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(L10n.t("tasbeeh")): \(L10n.num(count)), \(L10n.t("totalWord")) \(L10n.num(entry.tasbeehTotal))\(entry.dataNote.map { ". " + $0 } ?? "")")
            .containerBackground(for: .widget) { Color.clear })
        }
        return AnyView(tasbeehBody)
    }
    var tasbeehBody: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: entry.face)
        let count = entry.tasbeehCount
        let total = entry.tasbeehTotal
        return VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "circle.grid.cross.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(L10n.t("tasbeeh")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            ZStack {
                Circle().stroke(WTheme.track(style: entry.style, scheme: scheme,
                                              face: entry.face), lineWidth: 6)
                Circle().trim(from: 0, to: entry.tasbeehFraction)
                    .stroke(WTheme.accent(style: entry.style, scheme: scheme,
                                          face: entry.face),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(L10n.num(count)).font(.title2.bold()).foregroundStyle(fg).monospacedDigit()
            }
            .frame(width: 74, height: 74)
            Text("\(L10n.t("totalWord")) \(L10n.num(total))").font(.caption2).foregroundStyle(sub)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub)
                    .multilineTextAlignment(.center).lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(L10n.t("tasbeeh")): \(L10n.num(count)), \(L10n.t("totalWord")) \(L10n.num(total))\(entry.dataNote.map { ". " + $0 } ?? "")")
        .environment(\.layoutDirection, WidgetStore.layoutDirection)
        .containerBackground(for: .widget) { WTheme.background(style: entry.style, scheme: scheme, face: entry.face) }
    }
}

struct WhiteDaysWidgetView: View {
    @Environment(\.colorScheme) private var scheme
    let entry: SimpleEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: entry.face)
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = WidgetStore.city.timeZone
        let day = cal.component(.day, from: entry.date)
        let inside = (13...15).contains(day)
        var left = 0
        if !inside {
            for offset in 1...32
            where cal.date(byAdding: .day, value: offset, to: entry.date)
                .map({ cal.component(.day, from: $0) }) == 13 {
                left = offset; break
            }
        }
        return VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "moon.stars.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(L10n.t("whiteDaysW")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                ForEach([13, 14, 15], id: \.self) { d in
                    Text(L10n.num(d)).font(.headline.bold())
                        .frame(width: 38, height: 38)
                        .background(day == d ? WTheme.goldLight
                            : WTheme.track(style: entry.style, scheme: scheme,
                                           face: entry.face))
                        .foregroundStyle(day == d ? .black : fg)
                        .clipShape(Circle())
                }
            }
            Text(inside ? "\(L10n.t("whiteDaysW")) 🌕" : "\(L10n.t("remainingWord")) \(L10n.num(left)) \(L10n.t("daysWord"))")
                .font(.subheadline.bold()).foregroundStyle(fg)
            Text(WFmt.hijriShort(entry.date)).font(.caption2).foregroundStyle(sub)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub)
                    .multilineTextAlignment(.center).lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(L10n.t("whiteDaysW")): \(inside ? L10n.t("whiteDaysW") : "\(L10n.t("remainingWord")) \(L10n.num(left)) \(L10n.t("daysWord"))"), \(WFmt.hijriShort(entry.date))\(entry.dataNote.map { ". " + $0 } ?? "")")
        .environment(\.layoutDirection, WidgetStore.layoutDirection)
        .containerBackground(for: .widget) { WTheme.background(style: entry.style, scheme: scheme, face: entry.face) }
    }
}

struct HijriWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: SimpleEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: entry.face)
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = WidgetStore.city.timeZone
        let day = cal.component(.day, from: entry.date)
        let month = cal.component(.month, from: entry.date)
        let year = cal.component(.year, from: entry.date)
        let names = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
                     "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
        if family == .accessoryRectangular {
            return AnyView(VStack(alignment: .leading, spacing: 1) {
                Text(WFmt.hijriShort(entry.date))
                    .font(.headline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                Text("\(L10n.num(year)) \(L10n.t("hijriShortW"))").font(.caption).foregroundStyle(sub)
                if let note = entry.dataNote {
                    Text(note).font(.caption2).foregroundStyle(sub)
                        .lineLimit(2).minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(L10n.t("hijriCalendar")): \(WFmt.hijriShort(entry.date))\(entry.dataNote.map { ". " + $0 } ?? "")")
            .environment(\.layoutDirection, WidgetStore.layoutDirection)
            .containerBackground(for: .widget) { Color.clear })
        }
        return AnyView(VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "calendar").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(L10n.t("hijriCalendar")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            Text(L10n.num(day)).font(.system(size: family == .systemSmall ? 44 : 56, weight: .bold))
                .foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme,
                                            face: entry.face)).monospacedDigit()
            Text(L10n.lang == "ar" && (1...12).contains(month) ? names[month - 1]
                 : WFmt.hijriMonthName(entry.date)).font(.headline).foregroundStyle(fg)
            Text("\(L10n.num(year)) \(L10n.t("hijriShortW"))").font(.subheadline).foregroundStyle(sub)
            if family != .systemSmall {
                Text(WFmt.hijri(entry.date)).font(.caption).foregroundStyle(sub).lineLimit(1)
            }
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub)
                    .multilineTextAlignment(.center).lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(L10n.t("hijriCalendar")): \(WFmt.hijri(entry.date))\(entry.dataNote.map { ". " + $0 } ?? "")")
        .environment(\.layoutDirection, WidgetStore.layoutDirection)
        .containerBackground(for: .widget) { WTheme.background(style: entry.style, scheme: scheme, face: entry.face) })
    }
}

struct SakinaTasbeehWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaTasbeehWidget", provider: SimpleProvider()) { entry in
            TasbeehWidgetView(entry: entry)
                .widgetURL(URL(string: "sakina://tasbeeh"))
        }
        .configurationDisplayName(L10n.t("tasbeehWidgetName"))
        .description(L10n.t("tasbeehWidgetDesc"))
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}
struct SakinaWhiteDaysWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaWhiteDaysWidget", provider: SimpleProvider()) { entry in
            WhiteDaysWidgetView(entry: entry)
                .widgetURL(URL(string: "sakina://calendar"))
        }
        .configurationDisplayName(L10n.t("whiteDaysW"))
        .description(L10n.t("whiteDaysWidgetDesc"))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
struct SakinaHijriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaHijriWidget", provider: SimpleProvider()) { entry in
            HijriWidgetView(entry: entry)
                .widgetURL(URL(string: "sakina://calendar"))
        }
        .configurationDisplayName(L10n.t("hijriCalendar"))
        .description(L10n.t("hijriWidgetDesc"))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct CounterWidgetView: View {
    let entry: SimpleEntry
    let title: String
    let icon: String
    /// Snapshot value from the provider (date-gated there against
    /// the entry's day); the view reads no defaults in render.
    let value: Int
    let suffix: String
    var ringTotal: Int = 0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family
    private var calm: Bool { entry.face == "calm" }
    /// Khatma pages past 604 (a second khatma) must not read
    /// >100% or "700/604" (build 94).
    private var shownValue: Int {
        ringTotal > 0 ? min(max(0, value), ringTotal) : max(0, value)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: icon).foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(title).font(.caption.bold()).lineLimit(1)
            }
            if ringTotal > 0, family != .accessoryCircular {
                ZStack {
                    Circle().stroke(WTheme.track(style: entry.style, scheme: scheme,
                                                  face: entry.face), lineWidth: 7)
                    Circle().trim(from: 0, to: Double(shownValue) / Double(ringTotal))
                        .stroke(WTheme.accent(style: entry.style, scheme: scheme,
                                              face: entry.face),
                                style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text(L10n.percent(shownValue * 100 / ringTotal)).font(.title3.bold()).monospacedDigit()
                        Text("\(L10n.num(shownValue))/\(L10n.num(ringTotal))").font(.caption2).monospacedDigit()
                    }
                }
                .frame(width: 82, height: 82)
            } else {
                Text(L10n.num(shownValue)).font(.system(size: family == .accessoryCircular ? 20 : 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            if !suffix.isEmpty { Text(suffix).font(.caption2).opacity(0.8).lineLimit(3) }
            if let note = entry.dataNote {
                // Visible on lock families too (was excluded):
                // a stale counter must not read as today's.
                Text(note)
                    .font(family == .accessoryCircular
                          ? .system(size: 7) : .caption2)
                    .opacity(0.8)
                    .lineLimit(family == .accessoryCircular ? 3 : 2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(L10n.num(shownValue)) \(suffix)\(entry.dataNote.map { ". " + $0 } ?? "")")
        .foregroundStyle(calm && scheme != .dark ? WTheme.emeraldDeep
                         : WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face))
        .environment(\.layoutDirection, WidgetStore.layoutDirection)
        .containerBackground(for: .widget) {
            if calm {
                LinearGradient(colors: scheme == .dark ? [Color(red: 0.08, green: 0.16, blue: 0.13)] : [.white],
                               startPoint: .top, endPoint: .bottom)
            } else {
                WTheme.background(style: entry.style, scheme: scheme, face: entry.face)
            }
        }
    }
}
struct SakinaAdhkarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaAdhkarWidget", provider: SimpleProvider()) { entry in
            CounterWidgetView(entry: entry, title: L10n.t("adhkar"), icon: "hands.sparkles.fill",
                              value: entry.adhkarDone,
                              suffix: "\(L10n.num(entry.adhkarDone))/\(L10n.num(entry.adhkarTotal)) \(L10n.t("sectionsDoneToday"))")
                .widgetURL(URL(string: "sakina://adhkar"))
        }
        .configurationDisplayName(L10n.t("adhkarWidgetName"))
        .description(L10n.t("adhkarWidgetDesc"))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}
struct SakinaSalawatWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaSalawatWidget", provider: SimpleProvider()) { entry in
            CounterWidgetView(entry: entry, title: L10n.t("salawat"), icon: "heart.fill",
                              value: entry.salawat, suffix: L10n.t("todayWord"))
                .widgetURL(URL(string: "sakina://salawat"))
        }
        .configurationDisplayName(L10n.t("salawat"))
        .description(L10n.t("salawatWidgetDesc"))
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}
struct SakinaKhatmaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaKhatmaWidget", provider: SimpleProvider()) { entry in
            CounterWidgetView(entry: entry, title: L10n.t("khatma"), icon: "book.pages.fill",
                              value: entry.khatmaPages, suffix: L10n.t("pagesOf604"),
                              ringTotal: 604)
                .widgetURL(URL(string: "sakina://khatma"))
        }
        .configurationDisplayName(L10n.t("khatmaWidgetName"))
        .description(L10n.t("khatmaWidgetDesc"))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}


struct DhikrWidgetView: View {
    @Environment(\.colorScheme) private var scheme
    let entry: SimpleEntry
    var body: some View {
        let fg = WTheme.foreground(style: entry.style, scheme: scheme, face: entry.face)
        let sub = WTheme.secondary(style: entry.style, scheme: scheme, face: entry.face)
        let done = entry.adhkarDone
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "hands.sparkles.fill").foregroundStyle(WTheme.accent(style: entry.style, scheme: scheme, face: entry.face))
                Text(L10n.t("dhikrOfDayW")).font(.caption).foregroundStyle(sub)
                Spacer()
            }
            Spacer(minLength: 0)
            Text(WFmt.dhikrOfDay(at: entry.date)).font(.title3.bold()).foregroundStyle(fg)
                .multilineTextAlignment(.center).lineLimit(2)
            Text("\(L10n.t("sectionsDoneToday")): \(L10n.num(done))/\(L10n.num(entry.adhkarTotal))")
                .font(.caption2).foregroundStyle(sub)
            if let note = entry.dataNote {
                Text(note).font(.caption2).foregroundStyle(sub)
                    .multilineTextAlignment(.center).lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(L10n.t("dhikrOfDayW")): \(WFmt.dhikrOfDay(at: entry.date)), \(L10n.t("sectionsDoneToday")) \(L10n.num(done))/\(L10n.num(entry.adhkarTotal))\(entry.dataNote.map { ". " + $0 } ?? "")")
        .environment(\.layoutDirection, WidgetStore.layoutDirection)
        .containerBackground(for: .widget) {
            WTheme.background(style: entry.style, scheme: scheme, face: entry.face)
        }
    }
}
struct SakinaDhikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SakinaDhikrWidget", provider: SimpleProvider()) { entry in
            DhikrWidgetView(entry: entry)
                .widgetURL(URL(string: "sakina://adhkar"))
        }
        .configurationDisplayName(L10n.t("dhikrOfDayW"))
        .description(L10n.t("dhikrWidgetDesc"))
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
