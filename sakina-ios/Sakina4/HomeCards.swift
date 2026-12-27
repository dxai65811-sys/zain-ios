import SwiftUI
import UIKit
import UserNotifications

/// Localised text for strings with no L10n key yet (build 94):
/// Arabic in Arabic, English in English, and real translations for
/// tr/fr/ur/id/ms — previously every non-Arabic language got the
/// English string (16 call sites across Adhkar/Home/Mushaf/Prayer).
/// Keyed by the English source so existing call sites are fixed
/// without touching them; unknown strings fall back to English.
func biText(_ ar: String, _ en: String) -> String {
    switch L10n.lang {
    case "ar": return ar
    case "en": return en
    default:
        if let hit = biTextTable[en]?[L10n.lang] { return hit }
        return biTextTemplate(en) ?? en
    }
}

/// Interpolated biText strings (numbers/names baked into the
/// English source) cannot key the table; rebuild the known
/// templates in the chosen language (build 94).
private func biTextTemplate(_ en: String) -> String? {
    let lang = L10n.lang
    func pick(_ tr: String, _ fr: String, _ ur: String,
              _ id: String, _ ms: String) -> String {
        switch lang {
        case "tr": return tr
        case "fr": return fr
        case "ur": return ur
        case "id": return id
        default: return ms
        }
    }
    let numbers = en.split(whereSeparator: { !$0.isNumber })
        .compactMap { Int($0) }
    func num(_ i: Int) -> String {
        numbers.indices.contains(i) ? L10n.num(numbers[i]) : ""
    }
    if en.hasPrefix("Clear the qada count for "), en.hasSuffix("?") {
        let name = String(en.dropFirst("Clear the qada count for ".count)
            .dropLast())
        return pick("\(name) kaza sayacı sıfırlansın mı?",
                    "Effacer le compteur de rattrapage de \(name) ?",
                    "\(name) کی قضا گنتی صاف کریں؟",
                    "Hapus hitungan qada \(name)?",
                    "Kosongkan kiraan qada \(name)?")
    }
    if en.hasPrefix("Limit: "), numbers.count >= 2 {
        return pick("Sınır: \(num(0)) dua, her biri \(num(1)) karakter",
                    "Limite : \(num(0)) invocations, \(num(1)) caractères chacune",
                    "حد: \(num(0)) دعائیں، ہر ایک \(num(1)) حروف",
                    "Batas: \(num(0)) doa, \(num(1)) karakter tiap doa",
                    "Had: \(num(0)) doa, \(num(1)) aksara setiap doa")
    }
    if en.hasPrefix("Day "), en.contains("days left"), numbers.count >= 3 {
        return pick("\(num(1)) günün \(num(0)). günü — \(num(2)) gün kaldı",
                    "Jour \(num(0)) sur \(num(1)) — \(num(2)) jours restants",
                    "دن \(num(0)) از \(num(1)) — \(num(2)) دن باقی",
                    "Hari \(num(0)) dari \(num(1)) — \(num(2)) hari lagi",
                    "Hari \(num(0)) daripada \(num(1)) — \(num(2)) hari lagi")
    }
    if en.hasPrefix("About "), en.contains("juz done"), numbers.count >= 2 {
        return pick("Bu planda yaklaşık \(num(0))/\(num(1)) cüz tamamlandı",
                    "Environ \(num(0)) juz sur \(num(1)) terminés sur ce plan",
                    "اس منصوبے میں تقریباً \(num(0))/\(num(1)) جزء مکمل",
                    "Sekitar \(num(0)) dari \(num(1)) juz selesai pada rencana ini",
                    "Kira-kira \(num(0)) daripada \(num(1)) juzuk selesai dalam pelan ini")
    }
    if en.hasPrefix("Ayah "), en.hasSuffix(" — recitation follow"),
       numbers.count >= 1 {
        return pick("Ayet \(num(0)) — tilavet takibi",
                    "Verset \(num(0)) — suivi de récitation",
                    "آیت \(num(0)) — تلاوت کی پیروی",
                    "Ayat \(num(0)) — ikuti tilawah",
                    "Ayat \(num(0)) — ikutan tilawah")
    }
    if en.hasPrefix("Location last updated: ") {
        let date = String(en.dropFirst("Location last updated: ".count))
        return pick("Konum son güncelleme: \(date)",
                    "Position mise à jour : \(date)",
                    "مقام آخری تازہ کاری: \(date)",
                    "Lokasi terakhir diperbarui: \(date)",
                    "Lokasi terakhir dikemas kini: \(date)")
    }
    return nil
}

