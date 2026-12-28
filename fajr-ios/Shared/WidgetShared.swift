import Foundation
import SwiftUI
import AppIntents
#if canImport(ActivityKit)
import ActivityKit
#endif


enum FajrWidgetKeys {
    static let city = "fajr.city"
    static let lat = "fajr.lat"
    static let lon = "fajr.lon"
    static let timeZoneID = "fajr.timeZoneID"
    static let method = "fajr.method"
    static let madhab = "fajr.madhab"
    static let hour24 = "fajr.hour24"
    static let arabicNumerals = "fajr.arabicNumerals"
    static let adjustments = "fajr.adjustments"
    static let palette = "fajr.palette"
    static let salawatCount = "fajr.salawat.count"
    static let salawatGoal = "fajr.salawat.goal"
    static let salawatDay = "fajr.salawat.day"
    static let salawatText = "fajr.salawat.text"
    static let prayed = "fajr.prayed"
    static let prayedDay = "fajr.prayedDay"
    static let prayedUpdated = "fajr.prayedUpdated"
    static let wardDone = "fajr.wardDone"
    static let wardDay = "fajr.wardDay"
    static let bookmarkSurah = "fajr.bookmarkSurah"
    static let bookmarkAyah = "fajr.bookmarkAyah"
    static let tasbeehPhrase = "fajr.tasbeehPhrase"
    static let tasbeehTarget = "fajr.tasbeehTarget"
    static let tasbeehTotal = "fajr.tasbeehTotal"
    static let tasbeehWidgetCount = "fajr.widget.tasbeehCount"
    static let adhkarDone = "fajr.widget.adhkarDone"
    static let adhkarTotal = "fajr.widget.adhkarTotal"
    static let adhkarDay = "fajr.widget.adhkarDay"
    static let showCountdown = "fajr.widget.showCountdown"
    static let showHijri = "fajr.widget.showHijri"
    static let style = "fajr.widget.style"          // solid / glass
    static let liveActivity = "fajr.widget.liveActivity"
}

enum FajrWidgetData {
    static var defaults: UserDefaults { SharedStore.defaults }

    static func dayKey(_ date: Date, _ tz: TimeZone) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = tz
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }
}

struct FajrSnapshot {
    var date: Date
    var cityName: String
    var latitude: Double
    var longitude: Double
    var timeZone: TimeZone
    var times: DayPrayerTimes
    var nextPrayer: Prayer
    var nextTime: Date
    var previousTime: Date
    var hour24: Bool
    var arabicNumerals: Bool
    var paletteID: Int
    var salawatCount: Int
    var salawatGoal: Int
    var salawatText: String
    var prayedSet: Set<String>
    var wardDone: Int
    var bookmarkSurah: Int
    var bookmarkAyah: Int
    var tasbeehPhrase: String
    var tasbeehTarget: Int
    var tasbeehTotal: Int
    var tasbeehWidgetCount: Int
    var adhkarDone: Int
    var adhkarTotal: Int
    var showCountdown: Bool
    var showHijri: Bool
    var glass: Bool

    var calculator: PrayerCalculator {
        let d = FajrWidgetData.defaults
        let method = CalculationMethod(rawValue: d.string(forKey: FajrWidgetKeys.method) ?? "") ?? .egyptian
        let madhab = AsrMadhab(rawValue: d.string(forKey: FajrWidgetKeys.madhab) ?? "") ?? .standard
        return PrayerCalculator(latitude: latitude, longitude: longitude,
                                method: method, madhab: madhab, timeZone: timeZone)
    }
    var qiblaBearing: Double { calculator.qiblaBearing }

