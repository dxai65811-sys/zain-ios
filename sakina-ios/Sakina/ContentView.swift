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
    /// الآيات بعد فصل البسملة عن الآية الأولى (عدا الفاتحة والتوبة).
    var displayAyahs: [String] {
        guard n != 1, n != 9, let first = ayahs.first else { return ayahs }
        let basmala = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        if first.hasPrefix(basmala) {
            let rest = String(first.dropFirst(basmala.count)).trimmingCharacters(in: .whitespaces)
            if !rest.isEmpty { return [rest] + Array(ayahs.dropFirst()) }
        }
        return ayahs
    }
    var showsBasmala: Bool { n != 1 && n != 9 }
}

func normalizeArabic(_ s: String) -> String {
    var out = ""
    for scalar in s.unicodeScalars {
        let v = scalar.value
        if (0x064B...0x065F).contains(v) || v == 0x0670 || (0x06D6...0x06ED).contains(v) || v == 0x0640 { continue }
        switch scalar {
        case "أ", "إ", "آ", "ٱ": out += "ا"
        case "ة": out += "ه"
        case "ى": out += "ي"
        case "ؤ": out += "و"
        case "ئ": out += "ي"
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
    init() {
        DispatchQueue.global(qos: .userInitiated).async {
            var decoded: [Surah]? = nil
            if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
               let data = try? Data(contentsOf: url) {
                decoded = try? JSONDecoder().decode([Surah].self, from: data)
            }
            var normA: [Int:[String]] = [:]; var normN: [Int:String] = [:]
            if let decoded { for surah in decoded { normA[surah.n]=surah.displayAyahs.map(normalizeArabic); normN[surah.n]=normalizeArabic(surah.name) } }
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
    let name: String; let nameEn: String; let lat: Double; let lon: Double; let tz: String; let method: String
    var displayName: String { (L10n.lang=="ar"||L10n.lang=="ur") ? name : nameEn }
    var id: String { name }
    static let all: [SakinaCity] = [
        SakinaCity(name: "القاهرة", nameEn: "Cairo", lat: 30.0444, lon: 31.2357, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الجيزة", nameEn: "Giza", lat: 30.0131, lon: 31.2089, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الإسكندرية", nameEn: "Alexandria", lat: 31.2001, lon: 29.9187, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "المنصورة", nameEn: "Mansoura", lat: 31.0409, lon: 31.3785, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "طنطا", nameEn: "Tanta", lat: 30.7865, lon: 31.0004, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسيوط", nameEn: "Assiut", lat: 27.1809, lon: 31.1837, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الأقصر", nameEn: "Luxor", lat: 25.6872, lon: 32.6396, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسوان", nameEn: "Aswan", lat: 24.0889, lon: 32.8998, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "مكة المكرمة", nameEn: "Makkah", lat: 21.4225, lon: 39.8262, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "المدينة المنورة", nameEn: "Madinah", lat: 24.4672, lon: 39.6111, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "الرياض", nameEn: "Riyadh", lat: 24.7136, lon: 46.6753, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "جدة", nameEn: "Jeddah", lat: 21.4858, lon: 39.1925, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "دبي", nameEn: "Dubai", lat: 25.2048, lon: 55.2708, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "أبوظبي", nameEn: "Abu Dhabi", lat: 24.4539, lon: 54.3773, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "الكويت", nameEn: "Kuwait City", lat: 29.3759, lon: 47.9774, tz: "Asia/Kuwait", method: "kuwait"),
        SakinaCity(name: "الدوحة", nameEn: "Doha", lat: 25.2854, lon: 51.5310, tz: "Asia/Qatar", method: "qatar"),
        SakinaCity(name: "عمّان", nameEn: "Amman", lat: 31.9454, lon: 35.9284, tz: "Asia/Amman", method: "muslimWorldLeague"),
        SakinaCity(name: "القدس", nameEn: "Jerusalem", lat: 31.7683, lon: 35.2137, tz: "Asia/Jerusalem", method: "muslimWorldLeague"),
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
        scheme == .dark ? Color(red: 0.04, green: 0.07, blue: 0.06) : Color(red: 0.98, green: 0.96, blue: 0.90)
    }
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.09, green: 0.13, blue: 0.11) : Color.white
    }
}

func prayerName(_ p: Prayer) -> String { L10n.t(p.rawValue) }
func haptic(_ enabled: Bool) {
    if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}

func sakinaAppFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    switch UserDefaults.standard.string(forKey: "fontFamily") ?? "serif" {
    case "geeza": return .custom("GeezaPro", size: size).weight(weight)
    case "damascus": return .custom("Damascus", size: size).weight(weight)
    case "baghdad": return .custom("Baghdad", size: size).weight(weight)
    case "alnile": return .custom("AlNile", size: size).weight(weight)
    case "decotype": return .custom("DecotypeNaskh", size: size).weight(weight)
    case "diwankufi": return .custom("DiwanKufi", size: size).weight(weight)
    case "farah": return .custom("Farah", size: size).weight(weight)
    case "mishafi": return .custom("Mishafi", size: size).weight(weight)
    case "nadeem": return .custom("Nadeem", size: size).weight(weight)
    case "sana": return .custom("Sana", size: size).weight(weight)
    case "rounded": return .system(size: size, weight: weight, design: .rounded)
    default: return .system(size: size, weight: weight, design: .serif)
    }
}

func scheduleSakinaNotifications() {
    let d = UserDefaults.standard
    guard d.bool(forKey: "notificationsOn") else { return }
    let city = SakinaCity.named(d.string(forKey: "cityName") ?? "القاهرة")
    var calc = PrayerCalculator(latitude: city.lat, longitude: city.lon,
        method: CalculationMethod(rawValue: d.string(forKey: "method") ?? city.method) ?? .egyptian,
        madhab: AsrMadhab(rawValue: d.string(forKey: "madhab") ?? "standard") ?? .standard)
    let cityTZ = TimeZone(identifier: city.tz) ?? .current
    calc.timeZone = cityTZ
    let advance = d.integer(forKey: "alarmAdvance")
    let sound = d.object(forKey: "alarmSound") as? Bool ?? true
    let disabled = Set((d.string(forKey: "disabledPrayers") ?? "").split(separator: ",").map(String.init))
    let center = UNUserNotificationCenter.current()
    center.getPendingNotificationRequests { requests in
        let ids = requests.map(\.identifier).filter { $0.hasPrefix("sakina-prayer-") }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        var cal = Calendar.current; cal.timeZone = cityTZ
        var scheduled = 0
        for dayOffset in 0..<14 {
            guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
            for entry in calc.times(on: day).ordered where entry.prayer.isPrayer && !disabled.contains(entry.prayer.rawValue) {
                let fire = entry.time.addingTimeInterval(TimeInterval(-advance * 60))
                guard fire > Date(), scheduled < 60 else { continue }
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
    // تذكير الصلاة على النبي كل ساعة إن فُعّل
    center.removePendingNotificationRequests(withIdentifiers: ["sakina-salawat"])
    if d.bool(forKey: "salawatReminder") {
        let c = UNMutableNotificationContent()
        c.title = L10n.t("salawat"); c.body = "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ"; c.sound = .default
        center.add(UNNotificationRequest(identifier: "sakina-salawat", content: c,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: true)))
    }
}

// MARK: - اللغات
enum L10n {
    static var lang: String { UserDefaults.standard.string(forKey: "language") ?? "ar" }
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
        "qiblaFrom":["ar":"اتجاه القبلة من","en":"Qibla direction from","tr":"Kıble yönü:","fr":"Direction de la Qibla depuis","ur":"قبلہ کی سمت","id":"Arah kiblat dari","ms":"Arah kiblat dari"],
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
        "doneReset":["ar":"تم ✓ اضغط للتصفير","en":"Done ✓ tap to reset","tr":"Bitti ✓ sıfırlamak için dokun","fr":"Terminé ✓ touchez pour réinitialiser","ur":"مکمل ✓ ری سیٹ کے لیے دبائیں","id":"Selesai ✓ ketuk untuk reset","ms":"Selesai ✓ ketik untuk reset"],
        "resetSection":["ar":"تصفير عدّادات هذا القسم","en":"Reset this section counters","tr":"Bu bölümün sayaçlarını sıfırla","fr":"Réinitialiser cette section","ur":"اس حصے کے کاؤنٹر ری سیٹ کریں","id":"Reset penghitung bagian ini","ms":"Reset pembilang bahagian ini"],
        "reset":["ar":"تصفير","en":"Reset","tr":"Sıfırla","fr":"Réinitialiser","ur":"ری سیٹ","id":"Reset","ms":"Reset"],
        "of":["ar":"من","en":"of","tr":"/","fr":"sur","ur":"از","id":"dari","ms":"daripada"],
        "target":["ar":"الهدف","en":"Target","tr":"Hedef","fr":"Objectif","ur":"ہدف","id":"Target","ms":"Sasaran"],
        "dhikr":["ar":"الذكر","en":"Dhikr","tr":"Zikir","fr":"Dhikr","ur":"ذکر","id":"Zikir","ms":"Zikir"],
        "salawat":["ar":"الصلاة على النبي ﷺ","en":"Salawat upon the Prophet ﷺ","tr":"Peygamber'e Salavat ﷺ","fr":"Prière sur le Prophète ﷺ","ur":"نبی ﷺ پر درود","id":"Salawat kepada Nabi ﷺ","ms":"Selawat ke atas Nabi ﷺ"],
        "mode":["ar":"الوضع","en":"Mode","tr":"Mod","fr":"Mode","ur":"موڈ","id":"Mode","ms":"Mod"],
        "systemMode":["ar":"حسب الجهاز","en":"System","tr":"Sistem","fr":"Système","ur":"سسٹم","id":"Sistem","ms":"Sistem"],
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
        "perkSync":["ar":"حفظ العلامات المرجعية وآخر قراءة على حسابك","en":"Save bookmarks and last reading to your account","tr":"Yer imleri ve son okumayı hesabınıza kaydedin","fr":"Enregistrer signets et dernière lecture","ur":"بک مارکس اور آخری تلاوت محفوظ کریں","id":"Simpan markah dan bacaan terakhir","ms":"Simpan penanda dan bacaan terakhir"],
        "perkStats":["ar":"إحصائيات الأذكار والسبحة","en":"Adhkar and tasbeeh statistics","tr":"Zikir ve tesbih istatistikleri","fr":"Statistiques des invocations","ur":"اذکار کے اعداد و شمار","id":"Statistik zikir dan tasbih","ms":"Statistik zikir dan tasbih"],
        "perkEarly":["ar":"مميزات جديدة قبل الجميع","en":"New features before everyone","tr":"Yeni özellikler herkesten önce","fr":"Nouveautés en avant-première","ur":"نئی سہولتیں سب سے پہلے","id":"Fitur baru lebih dulu","ms":"Ciri baharu lebih awal"],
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
        "method_egyptian":["ar":"الهيئة المصرية","en":"Egyptian Authority","tr":"Mısır","fr":"Autorité égyptienne","ur":"مصری اتھارٹی","id":"Otoritas Mesir","ms":"Pihak Berkuasa Mesir"],
        "method_ummAlQura":["ar":"أم القرى","en":"Umm al-Qura","tr":"Ümmülkura","fr":"Oumm al-Qoura","ur":"ام القریٰ","id":"Ummul Qura","ms":"Ummul Qura"],
        "method_muslimWorldLeague":["ar":"رابطة العالم الإسلامي","en":"Muslim World League","tr":"Dünya İslam Birliği","fr":"Ligue islamique mondiale","ur":"رابطہ عالم اسلامی","id":"Liga Muslim Dunia","ms":"Liga Muslim Sedunia"],
        "method_isna":["ar":"أمريكا الشمالية ISNA","en":"ISNA North America","tr":"ISNA Kuzey Amerika","fr":"ISNA Amérique du Nord","ur":"ISNA شمالی امریکہ","id":"ISNA Amerika Utara","ms":"ISNA Amerika Utara"],
        "method_karachi":["ar":"كراتشي","en":"Karachi","tr":"Karaçi","fr":"Karachi","ur":"کراچی","id":"Karachi","ms":"Karachi"],
        "method_dubai":["ar":"دبي","en":"Dubai","tr":"Dubai","fr":"Dubaï","ur":"دبئی","id":"Dubai","ms":"Dubai"],
        "method_kuwait":["ar":"الكويت","en":"Kuwait","tr":"Kuveyt","fr":"Koweït","ur":"کویت","id":"Kuwait","ms":"Kuwait"],
        "method_qatar":["ar":"قطر","en":"Qatar","tr":"Katar","fr":"Qatar","ur":"قطر","id":"Qatar","ms":"Qatar"],
        "madhab_standard":["ar":"الجمهور (شافعي/مالكي/حنبلي)","en":"Standard (Shafi'i/Maliki/Hanbali)","tr":"Standart","fr":"Standard","ur":"جمہور","id":"Standar","ms":"Standard"],
        "madhab_hanafi":["ar":"حنفي","en":"Hanafi","tr":"Hanefi","fr":"Hanafite","ur":"حنفی","id":"Hanafi","ms":"Hanafi"],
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
    @State private var showIntro = true
    var body: some View {
        ZStack {
            TabView {
                PrayerView().tabItem { Label(L10n.t("prayerTimes"), systemImage: "clock.fill") }
                MushafView().tabItem { Label(L10n.t("mushaf"), systemImage: "book.closed.fill") }
                AdhkarView().tabItem { Label(L10n.t("adhkar"), systemImage: "sparkles") }
                SettingsView().tabItem { Label(L10n.t("settings"), systemImage: "gearshape.fill") }
            }
            .tint(SakinaTheme.emerald)
            .font(sakinaAppFont(17))
            if showIntro {
                IntroView { withAnimation { showIntro = false } }
                    .transition(.opacity)
            }
        }
        .environmentObject(store)
        .onAppear { scheduleSakinaNotifications() }
        .environment(\.layoutDirection, (language=="ar"||language=="ur") ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
    }
}

struct MihrabShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.38))
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                      control1: CGPoint(x: rect.minX, y: rect.minY + h * 0.14),
                      control2: CGPoint(x: rect.minX + w * 0.22, y: rect.minY + h * 0.10))
        path.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.38),
                      control1: CGPoint(x: rect.maxX - w * 0.22, y: rect.minY + h * 0.10),
                      control2: CGPoint(x: rect.maxX, y: rect.minY + h * 0.14))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct IntroView: View {
    let done: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var finished = false
    @State private var ringTrim: CGFloat = 0
    @State private var crescentIn = false
    @State private var textIn = false
    @State private var progress: CGFloat = 0

    private var isDark: Bool { scheme == .dark }
    private var bgTop: Color { isDark ? Color(red: 0.02, green: 0.10, blue: 0.08) : Color(red: 0.99, green: 0.97, blue: 0.91) }
    private var bgBottom: Color { isDark ? Color(red: 0.01, green: 0.04, blue: 0.03) : Color(red: 0.93, green: 0.89, blue: 0.76) }
    private var titleColor: Color { isDark ? SakinaTheme.goldText(.dark) : SakinaTheme.emerald }
    private var subColor: Color { isDark ? Color.white.opacity(0.75) : Color(red: 0.35, green: 0.32, blue: 0.22) }

    var body: some View {
        ZStack {
            LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            // نجوم مرسومة بالكود
            GeometryReader { geo in
                ForEach(Array(starPoints.enumerated()), id: \.offset) { _, pt in
                    Image(systemName: "sparkle")
                        .font(.system(size: pt.2))
                        .foregroundStyle(SakinaTheme.gold.opacity(isDark ? 0.8 : 0.55))
                        .position(x: geo.size.width * pt.0, y: geo.size.height * pt.1)
                        .opacity(textIn ? 1 : 0)
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()

                ZStack {
                    MihrabShape()
                        .fill(isDark ? SakinaTheme.emerald.opacity(0.35) : Color.white.opacity(0.55))
                        .frame(width: 190, height: 250)
                    MihrabShape()
                        .stroke(SakinaTheme.gold, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 190, height: 250)
                    MihrabShape()
                        .stroke(SakinaTheme.gold.opacity(0.45), lineWidth: 1)
                        .frame(width: 172, height: 232)
                        .offset(y: 6)

                    // هلال مرسوم بدائرتين
                    ZStack {
                        Circle().fill(SakinaTheme.goldText(scheme)).frame(width: 74, height: 74)
                        Circle().fill(isDark ? Color(red: 0.03, green: 0.13, blue: 0.10) : Color(red: 0.98, green: 0.95, blue: 0.86))
                            .frame(width: 62, height: 62)
                            .offset(x: 20, y: -8)
                        Image(systemName: "sparkle")
                            .font(.system(size: 16))
                            .foregroundStyle(SakinaTheme.goldText(scheme))
                            .offset(x: 34, y: -30)
                    }
                    .offset(y: crescentIn ? -18 : 26)
                    .opacity(crescentIn ? 1 : 0)

                    // حلقة ذهبية تُرسم حول الهلال
                    Circle()
                        .trim(from: 0, to: ringTrim)
                        .stroke(SakinaTheme.gold, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 118, height: 118)
                        .rotationEffect(.degrees(-90))
                        .offset(y: -18)
                }

                VStack(spacing: 8) {
                    Text("سكينة")
                        .font(sakinaAppFont(52, .bold))
                        .foregroundStyle(titleColor)
                    HStack(spacing: 8) {
                        Rectangle().fill(SakinaTheme.gold).frame(width: 42, height: 1.5)
                        Image(systemName: "diamond.fill").font(.system(size: 7)).foregroundStyle(SakinaTheme.gold)
                        Rectangle().fill(SakinaTheme.gold).frame(width: 42, height: 1.5)
                    }
                    Text(L10n.t("aboutTagline"))
                        .font(sakinaAppFont(16))
                        .foregroundStyle(subColor)
                }
                .opacity(textIn ? 1 : 0)
                .offset(y: textIn ? 0 : 14)

                // شريط تقدم حقيقي لمدة الانترو
                ZStack(alignment: .leading) {
                    Capsule().fill(SakinaTheme.gold.opacity(0.25)).frame(width: 150, height: 3)
                    Capsule().fill(SakinaTheme.gold).frame(width: 150 * progress, height: 3)
                }
                .environment(\.layoutDirection, .leftToRight)
                .opacity(textIn ? 1 : 0)

                Spacer()

                Button(L10n.t("skip")) { finish() }
                    .font(sakinaAppFont(15, .bold))
                    .foregroundStyle(isDark ? .white : SakinaTheme.emerald)
                    .padding(.horizontal, 24).padding(.vertical, 9)
                    .background((isDark ? Color.white.opacity(0.12) : SakinaTheme.emerald.opacity(0.10)))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(SakinaTheme.gold.opacity(0.6), lineWidth: 1))
                    .padding(.bottom, 36)
            }
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onAppear { start() }
    }

    private var starPoints: [(CGFloat, CGFloat, CGFloat)] {
        [(0.12, 0.10, 10), (0.85, 0.08, 12), (0.22, 0.20, 8), (0.78, 0.22, 9),
         (0.08, 0.34, 8), (0.92, 0.36, 10), (0.16, 0.62, 9), (0.88, 0.64, 8),
         (0.30, 0.06, 8), (0.66, 0.14, 8)]
    }

    func start() {
        if reduceMotion {
            ringTrim = 1; crescentIn = true; textIn = true; progress = 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { finish() }
            return
        }
        withAnimation(.easeOut(duration: 0.9)) { crescentIn = true }
        withAnimation(.easeInOut(duration: 1.3).delay(0.15)) { ringTrim = 1 }
        withAnimation(.easeOut(duration: 0.7).delay(0.45)) { textIn = true }
        withAnimation(.linear(duration: 2.0)) { progress = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) { finish() }
    }
    func finish() { if !finished { finished = true; done() } }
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
                Circle().fill(SakinaTheme.gold).frame(width: 7, height: 7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 6)
    }
}

