import SwiftUI
import UIKit
import CoreLocation
import UserNotifications
import AuthenticationServices

// MARK: - بيانات القرآن

struct Surah: Codable, Identifiable, Hashable {
    let n: Int; let name: String; let en: String; let type: String; let ayahs: [String]
    var id: Int { n }
    var typeAr: String { L10n.t(type == "Meccan" ? "meccan" : "medinan") }
    var displayName: String {
        if L10n.lang == "ar" || L10n.lang == "ur" { return name }
        // أسماء محلية شائعة لأشهر السور؛ الباقي نقل صوتي لاتيني.
        let local: [String:[Int:String]] = [
            "tr":[1:"Fâtiha",2:"Bakara",18:"Kehf",36:"Yâsîn",55:"Rahmân",56:"Vâkıa",67:"Mülk",78:"Nebe",112:"İhlâs",113:"Felak",114:"Nâs"],
            "fr":[1:"Al-Fatiha (L'Ouverture)",2:"Al-Baqara (La Vache)",18:"Al-Kahf (La Caverne)",36:"Ya-Sin",55:"Ar-Rahman (Le Tout Miséricordieux)",56:"Al-Waqia (L'Événement)",67:"Al-Mulk (La Royauté)",78:"An-Naba (La Nouvelle)",112:"Al-Ikhlas (Le Monothéisme pur)",113:"Al-Falaq (L'Aube naissante)",114:"An-Nas (Les Hommes)"],
            "id":[1:"Al-Fatihah",2:"Al-Baqarah",18:"Al-Kahf",36:"Yasin",55:"Ar-Rahman",56:"Al-Waqi'ah",67:"Al-Mulk",78:"An-Naba",112:"Al-Ikhlas",113:"Al-Falaq",114:"An-Nas"],
            "ms":[1:"Al-Fatihah",2:"Al-Baqarah",18:"Al-Kahfi",36:"Yasin",55:"Ar-Rahman",56:"Al-Waqiah",67:"Al-Mulk",78:"An-Naba",112:"Al-Ikhlas",113:"Al-Falaq",114:"An-Nas"]
        ]
        return local[L10n.lang]?[n] ?? en
    }
    var searchAliases: String {
        let aliases: [Int:String] = [1:"fatiha fatiha",2:"bakara baqarah la vache",3:"al-i imran ali imran la famille dimran",4:"nisa les femmes",5:"maide la table servie",18:"kehf la caverne",36:"yasin ya sin",55:"rahman le tout misericordieux",56:"vakia levenement",67:"mulk la royaute",78:"nebe la nouvelle",112:"ihlas ikhlas",113:"felak falaq",114:"nas les hommes"]
        return (en + " " + (aliases[n] ?? "")).lowercased().replacingOccurrences(of:"-",with:" ").replacingOccurrences(of:"'",with:"")
    }
    /// الآيات بعد فصل البسملة عن الآية الأولى (عدا الفاتحة والتوبة).
    /// المقارنة بعد إزالة التشكيل لأن ترتيب الشدة/الفتحة يختلف بين الكود والبيانات،
    /// والحذف بأول أربع كلمات (كلمات البسملة) لا بعدد الحروف.
    var displayAyahs: [String] {
        guard n != 1, n != 9, let first = ayahs.first else { return ayahs }
        let basmala = "بسم الله الرحمن الرحيم"
        guard normalizeArabic(first).hasPrefix(basmala) else { return ayahs }
        let tokens = first.split(separator: " ")
        guard tokens.count > 4 else { return ayahs }
        let rest = tokens.dropFirst(4).joined(separator: " ")
        return rest.isEmpty ? ayahs : [rest] + Array(ayahs.dropFirst())
    }
    var showsBasmala: Bool { n != 1 && n != 9 }
}

func normalizeArabic(_ s: String) -> String {
    var out = ""
    for scalar in s.unicodeScalars {
        let v = scalar.value
        if (0x064B...0x065F).contains(v) || v == 0x0670 || (0x06D6...0x06ED).contains(v) || v == 0x0640 { continue }
        if (0x0660...0x0669).contains(v) { out += String(v - 0x0660); continue }
        if (0x06F0...0x06F9).contains(v) { out += String(v - 0x06F0); continue }
        switch scalar {
        case "أ", "إ", "آ", "ٱ": out += "ا"
        case "ة", "ہ", "ھ": out += "ه"
        case "ى", "ی", "ے": out += "ي"
        case "ؤ": out += "و"
        case "ئ": out += "ي"
        case "ک": out += "ك"
        case "گ": out += "ك"
        case "پ": out += "ب"
        case "چ": out += "ج"
        case "ڑ": out += "ر"
        default: out.unicodeScalars.append(scalar)
        }
    }
    return out.lowercased()
}

struct AyahHit: Identifiable, Hashable {
    let surah: Surah; let ayahIndex: Int; let text: String
    var id: String { "\(surah.n)-\(ayahIndex)" }
}

final class QuranStore: ObservableObject {
    @Published var surahs: [Surah] = []
    @Published var loadFailed = false
    @Published var loading = true
    @Published var normalizedAyahs: [Int:[String]] = [:]
    @Published var normalizedNames: [Int:String] = [:]
    init() { load() }
    func load() {
        loading = true; loadFailed = false
        DispatchQueue.global(qos: .userInitiated).async {
            var decoded: [Surah]? = nil
            if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
               let data = try? Data(contentsOf: url) {
                decoded = try? JSONDecoder().decode([Surah].self, from: data)
            }
            var normA: [Int:[String]] = [:]; var normN: [Int:String] = [:]
            if let decoded { for surah in decoded { normA[surah.n]=surah.displayAyahs.enumerated().map { idx, a in normalizeArabic((idx == 0 && surah.showsBasmala ? "بسم الله الرحمن الرحيم " : "") + a) }; normN[surah.n]=normalizeArabic(surah.name) } }
            DispatchQueue.main.async {
                self.loading = false
                if let decoded, decoded.count == 114 { self.surahs = decoded; self.normalizedAyahs = normA; self.normalizedNames = normN }
                else { self.loadFailed = true }
            }
        }
    }
}

// MARK: - المدن والمواقيت

struct SakinaCity: Identifiable, Hashable {
    let name: String; let nameEn: String; let nameUr: String; let lat: Double; let lon: Double; let tz: String; let method: String
    var displayName: String {
        switch L10n.lang {
        case "ar": return name
        case "ur": return nameUr
        case "tr": return Self.trNames[nameEn] ?? nameEn
        case "fr": return Self.frNames[nameEn] ?? nameEn
        case "id", "ms": return Self.idNames[nameEn] ?? nameEn
        default: return nameEn
        }
    }
    static let trNames: [String:String] = ["Cairo":"Kahire","Giza":"Gize","Alexandria":"İskenderiye","Mansoura":"Mansura","Tanta":"Tanta","Assiut":"Asyut","Luxor":"Luksor","Aswan":"Asvan","Makkah":"Mekke","Madinah":"Medine","Riyadh":"Riyad","Jeddah":"Cidde","Dubai":"Dubai","Abu Dhabi":"Abu Dabi","Kuwait City":"Kuveyt","Doha":"Doha","Amman":"Amman","Jerusalem":"Kudüs","Dammam":"Demmam","Muscat":"Maskat","Manama":"Manama","Beirut":"Beyrut","Damascus":"Şam","Baghdad":"Bağdat","Khartoum":"Hartum","Tripoli":"Trablus","Tunis":"Tunus","Algiers":"Cezayir","Rabat":"Rabat","Istanbul":"İstanbul","Kuala Lumpur":"Kuala Lumpur","Jakarta":"Cakarta","London":"Londra","New York":"New York"]
    static let frNames: [String:String] = ["Cairo":"Le Caire","Giza":"Gizeh","Alexandria":"Alexandrie","Mansoura":"Mansourah","Tanta":"Tanta","Assiut":"Assiout","Luxor":"Louxor","Aswan":"Assouan","Makkah":"La Mecque","Madinah":"Médine","Riyadh":"Riyad","Jeddah":"Djeddah","Dubai":"Dubaï","Abu Dhabi":"Abou Dhabi","Kuwait City":"Koweït","Doha":"Doha","Amman":"Amman","Jerusalem":"Jérusalem","Dammam":"Dammam","Muscat":"Mascate","Manama":"Manama","Beirut":"Beyrouth","Damascus":"Damas","Baghdad":"Bagdad","Khartoum":"Khartoum","Tripoli":"Tripoli","Tunis":"Tunis","Algiers":"Alger","Rabat":"Rabat","Istanbul":"Istanbul","Kuala Lumpur":"Kuala Lumpur","Jakarta":"Jakarta","London":"Londres","New York":"New York"]
    static let idNames: [String:String] = ["Cairo":"Kairo","Giza":"Giza","Alexandria":"Iskandariah","Mansoura":"Mansurah","Tanta":"Tanta","Assiut":"Asyut","Luxor":"Luxor","Aswan":"Aswan","Makkah":"Mekkah","Madinah":"Madinah","Riyadh":"Riyadh","Jeddah":"Jeddah","Dubai":"Dubai","Abu Dhabi":"Abu Dhabi","Kuwait City":"Kota Kuwait","Doha":"Doha","Amman":"Amman","Jerusalem":"Yerusalem","Dammam":"Dammam","Muscat":"Muskat","Manama":"Manama","Beirut":"Beirut","Damascus":"Damaskus","Baghdad":"Bagdad","Khartoum":"Khartoum","Tripoli":"Tripoli","Tunis":"Tunis","Algiers":"Aljir","Rabat":"Rabat","Istanbul":"Istanbul","Kuala Lumpur":"Kuala Lumpur","Jakarta":"Jakarta","London":"London","New York":"New York"]
    var id: String { name }
    static let all: [SakinaCity] = [
        SakinaCity(name: "القاهرة", nameEn: "Cairo", nameUr: "قاہرہ", lat: 30.0444, lon: 31.2357, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الجيزة", nameEn: "Giza", nameUr: "جیزة", lat: 30.0131, lon: 31.2089, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الإسكندرية", nameEn: "Alexandria", nameUr: "اسکندریہ", lat: 31.2001, lon: 29.9187, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "المنصورة", nameEn: "Mansoura", nameUr: "منصورہ", lat: 31.0409, lon: 31.3785, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "طنطا", nameEn: "Tanta", nameUr: "طنطا", lat: 30.7865, lon: 31.0004, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسيوط", nameEn: "Assiut", nameUr: "اسیوط", lat: 27.1809, lon: 31.1837, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الأقصر", nameEn: "Luxor", nameUr: "الأقصر", lat: 25.6872, lon: 32.6396, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسوان", nameEn: "Aswan", nameUr: "اسوان", lat: 24.0889, lon: 32.8998, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "مكة المكرمة", nameEn: "Makkah", nameUr: "مکہ مکرمہ", lat: 21.4225, lon: 39.8262, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "المدينة المنورة", nameEn: "Madinah", nameUr: "مدینہ منورہ", lat: 24.4672, lon: 39.6111, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "الرياض", nameEn: "Riyadh", nameUr: "ریاض", lat: 24.7136, lon: 46.6753, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "جدة", nameEn: "Jeddah", nameUr: "جدہ", lat: 21.4858, lon: 39.1925, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "دبي", nameEn: "Dubai", nameUr: "دبئی", lat: 25.2048, lon: 55.2708, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "أبوظبي", nameEn: "Abu Dhabi", nameUr: "ابوظہبی", lat: 24.4539, lon: 54.3773, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "الكويت", nameEn: "Kuwait City", nameUr: "کویت", lat: 29.3759, lon: 47.9774, tz: "Asia/Kuwait", method: "kuwait"),
        SakinaCity(name: "الدوحة", nameEn: "Doha", nameUr: "دوحہ", lat: 25.2854, lon: 51.5310, tz: "Asia/Qatar", method: "qatar"),
        SakinaCity(name: "عمّان", nameEn: "Amman", nameUr: "عمان", lat: 31.9454, lon: 35.9284, tz: "Asia/Amman", method: "muslimWorldLeague"),
        SakinaCity(name: "القدس", nameEn: "Jerusalem", nameUr: "قدس", lat: 31.7683, lon: 35.2137, tz: "Asia/Jerusalem", method: "muslimWorldLeague"),
        SakinaCity(name: "الدمام", nameEn: "Dammam", nameUr: "دمام", lat: 26.4207, lon: 50.0888, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "مسقط", nameEn: "Muscat", nameUr: "مسقط", lat: 23.5880, lon: 58.3829, tz: "Asia/Muscat", method: "muslimWorldLeague"),
        SakinaCity(name: "المنامة", nameEn: "Manama", nameUr: "منامہ", lat: 26.2285, lon: 50.5860, tz: "Asia/Bahrain", method: "muslimWorldLeague"),
        SakinaCity(name: "بيروت", nameEn: "Beirut", nameUr: "بیروت", lat: 33.8938, lon: 35.5016, tz: "Asia/Beirut", method: "muslimWorldLeague"),
        SakinaCity(name: "دمشق", nameEn: "Damascus", nameUr: "دمشق", lat: 33.5138, lon: 36.2765, tz: "Asia/Damascus", method: "muslimWorldLeague"),
        SakinaCity(name: "بغداد", nameEn: "Baghdad", nameUr: "بغداد", lat: 33.3152, lon: 44.3661, tz: "Asia/Baghdad", method: "muslimWorldLeague"),
        SakinaCity(name: "الخرطوم", nameEn: "Khartoum", nameUr: "خرطوم", lat: 15.5007, lon: 32.5599, tz: "Africa/Khartoum", method: "egyptian"),
        SakinaCity(name: "طرابلس", nameEn: "Tripoli", nameUr: "طرابلس", lat: 32.8966, lon: 13.1938, tz: "Africa/Tripoli", method: "muslimWorldLeague"),
        SakinaCity(name: "تونس", nameEn: "Tunis", nameUr: "تونس", lat: 36.8065, lon: 10.1815, tz: "Africa/Tunis", method: "muslimWorldLeague"),
        SakinaCity(name: "الجزائر", nameEn: "Algiers", nameUr: "الجزائر", lat: 36.7538, lon: 3.0588, tz: "Africa/Algiers", method: "muslimWorldLeague"),
        SakinaCity(name: "الرباط", nameEn: "Rabat", nameUr: "رباط", lat: 34.0209, lon: -6.8416, tz: "Africa/Casablanca", method: "morocco"),
        SakinaCity(name: "إسطنبول", nameEn: "Istanbul", nameUr: "استنبول", lat: 41.0082, lon: 28.9784, tz: "Europe/Istanbul", method: "turkey"),
        SakinaCity(name: "كوالالمبور", nameEn: "Kuala Lumpur", nameUr: "کوالالمپور", lat: 3.1390, lon: 101.6869, tz: "Asia/Kuala_Lumpur", method: "malaysia"),
        SakinaCity(name: "جاكرتا", nameEn: "Jakarta", nameUr: "جکارتہ", lat: -6.2088, lon: 106.8456, tz: "Asia/Jakarta", method: "indonesia"),
        SakinaCity(name: "لندن", nameEn: "London", nameUr: "لندن", lat: 51.5074, lon: -0.1278, tz: "Europe/London", method: "muslimWorldLeague"),
        SakinaCity(name: "نيويورك", nameEn: "New York", nameUr: "نیویارک", lat: 40.7128, lon: -74.0060, tz: "America/New_York", method: "isna"),
    ]
    static func named(_ name: String) -> SakinaCity { all.first(where: { $0.name == name }) ?? all[0] }
}

enum SakinaTheme {
    static let emerald = Color(red: 0.05, green: 0.42, blue: 0.34)
    static let brightEmerald = Color(red: 0.25, green: 0.85, blue: 0.68)
    static func accentText(_ scheme: ColorScheme) -> Color { scheme == .dark ? brightEmerald : emerald }
    static func goldText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(red: 0.95, green: 0.80, blue: 0.42) : Color(red: 0.55, green: 0.42, blue: 0.10) }
    static let gold = Color(red: 0.78, green: 0.62, blue: 0.25)
    static func bg(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.025, green: 0.045, blue: 0.04) : Color(red: 0.98, green: 0.96, blue: 0.90)
    }
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.115, green: 0.165, blue: 0.145) : Color.white
    }
    /// ذهبي فاتح مقروء فوق البطاقة الزمردية في الوضعين.
    static let goldOnEmerald = Color(red: 0.98, green: 0.85, blue: 0.50)
    static func cardBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.05)
    }
}

func prayerName(_ p: Prayer) -> String { L10n.t(p.rawValue) }
func haptic(_ enabled: Bool) {
    if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}
/// أرقام بلغة الواجهة (عربية مشرقية للعربي/الأردو).
func localizedNumber(_ value: Int) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
    f.numberStyle = .decimal
    f.usesGroupingSeparator = false
    return f.string(from: NSNumber(value: value)) ?? String(value)
}
/// جمع «آية» الصحيح عربيًا: آية/آيتان/آيات.
func ayahCountText(_ count: Int) -> String {
    if L10n.lang == "ar" {
        switch count {
        case 1: return "آية واحدة"
        case 2: return "آيتان"
        case 3...10: return "\(localizedNumber(count)) آيات"
        default: return "\(localizedNumber(count)) آية"
        }
    }
    return "\(localizedNumber(count)) \(L10n.t("ayahs"))"
}

/// أسماء PostScript المحتملة لكل خط نظام؛ نتحقق فعليًا بـUIFont حتى لا يقع
/// خيار صامتًا لخط النظام ويتشابه مع غيره.
func sakinaFontCandidates(_ family: String) -> [String] {
    switch family {
    case "geeza": return ["GeezaPro", "GeezaPro-Regular", "Geeza Pro"]
    case "damascus": return ["Damascus", "Damascus-Regular", "DamascusMedium"]
    case "baghdad": return ["Baghdad", "Baghdad-Regular"]
    case "alnile": return ["AlNile", "AlNile-Regular", "Al Nile"]
    case "decotype": return ["DecotypeNaskh", "DecotypeNaskh-Regular", "DecoTypeNaskh"]
    case "diwankufi": return ["DiwanKufi", "DiwanKufi-Regular", "Diwan Kufi"]
    case "farah": return ["Farah", "Farah-Regular"]
    case "mishafi": return ["Mishafi", "Mishafi-Regular"]
    case "nadeem": return ["Nadeem", "Nadeem-Regular"]
    case "sana": return ["Sana", "Sana-Regular"]
    default: return []
    }
}
private var sakinaFontCache: [String: String?] = [:]
func sakinaResolvedFontName(_ family: String) -> String? {
    if let cached = sakinaFontCache[family] { return cached }
    let resolved = sakinaFontCandidates(family).first { UIFont(name: $0, size: 17) != nil }
    sakinaFontCache[family] = resolved
    return resolved
}
func sakinaFontAvailable(_ family: String) -> Bool {
    family == "serif" || family == "rounded" || sakinaResolvedFontName(family) != nil
}
func sakinaAppFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    let family = UserDefaults.standard.string(forKey: "fontFamily") ?? "serif"
    // الخطوط العربية لا تُفرض على اللاتينية (حروف é/ğ/ş تقع لبديل مشوّه).
    let latin = !["ar", "ur"].contains(L10n.lang)
    if family == "rounded" { return .system(size: size, weight: weight, design: .rounded) }
    if !latin, let name = sakinaResolvedFontName(family) {
        return .custom(name, size: size, relativeTo: .body).weight(weight)
    }
    return .system(size: size, weight: weight, design: .serif)
}
/// تطبيق الخط على البار السفلي وعناوين التنقل أيضًا (لا تصلها بيئة SwiftUI).
func applySakinaChromeFont() {
    let family = UserDefaults.standard.string(forKey: "fontFamily") ?? "serif"
    let uiFont: UIFont
    if family == "rounded" {
        let base = UIFont.systemFont(ofSize: 11, weight: .medium)
        uiFont = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 11) } ?? base
    } else if let name = sakinaResolvedFontName(family), let f = UIFont(name: name, size: 11) {
        uiFont = f
    } else if let serif = UIFont.systemFont(ofSize: 11, weight: .medium).fontDescriptor.withDesign(.serif) {
        uiFont = UIFont(descriptor: serif, size: 11)
    } else { uiFont = UIFont.systemFont(ofSize: 11, weight: .medium) }
    // خط فقط، من غير فرض مظهر/خلفية — حتى لا نكسر زجاج آبل الأصلي (Liquid Glass).
    UITabBarItem.appearance().setTitleTextAttributes([.font: uiFont], for: .normal)
    UITabBarItem.appearance().setTitleTextAttributes([.font: uiFont], for: .selected)
    UINavigationBar.appearance().titleTextAttributes = [.font: uiFont.withSize(17)]
}
var sakinaChevron: String { L10n.isRTL ? "chevron.left" : "chevron.right" }
/// ترتيب رقمي للعلامات (سورة ثم آية) لا أبجدي كنصوص.
func sortedBookmarkKeys(_ raw: String) -> [String] {
    raw.split(separator: ",").map(String.init).sorted { a, b in
        let pa = a.split(separator: ":").compactMap { Int($0) }
        let pb = b.split(separator: ":").compactMap { Int($0) }
        guard pa.count == 2, pb.count == 2 else { return a < b }
        return pa[0] != pb[0] ? pa[0] < pb[0] : pa[1] < pb[1]
    }
}

/// تصفير عدّادات الأذكار عند تغيّر اليوم بتوقيت المدينة المختارة.
/// يُستدعى عند فتح التطبيق/عودته/فتح الأذكار/الإعدادات فلا تبقى أذكار أمس «اليوم».
func resetAdhkarIfNewDay() {
    let d = UserDefaults.standard
    let city = SakinaCity.named(d.string(forKey: "cityName") ?? "القاهرة")
    var cal = Calendar.current
    cal.timeZone = TimeZone(identifier: city.tz) ?? .current
    let c = cal.dateComponents([.year, .month, .day], from: Date())
    let today = "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    if d.string(forKey: "adhkarDay") != today {
        d.set(today, forKey: "adhkarDay")
        d.set("", forKey: "dhikrCounts")
    }
}