private let biTextTable: [String: [String: String]] = [
    "Decrease by one": ["tr": "Bir azalt", "fr": "Diminuer de un",
                        "ur": "ایک کم کریں", "id": "Kurangi satu",
                        "ms": "Kurangkan satu"],
    "Polar latitude: times use the nearest-latitude rule (48.5°) because the sun does not rise/set here today": [
        "tr": "Kutup enlemi: güneş bugün burada doğup batmadığı için vakitler en yakın enlem kuralıyla (48,5°) hesaplanır",
        "fr": "Latitude polaire : les horaires utilisent la règle de la latitude la plus proche (48,5°) car le soleil ne se lève/couche pas ici aujourd'hui",
        "ur": "قطبی عرض بلد: آج یہاں سورج طلوع/غروب نہیں ہوتا، اس لیے اوقات قریب ترین عرض بلد کے اصول (48.5°) سے ہیں",
        "id": "Lintang kutub: jadwal memakai aturan lintang terdekat (48,5°) karena matahari tidak terbit/terbenam di sini hari ini",
        "ms": "Latitud kutub: waktu menggunakan peraturan latitud terdekat (48.5°) kerana matahari tidak terbit/terbenam di sini hari ini"],
    "Ash-Sharh": ["tr": "İnşirah", "fr": "Ash-Sharh", "ur": "الشرح",
                  "id": "Asy-Syarh", "ms": "Asy-Syarh"],
    "Today's prayers already passed (time of day)": [
        "tr": "Bugün vakti geçmiş namazlar", "fr": "Prières du jour déjà passées",
        "ur": "آج کی گزر چکی نمازیں", "id": "Salat hari ini yang sudah lewat",
        "ms": "Solat hari ini yang telah berlalu"],
    "Move up": ["tr": "Yukarı taşı", "fr": "Monter", "ur": "اوپر لے جائیں",
                "id": "Pindah ke atas", "ms": "Alih ke atas"],
    "Move down": ["tr": "Aşağı taşı", "fr": "Descendre", "ur": "نیچے لے جائیں",
                  "id": "Pindah ke bawah", "ms": "Alih ke bawah"],
    "Clear search": ["tr": "Aramayı temizle", "fr": "Effacer la recherche",
                     "ur": "تلاش صاف کریں", "id": "Hapus pencarian",
                     "ms": "Kosongkan carian"],
    "From your current location": [
        "tr": "Mevcut konumunuzdan", "fr": "Depuis votre position actuelle",
        "ur": "آپ کے موجودہ مقام سے", "id": "Dari lokasi Anda saat ini",
        "ms": "Dari lokasi semasa anda"],
    "True north": ["tr": "Gerçek kuzey", "fr": "Nord vrai",
                   "ur": "حقیقی شمال", "id": "Utara sejati",
                   "ms": "Utara sebenar"],
    "Magnetic north (declination not applied)": [
        "tr": "Manyetik kuzey (sapma uygulanmadı)",
        "fr": "Nord magnétique (déclinaison non appliquée)",
        "ur": "مقناطیسی شمال (انحراف لاگو نہیں)",
        "id": "Utara magnetik (deklinasi tidak diterapkan)",
        "ms": "Utara magnet (deklinasi tidak digunakan)"],
    "Accuracy": ["tr": "Doğruluk", "fr": "Précision", "ur": "درستگی",
                 "id": "Akurasi", "ms": "Ketepatan"],
    "Accuracy unavailable — calibrate the compass": [
        "tr": "Doğruluk yok — pusulayı kalibre edin",
        "fr": "Précision indisponible — calibrez la boussole",
        "ur": "درستگی دستیاب نہیں — قطب نما کیلیبریٹ کریں",
        "id": "Akurasi tidak tersedia — kalibrasi kompas",
        "ms": "Ketepatan tidak tersedia — kalibrasi kompas"],
    "Declination": ["tr": "Sapma", "fr": "Déclinaison", "ur": "انحراف",
                    "id": "Deklinasi", "ms": "Deklinasi"],
    "You are facing the qibla": [
        "tr": "Kıbleye dönüksünüz", "fr": "Vous faites face à la Qibla",
        "ur": "آپ قبلہ رخ ہیں", "id": "Anda menghadap kiblat",
        "ms": "Anda menghadap kiblat"],
    "Previous month": ["tr": "Önceki ay", "fr": "Mois précédent",
                       "ur": "پچھلا مہینہ", "id": "Bulan sebelumnya",
                       "ms": "Bulan sebelumnya"],
    "Next month": ["tr": "Sonraki ay", "fr": "Mois suivant",
                   "ur": "اگلا مہینہ", "id": "Bulan berikutnya",
                   "ms": "Bulan seterusnya"],
    "Close": ["tr": "Kapat", "fr": "Fermer", "ur": "بند کریں",
              "id": "Tutup", "ms": "Tutup"],    "Yesterday — makeup": ["tr": "Dün — kaza", "fr": "Hier — rattrapage",
                           "ur": "کل — قضا", "id": "Kemarin — qada",
                           "ms": "Semalam — qada"],
    "Notifications are off — the session runs in-app without alerts": [
        "tr": "Bildirimler kapalı — oturum uyarısız uygulama içinde çalışır",
        "fr": "Notifications désactivées — la session tourne dans l'app sans alertes",
        "ur": "اطلاعات بند ہیں — سیشن ایپ میں بغیر الرٹ چلے گا",
        "id": "Notifikasi mati — sesi berjalan di aplikasi tanpa peringatan",
        "ms": "Pemberitahuan mati — sesi berjalan dalam aplikasi tanpa amaran"],
    "Notifications are off in iOS Settings — session started without alerts": [
        "tr": "Bildirimler iOS Ayarlarında kapalı — oturum uyarısız başladı",
        "fr": "Notifications désactivées dans Réglages iOS — session démarrée sans alertes",
        "ur": "iOS ترتیبات میں اطلاعات بند ہیں — سیشن بغیر الرٹ شروع ہوا",
        "id": "Notifikasi mati di Pengaturan iOS — sesi dimulai tanpa peringatan",
        "ms": "Pemberitahuan mati dalam Tetapan iOS — sesi bermula tanpa amaran"],
    "Clear count": ["tr": "Sayacı sıfırla", "fr": "Effacer le compteur",
                    "ur": "گنتی صاف کریں", "id": "Hapus hitungan",
                    "ms": "Kosongkan kiraan"],
    "Save edit": ["tr": "Düzenlemeyi kaydet", "fr": "Enregistrer",
                  "ur": "ترمیم محفوظ کریں", "id": "Simpan editan",
                  "ms": "Simpan suntingan"],
    "Edit": ["tr": "Düzenle", "fr": "Modifier", "ur": "ترمیم",
             "id": "Edit", "ms": "Sunting"],
    "Saved — enable Prayer alerts for this to notify you": [
        "tr": "Kaydedildi — bildirim için Namaz uyarılarını açın",
        "fr": "Enregistré — activez les alertes de prière pour être notifié",
        "ur": "محفوظ ہو گیا — اطلاع کے لیے نماز الرٹ فعال کریں",
        "id": "Tersimpan — aktifkan peringatan Salat agar Anda diberi tahu",
        "ms": "Disimpan — hidupkan amaran Solat untuk dimaklumkan"],
    "Notifications are blocked in iOS Settings — enable them there first": [
        "tr": "Bildirimler iOS Ayarlarında engelli — önce oradan açın",
        "fr": "Notifications bloquées dans Réglages iOS — activez-les d'abord là-bas",
        "ur": "iOS ترتیبات میں اطلاعات بند ہیں — پہلے وہاں سے فعال کریں",
        "id": "Notifikasi diblokir di Pengaturan iOS — aktifkan dulu di sana",
        "ms": "Pemberitahuan disekat dalam Tetapan iOS — hidupkan dahulu di sana"],
    "This device has no compass sensor — showing the bearing from your city only": [
        "tr": "Bu cihazda pusula yok — yalnızca şehrinizden yön gösteriliyor",
        "fr": "Cet appareil n'a pas de boussole — direction depuis votre ville seulement",
        "ur": "اس ڈیوائس میں قطب نما نہیں — صرف آپ کے شہر سے سمت دکھائی جا رہی ہے",
        "id": "Perangkat ini tidak punya kompas — hanya arah dari kota Anda",
        "ms": "Peranti ini tiada kompas — hanya arah dari bandar anda"],
    "Waiting for the live compass…": [
        "tr": "Canlı pusula bekleniyor…", "fr": "En attente de la boussole…",
        "ur": "لائیو قطب نما کا انتظار…", "id": "Menunggu kompas langsung…",
        "ms": "Menunggu kompas langsung…"],
    "Khatma days unlock when Ramadan starts — future days cannot be marked done": [
        "tr": "Hatim günleri Ramazan başlayınca açılır — gelecek günler işaretlenemez",
        "fr": "Les jours de khatma se débloquent au Ramadan — les jours futurs ne peuvent pas être marqués",
        "ur": "ختم کے دن رمضان شروع ہونے پر کھلیں گے — مستقبل کے دن مکمل نہیں ہو سکتے",
        "id": "Hari khatam terbuka saat Ramadan mulai — hari mendatang tidak bisa ditandai selesai",
        "ms": "Hari khatam dibuka apabila Ramadan bermula — hari akan datang tidak boleh ditanda selesai"],
    "◆ Selected surah": ["tr": "◆ Seçili sure", "fr": "◆ Sourate choisie",
                         "ur": "◆ منتخب سورہ", "id": "◆ Surah terpilih",
                         "ms": "◆ Surah dipilih"],
    "Your current location needs refreshing — tap Use my location": [
        "tr": "Konumunuzun yenilenmesi gerekiyor — Konumumu kullan'a dokunun",
        "fr": "Votre position doit être actualisée — touchez Utiliser ma position",
        "ur": "آپ کے مقام کو تازہ کرنا ضروری ہے — میرا مقام استعمال کریں دبائیں",
        "id": "Lokasi Anda perlu diperbarui — ketuk Gunakan lokasi saya",
        "ms": "Lokasi anda perlu dikemas kini — ketik Guna lokasi saya"],
    " — refreshing now in case you travelled": [
        "tr": " — seyahat ettiyseniz diye şimdi yenileniyor",
        "fr": " — actualisation en cours au cas où vous auriez voyagé",
        "ur": " — سفر کی صورت میں ابھی تازہ کیا جا رہا ہے",
        "id": " — diperbarui sekarang jika Anda bepergian",
        "ms": " — dikemas kini sekarang jika anda melancong"],
    "Features working on your device": [
        "tr": "Cihazınızda çalışan özellikler",
        "fr": "Fonctionnalités actives sur votre appareil",
        "ur": "آپ کی ڈیوائس پر کام کرنے والی خصوصیات",
        "id": "Fitur yang bekerja di perangkat Anda",
        "ms": "Ciri yang berfungsi pada peranti anda"],
    "Play": ["tr": "Oynat", "fr": "Lecture", "ur": "چلائیں",
             "id": "Putar", "ms": "Main"],
    "Pause": ["tr": "Duraklat", "fr": "Pause", "ur": "روکیں",
              "id": "Jeda", "ms": "Jeda"],
    "Approximate waveform shape — streaming or long recording": [
        "tr": "Yaklaşık dalga şekli — akış veya uzun kayıt",
        "fr": "Forme d'onde approximative — streaming ou long enregistrement",
        "ur": "تقریبی ویو شکل — اسٹریمنگ یا طویل ریکارڈنگ",
        "id": "Bentuk gelombang perkiraan — streaming atau rekaman panjang",
        "ms": "Bentuk gelombang anggaran — penstriman atau rakaman panjang"],
    "Switching reciter keeps the same ayah approximately": [
        "tr": "Kâri değişince yaklaşık aynı ayetten devam eder",
        "fr": "Changer de récitateur reprend approximativement au même verset",
        "ur": "قاری بدلنے پر تقریباً وہی آیت جاری رہتی ہے",
        "id": "Berganti qari melanjutkan kira-kira dari ayat yang sama",
        "ms": "Menukar qari menyambung kira-kira dari ayat yang sama"],
    "Note: this backup contains your precise current-location coordinates — only share it with people you trust": [
        "tr": "Not: bu yedek tam konum koordinatlarınızı içerir — yalnızca güvendiğiniz kişilerle paylaşın",
        "fr": "Note : cette sauvegarde contient vos coordonnées précises — ne la partagez qu'avec des personnes de confiance",
        "ur": "نوٹ: اس بیک اپ میں آپ کے درست مقام کے کوآرڈینیٹس ہیں — صرف قابل اعتماد لوگوں سے شیئر کریں",
        "id": "Catatan: cadangan ini berisi koordinat lokasi tepat Anda — bagikan hanya ke orang tepercaya",
        "ms": "Nota: sandaran ini mengandungi koordinat lokasi tepat anda — kongsi hanya dengan orang dipercayai"],
]