// MARK: - المواقيت

struct PrayerView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @State private var now = Date()
    private let tick = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var city: SakinaCity { SakinaCity.named(cityName) }
    var calc: PrayerCalculator {
        var c = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                 method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                 madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        c.timeZone = TimeZone(identifier: city.tz) ?? .current
        return c
    }
    /// الصلاة القادمة من الصلوات الخمس فقط (الشروق ليس صلاة).
    func nextPrayer(at date: Date) -> (Prayer, Date) {
        let today = calc.times(on: date)
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > date {
            return (entry.prayer, entry.time)
        }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date
        return (.fajr, calc.times(on: tomorrow).time(for: .fajr))
    }
    func previousPrayerTime(at date: Date) -> Date {
        let today = calc.times(on: date)
        if let prev = today.ordered.last(where: { $0.prayer.isPrayer && $0.time <= date }) { return prev.time }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        return calc.times(on: yesterday).time(for: .isha)
    }
    func hijriString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: L10n.lang)
        f.timeZone = TimeZone(identifier: city.tz)
        f.dateFormat = "EEEE، d MMMM yyyy"
        return f.string(from: date)
    }
    func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeStyle = .short
        f.timeZone = TimeZone(identifier: city.tz)
        return f.string(from: date)
    }

    var body: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now)
        let prev = previousPrayerTime(at: now)
        NavigationStack {
            ScrollView {
                VStack(spacing: 11) {
                    SectionTitle(title: L10n.t("prayerTimes"))
                    VStack(spacing: 6) {
                        Text(hijriString(now) + (L10n.lang=="ar" ? " هـ" : ""))
                            .font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.85))
                        Text(L10n.t("nextPrayer")).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                        Text(prayerName(next.0)).font(sakinaAppFont(27,.bold)).foregroundStyle(.white)
                        Text(timeString(next.1)).font(sakinaAppFont(20)).foregroundStyle(SakinaTheme.gold)
                        CountdownView(target: next.1, previous: prev)
                        Text(city.displayName).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(15).frame(maxWidth: .infinity)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 22))

                    ForEach(today.ordered, id: \.prayer) { entry in
                        let isNext = entry.prayer == next.0 && abs(entry.time.timeIntervalSince(next.1)) < 60
                        VStack(spacing: 6) {
                            HStack {
                                Image(systemName: isNext ? "moon.fill" : entry.prayer.systemImage)
                                    .foregroundStyle(isNext ? SakinaTheme.gold : SakinaTheme.emerald)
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
                                Text(timeString(entry.time)).font(sakinaAppFont(16,.semibold))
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
                            .stroke(isNext ? SakinaTheme.gold : Color.clear, lineWidth: 1.5))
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
                    Rectangle().fill(SakinaTheme.gold.opacity(0.7)).frame(height: 1)
                    Image(systemName: "diamond.fill").font(.system(size: 7)).foregroundStyle(SakinaTheme.gold)
                    Rectangle().fill(SakinaTheme.gold.opacity(0.7)).frame(height: 1)
                }
                Text(L10n.t("remaining")).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                Text(String(format: "%02d : %02d : %02d", remaining / 3600, (remaining % 3600) / 60, remaining % 60))
                    .font(.system(size: 38, weight: .light, design: .rounded).monospacedDigit()).minimumScaleFactor(0.6).lineLimit(1)
                    .foregroundStyle(.white)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(0.25)).frame(height: 1.5)
                        Rectangle().fill(SakinaTheme.gold).frame(width: geo.size.width * fraction, height: 1.5)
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
    private let manager = CLLocationManager()
    override init() {
        super.init(); manager.delegate = self
        manager.requestWhenInUseAuthorization()
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
        manager.startUpdatingLocation()
    }
    func stop() { manager.stopUpdatingHeading(); manager.stopUpdatingLocation() }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        if let old = heading {
            var diff = value - old
            if diff > 180 { diff -= 360 }; if diff < -180 { diff += 360 }
            if abs(diff) < 0.5 { return }
            heading = old + diff * 0.35
        } else { heading = value }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        coordinate = locations.last?.coordinate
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
            Text("\(L10n.t("qiblaFrom")) \(headingManager.coordinate == nil ? city.displayName : "")").font(sakinaAppFont(17,.semibold))
            ZStack {
                Circle().stroke(SakinaTheme.gold.opacity(0.4), lineWidth: 2).frame(width: 130, height: 130)
                Text("N").font(sakinaAppFont(12,.bold)).foregroundStyle(.secondary)
                    .offset(y: -54).rotationEffect(.degrees(-(headingManager.heading ?? 0)))
                Image(systemName: "location.north.fill")
                    .font(.system(size: 44)).foregroundStyle(SakinaTheme.accentText(scheme))
                    .rotationEffect(.degrees(ec.qiblaBearing - (headingManager.heading ?? 0)))
                    .animation(.easeOut(duration: 0.25), value: headingManager.heading ?? 0)
            }
            Text("\(Int(ec.qiblaBearing.rounded()))° \(L10n.t("fromNorth")) • \(L10n.t("distKaaba")) \(Int(ec.distanceToKaabaKm.rounded())) \(L10n.t("km"))")
                .font(sakinaAppFont(12)).foregroundStyle(.secondary)
            if headingManager.heading == nil {
                Text(L10n.t("calibrate")).font(sakinaAppFont(11)).foregroundStyle(.secondary)
            }
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        .onDisappear { headingManager.stop() }
    }
}