    func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeZone = timeZone
        f.locale = Locale(identifier: arabicNumerals ? "ar_EG" : "en_US_POSIX")
        f.dateFormat = hour24 ? "HH:mm" : "h:mm a"
        var s = f.string(from: date)
        if !hour24 && !arabicNumerals {
            s = s.replacingOccurrences(of: "AM", with: "ص")
                 .replacingOccurrences(of: "PM", with: "م")
        }
        return s
    }

    var hijriString: String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "ar")
        f.timeZone = timeZone
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: date) + " هـ"
    }
    var hijriDay: Int {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = timeZone
        return cal.component(.day, from: date)
    }
    var hijriMonth: Int {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = timeZone
        return cal.component(.month, from: date)
    }
    /// Days until 1 Ramadan (real Umm al-Qura calendar), 0 in Ramadan.
    var daysToRamadan: Int {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = timeZone
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        guard let year = comps.year, let month = comps.month else { return 0 }
        if month == 9 { return 0 }
        let targetYear = month < 9 ? year : year + 1
        var target = DateComponents()
        target.year = targetYear; target.month = 9; target.day = 1
        guard let ramadan = cal.date(from: target) else { return 0 }
        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: date),
                                      to: cal.startOfDay(for: ramadan)).day ?? 0
        return max(days, 0)
    }
    var isRamadan: Bool { hijriMonth == 9 }

    /// 0...1 progress of the sun between sunrise and maghrib.
    var sunFraction: Double {
        let rise = times.time(for: .sunrise)
        let set = times.time(for: .maghrib)
        guard set > rise else { return 0 }
        return min(max(date.timeIntervalSince(rise) / set.timeIntervalSince(rise), 0), 1)
    }
    var nextProgress: Double {
        let total = nextTime.timeIntervalSince(previousTime)
        guard total > 0 else { return 0 }
        return min(max(date.timeIntervalSince(previousTime) / total, 0), 1)
    }
    var ayahOfDay: (String, String) {
        let list = FajrWidgetContent.ayahs
        return list[dayIndex % list.count]
    }
    var duaOfDay: (String, String) {
        let list = FajrWidgetContent.duas
        return list[dayIndex % list.count]
    }
    private var dayIndex: Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal.ordinality(of: .day, in: .year, for: date) ?? 1
    }

    static func load(date: Date = Date(),
                     configCity: FajrCityChoice? = nil,
                     configCountdown: Bool? = nil,
                     configHijri: Bool? = nil,
                     configGlass: Bool? = nil) -> FajrSnapshot {
        let d = FajrWidgetData.defaults
        var cityName = d.string(forKey: FajrWidgetKeys.city) ?? CityPreset.cairo.name
        var lat = d.object(forKey: FajrWidgetKeys.lat) as? Double ?? CityPreset.cairo.latitude
        var lon = d.object(forKey: FajrWidgetKeys.lon) as? Double ?? CityPreset.cairo.longitude
        var tz = TimeZone(identifier: d.string(forKey: FajrWidgetKeys.timeZoneID) ?? "")
            ?? CityPreset.timeZone(forCityName: cityName)
        if let choice = configCity, choice != .appCity,
           let preset = CityPreset.all.first(where: { $0.name == choice.cityName }) {
            cityName = preset.name; lat = preset.latitude; lon = preset.longitude
            tz = preset.timeZone
        }
        let method = CalculationMethod(rawValue: d.string(forKey: FajrWidgetKeys.method) ?? "") ?? .egyptian
        let madhab = AsrMadhab(rawValue: d.string(forKey: FajrWidgetKeys.madhab) ?? "") ?? .standard
        let calc = PrayerCalculator(latitude: lat, longitude: lon,
                                    method: method, madhab: madhab, timeZone: tz)
        let adjustments = d.string(forKey: FajrWidgetKeys.adjustments) ?? ""
        func adjusted(_ base: DayPrayerTimes) -> DayPrayerTimes {
            var result = base
            for part in adjustments.split(separator: ",") {
                let kv = part.split(separator: ":")
                if kv.count == 2, let prayer = Prayer(rawValue: String(kv[0])),
                   let minutes = Int(kv[1]), let t = result.times[prayer] {
                    result.times[prayer] = t.addingTimeInterval(Double(minutes) * 60)
                }
            }
            return result
        }
        let today = adjusted(calc.times(on: date))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        var nextPrayer: Prayer = .fajr
        var nextTime = today.time(for: .fajr)
        var previousTime = today.time(for: .isha)
        var found = false
        for (prayer, time) in today.ordered where prayer.isPrayer {
            if time > date {
                nextPrayer = prayer; nextTime = time; found = true
                break
            }
            previousTime = time
        }
        if !found {
            let tomorrow = cal.date(byAdding: .day, value: 1, to: date) ?? date
            nextPrayer = .fajr
            nextTime = adjusted(calc.times(on: tomorrow)).time(for: .fajr)
            previousTime = today.time(for: .isha)
        }
        let key = FajrWidgetData.dayKey(date, tz)
        let salawatToday = d.string(forKey: FajrWidgetKeys.salawatDay) == key
            ? d.integer(forKey: FajrWidgetKeys.salawatCount) : 0
        let prayedToday = d.string(forKey: FajrWidgetKeys.prayedDay) == key
            ? Set((d.string(forKey: FajrWidgetKeys.prayed) ?? "")
                    .split(separator: ",").map(String.init)) : []
        let adhkarToday = d.string(forKey: FajrWidgetKeys.adhkarDay) == key
        let phrases = FajrWidgetContent.tasbeehPhrases
        let phraseIndex = min(max(d.integer(forKey: FajrWidgetKeys.tasbeehPhrase), 0),
                              phrases.count - 1)
        return FajrSnapshot(
            date: date, cityName: cityName, latitude: lat, longitude: lon,
            timeZone: tz, times: today, nextPrayer: nextPrayer,
            nextTime: nextTime, previousTime: previousTime,
            hour24: d.bool(forKey: FajrWidgetKeys.hour24),
            arabicNumerals: d.bool(forKey: FajrWidgetKeys.arabicNumerals),
            paletteID: d.integer(forKey: FajrWidgetKeys.palette),
            salawatCount: salawatToday,
            salawatGoal: max(d.object(forKey: FajrWidgetKeys.salawatGoal) as? Int ?? 100, 1),
            salawatText: d.string(forKey: FajrWidgetKeys.salawatText)
                ?? "اللهم صلِّ وسلِّم على نبينا محمد ﷺ",
            prayedSet: prayedToday,
            wardDone: d.string(forKey: FajrWidgetKeys.wardDay) == key
                ? d.integer(forKey: FajrWidgetKeys.wardDone) : 0,
            bookmarkSurah: max(d.object(forKey: FajrWidgetKeys.bookmarkSurah) as? Int ?? 1, 1),
            bookmarkAyah: max(d.object(forKey: FajrWidgetKeys.bookmarkAyah) as? Int ?? 1, 1),
            tasbeehPhrase: phrases[phraseIndex],
            tasbeehTarget: max(d.object(forKey: FajrWidgetKeys.tasbeehTarget) as? Int ?? 33, 1),
            tasbeehTotal: d.integer(forKey: FajrWidgetKeys.tasbeehTotal),
            tasbeehWidgetCount: d.integer(forKey: FajrWidgetKeys.tasbeehWidgetCount),
            adhkarDone: adhkarToday ? d.integer(forKey: FajrWidgetKeys.adhkarDone) : 0,
            adhkarTotal: adhkarToday ? max(d.integer(forKey: FajrWidgetKeys.adhkarTotal), 1) : 6,
            showCountdown: configCountdown
                ?? (d.object(forKey: FajrWidgetKeys.showCountdown) as? Bool ?? true),
            showHijri: configHijri
                ?? (d.object(forKey: FajrWidgetKeys.showHijri) as? Bool ?? true),
            glass: configGlass
                ?? ((d.string(forKey: FajrWidgetKeys.style) ?? "solid") == "glass"))
    }
}

