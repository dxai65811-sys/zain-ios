import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case ar, en, tr, fr
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ar: return "العربية"
        case .en: return "English"
        case .tr: return "Türkçe"
        case .fr: return "Français"
        }
    }
    var isRTL: Bool { self == .ar }

    func tr(_ key: String) -> String {
        if self == .ar { return key }
        return Self.table[key]?[self] ?? key
    }

    static let table: [String: [AppLanguage: String]] = [
        "قوة الحب": [.en: "Power of Love", .tr: "Aşkın Gücü", .fr: "La Force de l'Amour"],
        "لكل قلب قصة": [.en: "Every heart has a story", .tr: "Her kalbin bir hikâyesi var", .fr: "Chaque cœur a une histoire"],
        "الحلقات": [.en: "Episodes", .tr: "Bölümler", .fr: "Épisodes"],
        "الإعدادات": [.en: "Settings", .tr: "Ayarlar", .fr: "Réglages"],
        "الصوت": [.en: "Sound", .tr: "Ses", .fr: "Son"],
        "اللغة": [.en: "Language", .tr: "Dil", .fr: "Langue"],
        "الموسم الحالي": [.en: "Current season", .tr: "Güncel sezon", .fr: "Saison actuelle"],
        "المدبلج": [.en: "Dubbed", .tr: "Dublajlı", .fr: "Doublé"],
        "النسخة المدبلجة": [.en: "Dubbed version", .tr: "Dublajlı sürüm", .fr: "Version doublée"],
        "المفضلة": [.en: "Favorites", .tr: "Favoriler", .fr: "Favoris"],
        "أكمل المشاهدة": [.en: "Continue watching", .tr: "İzlemeye devam et", .fr: "Continuer à regarder"],
        "ابحث برقم الحلقة…": [.en: "Search by episode number…", .tr: "Bölüm numarasıyla ara…", .fr: "Rechercher par numéro…"],
        "الحلقة": [.en: "Episode", .tr: "Bölüm", .fr: "Épisode"],
        "جديد": [.en: "New", .tr: "Yeni", .fr: "Nouveau"],
        "أحدث حلقة": [.en: "Latest episode", .tr: "Son bölüm", .fr: "Dernier épisode"],
        "شاهد الآن": [.en: "Watch now", .tr: "Şimdi izle", .fr: "Regarder"],
        "لسه ما ضفتش حلقات للمفضلة": [.en: "No favorite episodes yet", .tr: "Henüz favori bölüm yok", .fr: "Aucun épisode favori"],
        "لا توجد حلقات مطابقة": [.en: "No matching episodes", .tr: "Eşleşen bölüm yok", .fr: "Aucun épisode correspondant"],
        "اسحب لتحت لتحديث الحلقات الجديدة من القناة الرسمية": [.en: "Pull down to refresh new episodes from the official channel", .tr: "Resmi kanaldan yeni bölümler için aşağı çekin", .fr: "Tirez vers le bas pour actualiser"],
        "الحلقات ملك لأصحابها وتُشغَّل من القناة الرسمية للبرنامج على يوتيوب": [.en: "Episodes belong to their owners and play from the program's official YouTube channel", .tr: "Bölümler sahiplerine aittir ve resmi YouTube kanalından oynatılır", .fr: "Les épisodes appartiennent à leurs propriétaires et sont lus depuis la chaîne officielle"],
        "في المفضلة": [.en: "In favorites", .tr: "Favorilerde", .fr: "Dans les favoris"],
        "أضف للمفضلة": [.en: "Add to favorites", .tr: "Favorilere ekle", .fr: "Ajouter aux favoris"],
        "فتح في يوتيوب": [.en: "Open in YouTube", .tr: "YouTube'da aç", .fr: "Ouvrir dans YouTube"],
        "المشاهدة على Prime Video": [.en: "Watch on Prime Video", .tr: "Prime Video'da izle", .fr: "Regarder sur Prime Video"],
        "المدة": [.en: "Duration", .tr: "Süre", .fr: "Durée"],
        "الحلقة تُشغَّل من القناة الرسمية للبرنامج على يوتيوب. لو عندك يوتيوب بريميوم هتشتغل بدون إعلانات وبأعلى جودة تلقائيًا.": [.en: "The episode plays from the program's official YouTube channel. With YouTube Premium it plays ad-free in the highest quality.", .tr: "Bölüm resmi YouTube kanalından oynatılır. YouTube Premium ile reklamsız ve en yüksek kalitede oynatılır.", .fr: "L'épisode est lu depuis la chaîne officielle. Avec YouTube Premium, sans publicité et en haute qualité."],
        "المظهر": [.en: "Appearance", .tr: "Görünüm", .fr: "Apparence"],
        "شبكة": [.en: "Grid", .tr: "Izgara", .fr: "Grille"],
        "قائمة": [.en: "List", .tr: "Liste", .fr: "Liste"],
        "ترتيب الحلقات": [.en: "Episode order", .tr: "Bölüm sıralaması", .fr: "Ordre des épisodes"],
        "الأحدث أولًا": [.en: "Newest first", .tr: "Önce en yeni", .fr: "Plus récents d'abord"],
        "الأقدم أولًا": [.en: "Oldest first", .tr: "Önce en eski", .fr: "Plus anciens d'abord"],
        "إعادة تعيين": [.en: "Reset", .tr: "Sıfırla", .fr: "Réinitialiser"],
        "مسح المفضلة والمشاهَدة": [.en: "Clear favorites & watched", .tr: "Favorileri ve izlenenleri temizle", .fr: "Effacer favoris et vus"],
        "عن التطبيق": [.en: "About", .tr: "Hakkında", .fr: "À propos"],
        "الاهتزاز عند اللمس": [.en: "Touch haptics", .tr: "Dokunma titreşimi", .fr: "Vibrations tactiles"],
        "مؤثرات الحركة": [.en: "Motion effects", .tr: "Hareket efektleri", .fr: "Effets de mouvement"],
        "مستوى صوت المشغّل": [.en: "Player volume", .tr: "Oynatıcı sesi", .fr: "Volume du lecteur"],
        "كتم الصوت": [.en: "Mute", .tr: "Sessize al", .fr: "Muet"],
        "يُطبَّق مستوى الصوت على مشغّل الحلقات داخل التطبيق ويُحفظ لجلستك الجاية.": [.en: "Volume applies to the in-app episode player and is remembered.", .tr: "Ses seviyesi uygulama içi oynatıcıya uygulanır ve hatırlanır.", .fr: "Le volume s'applique au lecteur intégré et est mémorisé."],
        "اختر لغة الواجهة": [.en: "Choose interface language", .tr: "Arayüz dilini seçin", .fr: "Choisissez la langue"],
        "عناوين الحلقات تبقى كما نُشرت على القناة الرسمية.": [.en: "Episode titles stay as published on the official channel.", .tr: "Bölüm başlıkları resmi kanalda yayınlandığı gibi kalır.", .fr: "Les titres restent tels que publiés."],
        "تم المسح": [.en: "Cleared", .tr: "Temizlendi", .fr: "Effacé"],
    ]
}