// MARK: - المصحف

struct MushafView: View {
    @EnvironmentObject var store: QuranStore
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""

    var filtered: [Surah] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        if q.isEmpty { return store.surahs }
        return store.surahs.filter {
            (store.normalizedNames[$0.n] ?? "").contains(q) || $0.en.lowercased().contains(q) || String($0.n) == q
        }
    }
    var ayahHits: [AyahHit] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        guard q.count >= 3 else { return [] }
        var hits: [AyahHit] = []
        for surah in store.surahs {
            let norm = store.normalizedAyahs[surah.n] ?? []
            for (idx, ayah) in surah.displayAyahs.enumerated() where idx < norm.count && norm[idx].contains(q) {
                hits.append(AyahHit(surah: surah, ayahIndex: idx, text: ayah))
                if hits.count >= 50 { return hits }
            }
        }
        return hits
    }
    var bookmarkHits: [AyahHit] {
        bookmarksRaw.split(separator: ",").compactMap { part in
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
                        }.padding(.top, 60)
                    } else {
                        if query.isEmpty, lastSurah > 0,
                           let last = store.surahs.first(where: { $0.n == lastSurah }) {
                            NavigationLink(value: AyahHit(surah: last, ayahIndex: lastAyah,
                                                          text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(L10n.t("continueReading")).font(sakinaAppFont(12)).foregroundStyle(.white.opacity(0.8))
                                        Text("\(L10n.t("surah")) \(last.name) • \(L10n.t("ayah")) \(lastAyah + 1)").font(sakinaAppFont(20,.bold)).foregroundStyle(.white)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill").font(sakinaAppFont(34)).foregroundStyle(SakinaTheme.gold)
                                }
                                .padding().background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 20))
                            }
                        }
                        if !bookmarkHits.isEmpty && query.isEmpty {
                            NavigationLink {
                                BookmarksView(hits: bookmarkHits)
                            } label: {
                                HStack {
                                    Image(systemName: "bookmark.fill").foregroundStyle(SakinaTheme.gold)
                                    Text("\(L10n.t("bookmarks")) (\(bookmarkHits.count))").font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.left").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        ForEach(filtered) { surah in
                            NavigationLink(value: surah) {
                                HStack(spacing: 12) {
                                    Text("\(surah.n)").font(sakinaAppFont(15,.bold))
                                        .foregroundStyle(scheme == .dark ? Color(red:0.10,green:0.08,blue:0.02) : .white)
                                        .frame(width: 42, height: 42)
                                        .background(scheme == .dark ? SakinaTheme.goldText(scheme) : SakinaTheme.emerald)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("\(L10n.t("surah")) \(surah.name)").font(sakinaAppFont(17,.semibold)).foregroundStyle(scheme == .dark ? .white : SakinaTheme.emerald)
                                        Text("\(surah.ayahs.count) \(L10n.t("ayahs")) • \(surah.typeAr)").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.left").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        if !ayahHits.isEmpty {
                            Text(L10n.t("ayahResults")).font(sakinaAppFont(17,.semibold)).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                            ForEach(ayahHits) { hit in
                                NavigationLink(value: hit) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("\(L10n.t("surah")) \(hit.surah.name) • \(L10n.t("ayah")) \(hit.ayahIndex + 1)")
                                            .font(sakinaAppFont(12,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                                        Text(hit.text).font(sakinaAppFont(17)).foregroundStyle(.primary).lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                            }
                        }
                        if ayahHits.count >= 50 {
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
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0, startAyah: nil) }
            .navigationDestination(for: AyahHit.self) { ReaderView(surah: $0.surah, startAyah: $0.ayahIndex) }
        }
    }
}

struct BookmarksView: View {
    let hits: [AyahHit]
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(hits) { hit in
                    NavigationLink(value: hit) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(L10n.t("surah")) \(hit.surah.name) • \(L10n.t("ayah")) \(hit.ayahIndex + 1)")
                                .font(sakinaAppFont(12,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                            Text(hit.text).foregroundStyle(.primary).lineLimit(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
                            set.remove("\(hit.surah.n):\(hit.ayahIndex)")
                            bookmarksRaw = set.sorted().joined(separator: ",")
                        } label: { Label(L10n.t("deleteBookmark"), systemImage: "trash") }
                    }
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

    func readerFont(_ size: Double) -> Font {
        switch fontFamily {
        case "geeza": return .custom("GeezaPro", size: size)
        case "damascus": return .custom("Damascus", size: size)
        case "baghdad": return .custom("Baghdad", size: size)
        case "alnile": return .custom("AlNile", size: size)
        case "decotype": return .custom("DecotypeNaskh", size: size)
        case "diwankufi": return .custom("DiwanKufi", size: size)
        case "farah": return .custom("Farah", size: size)
        case "mishafi": return .custom("Mishafi", size: size)
        case "nadeem": return .custom("Nadeem", size: size)
        case "sana": return .custom("Sana", size: size)
        case "rounded": return .system(size: size, design: .rounded)
        default: return .system(size: size, design: .serif)
        }
    }
    func isBookmarked(_ idx: Int) -> Bool {
        bookmarksRaw.split(separator: ",").contains("\(surah.n):\(idx)")
    }
    func toggleBookmark(_ idx: Int) {
        var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
        let key = "\(surah.n):\(idx)"
        if set.contains(key) { set.remove(key) } else { set.insert(key) }
        bookmarksRaw = set.sorted().joined(separator: ",")
        haptic(hapticsOn)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    VStack(spacing: 6) {
                        Text("\(L10n.t("surah")) \(surah.name)").font(sakinaAppFont(28,.bold)).foregroundStyle(SakinaTheme.emerald)
                        Text("\(surah.ayahs.count) \(L10n.t("ayahs")) • \(surah.typeAr)").font(sakinaAppFont(12)).foregroundStyle(.secondary)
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
                                    .frame(width: 36, height: 36)
                            }
                            .accessibilityLabel(L10n.t("bookmarks"))
                            Text("\(ayah) ﴿\(idx + 1)﴾")
                                .font(readerFont(fontSize))
                                .lineSpacing(12)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .padding(.vertical, 10).padding(.horizontal, 12)
                        .background((selectedAyah == idx || startAyah == idx)
                                    ? SakinaTheme.gold.opacity(0.18) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .id(idx)
                        .onTapGesture {
                            selectedAyah = idx
                            lastSurah = surah.n; lastAyah = idx
                            haptic(hapticsOn)
                        }
                        .onAppear { if startAyah == nil || idx >= (startAyah ?? 0) { lastSurah = surah.n; lastAyah = idx } }
                        .contextMenu {
                            Button { UIPasteboard.general.string = ayah } label: { Label(L10n.t("copyAyah"), systemImage: "doc.on.doc") }
                            ShareLink(item: ayah) { Label(L10n.t("shareAyah"), systemImage: "square.and.arrow.up") }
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
            .navigationTitle("\(L10n.t("surah")) \(surah.name)").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button(L10n.t("biggerFont")) { fontSize = min(40, fontSize + 2) }
                        Button(L10n.t("smallerFont")) { fontSize = max(18, fontSize - 2) }
                    } label: { Image(systemName: "textformat.size") }
                }
            }
            .onAppear {
                lastSurah = surah.n; if startAyah == nil { lastAyah = 0 }
                if let startAyah {
                    lastSurah = surah.n; lastAyah = startAyah
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        withAnimation { proxy.scrollTo(startAyah, anchor: .center) }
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
    @Environment(\.colorScheme) private var scheme
    @AppStorage("dhikrCounts") private var countsRaw = ""
    @AppStorage("haptics") private var hapticsOn = true
    @State private var category = "morning"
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
        DhikrItem(id: "m1", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
        DhikrItem(id: "m2", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", target: 1),
        DhikrItem(id: "m3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
        DhikrItem(id: "m4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
        DhikrItem(id: "m5", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", target: 3),
        DhikrItem(id: "m6", text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", target: 100),
    ]
    static let evening: [DhikrItem] = [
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
                                    .padding(.horizontal, 14).padding(.vertical, 8)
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
                                Text("\(salawatCount)").font(sakinaAppFont(28,.bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                            }.padding().frame(maxWidth: .infinity)
                            .background(SakinaTheme.gold.opacity(0.15)).clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if category == "tasbeeh" {
                        TasbeehView()
                    } else {
                        ForEach(items) { item in
                            let count = counts[item.id] ?? 0
                            Button {
                                setCount(item.id, count >= item.target ? 0 : count + 1)
                                haptic(hapticsOn)
                            } label: {
                                VStack(spacing: 8) {
                                    Text(item.text).font(sakinaAppFont(20,.bold)).foregroundStyle(.primary)
                                        .multilineTextAlignment(.center)
                                    ProgressView(value: Double(min(count, item.target)), total: Double(item.target))
                                        .tint(SakinaTheme.gold)
                                    Text(count >= item.target ? L10n.t("doneReset") : "\(count) / \(item.target)")
                                        .font(sakinaAppFont(12)).foregroundStyle(.secondary)
                                }
                                .padding().frame(maxWidth: .infinity)
                                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
                            }
                        }
                        Button(L10n.t("resetSection")) {
                            for item in items { setCount(item.id, 0) }
                        }
                        .foregroundStyle(.red)
                    }
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .onAppear {
                let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
                let today = f.string(from: Date())
                if adhkarDay != today { adhkarDay = today; countsRaw = ""; salawatCount = 0 }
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
    let phrases = ["سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ", "أَسْتَغْفِرُ اللَّهَ",
                   "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ", "لَا إِلَهَ إِلَّا اللَّهُ"]
    var body: some View {
        VStack(spacing: 18) {
            Picker(L10n.t("dhikr"), selection: $phrase) {
                ForEach(phrases, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .onChange(of: phrase) { _, _ in count = 0 }
            Picker(L10n.t("target"), selection: $target) {
                Text("33").tag(33); Text("99").tag(99); Text("100").tag(100); Text("500").tag(500)
            }
            .pickerStyle(.segmented)
            Button {
                guard count < target else { return }
                count += 1
                if count >= target {
                    if hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                } else { haptic(hapticsOn) }
            } label: {
                ZStack {
                    Circle().stroke(SakinaTheme.gold.opacity(0.35), lineWidth: 10).frame(width: 220, height: 220)
                    Circle().trim(from: 0, to: min(1, Double(count) / Double(max(target, 1))))
                        .stroke(SakinaTheme.emerald, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .frame(width: 220, height: 220).rotationEffect(.degrees(-90))
                    VStack {
                        Text(phrase).font(sakinaAppFont(17,.semibold)).foregroundStyle(.primary)
                        Text("\(count)").font(.system(size: 56, weight: .bold)).foregroundStyle(SakinaTheme.accentText(scheme))
                        Text("\(L10n.t("of")) \(target)").font(sakinaAppFont(12)).foregroundStyle(.secondary)
                    }
                }
            }
            Button(L10n.t("reset")) { count = 0 }.foregroundStyle(.red)
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - الإعدادات

struct SettingsView: View {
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
    @Environment(\.colorScheme) private var scheme
    @State private var cacheSize = ""
    @State private var docsSize = ""
    @State private var storageNote = ""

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
        switch fontFamily {
        case "geeza": return .custom("GeezaPro", size: 24)
        case "damascus": return .custom("Damascus", size: 24)
        case "baghdad": return .custom("Baghdad", size: 24)
        case "alnile": return .custom("AlNile", size: 24)
        case "decotype": return .custom("DecotypeNaskh", size: 24)
        case "diwankufi": return .custom("DiwanKufi", size: 24)
        case "farah": return .custom("Farah", size: 24)
        case "mishafi": return .custom("Mishafi", size: 24)
        case "nadeem": return .custom("Nadeem", size: 24)
        case "sana": return .custom("Sana", size: 24)
        case "rounded": return .system(size: 24, design: .rounded)
        default: return .system(size: 24, design: .serif)
        }
    }
    var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return "\(L10n.t("version")) \(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    SectionTitle(title: L10n.t("settings"))
                    // حساب سكينة فوق خالص
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(SakinaTheme.emerald).frame(width: 48, height: 48)
                                Text("س").font(sakinaAppFont(28,.bold)).foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("accountCard")).font(sakinaAppFont(17,.semibold))
                                Text(appleUserID.isEmpty ? L10n.t("optionalSignIn") : "\(L10n.t("signedIn")): \(appleName.isEmpty ? "Apple ID" : appleName)")
                                    .font(sakinaAppFont(12)).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        if appleUserID.isEmpty {
                            SignInWithAppleButton(.signIn) { request in
                                request.requestedScopes = [.fullName, .email]
                            } onCompletion: { result in
                                switch result {
                                case .success(let auth):
                                    if let cred = auth.credential as? ASAuthorizationAppleIDCredential {
                                        appleUserID = cred.user
                                        if let name = cred.fullName {
                                            let full = [name.givenName, name.familyName].compactMap { $0 }.joined(separator: " ")
                                            if !full.isEmpty { appleName = full }
                                        }
                                        signInError = ""
                                    }
                                case .failure:
                                    signInError = L10n.t("signInFailed")
                                }
                            }
                            .frame(height: 46)
                            if !signInError.isEmpty { Text(signInError).font(sakinaAppFont(12)).foregroundStyle(.red) }
                        } else {
                            Button(L10n.t("signOut"), role: .destructive) { appleUserID = ""; appleName = "" }
                        }
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading)
                    .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))

                    // مربع المميزات تحت التسجيل على طول
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(L10n.t("perksTitle")).font(sakinaAppFont(17,.semibold))
                            Spacer()
                            if !appleUserID.isEmpty {
                                Text(L10n.t("perkUnlocked")).font(sakinaAppFont(12,.bold))
                                    .foregroundStyle(SakinaTheme.accentText(scheme))
                            }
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
                        }
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading)
                    .background(SakinaTheme.gold.opacity(scheme == .dark ? 0.14 : 0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.gold, lineWidth: 1.5))

                    // أقسام الإعدادات
                    VStack(spacing: 0) {
                        settingsRow("textformat", L10n.t("fonts")) { fontsPage }
                        Divider().padding(.leading, 56)
                        settingsRow("globe", L10n.t("language")) { languagePage }
                        Divider().padding(.leading, 56)
                        settingsRow("bell.fill", L10n.t("alarm")) { alarmPage }
                        Divider().padding(.leading, 56)
                        settingsRow("internaldrive.fill", L10n.t("storage")) { storagePage }
                        Divider().padding(.leading, 56)
                        settingsRow("sparkles", L10n.t("salawat")) { salawatPage }
                        Divider().padding(.leading, 56)
                        settingsRow("circle.lefthalf.filled", L10n.t("appearance")) { appearancePage }
                        Divider().padding(.leading, 56)
                        settingsRow("location.fill", L10n.t("locationCity")) { locationPage }
                        Divider().padding(.leading, 56)
                        settingsRow("info.circle.fill", "\(L10n.t("about")) — \(version)") { aboutPage }
                    }
                    .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))

                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(sakinaAppFont(12)).foregroundStyle(SakinaTheme.goldText(scheme))
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .onAppear { refreshStorage() }
        }
    }

    @ViewBuilder func settingsRow<Dest: View>(_ icon: String, _ title: String, @ViewBuilder dest: () -> Dest) -> some View {
        NavigationLink { dest() } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(.white)
                    .frame(width: 34, height: 34).background(SakinaTheme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                Text(title).font(sakinaAppFont(17)).foregroundStyle(.primary).lineLimit(1)
                Spacer()
                Image(systemName: "chevron.left").font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
        }
    }

    var fontsPage: some View {
        Form {
            Section(L10n.t("fonts")) {
                Picker(L10n.t("quranFont"), selection: $fontFamily) {
                    Text("نسخ كلاسيكي").tag("serif"); Text("Geeza Pro").tag("geeza")
                    Text("Damascus").tag("damascus"); Text("Baghdad").tag("baghdad")
                    Text("Al Nile").tag("alnile"); Text("Decotype Naskh").tag("decotype")
                    Text("Diwan Kufi").tag("diwankufi"); Text("Farah").tag("farah")
                    Text("Mishafi").tag("mishafi"); Text("Nadeem").tag("nadeem")
                    Text("Sana").tag("sana"); Text("Rounded").tag("rounded")
                }
                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ").font(previewFont)
                Text(L10n.t("fontNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
            Section(L10n.t("reading")) {
                VStack(alignment: .leading) {
                    Text("\(L10n.t("fontSize")): \(Int(fontSize))")
                    Slider(value: $fontSize, in: 18...40, step: 1).tint(SakinaTheme.emerald)
                }
            }
        }.navigationTitle(L10n.t("fonts"))
    }
    var languagePage: some View {
        Form {
            Section(L10n.t("language")) {
                Picker(L10n.t("language"), selection: $language) {
                    Text("العربية").tag("ar"); Text("English").tag("en"); Text("Türkçe").tag("tr")
                    Text("Français").tag("fr"); Text("اردو").tag("ur"); Text("Bahasa Indonesia").tag("id"); Text("Bahasa Melayu").tag("ms")
                }.pickerStyle(.inline)
                Text(L10n.t("langNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
        }.navigationTitle(L10n.t("language"))
    }
    var alarmPage: some View {
        Form {
            Section(L10n.t("alarm")) {
                Toggle(L10n.t("prayerAlerts"), isOn: $notificationsOn)
                    .onChange(of: notificationsOn) { _, on in
                        if on { requestAndSchedule() }
                        else {
                            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                            notificationNote = L10n.t("notifOff")
                        }
                    }
                Picker(L10n.t("alertBefore"), selection: $alarmAdvance) {
                    Text(L10n.t("atTime")).tag(0); Text("5 \(L10n.t("minBefore"))").tag(5)
                    Text("10 \(L10n.t("minBefore"))").tag(10); Text("15 \(L10n.t("minBefore"))").tag(15)
                }.onChange(of: alarmAdvance) { _, _ in scheduleNotifications() }
                Toggle(L10n.t("alertSound"), isOn: $alarmSound)
                    .onChange(of: alarmSound) { _, _ in scheduleNotifications() }
                prayerAlertToggles
                if !notificationNote.isEmpty { Text(notificationNote).font(sakinaAppFont(12)).foregroundStyle(.secondary) }
            }
        }.navigationTitle(L10n.t("alarm"))
    }
    var storagePage: some View {
        Form {
            Section(L10n.t("storage")) {
                LabeledContent(L10n.t("internalData"), value: docsSize)
                LabeledContent(L10n.t("cache"), value: cacheSize)
                Button(L10n.t("clearCache")) { clearCache() }
                if !storageNote.isEmpty { Text(storageNote).font(sakinaAppFont(12)).foregroundStyle(.secondary) }
            }
        }.navigationTitle(L10n.t("storage")).onAppear { refreshStorage() }
    }
    var salawatPage: some View {
        Form {
            Section(L10n.t("salawat")) {
                Toggle(L10n.t("showSalawat"), isOn: $salawatOn)
                Toggle(L10n.t("salawatReminder"), isOn: $salawatReminder)
                    .onChange(of: salawatReminder) { _, on in
                        if on && !notificationsOn { notificationsOn = true; requestAndSchedule() }
                        else { scheduleNotifications() }
                    }
                Text(L10n.t("salawatNote")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
        }.navigationTitle(L10n.t("salawat"))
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
            }
        }.navigationTitle(L10n.t("appearance"))
    }
    var locationPage: some View {
        Form {
            Section(L10n.t("prayerTimesTitle")) {
                Picker(L10n.t("city"), selection: $cityName) {
                    ForEach(SakinaCity.all) { Text($0.displayName).tag($0.name) }
                }
                .onChange(of: cityName) { _, new in
                    methodRaw = SakinaCity.named(new).method
                    scheduleNotifications()
                }
                Picker(L10n.t("method"), selection: $methodRaw) {
                    ForEach(CalculationMethod.allCases) { Text(L10n.t("method_\($0.rawValue)")).tag($0.rawValue) }
                }
                .onChange(of: methodRaw) { _, _ in scheduleNotifications() }
                Picker(L10n.t("madhab"), selection: $madhabRaw) {
                    ForEach(AsrMadhab.allCases) { Text(L10n.t("madhab_\($0.rawValue)")).tag($0.rawValue) }
                }
                .onChange(of: madhabRaw) { _, _ in scheduleNotifications() }
            }
        }.navigationTitle(L10n.t("locationCity"))
    }
    var aboutPage: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 26).fill(SakinaTheme.emerald).frame(width: 96, height: 96)
                        Text("س").font(.system(size: 52, weight: .bold, design: .serif)).foregroundStyle(SakinaTheme.goldText(.dark))
                    }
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
        .navigationTitle(L10n.t("about"))
    }

    func requestAndSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    scheduleNotifications()
                    notificationNote = L10n.t("notifOn")
                } else {
                    notificationsOn = false
                    notificationNote = L10n.t("notifDenied")
                }
            }
        }
    }

    func scheduleNotifications() { scheduleSakinaNotifications() }

    func dirSize(_ url: URL?) -> String {
        guard let url, let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return "0 KB" }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }
    func refreshStorage() {
        cacheSize = dirSize(FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first)
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        let lib = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
        docsSize = dirSize(docs) + " + " + dirSize(lib)
    }
    func clearCache() {
        if let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first,
           let items = try? FileManager.default.contentsOfDirectory(at: caches, includingPropertiesForKeys: nil) {
            for item in items { try? FileManager.default.removeItem(at: item) }
        }
        URLCache.shared.removeAllCachedResponses()
        storageNote = L10n.t("cacheCleared")
        refreshStorage()
    }
}
