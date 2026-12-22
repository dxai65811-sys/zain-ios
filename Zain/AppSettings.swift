import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class AppSettings: ObservableObject {
    @Published var theme: AppTheme {
        didSet {
            defaults.set(theme.rawValue, forKey: "zain.theme")
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    /// مظهر النهار ومظهر الليل لوضع «تلقائي نفس شكل الجهاز».
    @Published var dayTheme: AppTheme {
        didSet { defaults.set(dayTheme.rawValue, forKey: "zain.dayTheme") }
    }
    @Published var nightTheme: AppTheme {
        didSet { defaults.set(nightTheme.rawValue, forKey: "zain.nightTheme") }
    }
    @Published var method: CalculationMethod {
        didSet {
            defaults.set(method.rawValue, forKey: "zain.method")
            SharedStore.defaults.set(method.rawValue, forKey: SharedStore.Key.method)
            WidgetCenter.shared.reloadAllTimelines()
            onScheduleAffectingChange?()
        }
    }
    @Published var madhab: AsrMadhab {
        didSet {
            defaults.set(madhab.rawValue, forKey: "zain.madhab")
            SharedStore.defaults.set(madhab.rawValue, forKey: SharedStore.Key.madhab)
            WidgetCenter.shared.reloadAllTimelines()
            onScheduleAffectingChange?()
        }
    }
    @Published var manualCity: CityPreset {
        didSet {
            if let data = try? JSONEncoder().encode(manualCity) {
                defaults.set(data, forKey: "zain.manualCity")
            }
            if !useDeviceLocation { syncSharedLocation() }
            WidgetCenter.shared.reloadAllTimelines()
            onScheduleAffectingChange?()
        }
    }
    @Published var useDeviceLocation: Bool {
        didSet {
            defaults.set(useDeviceLocation, forKey: "zain.useDeviceLocation")
            if !useDeviceLocation { syncSharedLocation() }
            WidgetCenter.shared.reloadAllTimelines()
            onScheduleAffectingChange?()
        }
    }
    @Published var autoTheme: Bool {
        didSet { defaults.set(autoTheme, forKey: "zain.autoTheme") }
    }
    @Published var singleSectionColor: Bool {
        didSet { defaults.set(singleSectionColor, forKey: "zain.singleSectionColor") }
    }
    @Published var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: "zain.language") }
    }
    @Published var fontChoice: AppFont {
        didSet { defaults.set(fontChoice.rawValue, forKey: "zain.font") }
    }
    @Published var adhkarFontSize: Double {
        didSet { defaults.set(adhkarFontSize, forKey: "zain.adhkarFontSize") }
    }
    @Published var notificationsEnabled: Bool {
        didSet {
            defaults.set(notificationsEnabled, forKey: "zain.notificationsEnabled")
            onScheduleAffectingChange?()
        }
    }
    @Published var notifyMinutesBefore: Int {
        didSet {
            defaults.set(notifyMinutesBefore, forKey: "zain.notifyMinutesBefore")
            onScheduleAffectingChange?()
        }
    }
    @Published var adhkarRemindersEnabled: Bool {
        didSet {
            defaults.set(adhkarRemindersEnabled, forKey: "zain.adhkarReminders")
            onScheduleAffectingChange?()
        }
    }
    /// تنبيه لكل صلاة على حدة.
    @Published var prayerAlerts: [String: Bool] {
        didSet {
            defaults.set(prayerAlerts, forKey: "zain.prayerAlerts")
            onScheduleAffectingChange?()
        }
    }

    /// الصلاة على النبي: تفعيل اختياري تمامًا، مغلق افتراضيًا.
    @Published var salawatEnabled: Bool {
        didSet {
            defaults.set(salawatEnabled, forKey: "zain.salawatEnabled")
            onScheduleAffectingChange?()
        }
    }
    @Published var salawatIntervalMinutes: Int {
        didSet {
            defaults.set(salawatIntervalMinutes, forKey: "zain.salawatInterval")
            onScheduleAffectingChange?()
        }
    }
    @Published var salawatQuietHours: Bool {
        didSet {
            defaults.set(salawatQuietHours, forKey: "zain.salawatQuiet")
            onScheduleAffectingChange?()
        }
    }
    @Published var salawatCountToday: Int {
        didSet { defaults.set(salawatCountToday, forKey: "zain.salawatCount") }
    }
    @Published var salawatCountDay: Int {
        didSet { defaults.set(salawatCountDay, forKey: "zain.salawatCountDay") }
    }

    func incrementSalawat() {
        let today = Int(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970)
        if salawatCountDay != today {
            salawatCountDay = today
            salawatCountToday = 0
        }
        salawatCountToday += 1
    }

    var salawatTodayCount: Int {
        let today = Int(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970)
        return salawatCountDay == today ? salawatCountToday : 0
    }

    /// موقع الجهاز الحالي (يُحدّث من LocationManager).
    @Published var deviceCoordinate: (latitude: Double, longitude: Double)?
    @Published var deviceCityName: String?

    /// يُستدعى عند أي تغيير يؤثر على جدولة التنبيهات.
    var onScheduleAffectingChange: (() -> Void)?

    private let defaults = UserDefaults.standard

    init() {
        let initialTheme = AppTheme(rawValue: defaults.string(forKey: "zain.theme") ?? "") ?? .emerald
        theme = initialTheme
        dayTheme = AppTheme(rawValue: defaults.string(forKey: "zain.dayTheme") ?? "") ?? .sand
        nightTheme = AppTheme(rawValue: defaults.string(forKey: "zain.nightTheme") ?? "") ?? initialTheme
        autoTheme = defaults.object(forKey: "zain.autoTheme") as? Bool ?? false
        singleSectionColor = defaults.object(forKey: "zain.singleSectionColor") as? Bool ?? false
        language = AppLanguage(rawValue: defaults.string(forKey: "zain.language") ?? "") ?? .arabic
        let savedFontChoice = AppFont(rawValue: defaults.string(forKey: "zain.font") ?? "") ?? .serif
        fontChoice = savedFontChoice == .mono ? .serif : savedFontChoice
        method = CalculationMethod(rawValue: defaults.string(forKey: "zain.method") ?? "") ?? .egyptian
        madhab = AsrMadhab(rawValue: defaults.string(forKey: "zain.madhab") ?? "") ?? .standard
        if let data = defaults.data(forKey: "zain.manualCity"),
           let city = try? JSONDecoder().decode(CityPreset.self, from: data) {
            manualCity = city
        } else {
            manualCity = .cairo
        }
        useDeviceLocation = defaults.object(forKey: "zain.useDeviceLocation") as? Bool ?? true
        let savedFont = defaults.double(forKey: "zain.adhkarFontSize")
        adhkarFontSize = savedFont > 0 ? savedFont : 21
        notificationsEnabled = defaults.object(forKey: "zain.notificationsEnabled") as? Bool ?? true
        notifyMinutesBefore = defaults.object(forKey: "zain.notifyMinutesBefore") as? Int ?? 0
        adhkarRemindersEnabled = defaults.object(forKey: "zain.adhkarReminders") as? Bool ?? true
        prayerAlerts = defaults.dictionary(forKey: "zain.prayerAlerts") as? [String: Bool]
            ?? Dictionary(uniqueKeysWithValues: Prayer.allCases.filter(\.isPrayer).map { ($0.rawValue, true) })
        salawatEnabled = defaults.object(forKey: "zain.salawatEnabled") as? Bool ?? false
        let savedInterval = defaults.integer(forKey: "zain.salawatInterval")
        salawatIntervalMinutes = savedInterval > 0 ? savedInterval : 30
        salawatQuietHours = defaults.object(forKey: "zain.salawatQuiet") as? Bool ?? true
        salawatCountToday = defaults.integer(forKey: "zain.salawatCount")
        salawatCountDay = defaults.integer(forKey: "zain.salawatCountDay")
    }

    var effectiveCoordinate: (latitude: Double, longitude: Double) {
        if useDeviceLocation, let deviceCoordinate {
            return deviceCoordinate
        }
        return (manualCity.latitude, manualCity.longitude)
    }

    var effectiveCityName: String {
        if useDeviceLocation, let deviceCityName, !deviceCityName.isEmpty {
            return deviceCityName
        }
        if useDeviceLocation, deviceCoordinate != nil {
            return "موقعي الحالي"
        }
        return manualCity.name
    }

    /// لون عناوين الأقسام: ذهبي الثيم، أو أبيض واحد عند تفعيل «لون واحد للأقسام».
    var sectionAccent: Color {
        singleSectionColor ? .white : theme.gold
    }

    var calculator: PrayerCalculator {
        PrayerCalculator(
            latitude: effectiveCoordinate.latitude,
            longitude: effectiveCoordinate.longitude,
            method: method,
            madhab: madhab
        )
    }

    func alertEnabled(for prayer: Prayer) -> Bool {
        prayerAlerts[prayer.rawValue] ?? true
    }

    func setAlert(_ enabled: Bool, for prayer: Prayer) {
        prayerAlerts[prayer.rawValue] = enabled
    }

    /// يرجع true فقط عند تغيّر مؤثر (أول موقع أو انتقال ملحوظ)،
    /// حتى لا تُعاد جدولة التنبيهات مع كل تحديث موقع أو اسم مدينة.
    @discardableResult
    func updateDeviceLocation(latitude: Double, longitude: Double, cityName: String?) -> Bool {
        let previous = deviceCoordinate
        deviceCoordinate = (latitude, longitude)
        if let cityName { deviceCityName = cityName }
        let movedSignificantly: Bool
        if let previous {
            movedSignificantly = abs(previous.latitude - latitude) > 0.05
                || abs(previous.longitude - longitude) > 0.05
        } else {
            movedSignificantly = true
        }
        if useDeviceLocation {
            SharedStore.saveLocation(
                latitude: latitude,
                longitude: longitude,
                cityName: cityName ?? deviceCityName ?? "موقعي الحالي"
            )
            if movedSignificantly {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        return movedSignificantly
    }

    private func syncSharedLocation() {
        SharedStore.saveLocation(
            latitude: manualCity.latitude,
            longitude: manualCity.longitude,
            cityName: manualCity.name
        )
    }
}


enum AppLanguage: String, CaseIterable, Identifiable {
    case arabic = "ar", english = "en", turkish = "tr", french = "fr"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .arabic: return "العربية"
        case .english: return "English"
        case .turkish: return "Türkçe"
        case .french: return "Français"
        }
    }
    var isRTL: Bool { self == .arabic }
    func t(_ ar: String, _ en: String, _ tr: String, _ fr: String) -> String {
        switch self {
        case .arabic: return ar
        case .english: return en
        case .turkish: return tr
        case .french: return fr
        }
    }

    /// ترجمة نص واجهة عربي إلى لغة التطبيق الحالية.
    /// النصوص غير الموجودة في القاموس (الأذكار والآيات) تُعاد كما هي.
    func tr(_ ar: String) -> String {
        if self == .arabic { return ar }
        guard let entry = Self.translations[ar] else { return ar }
        switch self {
        case .arabic: return ar
        case .english: return entry.0
        case .turkish: return entry.1
        case .french: return entry.2
        }
    }

    private static let translations: [String: (String, String, String)] = [
        "الفجر": ("Fajr", "İmsak", "Fajr"),
        "الشروق": ("Sunrise", "Güneş", "Lever du soleil"),
        "الظهر": ("Dhuhr", "Öğle", "Dhuhr"),
        "العصر": ("Asr", "İkindi", "Asr"),
        "المغرب": ("Maghrib", "Akşam", "Maghrib"),
        "العشاء": ("Isha", "Yatsı", "Isha"),
        "الرئيسية": ("Home", "Ana Sayfa", "Accueil"),
        "الأذكار": ("Adhkar", "Zikirler", "Invocations"),
        "السبحة": ("Tasbeeh", "Tesbih", "Chapelet"),
        "القبلة": ("Qibla", "Kıble", "Qibla"),
        "الإعدادات": ("Settings", "Ayarlar", "Réglages"),
        "أذكار الصباح": ("Morning Adhkar", "Sabah Zikirleri", "Invocations du matin"),
        "أذكار المساء": ("Evening Adhkar", "Akşam Zikirleri", "Invocations du soir"),
        "أذكار بعد الصلاة": ("Adhkar After Prayer", "Namaz Sonrası Zikirler", "Invocations après la prière"),
        "الصلاة القادمة": ("Next Prayer", "Sonraki Namaz", "Prochaine prière"),
        "متبقّي على الأذان": ("Time until the adhan", "Ezana kalan süre", "Temps avant l'adhan"),
        "السابقة": ("Previous", "Önceki", "Précédente"),
        "من الوقت انقضى": ("of the time has passed", "süre geçti", "du temps écoulé"),
        "اتجاه القبلة": ("Qibla Direction", "Kıble Yönü", "Direction de la Qibla"),
        "مواقيت اليوم": ("Today's Prayer Times", "Bugünün Namaz Vakitleri", "Horaires d'aujourd'hui"),
        "القادمة": ("Next", "Sıradaki", "Prochaine"),
        "المواقيت محسوبة فلكيًا على جهازك بطريقة": ("Prayer times are calculated astronomically on your device using", "Namaz vakitleri cihazınızda şu yöntemle astronomik olarak hesaplanır:", "Les horaires sont calculés astronomiquement sur votre appareil selon"),
        "وقد تختلف دقيقة عن مسجدك المحلي.": ("and may differ by a minute from your local mosque.", "ve yerel caminizden bir dakika farklılık gösterebilir.", "et peuvent différer d'une minute de votre mosquée locale."),
        "موقعي الحالي": ("My Current Location", "Mevcut Konumum", "Ma position actuelle"),
        "مختارات من «حصن المسلم». اضغط على عدّاد الذكر مع كل مرة تقوله.": ("Selections from Hisn al-Muslim. Tap the counter each time you say the dhikr.", "Hisnü'l-Müslim'den seçmeler. Zikri her söylediğinizde sayaca dokunun.", "Sélection de Hisn al-Muslim. Touchez le compteur à chaque récitation."),
        "تقبّل الله منّا ومنكم صالح الأعمال": ("May Allah accept our good deeds", "Allah salih amellerimizi kabul etsin", "Qu'Allah accepte nos bonnes œuvres"),
        "إعادة الأذكار من البداية": ("Restart adhkar", "Zikirleri baştan başlat", "Recommencer les invocations"),
        "أنجزت": ("Completed", "Tamamlandı", "Terminé"),
        "من": ("From", "Konum:", "De"),
        "أتممت": ("You have completed", "Tamamladınız:", "Vous avez terminé"),
        "بارك الله فيك، وجعلها في ميزان حسناتك.": ("May Allah bless you and place it in your scale of good deeds.", "Allah sizden razı olsun, sevap terazinize yazsın.", "Qu'Allah vous bénisse et l'inscrive dans vos bonnes actions."),
        "مشاركة": ("Share", "Paylaş", "Partager"),
        "يُقال": ("Repeat", "Tekrar", "À répéter"),
        "مرات": ("times", "kez", "fois"),
        "اكتمل الذكر": ("Dhikr completed", "Zikir tamamlandı", "Invocation terminée"),
        "المتبقي": ("Remaining", "Kalan", "Restant"),
        "تصفير العدّاد؟": ("Reset the counter?", "Sayaç sıfırlansın mı?", "Réinitialiser le compteur ?"),
        "تصفير": ("Reset", "Sıfırla", "Réinitialiser"),
        "إلغاء": ("Cancel", "Vazgeç", "Annuler"),
        "عدّ مفتوح": ("Open count", "Serbest sayım", "Comptage libre"),
        "اضغط للتسبيح": ("Tap to count", "Saymak için dokunun", "Touchez pour compter"),
        "العدد": ("count", "sayı", "compteur"),
        "الدورات": ("Rounds", "Turlar", "Cycles"),
        "مجموع اليوم": ("Today's Total", "Bugünün Toplamı", "Total du jour"),
        "الهدف": ("Goal", "Hedef", "Objectif"),
        "مفتوح": ("Open", "Serbest", "Libre"),
        "التنقل التلقائي بين الأذكار عند إتمام الهدف": ("Automatically move to the next dhikr when the goal is reached", "Hedefe ulaşınca otomatik olarak sonraki zikre geç", "Passer automatiquement à l'invocation suivante une fois l'objectif atteint"),
        "تصفير العدّاد": ("Reset Counter", "Sayacı Sıfırla", "Réinitialiser le compteur"),
        "إلى الكعبة المشرفة": ("to the Holy Kaaba", "Kâbe'ye", "vers la Kaaba"),
        "ش": ("N", "K", "N"),
        "ق": ("E", "D", "E"),
        "ج": ("S", "G", "S"),
        "غ": ("W", "B", "O"),
        "من الشمال": ("from North", "Kuzeyden", "depuis le nord"),
        "أنت باتجاه القبلة": ("You are facing the Qibla", "Kıbleye yöneldiniz", "Vous êtes face à la Qibla"),
        "المسافة إلى الكعبة": ("Distance to the Kaaba", "Kâbe'ye Mesafe", "Distance jusqu'à la Kaaba"),
        "كم": ("km", "km", "km"),
        "اتجاه جهازك": ("Your Device Direction", "Cihazınızın Yönü", "Direction de votre appareil"),
        "لدقة أفضل": ("For Better Accuracy", "Daha İyi Doğruluk İçin", "Pour une meilleure précision"),
        "حرّك الهاتف على شكل رقم 8 لمعايرة البوصلة، وابتعد عن المعادن والأجهزة الكهربائية. الاتجاه محسوب من الشمال الحقيقي.": ("Move your phone in a figure-8 to calibrate the compass, and stay away from metals and electrical devices. Direction is calculated from true north.", "Pusulayı kalibre etmek için telefonunuzu 8 şeklinde hareket ettirin; metal ve elektrikli cihazlardan uzak durun. Yön, gerçek kuzeye göre hesaplanır.", "Bougez votre téléphone en forme de 8 pour calibrer la boussole et éloignez-vous des métaux et appareils électriques. La direction est calculée depuis le nord vrai."),
        "تفعيل الموقع لدقة أعلى": ("Enable Location for Higher Accuracy", "Daha Yüksek Doğruluk İçin Konumu Etkinleştir", "Activer la localisation pour plus de précision"),
        "المظهر": ("Appearance", "Görünüm", "Apparence"),
        "الموقع والمواقيت والتنبيهات": ("Location, Times & Alerts", "Konum, Vakitler ve Bildirimler", "Lieu, horaires et alertes"),
        "اللغة": ("Language", "Dil", "Langue"),
        "الويدجت": ("Widgets", "Widget'lar", "Widgets"),
        "الخطوط": ("Fonts", "Yazı Tipleri", "Polices"),
        "مواقيت، أذكار، تاريخ هجري": ("Prayer, adhkar, Hijri date", "Vakit, zikir, Hicri tarih", "Prière, invocations, date hégirienne"),
        "تلقائي نفس شكل الجهاز": ("Automatic, matching the device", "Otomatik, cihaza uygun", "Automatique, selon l'appareil"),
        "إذا رغبت بالتغيير التلقائي للوضع الليلي حسب إعدادات الجهاز فعّل هذا الخيار.": ("Enable this to switch to night mode automatically based on your device settings.", "Cihaz ayarlarınıza göre gece moduna otomatik geçiş için bunu etkinleştirin.", "Activez ceci pour passer automatiquement en mode nuit selon les réglages de votre appareil."),
        "لون واحد للأقسام": ("Single Color for Sections", "Bölümler İçin Tek Renk", "Couleur unique pour les sections"),
        "استخدم لونًا واحدًا لأسماء الأقسام في الصفحة الرئيسية، أبيض أو أسود حسب لون الخلفية.": ("Use a single color for section names on the home page, white or black depending on the background.", "Ana sayfadaki bölüm adları için arka plana göre beyaz veya siyah tek renk kullanın.", "Utilisez une seule couleur pour les noms de sections, blanc ou noir selon le fond."),
        "اختر خلفية التطبيق": ("Choose the App Background", "Uygulama Arka Planını Seçin", "Choisissez le fond de l'application"),
        "اختر مظهرًا للنهار وآخر لليل، وسيتحوّل التطبيق بينهما تلقائيًا حسب إعدادات جهازك.": ("Choose a day appearance and a night appearance, and the app will switch between them automatically based on your device settings.", "Bir gündüz ve bir gece görünümü seçin; uygulama cihaz ayarlarınıza göre aralarında otomatik geçiş yapar.", "Choisissez une apparence de jour et une de nuit ; l'application basculera automatiquement selon vos réglages."),
        "مظهر النهار": ("Day Appearance", "Gündüz Görünümü", "Apparence de jour"),
        "مظهر الليل": ("Night Appearance", "Gece Görünümü", "Apparence de nuit"),
        "حجم خط الأذكار": ("Adhkar Font Size", "Zikir Yazı Boyutu", "Taille de police des invocations"),
        "الحجم": ("Size", "Boyut", "Taille"),
        "لون التطبيق": ("App Color", "Uygulama Rengi", "Couleur de l'application"),
        "ويدجت زيـن": ("Zain Widgets", "Zain Widget'ları", "Widgets Zain"),
        "أربعة ويدجت مميزة لشاشتك الرئيسية وشاشة القفل، بتتحدث لوحدها من غير ما تفتح التطبيق.": ("Four distinctive widgets for your home screen and lock screen, updating on their own without opening the app.", "Ana ekranınız ve kilit ekranınız için, uygulamayı açmadan kendi kendine güncellenen dört özel widget.", "Quatre widgets distinctifs pour votre écran d'accueil et de verrouillage, mis à jour automatiquement sans ouvrir l'application."),
        "مواقيت الصلاة": ("Prayer Times", "Namaz Vakitleri", "Horaires de prière"),
        "الصلاة القادمة والعدّاد + مواقيت اليوم كاملة": ("Next prayer and countdown + all of today's times", "Sonraki namaz ve geri sayım + bugünün tüm vakitleri", "Prochaine prière et compte à rebours + tous les horaires du jour"),
        "متبقي": ("Remaining", "Kalan", "Restant"),
        "ذكر اليوم": ("Dhikr of the Day", "Günün Zikri", "Invocation du jour"),
        "ذكر متجدد كل ساعة من أذكار الصباح والمساء": ("A dhikr renewed every hour from the morning and evening adhkar", "Sabah ve akşam zikirlerinden her saat yenilenen bir zikir", "Une invocation renouvelée chaque heure, parmi celles du matin et du soir"),
        "التاريخ الهجري": ("Hijri Date", "Hicri Tarih", "Date hégirienne"),
        "التاريخ الهجري والميلادي بتصميم أسود وذهبي": ("Hijri and Gregorian dates in a black-and-gold design", "Siyah-altın tasarımda Hicri ve Miladi tarihler", "Dates hégirienne et grégorienne en design noir et or"),
        "إزاي تضيف الويدجت؟": ("How to Add the Widget?", "Widget Nasıl Eklenir?", "Comment ajouter le widget ?"),
        "اضغط مطولًا على مكان فاضي في الشاشة الرئيسية.": ("Long-press an empty spot on the home screen.", "Ana ekranda boş bir alana uzun basın.", "Appuyez longuement sur un espace vide de l'écran d'accueil."),
        "اضغط علامة + فوق الشاشة.": ("Tap the + at the top of the screen.", "Ekranın üstündeki + simgesine dokunun.", "Touchez le + en haut de l'écran."),
        "ابحث عن «زيـن» واختر الويدجت والحجم اللي يعجبك.": ("Search for “Zain” and choose the widget and size you like.", "“Zain”i arayın ve beğendiğiniz widget ile boyutu seçin.", "Recherchez « Zain » et choisissez le widget et la taille souhaités."),
        "اضغط «إضافة الويدجت» وحركه للمكان المناسب.": ("Tap “Add Widget” and move it to the right spot.", "“Widget Ekle”ye dokunun ve uygun yere taşıyın.", "Touchez « Ajouter le widget » et placez-le au bon endroit."),
        "لشاشة القفل: اضغط مطولًا على شاشة القفل ← تخصيص ← إضافة ويدجت ← زيـن.": ("For the lock screen: long-press the lock screen → Customize → Add Widget → Zain.", "Kilit ekranı için: kilit ekranına uzun basın → Özelleştir → Widget Ekle → Zain.", "Pour l'écran de verrouillage : appui long → Personnaliser → Ajouter un widget → Zain."),
        "الموقع": ("Location", "Konum", "Lieu"),
        "استخدام موقعي الحالي": ("Use My Current Location", "Mevcut Konumumu Kullan", "Utiliser ma position actuelle"),
        "المدينة الحالية": ("Current City", "Mevcut Şehir", "Ville actuelle"),
        "السماح بالوصول للموقع": ("Allow Location Access", "Konum Erişimine İzin Ver", "Autoriser l'accès à la localisation"),
        "المدينة": ("City", "Şehir", "Ville"),
        "حساب المواقيت": ("Prayer Time Calculation", "Namaz Vakti Hesaplama", "Calcul des horaires"),
        "طريقة الحساب": ("Calculation Method", "Hesaplama Yöntemi", "Méthode de calcul"),
        "مذهب العصر": ("Asr Madhab", "İkindi Mezhebi", "École pour l'Asr"),
        "التنبيهات": ("Notifications", "Bildirimler", "Notifications"),
        "تنبيهات الصلوات": ("Prayer Notifications", "Namaz Bildirimleri", "Notifications de prière"),
        "التنبيه قبل الأذان": ("Alert Before the Adhan", "Ezandan Önce Uyarı", "Alerte avant l'adhan"),
        "قبل الأذان": ("Before the Adhan", "Ezandan Önce", "Avant l'adhan"),
        "عند الأذان": ("At the Adhan", "Ezan Vaktinde", "À l'adhan"),
        "قبل 5 دقائق": ("5 minutes before", "5 dakika önce", "5 minutes avant"),
        "قبل 10 دقائق": ("10 minutes before", "10 dakika önce", "10 minutes avant"),
        "قبل 15 دقيقة": ("15 minutes before", "15 dakika önce", "15 minutes avant"),
        "تنبيه": ("Alert for", "Bildirimi:", "Alerte pour"),
        "تذكير أذكار الصباح والمساء": ("Morning & Evening Adhkar Reminder", "Sabah ve Akşam Zikir Hatırlatıcısı", "Rappel des invocations du matin et du soir"),
        "عن زيـن": ("About Zain", "Zain Hakkında", "À propos de Zain"),
        "زيـن | Zain — رفيقك اليومي للصلاة والذكر. المواقيت تُحسب فلكيًا على جهازك دون الحاجة للإنترنت، ولا يجمع التطبيق أي بيانات عنك.": ("Zain — your daily companion for prayer and dhikr. Times are calculated astronomically on your device without internet, and the app collects no data about you.", "Zain — namaz ve zikir için günlük yoldaşınız. Vakitler internet olmadan cihazınızda astronomik olarak hesaplanır ve uygulama hakkınızda hiçbir veri toplamaz.", "Zain — votre compagnon quotidien pour la prière et le dhikr. Les horaires sont calculés astronomiquement sur votre appareil, sans internet, et l'application ne collecte aucune donnée."),
        "الإصدار": ("Version", "Sürüm", "Version"),
        "الأذكار مختارات من «حصن المسلم». يُرجى التحقق من مواقيت مسجدك المحلي عند الاختلاف.": ("The adhkar are selections from Hisn al-Muslim. Please check your local mosque's times if they differ.", "Zikirler Hisnü'l-Müslim'den seçmelerdir. Farklılık olursa lütfen yerel caminizin vakitlerini kontrol edin.", "Les invocations sont une sélection de Hisn al-Muslim. Veuillez vérifier les horaires de votre mosquée locale en cas de différence."),
        "الحقوق محفوظة للمبرمج": ("All rights reserved to the developer", "Tüm hakları geliştiriciye aittir", "Tous droits réservés au développeur"),
        "زمردي": ("Emerald", "Zümrüt", "Émeraude"),
        "ليلي": ("Midnight", "Gece", "Minuit"),
        "رملي": ("Sand", "Kum", "Sable"),
        "عنابي": ("Burgundy", "Bordo", "Bordeaux"),
        "أسود وذهبي": ("Black & Gold", "Siyah ve Altın", "Noir et or"),
        "بنفسجي ملكي": ("Royal Purple", "Kraliyet Moru", "Violet royal"),
        "محيطي": ("Ocean", "Okyanus", "Océan"),
        "وردي": ("Rose", "Gül", "Rose"),
        "غروب": ("Sunset", "Gün Batımı", "Coucher de soleil"),
        "غابة": ("Forest", "Orman", "Forêt"),
        "جرافيت": ("Graphite", "Grafit", "Graphite"),
        "قرمزي": ("Crimson", "Kızıl", "Cramoisi"),
        "لافندر": ("Lavender", "Lavanta", "Lavande"),
        "قهوة": ("Coffee", "Kahve", "Café"),
        "فيروزي": ("Turquoise", "Turkuaz", "Turquoise"),
        "الأميري الكلاسيكي": ("Classic Amiri", "Klasik Amiri", "Amiri classique"),
        "المستدير العصري": ("Modern Rounded", "Modern Yuvarlak", "Arrondi moderne"),
        "النظام الأنيق": ("Elegant System", "Zarif Sistem", "Système élégant"),
        "الكلاسيكي الفاخر": ("Luxury Classic", "Lüks Klasik", "Classique luxueux"),
        "الهيئة المصرية العامة للمساحة": ("Egyptian General Authority of Survey", "Mısır Genel Ölçme Kurumu", "Autorité générale égyptienne de géodésie"),
        "أم القرى (مكة المكرمة)": ("Umm al-Qura (Makkah)", "Ümmülkura (Mekke)", "Umm al-Qura (La Mecque)"),
        "رابطة العالم الإسلامي": ("Muslim World League", "Dünya İslam Birliği", "Ligue islamique mondiale"),
        "أمريكا الشمالية (ISNA)": ("North America (ISNA)", "Kuzey Amerika (ISNA)", "Amérique du Nord (ISNA)"),
        "جامعة العلوم الإسلامية، كراتشي": ("University of Islamic Sciences, Karachi", "İslami İlimler Üniversitesi, Karaçi", "Université des sciences islamiques, Karachi"),
        "الإمارات": ("UAE", "BAE", "Émirats arabes unis"),
        "الكويت": ("Kuwait", "Kuveyt", "Koweït"),
        "قطر": ("Qatar", "Katar", "Qatar"),
        "الجمهور (شافعي/مالكي/حنبلي)": ("Majority (Shafi'i/Maliki/Hanbali)", "Cumhur (Şafii/Maliki/Hanbeli)", "Majorité (chaféite/malikite/hanbalite)"),
        "الحنفية": ("Hanafi", "Hanefi", "Hanafite"),
        "القاهرة": ("Cairo", "Kahire", "Le Caire"),
        "الجيزة": ("Giza", "Gize", "Gizeh"),
        "الإسكندرية": ("Alexandria", "İskenderiye", "Alexandrie"),
        "المنصورة": ("Mansoura", "Mansura", "Mansourah"),
        "طنطا": ("Tanta", "Tanta", "Tanta"),
        "أسيوط": ("Asyut", "Asyut", "Assiout"),
        "الأقصر": ("Luxor", "Luksor", "Louxor"),
        "أسوان": ("Aswan", "Asvan", "Assouan"),
        "مكة المكرمة": ("Makkah", "Mekke", "La Mecque"),
        "المدينة المنورة": ("Madinah", "Medine", "Médine"),
        "الرياض": ("Riyadh", "Riyad", "Riyad"),
        "جدة": ("Jeddah", "Cidde", "Djeddah"),
        "دبي": ("Dubai", "Dubai", "Dubaï"),
        "أبوظبي": ("Abu Dhabi", "Abu Dabi", "Abou Dabi"),
        "الدوحة": ("Doha", "Doha", "Doha"),
        "عمّان": ("Amman", "Amman", "Amman"),
        "القدس": ("Jerusalem", "Kudüs", "Jérusalem"),
    ]
}

enum AppFont: String, CaseIterable, Identifiable {
    case serif, rounded, classic, mono
    /// mono كان مكررًا للسيريف، أُزيل من القائمة وبقي للتوافق مع الإعدادات المحفوظة.
    static var allCases: [AppFont] { [.serif, .rounded, .classic] }
    var id: String { rawValue }
    var name: String {
        switch self {
        case .serif: return "الأميري الكلاسيكي"
        case .rounded: return "المستدير العصري"
        case .classic: return "النظام الأنيق"
        case .mono: return "الكلاسيكي الفاخر"
        }
    }
    var design: Font.Design {
        switch self {
        case .serif: return .serif
        case .rounded: return .rounded
        case .classic: return .default
        case .mono: return .serif
        }
    }
}