final class AppPrefs: ObservableObject {
    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "appLanguage") }
    }
    @Published var gridLayout: Bool {
        didSet { UserDefaults.standard.set(gridLayout, forKey: "gridLayout") }
    }
    @Published var sortAscending: Bool {
        didSet { UserDefaults.standard.set(sortAscending, forKey: "sortAscending") }
    }
    @Published var hapticsOn: Bool {
        didSet { UserDefaults.standard.set(hapticsOn, forKey: "hapticsOn") }
    }
    @Published var motionOn: Bool {
        didSet { UserDefaults.standard.set(motionOn, forKey: "motionOn") }
    }
    @Published var volume: Double {
        didSet { UserDefaults.standard.set(volume, forKey: "playerVolume") }
    }
    @Published var muted: Bool {
        didSet { UserDefaults.standard.set(muted, forKey: "playerMuted") }
    }

    init() {
        let d = UserDefaults.standard
        language = AppLanguage(rawValue: d.string(forKey: "appLanguage") ?? "ar") ?? .ar
        gridLayout = d.object(forKey: "gridLayout") as? Bool ?? true
        sortAscending = d.object(forKey: "sortAscending") as? Bool ?? false
        hapticsOn = d.object(forKey: "hapticsOn") as? Bool ?? true
        motionOn = d.object(forKey: "motionOn") as? Bool ?? true
        volume = d.object(forKey: "playerVolume") as? Double ?? 1.0
        muted = d.object(forKey: "playerMuted") as? Bool ?? false
    }

    func tr(_ key: String) -> String { language.tr(key) }
}