func scheduleSakinaNotifications() {
    let d = UserDefaults.standard
    let center = UNUserNotificationCenter.current()
    let city = SakinaCity.named(d.string(forKey: "cityName") ?? "القاهرة")
    var calc = PrayerCalculator(latitude: city.lat, longitude: city.lon,
        method: CalculationMethod(rawValue: d.string(forKey: "method") ?? city.method) ?? .egyptian,
        madhab: AsrMadhab(rawValue: d.string(forKey: "madhab") ?? "standard") ?? .standard)
    let cityTZ = TimeZone(identifier: city.tz) ?? .current
    calc.timeZone = cityTZ
    calc.minuteAdjustment = d.integer(forKey: "minuteAdjustment")
    let advance = d.integer(forKey: "alarmAdvance")
    let sound = d.object(forKey: "alarmSound") as? Bool ?? true
    let disabled = Set((d.string(forKey: "disabledPrayers") ?? "").split(separator: ",").map(String.init))
    let prayerOn = d.bool(forKey: "notificationsOn")
    let salawatOn = d.bool(forKey: "salawatReminder")
    center.getPendingNotificationRequests { requests in
        // نحذف تنبيهاتنا فقط بمعرّفاتها؛ إيقاف الصلاة لا يقتل تذكير الصلاة على النبي.
        let ours = requests.map(\.identifier).filter { $0.hasPrefix("sakina-prayer-") || $0.hasPrefix("sakina-salawat") }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        var cal = Calendar.current; cal.timeZone = cityTZ
        var scheduled = 0
        if prayerOn {
            // سقف iOS 64: للصلاة 60 لوحدها أو 50 مع تذكير الصلاة على النبي (12).
            // تُجدَّد الجدولة عند كل فتح/عودة للتطبيق فتمتد المدة.
            // الصلاة على النبي طلبات يومية متكررة (16) لا تنتهي، فيبقى للصلاة 48.
            let prayerCap = salawatOn ? 48 : 60
            for dayOffset in 0..<14 {
                guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
                for entry in calc.times(on: day).ordered where entry.prayer.isPrayer && !disabled.contains(entry.prayer.rawValue) {
                    let fire = entry.time.addingTimeInterval(TimeInterval(-advance * 60))
                    guard fire > Date(), scheduled < prayerCap else { continue }
                    let content = UNMutableNotificationContent()
                    content.title = "\(L10n.t(advance > 0 ? "prayerSoon" : "prayerNow")) \(prayerName(entry.prayer))"
                    content.body = city.displayName
                    content.sound = sound ? .default : nil
                    var comps = cal.dateComponents([.year,.month,.day,.hour,.minute], from: fire)
                    comps.timeZone = cityTZ
                    center.add(UNNotificationRequest(identifier: "sakina-prayer-\(dayOffset)-\(entry.prayer.rawValue)",
                        content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
                    scheduled += 1
                }
            }
        }
        if salawatOn {
            // تذكير يومي متكرر على رأس الساعة نهارًا (7–22) بتوقيت الجهاز:
            // 16 طلبًا متكررًا لا ينتهي بعد يوم كما كانت الطلبات المفردة.
            for hour in 7...22 {
                let c = UNMutableNotificationContent()
                c.title = L10n.t("salawat"); c.body = "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ"; c.sound = sound ? .default : nil
                var comps = DateComponents()
                comps.hour = hour; comps.minute = 0; comps.timeZone = TimeZone.current
                center.add(UNNotificationRequest(identifier: "sakina-salawat-\(hour)",
                    content: c, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
            }
        }
    }
}

// MARK: - اللغات
enum L10n {
    static var lang: String {
        if let saved = UserDefaults.standard.string(forKey: "language") { return saved }
        // أول تشغيل: لغة الجهاز إن كانت مدعومة، وإلا العربية.
        let supported = ["ar","en","tr","fr","ur","id","ms"]
        for pref in Locale.preferredLanguages {
            let code = String(pref.prefix(2))
            if supported.contains(code) { return code }
        }
        return "ar"
    }
    static let table: [String:[String:String]] = [
        "prayerTimes":["ar":"المواقيت","en":"Prayer Times","tr":"Namaz Vakitleri","fr":"Horaires de prière","ur":"نماز کے اوقات","id":"Jadwal Salat","ms":"Waktu Solat"],
        "mushaf":["ar":"المصحف","en":"Quran","tr":"Kur'an","fr":"Coran","ur":"قرآن","id":"Al-Qur'an","ms":"Al-Quran"],
        "adhkar":["ar":"الأذكار","en":"Adhkar","tr":"Zikirler","fr":"Invocations","ur":"اذکار","id":"Zikir","ms":"Zikir"],
        "settings":["ar":"الإعدادات","en":"Settings","tr":"Ayarlar","fr":"Réglages","ur":"ترتیبات","id":"Pengaturan","ms":"Tetapan"],
        "nextPrayer":["ar":"الصلاة القادمة","en":"Next Prayer","tr":"Sonraki Namaz","fr":"Prochaine prière","ur":"اگلی نماز","id":"Salat Berikutnya","ms":"Solat Seterusnya"],
        "appearance":["ar":"المظهر","en":"Appearance","tr":"Görünüm","fr":"Apparence","ur":"ظاہری شکل","id":"Tampilan","ms":"Penampilan"],
        "language":["ar":"اللغة","en":"Language","tr":"Dil","fr":"Langue","ur":"زبان","id":"Bahasa","ms":"Bahasa"],
        "fonts":["ar":"الخطوط","en":"Fonts","tr":"Yazı Tipleri","fr":"Polices","ur":"فونٹس","id":"Font","ms":"Fon"],
        "storage":["ar":"التخزين","en":"Storage","tr":"Depolama","fr":"Stockage","ur":"اسٹوریج","id":"Penyimpanan","ms":"Storan"],
        "about":["ar":"حول","en":"About","tr":"Hakkında","fr":"À propos","ur":"بارے میں","id":"Tentang","ms":"Perihal"],
        "prayerTimesTitle":["ar":"مواقيت الصلاة","en":"Prayer Times","tr":"Namaz Vakitleri","fr":"Horaires de prière","ur":"نماز کے اوقات","id":"Jadwal Salat","ms":"Waktu Solat"],
        "remaining":["ar":"متبقي","en":"Remaining","tr":"Kalan","fr":"Restant","ur":"باقی","id":"Tersisa","ms":"Baki"],
        "timeMark":["ar":"(علامة وقت)","en":"(time mark)","tr":"(vakit işareti)","fr":"(repère)","ur":"(وقت کی علامت)","id":"(penanda waktu)","ms":"(penanda masa)"],
        "qiblaFrom":["ar":"اتجاه القبلة من","en":"Qibla direction from","tr":"Kıble yönü:","fr":"Direction de la Qibla depuis","ur":"قبلہ کی سمت، مقام:","id":"Arah kiblat dari","ms":"Arah kiblat dari"],
        "fromNorth":["ar":"من الشمال","en":"from north","tr":"kuzeyden","fr":"du nord","ur":"شمال سے","id":"dari utara","ms":"dari utara"],
        "distKaaba":["ar":"المسافة إلى الكعبة","en":"distance to Kaaba","tr":"Kâbe'ye mesafe","fr":"distance à la Kaaba","ur":"کعبہ کا فاصلہ","id":"jarak ke Kaaba","ms":"jarak ke Kaabah"],
        "km":["ar":"كم","en":"km","tr":"km","fr":"km","ur":"کلومیٹر","id":"km","ms":"km"],
        "calibrate":["ar":"حرّك الهاتف لمعايرة البوصلة","en":"Move phone to calibrate compass","tr":"Pusulayı kalibre etmek için telefonu hareket ettirin","fr":"Bougez le téléphone pour calibrer la boussole","ur":"کمپاس کے لیے فون حرکت دیں","id":"Gerakkan ponsel untuk kalibrasi kompas","ms":"Gerakkan telefon untuk kalibrasi kompas"],
        "continueReading":["ar":"أكمل القراءة","en":"Continue Reading","tr":"Okumaya Devam Et","fr":"Continuer la lecture","ur":"تلاوت جاری رکھیں","id":"Lanjut Membaca","ms":"Sambung Bacaan"],
        "surah":["ar":"سورة","en":"Surah","tr":"Sure","fr":"Sourate","ur":"سورہ","id":"Surah","ms":"Surah"],
        "ayah":["ar":"الآية","en":"Ayah","tr":"Ayet","fr":"Verset","ur":"آیت","id":"Ayat","ms":"Ayat"],
        "ayahs":["ar":"آية","en":"ayahs","tr":"ayet","fr":"versets","ur":"آیات","id":"ayat","ms":"ayat"],
        "meccan":["ar":"مكية","en":"Meccan","tr":"Mekki","fr":"Mecquoise","ur":"مکی","id":"Makkiyah","ms":"Makkiyah"],
        "medinan":["ar":"مدنية","en":"Medinan","tr":"Medeni","fr":"Médinoise","ur":"مدنی","id":"Madaniyah","ms":"Madaniyah"],
        "bookmarks":["ar":"العلامات المرجعية","en":"Bookmarks","tr":"Yer İmleri","fr":"Signets","ur":"بک مارکس","id":"Markah","ms":"Penanda Buku"],
        "noBookmarks":["ar":"لا توجد علامات مرجعية بعد","en":"No bookmarks yet","tr":"Henüz yer imi yok","fr":"Aucun signet","ur":"ابھی کوئی بک مارک نہیں","id":"Belum ada markah","ms":"Tiada penanda lagi"],
        "searchPrompt":["ar":"ابحث عن سورة أو آية","en":"Search surah or ayah","tr":"Sure veya ayet ara","fr":"Rechercher une sourate ou un verset","ur":"سورہ یا آیت تلاش کریں","id":"Cari surah atau ayat","ms":"Cari surah atau ayat"],
        "ayahResults":["ar":"نتائج داخل الآيات","en":"Results in ayahs","tr":"Ayetlerde sonuçlar","fr":"Résultats dans les versets","ur":"آیات میں نتائج","id":"Hasil dalam ayat","ms":"Hasil dalam ayat"],
        "noResults":["ar":"لا توجد نتائج","en":"No results","tr":"Sonuç yok","fr":"Aucun résultat","ur":"کوئی نتیجہ نہیں","id":"Tidak ada hasil","ms":"Tiada hasil"],
        "loadingQuran":["ar":"جارٍ تحميل المصحف…","en":"Loading Quran…","tr":"Kur'an yükleniyor…","fr":"Chargement du Coran…","ur":"قرآن لوڈ ہو رہا ہے…","id":"Memuat Al-Qur'an…","ms":"Memuat Al-Quran…"],
        "loadFailed":["ar":"تعذّر تحميل بيانات المصحف","en":"Could not load Quran data","tr":"Kur'an verisi yüklenemedi","fr":"Impossible de charger le Coran","ur":"قرآن کا ڈیٹا لوڈ نہ ہو سکا","id":"Gagal memuat data Al-Qur'an","ms":"Gagal memuat data Al-Quran"],
        "biggerFont":["ar":"تكبير الخط","en":"Increase font","tr":"Yazıyı büyüt","fr":"Agrandir la police","ur":"فونٹ بڑا کریں","id":"Perbesar font","ms":"Besarkan fon"],
        "smallerFont":["ar":"تصغير الخط","en":"Decrease font","tr":"Yazıyı küçült","fr":"Réduire la police","ur":"فونٹ چھوٹا کریں","id":"Perkecil font","ms":"Kecilkan fon"],
        "morning":["ar":"الصباح","en":"Morning","tr":"Sabah","fr":"Matin","ur":"صبح","id":"Pagi","ms":"Pagi"],
        "evening":["ar":"المساء","en":"Evening","tr":"Akşam","fr":"Soir","ur":"شام","id":"Petang","ms":"Petang"],
        "afterPrayer":["ar":"بعد الصلاة","en":"After Prayer","tr":"Namaz Sonrası","fr":"Après la prière","ur":"نماز کے بعد","id":"Setelah Salat","ms":"Selepas Solat"],
        "tasbeeh":["ar":"السبحة","en":"Tasbeeh","tr":"Tesbih","fr":"Tasbih","ur":"تسبیح","id":"Tasbih","ms":"Tasbih"],
        "sleep":["ar":"النوم","en":"Sleep","tr":"Uyku","fr":"Sommeil","ur":"سونے","id":"Tidur","ms":"Tidur"],
        "waking":["ar":"الاستيقاظ","en":"Waking","tr":"Uyanma","fr":"Réveil","ur":"جاگنے","id":"Bangun","ms":"Bangun"],
        "home":["ar":"المنزل","en":"Home","tr":"Ev","fr":"Maison","ur":"گھر","id":"Rumah","ms":"Rumah"],
        "mosque":["ar":"المسجد","en":"Mosque","tr":"Cami","fr":"Mosquée","ur":"مسجد","id":"Masjid","ms":"Masjid"],
        "doneReset":["ar":"تم ✓","en":"Done ✓","tr":"Bitti ✓","fr":"Terminé ✓","ur":"مکمل ✓","id":"Selesai ✓","ms":"Selesai ✓"],
        "resetSection":["ar":"تصفير عدّادات هذا القسم","en":"Reset this section counters","tr":"Bu bölümün sayaçlarını sıfırla","fr":"Réinitialiser cette section","ur":"اس حصے کے کاؤنٹر ری سیٹ کریں","id":"Reset penghitung bagian ini","ms":"Reset pembilang bahagian ini"],
        "reset":["ar":"تصفير","en":"Reset","tr":"Sıfırla","fr":"Réinitialiser","ur":"ری سیٹ","id":"Reset","ms":"Reset"],
        "of":["ar":"من","en":"of","tr":"/","fr":"sur","ur":"میں سے","id":"dari","ms":"daripada"],
        "target":["ar":"الهدف","en":"Target","tr":"Hedef","fr":"Objectif","ur":"ہدف","id":"Target","ms":"Sasaran"],
        "dhikr":["ar":"الذكر","en":"Dhikr","tr":"Zikir","fr":"Dhikr","ur":"ذکر","id":"Zikir","ms":"Zikir"],
        "salawat":["ar":"الصلاة على النبي ﷺ","en":"Salawat upon the Prophet ﷺ","tr":"Peygamber'e Salavat ﷺ","fr":"Prière sur le Prophète ﷺ","ur":"نبی ﷺ پر درود","id":"Salawat kepada Nabi ﷺ","ms":"Selawat ke atas Nabi ﷺ"],
        "mode":["ar":"الوضع","en":"Mode","tr":"Mod","fr":"Mode","ur":"موڈ","id":"Mode","ms":"Mod"],
        "systemMode":["ar":"يتبع الجهاز","en":"System","tr":"Sistem","fr":"Système","ur":"سسٹم","id":"Sistem","ms":"Sistem"],
        "light":["ar":"فاتح","en":"Light","tr":"Açık","fr":"Clair","ur":"روشن","id":"Terang","ms":"Cerah"],
        "dark":["ar":"داكن","en":"Dark","tr":"Koyu","fr":"Sombre","ur":"تاریک","id":"Gelap","ms":"Gelap"],
        "haptics":["ar":"الاهتزاز عند العدّ واللمس","en":"Haptics on count and tap","tr":"Sayım ve dokunmada titreşim","fr":"Vibration au comptage","ur":"گننے پر وائبریشن","id":"Getaran saat menghitung","ms":"Getaran semasa mengira"],
        "reading":["ar":"القراءة","en":"Reading","tr":"Okuma","fr":"Lecture","ur":"تلاوت","id":"Membaca","ms":"Bacaan"],
        "fontSize":["ar":"حجم خط المصحف","en":"Quran font size","tr":"Kur'an yazı boyutu","fr":"Taille de police du Coran","ur":"قرآن فونٹ سائز","id":"Ukuran font Al-Qur'an","ms":"Saiz fon Al-Quran"],
        "city":["ar":"المدينة","en":"City","tr":"Şehir","fr":"Ville","ur":"شہر","id":"Kota","ms":"Bandar"],
        "method":["ar":"طريقة الحساب","en":"Calculation method","tr":"Hesaplama yöntemi","fr":"Méthode de calcul","ur":"حساب کا طریقہ","id":"Metode perhitungan","ms":"Kaedah pengiraan"],
        "madhab":["ar":"مذهب العصر","en":"Asr madhab","tr":"İkindi mezhebi","fr":"École pour Asr","ur":"عصر کا مذہب","id":"Mazhab Asar","ms":"Mazhab Asar"],
        "prayerAlerts":["ar":"تنبيهات الصلاة","en":"Prayer alerts","tr":"Namaz bildirimleri","fr":"Alertes de prière","ur":"نماز کی اطلاعات","id":"Pengingat salat","ms":"Peringatan solat"],
        "alarm":["ar":"منبه الصلاة","en":"Prayer Alarm","tr":"Namaz Alarmı","fr":"Alarme de prière","ur":"نماز کا الارم","id":"Alarm Salat","ms":"Penggera Solat"],
        "alertBefore":["ar":"التنبيه قبل الصلاة","en":"Alert before prayer","tr":"Namazdan önce uyar","fr":"Alerte avant la prière","ur":"نماز سے پہلے اطلاع","id":"Pengingat sebelum salat","ms":"Peringatan sebelum solat"],
        "atTime":["ar":"عند الوقت","en":"At time","tr":"Vaktinde","fr":"À l'heure","ur":"وقت پر","id":"Tepat waktu","ms":"Tepat masa"],
        "minBefore":["ar":"دقائق قبل","en":"minutes before","tr":"dakika önce","fr":"minutes avant","ur":"منٹ پہلے","id":"menit sebelum","ms":"minit sebelum"],
        "alertSound":["ar":"صوت التنبيه","en":"Alert sound","tr":"Uyarı sesi","fr":"Son d'alerte","ur":"اطلاع کی آواز","id":"Suara pengingat","ms":"Bunyi peringatan"],
        "alertFor":["ar":"تنبيه","en":"Alert for","tr":"Bildirim:","fr":"Alerte pour","ur":"اطلاع","id":"Pengingat","ms":"Peringatan"],
        "showSalawat":["ar":"إظهار قسم الصلاة على النبي في الأذكار","en":"Show salawat section in Adhkar","tr":"Zikirlerde salavat bölümünü göster","fr":"Afficher la section salawat","ur":"اذکار میں درود کا حصہ دکھائیں","id":"Tampilkan bagian salawat di Zikir","ms":"Tunjuk bahagian selawat dalam Zikir"],
        "salawatNote":["ar":"اختياري، ويظهر عدّاد خاص في قسم الأذكار عند تفعيله.","en":"Optional; shows a counter in Adhkar when enabled.","tr":"İsteğe bağlı; etkinleştirilince Zikirlerde sayaç gösterir.","fr":"Optionnel; affiche un compteur dans les invocations.","ur":"اختیاری؛ فعال کرنے پر اذکار میں کاؤنٹر دکھتا ہے۔","id":"Opsional; menampilkan penghitung di Zikir.","ms":"Pilihan; menunjukkan pembilang dalam Zikir."],
        "internalData":["ar":"بيانات التطبيق الداخلية","en":"Internal app data","tr":"Uygulama verisi","fr":"Données internes","ur":"اندرونی ڈیٹا","id":"Data internal aplikasi","ms":"Data dalaman aplikasi"],
        "cache":["ar":"الذاكرة المؤقتة (الكاش)","en":"Cache","tr":"Önbellek","fr":"Cache","ur":"کیش","id":"Cache","ms":"Cache"],
        "clearCache":["ar":"مسح الذاكرة المؤقتة","en":"Clear cache","tr":"Önbelleği temizle","fr":"Vider le cache","ur":"کیش صاف کریں","id":"Hapus cache","ms":"Kosongkan cache"],
        "cacheCleared":["ar":"تم مسح الذاكرة المؤقتة","en":"Cache cleared","tr":"Önbellek temizlendi","fr":"Cache vidé","ur":"کیش صاف ہو گیا","id":"Cache dihapus","ms":"Cache dikosongkan"],
        "appleAccount":["ar":"حساب Apple","en":"Apple Account","tr":"Apple Hesabı","fr":"Compte Apple","ur":"ایپل اکاؤنٹ","id":"Akun Apple","ms":"Akaun Apple"],
        "signedIn":["ar":"مسجل الدخول","en":"Signed in","tr":"Giriş yapıldı","fr":"Connecté","ur":"سائن ان","id":"Masuk","ms":"Log masuk"],
        "signOut":["ar":"تسجيل الخروج","en":"Sign Out","tr":"Çıkış Yap","fr":"Se déconnecter","ur":"سائن آؤٹ","id":"Keluar","ms":"Log keluar"],
        "quranFont":["ar":"خط المصحف","en":"Quran font","tr":"Kur'an yazı tipi","fr":"Police du Coran","ur":"قرآن فونٹ","id":"Font Al-Qur'an","ms":"Fon Al-Quran"],
        "version":["ar":"الإصدار","en":"Version","tr":"Sürüm","fr":"Version","ur":"ورژن","id":"Versi","ms":"Versi"],
        "fajr":["ar":"الفجر","en":"Fajr","tr":"İmsak","fr":"Fajr","ur":"فجر","id":"Subuh","ms":"Subuh"],
        "sunrise":["ar":"الشروق","en":"Sunrise","tr":"Güneş","fr":"Lever du soleil","ur":"طلوع آفتاب","id":"Terbit","ms":"Syuruk"],
        "dhuhr":["ar":"الظهر","en":"Dhuhr","tr":"Öğle","fr":"Dhuhr","ur":"ظہر","id":"Dzuhur","ms":"Zohor"],
        "asr":["ar":"العصر","en":"Asr","tr":"İkindi","fr":"Asr","ur":"عصر","id":"Asar","ms":"Asar"],
        "maghrib":["ar":"المغرب","en":"Maghrib","tr":"Akşam","fr":"Maghrib","ur":"مغرب","id":"Magrib","ms":"Maghrib"],
        "isha":["ar":"العشاء","en":"Isha","tr":"Yatsı","fr":"Isha","ur":"عشاء","id":"Isya","ms":"Isyak"],
        "nextBadge":["ar":"القادمة","en":"Next","tr":"Sonraki","fr":"Prochaine","ur":"اگلی","id":"Berikutnya","ms":"Seterusnya"],
        "perksTitle":["ar":"مميزات للمستخدم المسجل","en":"Registered User Perks","tr":"Kayıtlı Kullanıcı Avantajları","fr":"Avantages utilisateur inscrit","ur":"رجسٹرڈ صارف کی سہولتیں","id":"Keuntungan Pengguna Terdaftar","ms":"Kelebihan Pengguna Berdaftar"],
        "perkSync":["ar":"حفظ محلي للعلامات وآخر قراءة مع نسخة احتياطية قابلة للمشاركة","en":"Local save of bookmarks & last reading, with a shareable backup","tr":"Yer imleri ve son okuma yerel kaydı, paylaşılabilir yedek","fr":"Sauvegarde locale des signets et dernière lecture, copie partageable","ur":"بک مارکس اور آخری تلاوت کا مقامی محفوظ، قابلِ اشتراک بیک اپ","id":"Simpan lokal markah & bacaan terakhir, cadangan dapat dibagikan","ms":"Simpan tempatan penanda & bacaan terakhir, sandaran boleh dikongsi"],
        "perkStats":["ar":"إحصائياتك على جهازك: علامات وأذكار وسبحة","en":"Your on-device statistics: bookmarks, adhkar, tasbeeh","tr":"Cihazınızdaki istatistikler: yer imleri, zikir, tesbih","fr":"Vos statistiques sur l'appareil : signets, invocations, tasbih","ur":"آپ کے آلے پر اعداد: بک مارکس، اذکار، تسبیح","id":"Statistik di perangkat: markah, zikir, tasbih","ms":"Statistik pada peranti: penanda, zikir, tasbih"],
        "perkEarly":["ar":"تخصيص باسمك داخل التطبيق","en":"Personalization with your name in the app","tr":"Uygulamada adınızla kişiselleştirme","fr":"Personnalisation avec votre nom","ur":"ایپ میں آپ کے نام کے ساتھ تخصیص","id":"Personalisasi dengan nama Anda","ms":"Pemperibadian dengan nama anda"],
        "perkLocked":["ar":"سجّل الدخول لفتح المميزات","en":"Sign in to unlock perks","tr":"Avantajlar için giriş yapın","fr":"Connectez-vous pour débloquer","ur":"سہولتیں کھولنے کے لیے سائن ان کریں","id":"Masuk untuk membuka keuntungan","ms":"Log masuk untuk membuka kelebihan"],
        "perkUnlocked":["ar":"المميزات مفعّلة على حسابك","en":"Perks active on your account","tr":"Avantajlar hesabınızda aktif","fr":"Avantages actifs sur votre compte","ur":"سہولتیں فعال ہیں","id":"Keuntungan aktif di akun Anda","ms":"Kelebihan aktif pada akaun anda"],
        "skip":["ar":"تخطي","en":"Skip","tr":"Atla","fr":"Passer","ur":"چھوڑیں","id":"Lewati","ms":"Langkau"],
        "moreResults":["ar":"توجد نتائج أخرى، ضيّق البحث","en":"More results exist, refine search","tr":"Daha fazla sonuç var","fr":"Plus de résultats, affinez","ur":"مزید نتائج ہیں","id":"Ada hasil lain, persempit pencarian","ms":"Ada hasil lain, sempitkan carian"],
        "deleteBookmark":["ar":"حذف العلامة","en":"Delete bookmark","tr":"Yer imini sil","fr":"Supprimer le signet","ur":"بک مارک حذف کریں","id":"Hapus markah","ms":"Padam penanda"],
        "copyAyah":["ar":"نسخ الآية","en":"Copy ayah","tr":"Ayeti kopyala","fr":"Copier le verset","ur":"آیت کاپی کریں","id":"Salin ayat","ms":"Salin ayat"],
        "shareAyah":["ar":"مشاركة الآية","en":"Share ayah","tr":"Ayeti paylaş","fr":"Partager le verset","ur":"آیت شیئر کریں","id":"Bagikan ayat","ms":"Kongsi ayat"],
        "accountCard":["ar":"حساب سكينة","en":"Sakina Account","tr":"Sakina Hesabı","fr":"Compte Sakina","ur":"سکینہ اکاؤنٹ","id":"Akun Sakina","ms":"Akaun Sakina"],
        "optionalSignIn":["ar":"اختياري — التطبيق يعمل كاملًا بدون تسجيل","en":"Optional — app works fully without signing in","tr":"İsteğe bağlı — uygulama girişsiz tam çalışır","fr":"Optionnel — l'app fonctionne sans connexion","ur":"اختیاری — ایپ بغیر سائن ان مکمل چلتی ہے","id":"Opsional — aplikasi berfungsi penuh tanpa masuk","ms":"Pilihan — aplikasi berfungsi penuh tanpa log masuk"],
        "signInFailed":["ar":"تعذّر تسجيل الدخول، حاول مرة أخرى","en":"Sign-in failed, try again","tr":"Giriş başarısız, tekrar deneyin","fr":"Échec de connexion, réessayez","ur":"سائن ان ناکام، دوبارہ کوشش کریں","id":"Gagal masuk, coba lagi","ms":"Log masuk gagal, cuba lagi"],
        "salawatReminder":["ar":"تذكير كل ساعة بالصلاة على النبي","en":"Hourly salawat reminder","tr":"Saatlik salavat hatırlatması","fr":"Rappel horaire de salawat","ur":"ہر گھنٹے درود کی یاددہانی","id":"Pengingat salawat tiap jam","ms":"Peringatan selawat setiap jam"],
        "aboutTagline":["ar":"طمأنينة في كل لحظة","en":"Tranquility in every moment","tr":"Her an huzur","fr":"Sérénité à chaque instant","ur":"ہر لمحے سکون","id":"Ketenangan di setiap saat","ms":"Ketenangan setiap saat"],
        "aboutDesc":["ar":"مصحف كريم وأذكار ومواقيت صلاة في تطبيق واحد هادئ","en":"Quran, adhkar and prayer times in one calm app","tr":"Kur'an, zikir ve namaz vakitleri tek uygulamada","fr":"Coran, invocations et horaires dans une app calme","ur":"قرآن، اذکار اور نماز کے اوقات ایک ایپ میں","id":"Al-Qur'an, zikir, dan jadwal salat dalam satu aplikasi","ms":"Al-Quran, zikir dan waktu solat dalam satu aplikasi"],
        "surahs114":["ar":"المصحف الكريم — 114 سورة","en":"Holy Quran — 114 surahs","tr":"Kur'an-ı Kerim — 114 sure","fr":"Saint Coran — 114 sourates","ur":"قرآن کریم — 114 سورتیں","id":"Al-Qur'an — 114 surah","ms":"Al-Quran — 114 surah"],
        "locationCity":["ar":"الموقع والمواقيت","en":"Location & Prayer Times","tr":"Konum ve Vakitler","fr":"Lieu et horaires","ur":"مقام اور اوقات","id":"Lokasi & Jadwal Salat","ms":"Lokasi & Waktu Solat"],
        "fontNote":["ar":"خطوط عربية من نظام آيفون، والمعاينة توضح الشكل الفعلي على جهازك","en":"Arabic system fonts; preview shows actual look on your device","tr":"Sistem Arapça yazı tipleri; önizleme gerçek görünümü gösterir","fr":"Polices arabes système; aperçu réel sur votre appareil","ur":"سسٹم عربی فونٹس؛ پیش نظارہ اصل شکل دکھاتا ہے","id":"Font Arab sistem; pratinjau menunjukkan tampilan sebenarnya","ms":"Fon Arab sistem; pratonton menunjukkan rupa sebenar"],
        "langNote":["ar":"تُترجم واجهة التطبيق، وتبقى آيات القرآن والأذكار بالعربية","en":"Interface translates; Quran and adhkar stay Arabic","tr":"Arayüz çevrilir; Kur'an ve zikir Arapça kalır","fr":"Interface traduite; Coran et invocations en arabe","ur":"انٹرفیس ترجمہ ہوتا ہے؛ قرآن اور اذکار عربی رہتے ہیں","id":"Antarmuka diterjemahkan; Al-Qur'an dan zikir tetap Arab","ms":"Antara muka diterjemah; Al-Quran dan zikir kekal Arab"],
        "notifOn":["ar":"التنبيهات مفعّلة للصلوات الخمس","en":"Alerts enabled for five prayers","tr":"Beş namaz için bildirim açık","fr":"Alertes activées pour les cinq prières","ur":"پانچ نمازوں کی اطلاعات فعال ہیں","id":"Pengingat aktif untuk lima salat","ms":"Peringatan aktif untuk lima solat"],
        "notifOff":["ar":"تم إيقاف التنبيهات","en":"Alerts turned off","tr":"Bildirimler kapatıldı","fr":"Alertes désactivées","ur":"اطلاعات بند ہیں","id":"Pengingat dimatikan","ms":"Peringatan dimatikan"],
        "notifDenied":["ar":"لم يتم السماح بالتنبيهات من إعدادات الجهاز","en":"Notifications not allowed in device settings","tr":"Cihaz ayarlarında bildirime izin yok","fr":"Notifications non autorisées","ur":"ڈیوائس ترتیبات میں اجازت نہیں","id":"Notifikasi tidak diizinkan","ms":"Pemberitahuan tidak dibenarkan"],
        "prayerSoon":["ar":"اقترب وقت صلاة","en":"Prayer time approaching:","tr":"Namaz vakti yaklaşıyor:","fr":"Heure de prière proche :","ur":"نماز کا وقت قریب ہے:","id":"Waktu salat mendekat:","ms":"Waktu solat menghampiri:"],
        "prayerNow":["ar":"حان وقت صلاة","en":"Prayer time:","tr":"Namaz vakti:","fr":"Heure de prière :","ur":"نماز کا وقت:","id":"Waktu salat:","ms":"Waktu solat:"],
        "method_egyptian":["ar":"الهيئة المصرية","en":"Egyptian Authority","tr":"Mısır Genel Kurumu","fr":"Autorité égyptienne","ur":"مصری اتھارٹی","id":"Otoritas Mesir","ms":"Pihak Berkuasa Mesir"],
        "method_ummAlQura":["ar":"أم القرى","en":"Umm al-Qura","tr":"Ümmülkura","fr":"Oumm al-Qoura","ur":"ام القریٰ","id":"Ummul Qura","ms":"Ummul Qura"],
        "method_muslimWorldLeague":["ar":"رابطة العالم الإسلامي","en":"Muslim World League","tr":"Dünya İslam Birliği","fr":"Ligue islamique mondiale","ur":"رابطہ عالم اسلامی","id":"Liga Muslim Dunia","ms":"Liga Muslim Sedunia"],
        "method_isna":["ar":"أمريكا الشمالية ISNA","en":"ISNA North America","tr":"ISNA Kuzey Amerika","fr":"ISNA Amérique du Nord","ur":"ISNA شمالی امریکہ","id":"ISNA Amerika Utara","ms":"ISNA Amerika Utara"],
        "method_karachi":["ar":"كراتشي","en":"Karachi","tr":"Karaçi","fr":"Karachi","ur":"کراچی","id":"Karachi","ms":"Karachi"],
        "method_dubai":["ar":"دبي","en":"Dubai","tr":"Dubai","fr":"Dubaï","ur":"دبئی","id":"Dubai","ms":"Dubai"],
        "method_kuwait":["ar":"الكويت","en":"Kuwait","tr":"Kuveyt","fr":"Koweït","ur":"کویت","id":"Kuwait","ms":"Kuwait"],
        "method_qatar":["ar":"قطر","en":"Qatar","tr":"Katar","fr":"Qatar","ur":"قطر","id":"Qatar","ms":"Qatar"],
        "madhab_standard":["ar":"الجمهور (شافعي/مالكي/حنبلي)","en":"Standard (Shafi'i/Maliki/Hanbali)","tr":"Cumhur (Şafii/Maliki/Hanbeli)","fr":"Majorité (chafiite/malikite/hanbalite)","ur":"جمہور (شافعی/مالکی/حنبلی)","id":"Jumhur (Syafi'i/Maliki/Hambali)","ms":"Jumhur (Syafie/Maliki/Hanbali)"],
        "madhab_hanafi":["ar":"حنفي","en":"Hanafi","tr":"Hanefi","fr":"Hanafite","ur":"حنفی","id":"Hanafi","ms":"Hanafi"],
        "enableQibla":["ar":"تفعيل البوصلة لعرض اتجاه القبلة","en":"Enable compass for Qibla direction","tr":"Kıble için pusulayı etkinleştir","fr":"Activer la boussole pour la Qibla","ur":"قبلہ کے لیے کمپاس فعال کریں","id":"Aktifkan kompas untuk arah kiblat","ms":"Aktifkan kompas untuk arah kiblat"],
        "locationDenied":["ar":"لم يتم السماح بالموقع؛ الاتجاه محسوب من المدينة المختارة","en":"Location not allowed; direction from selected city","tr":"Konuma izin yok; yön seçili şehirden","fr":"Localisation refusée; direction depuis la ville choisie","ur":"مقام کی اجازت نہیں؛ سمت منتخب شہر سے","id":"Lokasi tidak diizinkan; arah dari kota terpilih","ms":"Lokasi tidak dibenarkan; arah dari bandar dipilih"],
        "yourLocation":["ar":"موقعك الحالي","en":"your current location","tr":"mevcut konumunuz","fr":"votre position","ur":"آپ کا موجودہ مقام","id":"lokasi Anda","ms":"lokasi anda"],
        "classicNaskh":["ar":"سيريف النظام","en":"System Serif","tr":"Sistem Serif","fr":"Serif système","ur":"سسٹم سیرف","id":"Serif Sistem","ms":"Serif Sistem"],
        "backup":["ar":"نسخة احتياطية (مشاركة)","en":"Backup (share)","tr":"Yedek (paylaş)","fr":"Sauvegarde (partager)","ur":"بیک اپ (شیئر)","id":"Cadangan (bagikan)","ms":"Sandaran (kongsi)"],
        "statsBookmarks":["ar":"علامة مرجعية","en":"bookmarks","tr":"yer imi","fr":"signets","ur":"بک مارکس","id":"markah","ms":"penanda"],
        "statsAdhkar":["ar":"ذكر مكتمل اليوم","en":"adhkar completed today","tr":"bugün tamamlanan zikir","fr":"invocations terminées aujourd'hui","ur":"آج مکمل اذکار","id":"zikir selesai hari ini","ms":"zikir selesai hari ini"],
        "statsTasbeeh":["ar":"عدّة السبحة الحالية","en":"current tasbeeh count","tr":"mevcut tesbih sayısı","fr":"compteur tasbih actuel","ur":"موجودہ تسبیح گنتی","id":"hitungan tasbih saat ini","ms":"kiraan tasbih semasa"],
        "hello":["ar":"أهلًا","en":"Hello","tr":"Merhaba","fr":"Bonjour","ur":"السلام علیکم","id":"Halo","ms":"Helo"],
        "pleaseWait":["ar":"يرجى الانتظار","en":"Please wait","tr":"Lütfen bekleyin","fr":"Veuillez patienter","ur":"براہ کرم انتظار کریں","id":"Mohon tunggu","ms":"Sila tunggu"],
        "introFeatures":["ar":"قرآن - مواقيت - أذكار","en":"Quran - Prayer - Adhkar","tr":"Kur'an - Namaz - Zikir","fr":"Coran - Prière - Invocations","ur":"قرآن - نماز - اذکار","id":"Al-Qur'an - Salat - Zikir","ms":"Al-Quran - Solat - Zikir"],
        "accountSubtitle":["ar":"اختياري - مميزات محلية","en":"Optional - local perks","tr":"İsteğe bağlı - yerel avantajlar","fr":"Optionnel - avantages locaux","ur":"اختیاری - مقامی سہولتیں","id":"Opsional - keuntungan lokal","ms":"Pilihan - kelebihan tempatan"],
        "fontSubtitle":["ar":"يغيّر خط التطبيق بالكامل","en":"Changes the whole app font","tr":"Tüm uygulama yazısını değiştirir","fr":"Change toute la police de l'app","ur":"پورے ایپ کا فونٹ بدلتا ہے","id":"Mengubah font seluruh aplikasi","ms":"Menukar fon seluruh aplikasi"],
        "alarmSubtitle":["ar":"تنبيه قبل كل صلاة","en":"Alert before each prayer","tr":"Her namazdan önce uyarı","fr":"Alerte avant chaque prière","ur":"ہر نماز سے پہلے اطلاع","id":"Pengingat sebelum tiap salat","ms":"Peringatan sebelum setiap solat"],
        "storageSubtitle":["ar":"داخلي ومؤقت","en":"Internal and cache","tr":"Dahili ve önbellek","fr":"Interne et cache","ur":"اندرونی اور کیش","id":"Internal dan cache","ms":"Dalaman dan cache"],
        "salawatSubtitle":["ar":"تذكير اختياري","en":"Optional reminder","tr":"İsteğe bağlı hatırlatma","fr":"Rappel optionnel","ur":"اختیاری یاددہانی","id":"Pengingat opsional","ms":"Peringatan pilihan"],
        "localAccount":["ar":"تفعيل حساب محلي على الجهاز","en":"Activate a local on-device account","tr":"Cihazda yerel hesap etkinleştir","fr":"Activer un compte local","ur":"آلے پر مقامی اکاؤنٹ فعال کریں","id":"Aktifkan akun lokal di perangkat","ms":"Aktifkan akaun tempatan"],
        "signInUnavailable":["ar":"تسجيل Apple غير متاح في هذه النسخة المثبتة جانبيًا؛ فعّل الحساب المحلي بدلًا منه","en":"Apple sign-in is unavailable in this sideloaded build; use the local account instead","tr":"Apple girişi bu sürümde kullanılamıyor; yerel hesabı kullanın","fr":"Connexion Apple indisponible dans cette version; utilisez le compte local","ur":"اس نسخے میں Apple سائن ان دستیاب نہیں؛ مقامی اکاؤنٹ استعمال کریں","id":"Masuk Apple tidak tersedia di versi ini; gunakan akun lokal","ms":"Log masuk Apple tidak tersedia; guna akaun tempatan"],
        "restoreBackup":["ar":"استرجاع نسخة احتياطية","en":"Restore backup","tr":"Yedeği geri yükle","fr":"Restaurer la sauvegarde","ur":"بیک اپ بحال کریں","id":"Pulihkan cadangan","ms":"Pulihkan sandaran"],
        "pasteBackup":["ar":"الصق نص النسخة الاحتياطية هنا","en":"Paste backup text here","tr":"Yedek metnini buraya yapıştırın","fr":"Collez le texte de sauvegarde ici","ur":"بیک اپ متن یہاں چسپاں کریں","id":"Tempel teks cadangan di sini","ms":"Tampal teks sandaran di sini"],
        "restore":["ar":"استرجاع","en":"Restore","tr":"Geri yükle","fr":"Restaurer","ur":"بحال کریں","id":"Pulihkan","ms":"Pulihkan"],
        "restored":["ar":"تم استرجاع النسخة الاحتياطية","en":"Backup restored","tr":"Yedek geri yüklendi","fr":"Sauvegarde restaurée","ur":"بیک اپ بحال ہو گیا","id":"Cadangan dipulihkan","ms":"Sandaran dipulihkan"],
        "invalidBackup":["ar":"نص النسخة غير صالح","en":"Invalid backup text","tr":"Geçersiz yedek metni","fr":"Texte de sauvegarde invalide","ur":"غلط بیک اپ متن","id":"Teks cadangan tidak valid","ms":"Teks sandaran tidak sah"],
        "openSettings":["ar":"فتح إعدادات الجهاز","en":"Open device Settings","tr":"Cihaz ayarlarını aç","fr":"Ouvrir les réglages","ur":"آلے کی ترتیبات کھولیں","id":"Buka Pengaturan perangkat","ms":"Buka Tetapan peranti"],
        "retry":["ar":"إعادة المحاولة","en":"Retry","tr":"Tekrar dene","fr":"Réessayer","ur":"دوبارہ کوشش","id":"Coba lagi","ms":"Cuba lagi"],
        "nearestCity":["ar":"أقرب مدينة لموقعي","en":"Nearest city to my location","tr":"Konumuma en yakın şehir","fr":"Ville la plus proche","ur":"میرے مقام سے قریب ترین شہر","id":"Kota terdekat dari lokasi saya","ms":"Bandar terdekat dengan lokasi saya"],
        "manualAdjust":["ar":"تعديل يدوي للمواقيت (دقائق)","en":"Manual time adjustment (minutes)","tr":"Manuel vakit ayarı (dakika)","fr":"Ajustement manuel (minutes)","ur":"اوقات کی دستی تبدیلی (منٹ)","id":"Penyesuaian manual (menit)","ms":"Pelarasan manual (minit)"],
        "aboutSakina":["ar":"حول سكينة","en":"About Sakina","tr":"Sakina Hakkında","fr":"À propos de Sakina","ur":"سکینہ کے بارے میں","id":"Tentang Sakina","ms":"Perihal Sakina"],
        "signInApple":["ar":"تسجيل الدخول بـApple","en":"Sign in with Apple","tr":"Apple ile giriş yap","fr":"Se connecter avec Apple","ur":"Apple سے سائن ان کریں","id":"Masuk dengan Apple","ms":"Log masuk dengan Apple"],
        "addBookmark":["ar":"إضافة علامة مرجعية","en":"Add bookmark","tr":"Yer imi ekle","fr":"Ajouter un signet","ur":"بک مارک شامل کریں","id":"Tambah markah","ms":"Tambah penanda"],
        "removeBookmark":["ar":"إزالة العلامة المرجعية","en":"Remove bookmark","tr":"Yer imini kaldır","fr":"Retirer le signet","ur":"بک مارک ہٹائیں","id":"Hapus markah","ms":"Buang penanda"],
        "fontSizeMenu":["ar":"حجم خط المصحف","en":"Quran font size","tr":"Kur'an yazı boyutu","fr":"Taille de police du Coran","ur":"قرآن فونٹ سائز","id":"Ukuran font Al-Qur'an","ms":"Saiz fon Al-Quran"],
        "undo":["ar":"تراجع","en":"Undo","tr":"Geri al","fr":"Annuler","ur":"واپس کریں","id":"Urungkan","ms":"Buat asal"],
        "roundedFont":["ar":"مستدير","en":"Rounded","tr":"Yuvarlak","fr":"Arrondie","ur":"گول","id":"Bulat","ms":"Bulat"],
        "notifRenewNote":["ar":"تُجدَّد تنبيهات الصلاة عند فتح التطبيق وتغطي نحو 12 يومًا؛ افتح التطبيق من وقت لآخر حتى لا تقف.","en":"Prayer alerts renew when you open the app and cover about 12 days; open it now and then so they do not stop.","tr":"Namaz bildirimleri uygulama açılınca yenilenir ve yaklaşık 12 günü kapsar; durmaması için ara sıra açın.","fr":"Les alertes se renouvellent à l'ouverture et couvrent environ 12 jours; ouvrez l'app de temps en temps.","ur":"نماز کی اطلاعات ایپ کھولنے پر تجدید ہوتی ہیں اور تقریباً 12 دن کا احاطہ کرتی ہیں؛ کبھی کبھار ایپ کھولیں۔","id":"Pengingat salat diperbarui saat aplikasi dibuka dan mencakup sekitar 12 hari; buka sesekali agar tidak berhenti.","ms":"Peringatan solat diperbaharui apabila aplikasi dibuka dan meliputi kira-kira 12 hari; buka sekali-sekala."],
        "method_turkey":["ar":"الشؤون الدينية التركية","en":"Turkish Diyanet","tr":"Diyanet","fr":"Diyanet turc","ur":"ترک دیانت","id":"Diyanet Turki","ms":"Diyanet Turki"],
        "method_morocco":["ar":"المغرب","en":"Morocco","tr":"Fas","fr":"Maroc","ur":"مراکش","id":"Maroko","ms":"Maghribi"],
        "method_malaysia":["ar":"ماليزيا JAKIM","en":"Malaysia JAKIM","tr":"Malezya JAKIM","fr":"Malaisie JAKIM","ur":"ملائیشیا JAKIM","id":"Malaysia JAKIM","ms":"Malaysia JAKIM"],
        "method_indonesia":["ar":"إندونيسيا","en":"Indonesia","tr":"Endonezya","fr":"Indonésie","ur":"انڈونیشیا","id":"Indonesia","ms":"Indonesia"],
        "backupPlainNote":["ar":"تنبيه: النسخة نص عادي غير مشفر وفيها اسمك وإعداداتك؛ شاركها فقط مع من تثق به.","en":"Note: the backup is plain unencrypted text with your name and settings; share only with people you trust.","tr":"Not: yedek, adınızı ve ayarlarınızı içeren şifresiz düz metindir; yalnızca güvendiğiniz kişilerle paylaşın.","fr":"Note : la sauvegarde est en texte clair non chiffré avec votre nom et vos réglages; ne la partagez qu'avec des personnes de confiance.","ur":"نوٹ: بیک اپ سادہ غیر خفیہ متن ہے جس میں آپ کا نام اور ترتیبات ہیں؛ صرف قابل اعتماد لوگوں سے بانٹیں۔","id":"Catatan: cadangan berupa teks biasa tak terenkripsi berisi nama dan pengaturan Anda; bagikan hanya ke orang tepercaya.","ms":"Nota: sandaran ialah teks biasa tidak disulitkan dengan nama dan tetapan anda; kongsi hanya dengan orang dipercayai."],
        "signOutClear":["ar":"تسجيل الخروج ومسح بيانات الحساب من الجهاز","en":"Sign out and clear account data from this device","tr":"Çıkış yap ve hesap verilerini bu cihazdan sil","fr":"Se déconnecter et effacer les données du compte de cet appareil","ur":"سائن آؤٹ کریں اور اس آلے سے اکاؤنٹ ڈیٹا صاف کریں","id":"Keluar dan hapus data akun dari perangkat ini","ms":"Log keluar dan padam data akaun dari peranti ini"],
        "clearCacheConfirm":["ar":"مسح الملفات المؤقتة؟","en":"Clear temporary files?","tr":"Geçici dosyalar silinsin mi?","fr":"Effacer les fichiers temporaires ?","ur":"عارضی فائلیں صاف کریں؟","id":"Hapus berkas sementara?","ms":"Padam fail sementara?"],
        "resetAppData":["ar":"إعادة ضبط بيانات التطبيق","en":"Reset app data","tr":"Uygulama verilerini sıfırla","fr":"Réinitialiser les données de l'app","ur":"ایپ ڈیٹا ری سیٹ کریں","id":"Atur ulang data aplikasi","ms":"Set semula data aplikasi"],
        "rounds":["ar":"جولات","en":"rounds","tr":"tur","fr":"tours","ur":"دور","id":"putaran","ms":"pusingan"],
        "openTarget":["ar":"مفتوح","en":"Open","tr":"Açık","fr":"Libre","ur":"کھلا","id":"Bebas","ms":"Bebas"],
        "nearestConfirm":["ar":"أقرب مدينة","en":"Nearest city","tr":"En yakın şehir","fr":"Ville la plus proche","ur":"قریب ترین شہر","id":"Kota terdekat","ms":"Bandar terdekat"],
        "awayKm":["ar":"على بعد","en":"away","tr":"uzakta","fr":"à","ur":"فاصلے پر","id":"jarak","ms":"jarak"],
        "useCity":["ar":"استخدام هذه المدينة","en":"Use this city","tr":"Bu şehri kullan","fr":"Utiliser cette ville","ur":"یہ شہر استعمال کریں","id":"Gunakan kota ini","ms":"Guna bandar ini"],
        "cancel":["ar":"إلغاء","en":"Cancel","tr":"İptal","fr":"Annuler","ur":"منسوخ","id":"Batal","ms":"Batal"],
        "compassUnavailable":["ar":"البوصلة غير متاحة على هذا الجهاز؛ الاتجاه محسوب من المدينة","en":"Compass unavailable on this device; direction from city","tr":"Bu cihazda pusula yok; yön şehirden","fr":"Boussole indisponible; direction depuis la ville","ur":"اس آلے پر کمپاس دستیاب نہیں؛ سمت شہر سے","id":"Kompas tidak tersedia; arah dari kota","ms":"Kompas tidak tersedia; arah dari bandar"],
        "homeTab":["ar":"الرئيسية","en":"Home","tr":"Ana Sayfa","fr":"Accueil","ur":"ہوم","id":"Beranda","ms":"Utama"],
        "interface":["ar":"الواجهة","en":"Interface","tr":"Arayüz","fr":"Interface","ur":"انٹرفیس","id":"Antarmuka","ms":"Antara Muka"],
        "interfaceChoose":["ar":"اختر المناسبة ليك","en":"Choose what suits you","tr":"Size uygun olanı seçin","fr":"Choisissez ce qui vous convient","ur":"اپنے لیے مناسب چنیں","id":"Pilih yang cocok untuk Anda","ms":"Pilih yang sesuai untuk anda"],
        "interfaceSimple":["ar":"البسيط","en":"Simple","tr":"Sade","fr":"Simple","ur":"سادہ","id":"Sederhana","ms":"Ringkas"],
        "interfaceDistinctive":["ar":"المميز","en":"Distinctive","tr":"Zengin","fr":"Riche","ur":"ممتاز","id":"Istimewa","ms":"Istimewa"],
        "interfaceSimpleDesc":["ar":"هادئ ونظيف، وكل حاجة في مكانها","en":"Calm and clean, everything in place","tr":"Sakin ve temiz, her şey yerinde","fr":"Calme et épuré, tout à sa place","ur":"پرسکون اور صاف، سب کچھ اپنی جگہ","id":"Tenang dan bersih, semua pada tempatnya","ms":"Tenang dan bersih, semuanya di tempatnya"],
        "interfaceDistinctiveDesc":["ar":"بطاقات غنية وكل المميزات قدامك","en":"Rich cards with all features up front","tr":"Zengin kartlar, tüm özellikler önünüzde","fr":"Cartes riches, toutes les fonctions devant vous","ur":"بھرپور کارڈز، تمام خصوصیات سامنے","id":"Kartu kaya, semua fitur di depan Anda","ms":"Kad kaya, semua ciri di hadapan anda"],
        "usedNow":["ar":"المستخدمة الآن","en":"In use now","tr":"Şu an kullanılıyor","fr":"Utilisée maintenant","ur":"ابھی استعمال میں","id":"Sedang digunakan","ms":"Sedang digunakan"],
        "tapToTry":["ar":"اضغط للتجربة","en":"Tap to try","tr":"Denemek için dokunun","fr":"Touchez pour essayer","ur":"آزمانے کے لیے دبائیں","id":"Ketuk untuk mencoba","ms":"Ketik untuk cuba"],
        "tryInHome":["ar":"جرّبها في الرئيسية","en":"Try it on Home","tr":"Ana sayfada dene","fr":"Essayez-la sur l'accueil","ur":"ہوم پر آزمائیں","id":"Coba di Beranda","ms":"Cuba di Utama"],
        "switchedTo":["ar":"تم التبديل إلى واجهة","en":"Switched to interface","tr":"Arayüze geçildi:","fr":"Interface changée :","ur":"انٹرفیس بدل گئی:","id":"Beralih ke antarmuka","ms":"Bertukar ke antara muka"],
        "alreadyUsed":["ar":"دي الواجهة المستخدمة الآن","en":"This interface is already in use","tr":"Bu arayüz zaten kullanılıyor","fr":"Cette interface est déjà utilisée","ur":"یہ انٹرفیس پہلے سے استعمال میں ہے","id":"Antarmuka ini sudah digunakan","ms":"Antara muka ini sudah digunakan"],
        "goodMorning":["ar":"صباح الخير","en":"Good morning","tr":"Günaydın","fr":"Bonjour","ur":"صبح بخیر","id":"Selamat pagi","ms":"Selamat pagi"],
        "goodEvening":["ar":"مساء الخير","en":"Good evening","tr":"İyi akşamlar","fr":"Bonsoir","ur":"شام بخیر","id":"Selamat malam","ms":"Selamat petang"],
        "goodDay":["ar":"طاب يومك","en":"Have a good day","tr":"İyi günler","fr":"Bonne journée","ur":"آپ کا دن اچھا ہو","id":"Semoga harimu baik","ms":"Semoga hari anda baik"],
        "calmNight":["ar":"ليلة هادئة","en":"A calm night","tr":"Sakin bir gece","fr":"Une nuit calme","ur":"پرسکون رات","id":"Malam yang tenang","ms":"Malam yang tenang"],
        "verseOfDay":["ar":"آية اليوم","en":"Verse of the Day","tr":"Günün Ayeti","fr":"Verset du jour","ur":"آج کی آیت","id":"Ayat Hari Ini","ms":"Ayat Hari Ini"],
        "copyWord":["ar":"نسخ","en":"Copy","tr":"Kopyala","fr":"Copier","ur":"کاپی","id":"Salin","ms":"Salin"],
        "shareWord":["ar":"مشاركة","en":"Share","tr":"Paylaş","fr":"Partager","ur":"شیئر","id":"Bagikan","ms":"Kongsi"],
        "momentDhikr":["ar":"ذكر اللحظة","en":"Dhikr of the Moment","tr":"Anın Zikri","fr":"Dhikr du moment","ur":"لمحے کا ذکر","id":"Zikir Saat Ini","ms":"Zikir Saat Ini"],
        "startCounting":["ar":"ابدأ العدّ","en":"Start counting","tr":"Saymaya başla","fr":"Commencer à compter","ur":"گننا شروع کریں","id":"Mulai menghitung","ms":"Mula mengira"],
        "anotherDhikr":["ar":"ذكر آخر","en":"Another dhikr","tr":"Başka zikir","fr":"Autre dhikr","ur":"دوسرا ذکر","id":"Zikir lain","ms":"Zikir lain"],
        "timesWord":["ar":"مرة","en":"times","tr":"kez","fr":"fois","ur":"مرتبہ","id":"kali","ms":"kali"],
        "todayProgress":["ar":"تقدّمك اليوم","en":"Your progress today","tr":"Bugünkü ilerlemeniz","fr":"Votre progression du jour","ur":"آج کی پیش رفت","id":"Kemajuanmu hari ini","ms":"Kemajuan anda hari ini"],
        "prayersWord":["ar":"الصلوات","en":"Prayers","tr":"Namazlar","fr":"Prières","ur":"نمازیں","id":"Salat","ms":"Solat"],
        "wirdWord":["ar":"الورد","en":"Wird","tr":"Vird","fr":"Wird","ur":"ورد","id":"Wirid","ms":"Wirid"],
        "dailyWird":["ar":"الورد اليومي","en":"Daily Wird","tr":"Günlük Vird","fr":"Wird quotidien","ur":"روزانہ ورد","id":"Wirid Harian","ms":"Wirid Harian"],
        "quickAccess":["ar":"وصول سريع","en":"Quick Access","tr":"Hızlı Erişim","fr":"Accès rapide","ur":"فوری رسائی","id":"Akses Cepat","ms":"Akses Pantas"],
        "quickAccessSub":["ar":"مرتبة حسب استخدامك","en":"Ordered by your use","tr":"Kullanımınıza göre sıralı","fr":"Trié selon votre usage","ur":"آپ کے استعمال کے مطابق","id":"Diurutkan menurut penggunaanmu","ms":"Disusun mengikut penggunaan anda"],
        "duas":["ar":"الأدعية","en":"Duas","tr":"Dualar","fr":"Invocations","ur":"دعائیں","id":"Doa","ms":"Doa"],
        "khatma":["ar":"الختمة","en":"Khatma","tr":"Hatim","fr":"Khatma","ur":"ختم","id":"Khatam","ms":"Khatam"],
        "learnPrayer":["ar":"تعليم الصلاة","en":"Learn Prayer","tr":"Namazı Öğren","fr":"Apprendre la prière","ur":"نماز سیکھیں","id":"Belajar Salat","ms":"Belajar Solat"],
        "allSections":["ar":"كل الأقسام","en":"All Sections","tr":"Tüm Bölümler","fr":"Toutes les sections","ur":"تمام حصے","id":"Semua Bagian","ms":"Semua Bahagian"],
        "allFeatures":["ar":"كل المميزات","en":"All Features","tr":"Tüm Özellikler","fr":"Toutes les fonctions","ur":"تمام خصوصیات","id":"Semua Fitur","ms":"Semua Ciri"],
        "nearbyMosques":["ar":"مساجد قريبة","en":"Nearby Mosques","tr":"Yakındaki Camiler","fr":"Mosquées proches","ur":"قریبی مساجد","id":"Masjid Terdekat","ms":"Masjid Berdekatan"],
        "nearestToYou":["ar":"الأقرب إليك","en":"Nearest to you","tr":"Size en yakın","fr":"Le plus proche de vous","ur":"آپ کے قریب ترین","id":"Terdekat denganmu","ms":"Terdekat dengan anda"],
        "qiblaWord":["ar":"القبلة","en":"Qibla","tr":"Kıble","fr":"Qibla","ur":"قبلہ","id":"Kiblat","ms":"Kiblat"],
        "kaabaDirection":["ar":"اتجاه الكعبة","en":"Direction of the Kaaba","tr":"Kâbe yönü","fr":"Direction de la Kaaba","ur":"کعبے کی سمت","id":"Arah Kaaba","ms":"Arah Kaabah"],
        "startYourDay":["ar":"ابدأ يومك بها","en":"Start your day with them","tr":"Güne onlarla başlayın","fr":"Commencez votre journée avec","ur":"دن کا آغاز ان سے کریں","id":"Mulai harimu dengannya","ms":"Mulakan hari anda dengannya"],
        "itsTime":["ar":"حان وقتها","en":"It's time","tr":"Vakti geldi","fr":"C'est l'heure","ur":"وقت ہو گیا","id":"Sudah waktunya","ms":"Sudah masanya"],
        "discover":["ar":"اكتشف","en":"Discover","tr":"Keşfet","fr":"Découvrir","ur":"دریافت کریں","id":"Temukan","ms":"Terokai"],
        "enableReminder":["ar":"فعّل التذكير","en":"Enable reminder","tr":"Hatırlatmayı aç","fr":"Activer le rappel","ur":"یاددہانی فعال کریں","id":"Aktifkan pengingat","ms":"Aktifkan peringatan"],
        "reminderOn":["ar":"التذكير مفعّل ✓","en":"Reminder on ✓","tr":"Hatırlatma açık ✓","fr":"Rappel activé ✓","ur":"یاددہانی فعال ✓","id":"Pengingat aktif ✓","ms":"Peringatan aktif ✓"],
        "salawatHourlySub":["ar":"تذكير كل ساعة — اختياري","en":"Hourly reminder — optional","tr":"Saatlik hatırlatma — isteğe bağlı","fr":"Rappel horaire — optionnel","ur":"ہر گھنٹے یاددہانی — اختیاری","id":"Pengingat tiap jam — opsional","ms":"Peringatan setiap jam — pilihan"],
        "enableIt":["ar":"فعّله","en":"Enable","tr":"Aç","fr":"Activer","ur":"فعال کریں","id":"Aktifkan","ms":"Aktifkan"],
        "enabledWord":["ar":"مفعّل ✓","en":"On ✓","tr":"Açık ✓","fr":"Activé ✓","ur":"فعال ✓","id":"Aktif ✓","ms":"Aktif ✓"],
        "yourDaySimple":["ar":"يومك ببساطة","en":"Your day, simply","tr":"Gününüz sadelikle","fr":"Votre journée, simplement","ur":"آپ کا دن سادگی سے","id":"Harimu dengan sederhana","ms":"Hari anda dengan ringkas"],
        "threeSteps":["ar":"ثلاث خطوات فقط لليوم — اضغط للتعليم عليها","en":"Just three steps today — tap to check them off","tr":"Bugün sadece üç adım — işaretlemek için dokunun","fr":"Trois étapes aujourd'hui — touchez pour cocher","ur":"آج صرف تین قدم — نشان لگانے کے لیے دبائیں","id":"Tiga langkah hari ini — ketuk untuk menandai","ms":"Tiga langkah hari ini — ketik untuk menanda"],
        "prayStep":["ar":"صلِّ","en":"Pray","tr":"Namaz kıl:","fr":"Priez","ur":"نماز پڑھیں:","id":"Salat","ms":"Solat"],
        "readWird":["ar":"اقرأ وردك","en":"Read your wird","tr":"Virdinizi okuyun","fr":"Lisez votre wird","ur":"اپنا ورد پڑھیں","id":"Baca wiridmu","ms":"Baca wirid anda"],
        "alertOn":["ar":"تنبيه مفعّل","en":"Alert on","tr":"Bildirim açık","fr":"Alerte activée","ur":"اطلاع فعال","id":"Pengingat aktif","ms":"Peringatan aktif"],
        "alertOff":["ar":"تنبيه غير مفعّل","en":"Alert off","tr":"Bildirim kapalı","fr":"Alerte désactivée","ur":"اطلاع بند","id":"Pengingat mati","ms":"Peringatan mati"],
        "reorderHome":["ar":"رتّب رئيسيتك","en":"Arrange your Home","tr":"Ana sayfanızı düzenleyin","fr":"Organisez votre accueil","ur":"اپنا ہوم ترتیب دیں","id":"Atur Berandamu","ms":"Susun Utama anda"],
        "chooseFirst":["ar":"اختر ما يظهر أولًا","en":"Choose what shows first","tr":"Önce ne görünecek seçin","fr":"Choisissez ce qui s'affiche d'abord","ur":"پہلے کیا دکھے چنیں","id":"Pilih yang tampil pertama","ms":"Pilih yang dipaparkan dahulu"],
        "customizeHome":["ar":"تخصيص الرئيسية","en":"Customize Home","tr":"Ana Sayfayı Özelleştir","fr":"Personnaliser l'accueil","ur":"ہوم حسبِ منشا","id":"Sesuaikan Beranda","ms":"Sesuaikan Utama"],
        "reorderCardsSub":["ar":"رتّب البطاقات على ذوقك","en":"Arrange the cards your way","tr":"Kartları zevkinize göre düzenleyin","fr":"Disposez les cartes à votre goût","ur":"کارڈز اپنے ذوق سے ترتیب دیں","id":"Atur kartu sesuai seleramu","ms":"Susun kad mengikut cita rasa anda"],
        "everyCardReal":["ar":"كل بطاقة تفتح ميزتها الحقيقية","en":"Every card opens its real feature","tr":"Her kart gerçek özelliğini açar","fr":"Chaque carte ouvre sa vraie fonction","ur":"ہر کارڈ اپنی اصل خصوصیت کھولتا ہے","id":"Setiap kartu membuka fitur aslinya","ms":"Setiap kad membuka ciri sebenarnya"],
        "duha":["ar":"الضحى","en":"Duha","tr":"Kuşluk","fr":"Duha","ur":"چاشت","id":"Duha","ms":"Duha"],
        "midnight":["ar":"منتصف الليل","en":"Midnight","tr":"Gece yarısı","fr":"Minuit","ur":"آدھی رات","id":"Tengah malam","ms":"Tengah malam"],
        "lastThird":["ar":"الثلث الأخير","en":"Last third","tr":"Son üçte bir","fr":"Dernier tiers","ur":"آخری تہائی","id":"Sepertiga terakhir","ms":"Sepertiga terakhir"],
        "whiteDays":["ar":"الأيام البيض — يُسنّ صيامها","en":"White days — fasting them is sunnah","tr":"Beyaz günler — oruç sünnet","fr":"Jours blancs — jeûne recommandé","ur":"ایام بیض — روزہ سنت ہے","id":"Hari putih — puasa sunnah","ms":"Hari putih — puasa sunat"],
        "whiteDaysSoon":["ar":"الأيام البيض قادمة — يُسنّ صيامها","en":"White days are coming — fasting is sunnah","tr":"Beyaz günler geliyor — oruç sünnet","fr":"Les jours blancs approchent","ur":"ایام بیض آ رہے ہیں — روزہ سنت ہے","id":"Hari putih akan datang — puasa sunnah","ms":"Hari putih akan datang — puasa sunat"],
        "remainingWord":["ar":"تبقّى","en":"Remaining","tr":"Kalan","fr":"Restant","ur":"باقی","id":"Tersisa","ms":"Baki"],
        "adhkarWord":["ar":"أذكار","en":"adhkar","tr":"zikir","fr":"invocations","ur":"اذکار","id":"zikir","ms":"zikir"],
        "verseCopied":["ar":"تم نسخ الآية","en":"Verse copied","tr":"Ayet kopyalandı","fr":"Verset copié","ur":"آیت کاپی ہو گئی","id":"Ayat disalin","ms":"Ayat disalin"],
        "stepDone":["ar":"أحسنت — خطوة تمّت","en":"Well done — step complete","tr":"Aferin — adım tamam","fr":"Bravo — étape terminée","ur":"شاباش — قدم مکمل","id":"Bagus — langkah selesai","ms":"Syabas — langkah selesai"],
        "stepUndone":["ar":"أُلغي التعليم على الخطوة","en":"Step unchecked","tr":"Adım işareti kaldırıldı","fr":"Étape décochée","ur":"قدم کا نشان ہٹ گیا","id":"Tanda langkah dibatalkan","ms":"Tanda langkah dibatalkan"],
        "homeReordered":["ar":"تم ترتيب الرئيسية","en":"Home arranged","tr":"Ana sayfa düzenlendi","fr":"Accueil organisé","ur":"ہوم ترتیب پا گیا","id":"Beranda diatur","ms":"Utama disusun"],
        "doneWord":["ar":"تم","en":"Done","tr":"Tamam","fr":"Terminé","ur":"ہو گیا","id":"Selesai","ms":"Selesai"],
        "hourShort":["ar":"س","en":"h","tr":"sa","fr":"h","ur":"گھنٹہ","id":"j","ms":"j"],
        "minShort":["ar":"د","en":"m","tr":"dk","fr":"min","ur":"منٹ","id":"mnt","ms":"mnt"],
        "morningAdhkar":["ar":"أذكار الصباح","en":"Morning Adhkar","tr":"Sabah Zikirleri","fr":"Invocations du matin","ur":"صبح کے اذکار","id":"Zikir Pagi","ms":"Zikir Pagi"],
        "eveningAdhkar":["ar":"أذكار المساء","en":"Evening Adhkar","tr":"Akşam Zikirleri","fr":"Invocations du soir","ur":"شام کے اذکار","id":"Zikir Petang","ms":"Zikir Petang"],
        "sleepAdhkar":["ar":"أذكار النوم","en":"Sleep Adhkar","tr":"Uyku Zikirleri","fr":"Invocations du sommeil","ur":"سونے کے اذکار","id":"Zikir Tidur","ms":"Zikir Tidur"],
        "guide1":["ar":"توضأ وضوءًا كاملًا، ثم استقبل القبلة وانوِ الصلاة بقلبك.","en":"Make full wudu, face the Qibla and intend the prayer in your heart.","tr":"Tam abdest alın, kıbleye dönün ve kalbinizle niyet edin.","fr":"Faites vos ablutions, tournez-vous vers la Qibla et formulez l'intention.","ur":"مکمل وضو کریں، قبلہ رخ ہوں اور دل سے نیت کریں۔","id":"Berwudhu sempurna, hadap kiblat dan niatkan salat.","ms":"Berwuduk sempurna, hadap kiblat dan niatkan solat."],
        "guide2":["ar":"كبّر تكبيرة الإحرام، واقرأ الفاتحة وما تيسّر من القرآن في كل ركعة.","en":"Say the opening takbir, recite Al-Fatiha and what you can of the Quran in each rak'ah.","tr":"İftitah tekbiri alın, her rekâtta Fatiha ve kolayınıza geleni okuyun.","fr":"Prononcez le takbir d'ouverture, récitez Al-Fatiha et ce que vous pouvez à chaque rak'a.","ur":"تکبیر تحریمہ کہیں، ہر رکعت میں فاتحہ اور جو میسر ہو پڑھیں۔","id":"Takbiratul ihram, baca Al-Fatihah dan ayat yang mudah di tiap rakaat.","ms":"Takbiratul ihram, baca Al-Fatihah dan ayat yang mudah pada setiap rakaat."],
        "guide3":["ar":"اركع واسجد بطمأنينة، واجلس للتشهد في آخر الصلاة.","en":"Bow and prostrate with tranquility, and sit for tashahhud at the end.","tr":"Rükû ve secdeyi sükûnetle yapın, sonunda tahiyyata oturun.","fr":"Inclinez-vous et prosternez-vous avec sérénité, asseyez-vous pour le tachahhoud.","ur":"اطمینان سے رکوع و سجود کریں اور آخر میں تشہد کے لیے بیٹھیں۔","id":"Rukuk dan sujud dengan tenang, duduk tasyahud di akhir.","ms":"Rukuk dan sujud dengan tenang, duduk tahiyat di akhir."],
        "guide4":["ar":"سلّم عن يمينك وشمالك، ثم اذكر الله بأذكار بعد الصلاة.","en":"Give salam to your right and left, then remember Allah with the after-prayer adhkar.","tr":"Sağa ve sola selam verin, sonra namaz sonrası zikirleri yapın.","fr":"Saluez à droite et à gauche, puis faites les invocations après la prière.","ur":"دائیں بائیں سلام پھیریں، پھر بعد نماز اذکار کریں۔","id":"Salam ke kanan dan kiri, lalu zikir setelah salat.","ms":"Salam ke kanan dan kiri, kemudian zikir selepas solat."],
        "yourName":["ar":"اسمك (اختياري)","en":"Your name (optional)","tr":"Adınız (isteğe bağlı)","fr":"Votre nom (optionnel)","ur":"آپ کا نام (اختیاری)","id":"Nama Anda (opsional)","ms":"Nama anda (pilihan)"],
    ]
    static func t(_ key:String)->String{ table[key]?[lang] ?? table[key]?["ar"] ?? key }
    static var isRTL: Bool { lang=="ar" || lang=="ur" }
}

// MARK: - الجذر

struct ContentView: View {
    @StateObject private var store = QuranStore()
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("language") private var language = "ar"
    @AppStorage("fontFamily") private var fontFamily = "serif"
    @AppStorage("introSeenBuild") private var introSeenBuild = ""
    @AppStorage("interfaceStyle") private var interfaceStyle = "simple"
    @State private var selectedTab = 0
    @State private var showIntro: Bool
    private var currentBuild: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return "\(v)-\(b)"
    }
    init() {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        // يُحسب قبل أول رسم فلا يظهر التطبيق لحظة قبل الانترو.
        _showIntro = State(initialValue: UserDefaults.standard.string(forKey: "introSeenBuild") != "\(v)-\(b)")
    }
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var deviceScheme
    private var effectiveScheme: ColorScheme {
        appearance == "dark" ? .dark : appearance == "light" ? .light : deviceScheme
    }
    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HomeView(selectedTab: $selectedTab).tabItem { Label(L10n.t("homeTab"), systemImage: "house.fill") }.tag(0)
                PrayerView().tabItem { Label(L10n.t("prayerTimes"), systemImage: "clock.fill") }.tag(1)
                MushafView().tabItem { Label(L10n.t("mushaf"), systemImage: "book.closed.fill") }.tag(2)
                AdhkarView().tabItem { Label(L10n.t("adhkar"), systemImage: "sparkles") }.tag(3)
                SettingsView(selectedTab: $selectedTab).tabItem { Label(L10n.t("settings"), systemImage: "gearshape.fill") }.tag(4)
            }
            .tint(SakinaTheme.accentText(effectiveScheme))
            .font(sakinaAppFont(17))
            .accessibilityHidden(showIntro)
            if showIntro {
                IntroView { introSeenBuild = currentBuild; withAnimation { showIntro = false } }
                    .transition(.opacity)
                    .accessibilityAddTraits(.isModal)
            }
        }
        .environmentObject(store)
        .onAppear {
            // أول تشغيل فقط: تثبيت لغة الجهاز المدعومة حتى لا يبدأ عربيًا دائمًا.
            if UserDefaults.standard.string(forKey: "language") == nil { language = L10n.lang }
            UserDefaults.standard.set([language], forKey: "AppleLanguages")
            // الانترو مرة واحدة لكل إصدار، لا مع كل تشغيل.
            if introSeenBuild != currentBuild { showIntro = true; introSeenBuild = currentBuild }
            resetAdhkarIfNewDay(); scheduleSakinaNotifications(); applySakinaChromeFont()
        }
        .onChange(of: fontFamily) { _, _ in applySakinaChromeFont() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { resetAdhkarIfNewDay(); scheduleSakinaNotifications() } }
        .onChange(of: language) { _, new in
            UserDefaults.standard.set([new], forKey: "AppleLanguages")
            scheduleSakinaNotifications()
        }
        .environment(\.layoutDirection, (language=="ar"||language=="ur") ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: language))
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
    }
}