enum FajrWidgetContent {
    static let tasbeehPhrases = ["سبحان الله", "الحمد لله", "الله أكبر",
                                 "لا إله إلا الله", "أستغفر الله",
                                 "سبحان الله وبحمده", "اللهم صلِّ على محمد ﷺ"]
    static let ayahs: [(String, String)] = [
        ("﴿وَقُرْآنَ الْفَجْرِ ۖ إِنَّ قُرْآنَ الْفَجْرِ كَانَ مَشْهُودًا﴾", "الإسراء ٧٨"),
        ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", "الرعد ٢٨"),
        ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", "الشرح ٦"),
        ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", "طه ١١٤"),
        ("﴿فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ﴾", "البقرة ١٥٢"),
        ("﴿وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا﴾", "الطلاق ٢"),
        ("﴿إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ﴾", "الأحزاب ٥٦")
    ]
    static let duas: [(String, String)] = [
        ("دعاء الهم والحزن", "اللهم إني أعوذ بك من الهم والحزن، والعجز والكسل، والبخل والجبن، وضلع الدين وغلبة الرجال"),
        ("دعاء الرزق", "اللهم اكفني بحلالك عن حرامك، وأغنني بفضلك عمن سواك"),
        ("دعاء الثبات", "يا مقلب القلوب ثبت قلبي على دينك"),
        ("دعاء العافية", "اللهم إني أسألك العفو والعافية في الدنيا والآخرة"),
        ("دعاء العلم", "اللهم انفعني بما علمتني، وعلمني ما ينفعني، وزدني علمًا"),
        ("دعاء الوالدين", "رب اغفر لي ولوالدي، رب ارحمهما كما ربياني صغيرًا")
    ]
}