/// «Today» in the SELECTED CITY's time zone (build 92, BIG13): adhkar,
/// wird, Ramadan and day counters must roll over at the city's
/// midnight, not the device's — choosing London on a Cairo phone
/// previously reset adhkar at Cairo midnight while prayer times
/// already followed London.
enum CityDay {
    static var timeZone: TimeZone { Prefs.city.timeZone }
    static var gregorian: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }
    static var hijri: Calendar {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = timeZone
        return cal
    }
    static func key(_ date: Date = Date()) -> String {
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func startOfDay(_ date: Date = Date()) -> Date {
        gregorian.startOfDay(for: date)
    }
    static func addingDays(_ days: Int, to date: Date) -> Date {
        gregorian.date(byAdding: .day, value: days, to: date) ?? date
    }
    /// Deterministic day number in the city's zone (verse/dhikr of day).
    static var ordinal: Int {
        gregorian.ordinality(of: .day, in: .era, for: Date()) ?? 1
    }
}

/// Prayer times computed ONCE per day/city/method and cached
/// (build 92, BIG3): countdown leaves used to recompute the solar
/// maths every second inside whole-card TimelineViews.
/// Also owns two correctness rules the raw calculator cannot express
/// from here (SMALL-app16): the manual minute adjustment shifts the
/// five prayers but never sunrise (a time mark, not a prayer), and
/// polar latitudes where the sun never rises/sets fall back to the
/// nearest-latitude rule (48.5°) instead of silently returning
/// midnight for the missing times. The same rules belong in
/// Shared/PrayerCalculator so widgets/settings inherit them.
enum PrayerDayCache {
    struct Day {
        let times: DayPrayerTimes
        let polarFallback: Bool
    }
    private static var cache: [String: Day] = [:]
    private static let lock = NSLock()

    static func day(calc: PrayerCalculator = Prefs.calculator, on date: Date) -> Day {
        var cityCal = Calendar(identifier: .gregorian)
        cityCal.timeZone = calc.timeZone
        let c = cityCal.dateComponents([.year, .month, .day], from: date)
        let key = "\(calc.latitude),\(calc.longitude),\(calc.method.rawValue),"
            + "\(calc.madhab.rawValue),\(calc.timeZone.identifier),\(calc.minuteAdjustment),"
            + "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
        lock.lock()
        if let hit = cache[key] { lock.unlock(); return hit }
        lock.unlock()

        var raw = calc
        raw.minuteAdjustment = 0
        var result = raw.times(on: date)
        var polar = Prayer.allCases.contains { result.times[$0] == nil }
        if polar {
            // Aqrab al-Ayyam / nearest latitude: keep longitude and
            // zone, clamp latitude to where day/night still divide.
            var clamped = PrayerCalculator(
                latitude: calc.latitude < 0 ? -48.5 : 48.5,
                longitude: calc.longitude, method: calc.method,
                madhab: calc.madhab, timeZone: calc.timeZone,
                minuteAdjustment: 0)
            clamped.timeZone = calc.timeZone
            result = clamped.times(on: date)
            polar = true
        }
        if calc.minuteAdjustment != 0 {
            var shifted = result.times
            for prayer in Prayer.allCases where prayer.isPrayer {
                if let time = shifted[prayer] {
                    shifted[prayer] = time.addingTimeInterval(
                        Double(calc.minuteAdjustment) * 60)
                }
            }
            result = DayPrayerTimes(date: result.date, times: shifted)
        }
        let day = Day(times: result, polarFallback: polar)
        lock.lock()
        if cache.count > 64 { cache.removeAll() }
        cache[key] = day
        lock.unlock()
        return day
    }

    static func times(calc: PrayerCalculator = Prefs.calculator, on date: Date) -> DayPrayerTimes {
        day(calc: calc, on: date).times
    }

    /// Next/previous from cached days only — no solar recomputation.
    static func nextAndPrevious(calc: PrayerCalculator = Prefs.calculator,
                                at now: Date) -> (next: (Prayer, Date), previous: (Prayer, Date)?) {
        let today = times(calc: calc, on: now)
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > now {
            let previous = today.ordered.last { $0.prayer.isPrayer && $0.time <= now }
            if let previous { return ((entry.prayer, entry.time), (previous.prayer, previous.time)) }
            var cityCal = Calendar(identifier: .gregorian)
            cityCal.timeZone = calc.timeZone
            let yesterday = cityCal.date(byAdding: .day, value: -1, to: now) ?? now
            let isha = times(calc: calc, on: yesterday).time(for: .isha)
            return ((entry.prayer, entry.time), (.isha, isha))
        }
        var cityCal = Calendar(identifier: .gregorian)
        cityCal.timeZone = calc.timeZone
        let tomorrow = cityCal.date(byAdding: .day, value: 1, to: now) ?? now
        return ((.fajr, times(calc: calc, on: tomorrow).time(for: .fajr)),
                (.isha, today.time(for: .isha)))
    }

    static var polarFallbackToday: Bool { day(on: Date()).polarFallback }
    static var polarNote: String {
        biText("خط عرض قطبي: المواقيت محسوبة بقاعدة أقرب خط عرض (٤٨٫٥°) لأن الشمس لا تشرق/تغرب هنا في هذا اليوم",
               "Polar latitude: times use the nearest-latitude rule (48.5°) because the sun does not rise/set here today")
    }
}

/// Per-launch UI state (build 92, MED-app24): mushaf search and the
/// prayer table tab survive tab switches within a launch but reset
/// on the next launch instead of persisting forever in AppStorage.
enum SessionState {
    static var mushafQuery = ""
    static var prayerTblTab = 0
}

/// Isolated ticking leaf (build 92, BIG3): only this small subtree
/// rebuilds per interval, and the loop pauses when the page is
/// inactive (other tab / sheet / intro), the view scrolls offscreen,
/// or the app leaves the foreground. Replaces whole-card
/// TimelineViews that rebuilt gradients, strips and prayer maths
/// every second even under a sheet.
struct ActiveTicker<Content: View>: View {
    let interval: TimeInterval
    @ViewBuilder var content: (Date) -> Content
    @Environment(\.pageIsActive) private var pageIsActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var now = Date()
    @State private var visible = false
    /// Scroll visibility (build 95): onAppear alone kept ticking
    /// countdowns that had scrolled offscreen inside a lazy stack.
    /// Starts true so non-scroll hosts still run; the gate reports
    /// false once the leaf leaves the viewport (iOS 18) and falls
    /// back to appear/disappear on iOS 17.
    @State private var scrollVisible = true
    @State private var retained = false