struct IntroView: View {
    let done: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var finished = false
    @State private var rise = false
    @State private var textIn = false
    @State private var sceneIn = false
    @State private var progress: CGFloat = 0
    @State private var introTask: Task<Void, Never>? = nil
    private var isDark: Bool { scheme == .dark }
    private var bg: Color { SakinaTheme.bg(scheme) }
    private var silhouette: Color { isDark ? Color(red:0.10,green:0.38,blue:0.30) : Color(red:0.03,green:0.32,blue:0.26) }
    private var titleColor: Color { isDark ? SakinaTheme.goldText(.dark) : SakinaTheme.emerald }
    private var subColor: Color { isDark ? Color.white.opacity(0.88) : Color(red:0.45,green:0.36,blue:0.18) }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            RadialGradient(colors:[SakinaTheme.gold.opacity(isDark ? 0.30 : 0.35), .clear],
                           center: UnitPoint(x:0.5,y:0.34), startRadius: 10, endRadius: 300)
                .ignoresSafeArea().opacity(rise ? 1 : 0)
            if isDark {
                GeometryReader { geo in
                    ForEach(Array(starPoints.enumerated()), id:\.offset) { idx, pt in
                        Circle().fill(Color.white.opacity(idx % 2 == 0 ? 0.85 : 0.45))
                            .frame(width: pt.2, height: pt.2)
                            .position(x: geo.size.width*pt.0, y: geo.size.height*pt.1)
                            .opacity(textIn ? 1 : 0)
                    }
                }.ignoresSafeArea()
            }

