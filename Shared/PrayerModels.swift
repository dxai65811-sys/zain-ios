import Foundation

enum Prayer: String, CaseIterable, Identifiable, Codable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha

    var id: String { rawValue }

    var name: String {
        switch self {
        case .fajr: return "الفجر"
        case .sunrise: return "الشروق"
        case .dhuhr: return "الظهر"
        case .asr: return "العصر"
        case .maghrib: return "المغرب"
        case .isha: return "العشاء"
        }
    }

    var systemImage: String {
        switch self {
        case .fajr: return "moon.stars.fill"
        case .sunrise: return "sunrise.fill"
        case .dhuhr: return "sun.max.fill"
        case .asr: return "sun.min.fill"
        case .maghrib: return "sunset.fill"
        case .isha: return "moon.fill"
        }
    }

    /// الصلوات الخمس فقط (الشروق علامة وقت وليس صلاة).
    var isPrayer: Bool { self != .sunrise }
}

struct DayPrayerTimes: Equatable {
    let date: Date
    var times: [Prayer: Date]

    func time(for prayer: Prayer) -> Date {
        times[prayer] ?? date
    }

    var ordered: [(prayer: Prayer, time: Date)] {
        Prayer.allCases.map { ($0, time(for: $0)) }
    }
}

enum CalculationMethod: String, CaseIterable, Identifiable, Codable {
    case egyptian
    case ummAlQura
    case muslimWorldLeague
    case isna
    case karachi
    case dubai
    case kuwait
    case qatar
    case turkey
    case morocco
    case malaysia
    case indonesia

    var id: String { rawValue }

    var name: String {
        switch self {
        case .egyptian: return "الهيئة المصرية العامة للمساحة"
        case .ummAlQura: return "أم القرى (مكة المكرمة)"
        case .muslimWorldLeague: return "رابطة العالم الإسلامي"
        case .isna: return "أمريكا الشمالية (ISNA)"
        case .karachi: return "جامعة العلوم الإسلامية، كراتشي"
        case .dubai: return "الإمارات"
        case .kuwait: return "الكويت"
        case .qatar: return "قطر"
        case .turkey: return "الشؤون الدينية التركية"
        case .morocco: return "المغرب"
        case .malaysia: return "ماليزيا JAKIM"
        case .indonesia: return "إندونيسيا"
        }
    }

    var fajrAngle: Double {
        switch self {
        case .egyptian: return 19.5
        case .ummAlQura: return 18.5
        case .muslimWorldLeague: return 18
        case .isna: return 15
        case .karachi: return 18
        case .dubai: return 18.2
        case .kuwait: return 18
        case .qatar: return 18
        case .turkey: return 18
        case .morocco: return 19
        case .malaysia, .indonesia: return 20
        }
    }

    /// زاوية العشاء، أو nil لو العشاء بعد المغرب بمدة ثابتة.
    var ishaAngle: Double? {
        switch self {
        case .egyptian: return 17.5
        case .ummAlQura, .qatar: return nil
        case .muslimWorldLeague: return 17
        case .isna: return 15
        case .karachi: return 18
        case .dubai: return 18.2
        case .kuwait: return 17.5
        case .turkey, .morocco: return 17
        case .malaysia, .indonesia: return 18
        }
    }

    /// دقائق بعد المغرب للعشاء في الطرق التي تستخدم مدة ثابتة.
    var ishaMinutesAfterMaghrib: Double {
        switch self {
        case .ummAlQura, .qatar: return 90
        default: return 0
        }
    }
}

enum AsrMadhab: String, CaseIterable, Identifiable, Codable {
    case standard   // الجمهور: ظل الشيء مثله
    case hanafi     // الحنفية: ظل الشيء مثليه

    var id: String { rawValue }
    var name: String {
        switch self {
        case .standard: return "الجمهور (شافعي/مالكي/حنبلي)"
        case .hanafi: return "الحنفية"
        }
    }
    var shadowFactor: Double {
        switch self {
        case .standard: return 1
        case .hanafi: return 2
        }
    }
}