    /// Live on the active page, or inside the topmost sheet
    /// (sheetDepth > 0) even though the covered page reports
    /// pageIsActive == false; paused under a sheet/intro/offscreen.
    private var running: Bool {
        visible && scrollVisible && scenePhase == .active
            && sheets.depth <= sheetDepth
            && (pageIsActive || sheetDepth > 0)
    }
    /// Sheet-monitor subscription only while this ticker could
    /// actually run (build 97): an offscreen/inactive ticker
    /// no longer keeps the monitor polling. While covered by
    /// a sheet it stays subscribed (wanted stays true) so the
    /// uncover is detected; when the host page itself reports
    /// inactive under its own sheet, that flip re-subscribes
    /// on close.
    private var retainWanted: Bool {
        visible && scrollVisible && scenePhase == .active
            && (pageIsActive || sheetDepth > 0)
    }

    var body: some View {
        content(now)
            .scrollVisibilityGate($scrollVisible)
            .onAppear { visible = true; now = Date() }
            .onDisappear {
                visible = false
                // Synchronous release: the retainWanted task
                // is torn down with the view and may never run
                // its release branch, which would keep the
                // sheet monitor polling forever (build 97).
                if retained { retained = false; sheets.release() }
            }
            .task(id: retainWanted) {
                if retainWanted && !retained {
                    retained = true; sheets.retain()
                } else if !retainWanted && retained {
                    retained = false; sheets.release()
                }
            }
            .task(id: running) {
                guard running else { return }
                now = Date()
                while !Task.isCancelled {
                    let step = max(0.2, interval)
                    try? await Task.sleep(nanoseconds: UInt64(step * 1_000_000_000))
                    if Task.isCancelled { break }
                    now = Date()
                }
            }
    }
}

/// Countdown text with digits in the app language (Fmt.countdown
/// always renders Western digits — SMALL-app10).
func localCountdown(_ seconds: TimeInterval) -> String {
    let s = max(0, Int(seconds.isFinite ? seconds : 0))
    func two(_ v: Int) -> String { v < 10 ? "\(L10n.num(0))\(L10n.num(v))" : L10n.num(v) }
    return "\(L10n.num(s / 3600)):\(two((s % 3600) / 60)):\(two(s % 60))"
}

/// CountdownText (Theme.swift) with a scroll-visibility gate:
/// offscreen it renders one static label instead of a 1s
/// TimelineView (build 95 offscreen-countdown item). State is
/// local to this leaf, so gating never redraws the host card.
struct GatedCountdown: View {
    let target: Date
    var size: CGFloat = 14
    @State private var visible = true
    var body: some View {
        Group {
            if visible {
                CountdownText(target: target, size: size)
            } else {
                Text(localCountdown(target.timeIntervalSinceNow))
                    .font(AppFont.ui(size: size, weight: .bold))
                    .monospacedDigit()
            }
        }
        .scrollVisibilityGate($visible)
    }
}

