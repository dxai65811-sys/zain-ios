import Foundation

struct Episode: Codable, Identifiable, Hashable {
    let n: Int
    let id: String
    let dur: Int
    var seasonKey: String = "current"
    var key: String { seasonKey + "-" + String(n) }
    var thumbURL: URL? { URL(string: "https://i.ytimg.com/vi/" + id + "/hqdefault.jpg") }
    var durationText: String {
        let h = dur / 3600
        let m = (dur % 3600) / 60
        return h > 0 ? "\(h) س \(m) د" : "\(m) دقيقة"
    }
    enum CodingKeys: String, CodingKey { case n, id, dur }
}

struct Season: Codable, Identifiable {
    let key: String
    let title: String
    var episodes: [Episode]
    var id: String { key }
}

struct EpisodeData: Codable {
    let channelId: String
    let seasons: [Season]
}

final class EpisodeStore: ObservableObject {
    @Published var seasons: [Season] = []
    @Published var newEpisodes: [Episode] = []
    @Published var favorites: Set<String> = []
    @Published var lastWatchedKey: String? = nil
    @Published var watched: Set<String> = []

    private let defaults = UserDefaults.standard

    init() {
        loadEmbedded()
        favorites = Set(defaults.stringArray(forKey: "favorites") ?? [])
        watched = Set(defaults.stringArray(forKey: "watched") ?? [])
        lastWatchedKey = defaults.string(forKey: "lastWatched")
    }

    private func loadEmbedded() {
        guard let url = Bundle.main.url(forResource: "episodes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(EpisodeData.self, from: data) else { return }
        seasons = decoded.seasons.map { season in
            var s = season
            s.episodes = season.episodes.map { ep in
                var e = ep
                e.seasonKey = season.key
                return e
            }.sorted { $0.n > $1.n }
            return s
        }
    }

    var allEpisodes: [Episode] { seasons.flatMap { $0.episodes } + newEpisodes }

    func episode(forKey key: String) -> Episode? {
        allEpisodes.first { $0.key == key }
    }

    func toggleFavorite(_ ep: Episode) {
        if favorites.contains(ep.key) { favorites.remove(ep.key) } else { favorites.insert(ep.key) }
        defaults.set(Array(favorites), forKey: "favorites")
    }

    func resetFavoritesAndWatched() {
        favorites = []
        watched = []
        lastWatchedKey = nil
        defaults.removeObject(forKey: "favorites")
        defaults.removeObject(forKey: "watched")
        defaults.removeObject(forKey: "lastWatched")
    }

    func markWatched(_ ep: Episode) {
        watched.insert(ep.key)
        lastWatchedKey = ep.key
        defaults.set(Array(watched), forKey: "watched")
        defaults.set(ep.key, forKey: "lastWatched")
    }

    /// Fetch the official channel RSS feed and surface full episodes newer than the embedded list.
    func refreshFromRSS() async {
        guard let current = seasons.first(where: { $0.key == "current" }) else { return }
        let maxEmbedded = current.episodes.map { $0.n }.max() ?? 0
        guard let url = URL(string: "https://www.youtube.com/feeds/videos.xml?channel_id=UC2AO0bNRrAemIRVHPzCcJBw"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let xml = String(data: data, encoding: .utf8) else { return }
        var found: [Episode] = []
        let entries = xml.components(separatedBy: "<entry>")
        for entry in entries.dropFirst() {
            guard let idRange = entry.range(of: "<yt:videoId>"),
                  let idEnd = entry.range(of: "</yt:videoId>", range: idRange.upperBound..<entry.endIndex) else { continue }
            let videoId = String(entry[idRange.upperBound..<idEnd.lowerBound])
            guard let tRange = entry.range(of: "<title>"),
                  let tEnd = entry.range(of: "</title>", range: tRange.upperBound..<entry.endIndex) else { continue }
            let title = String(entry[tRange.upperBound..<tEnd.lowerBound])
            if title.contains("مدبلج") || title.contains("Arabic Dubbed") { continue }
            var number: Int? = nil
            for pattern in ["الحلقة\\s*(\\d+)", "Episode\\s*(\\d+)", "MENA\\s*(\\d+)"] {
                if let regex = try? NSRegularExpression(pattern: pattern),
                   let match = regex.firstMatch(in: title, range: NSRange(title.startIndex..., in: title)),
                   let r = Range(match.range(at: 1), in: title) {
                    number = Int(title[r])
                    break
                }
            }
            guard let n = number, n > maxEmbedded else { continue }
            if title.contains("Trailer") || title.contains("Preview") || title.contains("إعلان") { continue }
            var ep = Episode(n: n, id: videoId, dur: 0)
            ep.seasonKey = "current"
            if !found.contains(where: { $0.n == n }) { found.append(ep) }
        }
        let sorted = found.sorted { $0.n > $1.n }
        await MainActor.run { self.newEpisodes = sorted }
    }
}
