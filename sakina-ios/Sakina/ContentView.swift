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
    init() {
        DispatchQueue.global(qos: .userInitiated).async {
            var decoded: [Surah]? = nil
            if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
               let data = try? Data(contentsOf: url) {
                decoded = try? JSONDecoder().decode([Surah].self, from: data)
            }
            DispatchQueue.main.async {
                self.loading = false
                if let decoded, decoded.count == 114 { self.surahs = decoded }
                else { self.loadFailed = true }
            }
        }
    }
}

// MARK: - المدن والمواقيت

struct SakinaCity: Identifiable, Hashable {
    let name: String; let lat: Double; let lon: Double; let tz: String; let method: String
    var id: String { name }
    static let all: [SakinaCity] = [
        SakinaCity(name: "القاهرة", lat: 30.0444, lon: 31.2357, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الجيزة", lat: 30.0131, lon: 31.2089, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الإسكندرية", lat: 31.2001, lon: 29.9187, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "المنصورة", lat: 31.0409, lon: 31.3785, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "طنطا", lat: 30.7865, lon: 31.0004, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسيوط", lat: 27.1809, lon: 31.1837, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الأقصر", lat: 25.6872, lon: 32.6396, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسوان", lat: 24.0889, lon: 32.8998, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "مكة المكرمة", lat: 21.4225, lon: 39.8262, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "المدينة المنورة", lat: 24.4672, lon: 39.6111, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "الرياض", lat: 24.7136, lon: 46.6753, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "جدة", lat: 21.4858, lon: 39.1925, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "دبي", lat: 25.2048, lon: 55.2708, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "أبوظبي", lat: 24.4539, lon: 54.3773, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "الكويت", lat: 29.3759, lon: 47.9774, tz: "Asia/Kuwait", method: "kuwait"),
        SakinaCity(name: "الدوحة", lat: 25.2854, lon: 51.5310, tz: "Asia/Qatar", method: "qatar"),
        SakinaCity(name: "عمّان", lat: 31.9454, lon: 35.9284, tz: "Asia/Amman", method: "muslimWorldLeague"),
        SakinaCity(name: "القدس", lat: 31.7683, lon: 35.2137, tz: "Asia/Jerusalem", method: "muslimWorldLeague"),
    ]
    static func named(_ name: String) -> SakinaCity { all.first(where: { $0.name == name }) ?? all[0] }
}

enum SakinaTheme {
    static let emerald = Color(red: 0.05, green: 0.42, blue: 0.34)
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
    ]
    static func t(_ key:String)->String{ table[key]?[lang] ?? table[key]?["ar"] ?? key }
    static var isRTL: Bool { lang=="ar" || lang=="ur" }
}

// MARK: - الجذر

struct ContentView: View {
    @StateObject private var store = QuranStore()
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("language") private var language = "ar"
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
            if showIntro {
                IntroView { withAnimation { showIntro = false } }
                    .transition(.opacity)
            }
        }
        .environmentObject(store)
        .environment(\.layoutDirection, (language=="ar"||language=="ur") ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
    }
}

struct IntroView: View {
    let done: () -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var finished = false
    @State private var opacity = 0.0
    @State private var progress = 0.0
    var body: some View {
        ZStack {
            (scheme == .dark ? Color(red: 0.02, green: 0.08, blue: 0.06) : Color(red: 0.98, green: 0.96, blue: 0.90))
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Image(scheme == .dark ? "IntroDark" : "IntroLight")
                    .resizable().scaledToFit()
                    .frame(maxWidth: 340, maxHeight: 460)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .opacity(opacity)
                Text("سكينة").font(.system(size: 40, weight: .bold, design: .serif))
                    .foregroundStyle(scheme == .dark ? .white : SakinaTheme.emerald)
                ProgressView(value: progress).tint(SakinaTheme.gold).frame(width: 180)
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.caption).foregroundStyle(SakinaTheme.gold)
            }
            .padding()
        }
        .onTapGesture { finish() }
        .onAppear {
            withAnimation(.easeIn(duration: 0.8)) { opacity = 1 }
            withAnimation(.linear(duration: 1.8)) { progress = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { finish() }
        }
    }
    func finish() { if !finished { finished = true; done() } }
}

// MARK: - المواقيت