/// Text that scales with Dynamic Type (capped so card layouts hold),
/// for headings/labels that used fixed AppFont sizes (BIG15).
struct DynText: View {
    let text: String
    var size: CGFloat = 17
    var weight: Font.Weight = .regular
    var quran = false
    var body: some View {
        // AppFont already scales with Dynamic Type via
        // UIFontMetrics (capped per tier); multiplying by a
        // @ScaledMetric here scaled twice and clipped cards at
        // accessibility sizes (build 94).
        Text(text)
            .font(quran ? AppFont.quran(size: size)
                        : AppFont.ui(size: size, weight: weight))
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Real, computed home data shared by both interfaces. No placeholder values:
/// every number below comes from the prayer calculator, the Hijri calendar,
/// or counters the user actually advanced on this device.
enum HomeData {
    static var greeting: String {
        let h = CityDay.gregorian.component(.hour, from: Date())
        let base = h < 12 ? L10n.t("goodMorning")
            : h < 18 ? L10n.t("goodDay") : L10n.t("goodEvening")
        // Verified-account greeting, wired (build 95): a restored
        // backup can carry accountName + accountVerified; when both
        // are present the home greeting uses the name instead of
        // the perks-page greeting being unreachable dead code.
        let name = (UserDefaults.standard.string(forKey: "accountName") ?? "")
            .trimmingCharacters(in: .whitespaces)
        if UserDefaults.standard.bool(forKey: "accountVerified"),
           !name.isEmpty {
            return "\(base)، \(name)"
        }
        return base
    }

    /// Duha (sunrise + 20 min), Islamic midnight and last third of the night,
    /// computed from today's Maghrib and tomorrow's Fajr.
    static func nightMarks() -> (duha: Date, midnight: Date, lastThird: Date) {
        let today = PrayerDayCache.times(on: Date())
        let tomorrow = PrayerDayCache.times(on: CityDay.addingDays(1, to: Date()))
        let maghrib = today.time(for: .maghrib)
        let fajr = tomorrow.time(for: .fajr)
        let night = max(0, fajr.timeIntervalSince(maghrib))
        return (today.time(for: .sunrise).addingTimeInterval(20 * 60),
                maghrib.addingTimeInterval(night / 2),
                maghrib.addingTimeInterval(night * 2 / 3))
    }

    static func prayersPassed() -> Int {
        PrayerDayCache.times(on: Date()).ordered
            .filter { $0.prayer.isPrayer && $0.time <= Date() }.count
    }

    /// City-zone day key: adhkar/wird/salawat counters roll over at
    /// the selected city's midnight (BIG13).
    static var todayKey: String { CityDay.key() }

    /// Daily wird goal = the khatma plan's pages/day. Legacy plans
    /// stored 4/2/20 pages for month/two-months/Ramadan, which never
    /// finish 604 pages in that span; map them to 21/11/21.
    static var wirdGoal: Int {
        let stored = UserDefaults.standard.object(forKey: "khatmaPlanPages") as? Int ?? 21
        let name = UserDefaults.standard.string(forKey: "khatmaPlanName") ?? ""
        if stored == 4 && name.contains("شهر") && !name.contains("شهرين") { return 21 }
        if stored == 2 && name.contains("شهرين") { return 11 }
        if stored == 20 && name.contains("رمضان") { return 21 }
        return max(1, stored)
    }

    /// Wird pages read today — one source of truth, the same counter
    /// the khatma sheet advances (was a separate capped-at-4 counter).
    static var wirdPages: Int {
        UserDefaults.standard.string(forKey: "khatmaWirdDate") == todayKey
            ? UserDefaults.standard.integer(forKey: "khatmaWirdToday") : 0
    }

    static func addWirdPage() {
        UserDefaults.standard.set(todayKey, forKey: "khatmaWirdDate")
        UserDefaults.standard.set(wirdPages + 1, forKey: "khatmaWirdToday")
    }

    /// Morning + evening adhkar completion from the real tap
    /// counters, including taps not yet flushed to defaults
    /// (build 106 — progress no longer lags the sheet).
    static func adhkarProgress() -> (done: Int, total: Int) {
        let counts = DhikrCounts.today
        let items = AdhkarData.items(for: "morning") + AdhkarData.items(for: "evening")
        let done = items.reduce(0) { $0 + min(counts[$1.id] ?? 0, $1.target) }
        let total = items.reduce(0) { $0 + $1.target }
        return (done, max(1, total))
    }

    /// Morning adhkar in the morning, evening later (build 106).
    static var adhkarByTime: String {
        let h = CityDay.gregorian.component(.hour, from: Date())
        return (4..<15).contains(h) ? "morning" : "evening"
    }

    static func hijriDay(_ date: Date = Date()) -> Int {
        CityDay.hijri.component(.day, from: date)
    }

    /// Days until the next white day (13th) when not inside 13–15.
    static func daysToWhiteDays() -> Int {
        let day = hijriDay()
        if (13...15).contains(day) { return 0 }
        if day < 13 { return 13 - day }
        // Next month: scan forward by city-zone days.
        for offset in 1...32 {
            if hijriDay(CityDay.addingDays(offset, to: Date())) == 13 { return offset }
        }
        return 0
    }

    /// Verse-of-the-day pool: curated (surah, ayah) references
    /// resolved from quran.json itself (build 92, SMALL-app12) —
    /// was 7 hard-coded texts with Al-Baqarah 153 duplicated.
    /// Deterministic by city-zone day; text follows the one basmala
    /// rule (displayAyah: no basmala prefix on a copied ayah).
    static let verseRefs: [(Int, Int)] = [
        (94, 6), (13, 28), (20, 114), (2, 153), (2, 152), (65, 2),
        (2, 286), (3, 139), (3, 160), (8, 46), (9, 51), (10, 62),
        (11, 88), (12, 87), (14, 7), (16, 97), (17, 82), (18, 10),
        (21, 87), (22, 78), (24, 35), (25, 74), (29, 69), (30, 21),
        (31, 17), (33, 56), (36, 82), (39, 53), (40, 60), (41, 30),
        (42, 19), (46, 13), (47, 7), (49, 13), (51, 56), (55, 13),
        (57, 4), (59, 22), (62, 10), (64, 11), (65, 3), (67, 2),
        (73, 8), (76, 9), (78, 9), (87, 14), (89, 27), (93, 5),
        (94, 5), (95, 4), (96, 5), (99, 7), (103, 3), (108, 2),
        (112, 1), (113, 1), (114, 1), (2, 45), (3, 200), (4, 103)
    ]
    /// Embedded verse pool (build 99, BIG2): the 60 curated
    /// verses with their surah names, extracted from
    /// quran.json at build time. Home no longer decodes the
    /// whole mushaf on the main thread to show one verse.
    private static let verses: [(String, String, String, Int)] = [
        ("إِنَّ مَعَ ٱلْعُسْرِ يُسْرًۭا", "الشَّرۡحِ", "Ash-Sharh", 6),
        ("ٱلَّذِينَ ءَامَنُوا۟ وَتَطْمَئِنُّ قُلُوبُهُم بِذِكْرِ ٱللَّهِ ۗ أَلَا بِذِكْرِ ٱللَّهِ تَطْمَئِنُّ ٱلْقُلُوبُ", "الرَّعۡدِ", "Ar-Ra'd", 28),
        ("فَتَعَٰلَى ٱللَّهُ ٱلْمَلِكُ ٱلْحَقُّ ۗ وَلَا تَعْجَلْ بِٱلْقُرْءَانِ مِن قَبْلِ أَن يُقْضَىٰٓ إِلَيْكَ وَحْيُهُۥ ۖ وَقُل رَّبِّ زِدْنِى عِلْمًۭا", "طه", "Taa-Haa", 114),
        ("يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ ٱسْتَعِينُوا۟ بِٱلصَّبْرِ وَٱلصَّلَوٰةِ ۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّٰبِرِينَ", "البَقَرَةِ", "Al-Baqara", 153),
        ("فَٱذْكُرُونِىٓ أَذْكُرْكُمْ وَٱشْكُرُوا۟ لِى وَلَا تَكْفُرُونِ", "البَقَرَةِ", "Al-Baqara", 152),
        ("فَإِذَا بَلَغْنَ أَجَلَهُنَّ فَأَمْسِكُوهُنَّ بِمَعْرُوفٍ أَوْ فَارِقُوهُنَّ بِمَعْرُوفٍۢ وَأَشْهِدُوا۟ ذَوَىْ عَدْلٍۢ مِّنكُمْ وَأَقِيمُوا۟ ٱلشَّهَٰدَةَ لِلَّهِ ۚ ذَٰلِكُمْ يُوعَظُ بِهِۦ مَن كَانَ يُؤْمِنُ بِٱللَّهِ وَٱلْيَوْمِ ٱلْءَاخِرِ ۚ وَمَن يَتَّقِ ٱللَّهَ يَجْعَل لَّهُۥ مَخْرَجًۭا", "الطَّلَاقِ", "At-Talaaq", 2),
        ("لَا يُكَلِّفُ ٱللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا ٱكْتَسَبَتْ ۗ رَبَّنَا لَا تُؤَاخِذْنَآ إِن نَّسِينَآ أَوْ أَخْطَأْنَا ۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَآ إِصْرًۭا كَمَا حَمَلْتَهُۥ عَلَى ٱلَّذِينَ مِن قَبْلِنَا ۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِۦ ۖ وَٱعْفُ عَنَّا وَٱغْفِرْ لَنَا وَٱرْحَمْنَآ ۚ أَنتَ مَوْلَىٰنَا فَٱنصُرْنَا عَلَى ٱلْقَوْمِ ٱلْكَٰفِرِينَ", "البَقَرَةِ", "Al-Baqara", 286),
        ("وَلَا تَهِنُوا۟ وَلَا تَحْزَنُوا۟ وَأَنتُمُ ٱلْأَعْلَوْنَ إِن كُنتُم مُّؤْمِنِينَ", "آلِ عِمۡرَانَ", "Aal-i-Imraan", 139),
        ("إِن يَنصُرْكُمُ ٱللَّهُ فَلَا غَالِبَ لَكُمْ ۖ وَإِن يَخْذُلْكُمْ فَمَن ذَا ٱلَّذِى يَنصُرُكُم مِّنۢ بَعْدِهِۦ ۗ وَعَلَى ٱللَّهِ فَلْيَتَوَكَّلِ ٱلْمُؤْمِنُونَ", "آلِ عِمۡرَانَ", "Aal-i-Imraan", 160),
        ("وَأَطِيعُوا۟ ٱللَّهَ وَرَسُولَهُۥ وَلَا تَنَٰزَعُوا۟ فَتَفْشَلُوا۟ وَتَذْهَبَ رِيحُكُمْ ۖ وَٱصْبِرُوٓا۟ ۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّٰبِرِينَ", "الأَنفَالِ", "Al-Anfaal", 46),
        ("قُل لَّن يُصِيبَنَآ إِلَّا مَا كَتَبَ ٱللَّهُ لَنَا هُوَ مَوْلَىٰنَا ۚ وَعَلَى ٱللَّهِ فَلْيَتَوَكَّلِ ٱلْمُؤْمِنُونَ", "التَّوۡبَةِ", "At-Tawba", 51),
        ("أَلَآ إِنَّ أَوْلِيَآءَ ٱللَّهِ لَا خَوْفٌ عَلَيْهِمْ وَلَا هُمْ يَحْزَنُونَ", "يُونُسَ", "Yunus", 62),
        ("قَالَ يَٰقَوْمِ أَرَءَيْتُمْ إِن كُنتُ عَلَىٰ بَيِّنَةٍۢ مِّن رَّبِّى وَرَزَقَنِى مِنْهُ رِزْقًا حَسَنًۭا ۚ وَمَآ أُرِيدُ أَنْ أُخَالِفَكُمْ إِلَىٰ مَآ أَنْهَىٰكُمْ عَنْهُ ۚ إِنْ أُرِيدُ إِلَّا ٱلْإِصْلَٰحَ مَا ٱسْتَطَعْتُ ۚ وَمَا تَوْفِيقِىٓ إِلَّا بِٱللَّهِ ۚ عَلَيْهِ تَوَكَّلْتُ وَإِلَيْهِ أُنِيبُ", "هُودٍ", "Hud", 88),
        ("يَٰبَنِىَّ ٱذْهَبُوا۟ فَتَحَسَّسُوا۟ مِن يُوسُفَ وَأَخِيهِ وَلَا تَا۟يْـَٔسُوا۟ مِن رَّوْحِ ٱللَّهِ ۖ إِنَّهُۥ لَا يَا۟يْـَٔسُ مِن رَّوْحِ ٱللَّهِ إِلَّا ٱلْقَوْمُ ٱلْكَٰفِرُونَ", "يُوسُفَ", "Yusuf", 87),
        ("وَإِذْ تَأَذَّنَ رَبُّكُمْ لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ ۖ وَلَئِن كَفَرْتُمْ إِنَّ عَذَابِى لَشَدِيدٌۭ", "إِبۡرَاهِيمَ", "Ibrahim", 7),
        ("مَنْ عَمِلَ صَٰلِحًۭا مِّن ذَكَرٍ أَوْ أُنثَىٰ وَهُوَ مُؤْمِنٌۭ فَلَنُحْيِيَنَّهُۥ حَيَوٰةًۭ طَيِّبَةًۭ ۖ وَلَنَجْزِيَنَّهُمْ أَجْرَهُم بِأَحْسَنِ مَا كَانُوا۟ يَعْمَلُونَ", "النَّحۡلِ", "An-Nahl", 97),
        ("وَنُنَزِّلُ مِنَ ٱلْقُرْءَانِ مَا هُوَ شِفَآءٌۭ وَرَحْمَةٌۭ لِّلْمُؤْمِنِينَ ۙ وَلَا يَزِيدُ ٱلظَّٰلِمِينَ إِلَّا خَسَارًۭا", "الإِسۡرَاءِ", "Al-Israa", 82),
        ("إِذْ أَوَى ٱلْفِتْيَةُ إِلَى ٱلْكَهْفِ فَقَالُوا۟ رَبَّنَآ ءَاتِنَا مِن لَّدُنكَ رَحْمَةًۭ وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًۭا", "الكَهۡفِ", "Al-Kahf", 10),
        ("وَذَا ٱلنُّونِ إِذ ذَّهَبَ مُغَٰضِبًۭا فَظَنَّ أَن لَّن نَّقْدِرَ عَلَيْهِ فَنَادَىٰ فِى ٱلظُّلُمَٰتِ أَن لَّآ إِلَٰهَ إِلَّآ أَنتَ سُبْحَٰنَكَ إِنِّى كُنتُ مِنَ ٱلظَّٰلِمِينَ", "الأَنبِيَاءِ", "Al-Anbiyaa", 87),
        ("وَجَٰهِدُوا۟ فِى ٱللَّهِ حَقَّ جِهَادِهِۦ ۚ هُوَ ٱجْتَبَىٰكُمْ وَمَا جَعَلَ عَلَيْكُمْ فِى ٱلدِّينِ مِنْ حَرَجٍۢ ۚ مِّلَّةَ أَبِيكُمْ إِبْرَٰهِيمَ ۚ هُوَ سَمَّىٰكُمُ ٱلْمُسْلِمِينَ مِن قَبْلُ وَفِى هَٰذَا لِيَكُونَ ٱلرَّسُولُ شَهِيدًا عَلَيْكُمْ وَتَكُونُوا۟ شُهَدَآءَ عَلَى ٱلنَّاسِ ۚ فَأَقِيمُوا۟ ٱلصَّلَوٰةَ وَءَاتُوا۟ ٱلزَّكَوٰةَ وَٱعْتَصِمُوا۟ بِٱللَّهِ هُوَ مَوْلَىٰكُمْ ۖ فَنِعْمَ ٱلْمَوْلَىٰ وَنِعْمَ ٱلنَّصِيرُ", "الحَجِّ", "Al-Hajj", 78),
        ("۞ ٱللَّهُ نُورُ ٱلسَّمَٰوَٰتِ وَٱلْأَرْضِ ۚ مَثَلُ نُورِهِۦ كَمِشْكَوٰةٍۢ فِيهَا مِصْبَاحٌ ۖ ٱلْمِصْبَاحُ فِى زُجَاجَةٍ ۖ ٱلزُّجَاجَةُ كَأَنَّهَا كَوْكَبٌۭ دُرِّىٌّۭ يُوقَدُ مِن شَجَرَةٍۢ مُّبَٰرَكَةٍۢ زَيْتُونَةٍۢ لَّا شَرْقِيَّةٍۢ وَلَا غَرْبِيَّةٍۢ يَكَادُ زَيْتُهَا يُضِىٓءُ وَلَوْ لَمْ تَمْسَسْهُ نَارٌۭ ۚ نُّورٌ عَلَىٰ نُورٍۢ ۗ يَهْدِى ٱللَّهُ لِنُورِهِۦ مَن يَشَآءُ ۚ وَيَضْرِبُ ٱللَّهُ ٱلْأَمْثَٰلَ لِلنَّاسِ ۗ وَٱللَّهُ بِكُلِّ شَىْءٍ عَلِيمٌۭ", "النُّورِ", "An-Noor", 35),
        ("وَٱلَّذِينَ يَقُولُونَ رَبَّنَا هَبْ لَنَا مِنْ أَزْوَٰجِنَا وَذُرِّيَّٰتِنَا قُرَّةَ أَعْيُنٍۢ وَٱجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا", "الفُرۡقَانِ", "Al-Furqaan", 74),
        ("وَٱلَّذِينَ جَٰهَدُوا۟ فِينَا لَنَهْدِيَنَّهُمْ سُبُلَنَا ۚ وَإِنَّ ٱللَّهَ لَمَعَ ٱلْمُحْسِنِينَ", "العَنكَبُوتِ", "Al-Ankaboot", 69),
        ("وَمِنْ ءَايَٰتِهِۦٓ أَنْ خَلَقَ لَكُم مِّنْ أَنفُسِكُمْ أَزْوَٰجًۭا لِّتَسْكُنُوٓا۟ إِلَيْهَا وَجَعَلَ بَيْنَكُم مَّوَدَّةًۭ وَرَحْمَةً ۚ إِنَّ فِى ذَٰلِكَ لَءَايَٰتٍۢ لِّقَوْمٍۢ يَتَفَكَّرُونَ", "الرُّومِ", "Ar-Room", 21),
        ("يَٰبُنَىَّ أَقِمِ ٱلصَّلَوٰةَ وَأْمُرْ بِٱلْمَعْرُوفِ وَٱنْهَ عَنِ ٱلْمُنكَرِ وَٱصْبِرْ عَلَىٰ مَآ أَصَابَكَ ۖ إِنَّ ذَٰلِكَ مِنْ عَزْمِ ٱلْأُمُورِ", "لُقۡمَانَ", "Luqman", 17),
        ("إِنَّ ٱللَّهَ وَمَلَٰٓئِكَتَهُۥ يُصَلُّونَ عَلَى ٱلنَّبِىِّ ۚ يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ صَلُّوا۟ عَلَيْهِ وَسَلِّمُوا۟ تَسْلِيمًا", "الأَحۡزَابِ", "Al-Ahzaab", 56),
        ("إِنَّمَآ أَمْرُهُۥٓ إِذَآ أَرَادَ شَيْـًٔا أَن يَقُولَ لَهُۥ كُن فَيَكُونُ", "يسٓ", "Yaseen", 82),
        ("۞ قُلْ يَٰعِبَادِىَ ٱلَّذِينَ أَسْرَفُوا۟ عَلَىٰٓ أَنفُسِهِمْ لَا تَقْنَطُوا۟ مِن رَّحْمَةِ ٱللَّهِ ۚ إِنَّ ٱللَّهَ يَغْفِرُ ٱلذُّنُوبَ جَمِيعًا ۚ إِنَّهُۥ هُوَ ٱلْغَفُورُ ٱلرَّحِيمُ", "الزُّمَرِ", "Az-Zumar", 53),
        ("وَقَالَ رَبُّكُمُ ٱدْعُونِىٓ أَسْتَجِبْ لَكُمْ ۚ إِنَّ ٱلَّذِينَ يَسْتَكْبِرُونَ عَنْ عِبَادَتِى سَيَدْخُلُونَ جَهَنَّمَ دَاخِرِينَ", "غَافِرٍ", "Ghafir", 60),
        ("إِنَّ ٱلَّذِينَ قَالُوا۟ رَبُّنَا ٱللَّهُ ثُمَّ ٱسْتَقَٰمُوا۟ تَتَنَزَّلُ عَلَيْهِمُ ٱلْمَلَٰٓئِكَةُ أَلَّا تَخَافُوا۟ وَلَا تَحْزَنُوا۟ وَأَبْشِرُوا۟ بِٱلْجَنَّةِ ٱلَّتِى كُنتُمْ تُوعَدُونَ", "فُصِّلَتۡ", "Fussilat", 30),
        ("ٱللَّهُ لَطِيفٌۢ بِعِبَادِهِۦ يَرْزُقُ مَن يَشَآءُ ۖ وَهُوَ ٱلْقَوِىُّ ٱلْعَزِيزُ", "الشُّورَىٰ", "Ash-Shura", 19),
        ("إِنَّ ٱلَّذِينَ قَالُوا۟ رَبُّنَا ٱللَّهُ ثُمَّ ٱسْتَقَٰمُوا۟ فَلَا خَوْفٌ عَلَيْهِمْ وَلَا هُمْ يَحْزَنُونَ", "الأَحۡقَافِ", "Al-Ahqaf", 13),
        ("يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوٓا۟ إِن تَنصُرُوا۟ ٱللَّهَ يَنصُرْكُمْ وَيُثَبِّتْ أَقْدَامَكُمْ", "مُحَمَّدٍ", "Muhammad", 7),
        ("يَٰٓأَيُّهَا ٱلنَّاسُ إِنَّا خَلَقْنَٰكُم مِّن ذَكَرٍۢ وَأُنثَىٰ وَجَعَلْنَٰكُمْ شُعُوبًۭا وَقَبَآئِلَ لِتَعَارَفُوٓا۟ ۚ إِنَّ أَكْرَمَكُمْ عِندَ ٱللَّهِ أَتْقَىٰكُمْ ۚ إِنَّ ٱللَّهَ عَلِيمٌ خَبِيرٌۭ", "الحُجُرَاتِ", "Al-Hujuraat", 13),
        ("وَمَا خَلَقْتُ ٱلْجِنَّ وَٱلْإِنسَ إِلَّا لِيَعْبُدُونِ", "الذَّارِيَاتِ", "Adh-Dhaariyat", 56),
        ("فَبِأَىِّ ءَالَآءِ رَبِّكُمَا تُكَذِّبَانِ", "الرَّحۡمَٰن", "Ar-Rahmaan", 13),
        ("هُوَ ٱلَّذِى خَلَقَ ٱلسَّمَٰوَٰتِ وَٱلْأَرْضَ فِى سِتَّةِ أَيَّامٍۢ ثُمَّ ٱسْتَوَىٰ عَلَى ٱلْعَرْشِ ۚ يَعْلَمُ مَا يَلِجُ فِى ٱلْأَرْضِ وَمَا يَخْرُجُ مِنْهَا وَمَا يَنزِلُ مِنَ ٱلسَّمَآءِ وَمَا يَعْرُجُ فِيهَا ۖ وَهُوَ مَعَكُمْ أَيْنَ مَا كُنتُمْ ۚ وَٱللَّهُ بِمَا تَعْمَلُونَ بَصِيرٌۭ", "الحَدِيدِ", "Al-Hadid", 4),
        ("هُوَ ٱللَّهُ ٱلَّذِى لَآ إِلَٰهَ إِلَّا هُوَ ۖ عَٰلِمُ ٱلْغَيْبِ وَٱلشَّهَٰدَةِ ۖ هُوَ ٱلرَّحْمَٰنُ ٱلرَّحِيمُ", "الحَشۡرِ", "Al-Hashr", 22),
        ("فَإِذَا قُضِيَتِ ٱلصَّلَوٰةُ فَٱنتَشِرُوا۟ فِى ٱلْأَرْضِ وَٱبْتَغُوا۟ مِن فَضْلِ ٱللَّهِ وَٱذْكُرُوا۟ ٱللَّهَ كَثِيرًۭا لَّعَلَّكُمْ تُفْلِحُونَ", "الجُمُعَةِ", "Al-Jumu'a", 10),
        ("مَآ أَصَابَ مِن مُّصِيبَةٍ إِلَّا بِإِذْنِ ٱللَّهِ ۗ وَمَن يُؤْمِنۢ بِٱللَّهِ يَهْدِ قَلْبَهُۥ ۚ وَٱللَّهُ بِكُلِّ شَىْءٍ عَلِيمٌۭ", "التَّغَابُنِ", "At-Taghaabun", 11),
        ("وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ ۚ وَمَن يَتَوَكَّلْ عَلَى ٱللَّهِ فَهُوَ حَسْبُهُۥٓ ۚ إِنَّ ٱللَّهَ بَٰلِغُ أَمْرِهِۦ ۚ قَدْ جَعَلَ ٱللَّهُ لِكُلِّ شَىْءٍۢ قَدْرًۭا", "الطَّلَاقِ", "At-Talaaq", 3),
        ("ٱلَّذِى خَلَقَ ٱلْمَوْتَ وَٱلْحَيَوٰةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًۭا ۚ وَهُوَ ٱلْعَزِيزُ ٱلْغَفُورُ", "المُلۡكِ", "Al-Mulk", 2),
        ("وَٱذْكُرِ ٱسْمَ رَبِّكَ وَتَبَتَّلْ إِلَيْهِ تَبْتِيلًۭا", "المُزَّمِّلِ", "Al-Muzzammil", 8),
        ("إِنَّمَا نُطْعِمُكُمْ لِوَجْهِ ٱللَّهِ لَا نُرِيدُ مِنكُمْ جَزَآءًۭ وَلَا شُكُورًا", "الإِنسَانِ", "Al-Insaan", 9),
        ("وَجَعَلْنَا نَوْمَكُمْ سُبَاتًۭا", "النَّبَإِ", "An-Naba", 9),
        ("قَدْ أَفْلَحَ مَن تَزَكَّىٰ", "الأَعۡلَىٰ", "Al-A'laa", 14),
        ("يَٰٓأَيَّتُهَا ٱلنَّفْسُ ٱلْمُطْمَئِنَّةُ", "الفَجۡرِ", "Al-Fajr", 27),
        ("وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰٓ", "الضُّحَىٰ", "Ad-Dhuhaa", 5),
        ("فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا", "الشَّرۡحِ", "Ash-Sharh", 5),
        ("لَقَدْ خَلَقْنَا ٱلْإِنسَٰنَ فِىٓ أَحْسَنِ تَقْوِيمٍۢ", "التِّينِ", "At-Tin", 4),
        ("عَلَّمَ ٱلْإِنسَٰنَ مَا لَمْ يَعْلَمْ", "العَلَقِ", "Al-Alaq", 5),
        ("فَمَن يَعْمَلْ مِثْقَالَ ذَرَّةٍ خَيْرًۭا يَرَهُۥ", "الزَّلۡزَلَةِ", "Az-Zalzala", 7),
        ("إِلَّا ٱلَّذِينَ ءَامَنُوا۟ وَعَمِلُوا۟ ٱلصَّٰلِحَٰتِ وَتَوَاصَوْا۟ بِٱلْحَقِّ وَتَوَاصَوْا۟ بِٱلصَّبْرِ", "العَصۡرِ", "Al-Asr", 3),
        ("فَصَلِّ لِرَبِّكَ وَٱنْحَرْ", "الكَوۡثَرِ", "Al-Kawthar", 2),
        ("قُلْ هُوَ ٱللَّهُ أَحَدٌ", "الإِخۡلَاصِ", "Al-Ikhlaas", 1),
        ("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ", "الفَلَقِ", "Al-Falaq", 1),
        ("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ", "النَّاسِ", "An-Naas", 1),
        ("وَٱسْتَعِينُوا۟ بِٱلصَّبْرِ وَٱلصَّلَوٰةِ ۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا عَلَى ٱلْخَٰشِعِينَ", "البَقَرَةِ", "Al-Baqara", 45),
        ("يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ ٱصْبِرُوا۟ وَصَابِرُوا۟ وَرَابِطُوا۟ وَٱتَّقُوا۟ ٱللَّهَ لَعَلَّكُمْ تُفْلِحُونَ", "آلِ عِمۡرَانَ", "Aal-i-Imraan", 200),
        ("فَإِذَا قَضَيْتُمُ ٱلصَّلَوٰةَ فَٱذْكُرُوا۟ ٱللَّهَ قِيَٰمًۭا وَقُعُودًۭا وَعَلَىٰ جُنُوبِكُمْ ۚ فَإِذَا ٱطْمَأْنَنتُمْ فَأَقِيمُوا۟ ٱلصَّلَوٰةَ ۚ إِنَّ ٱلصَّلَوٰةَ كَانَتْ عَلَى ٱلْمُؤْمِنِينَ كِتَٰبًۭا مَّوْقُوتًۭا", "النِّسَاءِ", "An-Nisaa", 103),
    ]
    static var verseOfDay: (String, String) {
        let v = verses[abs(CityDay.ordinal) % verses.count]
        let name = (L10n.lang == "ar" || L10n.lang == "ur") ? v.1 : v.2
        return ("﴿\(v.0)﴾", "\(name) \(L10n.num(v.3))")
    }

    /// Dhikr-of-the-day pool: every adhkar text in the app,
    /// de-duplicated (the mu'awwidhat repeat across categories),
    /// deterministic by city-zone day (SMALL-app12).
    private static var dhikrPoolCache: [String]?
    static var dhikrs: [String] {
        if let dhikrPoolCache { return dhikrPoolCache }
        var seen = Set<String>()
        var pool: [String] = []
        for category in ["morning", "evening", "sleep", "prayer", "duas",
                         "ramadan", "waking", "home", "mosque", "travel"] {
            for item in AdhkarData.items(for: category) where seen.insert(item.text).inserted {
                pool.append(item.text)
            }
        }
        let result = pool.isEmpty ? ["سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"] : pool
        dhikrPoolCache = result
        return result
    }
    static var dhikrDayIndex: Int {
        dhikrs.isEmpty ? 0 : abs(CityDay.ordinal) % dhikrs.count
    }
    static var dhikrOfDay: String { dhikrs[dhikrDayIndex] }
}

/// Hourly salawat reminder, scheduled for real through UserNotifications.
enum SalawatReminder {
    static func setEnabled(_ on: Bool) { NotificationScheduler.rescheduleAll() }
}

/// Press animation + haptic for tappable cards (Dx's standing requirement).
struct PressStyle: ButtonStyle {
    @AppStorage("haptics") private var hapticsOn = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && MotionPrefs.press ? 0.985 : 1)
            .animation(MotionPrefs.press
                       ? .timingCurve(0.34, 1.56, 0.64, 1, duration: 0.16)
                       : nil, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { haptic(hapticsOn) }
            }
    }
}

