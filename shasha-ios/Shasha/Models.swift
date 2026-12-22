import SwiftUI

struct TitleItem: Codable, Identifiable, Hashable {
    let id: String
    let kind: String // movie / series
    let title: String
    let year: String
    let genre: String
    let overview: String
    let poster: String
    let backdrop: String
    let rating: Double
    let trailer: String
    let artist: String
    let duration: Int
    var isArabic: Bool { title.unicodeScalars.contains { $0.value >= 0x600 && $0.value <= 0x6FF } }
}

enum AppLanguage: String, CaseIterable {
    case ar, en, tr, fr
    var label: String {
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
        return L10n.table[key]?[self] ?? key
    }
}

enum L10n {
    static let table: [String: [AppLanguage: String]] = [
        "الرئيسية": [.en: "Home", .tr: "Ana Sayfa", .fr: "Accueil"],
        "بحث": [.en: "Search", .tr: "Ara", .fr: "Recherche"],
        "مكتبتي": [.en: "My Library", .tr: "Kütüphanem", .fr: "Ma bibliothèque"],
        "الإعدادات": [.en: "Settings", .tr: "Ayarlar", .fr: "Réglages"],
        "شاهد التريلر": [.en: "Watch Trailer", .tr: "Fragmanı İzle", .fr: "Voir la bande-annonce"],
        "الأفلام الرائجة": [.en: "Trending Movies", .tr: "Trend Filmler", .fr: "Films tendance"],
        "المسلسلات الرائجة": [.en: "Trending Series", .tr: "Trend Diziler", .fr: "Séries tendance"],
        "الأعلى تقييمًا": [.en: "Top Rated", .tr: "En Yüksek Puanlı", .fr: "Mieux notés"],
        "اختيارات عربية": [.en: "Arabic Picks", .tr: "Arap Seçkisi", .fr: "Sélection arabe"],
        "أضف لمكتبتي": [.en: "Add to Library", .tr: "Kütüphaneye Ekle", .fr: "Ajouter à la bibliothèque"],
        "في مكتبتي": [.en: "In My Library", .tr: "Kütüphanemde", .fr: "Dans ma bibliothèque"],
        "المفضلة": [.en: "Favorites", .tr: "Favoriler", .fr: "Favoris"],
        "قائمة المشاهدة": [.en: "Watchlist", .tr: "İzleme Listesi", .fr: "À regarder"],
        "شاهدته": [.en: "Watched", .tr: "İzlendi", .fr: "Vu"],
        "شاهد على المنصات الرسمية": [.en: "Watch on Official Platforms", .tr: "Resmi Platformlarda İzle", .fr: "Regarder sur les plateformes officielles"],
        "ابحث عن فيلم أو مسلسل": [.en: "Search a movie or series", .tr: "Film veya dizi ara", .fr: "Rechercher un film ou une série"],
        "اللغة": [.en: "Language", .tr: "Dil", .fr: "Langue"],
        "عن شاشة": [.en: "About Shasha", .tr: "Shasha Hakkında", .fr: "À propos de Shasha"],
        "فيلم": [.en: "Movie", .tr: "Film", .fr: "Film"],
        "مسلسل": [.en: "Series", .tr: "Dizi", .fr: "Série"],
        "القصة": [.en: "Overview", .tr: "Konu", .fr: "Synopsis"],
        "مكتبتك فارغة": [.en: "Your library is empty", .tr: "Kütüphaneniz boş", .fr: "Votre bibliothèque est vide"],
        "لا نتائج": [.en: "No results", .tr: "Sonuç yok", .fr: "Aucun résultat"],
        "دقيقة": [.en: "min", .tr: "dk", .fr: "min"],
        "الكل": [.en: "All", .tr: "Tümü", .fr: "Tout"],
        "أفلام": [.en: "Movies", .tr: "Filmler", .fr: "Films"],
        "مسلسلات": [.en: "Series", .tr: "Diziler", .fr: "Séries"],
        "مسح المكتبة": [.en: "Clear Library", .tr: "Kütüphaneyi Temizle", .fr: "Effacer la bibliothèque"],
        "أكمل المشاهدة": [.en: "Continue Watching", .tr: "İzlemeye Devam Et", .fr: "Continuer à regarder"],
        "عناوين مشابهة": [.en: "Similar Titles", .tr: "Benzer Başlıklar", .fr: "Titres similaires"],
        "طاقم العمل": [.en: "Cast", .tr: "Oyuncular", .fr: "Distribution"],
        "تشغيل": [.en: "Play", .tr: "Oynat", .fr: "Lecture"],
        "التريلر الرسمي": [.en: "Official Trailer", .tr: "Resmi Fragman", .fr: "Bande-annonce officielle"],
    ]
}