            GeometryReader { geo in
            VStack(spacing: 14) {
                Spacer().frame(height: max(24, geo.size.height * 0.07))
                // قرص الشمس يشرق وأيقونة التطبيق فوقه (بدل حرف س)
                ZStack {
                    Circle().fill(LinearGradient(colors:[Color(red:1.0,green:0.86,blue:0.55),
                                                          Color(red:0.95,green:0.72,blue:0.32)],
                                                 startPoint:.top, endPoint:.bottom))
                        .frame(width: 228, height: 228)
                        .shadow(color: SakinaTheme.gold.opacity(0.55), radius: 34)
                    Image("SakinaIcon")
                        .resizable().scaledToFill()
                        .frame(width: 188, height: 188)
                        .clipShape(RoundedRectangle(cornerRadius: 40))
                        .overlay(RoundedRectangle(cornerRadius: 40)
                            .stroke(SakinaTheme.gold.opacity(0.7), lineWidth: 1.5))
                        .shadow(color: Color.black.opacity(0.25), radius: 12, y: 6)
                }
                .offset(y: rise ? 0 : 56)
                .opacity(rise ? 1 : 0)

                HStack(spacing: 8) {
                    Rectangle().fill(SakinaTheme.gold).frame(width: 128, height: 1.5)
                    Image(systemName:"diamond.fill").font(.system(size:9)).foregroundStyle(SakinaTheme.gold)
                    Rectangle().fill(SakinaTheme.gold).frame(width: 128, height: 1.5)
                }.opacity(textIn ? 1 : 0)

                VStack(spacing: 8) {
                    Text("سكينة").font(sakinaAppFont(56,.bold)).foregroundStyle(titleColor)
                    Text(L10n.t("aboutTagline")).font(sakinaAppFont(18)).foregroundStyle(subColor)
                    Text(L10n.t("introFeatures")).font(sakinaAppFont(14))
                        .foregroundStyle(isDark ? Color.white.opacity(0.6) : .secondary)
                }
                .opacity(textIn ? 1 : 0)
                .offset(y: textIn ? 0 : 14)
                Spacer()
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .scaleEffect(min(1, geo.size.height / 780), anchor: .top)
            }

            // أفق المسجد: قباب ومئذنتان مرسومة بالكود
            VStack {
                Spacer()
                ZStack(alignment: .bottom) {
                    mosqueSilhouette
                    VStack(spacing: 10) {
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.85)).frame(width: 200, height: 6)
                            Capsule().fill(SakinaTheme.gold).frame(width: 200*progress, height: 6)
                        }.environment(\.layoutDirection, .leftToRight)
                    }
                    .padding(.bottom, 96)
                }
                .offset(y: sceneIn ? 0 : 60)
                .opacity(sceneIn ? 1 : 0)
            }.ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .bottom) {
            // زر تخطي ظاهر من أول لحظة وبارتفاع لمس 44 على الأقل.
            Button(L10n.t("skip")) { finish() }
                .font(sakinaAppFont(16,.semibold))
                .foregroundStyle(.white)
                .frame(minWidth: 120, minHeight: 44)
                .background(SakinaTheme.emerald.opacity(0.92)).clipShape(Capsule())
                .overlay(Capsule().stroke(SakinaTheme.gold.opacity(0.9), lineWidth: 1.2))
                .padding(.bottom, 34)
        }
        .contentShape(Rectangle()).onTapGesture { finish() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("سكينة. \(L10n.t("aboutTagline"))")
        .onAppear { start() }
        .onDisappear { introTask?.cancel() }
    }

    private var mosqueSilhouette: some View {
        // أفق المسجد بنسب المعاينة المعتمدة: قبة وسطى كبيرة بقمة ذهبية متصلة،
        // قبتان جانبيتان، ومئذنتان طويلتان بمدبب وشرفة، وقاعدة صلبة أسفل.
        GeometryReader { geo in
            let w = geo.size.width
            let baseTop: CGFloat = 162
            ZStack(alignment: .topLeading) {
                // القاعدة
                Rectangle().fill(silhouette)
                    .frame(width: w, height: 250 - baseTop)
                    .position(x: w / 2, y: (250 + baseTop) / 2)
                // القباب (مراكزها على خط القاعدة فتظهر أنصاف دوائر)
                Circle().fill(silhouette).frame(width: 84, height: 84)
                    .position(x: w * 0.20, y: baseTop)
                Circle().fill(silhouette).frame(width: 84, height: 84)
                    .position(x: w * 0.80, y: baseTop)
                Circle().fill(silhouette).frame(width: 138, height: 138)
                    .position(x: w / 2, y: baseTop)
                // المئذنتان
                ForEach([w * 0.09, w * 0.91], id: \.self) { cx in
                    TriangleShape().fill(silhouette).frame(width: 20, height: 44)
                        .position(x: cx, y: 60)
                    Rectangle().fill(silhouette).frame(width: 11, height: 88)
                        .position(x: cx, y: 120)
                    Rectangle().fill(silhouette).frame(width: 24, height: 8)
                        .position(x: cx, y: 112)
                }
                // ساق القمة متصلة بقمة القبة الوسطى وكرة ذهبية فوقها
                Rectangle().fill(silhouette).frame(width: 3.5, height: 20)
                    .position(x: w / 2, y: baseTop - 69 - 9)
                Circle().fill(SakinaTheme.gold).frame(width: 13, height: 13)
                    .position(x: w / 2, y: baseTop - 69 - 24)
            }
        }
        .frame(height: 250)
        .clipped()
    }
    private var starPoints: [(CGFloat,CGFloat,CGFloat)] {
        [(0.14,0.14,3),(0.26,0.20,2.5),(0.76,0.16,3),(0.86,0.26,2.5),(0.10,0.34,2.5),
         (0.90,0.40,3),(0.20,0.44,2.5),(0.82,0.48,2.5),(0.34,0.10,2.5),(0.62,0.08,3)]
    }
    func start() {
        introTask?.cancel()
        if reduceMotion {
            rise = true; textIn = true; sceneIn = true; progress = 1
            introTask = Task { try? await Task.sleep(nanoseconds: 900_000_000)
                if !Task.isCancelled { finish() } }
            return
        }
        withAnimation(.easeOut(duration: 0.9)) { rise = true }
        withAnimation(.easeOut(duration: 0.7).delay(0.45)) { textIn = true }
        withAnimation(.easeOut(duration: 0.35).delay(0.65)) { sceneIn = true }
        // الشريط يبدأ مع ظهور المشهد لا قبله، فيُرى من أوله.
        withAnimation(.linear(duration: 1.45).delay(0.65)) { progress = 1 }
        introTask = Task { try? await Task.sleep(nanoseconds: 2_100_000_000)
            if !Task.isCancelled { finish() } }
    }
    func finish() { introTask?.cancel(); if !finished { finished = true; done() } }
}

struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct SectionTitle: View {
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 6) {
                Text(title).font(sakinaAppFont(34, .bold))
                Image(systemName: "diamond.fill").font(.system(size: 9))
                    .foregroundStyle(SakinaTheme.gold).padding(.top, 8)
            }
            HStack(spacing: 0) {
                Rectangle().fill(SakinaTheme.gold).frame(width: 64, height: 2.5)
                Circle().fill(SakinaTheme.goldOnEmerald).frame(width: 7, height: 7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 6)
    }
}

// MARK: - الرئيسية (واجهتان: البسيط / المميز — كما في موقع التجربة)

struct HomeSheet: Identifiable { let id: String }

struct HomeView: View {
    @Binding var selectedTab: Int
    init(selectedTab: Binding<Int>) { _selectedTab = selectedTab }
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var store: QuranStore
    @AppStorage("language") private var language = "ar"
    @AppStorage("interfaceStyle") private var interfaceStyle = "simple"
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @AppStorage("minuteAdjustment") private var minuteAdjustment = 0
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("dhikrCounts") private var dhikrCountsRaw = ""
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("salawatReminder") private var salawatReminder = false
    @AppStorage("notificationsOn") private var notificationsOn = false
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("homeOrder") private var homeOrderRaw = "prayer,cards,hijri,quick,salawat,wird,verse,moment,progress"
    @AppStorage("homeSteps") private var homeStepsRaw = ""
    @AppStorage("homeStepsDay") private var homeStepsDay = ""
    @State private var sheet: HomeSheet? = nil
    @State private var toast = ""
    @State private var momentIndex = 0
    @State private var now = Date()