/// System share sheet. Presentation state changes at every
/// call site go through MotionPrefs.presentSheet (website
/// .32 sheet curve, instant under Reduce Motion) — HomeView's
/// shareVerseImage/ayah share use its present() wrapper,
/// which is presentSheet; do not flip showShare directly.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

/// «كل المميزات» — every real section of the app, tappable to its tab.
struct FeaturesSheet: View {
    @Binding var tab: Int
    /// Set when presented over another sheet (quick search): called
    /// instead of dismiss() on navigation, so the sheet underneath
    /// is dismissed too and the destination is actually visible.
    var onNavigate: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var showRamadan = false
    @State private var showCalendar = false
    @State private var showQibla = false
    @State private var showMosques = false
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    feature("clock.fill", L10n.t("prayerTimes"), CityNames.display(Prefs.city.name)) { go(1) }
                    feature("book.fill", L10n.t("mushaf"), L10n.t("surahs114")) { go(2) }
                    feature("sparkles", L10n.t("adhkar"),
                            L10n.t(HomeData.adhkarByTime == "morning" ? "morningAdhkar" : "eveningAdhkar")) {
                        adhkar(HomeData.adhkarByTime)
                    }
                    feature("circle.grid.cross.fill", L10n.t("tasbeeh"), "") { adhkar("tasbeeh") }
                    feature("hands.sparkles.fill", L10n.t("duas"), "") { adhkar("duas") }
                    feature("location.north.fill", L10n.t("qiblaWord"), L10n.t("kaabaDirection")) { MotionPrefs.presentSheet { showQibla = true } }
                    feature("moon.stars.fill", L10n.t("ramadanWord"), RamadanInfo.daysLabel) { MotionPrefs.presentSheet { showRamadan = true } }
                    feature("calendar", L10n.t("calendar"), Fmt.hijri(Date())) { MotionPrefs.presentSheet { showCalendar = true } }
                    feature("moon.stars.fill", L10n.t("whiteDays"), "") { MotionPrefs.presentSheet { showCalendar = true } }
                    feature("book.closed.fill", L10n.t("dailyWird"), "\(L10n.num(HomeData.wirdPages)) / \(L10n.num(HomeData.wirdGoal))") { go(2) }
                    feature("heart.fill", L10n.t("salawat"), "") { adhkar("salawat") }
                    feature("headphones", L10n.t("recitations"), L10n.t("recitationsSubtitle")) { settingsDest("recitations") }
                    feature("speaker.wave.2.fill", L10n.t("adhanSounds"), L10n.t("adhanSubtitle")) { settingsDest("adhan") }
                    feature("building.columns.fill", L10n.t("nearbyMosques"), CityNames.display(Prefs.city.name)) { MotionPrefs.presentSheet { showMosques = true } }
                    feature("square.grid.2x2.fill", L10n.t("widgetSection"), L10n.t("widgetSubtitle")) { settings("widget") }
                    feature("wand.and.stars", L10n.t("motionSection"), L10n.t("motionSubtitle")) { settings("motions") }
                    feature("rectangle.3.group.fill", L10n.t("interface"), "") { settings("interface") }
                    feature("gearshape.fill", L10n.t("settings"), L10n.t("interface")) { go(4) }
                }
                .padding(16)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("allFeatures"))
            .toolbar { Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }.buttonStyle(PressMotionStyle()) }
            .sheet(isPresented: $showRamadan) { RamadanView().presentedSheetContent() }
            .sheet(isPresented: $showCalendar) { CalendarSheet().presentedSheetContent() }
            .sheet(isPresented: $showQibla) { QiblaSheet().presentedSheetContent() }
            .sheet(isPresented: $showMosques) { MosquesSheet().presentedSheetContent() }
        }
    }
    func leave() {
        // Dismissal goes through the sheet motion system too.
        MotionPrefs.presentSheet {
            if let onNavigate { onNavigate() } else { dismiss() }
        }
    }
    func go(_ target: Int) { tab = target; leave() }
    func settingsDest(_ dest: String) {
        UserDefaults.standard.set(dest, forKey: "settingsDest")
        tab = 4; leave()
    }
    func adhkar(_ category: String) {
        UserDefaults.standard.set(category, forKey: "adhkarCategory"); go(3)
    }
    func settings(_ dest: String) {
        UserDefaults.standard.set(dest, forKey: "settingsDest"); go(4)
    }
    func feature(_ icon: String, _ title: String, _ sub: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                GradientIcon(symbol: icon, colors: [Theme.emerald, Theme.gold], size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !sub.isEmpty {
                        Text(sub).font(.subheadline).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer()
                Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(PressStyle())
        .scrollReveal(0, key: "feature-\(title)")
    }
}

/// «تعليم الصلاة» — the five prayers with today's real times.
struct LearnPrayerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(PrayerDayCache.times(on: Date()).ordered.enumerated()),
                            id: \.element.prayer) { index, entry in
                        HStack(spacing: 12) {
                            GradientIcon(symbol: entry.prayer.systemImage,
                                         colors: [Theme.emerald, .teal], size: 40)
                            Text(entry.prayer.localizedName).font(.headline)
                            Spacer()
                            Text(Fmt.time(entry.time)).font(.headline.monospacedDigit())
                                .foregroundStyle(Theme.emeraldText(scheme))
                        }
                        .padding(14).background(Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .scrollReveal(index, key: "learn-\(entry.prayer.rawValue)")
                    }
                    Text("\(CityNames.display(Prefs.city.name)) • \(Fmt.hijri(Date()))")
                        .font(.subheadline).foregroundStyle(.secondary)
                    if PrayerDayCache.polarFallbackToday {
                        Text(PrayerDayCache.polarNote)
                            .font(.caption).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(16)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("learnPrayer"))
            .toolbar { Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }.buttonStyle(PressMotionStyle()) }
        }
    }
}