@MainActor
final class Store: ObservableObject {
    @Published var catalog: [TitleItem] = []
    @Published var favorites: Set<String> = []
    @Published var watchlist: Set<String> = []
    @Published var watched: Set<String> = []
    @Published var trailerHistory: [String] = []
    @Published var language: AppLanguage = .ar {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "shasha.lang") }
    }
    init() {
        if let raw = UserDefaults.standard.string(forKey: "shasha.lang"),
           let lang = AppLanguage(rawValue: raw) { language = lang }
        favorites = Set(UserDefaults.standard.stringArray(forKey: "shasha.fav") ?? [])
        watchlist = Set(UserDefaults.standard.stringArray(forKey: "shasha.watch") ?? [])
        watched = Set(UserDefaults.standard.stringArray(forKey: "shasha.seen") ?? [])
        trailerHistory = UserDefaults.standard.stringArray(forKey: "shasha.trailers") ?? []
        if let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let items = try? JSONDecoder().decode([TitleItem].self, from: data) {
            catalog = items
        }
    }
    func save() {
        UserDefaults.standard.set(Array(favorites), forKey: "shasha.fav")
        UserDefaults.standard.set(Array(watchlist), forKey: "shasha.watch")
        UserDefaults.standard.set(Array(watched), forKey: "shasha.seen")
        UserDefaults.standard.set(trailerHistory, forKey: "shasha.trailers")
    }
    func toggle(_ set: inout Set<String>, _ id: String) {
        if set.contains(id) { set.remove(id) } else { set.insert(id) }
        save()
    }
    var movies: [TitleItem] { catalog.filter { $0.kind == "movie" } }
    var series: [TitleItem] { catalog.filter { $0.kind == "series" } }
    var topRated: [TitleItem] { catalog.filter { $0.rating > 0 }.sorted { $0.rating > $1.rating } }
    var arabicPicks: [TitleItem] { catalog.filter { $0.isArabic } }
    var hero: [TitleItem] {
        let picks = Array(topRated.prefix(4)) + Array(movies.prefix(4))
        var seen = Set<String>(); var out: [TitleItem] = []
        for p in picks where !seen.contains(p.id) { seen.insert(p.id); out.append(p) }
        return Array(out.prefix(6))
    }
    func items(_ ids: Set<String>) -> [TitleItem] { catalog.filter { ids.contains($0.id) } }
    func recordTrailer(_ id: String) {
        trailerHistory.removeAll { $0 == id }
        trailerHistory.insert(id, at: 0)
        trailerHistory = Array(trailerHistory.prefix(12))
        save()
    }
    var continueWatching: [TitleItem] {
        trailerHistory.compactMap { id in catalog.first { $0.id == id } }
    }
    func similar(to item: TitleItem) -> [TitleItem] {
        let genres = Set(item.genre.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
        return catalog.filter { $0.id != item.id && ($0.kind == item.kind) }
            .sorted { a, b in
                let sa = genres.intersection(Set(a.genre.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })).count
                let sb = genres.intersection(Set(b.genre.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })).count
                if sa != sb { return sa > sb }
                return a.rating > b.rating
            }
            .prefix(10).map { $0 }
    }
    func fetchCast(for item: TitleItem) async -> [String] {
        guard item.kind == "series", item.id.hasPrefix("s"),
              let url = URL(string: "https://api.tvmaze.com/shows/\(item.id.dropFirst())/cast") else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let raw = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []
            return raw.prefix(10).compactMap { entry in
                let person = (entry["person"] as? [String: Any])?["name"] as? String
                let character = (entry["character"] as? [String: Any])?["name"] as? String
                guard let person else { return nil }
                return character.map { "\(person) — \($0)" } ?? person
            }
        } catch { return [] }
    }

    // Runtime search via TVmaze (free, keyless) for series not in seed catalog.
    func searchRemote(_ query: String) async -> [TitleItem] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let url = URL(string: "https://api.tvmaze.com/search/shows?q=\(q)") else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let raw = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []
            return raw.compactMap { entry in
                guard let s = entry["show"] as? [String: Any],
                      let sid = s["id"] as? Int,
                      let name = s["name"] as? String,
                      let image = s["image"] as? [String: Any],
                      let poster = image["original"] as? String else { return nil }
                let summary = (s["summary"] as? String ?? "")
                    .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                let rating = (s["rating"] as? [String: Any])?["average"] as? Double ?? 0
                let genres = (s["genres"] as? [String] ?? []).joined(separator: ", ")
                let year = String(((s["premiered"] as? String) ?? "").prefix(4))
                return TitleItem(id: "s\(sid)", kind: "series", title: name, year: year,
                                 genre: genres, overview: summary, poster: poster, backdrop: poster,
                                 rating: rating, trailer: "", artist: "", duration: s["averageRuntime"] as? Int ?? 0)
            }
        } catch { return [] }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

extension View {
    func glassBar() -> some View {
        modifier(GlassModifier())
    }
}
struct GlassModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content.background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
        }
    }
}

extension View {
    func glassCard(corner: CGFloat = 22) -> some View {
        modifier(GlassCardModifier(corner: corner))
    }
}
struct GlassCardModifier: ViewModifier {
    let corner: CGFloat
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: corner))
        } else {
            content.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: corner))
                .overlay(RoundedRectangle(cornerRadius: corner).stroke(Color.white.opacity(0.14), lineWidth: 1))
        }
    }
}

enum Theme {
    static let gold = Color(red: 0.91, green: 0.72, blue: 0.36)
    static let goldLight = Color(red: 1.0, green: 0.86, blue: 0.55)
    static let bg = Color(red: 0.03, green: 0.03, blue: 0.06)
    static let card = Color.white.opacity(0.07)
}