struct PrayerView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @State private var now = Date()
    private let tick = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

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
    static let hijriFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "EEEE، d MMMM yyyy"
        return f
    }()
    static let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar_EG"); f.timeStyle = .short; return f
    }()
    func timeString(_ date: Date) -> String {
        let f = Self.timeFormatter
        f.timeZone = TimeZone(identifier: city.tz)
        return f.string(from: date)
    }

    var body: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 6) {
                        Text(Self.hijriFormatter.string(from: now) + " هـ")
                            .font(.caption).foregroundStyle(.white.opacity(0.85))
                        Text(L10n.t("nextPrayer")).font(.caption).foregroundStyle(.white.opacity(0.8))
                        Text(prayerName(next.0)).font(.largeTitle.bold()).foregroundStyle(.white)
                        Text(timeString(next.1)).font(.title3).foregroundStyle(SakinaTheme.gold)
                        CountdownView(target: next.1, previous: previousPrayerTime(at: now))
                        Text(city.name).font(.caption).foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(24).frame(maxWidth: .infinity)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 24))

                    ForEach(today.ordered, id: \.prayer) { entry in
                        let isNext = entry.prayer == next.0
                        VStack(spacing: 8) {
                            HStack {
                                Image(systemName: isNext ? "moon.fill" : entry.prayer.systemImage)
                                    .foregroundStyle(isNext ? SakinaTheme.gold : SakinaTheme.emerald)
                                Text(prayerName(entry.prayer)).font(.headline)
                                    .foregroundStyle(isNext ? .white : .primary)
                                if entry.prayer == .sunrise {
                                    Text(L10n.t("timeMark")).font(.caption).foregroundStyle(.secondary)
                                }
                                if isNext {
                                    Text(L10n.t("nextBadge")).font(.caption.bold())
                                        .foregroundStyle(Color(red: 0.25, green: 0.18, blue: 0.02))
                                        .padding(.horizontal, 10).padding(.vertical, 3)
                                        .background(SakinaTheme.gold).clipShape(Capsule())
                                }
                                Spacer()
                                Text(timeString(entry.time)).font(.headline)
                                    .foregroundStyle(isNext ? .white : .primary)
                            }
                            if isNext {
                                GeometryReader { geo in
                                    let total = max(1, next.1.timeIntervalSince(previousPrayerTime(at: now)))
                                    let fraction = min(1, max(0, now.timeIntervalSince(previousPrayerTime(at: now)) / total))
                                    ZStack(alignment: .leading) {
                                        Rectangle().fill(Color.white.opacity(0.3)).frame(height: 2)
                                        Rectangle().fill(SakinaTheme.gold).frame(width: geo.size.width * fraction, height: 2)
                                    }
                                }
                                .frame(height: 2)
                                .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                        .padding()
                        .background(isNext ? SakinaTheme.emerald : SakinaTheme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(isNext ? SakinaTheme.gold : Color.clear, lineWidth: 1.5))
                    }

                    QiblaView(calc: calc, cityName: city.name)
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle(L10n.t("prayerTimesTitle"))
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
                Text(L10n.t("remaining")).font(.caption).foregroundStyle(.white.opacity(0.8))
                Text(String(format: "%02d : %02d : %02d", remaining / 3600, (remaining % 3600) / 60, remaining % 60))
                    .font(.system(size: 44, weight: .light, design: .rounded).monospacedDigit())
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
    private let manager = CLLocationManager()
    override init() {
        super.init()
        manager.delegate = self
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        if let old = heading, abs(old - value) < 1 { return }
        heading = value
    }
}

struct QiblaView: View {
    let calc: PrayerCalculator
    let cityName: String
    @Environment(\.colorScheme) private var scheme
    @StateObject private var headingManager = HeadingManager()
    var body: some View {
        VStack(spacing: 10) {
            Text("\(L10n.t("qiblaFrom")) \(cityName)").font(.headline)
            ZStack {
                Circle().stroke(SakinaTheme.gold.opacity(0.4), lineWidth: 2).frame(width: 150, height: 150)
                Image(systemName: "location.north.fill")
                    .font(.system(size: 44)).foregroundStyle(SakinaTheme.emerald)
                    .rotationEffect(.degrees(calc.qiblaBearing - (headingManager.heading ?? 0)))
                Text("ش").font(.caption.bold()).offset(y: -62)
            }
            Text("\(Int(calc.qiblaBearing.rounded()))° من الشمال • المسافة إلى الكعبة \(Int(calc.distanceToKaabaKm.rounded())) كم")
                .font(.caption).foregroundStyle(.secondary)
            if headingManager.heading == nil {
                Text(L10n.t("calibrate")).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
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
            normalizeArabic($0.name).contains(q) || $0.en.lowercased().contains(q) || String($0.n) == q
        }
    }
    var ayahHits: [AyahHit] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        guard q.count >= 3 else { return [] }
        var hits: [AyahHit] = []
        for surah in store.surahs {
            for (idx, ayah) in surah.displayAyahs.enumerated() where normalizeArabic(ayah).contains(q) {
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
                    if store.loading {
                        ProgressView(L10n.t("loadingQuran")).padding(.top, 60)
                    } else if store.loadFailed {
                        VStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                            Text(L10n.t("loadFailed")).font(.headline)
                        }.padding(.top, 60)
                    } else {
                        if query.isEmpty, lastSurah > 0,
                           let last = store.surahs.first(where: { $0.n == lastSurah }) {
                            NavigationLink(value: AyahHit(surah: last, ayahIndex: lastAyah,
                                                          text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(L10n.t("continueReading")).font(.caption).foregroundStyle(.white.opacity(0.8))
                                        Text("سورة \(last.name) • الآية \(lastAyah + 1)").font(.title3.bold()).foregroundStyle(.white)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill").font(.largeTitle).foregroundStyle(SakinaTheme.gold)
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
                                    Text("العلامات المرجعية (\(bookmarkHits.count))").font(.headline).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.left").font(.caption).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        ForEach(filtered) { surah in
                            NavigationLink(value: surah) {
                                HStack(spacing: 12) {
                                    Text("\(surah.n)").font(.subheadline.bold()).foregroundStyle(SakinaTheme.emerald)
                                        .frame(width: 42, height: 42)
                                        .background(SakinaTheme.gold.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("سورة \(surah.name)").font(.headline).foregroundStyle(.primary)
                                        Text("\(surah.ayahs.count) آية • \(surah.typeAr)").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.left").font(.caption).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        if !ayahHits.isEmpty {
                            Text(L10n.t("ayahResults")).font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                            ForEach(ayahHits) { hit in
                                NavigationLink(value: hit) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("سورة \(hit.surah.name) • الآية \(hit.ayahIndex + 1)")
                                            .font(.caption.bold()).foregroundStyle(SakinaTheme.emerald)
                                        Text(hit.text).font(.body).foregroundStyle(.primary).lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                            }
                        }
                        if filtered.isEmpty && ayahHits.isEmpty {
                            Text(L10n.t("noResults")).foregroundStyle(.secondary).padding()
                        }
                    }
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("سكينة")
            .searchable(text: $query, prompt: L10n.t("searchPrompt"))
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0, startAyah: nil) }
            .navigationDestination(for: AyahHit.self) { ReaderView(surah: $0.surah, startAyah: $0.ayahIndex) }
        }
    }
}

struct BookmarksView: View {
    let hits: [AyahHit]
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(hits) { hit in
                    NavigationLink(value: hit) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("سورة \(hit.surah.name) • الآية \(hit.ayahIndex + 1)")
                                .font(.caption.bold()).foregroundStyle(SakinaTheme.emerald)
                            Text(hit.text).foregroundStyle(.primary).lineLimit(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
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
                        Text("سورة \(surah.name)").font(.title.bold()).foregroundStyle(SakinaTheme.emerald)
                        Text("\(surah.ayahs.count) آية • \(surah.typeAr)").font(.caption).foregroundStyle(.secondary)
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
                                    .foregroundStyle(isBookmarked(idx) ? SakinaTheme.gold : .secondary)
                            }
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
            .navigationTitle("سورة \(surah.name)").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button(L10n.t("biggerFont")) { fontSize = min(40, fontSize + 2) }
                        Button(L10n.t("smallerFont")) { fontSize = max(18, fontSize - 2) }
                    } label: { Image(systemName: "textformat.size") }
                }
            }
            .onAppear {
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
                                Text(L10n.t("salawat")).font(.headline).foregroundStyle(.primary)
                                Text("اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ").foregroundStyle(.primary)
                                Text("\(salawatCount)").font(.title.bold()).foregroundStyle(SakinaTheme.emerald)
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
                                    Text(item.text).font(.title3.bold()).foregroundStyle(.primary)
                                        .multilineTextAlignment(.center)
                                    ProgressView(value: Double(min(count, item.target)), total: Double(item.target))
                                        .tint(SakinaTheme.gold)
                                    Text(count >= item.target ? L10n.t("doneReset") : "\(count) / \(item.target)")
                                        .font(.caption).foregroundStyle(.secondary)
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
            .navigationTitle(L10n.t("adhkar"))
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
            Picker(L10n.t("target"), selection: $target) {
                Text("33").tag(33); Text("99").tag(99); Text("100").tag(100); Text("500").tag(500)
            }
            .pickerStyle(.segmented)
            Button {
                count += 1
                if count >= target {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                } else { haptic(hapticsOn) }
            } label: {
                ZStack {
                    Circle().stroke(SakinaTheme.gold.opacity(0.35), lineWidth: 10).frame(width: 220, height: 220)
                    Circle().trim(from: 0, to: min(1, Double(count) / Double(max(target, 1))))
                        .stroke(SakinaTheme.emerald, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .frame(width: 220, height: 220).rotationEffect(.degrees(-90))
                    VStack {
                        Text(phrase).font(.headline).foregroundStyle(.primary)
                        Text("\(count)").font(.system(size: 56, weight: .bold)).foregroundStyle(SakinaTheme.emerald)
                        Text("\(L10n.t("of")) \(target)").font(.caption).foregroundStyle(.secondary)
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
            Form {
                Section(L10n.t("appearance")) {
                    Picker(L10n.t("mode"), selection: $appearance) {
                        Text(L10n.t("systemMode")).tag("system")
                        Text(L10n.t("light")).tag("light")
                        Text(L10n.t("dark")).tag("dark")
                    }
                    Toggle(L10n.t("haptics"), isOn: $hapticsOn)
                }
                Section(L10n.t("reading")) {
                    VStack(alignment: .leading) {
                        Text("\(L10n.t("fontSize")): \(Int(fontSize))")
                        Slider(value: $fontSize, in: 18...40, step: 1).tint(SakinaTheme.emerald)
                    }
                }
                Section(L10n.t("prayerTimesTitle")) {
                    Picker(L10n.t("city"), selection: $cityName) {
                        ForEach(SakinaCity.all) { Text($0.name).tag($0.name) }
                    }
                    .onChange(of: cityName) { _, new in
                        methodRaw = SakinaCity.named(new).method
                        if notificationsOn { scheduleNotifications() }
                    }
                    Picker(L10n.t("method"), selection: $methodRaw) {
                        ForEach(CalculationMethod.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                    .onChange(of: methodRaw) { _, _ in if notificationsOn { scheduleNotifications() } }
                    Picker(L10n.t("madhab"), selection: $madhabRaw) {
                        ForEach(AsrMadhab.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                    .onChange(of: madhabRaw) { _, _ in if notificationsOn { scheduleNotifications() } }
                    Toggle(L10n.t("prayerAlerts"), isOn: $notificationsOn)
                        .onChange(of: notificationsOn) { _, on in
                            if on { requestAndSchedule() }
                            else {
                                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                                notificationNote = "تم إيقاف التنبيهات"
                            }
                        }
                    if !notificationNote.isEmpty {
                        Text(notificationNote).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section(L10n.t("language")) {
                    Picker(L10n.t("language"), selection: $language) {
                        Text("العربية").tag("ar"); Text("English").tag("en"); Text("Türkçe").tag("tr")
                        Text("Français").tag("fr"); Text("اردو").tag("ur"); Text("Bahasa Indonesia").tag("id"); Text("Bahasa Melayu").tag("ms")
                    }
                    Text("تُترجم واجهة التطبيق الرئيسية، وتبقى آيات القرآن والأذكار بالعربية.").font(.caption).foregroundStyle(.secondary)
                }
                Section(L10n.t("fonts")) {
                    Picker(L10n.t("quranFont"), selection: $fontFamily) {
                        Text("عثماني / نسخ كلاسيكي").tag("serif"); Text("جيزة (Naskh)").tag("geeza")
                        Text("دمشق").tag("damascus"); Text("بغداد").tag("baghdad")
                        Text("النيل").tag("alnile"); Text("ديكو نسخ").tag("decotype")
                        Text("ديوان كوفي").tag("diwankufi"); Text("فرح").tag("farah")
                        Text("مصحفي").tag("mishafi"); Text("نديم").tag("nadeem")
                        Text("سناء").tag("sana"); Text("مستدير").tag("rounded")
                    }
                    Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ").font(previewFont)
                }
                Section(L10n.t("alarm")) {
                    Picker(L10n.t("alertBefore"), selection: $alarmAdvance) {
                        Text(L10n.t("atTime")).tag(0); Text("5 \(L10n.t("minBefore"))").tag(5)
                        Text("10 \(L10n.t("minBefore"))").tag(10); Text("15 \(L10n.t("minBefore"))").tag(15)
                    }.onChange(of: alarmAdvance) { _, _ in if notificationsOn { scheduleNotifications() } }
                    Toggle(L10n.t("alertSound"), isOn: $alarmSound)
                        .onChange(of: alarmSound) { _, _ in if notificationsOn { scheduleNotifications() } }
                    prayerAlertToggles
                }
                Section(L10n.t("salawat")) {
                    Toggle(L10n.t("showSalawat"), isOn: $salawatOn)
                    Text(L10n.t("salawatNote")).font(.caption).foregroundStyle(.secondary)
                }
                Section(L10n.t("storage")) {
                    LabeledContent(L10n.t("internalData"), value: docsSize)
                    LabeledContent(L10n.t("cache"), value: cacheSize)
                    Button(L10n.t("clearCache")) { clearCache() }
                    if !storageNote.isEmpty { Text(storageNote).font(.caption).foregroundStyle(.secondary) }
                }
                Section(L10n.t("appleAccount")) {
                    if appleUserID.isEmpty {
                        SignInWithAppleButton(.signIn) { request in
                            request.requestedScopes = [.fullName, .email]
                        } onCompletion: { result in
                            if case .success(let auth) = result,
                               let cred = auth.credential as? ASAuthorizationAppleIDCredential {
                                appleUserID = cred.user
                                if let name = cred.fullName {
                                    appleName = [name.givenName, name.familyName].compactMap { $0 }.joined(separator: " ")
                                }
                            }
                        }
                        .frame(height: 44)
                        Text("تسجيل الدخول اختياري ويحفظ حالتك على الجهاز فقط. عند التثبيت بالتوقيع الجانبي قد يحتاج التوقيع تفعيل قدرة Sign in with Apple.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        LabeledContent(L10n.t("signedIn"), value: appleName.isEmpty ? "Apple ID" : appleName)
                        Button(L10n.t("signOut"), role: .destructive) { appleUserID = ""; appleName = "" }
                    }
                }
                Section(L10n.t("perksTitle")) {
                    let unlocked = !appleUserID.isEmpty
                    VStack(alignment: .leading, spacing: 10) {
                        Label(L10n.t("perkSync"), systemImage: unlocked ? "bookmark.fill" : "lock.fill")
                        Label(L10n.t("perkStats"), systemImage: unlocked ? "chart.bar.fill" : "lock.fill")
                        Label(L10n.t("perkEarly"), systemImage: unlocked ? "sparkles" : "lock.fill")
                        Text(unlocked ? L10n.t("perkUnlocked") : L10n.t("perkLocked"))
                            .font(.caption.bold()).foregroundStyle(unlocked ? SakinaTheme.emerald : .secondary)
                    }
                    .foregroundStyle(unlocked ? .primary : .secondary)
                    .opacity(unlocked ? 1 : 0.65)
                }
                Section(L10n.t("about")) {
                    Text("سكينة — مصحف وأذكار ومواقيت صلاة").font(.headline)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام").foregroundStyle(.secondary)
                    Text(version).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L10n.t("settings"))
            .onAppear { refreshStorage() }
        }
    }

    func requestAndSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    scheduleNotifications()
                    notificationNote = "التنبيهات مفعّلة للصلوات الخمس"
                } else {
                    notificationsOn = false
                    notificationNote = "لم يتم السماح بالتنبيهات من إعدادات الجهاز"
                }
            }
        }
    }

    func scheduleNotifications() {
        let city = SakinaCity.named(cityName)
        var calc = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                    method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                    madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        calc.timeZone = TimeZone(identifier: city.tz) ?? .current
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        var scheduled = 0
        for dayOffset in 0..<7 {
            guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
            let times = calc.times(on: day)
            for entry in times.ordered where entry.prayer.isPrayer && !disabledPrayers.split(separator: ",").map(String.init).contains(entry.prayer.rawValue) && entry.time.addingTimeInterval(TimeInterval(-alarmAdvance * 60)) > Date() && scheduled < 60 {
                let content = UNMutableNotificationContent()
                content.title = "حان وقت صلاة \(entry.prayer.name)"
                content.body = "مواقيت \(city.name)"
                content.sound = alarmSound ? .default : nil
                var comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: entry.time.addingTimeInterval(TimeInterval(-alarmAdvance * 60)))
                comps.timeZone = TimeZone(identifier: city.tz)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                center.add(UNNotificationRequest(identifier: "sakina-\(dayOffset)-\(entry.prayer.rawValue)",
                                                 content: content, trigger: trigger))
                scheduled += 1
            }
        }
    }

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
        docsSize = dirSize(FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first)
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
