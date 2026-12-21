import Foundation

struct Surah: Codable, Identifiable, Hashable {
    let n: Int
    let name: String
    let en: String
    let type: String
    let ayahs: [String]

    var id: Int { n }
    var ayahCount: Int { ayahs.count }
    var typeArabic: String { type == "Meccan" ? "مكية" : "مدنية" }
}

enum QuranData {
    static let surahs: [Surah] = load()
    static let totalAyahs = 6236

    private static func load() -> [Surah] {
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Surah].self, from: data) else {
            return []
        }
        return decoded
    }

    static func surah(_ number: Int) -> Surah? {
        surahs.first { $0.n == number }
    }
}

struct AyahRef: Identifiable, Hashable {
    let surah: Int
    let ayah: Int // 1-based
    let surahName: String
    let text: String

    var id: String { "\(surah):\(ayah)" }
    var key: String { "\(surah):\(ayah)" }
}
