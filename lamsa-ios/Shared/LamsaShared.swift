import Foundation
import SwiftUI

enum LamsaKeys {
    static let customText = "lamsa.customText"
    static let customColor = "lamsa.customColor"
    static let customBG = "lamsa.customBG"
    static let customFont = "lamsa.customFont"
    static let customSize = "lamsa.customSize"
    static let quoteIndex = "lamsa.quoteIndex"
    static let countdownTitle = "lamsa.countdownTitle"
    static let countdownDate = "lamsa.countdownDate"
    static let batteryLevel = "lamsa.batteryLevel"
    static let batteryCharging = "lamsa.batteryCharging"
    static let photoData = "lamsa.photoData"
    static let accentHex = "lamsa.accentHex"
    static let themeBG1 = "lamsa.themeBG1"
    static let themeBG2 = "lamsa.themeBG2"
    static let fontStyle = "lamsa.fontStyle"
    static let tasbeehCount = "lamsa.tasbeehCount"
    static let tasbeehDhikr = "lamsa.tasbeehDhikr"
}

/// منسقات محفوظة مرة واحدة (إنشاء DateFormatter كل رسمة كان يثقل السكرول).
enum LamsaFmt {
    static let hijri: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "d MMMM yyyy"
        return f
    }()
    static let time: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_EG")
        f.dateFormat = "h:mm"
        return f
    }()
    static let clock: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm"
        return f
    }()
    static let dayName: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "EEEE"
        return f
    }()
    static let dayShort: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "EEE"
        return f
    }()
    static let fullDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "EEEE d MMMM yyyy"
        return f
    }()
    static let monthYear: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "MMMM yyyy"
        return f
    }()
    static let monthName: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "MMMM"
        return f
    }()
}

enum LamsaContent {
    static let quotes: [(String, String)] = [
        ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", "الشرح ٦"),
        ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", "الرعد ٢٨"),
        ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", "طه ١١٤"),
        ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", "البقرة ١٥٣"),
        ("﴿فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ﴾", "البقرة ١٨٦"),
        ("﴿وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا﴾", "الطلاق ٢"),
        ("﴿إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ﴾", "الأحزاب ٥٦"),
        ("﴿رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً﴾", "البقرة ٢٠١"),
        ("﴿وَقُلِ اعْمَلُوا فَسَيَرَى اللَّهُ عَمَلَكُمْ﴾", "التوبة ١٠٥"),
        ("﴿إِنَّ رَحْمَتَ اللَّهِ قَرِيبٌ مِّنَ الْمُحْسِنِينَ﴾", "الأعراف ٥٦"),
        ("﴿لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا﴾", "البقرة ٢٨٦"),
        ("﴿وَهُوَ مَعَكُمْ أَيْنَ مَا كُنتُمْ﴾", "الحديد ٤"),
        ("خيرُ الكلامِ ما قلَّ ودلّ", "حكمة"),
        ("الوقتُ كالسيفِ إن لم تقطعْه قطعك", "حكمة"),
        ("من جدَّ وجد، ومن زرع حصد", "حكمة"),
        ("العلمُ في الصِّغَرِ كالنقشِ على الحجر", "حكمة"),
        ("الصبرُ مفتاحُ الفرج", "حكمة"),
        ("خيرُ جليسٍ في الزمانِ كتاب", "حكمة"),
        ("سبحان الله وبحمده", "ذكر اليوم"),
        ("اللهم صلِّ وسلِّم على نبينا محمد ﷺ", "الصلاة على النبي"),
        ("لا إله إلا الله وحده لا شريك له", "ذكر اليوم"),
        ("أستغفر الله العظيم وأتوب إليه", "ذكر اليوم"),
        ("حسبنا الله ونعم الوكيل", "ذكر اليوم"),
        ("لا حول ولا قوة إلا بالله", "ذكر اليوم"),
        ("«إنما الأعمال بالنيات»", "حديث"),
        ("«خيركم من تعلّم القرآن وعلّمه»", "حديث"),
        ("«المسلم من سلم المسلمون من لسانه ويده»", "حديث"),
        ("«الدين النصيحة»", "حديث"),
        ("«من غدا إلى المسجد أو راح أعدّ الله له في الجنة نزلًا»", "حديث"),
        ("«أحب الأعمال إلى الله أدومها وإن قلّ»", "حديث")
    ]
    static let adhkar = ["سبحان الله", "الحمد لله", "الله أكبر",
                         "لا إله إلا الله", "أستغفر الله", "سبحان الله وبحمده"]
    static func quote(at index: Int) -> (String, String) {
        quotes[((index % quotes.count) + quotes.count) % quotes.count]
    }
    static func hijriString(_ date: Date) -> String {
        LamsaFmt.hijri.string(from: date) + " هـ"
    }
    static func timeString(_ date: Date) -> String {
        LamsaFmt.time.string(from: date)
    }
    static func nextPrayer(at now: Date) -> (name: String, date: Date, city: String) {
        let loc = SharedStore.savedLocation
        let calc = PrayerCalculator(latitude: loc.latitude, longitude: loc.longitude,
                                    method: SharedStore.savedMethod, madhab: SharedStore.savedMadhab)
        let r = calc.nextAndPrevious(at: now)
        return (r.next.0.name, r.next.1, loc.cityName)
    }
    static func todayPrayers(at now: Date) -> [(String, Date)] {
        let loc = SharedStore.savedLocation
        let calc = PrayerCalculator(latitude: loc.latitude, longitude: loc.longitude,
                                    method: SharedStore.savedMethod, madhab: SharedStore.savedMadhab)
        let t = calc.times(on: now)
        return Prayer.allCases.filter { $0 != .sunrise }.map { ($0.name, t.time(for: $0)) }
    }
    /// طور القمر الحقيقي من دورة قمرية معروفة (محاق ٦ يناير ٢٠٠٠).
    static func moonPhase(at date: Date) -> (fraction: Double, illumination: Double, name: String) {
        let synodic = 29.530588853
        let known = Date(timeIntervalSince1970: 947182440) // 2000-01-06 18:14 UTC
        var age = date.timeIntervalSince(known) / 86400
        age = age.truncatingRemainder(dividingBy: synodic)
        if age < 0 { age += synodic }
        let fraction = age / synodic
        let illumination = (1 - cos(2 * Double.pi * fraction)) / 2
        let name: String
        switch fraction {
        case ..<0.03, 0.97...: name = "محاق"
        case ..<0.22: name = "هلال متزايد"
        case ..<0.28: name = "تربيع أول"
        case ..<0.47: name = "أحدب متزايد"
        case ..<0.53: name = "بدر"
        case ..<0.72: name = "أحدب متناقص"
        case ..<0.78: name = "تربيع أخير"
        default: name = "هلال متناقص"
        }
        return (fraction, illumination, name)
    }
    /// مساحة الجهاز الحقيقية (جيجا).
    static func storageInfo() -> (usedGB: Double, totalGB: Double)? {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = attrs[.systemSize] as? NSNumber,
              let free = attrs[.systemFreeSize] as? NSNumber else { return nil }
        let gb = 1_000_000_000.0
        return ((total.doubleValue - free.doubleValue) / gb, total.doubleValue / gb)
    }
    static func fontDesign(_ style: String) -> Font.Design {
        switch style {
        case "rounded": return .rounded
        case "default": return .default
        case "mono": return .monospaced
        default: return .serif // naskh
        }
    }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r = Double((v >> 16) & 0xFF) / 255
        let g = Double((v >> 8) & 0xFF) / 255
        let b = Double(v & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