// MARK: - Widget configuration (long-press edit)

enum FajrCityChoice: String, AppEnum {
    case appCity, cairo, giza, alexandria, mansoura, tanta, asyut, luxor, aswan
    case makkah, madinah, riyadh, jeddah, dubai, abuDhabi, kuwait, doha, amman, jerusalem
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "المدينة" }
    static var caseDisplayRepresentations: [FajrCityChoice: DisplayRepresentation] = [
        .appCity: "مدينة التطبيق", .cairo: "القاهرة", .giza: "الجيزة",
        .alexandria: "الإسكندرية", .mansoura: "المنصورة", .tanta: "طنطا",
        .asyut: "أسيوط", .luxor: "الأقصر", .aswan: "أسوان",
        .makkah: "مكة المكرمة", .madinah: "المدينة المنورة", .riyadh: "الرياض",
        .jeddah: "جدة", .dubai: "دبي", .abuDhabi: "أبوظبي",
        .kuwait: "الكويت", .doha: "الدوحة", .amman: "عمّان", .jerusalem: "القدس"
    ]
    var cityName: String {
        switch self {
        case .appCity: return ""
        case .cairo: return "القاهرة"
        case .giza: return "الجيزة"
        case .alexandria: return "الإسكندرية"
        case .mansoura: return "المنصورة"
        case .tanta: return "طنطا"
        case .asyut: return "أسيوط"
        case .luxor: return "الأقصر"
        case .aswan: return "أسوان"
        case .makkah: return "مكة المكرمة"
        case .madinah: return "المدينة المنورة"
        case .riyadh: return "الرياض"
        case .jeddah: return "جدة"
        case .dubai: return "دبي"
        case .abuDhabi: return "أبوظبي"
        case .kuwait: return "الكويت"
        case .doha: return "الدوحة"
        case .amman: return "عمّان"
        case .jerusalem: return "القدس"
        }
    }
}

enum FajrWidgetStyleChoice: String, AppEnum {
    case appStyle, solid, glass
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "المظهر" }
    static var caseDisplayRepresentations: [FajrWidgetStyleChoice: DisplayRepresentation] = [
        .appStyle: "حسب إعدادات التطبيق", .solid: "مصمت", .glass: "زجاجي"
    ]
}

struct FajrWidgetConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "تخصيص ويدجت فجر"
    static var description = IntentDescription("المدينة والعدّاد والتاريخ الهجري ومظهر الويدجت")
    @Parameter(title: "المدينة", default: .appCity)
    var city: FajrCityChoice
    @Parameter(title: "إظهار العدّاد", default: true)
    var showCountdown: Bool
    @Parameter(title: "إظهار التاريخ الهجري", default: true)
    var showHijri: Bool
    @Parameter(title: "المظهر", default: .appStyle)
    var style: FajrWidgetStyleChoice
    init() {}
}

// MARK: - Interactive intents (widget buttons + Control Center)

struct FajrTasbeehIntent: AppIntent {
    static var title: LocalizedStringResource = "سبّح"
    static var description = IntentDescription("زيادة عدّاد السبحة في ويدجت فجر")
    init() {}
    func perform() async throws -> some IntentResult {
        let d = FajrWidgetData.defaults
        let target = max(d.object(forKey: FajrWidgetKeys.tasbeehTarget) as? Int ?? 33, 1)
        var count = d.integer(forKey: FajrWidgetKeys.tasbeehWidgetCount) + 1
        if count > target { count = 1 }
        d.set(count, forKey: FajrWidgetKeys.tasbeehWidgetCount)
        d.set(d.integer(forKey: FajrWidgetKeys.tasbeehTotal) + 1,
              forKey: FajrWidgetKeys.tasbeehTotal)
        return .result()
    }
}