    var isSimple: Bool { interfaceStyle != "distinctive" }
    var city: SakinaCity { SakinaCity.named(cityName) }
    var calc: PrayerCalculator {
        var c = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                 method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                 madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        c.timeZone = TimeZone(identifier: city.tz) ?? .current
        c.minuteAdjustment = minuteAdjustment
        return c
    }
    func nextPrayer(at date: Date, today: DayPrayerTimes) -> (Prayer, Date) {
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > date {
            return (entry.prayer, entry.time)
        }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date
        return (.fajr, calc.times(on: tomorrow).time(for: .fajr))
    }
    func previousPrayerTime(at date: Date, today: DayPrayerTimes) -> Date {
        if let prev = today.ordered.last(where: { $0.prayer.isPrayer && $0.time <= date }) { return prev.time }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        return calc.times(on: yesterday).time(for: .isha)
    }
    func clockString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm"
        f.timeZone = TimeZone(identifier: city.tz)
        return f.string(from: date)
    }
    func hijriString(_ date: Date, weekday: Bool) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: L10n.lang)
        f.timeZone = TimeZone(identifier: city.tz)
        f.dateFormat = weekday ? ((L10n.lang == "ar" || L10n.lang == "ur") ? "EEEE، d MMMM yyyy" : "EEEE, d MMMM yyyy") : "d MMMM yyyy"
        return f.string(from: date) + (L10n.lang == "ar" || L10n.lang == "ur" ? " هـ" : " AH")
    }
    func gregorianString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeZone = TimeZone(identifier: city.tz)
        f.dateFormat = (L10n.lang == "ar" || L10n.lang == "ur") ? "EEEE، d MMMM yyyy" : "EEEE, d MMMM yyyy"
        return f.string(from: date)
    }
    func remainingText(_ target: Date, _ from: Date) -> String {
        let mins = max(0, Int(target.timeIntervalSince(from)) / 60)
        if mins >= 60 {
            return "\(L10n.t("remaining")) \(localizedNumber(mins / 60)) \(L10n.t("hourShort")) \(localizedNumber(mins % 60)) \(L10n.t("minShort"))"
        }
        return "\(L10n.t("remaining")) \(localizedNumber(mins)) \(L10n.t("minShort"))"
    }
    var homeBg: Color {
        if isSimple { return scheme == .dark ? Color(red: 0.04, green: 0.06, blue: 0.05) : Color(red: 0.973, green: 0.969, blue: 0.953) }
        return scheme == .dark ? Color(red: 0.027, green: 0.102, blue: 0.075) : Color(red: 0.98, green: 0.965, blue: 0.925)
    }
    var emeraldGrad: LinearGradient {
        LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31), Color(red: 0.016, green: 0.24, blue: 0.17)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var goldGrad: LinearGradient {
        LinearGradient(colors: [Color(red: 0.89, green: 0.70, blue: 0.31), Color(red: 0.79, green: 0.59, blue: 0.18)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var counts: [String: Int] {
        var result: [String: Int] = [:]
        for part in dhikrCountsRaw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { result[String(pieces[0])] = v }
        }
        return result
    }
    func remainingAdhkar(_ items: [DhikrItem]) -> Int {
        items.filter { (counts[$0.id] ?? 0) < $0.target }.count
    }
    var verseOfDay: (surah: Int, ayah: Int, text: String) {
        let picks: [(Int, Int)] = [(94, 5), (2, 152), (65, 3), (14, 7), (2, 286), (55, 13), (40, 60), (13, 28)]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 1
        let pick = picks[day % picks.count]
        if let s = store.surahs.first(where: { $0.n == pick.0 }),
           s.displayAyahs.indices.contains(pick.1 - 1) {
            return (pick.0, pick.1, s.displayAyahs[pick.1 - 1])
        }
        return (94, 6, "إِنَّ مَعَ الْعُسْرِ يُسْرًا")
    }
    func showToast(_ text: String) {
        toast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { if toast == text { toast = "" } }
    }
    func toggleSalawatReminder() {
        let on = !(salawatOn && salawatReminder)
        salawatOn = on; salawatReminder = on
        scheduleSakinaNotifications()
        haptic(hapticsOn)
    }
    var salawatActive: Bool { salawatOn && salawatReminder }

    var body: some View {
        NavigationStack {
            ScrollView {
                Group {
                    if isSimple { simpleHome } else { distinctiveHome }
                }
                .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 30)
                .frame(maxWidth: 700)
            }
            .background(homeBg)
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0, startAyah: nil) }
            .navigationDestination(for: AyahHit.self) { ReaderView(surah: $0.surah, startAyah: $0.ayahIndex) }
            .overlay(alignment: .bottom) {
                if !toast.isEmpty {
                    Text(toast).font(sakinaAppFont(14, .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Color(red: 0.06, green: 0.14, blue: 0.11)).clipShape(Capsule())
                        .padding(.bottom, 18)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: toast)
            .sheet(item: $sheet) { s in sheetContent(s.id) }
            .onAppear { now = Date(); resetAdhkarIfNewDay(); rollStepsDay() }
            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { now = $0 }
        }
    }

    @ViewBuilder func sheetContent(_ id: String) -> some View {
        switch id {
        case "tasbeeh":
            VStack(spacing: 14) {
                Text(L10n.t("tasbeeh")).font(sakinaAppFont(21, .bold))
                TasbeehView()
                Button(L10n.t("doneWord")) { sheet = nil }
                    .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(18).background(homeBg)
            .presentationDetents([.large])
        case "qibla":
            VStack(spacing: 14) {
                Text(L10n.t("qiblaWord")).font(sakinaAppFont(21, .bold))
                QiblaView(calc: calc, city: city)
                Button(L10n.t("doneWord")) { sheet = nil }
                    .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(18).background(homeBg)
            .presentationDetents([.medium, .large])
        case "reorder":
            reorderSheet
        case "all":
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("allSections")).font(sakinaAppFont(21, .bold))
                ForEach([(1, L10n.t("prayerTimes"), "clock.fill"), (2, L10n.t("mushaf"), "book.closed.fill"),
                         (3, L10n.t("adhkar"), "sparkles"), (4, L10n.t("settings"), "gearshape.fill")], id: \.0) { tab, label, icon in
                    Button { sheet = nil; selectedTab = tab } label: {
                        HStack(spacing: 12) {
                            Image(systemName: icon).foregroundStyle(SakinaTheme.accentText(scheme))
                            Text(label).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: sakinaChevron).foregroundStyle(.secondary)
                        }
                        .padding(16).background(SakinaTheme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                }
                Spacer()
            }
            .padding(18).background(homeBg)
            .presentationDetents([.medium])
        case "guide":
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L10n.t("learnPrayer")).font(sakinaAppFont(21, .bold))
                    ForEach(["guide1", "guide2", "guide3", "guide4"], id: \.self) { key in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(SakinaTheme.accentText(scheme))
                            Text(L10n.t(key)).font(sakinaAppFont(16)).foregroundStyle(.primary)
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    Button(L10n.t("doneWord")) { sheet = nil }
                        .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(18)
            }
            .background(homeBg)
            .presentationDetents([.medium, .large])
        default:
            // أذكار بقسمها الحقيقي
            AdhkarView(initialCategory: id)
                .presentationDetents([.large])
        }
    }

    var blockNames: [(String, String)] {
        [("prayer", L10n.t("prayerTimesTitle")), ("cards", "\(L10n.t("adhkar")) • \(L10n.t("qiblaWord"))"),
         ("hijri", hijriString(now, weekday: false)), ("quick", L10n.t("quickAccess")),
         ("salawat", L10n.t("salawat")), ("wird", L10n.t("dailyWird")),
         ("verse", L10n.t("verseOfDay")), ("moment", L10n.t("momentDhikr")),
         ("progress", L10n.t("todayProgress"))]
    }
    var orderedBlocks: [String] {
        let all = blockNames.map(\.0)
        var order = homeOrderRaw.split(separator: ",").map(String.init).filter { all.contains($0) }
        for b in all where !order.contains(b) { order.append(b) }
        return order
    }
    var reorderSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("customizeHome")).font(sakinaAppFont(21, .bold))
            Text(L10n.t("reorderCardsSub")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
            ForEach(Array(orderedBlocks.enumerated()), id: \.element) { idx, block in
                HStack(spacing: 10) {
                    Text(blockNames.first(where: { $0.0 == block })?.1 ?? block)
                        .font(sakinaAppFont(16, .semibold)).foregroundStyle(.primary)
                    Spacer()
                    Button { moveBlock(idx, -1) } label: {
                        Image(systemName: "chevron.up").frame(width: 38, height: 38)
                            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 12))
                    }.disabled(idx == 0)
                    Button { moveBlock(idx, 1) } label: {
                        Image(systemName: "chevron.down").frame(width: 38, height: 38)
                            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 12))
                    }.disabled(idx == orderedBlocks.count - 1)
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Button(L10n.t("doneWord")) { sheet = nil }
                .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
            Spacer()
        }
        .padding(18).background(homeBg)
        .presentationDetents([.large])
    }
    func moveBlock(_ idx: Int, _ delta: Int) {
        var order = orderedBlocks
        let target = idx + delta
        guard order.indices.contains(idx), order.indices.contains(target) else { return }
        order.swapAt(idx, target)
        homeOrderRaw = order.joined(separator: ",")
        haptic(hapticsOn)
        showToast(L10n.t("homeReordered"))
    }

    // MARK: البسيط
    var simpleHome: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now, today: today)
        let prev = previousPrayerTime(at: now, today: today)
        return VStack(spacing: 18) {
            HStack(alignment: .top) {
                SectionTitle(title: L10n.t("homeTab"))
                Spacer()
                Text("س").font(sakinaAppFont(21, .bold)).foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(LinearGradient(colors: [Color(red: 0.04, green: 0.54, blue: 0.41), Color(red: 0.02, green: 0.27, blue: 0.20)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Circle())
            }
            // بطاقة الصلاة البيضاء
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let fraction = min(1, max(0, context.date.timeIntervalSince(prev) / max(1, next.1.timeIntervalSince(prev))))
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top) {
                        Text(L10n.t("nextPrayer")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(city.displayName).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                            Text(hijriString(now, weekday: false)).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                        }
                    }
                    Text(prayerName(next.0)).font(sakinaAppFont(30, .bold))
                    Text(clockString(next.1)).font(sakinaAppFont(54, .bold))
                        .foregroundStyle(scheme == .dark ? Color(red: 0.56, green: 0.89, blue: 0.75) : Color(red: 0.04, green: 0.42, blue: 0.31))
                        .environment(\.layoutDirection, .leftToRight)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 12) {
                        Text(remainingText(next.1, context.date))
                            .font(sakinaAppFont(14, .semibold))
                            .foregroundStyle(scheme == .dark ? Color(red: 0.56, green: 0.89, blue: 0.75) : Color(red: 0.03, green: 0.31, blue: 0.24))
                            .padding(.horizontal, 14).padding(.vertical, 6)
                            .background(scheme == .dark ? Color(red: 0.07, green: 0.24, blue: 0.18) : Color(red: 0.87, green: 0.95, blue: 0.91))
                            .clipShape(Capsule())
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.secondary.opacity(0.18)).frame(height: 5)
                                Capsule().fill(SakinaTheme.gold).frame(width: geo.size.width * fraction, height: 5)
                            }
                        }
                        .frame(height: 5)
                        .environment(\.layoutDirection, .leftToRight)
                    }
                }
                .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 28))
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                .shadow(color: scheme == .dark ? .clear : Color.black.opacity(0.05), radius: 14, y: 6)
            }
            // أربع دوائر
            HStack(spacing: 8) {
                simpleCircle(L10n.t("adhkar"), "moon.fill",
                             Color(red: 0.91, green: 0.90, blue: 0.98), Color(red: 0.36, green: 0.29, blue: 0.77)) { sheet = HomeSheet(id: "evening") }
                simpleCircle(L10n.t("qiblaWord"), "location.north.circle.fill",
                             Color(red: 0.98, green: 0.94, blue: 0.84), Color(red: 0.66, green: 0.49, blue: 0.12)) { sheet = HomeSheet(id: "qibla") }
                simpleCircle(L10n.t("mushaf"), "book.closed.fill",
                             Color(red: 0.87, green: 0.95, blue: 0.91), Color(red: 0.04, green: 0.42, blue: 0.31)) { selectedTab = 2 }
                simpleCircle(L10n.t("tasbeeh"), "sparkle",
                             Color(red: 0.98, green: 0.91, blue: 0.89), Color(red: 0.75, green: 0.27, blue: 0.23)) {
                    UserDefaults.standard.set("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", forKey: "tasbeehPhrase")
                    sheet = HomeSheet(id: "tasbeeh")
                }
            }
            // ثلاثة صفوف
            continueRow
            simpleRow(L10n.t("eveningAdhkar"),
                      "\(L10n.t("remainingWord")) \(localizedNumber(remainingAdhkar(AdhkarView.evening))) \(L10n.t("adhkarWord"))",
                      "moon.fill", SakinaTheme.accentText(scheme)) { sheet = HomeSheet(id: "evening") }
            simpleRow(L10n.t("verseOfDay"), "﴿\(verseOfDay.text)﴾",
                      "sparkle", SakinaTheme.goldText(scheme)) {
                UIPasteboard.general.string = "﴿\(verseOfDay.text)﴾ — \(L10n.t("surah")) \(store.surahs.first(where: { $0.n == verseOfDay.surah })?.displayName ?? ""), \(L10n.t("ayah")) \(localizedNumber(verseOfDay.ayah))"
                haptic(hapticsOn); showToast(L10n.t("verseCopied"))
            }
            // يومك ببساطة
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("yourDaySimple")).font(sakinaAppFont(23, .bold))
                Text(L10n.t("threeSteps")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                stepRow("prayer", "\(L10n.t("prayStep")) \(prayerName(next.0))",
                        "\(remainingText(next.1, now)) — \(notificationsOn ? L10n.t("alertOn") : L10n.t("alertOff"))")
                stepRow("wird", L10n.t("readWird"), wirdSubtitle)
                stepRow("adhkar", L10n.t("eveningAdhkar"),
                        "\(L10n.t("remainingWord")) \(localizedNumber(remainingAdhkar(AdhkarView.evening))) \(L10n.t("adhkarWord"))")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // الصلاة على النبي
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("salawat")).font(sakinaAppFont(20, .bold)).foregroundStyle(.white)
                    Text(L10n.t("salawatHourlySub")).font(sakinaAppFont(14))
                        .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
                }
                Spacer()
                Button(salawatActive ? L10n.t("enabledWord") : L10n.t("enableIt")) { toggleSalawatReminder() }
                    .font(sakinaAppFont(15, .bold))
                    .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                    .padding(.horizontal, 20).frame(minHeight: 44)
                    .background(goldGrad).clipShape(Capsule())
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(emeraldGrad).clipShape(RoundedRectangle(cornerRadius: 26))
            // رتّب رئيسيتك
            Button { sheet = HomeSheet(id: "reorder") } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("reorderHome")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                        Text(L10n.t("chooseFirst")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "square.grid.2x2.fill").font(.system(size: 20))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
        }
    }
    func simpleCircle(_ label: String, _ icon: String, _ bg: Color, _ fg: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 25)).foregroundStyle(fg)
                    .frame(width: 64, height: 64)
                    .background(scheme == .dark ? Color(red: 0.09, green: 0.14, blue: 0.11) : bg)
                    .clipShape(Circle())
                Text(label).font(sakinaAppFont(14, .semibold)).foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
    func simpleRow(_ title: String, _ subtitle: String, _ icon: String, _ fg: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 20)).foregroundStyle(fg)
                    .frame(width: 50, height: 50)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13) : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                    Text(subtitle).font(sakinaAppFont(14)).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                Image(systemName: sakinaChevron).foregroundStyle(.secondary)
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    @ViewBuilder var continueRow: some View {
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
            NavigationLink(value: AyahHit(surah: last, ayahIndex: min(lastAyah, max(0, last.displayAyahs.count - 1)),
                                          text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                HStack(spacing: 12) {
                    Image(systemName: "book.closed.fill").font(.system(size: 20))
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                        .frame(width: 50, height: 50)
                        .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13) : Color(red: 0.93, green: 0.96, blue: 0.94))
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("continueReading")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                        Text("\(L10n.t("surah")) \(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))")
                            .font(sakinaAppFont(14)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: sakinaChevron).foregroundStyle(.secondary)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            }
            .buttonStyle(.plain)
        } else {
            simpleRow(L10n.t("continueReading"), L10n.t("mushaf"), "book.closed.fill", SakinaTheme.accentText(scheme)) { selectedTab = 2 }
        }
    }
    var wirdSubtitle: String {
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
            return "\(L10n.t("surah")) \(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))"
        }
        return L10n.t("mushaf")
    }
    func rollStepsDay() {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: city.tz) ?? .current
        let c = cal.dateComponents([.year, .month, .day], from: Date())
        let key = "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
        if homeStepsDay != key { homeStepsDay = key; homeStepsRaw = "" }
    }
    func stepRow(_ id: String, _ title: String, _ subtitle: String) -> some View {
        let done = homeStepsRaw.split(separator: ",").map(String.init).contains(id)
        return Button {
            var set = Set(homeStepsRaw.split(separator: ",").map(String.init).filter { !$0.isEmpty })
            if done { set.remove(id) } else { set.insert(id) }
            homeStepsRaw = set.sorted().joined(separator: ",")
            haptic(hapticsOn)
            showToast(done ? L10n.t("stepUndone") : L10n.t("stepDone"))
        } label: {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark" : "circle")
                    .font(.system(size: done ? 18 : 22, weight: .bold))
                    .foregroundStyle(done ? .white : Color.secondary.opacity(0.5))
                    .frame(width: 48, height: 48)
                    .background(done ? Color(red: 0.04, green: 0.42, blue: 0.31) : Color.clear)
                    .overlay(Circle().stroke(done ? Color.clear : Color.secondary.opacity(0.35), lineWidth: 1.5))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sakinaAppFont(17, .semibold))
                        .foregroundStyle(done ? .secondary : .primary)
                    Text(subtitle).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: المميز
    var greeting: String {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: city.tz) ?? .current
        let h = cal.component(.hour, from: now)
        if h < 5 { return L10n.t("calmNight") }
        if h < 12 { return L10n.t("goodMorning") }
        if h < 18 { return L10n.t("goodDay") }
        return L10n.t("goodEvening")
    }
    var distinctiveHome: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting).font(sakinaAppFont(27, .bold))
                    Text("\(gregorianString(now)) — \(hijriString(now, weekday: false))")
                        .font(sakinaAppFont(13)).foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 7) {
                    Circle().fill(SakinaTheme.gold).frame(width: 9, height: 9)
                        .shadow(color: SakinaTheme.gold.opacity(0.6), radius: 4)
                    Text(city.displayName).font(sakinaAppFont(14, .semibold))
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(SakinaTheme.card(scheme)).clipShape(Capsule())
                .overlay(Capsule().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            }
            ForEach(orderedBlocks, id: \.self) { block in
                distinctiveBlock(block)
            }
            Button { sheet = HomeSheet(id: "reorder") } label: {
                HStack(spacing: 12) {
                    Image(systemName: "gearshape.fill").font(.system(size: 18))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("customizeHome")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                        Text(L10n.t("reorderCardsSub")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Text(L10n.t("everyCardReal")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
        }
    }
    @ViewBuilder func distinctiveBlock(_ block: String) -> some View {
        switch block {
        case "prayer": heroPrayer
        case "cards": adhkarQiblaGrid
        case "hijri": hijriCard
        case "quick": quickAccess
        case "salawat": salawatCard
        case "wird": wirdGrid
        case "verse": verseCard
        case "moment": momentCard
        case "progress": progressCard
        default: EmptyView()
        }
    }
    var heroPrayer: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now, today: today)
        let prev = previousPrayerTime(at: now, today: today)
        let sunrise = today.time(for: .sunrise)
        let maghrib = today.time(for: .maghrib)
        let tomorrowFajr = calc.times(on: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now).time(for: .fajr)
        let night = tomorrowFajr.timeIntervalSince(maghrib)
        let midnight = maghrib.addingTimeInterval(night / 2)
        let lastThird = maghrib.addingTimeInterval(night * 2 / 3)
        let duha = sunrise.addingTimeInterval(20 * 60)
        return TimelineView(.periodic(from: .now, by: 1)) { context in
            let fraction = min(1, max(0, context.date.timeIntervalSince(prev) / max(1, next.1.timeIntervalSince(prev))))
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("nextPrayer")).font(sakinaAppFont(13))
                    .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
                HStack(alignment: .center, spacing: 10) {
                    Text(prayerName(next.0)).font(sakinaAppFont(32, .bold)).foregroundStyle(.white)
                    Text(clockString(next.1)).font(sakinaAppFont(32, .bold)).foregroundStyle(.white)
                        .environment(\.layoutDirection, .leftToRight)
                    Spacer()
                    Text(remainingText(next.1, context.date))
                        .font(sakinaAppFont(13, .bold))
                        .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(goldGrad).clipShape(Capsule())
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.22)).frame(height: 4)
                        Capsule().fill(LinearGradient(colors: [Color(red: 0.89, green: 0.70, blue: 0.31), .white],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * fraction, height: 4)
                    }
                }
                .frame(height: 4)
                .environment(\.layoutDirection, .leftToRight)
                HStack(spacing: 4) {
                    ForEach(today.ordered, id: \.prayer) { entry in
                        let isNext = entry.prayer == next.0
                        let passed = entry.time <= now && !isNext
                        VStack(spacing: 3) {
                            Text(prayerName(entry.prayer)).font(sakinaAppFont(12))
                                .foregroundStyle(isNext ? Color(red: 0.35, green: 0.26, blue: 0.05)
                                                 : Color(red: 0.75, green: 0.89, blue: 0.83))
                            Text(today.times[entry.prayer] == nil ? "--:--" : clockString(entry.time))
                                .font(sakinaAppFont(14, .bold))
                                .foregroundStyle(isNext ? Color(red: 0.17, green: 0.12, blue: 0.02) : .white)
                                .environment(\.layoutDirection, .leftToRight)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(isNext ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.clear))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .opacity(passed ? 0.45 : 1)
                    }
                }
                HStack(spacing: 8) {
                    extraTime(L10n.t("duha"), duha)
                    extraTime(L10n.t("midnight"), midnight)
                    extraTime(L10n.t("lastThird"), lastThird)
                }
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(emeraldGrad).clipShape(RoundedRectangle(cornerRadius: 26))
        }
    }
    func extraTime(_ label: String, _ date: Date) -> some View {
        HStack(spacing: 5) {
            Text(label).font(sakinaAppFont(12)).foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
            Text(clockString(date)).font(sakinaAppFont(12, .bold)).foregroundStyle(.white)
                .environment(\.layoutDirection, .leftToRight)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(Color.white.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 12))
    }
    func gridCard(_ title: String, _ subtitle: String, _ icon: String, green: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).font(.system(size: 19))
                    .foregroundStyle(green ? .white : SakinaTheme.accentText(scheme))
                    .frame(width: 44, height: 44)
                    .background(green ? AnyShapeStyle(goldGrad)
                                : AnyShapeStyle(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                                : Color(red: 0.93, green: 0.96, blue: 0.94)))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sakinaAppFont(17, .semibold))
                        .foregroundStyle(green ? .white : .primary)
                    Text(subtitle).font(sakinaAppFont(13))
                        .foregroundStyle(green ? Color.white.opacity(0.78) : .secondary)
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(green ? AnyShapeStyle(emeraldGrad) : AnyShapeStyle(SakinaTheme.card(scheme)))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(green ? Color.clear : SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var adhkarQiblaGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                gridCard(L10n.t("morningAdhkar"), L10n.t("startYourDay"), "sun.max.fill", green: true) { sheet = HomeSheet(id: "morning") }
                gridCard(L10n.t("sleepAdhkar"), L10n.t("itsTime"), "moon.fill", green: false) { sheet = HomeSheet(id: "sleep") }
            }
            HStack(spacing: 12) {
                gridCard(L10n.t("qiblaWord"), L10n.t("kaabaDirection"), "location.north.circle.fill", green: true) { sheet = HomeSheet(id: "qibla") }
                gridCard(L10n.t("nearbyMosques"), L10n.t("nearestToYou"), "building.columns.fill", green: false) {
                    if let url = URL(string: "https://maps.apple.com/?q=mosque") {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
    }
    var hijriCard: some View {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = TimeZone(identifier: city.tz) ?? .current
        let day = cal.component(.day, from: now)
        let isWhite = (13...15).contains(day)
        return HStack(spacing: 14) {
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.96, green: 0.89, blue: 0.68), Color(red: 0.85, green: 0.71, blue: 0.36)],
                                     center: .center, startRadius: 4, endRadius: 30))
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text(hijriString(now, weekday: false)).font(sakinaAppFont(19, .bold)).foregroundStyle(.white)
                Text(isWhite ? L10n.t("whiteDays") : L10n.t("whiteDaysSoon"))
                    .font(sakinaAppFont(13)).foregroundStyle(Color(red: 0.73, green: 0.76, blue: 0.87))
            }
            Spacer()
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Color(red: 0.11, green: 0.14, blue: 0.25), Color(red: 0.05, green: 0.08, blue: 0.16)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }
    var quickAccess: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.t("quickAccess")).font(sakinaAppFont(19, .bold))
                Spacer()
                Text(L10n.t("quickAccessSub")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                quickButton(L10n.t("duas"), "hands.sparkles.fill") { sheet = HomeSheet(id: "prayer") }
                quickButton(L10n.t("khatma"), "book.closed.fill") { selectedTab = 2 }
                quickButton(L10n.t("learnPrayer"), "clock.fill") { sheet = HomeSheet(id: "guide") }
                quickButton(L10n.t("allSections"), "square.grid.2x2.fill") { sheet = HomeSheet(id: "all") }
            }
        }
    }
    func quickButton(_ label: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 19))
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                    .frame(width: 46, height: 46)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Circle())
                Text(label).font(sakinaAppFont(13, .semibold)).foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var salawatCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("salawat")).font(sakinaAppFont(19, .bold))
                Spacer()
                Text(L10n.t("discover")).font(sakinaAppFont(13, .bold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
            }
            Text(L10n.t("salawatHourlySub")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Button(salawatActive ? L10n.t("reminderOn") : L10n.t("enableReminder")) { toggleSalawatReminder() }
                    .font(sakinaAppFont(15, .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 20).frame(minHeight: 46)
                    .background(SakinaTheme.emerald).clipShape(Capsule())
                Button(L10n.t("allFeatures")) { sheet = HomeSheet(id: "all") }
                    .font(sakinaAppFont(15, .semibold)).foregroundStyle(.primary)
                    .padding(.horizontal, 20).frame(minHeight: 46)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Capsule())
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.gold, lineWidth: 1.2))
    }
    var wirdGrid: some View {
        HStack(spacing: 12) {
            gridCard(L10n.t("dailyWird"), wirdSubtitle, "book.closed.fill", green: true) { selectedTab = 2 }
            if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
                NavigationLink(value: AyahHit(surah: last, ayahIndex: min(lastAyah, max(0, last.displayAyahs.count - 1)),
                                              text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: "sparkle").font(.system(size: 19))
                            .foregroundStyle(SakinaTheme.accentText(scheme))
                            .frame(width: 44, height: 44)
                            .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                        : Color(red: 0.93, green: 0.96, blue: 0.94))
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.t("continueReading")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                            Text("\(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))")
                                .font(sakinaAppFont(13)).foregroundStyle(.secondary)
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                gridCard(L10n.t("continueReading"), L10n.t("mushaf"), "sparkle", green: false) { selectedTab = 2 }
            }
        }
    }
    var verseCard: some View {
        let v = verseOfDay
        let surahName = store.surahs.first(where: { $0.n == v.surah })?.displayName ?? ""
        let shareText = "﴿\(v.text)﴾ — \(L10n.t("surah")) \(surahName), \(L10n.t("ayah")) \(localizedNumber(v.ayah))"
        return VStack(spacing: 14) {
            HStack {
                Text(L10n.t("verseOfDay")).font(sakinaAppFont(16, .bold))
                    .foregroundStyle(scheme == .dark ? Color(red: 0.50, green: 0.84, blue: 0.71) : Color(red: 0.04, green: 0.42, blue: 0.31))
                Spacer()
                Text("\(L10n.t("surah")) \(surahName) — \(localizedNumber(v.ayah))")
                    .font(sakinaAppFont(13)).foregroundStyle(.secondary)
            }
            Text(v.text).font(sakinaAppFont(28, .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(scheme == .dark ? Color(red: 0.95, green: 0.90, blue: 0.77) : Color(red: 0.17, green: 0.14, blue: 0.06))
            HStack(spacing: 8) {
                verseButton(L10n.t("mushaf"), "book.closed.fill") { selectedTab = 2 }
                verseButton(L10n.t("copyWord"), "doc.on.doc") {
                    UIPasteboard.general.string = shareText
                    haptic(hapticsOn); showToast(L10n.t("verseCopied"))
                }
                ShareLink(item: shareText) {
                    VStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 16))
                        Text(L10n.t("shareWord")).font(sakinaAppFont(12, .semibold))
                    }
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color.white.opacity(scheme == .dark ? 0.08 : 0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                verseButton(L10n.t("verseOfDay"), "photo") {
                    UIPasteboard.general.string = shareText
                    haptic(hapticsOn); showToast(L10n.t("verseCopied"))
                }
            }
        }
        .padding(18).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: scheme == .dark
                                   ? [Color(red: 0.16, green: 0.13, blue: 0.06), Color(red: 0.11, green: 0.09, blue: 0.03)]
                                   : [Color(red: 1.0, green: 0.98, blue: 0.94), Color(red: 0.97, green: 0.93, blue: 0.82)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(scheme == .dark ? Color(red: 0.29, green: 0.23, blue: 0.08)
                    : Color(red: 0.91, green: 0.85, blue: 0.68), lineWidth: 1))
    }
    func verseButton(_ label: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 16))
                Text(label).font(sakinaAppFont(12, .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.white.opacity(scheme == .dark ? 0.08 : 0.75))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var momentPhrases: [String] {
        ["أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
         "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ"]
    }
    var momentCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text(L10n.t("momentDhikr")).font(sakinaAppFont(16, .bold))
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                Spacer()
                Text("\(localizedNumber(100)) \(L10n.t("timesWord"))")
                    .font(sakinaAppFont(13)).foregroundStyle(.secondary)
            }
            Text(momentPhrases[momentIndex % momentPhrases.count])
                .font(sakinaAppFont(25, .bold)).multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button(L10n.t("startCounting")) {
                    UserDefaults.standard.set(momentPhrases[momentIndex % momentPhrases.count], forKey: "tasbeehPhrase")
                    UserDefaults.standard.set(100, forKey: "tasbeehTarget")
                    sheet = HomeSheet(id: "tasbeeh")
                }
                .font(sakinaAppFont(15, .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 22).frame(minHeight: 46)
                .background(SakinaTheme.emerald).clipShape(Capsule())
                Button(L10n.t("anotherDhikr")) {
                    momentIndex += 1; haptic(hapticsOn)
                }
                .font(sakinaAppFont(15, .semibold)).foregroundStyle(.primary)
                .padding(.horizontal, 22).frame(minHeight: 46)
                .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                            : Color(red: 0.93, green: 0.96, blue: 0.94))
                .clipShape(Capsule())
            }
        }
        .padding(18).frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
    }
    var progressCard: some View {
        let today = calc.times(on: now)
        let passed = today.ordered.filter { $0.prayer.isPrayer && $0.time <= now }.count
        let allAdhkar = AdhkarView.morning + AdhkarView.evening
        let doneAdhkar = allAdhkar.filter { (counts[$0.id] ?? 0) >= $0.target }.count
        let adhkarFraction = allAdhkar.isEmpty ? 0 : Double(doneAdhkar) / Double(allAdhkar.count)
        var wirdFraction = 0.0
        var wirdLabel = "—"
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }), !last.displayAyahs.isEmpty {
            wirdFraction = min(1, Double(lastAyah + 1) / Double(last.displayAyahs.count))
            wirdLabel = "\(localizedNumber(lastAyah + 1)) \(L10n.t("of")) \(localizedNumber(last.displayAyahs.count))"
        }
        return VStack(alignment: .leading, spacing: 14) {
            Text(L10n.t("todayProgress")).font(sakinaAppFont(19, .bold))
            progressRow(L10n.t("prayersWord"),
                        "\(localizedNumber(passed)) \(L10n.t("of")) \(localizedNumber(5))",
                        Double(passed) / 5)
            progressRow(L10n.t("wirdWord"), wirdLabel, wirdFraction)
            progressRow(L10n.t("adhkar"),
                        "\(localizedNumber(Int((adhkarFraction * 100).rounded())))٪",
                        adhkarFraction)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
    }
    func progressRow(_ label: String, _ value: String, _ fraction: Double) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(label).font(sakinaAppFont(15, .semibold))
                Spacer()
                Text(value).font(sakinaAppFont(14, .bold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.18)).frame(height: 5)
                    Capsule().fill(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                           Color(red: 0.89, green: 0.70, blue: 0.31)],
                                                  startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * min(1, max(0, fraction)), height: 5)
                }
            }
            .frame(height: 5)
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

