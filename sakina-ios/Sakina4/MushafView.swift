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
    @State private var segment = 0

    /// Standard juz' starting points (surah, ayah).
    static let ajza: [(Int, Int)] = [
        (1,1),(2,142),(2,253),(3,93),(4,24),(4,148),(5,82),(6,111),(7,88),(8,41),
        (9,93),(11,6),(12,53),(15,1),(17,1),(18,75),(21,1),(23,1),(25,21),(27,56),
        (29,46),(33,31),(36,28),(39,32),(41,47),(46,1),(51,31),(58,1),(67,1),(78,1)
    ]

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
                    VStack(spacing: 0) {
                        Picker("", selection: $segment) {
                            Text(L10n.t("mushaf")).tag(0)
                            Text("الأجزاء").tag(1)
                        }
                        .pickerStyle(.segmented).padding(.horizontal, 16).padding(.vertical, 8)
                        if segment == 1 {
                            List(Array(Self.ajza.enumerated()), id: \.offset) { idx, start in
                                if let surah = surahs.first(where: { $0.n == start.0 }) {
                                    NavigationLink { SurahReader(surah: surah, startAyah: start.1) } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                Rectangle().fill(Theme.emerald.opacity(0.15))
                                                    .frame(width: 38, height: 38).rotationEffect(.degrees(45))
                                                Text("\(idx + 1)").font(.subheadline.bold())
                                                    .foregroundStyle(Theme.emerald)
                                            }
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("الجزء \(idx + 1)").font(.headline)
                                                Text("\(surah.name) • \(start.1)")
                                                    .font(.caption).foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                            }
                            .listStyle(.plain)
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
    var startAyah: Int = 1
    @State private var pageMode = true
    @AppStorage("ayahBookmarks") private var ayahBookmarksRaw = ""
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
                if pageMode {
                    // Mushaf page: continuous text with ayah markers in a gold frame.
                    Text(pageText)
                        .font(.system(size: fontSize)).lineSpacing(10)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(18)
                        .background(Color(red: 0.98, green: 0.95, blue: 0.87))
                        .foregroundStyle(Color(red: 0.12, green: 0.10, blue: 0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.gold, lineWidth: 2))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.gold.opacity(0.5), lineWidth: 1).padding(5))
                } else {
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
                    .background(ayahBookmarksRaw.split(separator: ",").contains("\(surah.n):\(idx + 1)")
                        ? Theme.gold.opacity(0.18) : Color.secondary.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .contextMenu {
                        Button {
                            toggleAyahBookmark(idx + 1)
                        } label: {
                            Label(L10n.t("bookmarkAdded"), systemImage: "bookmark")
                        }
                    }
                }
                }
            }
            .padding(16).padding(.bottom, 90)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .navigationTitle(surah.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 14) {
                    Button { fontSize = min(40, fontSize + 2) } label: { Image(systemName: "textformat.size.larger") }
                    Button { fontSize = max(16, fontSize - 2) } label: { Image(systemName: "textformat.size.smaller") }
                    Button { pageMode.toggle() } label: {
                        Image(systemName: pageMode ? "list.bullet" : "book.pages")
                    }
                    Button {
                        var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
                        if bookmarked { set.remove("\(surah.n)") } else { set.insert("\(surah.n)") }
                        bookmarksRaw = set.sorted().joined(separator: ",")
                        toasts.show(bookmarked ? L10n.t("bookmarkRemoved") : L10n.t("bookmarkAdded"), icon: "bookmark.fill")
                    } label: { Image(systemName: bookmarked ? "bookmark.fill" : "bookmark") }
                }
            }
        }
        .onAppear {
            UserDefaults.standard.set(surah.n, forKey: "lastSurah")
            UserDefaults.standard.set(startAyah, forKey: "lastAyah")
        }
    }
    var pageText: String {
        surah.ayahs.enumerated().map { "\($0.element) ﴿\($0.offset + 1)﴾" }.joined(separator: " ")
    }
    func toggleAyahBookmark(_ ayah: Int) {
        var set = Set(ayahBookmarksRaw.split(separator: ",").map(String.init))
        let key = "\(surah.n):\(ayah)"
        if set.contains(key) { set.remove(key) } else { set.insert(key) }
        ayahBookmarksRaw = set.sorted().joined(separator: ",")
        toasts.show(L10n.t("bookmarkAdded"), icon: "bookmark.fill")
    }
}
