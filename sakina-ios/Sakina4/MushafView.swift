import SwiftUI

struct Surah: Decodable, Identifiable {
    let n: Int
    let name: String
    let en: String
    let type: String
    let ayahs: [String]
    var id: Int { n }
}

enum QuranStore {
    static func load() -> [Surah] {
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Surah].self, from: data) else { return [] }
        return decoded
    }
}

struct MushafView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var surahs: [Surah] = []
    @State private var loaded = false
    @State private var query = ""
    @AppStorage("bookmarks") private var bookmarksRaw = ""
    @AppStorage("quranFontSize") private var fontSize = 24.0

    var filtered: [Surah] {
        if query.isEmpty { return surahs }
        return surahs.filter { $0.name.contains(query) || $0.en.lowercased().contains(query.lowercased()) || "\($0.n)" == query }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !loaded {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(L10n.t("loadingQuran")).foregroundStyle(.secondary)
                    }
                } else if surahs.isEmpty {
                    Text(L10n.t("loadFailed")).foregroundStyle(.secondary).padding()
                } else {
                    List(filtered) { surah in
                        NavigationLink { SurahReader(surah: surah) } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Rectangle().fill(Theme.gold.opacity(0.18)).frame(width: 38, height: 38)
                                        .rotationEffect(.degrees(45))
                                    Text("\(surah.n)").font(.subheadline.bold()).foregroundStyle(Theme.emerald)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(surah.name).font(.headline)
                                    Text("\(surah.en) • \(surah.ayahs.count) \(L10n.t("ayahs"))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if bookmarksRaw.split(separator: ",").contains("\(surah.n)") {
                                    Image(systemName: "bookmark.fill").foregroundStyle(Theme.gold)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(L10n.t("mushaf"))
            .searchable(text: $query, prompt: L10n.t("searchPrompt"))
            .task {
                if !loaded {
                    let result = await Task.detached(priority: .userInitiated) { QuranStore.load() }.value
                    surahs = result
                    loaded = true
                }
            }
        }
    }
}

struct SurahReader: View {
    let surah: Surah
    @AppStorage("quranFontSize") private var fontSize = 24.0
    @AppStorage("bookmarks") private var bookmarksRaw = ""
    @EnvironmentObject var toasts: ToastCenter

    var bookmarked: Bool { bookmarksRaw.split(separator: ",").contains("\(surah.n)") }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .trailing, spacing: 14) {
                Text(surah.name).font(.largeTitle.bold()).frame(maxWidth: .infinity)
                if surah.n != 1 && surah.n != 9 {
                    Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                        .font(.system(size: fontSize, weight: .semibold))
                        .frame(maxWidth: .infinity).multilineTextAlignment(.center)
                }
                ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { idx, ayah in
                    VStack(alignment: .trailing, spacing: 6) {
                        Text(ayah).font(.system(size: fontSize))
                            .multilineTextAlignment(.trailing).lineSpacing(8)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        HStack {
                            Text("﴿\(idx + 1)﴾").font(.caption).foregroundStyle(Theme.gold)
                            Spacer()
                            Button {
                                UIPasteboard.general.string = ayah
                                toasts.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                            } label: { Image(systemName: "doc.on.doc") }
                            ShareLink(item: ayah) { Image(systemName: "square.and.arrow.up") }
                        }
                    }
                    .padding(12)
                    .background(Color.secondary.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(16)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .navigationTitle(surah.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 14) {
                    Button { fontSize = min(40, fontSize + 2) } label: { Image(systemName: "textformat.size.larger") }
                    Button { fontSize = max(16, fontSize - 2) } label: { Image(systemName: "textformat.size.smaller") }
                    Button {
                        var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
                        if bookmarked { set.remove("\(surah.n)") } else { set.insert("\(surah.n)") }
                        bookmarksRaw = set.sorted().joined(separator: ",")
                        toasts.show(bookmarked ? L10n.t("bookmarkRemoved") : L10n.t("bookmarkAdded"), icon: "bookmark.fill")
                    } label: { Image(systemName: bookmarked ? "bookmark.fill" : "bookmark") }
                }
            }
        }
        .onAppear { UserDefaults.standard.set(surah.n, forKey: "lastSurah") }
    }
}