// MARK: - المواقيت

struct PrayerView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("language") private var language = "ar"
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @AppStorage("minuteAdjustment") private var minuteAdjustment = 0
    @State private var now = Date()
    private let tick = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var city: SakinaCity { SakinaCity.named(cityName) }
    var calc: PrayerCalculator {
        var c = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                 method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                 madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        c.timeZone = TimeZone(identifier: city.tz) ?? .current
        c.minuteAdjustment = minuteAdjustment
        return c
    }
    /// الصلاة القادمة من الصلوات الخمس فقط (الشروق ليس صلاة)، من حساب اليوم نفسه.
    func nextPrayer(at date: Date, today: DayPrayerTimes) -> (Prayer, Date) {
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > date {
            return (entry.prayer, entry.time)
        }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date
        return (.fajr, calc.times(on: tomorrow).time(for: .fajr))
    }
    func previousPrayerTime(at date: Date, today: DayPrayerTimes) -> Date {
        if let prev = today.ordered.last(where: { $0.prayer.isPrayer && $0.time <= date }) { return prev.time }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        return calc.times(on: yesterday).time(for: .isha)
    }
    private static var hijriCache: [String: DateFormatter] = [:]
    private static var timeCache: [String: DateFormatter] = [:]
    func hijriString(_ date: Date) -> String {
        let key = L10n.lang + "|" + city.tz
        if let f = Self.hijriCache[key] { return f.string(from: date) }
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: L10n.lang)
        f.timeZone = TimeZone(identifier: city.tz)
        f.dateFormat = (L10n.lang == "ar" || L10n.lang == "ur") ? "EEEE، d MMMM yyyy" : "EEEE, d MMMM yyyy"
        Self.hijriCache[key] = f
        return f.string(from: date)
    }
    func timeString(_ date: Date) -> String {
        let key = L10n.lang + "|" + city.tz
        if let f = Self.timeCache[key] { return f.string(from: date) }
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeStyle = .short
        f.timeZone = TimeZone(identifier: city.tz)
        Self.timeCache[key] = f
        return f.string(from: date)
    }

    var body: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now, today: today)
        let prev = previousPrayerTime(at: now, today: today)
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 11) {
                    SectionTitle(title: L10n.t("prayerTimes"))
                    VStack(spacing: 6) {
                        Text(hijriString(now) + (L10n.lang=="ar" || L10n.lang=="ur" ? " هـ" : " AH"))
                            .font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.85))
                        Text(L10n.t("nextPrayer")).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                        Text(prayerName(next.0)).font(sakinaAppFont(27,.bold)).foregroundStyle(.white)
                        Text(timeString(next.1)).font(sakinaAppFont(20)).foregroundStyle(SakinaTheme.goldOnEmerald)
                        CountdownView(target: next.1, previous: prev)
                        Text(city.displayName).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(15).frame(maxWidth: .infinity)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 22))

                    ForEach(today.ordered, id: \.prayer) { entry in
                        // بعد العشاء تتميّز خانة الفجر (فجر الغد) أيضًا.
                        let isNext = entry.prayer == next.0
                        let missing = today.times[entry.prayer] == nil
                        VStack(spacing: 6) {
                            HStack {
                                Image(systemName: isNext ? "moon.fill" : entry.prayer.systemImage)
                                    .foregroundStyle(isNext ? SakinaTheme.goldOnEmerald : SakinaTheme.accentText(scheme))
                                Text(prayerName(entry.prayer)).font(sakinaAppFont(16,.semibold))
                                    .foregroundStyle(isNext ? .white : .primary)
                                if entry.prayer == .sunrise {
                                    Text(L10n.t("timeMark")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                if isNext {
                                    Text(L10n.t("nextBadge")).font(sakinaAppFont(12,.bold))
                                        .foregroundStyle(Color(red: 0.25, green: 0.18, blue: 0.02))
                                        .padding(.horizontal, 10).padding(.vertical, 3)
                                        .background(SakinaTheme.gold).clipShape(Capsule())
                                }
                                Spacer()
                                Text(missing ? "--:--" : timeString(entry.time)).font(sakinaAppFont(16,.semibold))
                                    .foregroundStyle(isNext ? .white : .primary)
                            }
                            if isNext {
                                GeometryReader { geo in
                                    let total = max(1, next.1.timeIntervalSince(prev))
                                    let fraction = min(1, max(0, now.timeIntervalSince(prev) / total))
                                    ZStack(alignment: .leading) {
                                        Rectangle().fill(Color.white.opacity(0.3)).frame(height: 2)
                                        Rectangle().fill(SakinaTheme.gold).frame(width: geo.size.width * fraction, height: 2)
                                    }
                                }
                                .frame(height: 2)
                                .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(isNext ? SakinaTheme.emerald : SakinaTheme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .stroke(isNext ? SakinaTheme.gold : SakinaTheme.cardBorder(scheme), lineWidth: 1.5))
                    }

                    QiblaView(calc: calc, city: city)
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .onReceive(tick) { now = $0 }
        }
    }
}

struct CountdownView: View {
    let target: Date
    let previous: Date
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, Int(target.timeIntervalSince(context.date)))
            let total = max(1, target.timeIntervalSince(previous))
            let fraction = min(1, max(0, context.date.timeIntervalSince(previous) / total))
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Rectangle().fill(SakinaTheme.goldOnEmerald.opacity(0.7)).frame(height: 1)
                    Image(systemName: "diamond.fill").font(.system(size: 7)).foregroundStyle(SakinaTheme.goldOnEmerald)
                    Rectangle().fill(SakinaTheme.goldOnEmerald.opacity(0.7)).frame(height: 1)
                }
                Text(L10n.t("remaining")).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                Text(String(format: "%02d : %02d : %02d", remaining / 3600, (remaining % 3600) / 60, remaining % 60))
                    .font(sakinaAppFont(38,.light)).minimumScaleFactor(0.6).lineLimit(1)
                    .foregroundStyle(.white)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(0.25)).frame(height: 1.5)
                        Rectangle().fill(SakinaTheme.goldOnEmerald).frame(width: geo.size.width * fraction, height: 1.5)
                        Circle().fill(SakinaTheme.gold).frame(width: 7, height: 7)
                            .offset(x: geo.size.width * fraction - 3.5)
                    }
                }
                .frame(height: 8)
                .environment(\.layoutDirection, .leftToRight)
            }
        }
    }
}

// MARK: - القبلة

final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double? = nil
    @Published var coordinate: CLLocationCoordinate2D? = nil
    @Published var denied = false
    @Published var started = false
    @Published var locationStamp = 0
    @Published var headingAccuracy: Double = -1
    @Published var compassAvailable = CLLocationManager.headingAvailable()
    private var locationOnly = false
    private var locationDeadline: Date? = nil
    private let manager = CLLocationManager()
    override init() {
        super.init(); manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 50
        manager.headingFilter = 2
        // لا طلب إذن ولا GPS عند الإنشاء/إقلاع التطبيق؛ يبدأ فقط بضغطة المستخدم.
    }
    func start() {
        locationOnly = false
        started = true
        coordinate = nil // لا اتجاه من موقع قديم بعد السفر
        headingAccuracy = -1
        switch manager.authorizationStatus {
        case .denied, .restricted:
            denied = true
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        default:
            denied = false
            beginUpdates()
        }
    }
    /// موقع فقط (لأقرب مدينة) من غير تشغيل البوصلة.
    func startLocationOnly() {
        locationOnly = true
        coordinate = nil
        switch manager.authorizationStatus {
        case .denied, .restricted: denied = true
        case .notDetermined: started = true; manager.requestWhenInUseAuthorization()
        default: denied = false; manager.startUpdatingLocation()
        }
    }
    private func beginUpdates() {
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
        // موقع جديد عند كل تفعيل حتى لا يبقى الاتجاه من مكان قديم بعد السفر.
        manager.startUpdatingLocation()
    }
    func stop() { manager.stopUpdatingHeading(); manager.stopUpdatingLocation() }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            denied = false
            if started {
                if locationOnly { manager.startUpdatingLocation() } else { beginUpdates() }
            }
        case .denied, .restricted:
            denied = true; stop()
        default: break
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        headingAccuracy = newHeading.headingAccuracy
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        if let old = heading {
            var diff = value - old
            if diff > 180 { diff -= 360 }; if diff < -180 { diff += 360 }
            if abs(diff) < 0.5 { return }
            heading = old + diff * 0.35
        } else { heading = value }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // لا نقبل موقعًا مخزنًا قديمًا أو غير دقيق على أنه «موقعك الحالي».
        guard let loc = locations.last,
              loc.horizontalAccuracy >= 0, loc.horizontalAccuracy <= 100,
              abs(loc.timestamp.timeIntervalSinceNow) <= 60 else {
            if locationDeadline == nil { locationDeadline = Date().addingTimeInterval(8) }
            if let deadline = locationDeadline, Date() > deadline {
                locationDeadline = nil
                if let loc = locations.last, loc.horizontalAccuracy >= 0 {
                    coordinate = loc.coordinate; locationStamp += 1
                }
                manager.stopUpdatingLocation()
            }
            return
        }
        locationDeadline = nil
        coordinate = loc.coordinate
        locationStamp += 1
        manager.stopUpdatingLocation() // موقع واحد دقيق يكفي؛ توفير بطارية
    }
}

struct QiblaView: View {
    let calc: PrayerCalculator
    let city: SakinaCity
    @Environment(\.colorScheme) private var scheme
    @StateObject private var headingManager = HeadingManager()
    var effectiveCalc: PrayerCalculator {
        guard let c = headingManager.coordinate else { return calc }
        var copy = PrayerCalculator(latitude: c.latitude, longitude: c.longitude, method: calc.method, madhab: calc.madhab); copy.timeZone = calc.timeZone; return copy
    }
    var body: some View {
        let ec = effectiveCalc
        VStack(spacing: 10) {
            Text("\(L10n.t("qiblaFrom")) \(headingManager.coordinate == nil ? city.displayName : L10n.t("yourLocation"))").font(sakinaAppFont(17,.semibold))
            if !headingManager.started {
                Button {
                    headingManager.start()
                } label: {
                    Label(L10n.t("enableQibla"), systemImage: "location.north.line.fill")
                        .font(sakinaAppFont(15,.semibold))
                        .padding(.horizontal, 16).frame(minHeight: 44)
                        .background(SakinaTheme.emerald).foregroundStyle(.white)
                        .clipShape(Capsule())
                }
            }
            ZStack {
                Circle().stroke(SakinaTheme.gold.opacity(0.4), lineWidth: 2).frame(width: 130, height: 130)
                // حرف الشمال يدور حول مركز الدائرة مع الشمال الحقيقي
                ZStack {
                    Text("N").font(sakinaAppFont(12,.bold)).foregroundStyle(.secondary)
                        .offset(y: -54)
                }
                .frame(width: 130, height: 130)
                .rotationEffect(.degrees(-(headingManager.heading ?? 0)))
                Image(systemName: "location.north.fill")
                    .font(.system(size: 44)).foregroundStyle(SakinaTheme.accentText(scheme))
                    .rotationEffect(.degrees(ec.qiblaBearing - (headingManager.heading ?? 0)))
                    .animation(.easeOut(duration: 0.25), value: headingManager.heading ?? 0)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(L10n.t("qiblaFrom")) \(localizedNumber(Int(ec.qiblaBearing.rounded())))° \(L10n.t("fromNorth"))")
            Text("\(localizedNumber(Int(ec.qiblaBearing.rounded())))° \(L10n.t("fromNorth")) • \(L10n.t("distKaaba")) \(localizedNumber(Int(ec.distanceToKaabaKm.rounded()))) \(L10n.t("km"))")
                .font(sakinaAppFont(12)).foregroundStyle(.secondary)
            if headingManager.denied {
                Text(L10n.t("locationDenied")).font(sakinaAppFont(11)).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    Button(L10n.t("retry")) { headingManager.start() }
                        .font(sakinaAppFont(14,.semibold)).frame(minHeight: 44)
                    Button(L10n.t("openSettings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(sakinaAppFont(14,.semibold)).frame(minHeight: 44)
                }
            } else if headingManager.started && !headingManager.compassAvailable {
                Text(L10n.t("compassUnavailable")).font(sakinaAppFont(11)).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else if headingManager.started && (headingManager.heading == nil || headingManager.headingAccuracy < 0 || headingManager.headingAccuracy > 25) {
                Text(L10n.t("calibrate")).font(sakinaAppFont(11)).foregroundStyle(.secondary)
            }
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
        .onAppear { if headingManager.started { headingManager.start() } }
        .onDisappear { headingManager.stop() }
    }
}

// MARK: - المصحف

struct MushafView: View {
    @AppStorage("language") private var language = "ar"
    @EnvironmentObject var store: QuranStore
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""
    @State private var ayahHits: [AyahHit] = []
    @State private var searchWork: DispatchWorkItem? = nil
    @State private var searchGeneration = 0

    var filtered: [Surah] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        if q.isEmpty { return store.surahs }
        return store.surahs.filter {
            (store.normalizedNames[$0.n] ?? "").contains(q) || $0.searchAliases.contains(q.replacingOccurrences(of:"-",with:" ")) || String($0.n) == q
        }
    }
    /// بحث الآيات في الخلفية بعد توقف الكتابة، لا مسح 6236 آية مع كل حرف/رسم.
    func runAyahSearch(_ rawQuery: String) {
        searchWork?.cancel()
        searchGeneration += 1
        let generation = searchGeneration
        let q = normalizeArabic(rawQuery.trimmingCharacters(in: .whitespaces))
        guard q.count >= 2 else { ayahHits = []; return }
        let surahs = store.surahs
        let normalized = store.normalizedAyahs
        let work = DispatchWorkItem {
            var hits: [AyahHit] = []
            for surah in surahs {
                let norm = normalized[surah.n] ?? []
                for (idx, ayah) in surah.displayAyahs.enumerated() where idx < norm.count && norm[idx].contains(q) {
                    let shown = (idx == 0 && surah.showsBasmala)
                        ? "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ " + ayah : ayah
                    hits.append(AyahHit(surah: surah, ayahIndex: idx, text: shown))
                    if hits.count >= 51 { break }
                }
                if hits.count >= 51 { break }
            }
            DispatchQueue.main.async { if generation == searchGeneration { ayahHits = hits } }
        }
        searchWork = work
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.3, execute: work)
    }
    var bookmarkHits: [AyahHit] {
        sortedBookmarkKeys(bookmarksRaw).compactMap { part in
            let pieces = part.split(separator: ":")
            guard pieces.count == 2, let s = Int(pieces[0]), let a = Int(pieces[1]),
                  let surah = store.surahs.first(where: { $0.n == s }),
                  surah.displayAyahs.indices.contains(a) else { return nil }
            return AyahHit(surah: surah, ayahIndex: a, text: surah.displayAyahs[a])
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    SectionTitle(title: L10n.t("mushaf"))
                    if store.loading {
                        ProgressView(L10n.t("loadingQuran")).padding(.top, 60)
                    } else if store.loadFailed {
                        VStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                            Text(L10n.t("loadFailed")).font(sakinaAppFont(17,.semibold))
                            Button(L10n.t("retry")) { store.load() }
                                .font(sakinaAppFont(15,.semibold)).frame(minHeight: 44)
                        }.padding(.top, 60)
                    } else {
                        if query.isEmpty, lastSurah > 0,
                           let last = store.surahs.first(where: { $0.n == lastSurah }) {
                            NavigationLink(value: AyahHit(surah: last, ayahIndex: lastAyah,
                                                          text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(L10n.t("continueReading")).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                                        Text("\(L10n.t("surah")) \(last.displayName) • \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))").font(sakinaAppFont(20,.bold)).foregroundStyle(.white)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill").font(sakinaAppFont(34)).foregroundStyle(SakinaTheme.goldOnEmerald)
                                }
                                .padding().background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 20))
                            }
                        }
                        if !bookmarkHits.isEmpty && query.isEmpty {
                            NavigationLink {
                                BookmarksView()
                            } label: {
                                HStack {
                                    Image(systemName: "bookmark.fill").foregroundStyle(SakinaTheme.gold)
                                    Text("\(L10n.t("bookmarks")) (\(localizedNumber(bookmarkHits.count)))").font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: sakinaChevron).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                            }
                        }
                        ForEach(filtered) { surah in
                            NavigationLink(value: surah) {
                                HStack(spacing: 12) {
                                    Text(localizedNumber(surah.n)).font(sakinaAppFont(15,.bold))
                                        .foregroundStyle(scheme == .dark ? Color(red:0.10,green:0.08,blue:0.02) : .white)
                                        .frame(width: 42, height: 42)
                                        .background(scheme == .dark ? SakinaTheme.goldText(scheme) : SakinaTheme.emerald)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("\(L10n.t("surah")) \(surah.displayName)").font(sakinaAppFont(17,.semibold)).foregroundStyle(scheme == .dark ? .white : SakinaTheme.emerald)
                                        Text("\(ayahCountText(surah.ayahs.count)) • \(surah.typeAr)").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: sakinaChevron).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                            }
                        }
                        if !ayahHits.isEmpty {
                            Text(L10n.t("ayahResults")).font(sakinaAppFont(17,.semibold)).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                            ForEach(Array(ayahHits.prefix(50))) { hit in
                                NavigationLink(value: hit) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("\(L10n.t("surah")) \(hit.surah.displayName) • \(L10n.t("ayah")) \(localizedNumber(hit.ayahIndex + 1))")
                                            .font(sakinaAppFont(12,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                                        Text(hit.text).font(sakinaAppFont(17)).foregroundStyle(.primary).lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                }
                            }
                        }
                        if ayahHits.count > 50 {
                            Text(L10n.t("moreResults")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                        }
                        if filtered.isEmpty && ayahHits.isEmpty {
                            Text(L10n.t("noResults")).foregroundStyle(.secondary).padding()
                        }
                    }
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: L10n.t("searchPrompt"))
            .id(language)
            .onChange(of: query) { _, new in runAyahSearch(new) }
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0, startAyah: nil) }
            .navigationDestination(for: AyahHit.self) { ReaderView(surah: $0.surah, startAyah: $0.ayahIndex) }
        }
    }
}

struct BookmarksView: View {
    @State private var deletedKey = ""
    @EnvironmentObject var store: QuranStore
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""
    @Environment(\.colorScheme) private var scheme
    var hits: [AyahHit] {
        sortedBookmarkKeys(bookmarksRaw).compactMap { part in
            let pieces = part.split(separator: ":")
            guard pieces.count == 2, let s = Int(pieces[0]), let a = Int(pieces[1]),
                  let surah = store.surahs.first(where: { $0.n == s }),
                  surah.displayAyahs.indices.contains(a) else { return nil }
            return AyahHit(surah: surah, ayahIndex: a, text: surah.displayAyahs[a])
        }
    }
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(hits) { hit in
                    HStack(alignment: .top, spacing: 8) {
                        NavigationLink(value: hit) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(L10n.t("surah")) \(hit.surah.displayName) • \(L10n.t("ayah")) \(localizedNumber(hit.ayahIndex + 1))")
                                    .font(sakinaAppFont(12,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                                Text(hit.text).foregroundStyle(.primary).lineLimit(3)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Button(role: .destructive) {
                            deletedKey = "\(hit.surah.n):\(hit.ayahIndex)"
                            var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
                            set.remove("\(hit.surah.n):\(hit.ayahIndex)")
                            bookmarksRaw = sortedBookmarkKeys(set.joined(separator: ",")).joined(separator: ",")
                        } label: {
                            Image(systemName: "trash").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel(L10n.t("deleteBookmark"))
                    }
                    .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                if !deletedKey.isEmpty {
                    Button(L10n.t("undo")) {
                        var set = Set(bookmarksRaw.split(separator: ",").map(String.init).filter { !$0.isEmpty })
                        set.insert(deletedKey)
                        bookmarksRaw = sortedBookmarkKeys(set.joined(separator: ",")).joined(separator: ",")
                        deletedKey = ""
                    }.font(sakinaAppFont(15,.semibold)).frame(minHeight: 44)
                }
                if hits.isEmpty { Text(L10n.t("noBookmarks")).foregroundStyle(.secondary).padding() }
            }.padding().frame(maxWidth: 700)
        }
        .background(SakinaTheme.bg(scheme))
        .navigationTitle(L10n.t("bookmarks"))
    }
}

struct ReaderView: View {
    let surah: Surah
    let startAyah: Int?
    @Environment(\.colorScheme) private var scheme
    @AppStorage("fontSize") private var fontSize = 26.0
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("fontFamily") private var fontFamily = "serif"
    @State private var selectedAyah: Int? = nil
    @State private var scrollWork: DispatchWorkItem? = nil
    @State private var didScroll = false