struct FajrSalawatIntent: AppIntent {
    static var title: LocalizedStringResource = "صلِّ على النبي ﷺ"
    static var description = IntentDescription("زيادة عدّاد الصلاة على النبي ﷺ اليوم")
    init() {}
    func perform() async throws -> some IntentResult {
        let d = FajrWidgetData.defaults
        let city = d.string(forKey: FajrWidgetKeys.city) ?? CityPreset.cairo.name
        let key = FajrWidgetData.dayKey(Date(), CityPreset.timeZone(forCityName: city))
        if d.string(forKey: FajrWidgetKeys.salawatDay) != key {
            d.set(key, forKey: FajrWidgetKeys.salawatDay)
            d.set(0, forKey: FajrWidgetKeys.salawatCount)
        }
        d.set(d.integer(forKey: FajrWidgetKeys.salawatCount) + 1,
              forKey: FajrWidgetKeys.salawatCount)
        return .result()
    }
}

struct FajrAdhkarIntent: AppIntent {
    static var title: LocalizedStringResource = "أتممت ذِكرًا"
    static var description = IntentDescription("تسجيل إتمام ذِكر في ويدجت أذكار فجر")
    init() {}
    func perform() async throws -> some IntentResult {
        let d = FajrWidgetData.defaults
        let city = d.string(forKey: FajrWidgetKeys.city) ?? CityPreset.cairo.name
        let key = FajrWidgetData.dayKey(Date(), CityPreset.timeZone(forCityName: city))
        if d.string(forKey: FajrWidgetKeys.adhkarDay) != key {
            d.set(key, forKey: FajrWidgetKeys.adhkarDay)
            d.set(0, forKey: FajrWidgetKeys.adhkarDone)
            if d.integer(forKey: FajrWidgetKeys.adhkarTotal) < 1 {
                d.set(6, forKey: FajrWidgetKeys.adhkarTotal)
            }
        }
        let total = max(d.integer(forKey: FajrWidgetKeys.adhkarTotal), 1)
        let done = min(d.integer(forKey: FajrWidgetKeys.adhkarDone) + 1, total)
        d.set(done, forKey: FajrWidgetKeys.adhkarDone)
        return .result()
    }
}

enum FajrPrayerChoice: String, AppEnum {
    case fajr, dhuhr, asr, maghrib, isha
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "الصلاة" }
    static var caseDisplayRepresentations: [FajrPrayerChoice: DisplayRepresentation] = [
        .fajr: "الفجر", .dhuhr: "الظهر", .asr: "العصر",
        .maghrib: "المغرب", .isha: "العشاء"
    ]
}

struct FajrPrayerToggleIntent: AppIntent {
    static var title: LocalizedStringResource = "تسجيل صلاة"
    static var description = IntentDescription("تعليم صلاة كمصلّاة اليوم في فجر")
    @Parameter(title: "الصلاة")
    var prayer: FajrPrayerChoice
    init() {}
    init(prayer: FajrPrayerChoice) { self.prayer = prayer }
    func perform() async throws -> some IntentResult {
        let d = FajrWidgetData.defaults
        let city = d.string(forKey: FajrWidgetKeys.city) ?? CityPreset.cairo.name
        let key = FajrWidgetData.dayKey(Date(), CityPreset.timeZone(forCityName: city))
        if d.string(forKey: FajrWidgetKeys.prayedDay) != key {
            d.set(key, forKey: FajrWidgetKeys.prayedDay)
            d.set("", forKey: FajrWidgetKeys.prayed)
        }
        var set = Set((d.string(forKey: FajrWidgetKeys.prayed) ?? "")
            .split(separator: ",").map(String.init))
        if set.contains(prayer.rawValue) { set.remove(prayer.rawValue) }
        else { set.insert(prayer.rawValue) }
        d.set(set.sorted().joined(separator: ","), forKey: FajrWidgetKeys.prayed)
        d.set(Date().timeIntervalSince1970, forKey: FajrWidgetKeys.prayedUpdated)
        return .result()
    }
}

// MARK: - Live Activity attributes

#if canImport(ActivityKit)
struct FajrPrayerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var prayerName: String
        var prayerTime: Date
        var cityName: String
    }
    var appName: String = "فجر"
}
#endif
