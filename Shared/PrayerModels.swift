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
    var id: String { name }

    static let cairo = CityPreset(name: "القاهرة", latitude: 30.0444, longitude: 31.2357)

    static let all: [CityPreset] = [
        .cairo,
        CityPreset(name: "الجيزة", latitude: 30.0131, longitude: 31.2089),
        CityPreset(name: "الإسكندرية", latitude: 31.2001, longitude: 29.9187),
        CityPreset(name: "المنصورة", latitude: 31.0409, longitude: 31.3785),
        CityPreset(name: "طنطا", latitude: 30.7865, longitude: 31.0004),
        CityPreset(name: "أسيوط", latitude: 27.1809, longitude: 31.1837),
        CityPreset(name: "الأقصر", latitude: 25.6872, longitude: 32.6396),
        CityPreset(name: "أسوان", latitude: 24.0889, longitude: 32.8998),
        CityPreset(name: "مكة المكرمة", latitude: 21.4225, longitude: 39.8262),
        CityPreset(name: "المدينة المنورة", latitude: 24.4672, longitude: 39.6111),
        CityPreset(name: "الرياض", latitude: 24.7136, longitude: 46.6753),
        CityPreset(name: "جدة", latitude: 21.4858, longitude: 39.1925),
        CityPreset(name: "دبي", latitude: 25.2048, longitude: 55.2708),
        CityPreset(name: "أبوظبي", latitude: 24.4539, longitude: 54.3773),
        CityPreset(name: "الكويت", latitude: 29.3759, longitude: 47.9774),
        CityPreset(name: "الدوحة", latitude: 25.2854, longitude: 51.5310),
        CityPreset(name: "عمّان", latitude: 31.9454, longitude: 35.9284),
        CityPreset(name: "القدس", latitude: 31.7683, longitude: 35.2137)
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
    }

    static func saveLocation(latitude: Double, longitude: Double, cityName: String) {
        defaults.set(latitude, forKey: Key.latitude)
        defaults.set(longitude, forKey: Key.longitude)
        defaults.set(cityName, forKey: Key.cityName)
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