    func readerFont(_ size: Double) -> Font {
        if fontFamily == "rounded" { return .system(size: size, design: .rounded) }
        if let name = sakinaResolvedFontName(fontFamily) { return .custom(name, size: size) }
        return .system(size: size, design: .serif)
    }
    func isBookmarked(_ idx: Int) -> Bool {
        bookmarksRaw.split(separator: ",").contains("\(surah.n):\(idx)")
    }
    func toggleBookmark(_ idx: Int) {
        var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
        let key = "\(surah.n):\(idx)"
        if set.contains(key) { set.remove(key) } else { set.insert(key) }
        bookmarksRaw = sortedBookmarkKeys(set.joined(separator: ",")).joined(separator: ",")
        haptic(hapticsOn)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    VStack(spacing: 6) {
                        Text("\(L10n.t("surah")) \(surah.displayName)").font(sakinaAppFont(28,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                        Text("\(ayahCountText(surah.ayahs.count)) • \(surah.typeAr)").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                        if surah.showsBasmala {
                            Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                                .font(readerFont(fontSize)).padding(.top, 10)
                        }
                    }
                    .padding(.bottom, 14)

                    ForEach(Array(surah.displayAyahs.enumerated()), id: \.offset) { idx, ayah in
                        HStack(alignment: .top, spacing: 8) {
                            Button { toggleBookmark(idx) } label: {
                                Image(systemName: isBookmarked(idx) ? "bookmark.fill" : "bookmark")
                                    .foregroundStyle(isBookmarked(idx) ? SakinaTheme.goldText(scheme) : .secondary)
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel(isBookmarked(idx) ? L10n.t("removeBookmark") : L10n.t("addBookmark"))
                            Text("\(ayah) ﴿\(localizedNumber(idx + 1))﴾")
                                .font(readerFont(fontSize))
                                .lineSpacing(12)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .padding(.vertical, 10).padding(.horizontal, 12)
                        .background(selectedAyah == idx
                                    ? SakinaTheme.gold.opacity(0.18) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .id(idx)
                        .onTapGesture {
                            selectedAyah = idx
                            lastSurah = surah.n; lastAyah = idx
                            haptic(hapticsOn)
                        }
                        .contextMenu {
                            let reference = "\(ayah)\n﴿\(L10n.t("surah")) \(surah.displayName)\(L10n.isRTL ? "،" : ",") \(L10n.t("ayah")) \(localizedNumber(idx + 1))﴾"
                            Button { UIPasteboard.general.string = reference } label: { Label(L10n.t("copyAyah"), systemImage: "doc.on.doc") }
                            ShareLink(item: reference) { Label(L10n.t("shareAyah"), systemImage: "square.and.arrow.up") }
                        }
                        Divider().opacity(0.4)
                    }
                }
                .padding()
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.gold.opacity(0.5), lineWidth: 1.5))
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("\(L10n.t("surah")) \(surah.displayName)").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button(L10n.t("biggerFont")) { fontSize = min(40, fontSize + 2) }
                        Button(L10n.t("smallerFont")) { fontSize = max(18, fontSize - 2) }
                    } label: { Image(systemName: "textformat.size") }
                    .accessibilityLabel(L10n.t("fontSizeMenu"))
                }
            }
            .onDisappear { scrollWork?.cancel() }
            .onAppear {
                if startAyah == nil { lastSurah = surah.n; if lastAyah >= surah.displayAyahs.count { lastAyah = 0 } }
                if let startAyah {
                    lastSurah = surah.n; lastAyah = startAyah
                    selectedAyah = startAyah
                    // قفزة واحدة بعد رسم القائمة الكسولة، لا شدّ متكرر أثناء التمرير.
                    if !didScroll {
                        didScroll = true
                        // محاولات متتابعة قصيرة حتى تستقر القائمة الكسولة عند آية بعيدة.
                        for delay in [0.2, 0.45, 0.8] {
                            let work = DispatchWorkItem { proxy.scrollTo(startAyah, anchor: .center) }
                            scrollWork = work
                            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - الأذكار والسبحة

struct DhikrItem: Identifiable {
    let id: String; let text: String; let target: Int
}

struct AdhkarView: View {
    var initialCategory: String? = nil
    init(initialCategory: String? = nil) { self.initialCategory = initialCategory }
    @AppStorage("language") private var language = "ar"
    @Environment(\.colorScheme) private var scheme
    @AppStorage("dhikrCounts") private var countsRaw = ""
    @AppStorage("haptics") private var hapticsOn = true
    @State private var category: String = {
        let h = Calendar.current.component(.hour, from: Date())
        return (h >= 15 || h < 4) ? "evening" : "morning"
    }()
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("salawatCount") private var salawatCount = 0
    @AppStorage("adhkarDay") private var adhkarDay = ""

    var counts: [String: Int] {
        var result: [String: Int] = [:]
        for part in countsRaw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let value = Int(pieces[1]) { result[String(pieces[0])] = value }
        }
        return result
    }
    func setCount(_ id: String, _ value: Int) {
        var dict = counts
        dict[id] = value
        countsRaw = dict.map { "\($0.key):\($0.value)" }.sorted().joined(separator: ",")
    }

    static let morning: [DhikrItem] = [
        DhikrItem(id: "mk", text: "ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌۭ وَلَا نَوْمٌۭ ۚ لَّهُۥ مَا فِى ٱلسَّمَٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍۢ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ", target: 1),
        DhikrItem(id: "mm", text: "قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ", target: 3),
        DhikrItem(id: "m1", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
        DhikrItem(id: "m2", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", target: 1),
        DhikrItem(id: "m3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
        DhikrItem(id: "m4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
        DhikrItem(id: "m5", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", target: 3),
        DhikrItem(id: "m6", text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", target: 100),
    ]
    static let evening: [DhikrItem] = [
        DhikrItem(id: "ek", text: "ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌۭ وَلَا نَوْمٌۭ ۚ لَّهُۥ مَا فِى ٱلسَّمَٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍۢ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ", target: 1),
        DhikrItem(id: "em", text: "قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ", target: 3),
        DhikrItem(id: "e1", text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
        DhikrItem(id: "e2", text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", target: 1),
        DhikrItem(id: "e3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
        DhikrItem(id: "e4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
        DhikrItem(id: "e5", text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", target: 3),
        DhikrItem(id: "e6", text: "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ", target: 10),
    ]
    static let afterPrayer: [DhikrItem] = [
        DhikrItem(id: "p1", text: "أَسْتَغْفِرُ اللَّهَ", target: 3),
        DhikrItem(id: "p2", text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", target: 1),
        DhikrItem(id: "p3", text: "سُبْحَانَ اللَّهِ", target: 33),
        DhikrItem(id: "p4", text: "الْحَمْدُ لِلَّهِ", target: 33),
        DhikrItem(id: "p5", text: "اللَّهُ أَكْبَرُ", target: 33),
        DhikrItem(id: "p6", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", target: 1),
    ]
    static let sleep: [DhikrItem] = [
        DhikrItem(id: "s1", text: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا", target: 1),
        DhikrItem(id: "s2", text: "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ", target: 3),
        DhikrItem(id: "s3", text: "سُبْحَانَ اللَّهِ", target: 33),
        DhikrItem(id: "s4", text: "الْحَمْدُ لِلَّهِ", target: 33),
        DhikrItem(id: "s5", text: "اللَّهُ أَكْبَرُ", target: 34),
        DhikrItem(id: "s6", text: "اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ", target: 1),
    ]
    static let waking: [DhikrItem] = [
        DhikrItem(id: "w1", text: "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ", target: 1),
        DhikrItem(id: "w2", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", target: 10),
        DhikrItem(id: "w3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
    ]
    static let home: [DhikrItem] = [
        DhikrItem(id: "h1", text: "بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا، وَعَلَى رَبِّنَا تَوَكَّلْنَا", target: 1),
        DhikrItem(id: "h2", text: "بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", target: 1),
        DhikrItem(id: "h3", text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ أَنْ أَضِلَّ أَوْ أُضَلَّ", target: 1),
    ]
    static let mosque: [DhikrItem] = [
        DhikrItem(id: "q1", text: "اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ", target: 1),
        DhikrItem(id: "q2", text: "أَعُوذُ بِاللَّهِ الْعَظِيمِ، وَبِوَجْهِهِ الْكَرِيمِ، وَسُلْطَانِهِ الْقَدِيمِ، مِنَ الشَّيْطَانِ الرَّجِيمِ", target: 1),
        DhikrItem(id: "q3", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ", target: 1),
    ]
    var items: [DhikrItem] {
        switch category {
        case "evening": return Self.evening
        case "prayer": return Self.afterPrayer
        case "sleep": return Self.sleep
        case "waking": return Self.waking
        case "home": return Self.home
        case "mosque": return Self.mosque
        default: return Self.morning
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    SectionTitle(title: L10n.t("adhkar"))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach([("morning", L10n.t("morning")), ("evening", L10n.t("evening")),
                                     ("prayer", L10n.t("afterPrayer")), ("sleep", L10n.t("sleep")),
                                     ("waking", L10n.t("waking")), ("home", L10n.t("home")),
                                     ("mosque", L10n.t("mosque")), ("tasbeeh", L10n.t("tasbeeh"))], id: \.0) { key, label in
                                Button(label) { category = key }
                                    .padding(.horizontal, 14).frame(minHeight: 44)
                                    .background(category == key ? SakinaTheme.emerald : SakinaTheme.card(scheme))
                                    .foregroundStyle(category == key ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }

                    if salawatOn {
                        Button { salawatCount += 1; haptic(hapticsOn) } label: {
                            VStack(spacing: 6) {
                                Text(L10n.t("salawat")).font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary)
                                Text("اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ").foregroundStyle(.primary)
                                Text(localizedNumber(salawatCount)).font(sakinaAppFont(28,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                            }.padding().frame(maxWidth: .infinity)
                            .background(SakinaTheme.gold.opacity(0.15)).clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if salawatOn {
                        Button(L10n.t("reset")) { salawatCount = 0 }
                            .foregroundStyle(.red).frame(minHeight: 44)
                    }
                    if category == "tasbeeh" {
                        TasbeehView()
                    } else {
                        ForEach(items) { item in
                            let count = counts[item.id] ?? 0
                            Button {
                                if count < item.target { setCount(item.id, count + 1) }
                                haptic(hapticsOn)
                            } label: {
                                VStack(spacing: 8) {
                                    Text(item.text).font(sakinaAppFont(20,.bold)).foregroundStyle(.primary)
                                        .multilineTextAlignment(.center)
                                    ProgressView(value: Double(min(count, item.target)), total: Double(item.target))
                                        .tint(SakinaTheme.goldText(scheme))
                                    Text(count >= item.target ? L10n.t("doneReset") : "\(localizedNumber(count)) / \(localizedNumber(item.target))")
                                        .font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                .padding().frame(maxWidth: .infinity)
                                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
                                .overlay(RoundedRectangle(cornerRadius: 18).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                            }
                        }
                        Button(L10n.t("resetSection")) {
                            for item in items { setCount(item.id, 0) }
                        }
                        .foregroundStyle(.red).frame(minHeight: 44)
                    }
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .onAppear { if let c = initialCategory { category = c }; resetAdhkarIfNewDay() }
            .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
                resetAdhkarIfNewDay() // لو بقي التطبيق مفتوحًا عبر منتصف الليل
            }
        }
    }
}

struct TasbeehView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("tasbeehCount") private var count = 0
    @AppStorage("tasbeehTarget") private var target = 33
    @AppStorage("tasbeehPhrase") private var phrase = "سُبْحَانَ اللَّهِ"
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("tasbeehRounds") private var rounds = 0
    @AppStorage("tasbeehTotal") private var total = 0
    @State private var pendingPhrase: String? = nil
    let phrases = ["سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ", "أَسْتَغْفِرُ اللَّهَ",
                   "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ", "لَا إِلَهَ إِلَّا اللَّهُ", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
                   "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
                   "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ"]
    var body: some View {
        VStack(spacing: 18) {
            Picker(L10n.t("dhikr"), selection: Binding(get: { phrase }, set: { new in
                if count > 0 && new != phrase { pendingPhrase = new } else { phrase = new; count = 0 }
            })) {
                ForEach(phrases, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .alert(L10n.t("reset"), isPresented: Binding(get: { pendingPhrase != nil }, set: { if !$0 { pendingPhrase = nil } })) {
                Button(L10n.t("reset"), role: .destructive) {
                    if let p = pendingPhrase { phrase = p }
                    count = 0; pendingPhrase = nil
                }
                Button(L10n.t("cancel"), role: .cancel) { pendingPhrase = nil }
            }
            Picker(L10n.t("target"), selection: $target) {
                Text(localizedNumber(33)).tag(33); Text(localizedNumber(99)).tag(99); Text(localizedNumber(100)).tag(100); Text(localizedNumber(500)).tag(500); Text(L10n.t("openTarget")).tag(0)
            }
            .pickerStyle(.segmented)
            .onChange(of: target) { _, new in if new > 0 && count > new { count = new } }
            Button {
                if target > 0 && count >= target { return }
                count += 1; total += 1
                if target > 0 && count >= target { rounds += 1;
                    if hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                } else { haptic(hapticsOn) }
            } label: {
                ZStack {
                    Circle().stroke(SakinaTheme.gold.opacity(0.35), lineWidth: 10).frame(width: 220, height: 220)
                    Circle().trim(from: 0, to: target == 0 ? 1 : min(1, Double(count) / Double(max(target, 1))))
                        .stroke(SakinaTheme.accentText(scheme), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .frame(width: 220, height: 220).rotationEffect(.degrees(-90))
                    VStack {
                        Text(phrase).font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary)
                        Text(localizedNumber(count)).font(sakinaAppFont(56,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                        Text(target == 0 ? L10n.t("openTarget") : "\(L10n.t("of")) \(localizedNumber(target))").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                        Text("\(L10n.t("rounds")): \(localizedNumber(rounds))").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                    }
                }
            }
            Button(L10n.t("reset")) { count = 0; rounds = 0 }.foregroundStyle(.red).frame(minHeight: 44)
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
    }
}

// MARK: - تسجيل Apple
/// منسّق يدوي حتى يكون الزر كبسولة كما في التصميم، ومعالجة خطأ صادقة:
/// الإلغاء صامت، وأي فشل آخر (شائع في التثبيت الجانبي) يعرض بديلًا محليًا.
final class AppleSignInCoordinator: NSObject, ObservableObject,
    ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    var onSuccess: ((String, String) -> Void)? = nil
    var onFailure: (() -> Void)? = nil
    func signIn() {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }
    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        if let cred = authorization.credential as? ASAuthorizationAppleIDCredential {
            var name = ""
            if let full = cred.fullName {
                name = [full.givenName, full.familyName].compactMap { $0 }.joined(separator: " ")
            }
            onSuccess?(cred.user, name)
        } else { onFailure?() }
    }
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        if let authError = error as? ASAuthorizationError, authError.code == .canceled { return }
        onFailure?()
    }
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor()
    }
}

// MARK: - الإعدادات

struct SettingsView: View {
    @Binding var selectedTab: Int
    init(selectedTab: Binding<Int>) { _selectedTab = selectedTab }
    @AppStorage("interfaceStyle") private var interfaceStyle = "simple"
    @State private var interfaceNote = ""
    @AppStorage("fontSize") private var fontSize = 26.0
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("language") private var language = "ar"
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("notificationsOn") private var notificationsOn = false
    @State private var notificationNote = ""
    @AppStorage("fontFamily") private var fontFamily = "serif"
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("alarmAdvance") private var alarmAdvance = 0
    @AppStorage("alarmSound") private var alarmSound = true
    @AppStorage("disabledPrayers") private var disabledPrayers = ""
    @AppStorage("appleUserID") private var appleUserID = ""
    @AppStorage("appleName") private var appleName = ""
    @AppStorage("salawatReminder") private var salawatReminder = false
    @State private var signInError = ""
    @StateObject private var appleSignIn = AppleSignInCoordinator()
    @Environment(\.colorScheme) private var scheme
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("dhikrCounts") private var dhikrCountsRaw = ""
    @AppStorage("tasbeehCount") private var tasbeehCount = 0
    @AppStorage("salawatCount") private var salawatCount = 0
    @State private var restoreText = ""
    @State private var restoreNote = ""
    @StateObject private var locManager = HeadingManager()
    @AppStorage("methodManual") private var methodManual = false
    @AppStorage("minuteAdjustment") private var minuteAdjustment = 0
    @State private var pendingNearest: SakinaCity? = nil
    @State private var pendingDistanceKm = 0
    @State private var notifDenied = false
    @State private var cacheSize = ""
    @State private var docsSize = ""
    @State private var storageNote = ""
    @State private var confirmClearCache = false
    @State private var confirmResetData = false

    @ViewBuilder var prayerAlertToggles: some View {
        ForEach(Prayer.allCases.filter { $0.isPrayer }) { prayer in
            Toggle("\(L10n.t("alertFor")) \(prayerName(prayer))", isOn: Binding<Bool>(
                get: { !disabledPrayers.split(separator: ",").map(String.init).contains(prayer.rawValue) },
                set: { on in
                    var set = Set(disabledPrayers.split(separator: ",").map(String.init))
                    if on { set.remove(prayer.rawValue) } else { set.insert(prayer.rawValue) }
                    disabledPrayers = set.sorted().joined(separator: ",")
                    if notificationsOn { scheduleNotifications() }
                }))
        }
    }
    var previewFont: Font {
        if fontFamily == "rounded" { return .system(size: 24, design: .rounded) }
        if let name = sakinaResolvedFontName(fontFamily) { return .custom(name, size: 24) }
        return .system(size: 24, design: .serif)
    }
    /// إحصائيات محلية حقيقية من بيانات الجهاز (ميزة المسجل).
    var completedAdhkar: Int {
        let all = AdhkarView.morning + AdhkarView.evening + AdhkarView.afterPrayer
            + AdhkarView.sleep + AdhkarView.waking + AdhkarView.home + AdhkarView.mosque
        var counts: [String: Int] = [:]
        for part in dhikrCountsRaw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { counts[String(pieces[0])] = v }
        }
        return all.filter { (counts[$0.id] ?? 0) >= $0.target }.count
    }
    var backupText: String {
        let d = UserDefaults.standard
        return """
        Sakina backup
        bookmarks: \(bookmarksRaw)
        last: \(lastSurah):\(lastAyah)
        adhkar: \(dhikrCountsRaw)
        adhkarDay: \(d.string(forKey: "adhkarDay") ?? "")
        tasbeeh: \(tasbeehCount)
        salawat: \(salawatCount)
        city: \(cityName)
        language: \(language)
        font: \(fontFamily)
        name: \(appleName)
        method: \(methodRaw)
        madhab: \(madhabRaw)
        appearance: \(appearance)
        alarmAdvance: \(alarmAdvance)
        alarmSound: \(alarmSound)
        notificationsOn: \(notificationsOn)
        salawatOn: \(salawatOn)
        salawatReminder: \(salawatReminder)
        disabledPrayers: \(disabledPrayers)
        minuteAdjustment: \(minuteAdjustment)
        fontSize: \(Int(fontSize))
        haptics: \(hapticsOn)
        account: \(appleUserID == "local" ? "local" : appleUserID.isEmpty ? "none" : "apple")
        tasbeehTarget: \(d.integer(forKey: "tasbeehTarget") == 0 && d.object(forKey: "tasbeehTarget") == nil ? 33 : d.integer(forKey: "tasbeehTarget"))
        tasbeehPhrase: \(d.string(forKey: "tasbeehPhrase") ?? "سُبْحَانَ اللَّهِ")
        tasbeehRounds: \(d.integer(forKey: "tasbeehRounds"))
        methodManual: \(methodManual)
        interfaceStyle: \(interfaceStyle)
        homeOrder: \(UserDefaults.standard.string(forKey: "homeOrder") ?? "prayer,cards,hijri,quick,salawat,wird,verse,moment,progress")
        """
    }
    var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return "\(L10n.t("version")) \(v) (\(b))"
    }

    var languageDisplayName: String {
        switch language {
        case "en": return "English"; case "tr": return "Türkçe"; case "fr": return "Français"
        case "ur": return "اردو"; case "id": return "Bahasa Indonesia"; case "ms": return "Bahasa Melayu"
        default: return "العربية"
        }
    }
    var appearanceDisplayName: String {
        appearance == "light" ? L10n.t("light") : appearance == "dark" ? L10n.t("dark") : L10n.t("systemMode")
    }
    var locationSubtitle: String {
        "\(SakinaCity.named(cityName).displayName) - \(L10n.t("method_\(methodRaw)"))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    SectionTitle(title: L10n.t("settings"))
                    // حساب سكينة فوق خالص — كما في التصميم: أيقونة س + عنوان + كبسولة Apple
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            Image("SakinaIcon").resizable().scaledToFill()
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("accountCard")).font(sakinaAppFont(18,.bold))
                                Text(appleUserID.isEmpty ? L10n.t("accountSubtitle")
                                     : "\(L10n.t("signedIn")): \(appleName.isEmpty ? (appleUserID == "local" ? L10n.t("localAccount") : "Apple ID") : appleName)")
                                    .font(sakinaAppFont(12)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if appleUserID.isEmpty {
                                Button { appleSignIn.signIn() } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "apple.logo")
                                        Text("Apple").font(sakinaAppFont(16,.semibold))
                                    }
                                    .foregroundStyle(scheme == .dark ? .black : .white)
                                    .padding(.horizontal, 20).frame(minHeight: 44)
                                    .background(scheme == .dark ? Color.white : Color.black)
                                    .clipShape(Capsule())
                                }
                                .accessibilityLabel(L10n.t("signInApple"))
                            } else {
                                Button(L10n.t("signOutClear"), role: .destructive) {
                                    appleUserID = ""; appleName = ""; bookmarksRaw = ""
                                    lastSurah = 0; lastAyah = 0; dhikrCountsRaw = ""
                                    tasbeehCount = 0; salawatCount = 0
                                }
                                    .font(sakinaAppFont(13,.semibold)).frame(minHeight: 44)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                        if !signInError.isEmpty && appleUserID.isEmpty {
                            Text(L10n.t(signInError)).font(sakinaAppFont(12)).foregroundStyle(.red)
                            Button(L10n.t("localAccount")) {
                                appleUserID = "local"; signInError = ""
                            }
                            .font(sakinaAppFont(15,.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18).frame(minHeight: 44)
                            .background(SakinaTheme.emerald).clipShape(Capsule())
                        }
                        if appleUserID == "local" {
                            TextField(L10n.t("yourName"), text: $appleName)
                                .font(sakinaAppFont(15))
                                .padding(10)
                                .background(SakinaTheme.bg(scheme))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))

                    // مربع مميزات المستخدم المسجل — تحت التسجيل على طول، وقابل للضغط
                    NavigationLink { perksPage } label: {
                        // مربع مميزات المستخدم المسجل
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(L10n.t("perksTitle")).font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary)
                                    if !appleUserID.isEmpty {
                                        Text(L10n.t("perkUnlocked")).font(sakinaAppFont(12,.bold))
                                            .foregroundStyle(SakinaTheme.accentText(scheme))
                                    }
                                }
                                Spacer()
                                Image(systemName: sakinaChevron).font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(["perkSync","perkStats","perkEarly"], id: \.self) { key in
                                HStack(spacing: 10) {
                                    Image(systemName: appleUserID.isEmpty ? "lock.fill" : "checkmark.circle.fill")
                                        .foregroundStyle(appleUserID.isEmpty ? .secondary : SakinaTheme.accentText(scheme))
                                    Text(L10n.t(key)).font(sakinaAppFont(15))
                                        .foregroundStyle(appleUserID.isEmpty ? .secondary : .primary)
                                }
                            }
                            if appleUserID.isEmpty {
                                Text(L10n.t("perkLocked")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                            } else {
                                if !appleName.isEmpty {
                                    Text("\(L10n.t("hello"))\(L10n.isRTL ? "،" : ",") \(appleName)").font(sakinaAppFont(15,.semibold))
                                        .foregroundStyle(SakinaTheme.accentText(scheme))
                                }
                                Text("\(localizedNumber(sortedBookmarkKeys(bookmarksRaw).filter { !$0.isEmpty }.count)) \(L10n.t("statsBookmarks")) • \(localizedNumber(completedAdhkar)) \(L10n.t("statsAdhkar")) • \(localizedNumber(tasbeehCount)) \(L10n.t("statsTasbeeh"))")
                                    .font(sakinaAppFont(13)).foregroundStyle(.secondary)
                            }
                        }
                        .padding().frame(maxWidth: .infinity, alignment: .leading)
                        .background(SakinaTheme.gold.opacity(scheme == .dark ? 0.14 : 0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.gold, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)

                    // قسم الواجهة — بطاقتا معاينة حية كما في موقع التجربة
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(L10n.t("interface")).font(sakinaAppFont(19, .bold))
                            Spacer()
                            Text(L10n.t("interfaceChoose")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                        }
                        HStack(alignment: .top, spacing: 12) {
                            interfaceCard(style: "simple", name: L10n.t("interfaceSimple"),
                                          desc: L10n.t("interfaceSimpleDesc"))
                            interfaceCard(style: "distinctive", name: L10n.t("interfaceDistinctive"),
                                          desc: L10n.t("interfaceDistinctiveDesc"))
                        }
                        if !interfaceNote.isEmpty {
                            Text(interfaceNote).font(sakinaAppFont(13, .semibold))
                                .foregroundStyle(SakinaTheme.accentText(scheme))
                        }
                        Button(L10n.t("tryInHome")) { selectedTab = 0 }
                            .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    // أقسام الإعدادات — أيقونات ملونة متدرجة وعنوان فرعي كما في التصميم
                    VStack(spacing: 0) {
                        settingsRow("Aa", L10n.t("fonts"), L10n.t("fontSubtitle"),
                                    [Color(red:0.35,green:0.55,blue:1.0), Color(red:0.20,green:0.30,blue:0.95)]) { fontsPage }
                        Divider().padding(.leading, 74)
                        settingsRow("rectangle.portrait", L10n.t("language"), languageDisplayName,
                                    [Color(red:0.05,green:0.62,blue:0.72), Color(red:0.02,green:0.42,blue:0.58)]) { languagePage }
                        Divider().padding(.leading, 74)
                        settingsRow("music.note", L10n.t("alarm"), L10n.t("alarmSubtitle"),
                                    [Color(red:0.92,green:0.52,blue:0.08), Color(red:0.82,green:0.34,blue:0.04)]) { alarmPage }
                        Divider().padding(.leading, 74)
                        settingsRow("square.grid.3x3.fill", L10n.t("storage"), L10n.t("storageSubtitle"),
                                    [Color(red:0.75,green:0.45,blue:1.0), Color(red:0.55,green:0.25,blue:0.95)]) { storagePage }
                        Divider().padding(.leading, 74)
                        settingsRow("moon", L10n.t("salawat"), L10n.t("salawatSubtitle"),
                                    [Color(red:0.05,green:0.68,blue:0.45), Color(red:0.02,green:0.50,blue:0.34)]) { salawatPage }
                        Divider().padding(.leading, 74)
                        settingsRow("circle.lefthalf.filled", L10n.t("appearance"), appearanceDisplayName,
                                    [Color(red:0.30,green:0.32,blue:0.55), Color(red:0.10,green:0.10,blue:0.30)]) { appearancePage }
                        Divider().padding(.leading, 74)
                        settingsRow("target", L10n.t("locationCity"), locationSubtitle,
                                    [Color(red:1.0,green:0.35,blue:0.45), Color(red:0.90,green:0.15,blue:0.35)]) { locationPage }
                        Divider().padding(.leading, 74)
                        settingsRow("i", L10n.t("aboutSakina"), version,
                                    [Color(red:0.88,green:0.62,blue:0.06), Color(red:0.72,green:0.46,blue:0.02)]) { aboutPage }
                    }
                    .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))


                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(sakinaAppFont(12)).foregroundStyle(SakinaTheme.goldText(scheme))
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .onAppear {
                resetAdhkarIfNewDay()
                refreshStorage()
                appleSignIn.onSuccess = { user, name in
                    appleUserID = user
                    if !name.isEmpty { appleName = name }
                    signInError = ""
                }
                appleSignIn.onFailure = { signInError = "signInUnavailable" }
                if !appleUserID.isEmpty && appleUserID != "local" {
                    ASAuthorizationAppleIDProvider().getCredentialState(forUserID: appleUserID) { state, _ in
                        if state == .revoked || state == .notFound {
                            DispatchQueue.main.async { appleUserID = ""; appleName = "" }
                        }
                    }
                }
            }
        }
    }

    /// بطاقة اختيار واجهة بمعاينة مصغّرة حية ببيانات الصلاة القادمة الحقيقية.
    @ViewBuilder func interfaceCard(style: String, name: String, desc: String) -> some View {
        let selected = (style == "distinctive") == (interfaceStyle == "distinctive")
        let city = SakinaCity.named(cityName)
        var calc = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                    method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                    madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        let _ = { calc.timeZone = TimeZone(identifier: city.tz) ?? .current }()
        let next = calc.nextAndPrevious(at: Date()).next
        let clock: String = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "h:mm"
            f.timeZone = TimeZone(identifier: city.tz)
            return f.string(from: next.1)
        }()
        Button {
            if selected {
                interfaceNote = L10n.t("alreadyUsed")
            } else {
                interfaceStyle = style
                haptic(hapticsOn)
                interfaceNote = "\(L10n.t("switchedTo")) \(name)"
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .topTrailing) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.t("homeTab")).font(sakinaAppFont(15, .bold)).foregroundStyle(.primary)
                        Rectangle().fill(SakinaTheme.gold).frame(width: 34, height: 3)
                        if style == "simple" {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.t("nextPrayer")).font(sakinaAppFont(10)).foregroundStyle(.secondary)
                                Text(prayerName(next.0)).font(sakinaAppFont(13, .semibold)).foregroundStyle(.primary)
                                Text(clock).font(sakinaAppFont(25, .bold))
                                    .foregroundStyle(Color(red: 0.04, green: 0.42, blue: 0.31))
                                    .environment(\.layoutDirection, .leftToRight)
                                Text(L10n.t("remaining")).font(sakinaAppFont(10, .semibold))
                                    .foregroundStyle(Color(red: 0.03, green: 0.31, blue: 0.24))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Color(red: 0.87, green: 0.95, blue: 0.91)).clipShape(Capsule())
                            }
                            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 14))
                            HStack(spacing: 8) {
                                ForEach([Color(red: 0.91, green: 0.90, blue: 0.98), Color(red: 0.98, green: 0.94, blue: 0.84),
                                         Color(red: 0.87, green: 0.95, blue: 0.91), Color(red: 0.98, green: 0.91, blue: 0.89)], id: \.self) { c in
                                    Circle().fill(scheme == .dark ? Color(red: 0.09, green: 0.14, blue: 0.11) : c)
                                        .frame(width: 26, height: 26)
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.t("nextPrayer")).font(sakinaAppFont(10))
                                    .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
                                HStack(spacing: 6) {
                                    Text(prayerName(next.0)).font(sakinaAppFont(13, .semibold)).foregroundStyle(.white)
                                    Text(clock).font(sakinaAppFont(21, .bold)).foregroundStyle(.white)
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                Text(L10n.t("remaining")).font(sakinaAppFont(10, .bold))
                                    .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(LinearGradient(colors: [Color(red: 0.89, green: 0.70, blue: 0.31),
                                                                         Color(red: 0.79, green: 0.59, blue: 0.18)],
                                                                startPoint: .leading, endPoint: .trailing))
                                    .clipShape(Capsule())
                            }
                            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                            .background(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                                 Color(red: 0.016, green: 0.24, blue: 0.17)],
                                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            VStack(spacing: 8) {
                                HStack(spacing: 8) {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                                       Color(red: 0.016, green: 0.24, blue: 0.17)],
                                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(height: 34)
                                    RoundedRectangle(cornerRadius: 10).fill(SakinaTheme.card(scheme))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                        .frame(height: 34)
                                }
                                HStack(spacing: 8) {
                                    RoundedRectangle(cornerRadius: 10).fill(SakinaTheme.card(scheme))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                        .frame(height: 34)
                                    RoundedRectangle(cornerRadius: 10).fill(SakinaTheme.card(scheme))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                        .frame(height: 34)
                                }
                            }
                        }
                    }
                    .padding(12).frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
                    .background(style == "simple"
                                ? (scheme == .dark ? Color(red: 0.04, green: 0.06, blue: 0.05)
                                   : Color(red: 0.973, green: 0.969, blue: 0.953))
                                : (scheme == .dark ? Color(red: 0.027, green: 0.102, blue: 0.075)
                                   : Color(red: 0.98, green: 0.965, blue: 0.925)))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color(red: 0.04, green: 0.42, blue: 0.31))
                            .clipShape(Circle())
                            .padding(8)
                    }
                }
                Text(name).font(sakinaAppFont(16, .bold)).foregroundStyle(.primary)
                Text(desc).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                Text(selected ? L10n.t("usedNow") : L10n.t("tapToTry"))
                    .font(sakinaAppFont(11, .bold))
                    .foregroundStyle(selected ? Color(red: 0.03, green: 0.31, blue: 0.24) : .secondary)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(selected ? Color(red: 0.87, green: 0.95, blue: 0.91)
                                : (scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                   : Color(red: 0.93, green: 0.96, blue: 0.94)))
                    .clipShape(Capsule())
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(selected ? Color(red: 0.04, green: 0.42, blue: 0.31) : SakinaTheme.cardBorder(scheme),
                        lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    @ViewBuilder func settingsRow<Dest: View>(_ icon: String, _ title: String, _ subtitle: String,
                                               _ colors: [Color], @ViewBuilder dest: () -> Dest) -> some View {
        NavigationLink { dest() } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 46, height: 46)
                        .shadow(color: colors.last?.opacity(0.35) ?? .clear, radius: 4, y: 2)
                    if icon == "Aa" || icon == "i" {
                        Text(icon).font(sakinaAppFont(icon == "Aa" ? 19 : 22, .bold)).foregroundStyle(.white)
                    } else {
                        Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary).lineLimit(2)
                    Text(subtitle).font(sakinaAppFont(12)).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                Image(systemName: sakinaChevron).font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .contentShape(Rectangle())
        }
    }

    /// صفحة مميزات المستخدم المسجل: تفتح من المربع تحت التسجيل مباشرة.
    var perksPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if appleUserID.isEmpty {
                    ForEach(["perkSync","perkStats","perkEarly"], id: \.self) { key in
                        HStack(spacing: 10) {
                            Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            Text(L10n.t(key)).font(sakinaAppFont(15)).foregroundStyle(.secondary)
                        }
                    }
                    Text(L10n.t("perkLocked")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                    Button { appleSignIn.signIn() } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "apple.logo")
                            Text("Apple").font(sakinaAppFont(16,.semibold))
                        }
                        .foregroundStyle(scheme == .dark ? .black : .white)
                        .padding(.horizontal, 20).frame(minHeight: 44)
                        .background(scheme == .dark ? Color.white : Color.black)
                        .clipShape(Capsule())
                    }
                    .accessibilityLabel(L10n.t("signInApple"))
                    if !signInError.isEmpty {
                        Text(L10n.t(signInError)).font(sakinaAppFont(12)).foregroundStyle(.red)
                    }
                    Button(L10n.t("localAccount")) { appleUserID = "local"; signInError = "" }
                        .font(sakinaAppFont(15,.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 18).frame(minHeight: 44)
                        .background(SakinaTheme.emerald).clipShape(Capsule())
                } else {
                    if !appleName.isEmpty {
                        Text("\(L10n.t("hello"))\(L10n.isRTL ? "،" : ",") \(appleName)").font(sakinaAppFont(18,.bold))
                            .foregroundStyle(SakinaTheme.accentText(scheme))
                    }
                    TextField(L10n.t("yourName"), text: $appleName)
                        .font(sakinaAppFont(15)).padding(10)
                        .background(SakinaTheme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Text("\(localizedNumber(sortedBookmarkKeys(bookmarksRaw).filter { !$0.isEmpty }.count)) \(L10n.t("statsBookmarks")) • \(localizedNumber(completedAdhkar)) \(L10n.t("statsAdhkar")) • \(localizedNumber(tasbeehCount)) \(L10n.t("statsTasbeeh"))")
                        .font(sakinaAppFont(14)).foregroundStyle(.secondary)
                    Text(L10n.t("backupPlainNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                    ShareLink(item: backupText) {
                        Label(L10n.t("backup"), systemImage: "square.and.arrow.up")
                            .font(sakinaAppFont(15,.semibold))
                    }
                    Divider()
                    Text(L10n.t("restoreBackup")).font(sakinaAppFont(16,.semibold))
                    TextEditor(text: $restoreText)
                        .font(sakinaAppFont(13)).frame(height: 110)
                        .scrollContentBackground(.hidden)
                        .padding(8).background(SakinaTheme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(alignment: .topLeading) {
                            if restoreText.isEmpty {
                                Text(L10n.t("pasteBackup")).font(sakinaAppFont(13))
                                    .foregroundStyle(.secondary).padding(14)
                            }
                        }
                    Button(L10n.t("restore")) { restoreBackup() }
                        .font(sakinaAppFont(15,.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 18).frame(minHeight: 44)
                        .background(SakinaTheme.emerald).clipShape(Capsule())
                    if !restoreNote.isEmpty {
                        Text(L10n.t(restoreNote)).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                    }
                }
            }
            .padding().frame(maxWidth: 700, alignment: .leading)
        }
        .background(SakinaTheme.bg(scheme))
        .navigationTitle(L10n.t("perksTitle"))
        .onAppear { resetAdhkarIfNewDay() }
    }

    func restoreBackup() {
        // تحقق صارم: لا يُطبَّق شيء إلا لو النص كله سليم، فلا «تم الاسترجاع» على بيانات بايظة.
        let lines = restoreText.split(separator: "\n").map(String.init)
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "Sakina backup" else {
            restoreNote = "invalidBackup"; return
        }
        var values: [String:String] = [:]
        let knownKeys: Set<String> = ["bookmarks","last","adhkar","adhkarDay","tasbeeh","salawat","city","language","font","name","method","madhab","appearance","alarmAdvance","alarmSound","notificationsOn","salawatOn","salawatReminder","disabledPrayers","minuteAdjustment","fontSize","haptics","account","tasbeehTarget","tasbeehPhrase","tasbeehRounds","methodManual","interfaceStyle","homeOrder"]
        for line in lines.dropFirst() where !line.trimmingCharacters(in: .whitespaces).isEmpty {
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2, knownKeys.contains(parts[0]), values[parts[0]] == nil else { restoreNote = "invalidBackup"; return }
            values[parts[0]] = parts[1]
        }
        let ayahCounts = [7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6]
        func validBookmarks(_ raw: String) -> Bool {
            if raw.isEmpty { return true }
            return raw.split(separator: ",").allSatisfy { part in
                let xy = part.split(separator: ":").compactMap { Int($0) }
                return xy.count == 2 && (1...114).contains(xy[0]) && xy[1] >= 0 && xy[1] < ayahCounts[xy[0]-1]
            }
        }
        let knownDhikr = Set((AdhkarView.morning + AdhkarView.evening + AdhkarView.afterPrayer
            + AdhkarView.sleep + AdhkarView.waking + AdhkarView.home + AdhkarView.mosque).map(\.id))
        func validAdhkar(_ raw: String) -> Bool {
            if raw.isEmpty { return true }
            return raw.split(separator: ",").allSatisfy { part in
                let kv = part.split(separator: ":")
                guard kv.count == 2, knownDhikr.contains(String(kv[0])),
                      let v = Int(kv[1]) else { return false }
                return (0...1000).contains(v)
            }
        }
        func intIn(_ key: String, _ range: ClosedRange<Int>) -> Int? {
            guard let raw = values[key], let v = Int(raw), range.contains(v) else { return nil }
            return v
        }
        func boolVal(_ key: String) -> Bool? {
            values[key] == "true" ? true : values[key] == "false" ? false : nil
        }
        // أي قيمة موجودة وبايظة ترفض النص كله.
        if let v = values["bookmarks"], !validBookmarks(v) { restoreNote = "invalidBackup"; return }
        if let v = values["adhkar"], !validAdhkar(v) { restoreNote = "invalidBackup"; return }
        if let v = values["last"] {
            let xy = v.split(separator: ":").compactMap { Int($0) }
            guard xy.count == 2, (0...114).contains(xy[0]),
                  xy[0] == 0 ? xy[1] == 0 : (xy[1] >= 0 && xy[1] < ayahCounts[xy[0]-1]) else {
                restoreNote = "invalidBackup"; return
            }
        }
        for (key, range) in [("tasbeeh", 0...100_000), ("salawat", 0...1_000_000), ("tasbeehRounds", 0...100_000),
                             ("alarmAdvance", 0...60), ("minuteAdjustment", -10...10),
                             ("fontSize", 18...40)] {
            if values[key] != nil && intIn(key, range) == nil { restoreNote = "invalidBackup"; return }
        }
        for key in ["alarmSound","notificationsOn","salawatOn","salawatReminder","haptics","methodManual"] {
            if values[key] != nil && boolVal(key) == nil { restoreNote = "invalidBackup"; return }
        }
        if let v = values["city"], !SakinaCity.all.contains(where: { $0.name == v }) { restoreNote = "invalidBackup"; return }
        if let v = values["language"], !["ar","en","tr","fr","ur","id","ms"].contains(v) { restoreNote = "invalidBackup"; return }
        if let v = values["font"], !["serif","rounded","geeza","damascus","baghdad","alnile","decotype","diwankufi","farah","mishafi","nadeem","sana"].contains(v) { restoreNote = "invalidBackup"; return }
        if let v = values["method"], CalculationMethod(rawValue: v) == nil { restoreNote = "invalidBackup"; return }
        if let v = values["madhab"], AsrMadhab(rawValue: v) == nil { restoreNote = "invalidBackup"; return }
        if let v = values["appearance"], !["system","light","dark"].contains(v) { restoreNote = "invalidBackup"; return }
        if let v = values["disabledPrayers"], !v.isEmpty,
           !v.split(separator: ",").allSatisfy({ Prayer(rawValue: String($0))?.isPrayer == true }) {
            restoreNote = "invalidBackup"; return
        }
        if let v = values["adhkarDay"], !v.isEmpty {
            let parts = v.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3, (2020...2100).contains(parts[0]), (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { restoreNote = "invalidBackup"; return }
        }
        if let v = values["account"], !["local","apple","none"].contains(v) { restoreNote = "invalidBackup"; return }
        if let v = values["interfaceStyle"], !["simple","distinctive"].contains(v) { restoreNote = "invalidBackup"; return }
        if let v = values["homeOrder"], !v.split(separator: ",").allSatisfy({ ["prayer","cards","hijri","quick","salawat","wird","verse","moment","progress"].contains(String($0)) }) { restoreNote = "invalidBackup"; return }
        if values["tasbeehTarget"] != nil, ![0,33,99,100,500].contains(Int(values["tasbeehTarget"]!) ?? -1) { restoreNote = "invalidBackup"; return }
        if let v = values["tasbeehPhrase"], !["سُبْحَانَ اللَّهِ","الْحَمْدُ لِلَّهِ","اللَّهُ أَكْبَرُ","أَسْتَغْفِرُ اللَّهَ","اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ","لَا إِلَهَ إِلَّا اللَّهُ","سُبْحَانَ اللَّهِ وَبِحَمْدِهِ","لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ","اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ","أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ"].contains(v) { restoreNote = "invalidBackup"; return }
        if let targetRaw = values["tasbeehTarget"], let target = Int(targetRaw), target > 0,
           let countRaw = values["tasbeeh"], let count = Int(countRaw), count > target { restoreNote = "invalidBackup"; return }
        guard values.count >= 3 else { restoreNote = "invalidBackup"; return }
        // التطبيق بعد نجاح التحقق كله.
        if let v = values["bookmarks"] { bookmarksRaw = v }
        if let v = values["last"] {
            let xy = v.split(separator: ":").compactMap { Int($0) }
            if xy.count == 2 { lastSurah = xy[0]; lastAyah = xy[1] }
        }
        if let v = values["adhkar"] { dhikrCountsRaw = v }
        if let v = values["adhkarDay"] { UserDefaults.standard.set(v, forKey: "adhkarDay") }
        if let v = intIn("tasbeeh", 0...100_000) { tasbeehCount = v }
        if let v = intIn("salawat", 0...1_000_000) { salawatCount = v }
        if let v = values["city"] { cityName = v }
        if let v = values["language"] { language = v }
        if let v = values["font"] { fontFamily = v }
        if let v = values["name"] { appleName = v }
        if let v = values["method"] { methodRaw = v }
        if let v = boolVal("methodManual") { methodManual = v } else if values["method"] != nil { methodManual = true }
        if let v = values["tasbeehTarget"], let n = Int(v) { UserDefaults.standard.set(n, forKey: "tasbeehTarget") }
        if let v = values["tasbeehPhrase"] { UserDefaults.standard.set(v, forKey: "tasbeehPhrase") }
        if let v = intIn("tasbeehRounds", 0...100_000) { UserDefaults.standard.set(v, forKey: "tasbeehRounds") }
        if let v = values["madhab"] { madhabRaw = v }
        if let v = values["appearance"] { appearance = v }
        if let v = intIn("alarmAdvance", 0...60) { alarmAdvance = v }
        if let v = boolVal("alarmSound") { alarmSound = v }
        if let v = boolVal("notificationsOn") { notificationsOn = v }
        if let v = boolVal("salawatOn") { salawatOn = v }
        if let v = boolVal("salawatReminder") { salawatReminder = v }
        if let v = values["disabledPrayers"] { disabledPrayers = v }
        if let v = intIn("minuteAdjustment", -10...10) { minuteAdjustment = v }
        if let v = intIn("fontSize", 18...40) { fontSize = Double(v) }
        if let v = boolVal("haptics") { hapticsOn = v }
        if let v = values["interfaceStyle"] { interfaceStyle = v }
        if let v = values["homeOrder"] { UserDefaults.standard.set(v, forKey: "homeOrder") }
        resetAdhkarIfNewDay() // عدّادات يوم قديم لا تُحسب اليوم
        restoreNote = "restored"
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                if settings.authorizationStatus == .denied {
                    notificationsOn = false; salawatReminder = false; notifDenied = true
                }
                scheduleNotifications()
            }
        }
    }

    var fontsPage: some View {
        Form {
            Section(L10n.t("fonts")) {
                Picker(L10n.t("quranFont"), selection: $fontFamily) {
                    Text(L10n.t("classicNaskh")).tag("serif")
                    if sakinaFontAvailable("geeza") { Text("Geeza Pro • جيزة").tag("geeza") }
                    if sakinaFontAvailable("damascus") { Text("Damascus • دمشق").tag("damascus") }
                    if sakinaFontAvailable("baghdad") { Text("Baghdad • بغداد").tag("baghdad") }
                    if sakinaFontAvailable("alnile") { Text("Al Nile • النيل").tag("alnile") }
                    if sakinaFontAvailable("decotype") { Text("Decotype Naskh • نسخ ديكو").tag("decotype") }
                    if sakinaFontAvailable("diwankufi") { Text("Diwan Kufi • كوفي ديواني").tag("diwankufi") }
                    if sakinaFontAvailable("farah") { Text("Farah • فرح").tag("farah") }
                    if sakinaFontAvailable("mishafi") { Text("Mishafi • مصحفي").tag("mishafi") }
                    if sakinaFontAvailable("nadeem") { Text("Nadeem • نديم").tag("nadeem") }
                    if sakinaFontAvailable("sana") { Text("Sana • سنا").tag("sana") }
                    Text("Rounded • \(L10n.t("roundedFont"))").tag("rounded")
                }
                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ").font(previewFont)
                Text(L10n.t("fontNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }.listRowBackground(SakinaTheme.card(scheme))
            Section(L10n.t("reading")) {
                VStack(alignment: .leading) {
                    Text("\(L10n.t("fontSize")): \(localizedNumber(Int(fontSize)))")
                    Slider(value: $fontSize, in: 18...40, step: 1).tint(SakinaTheme.accentText(scheme))
                }
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("fonts"))
    }
    var languagePage: some View {
        Form {
            Section(L10n.t("language")) {
                Picker(L10n.t("language"), selection: $language) {
                    Text("العربية").tag("ar"); Text("English").tag("en"); Text("Türkçe").tag("tr")
                    Text("Français").tag("fr"); Text("اردو").tag("ur"); Text("Bahasa Indonesia").tag("id"); Text("Bahasa Melayu").tag("ms")
                }.pickerStyle(.inline)
                Text(L10n.t("langNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("language"))
    }
    var alarmPage: some View {
        Form {
            Section(L10n.t("alarm")) {
                Toggle(L10n.t("prayerAlerts"), isOn: $notificationsOn)
                    .onChange(of: notificationsOn) { _, on in
                        if on { requestAndSchedule(source: "prayer") }
                        else {
                            // إيقاف تنبيهات الصلاة فقط؛ تذكير الصلاة على النبي يبقى.
                            scheduleNotifications()
                            notificationNote = "notifOff"
                        }
                    }
                Picker(L10n.t("alertBefore"), selection: $alarmAdvance) {
                    Text(L10n.t("atTime")).tag(0)
                    ForEach([5,10,15,30,45,60], id: \.self) { m in
                        Text("\(localizedNumber(m)) \(L10n.t("minBefore"))").tag(m)
                    }
                }.onChange(of: alarmAdvance) { _, _ in scheduleNotifications() }
                Toggle(L10n.t("alertSound"), isOn: $alarmSound)
                    .onChange(of: alarmSound) { _, _ in scheduleNotifications() }
                prayerAlertToggles
                Text(L10n.t("notifRenewNote").replacingOccurrences(of: "12", with: localizedNumber(salawatReminder ? 10 : 12))).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                if !notificationNote.isEmpty { Text(L10n.t(notificationNote)).font(sakinaAppFont(12)).foregroundStyle(.secondary) }
                if notifDenied {
                    Button(L10n.t("openSettings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }.frame(minHeight: 44)
                }
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("alarm")).onAppear { refreshNotifDenied() }
    }
    var storagePage: some View {
        Form {
            Section(L10n.t("storage")) {
                LabeledContent(L10n.t("internalData"), value: docsSize)
                LabeledContent(L10n.t("cache"), value: cacheSize)
                Button(L10n.t("clearCache")) { confirmClearCache = true }
                Button(L10n.t("resetAppData"), role: .destructive) { confirmResetData = true }
                if !storageNote.isEmpty { Text(L10n.t(storageNote)).font(sakinaAppFont(12)).foregroundStyle(.secondary) }
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("storage")).onAppear { refreshStorage() }
        .confirmationDialog(L10n.t("clearCacheConfirm"), isPresented: $confirmClearCache) {
            Button(L10n.t("clearCache"), role: .destructive) { clearCache() }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
        .confirmationDialog(L10n.t("resetAppData"), isPresented: $confirmResetData) {
            Button(L10n.t("resetAppData"), role: .destructive) { resetAppData() }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
    }
    var salawatPage: some View {
        Form {
            Section(L10n.t("salawat")) {
                Toggle(L10n.t("showSalawat"), isOn: $salawatOn)
                Toggle(L10n.t("salawatReminder"), isOn: $salawatReminder)
                    .onChange(of: salawatReminder) { _, on in
                        if on { requestAndSchedule(source: "salawat") } else { scheduleNotifications() }
                    }
                Text(L10n.t("salawatNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                if notifDenied {
                    Text(L10n.t("notifDenied")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                    Button(L10n.t("openSettings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }.frame(minHeight: 44)
                }
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("salawat")).onAppear { refreshNotifDenied() }
    }
    var appearancePage: some View {
        Form {
            Section(L10n.t("appearance")) {
                Picker(L10n.t("mode"), selection: $appearance) {
                    Text(L10n.t("systemMode")).tag("system")
                    Text(L10n.t("light")).tag("light")
                    Text(L10n.t("dark")).tag("dark")
                }.pickerStyle(.inline)
                Toggle(L10n.t("haptics"), isOn: $hapticsOn)
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("appearance"))
    }
    var locationPage: some View {
        Form {
            Section(L10n.t("prayerTimesTitle")) {
                Picker(L10n.t("city"), selection: $cityName) {
                    ForEach(SakinaCity.all) { Text($0.displayName).tag($0.name) }
                }
                .onChange(of: cityName) { _, new in
                    // لا نصفّر طريقة اختارها المستخدم يدويًا عند تغيير المدينة.
                    if !methodManual { methodRaw = SakinaCity.named(new).method }
                    scheduleNotifications()
                }
                Button {
                    locManager.startLocationOnly()
                } label: {
                    Label(L10n.t("nearestCity"), systemImage: "location.fill")
                }
                .onChange(of: locManager.locationStamp) { _, _ in
                    guard let c = locManager.coordinate else { return }
                    locManager.stop()
                    let here = CLLocation(latitude: c.latitude, longitude: c.longitude)
                    if let nearest = SakinaCity.all.min(by: {
                        here.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lon))
                            < here.distance(from: CLLocation(latitude: $1.lat, longitude: $1.lon))
                    }) {
                        // لا اختيار صامت: نعرض المدينة والمسافة وننتظر تأكيد المستخدم.
                        pendingDistanceKm = Int((here.distance(from: CLLocation(latitude: nearest.lat, longitude: nearest.lon)) / 1000).rounded())
                        pendingNearest = nearest
                    }
                }
                if locManager.denied {
                    Text(L10n.t("locationDenied")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                    Button(L10n.t("openSettings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }.frame(minHeight: 44)
                }
                Picker(L10n.t("method"), selection: $methodRaw) {
                    ForEach(CalculationMethod.allCases) { Text(L10n.t("method_\($0.rawValue)")).tag($0.rawValue) }
                }
                .onChange(of: methodRaw) { _, _ in methodManual = true; scheduleNotifications() }
                Picker(L10n.t("madhab"), selection: $madhabRaw) {
                    ForEach(AsrMadhab.allCases) { Text(L10n.t("madhab_\($0.rawValue)")).tag($0.rawValue) }
                }
                .onChange(of: madhabRaw) { _, _ in scheduleNotifications() }
                Stepper("\(L10n.t("manualAdjust")): \(minuteAdjustment > 0 ? "+" : "")\(localizedNumber(minuteAdjustment))",
                        value: $minuteAdjustment, in: -10...10)
                .onChange(of: minuteAdjustment) { _, _ in scheduleNotifications() }
            }.listRowBackground(SakinaTheme.card(scheme))
        }.scrollContentBackground(.hidden).background(SakinaTheme.bg(scheme)).font(sakinaAppFont(17)).navigationTitle(L10n.t("locationCity"))
        .onDisappear { locManager.stop() }
        .alert(L10n.t("nearestConfirm"), isPresented: Binding(
            get: { pendingNearest != nil },
            set: { if !$0 { pendingNearest = nil } })) {
            Button(L10n.t("useCity")) {
                if let city = pendingNearest { cityName = city.name }
                pendingNearest = nil
            }
            Button(L10n.t("cancel"), role: .cancel) { pendingNearest = nil }
        } message: {
            if let city = pendingNearest {
                Text("\(city.displayName) • \(L10n.t("awayKm")) \(localizedNumber(pendingDistanceKm)) \(L10n.t("km"))")
            }
        }
    }
    var aboutPage: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    Image("SakinaIcon").resizable().scaledToFill()
                        .frame(width: 96, height: 96)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                    Text("سكينة").font(sakinaAppFont(34,.bold))
                    Text(L10n.t("aboutTagline")).foregroundStyle(.secondary)
                    Text(version).font(sakinaAppFont(12,.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 5)
                        .background(SakinaTheme.emerald).clipShape(Capsule())
                }
                .padding(24).frame(maxWidth: .infinity)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
                VStack(alignment: .leading, spacing: 12) {
                    Label(L10n.t("surahs114"), systemImage: "book.closed.fill")
                    Label(L10n.t("prayerTimesTitle"), systemImage: "clock.fill")
                    Label(L10n.t("adhkar"), systemImage: "sparkles")
                    Text(L10n.t("aboutDesc")).font(sakinaAppFont(15)).foregroundStyle(.secondary)
                }
                .padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                    .font(sakinaAppFont(17,.semibold)).foregroundStyle(SakinaTheme.goldText(scheme))
                    .padding().frame(maxWidth: .infinity)
                    .background(SakinaTheme.gold.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.gold, lineWidth: 1))
            }
            .padding().frame(maxWidth: 700)
        }
        .background(SakinaTheme.bg(scheme))
        .navigationTitle(L10n.t("aboutSakina"))
    }

    func refreshNotifDenied() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async { notifDenied = settings.authorizationStatus == .denied }
        }
    }
    func requestAndSchedule(source: String) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    notifDenied = false
                    scheduleNotifications()
                    notificationNote = "notifOn"
                } else {
                    // يُطفأ المفتاح الذي طلب الإذن فقط، وتُعاد الجدولة حتى
                    // يطابق الواقعُ الواجهةَ (لا تنبيهات مجدولة بمفتاح مقفول).
                    notifDenied = true
                    if source == "prayer" { notificationsOn = false } else { salawatReminder = false }
                    notificationNote = "notifDenied"
                    DispatchQueue.main.async { scheduleNotifications() }
                }
            }
        }
    }

    func scheduleNotifications() { scheduleSakinaNotifications() }

    func dirBytes(_ url: URL?, excluding excluded: URL? = nil) -> Int64 {
        guard let url, let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) else { return 0 }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            if let excluded, file.path.hasPrefix(excluded.path) { continue }
            total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }
    func refreshStorage() {
        DispatchQueue.global(qos: .utility).async {
            let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            let lib = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
            // المكتبة بدون الكاش حتى لا يُحسب مرتين، والمجموع رقم واحد.
            let internalBytes = dirBytes(docs) + dirBytes(lib, excluding: caches)
            let cacheBytes = dirBytes(caches)
            DispatchQueue.main.async {
                let fmt = ByteCountFormatter()
                fmt.countStyle = .file
                // ByteCountFormatter يتبع لغة الجهاز؛ نعرض الحجم بأرقام لغة التطبيق.
                _ = fmt
                fmt.allowedUnits = [.useKB, .useMB]
                func human(_ bytes: Int64) -> String {
                    if bytes < 1024 { return "\(localizedNumber(Int(bytes))) B" }
                    if bytes < 1024*1024 { return "\(localizedNumber(Int(bytes/1024))) KB" }
                    return "\(localizedNumber(Int(bytes/(1024*1024)))) MB"
                }
                docsSize = human(internalBytes)
                cacheSize = human(cacheBytes)
            }
        }
    }
    func resetAppData() {
        let d = UserDefaults.standard
        for key in ["ayahBookmarks","lastSurah","lastAyah","dhikrCounts","tasbeehCount","tasbeehRounds","tasbeehTotal","salawatCount","appleUserID","appleName"] {
            d.removeObject(forKey: key)
        }
        bookmarksRaw = ""; lastSurah = 0; lastAyah = 0; dhikrCountsRaw = ""
        tasbeehCount = 0; salawatCount = 0; appleUserID = ""; appleName = ""
        storageNote = "cacheCleared"
        refreshStorage()
    }
    func clearCache() {
        if let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first,
           let items = try? FileManager.default.contentsOfDirectory(at: caches, includingPropertiesForKeys: nil) {
            for item in items { try? FileManager.default.removeItem(at: item) }
        }
        URLCache.shared.removeAllCachedResponses()
        storageNote = "cacheCleared"
        refreshStorage()
    }
}
