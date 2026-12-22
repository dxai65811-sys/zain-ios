import Foundation
import SwiftUI

enum LamsaKeys {
    static let customText = "lamsa.customText"
    static let customColor = "lamsa.customColor"
    static let customBG = "lamsa.customBG"
    static let quoteIndex = "lamsa.quoteIndex"
    static let countdownTitle = "lamsa.countdownTitle"
    static let countdownDate = "lamsa.countdownDate"
    static let batteryLevel = "lamsa.batteryLevel"
    static let photoData = "lamsa.photoData"
    static let accentHex = "lamsa.accentHex"
    static let tasbeehCount = "lamsa.tasbeehCount"
}

enum LamsaContent {
    static let quotes: [(String, String)] = [
        ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", "الشرح ٦"),
        ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", "الرعد ٢٨"),
        ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", "طه ١١٤"),
        ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", "البقرة ١٥٣"),
        ("خيرُ الكلامِ ما قلَّ ودلّ", "حكمة"),
        ("الوقتُ كالسيفِ إن لم تقطعْه قطعك", "حكمة"),
        ("سبحان الله وبحمده", "ذكر اليوم"),
        ("اللهم صلِّ وسلِّم على نبينا محمد ﷺ", "الصلاة على النبي"),
        ("﴿فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ﴾", "البقرة ١٨٦"),
        ("من جدَّ وجد، ومن زرع حصد", "حكمة")
    ]
    static func quote(at index: Int) -> (String, String) {
        quotes[((index % quotes.count) + quotes.count) % quotes.count]
    }
    static func hijriString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: date) + " هـ"
    }
    static func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_EG")
        f.dateFormat = "h:mm"
        return f.string(from: date)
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