struct CityPreset: Identifiable, Hashable, Codable {
    let name: String
    let latitude: Double
    let longitude: Double
    /// IANA time-zone identifier of the city itself. Prayer times for a
    /// city other than the device's must be computed AND displayed in
    /// the city's zone, not the phone's (build 91 #12).
    let timeZoneID: String
    var id: String { name }
    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneID) ?? Self.timeZone(forCityName: name)
    }

    init(name: String, latitude: Double, longitude: Double,
         timeZoneID: String? = nil) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneID = timeZoneID ?? Self.timeZoneID(forCityName: name)
    }

    // Custom Codable: backups/old data without timeZoneID still decode,
    // deriving the zone from the city name instead of failing.
    private enum CodingKeys: String, CodingKey {
        case name, latitude, longitude, timeZoneID
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        latitude = try c.decode(Double.self, forKey: .latitude)
        longitude = try c.decode(Double.self, forKey: .longitude)
        timeZoneID = try c.decodeIfPresent(String.self, forKey: .timeZoneID)
            ?? Self.timeZoneID(forCityName: name)
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(name, forKey: .name)
        try c.encode(latitude, forKey: .latitude)
        try c.encode(longitude, forKey: .longitude)
        try c.encode(timeZoneID, forKey: .timeZoneID)
    }

    /// Zone for every city the app can select, including the website
    /// cities (Istanbul/London) that are not presets. "موقعي الحالي"
    /// is by definition the device zone.
    static func timeZoneID(forCityName name: String) -> String {
        switch name {
        case "مكة المكرمة", "المدينة المنورة", "الرياض", "جدة":
            return "Asia/Riyadh"
        case "دبي", "أبوظبي":
            return "Asia/Dubai"
        case "الكويت":
            return "Asia/Kuwait"
        case "الدوحة":
            return "Asia/Qatar"
        case "عمّان":
            return "Asia/Amman"
        case "القدس":
            return "Asia/Jerusalem"
        case "إسطنبول":
            return "Europe/Istanbul"
        case "لندن":
            return "Europe/London"
        case "موقعي الحالي":
            return TimeZone.current.identifier
        default: // Egyptian presets and any unknown name
            return "Africa/Cairo"
        }
    }
    static func timeZone(forCityName name: String) -> TimeZone {
        TimeZone(identifier: timeZoneID(forCityName: name)) ?? .current
    }

    static let cairo = CityPreset(name: "القاهرة", latitude: 30.0444, longitude: 31.2357,
                                  timeZoneID: "Africa/Cairo")

    static let all: [CityPreset] = [
        .cairo,
        CityPreset(name: "الجيزة", latitude: 30.0131, longitude: 31.2089, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "الإسكندرية", latitude: 31.2001, longitude: 29.9187, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "المنصورة", latitude: 31.0409, longitude: 31.3785, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "طنطا", latitude: 30.7865, longitude: 31.0004, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "أسيوط", latitude: 27.1809, longitude: 31.1837, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "الأقصر", latitude: 25.6872, longitude: 32.6396, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "أسوان", latitude: 24.0889, longitude: 32.8998, timeZoneID: "Africa/Cairo"),
        CityPreset(name: "مكة المكرمة", latitude: 21.4225, longitude: 39.8262, timeZoneID: "Asia/Riyadh"),
        CityPreset(name: "المدينة المنورة", latitude: 24.4672, longitude: 39.6111, timeZoneID: "Asia/Riyadh"),
        CityPreset(name: "الرياض", latitude: 24.7136, longitude: 46.6753, timeZoneID: "Asia/Riyadh"),
        CityPreset(name: "جدة", latitude: 21.4858, longitude: 39.1925, timeZoneID: "Asia/Riyadh"),
        CityPreset(name: "دبي", latitude: 25.2048, longitude: 55.2708, timeZoneID: "Asia/Dubai"),
        CityPreset(name: "أبوظبي", latitude: 24.4539, longitude: 54.3773, timeZoneID: "Asia/Dubai"),
        CityPreset(name: "الكويت", latitude: 29.3759, longitude: 47.9774, timeZoneID: "Asia/Kuwait"),
        CityPreset(name: "الدوحة", latitude: 25.2854, longitude: 51.5310, timeZoneID: "Asia/Qatar"),
        CityPreset(name: "عمّان", latitude: 31.9454, longitude: 35.9284, timeZoneID: "Asia/Amman"),
        CityPreset(name: "القدس", latitude: 31.7683, longitude: 35.2137, timeZoneID: "Asia/Jerusalem")
    ]
}

/// مفاتيح الإعدادات المشتركة بين التطبيق والودجت (App Group).
enum SharedStore {
    static let appGroup = "group.com.dx.zain"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    enum Key {
        static let latitude = "zain.latitude"
        static let longitude = "zain.longitude"
        static let cityName = "zain.cityName"
        static let method = "zain.method"
        static let madhab = "zain.madhab"
        static let timeZoneID = "zain.timeZoneID"
    }

    static func saveLocation(latitude: Double, longitude: Double, cityName: String,
                             timeZoneID: String? = nil) {
        defaults.set(latitude, forKey: Key.latitude)
        defaults.set(longitude, forKey: Key.longitude)
        defaults.set(cityName, forKey: Key.cityName)
        defaults.set(timeZoneID ?? CityPreset.timeZoneID(forCityName: cityName),
                     forKey: Key.timeZoneID)
    }

    static var savedTimeZone: TimeZone {
        if let id = defaults.string(forKey: Key.timeZoneID),
           let tz = TimeZone(identifier: id) { return tz }
        return CityPreset.timeZone(forCityName: savedLocation.cityName)
    }

    static var savedLocation: (latitude: Double, longitude: Double, cityName: String) {
        let lat = defaults.object(forKey: Key.latitude) as? Double ?? CityPreset.cairo.latitude
        let lon = defaults.object(forKey: Key.longitude) as? Double ?? CityPreset.cairo.longitude
        let city = defaults.string(forKey: Key.cityName) ?? CityPreset.cairo.name
        return (lat, lon, city)
    }

    static var savedMethod: CalculationMethod {
        CalculationMethod(rawValue: defaults.string(forKey: Key.method) ?? "") ?? .egyptian
    }

    static var savedMadhab: AsrMadhab {
        AsrMadhab(rawValue: defaults.string(forKey: Key.madhab) ?? "") ?? .standard
    }
}
