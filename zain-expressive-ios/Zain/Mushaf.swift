import SwiftUI
import UIKit

// Zain 4.6 — Mushaf in the middle of the bar (where the tasbeeh was),
// transferred from the approved final preview: black continue card,
// search, surahs / ajza / favourites, full 114 surahs / 6236 ayahs
// embedded in the app (quran.json), reader with bookmark + copy.

struct Surah: Decodable, Identifiable {
    let n: Int
    let name: String
    let en: String
    let type: String
    let ayahs: [String]
    var id: Int { n }
}

enum MushafData {
    static let basmala = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
    /// Plain names for search, the continue card and settings before
    /// the embedded text finishes loading.
    static let names = (
        "الفاتحة,البقرة,آل عمران,النساء,المائدة,الأنعام,الأعراف,الأنفال,التوبة,يونس," +
        "هود,يوسف,الرعد,إبراهيم,الحجر,النحل,الإسراء,الكهف,مريم,طه," +
        "الأنبياء,الحج,المؤمنون,النور,الفرقان,الشعراء,النمل,القصص,العنكبوت,الروم," +
        "لقمان,السجدة,الأحزاب,سبأ,فاطر,يس,الصافات,ص,الزمر,غافر," +
        "فصلت,الشورى,الزخرف,الدخان,الجاثية,الأحقاف,محمد,الفتح,الحجرات,ق," +
        "الذاريات,الطور,النجم,القمر,الرحمن,الواقعة,الحديد,المجادلة,الحشر,الممتحنة," +
        "الصف,الجمعة,المنافقون,التغابن,الطلاق,التحريم,الملك,القلم,الحاقة,المعارج," +
        "نوح,الجن,المزمل,المدثر,القيامة,الإنسان,المرسلات,النبأ,النازعات,عبس," +
        "التكوير,الانفطار,المطففين,الانشقاق,البروج,الطارق,الأعلى,الغاشية,الفجر,البلد," +
        "الشمس,الليل,الضحى,الشرح,التين,العلق,القدر,البينة,الزلزلة,العاديات," +
        "القارعة,التكاثر,العصر,الهمزة,الفيل,قريش,الماعون,الكوثر,الكافرون,النصر," +
        "المسد,الإخلاص,الفلق,الناس"
    ).split(separator: ",").map(String.init)

    static let ayahCounts = [
        7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
        128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
        34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38,
        29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18,
        12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29,
        19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8,
        11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6
    ]
    static func ayahCount(_ n: Int) -> Int {
        n >= 1 && n <= ayahCounts.count ? ayahCounts[n - 1] : 286
    }

    static func name(_ n: Int) -> String {
        n >= 1 && n <= names.count ? names[n - 1] : "سورة \(n)"
    }

    /// (surah, ayah) where each of the 30 ajza begins.
    static let juzStarts: [(surah: Int, ayah: Int)] = [
        (1, 1), (2, 142), (2, 253), (3, 93), (4, 24), (4, 148), (5, 82),
        (6, 111), (7, 88), (8, 41), (9, 93), (11, 6), (12, 53), (15, 1),
        (17, 1), (18, 75), (21, 1), (23, 1), (25, 21), (27, 56), (29, 46),
        (33, 31), (36, 28), (39, 32), (41, 47), (46, 1), (51, 31), (58, 1),
        (67, 1), (78, 1)
    ]

    /// Juz containing the START of the surah (Al-Baqarah starts in
    /// juz 1 even though juz 2 and 3 also begin inside it).
    static func juz(ofSurah n: Int) -> Int {
        var result = 1
        for (index, start) in juzStarts.enumerated()
        where start.surah < n || (start.surah == n && start.ayah == 1) {
            result = index + 1
        }
        return result
    }

    static func normalized(_ text: String) -> String {
        var out = ""
        for scalar in text.unicodeScalars {
            let v = scalar.value
            // Strip all vowel/pause marks incl. maddah, hamza and
            // the Uthmani pause signs, or phrase search misses.
            if (0x064B...0x065F).contains(Int(v)) || v == 0x0670 || v == 0x0640
                || (0x06D6...0x06ED).contains(Int(v)) {
                continue
            }
            if (0x0660...0x0669).contains(Int(v)) {
                out.append(String(Int(v) - 0x0660)); continue
            }
            if (0x06F0...0x06F9).contains(Int(v)) {
                out.append(String(Int(v) - 0x06F0)); continue
            }
            switch scalar {
            case "إ", "أ", "آ", "ٱ", "ء": out.append("ا")
            case "ة": out.append("ه")
            case "ى", "ئ": out.append("ي")
            case "ؤ": out.append("و")
            default: out.unicodeScalars.append(scalar)
            }
        }
        return out.lowercased()
    }
}

final class QuranStore: ObservableObject {
    @Published var surahs: [Surah] = []
    @Published var loadFailed = false
    /// Normalized full text per surah, built once on load so ayah
    /// search does not rescan/normalize 6236 ayahs per keystroke.
    private(set) var normalizedText: [Int: String] = [:]
    /// Normalized ayahs, built once on load: search snippets never
    /// re-normalize a whole surah while a row is rendering.
    private(set) var normalizedAyahs: [Int: [String]] = [:]
    var matchCache: [String: (number: Int, text: String)] = [:]
    private var started = false

    func load() {
        guard !started else { return }
        started = true
        DispatchQueue.global(qos: .userInitiated).async {
            var result: [Surah] = []
            if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode([Surah].self, from: data),
               decoded.count == 114 {
                result = decoded
            }
            var index: [Int: String] = [:]
            var ayahIndex: [Int: [String]] = [:]
            for surah in result {
                let normalized = surah.ayahs.map(MushafData.normalized)
                ayahIndex[surah.n] = normalized
                index[surah.n] = normalized.joined(separator: " ")
            }
            DispatchQueue.main.async {
                self.normalizedText = index
                self.normalizedAyahs = ayahIndex
                self.surahs = result
                self.loadFailed = result.isEmpty
            }
        }
    }

    func surah(_ n: Int) -> Surah? { surahs.first { $0.n == n } }
    func retry() {
        // Only after a real failure: retrying mid-load used to start
        // a second decode of the whole mushaf.
        guard surahs.isEmpty, loadFailed else { return }
        started = false
        loadFailed = false
        load()
    }
}

struct MushafView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @StateObject private var quran = QuranStore()
    @State private var search = ""
    @State private var debouncedSearch = ""
    @State private var tab = 0 // 0 surahs, 1 ajza, 2 favourites
    @State private var tabBeforeSearch = 0
    @State private var reading: Surah? = nil
    @State private var readingAyah = 1
    @State private var pendingBookmarkOpen = false

    /// First ayah matching the search word, for snippet + open-at.
    func ayahMatch(_ surah: Surah) -> (number: Int, text: String)? {
        let needle = MushafData.normalized(
            debouncedSearch.trimmingCharacters(in: .whitespaces))
        guard needle.count >= 3,
              quran.normalizedText[surah.n]?.contains(needle) == true
        else { return nil }
        let key = needle + "|" + String(surah.n)
        if let cached = quran.matchCache[key] { return cached }
        let normalized = quran.normalizedAyahs[surah.n] ?? []
        for (index, ayah) in surah.ayahs.enumerated()
        where index < normalized.count && normalized[index].contains(needle) {
            let match = (number: index + 1, text: ayah)
            if quran.matchCache.count > 240 { quran.matchCache.removeAll() }
            quran.matchCache[key] = match
            return match
        }
        return nil
    }

    private var filtered: [Surah] {
        var list = quran.surahs
        // Searching looks everywhere, even from the favourites tab.
        if tab == 2 && debouncedSearch.isEmpty {
            list = list.filter { store.favoriteSurahs.contains($0.n) }
        }
        let query = debouncedSearch.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            let needle = MushafData.normalized(query)
            list = list.filter { surah in
                String(surah.n) == needle
                    || MushafData.normalized(MushafData.name(surah.n)).contains(needle)
                    || MushafData.normalized(surah.name).contains(needle)
                    || surah.en.lowercased().contains(query.lowercased())
                    || (needle.count >= 3
                        && (quran.normalizedText[surah.n]?.contains(needle) ?? false))
            }
        }
        return list
    }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("١١٤ سورة · ٦٢٣٦ آية").zFont(13, .heavy).foregroundColor(pal.muted)
                Text("المصحف").zFont(32, .heavy).foregroundColor(pal.ink)
                Text("اقرأ، ابحث، واحفظ علامة قراءتك — كله جوه التطبيق.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blurFade(0)
            continueCard(pal).blurFade(1)
            searchField(pal).blurFade(2)
            tabRow(pal).blurFade(3)
            if quran.loadFailed {
                VStack(alignment: .leading, spacing: 10) {
                    Text("تعذّر تحميل نص المصحف في النسخة دي.")
                        .zFont(14, .semibold).foregroundColor(hexColor(0xFF8A3D))
                    Button("إعادة المحاولة") { store.haptic(); quran.retry() }
                        .zFont(14, .heavy).foregroundColor(.black)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(Capsule().fill(store.accent))
                        .buttonStyle(Pressable())
                }
                .blurFade(4)
            } else if quran.surahs.isEmpty {
                HStack(spacing: 10) {
                    ProgressView().tint(store.accent)
                    Text("بيحمّل المصحف…").zFont(14, .semibold).foregroundColor(pal.muted)
                }
                .blurFade(4)
            } else if tab == 1 && debouncedSearch.isEmpty {
                ForEach(1...30, id: \.self) { juz in
                    juzRow(pal, juz: juz).blurFade(min(juz + 3, 12))
                }
            } else if filtered.isEmpty {
                Text(tab == 2 && debouncedSearch.isEmpty
                     ? "لسه مفيش سور مفضلة — اضغط القلب جنب أي سورة."
                     : "مفيش نتيجة بالاسم أو الرقم أو الكلمة دي.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .blurFade(4)
            } else {
                ForEach(Array(filtered.enumerated()), id: \.element.id) { offset, surah in
                    surahRow(pal, surah: surah).blurFade(min(offset + 4, 12))
                }
            }
        }
        .onAppear {
            quran.load()
            // Requests set from Settings before this page first
            // mounted are already true here; onChange alone would
            // never fire for them and the tap would be lost.
            consumeRequests()
        }
        .onChange(of: store.mushafTabRequest) { _, _ in consumeRequests() }
        .onChange(of: store.openBookmarkRequest) { _, _ in consumeRequests() }
        .onChange(of: quran.surahs.count) { _, _ in tryOpenPendingBookmark() }
        .task(id: search) {
            // Debounce: full-text filtering waits for a typing pause.
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            debouncedSearch = search
        }
        .onChange(of: search) { old, value in
            if old.isEmpty && !value.isEmpty {
                tabBeforeSearch = tab
                if tab == 1 { tab = 0 }
            } else if value.isEmpty {
                tab = tabBeforeSearch
            }
        }
        .sheet(item: $reading) { surah in
            SurahReader(surah: surah, initialAyah: readingAyah)
                .environmentObject(store)
        }
    }

    func consumeRequests() {
        if let request = store.mushafTabRequest {
            tab = request
            store.mushafTabRequest = nil
        }
        if store.openBookmarkRequest {
            store.openBookmarkRequest = false
            pendingBookmarkOpen = true
            tryOpenPendingBookmark()
        }
    }
    func tryOpenPendingBookmark() {
        guard pendingBookmarkOpen else { return }
        if let surah = quran.surah(store.bookmarkSurah) {
            pendingBookmarkOpen = false
            open(surah, ayah: store.bookmarkAyah)
        } else if quran.loadFailed {
            pendingBookmarkOpen = false
            store.showToast("تعذّر تحميل المصحف — جرّب إعادة المحاولة")
        } else {
            quran.load()
        }
    }

    func open(_ surah: Surah, ayah: Int = 1) {
        store.haptic()
        readingAyah = min(max(ayah, 1), max(surah.ayahs.count, 1))
        reading = surah
    }

    func continueCard(_ pal: Palette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Mascot(color: store.accent, eyeColor: .black, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text("أكمل القراءة").zFont(13, .heavy).foregroundColor(store.accent)
                    Text("سورة \(MushafData.name(store.bookmarkSurah)) · الآية \(arNum(store.bookmarkAyah))")
                        .zFont(20, .heavy).foregroundColor(.white)
                    Text("علامة قراءتك محفوظة على جهازك")
                        .zFont(12.5, .semibold).foregroundColor(.white.opacity(0.6))
                }
                Spacer(minLength: 0)
            }
            Button {
                if let surah = quran.surah(store.bookmarkSurah) {
                    open(surah, ayah: store.bookmarkAyah)
                } else {
                    pendingBookmarkOpen = true
                    store.showToast("المصحف بيحمّل — ثانية واحدة")
                    quran.load()
                }
            } label: {
                Label("تابع من حيث وقفت", systemImage: "book.fill")
                    .zFont(15, .heavy).foregroundColor(.black)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Capsule().fill(store.accent))
            }
            .buttonStyle(Pressable())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
            .stroke(pal.line, lineWidth: 1))
    }

    func searchField(_ pal: Palette) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .bold)).foregroundColor(pal.muted)
            TextField("ابحث باسم السورة أو رقمها أو كلمة من آية", text: $search)
                .zFont(16, .semibold).foregroundColor(pal.ink)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil)
                }
            if !search.isEmpty {
                Button {
                    search = ""
                    store.haptic()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17, weight: .bold)).foregroundColor(pal.muted)
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("مسح البحث")
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(pal.tile))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
            .stroke(pal.line, lineWidth: 1))
    }

    func tabRow(_ pal: Palette) -> some View {
        let tabs = ["السور", "الأجزاء", "المفضلة"]
        return HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { idx in
                let selected = tab == idx
                Button {
                    store.haptic()
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        tab = idx
                    tabBeforeSearch = idx
                    if !search.isEmpty { search = "" }
                    }
                } label: {
                    Text(tabs[idx]).zFont(15, .heavy)
                        .foregroundColor(selected ? .black : pal.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(selected ? store.accent : pal.tile))
                }
                .buttonStyle(Pressable())
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
    }

    func surahRow(_ pal: Palette, surah: Surah) -> some View {
        let favourite = store.favoriteSurahs.contains(surah.n)
        let match = ayahMatch(surah)
        return HStack(spacing: 12) {
            Button { open(surah, ayah: match?.number ?? 1) } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(store.accent).frame(width: 50, height: 50)
                        Text(arNum(surah.n)).zFont(16, .heavy).foregroundColor(.black)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("سورة \(MushafData.name(surah.n))")
                            .zFont(18, .heavy).foregroundColor(pal.ink)
                        Text("\(surah.type == "Meccan" ? "مكية" : "مدنية") · \(arNum(surah.ayahs.count)) آية · الجزء \(arNum(MushafData.juz(ofSurah: surah.n)))")
                            .zFont(12.5, .semibold).foregroundColor(pal.muted)
                        if let match {
                            Text("الآية \(arNum(match.number)): \(match.text)")
                                .zFont(12.5, .semibold)
                                .foregroundColor(store.accentText(scheme))
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            Button {
                store.toggleFavoriteSurah(surah.n)
            } label: {
                Image(systemName: favourite ? "heart.fill" : "heart")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(favourite ? hexColor(0xFF7BAC) : pal.muted)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(pal.bg))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel(favourite ? "إزالة من المفضلة" : "إضافة للمفضلة")
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .stroke(pal.line, lineWidth: 1))
    }

    func juzRow(_ pal: Palette, juz: Int) -> some View {
        let start = MushafData.juzStarts[juz - 1]
        return Button {
            if let surah = quran.surah(start.surah) {
                open(surah, ayah: start.ayah)
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(pal.card).frame(width: 50, height: 50)
                    Text(arNum(juz)).zFont(16, .heavy).foregroundColor(store.accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("الجزء \(arNum(juz))").zFont(18, .heavy).foregroundColor(pal.ink)
                    Text("يبدأ من سورة \(MushafData.name(start.surah)) · الآية \(arNum(start.ayah))")
                        .zFont(12.5, .semibold).foregroundColor(pal.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .heavy)).foregroundColor(pal.muted)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(pal.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
    }
}

// MARK: - Reader
struct SurahReader: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @Environment(\.dismiss) var dismiss
    let surah: Surah
    let initialAyah: Int
    /// Computed once: mapping 286 ayahs on every render made the
    /// reader rebuild its whole text while scrolling.
    let displayAyahs: [String]
    init(surah: Surah, initialAyah: Int) {
        self.surah = surah
        self.initialAyah = initialAyah
        self.displayAyahs = Self.makeDisplayAyahs(surah)
    }
    @State private var furthestSeen = 0
    @State private var explicitBookmark = false
    @State private var userScrolled = false

    private static func makeDisplayAyahs(_ surah: Surah) -> [String] {
        surah.ayahs.enumerated().map { index, text in
            // The basmala is shown once as a heading: strip its copy
            // from ayah 1 where the data embeds it, keep it where it
            // IS ayah 1 (Al-Fatiha), and At-Tawba has none. Compare
            // normalized words: the data's diacritic order differs
            // from the code constant, so a raw hasPrefix never matched.
            guard index == 0, surah.n != 1, surah.n != 9 else { return text }
            let words = text.split(separator: " ").map(String.init)
            guard words.count > 4,
                  MushafData.normalized(words.prefix(4).joined(separator: " "))
                    == MushafData.normalized(MushafData.basmala)
            else { return text }
            return words.dropFirst(4).joined(separator: " ")
        }
    }

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack {
            pal.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                header(pal)
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            if surah.n != 1 && surah.n != 9 {
                                Text(MushafData.basmala)
                                    .font(.system(size: store.mushafFontSize, weight: .semibold, design: .serif))
                                    .foregroundColor(pal.ink)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                            }
                            ForEach(Array(displayAyahs.enumerated()), id: \.offset) { idx, text in
                                ayahCard(pal, number: idx + 1, text: text)
                                    .id(idx + 1)
                                    .onAppear {
                                        // Only ayahs reached by the
                                        // user's own scrolling count.
                                        if userScrolled && idx + 1 > furthestSeen {
                                            furthestSeen = idx + 1
                                        }
                                    }
                            }
                            Text("صدق الله العظيم")
                                .zFont(15, .heavy).foregroundColor(pal.muted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .padding(.horizontal, 20).padding(.vertical, 16)
                    }
                    .simultaneousGesture(DragGesture(minimumDistance: 12)
                        .onChanged { _ in userScrolled = true })
                    .onAppear {
                        guard initialAyah > 1 else { return }
                        // Lazy lists need repeated unanimated jumps to
                        // land on a far ayah; stop the moment the user
                        // starts scrolling themselves.
                        for delay in [0.05, 0.3, 0.7] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                                if !userScrolled {
                                    proxy.scrollTo(initialAyah, anchor: .top)
                                }
                            }
                        }
                    }
                }
            }
            ToastOverlay().environmentObject(store)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.large])
        .onDisappear {
            // Auto-resume only inside the bookmarked surah and only
            // where the user actually scrolled: browsing another
            // surah never replaces the bookmark.
            if !explicitBookmark && userScrolled && furthestSeen > 0
                && store.bookmarkSurah == surah.n
                && furthestSeen > store.bookmarkAyah {
                store.bookmarkAyah = furthestSeen
            }
        }
    }

    func header(_ pal: Palette) -> some View {
        HStack(spacing: 8) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .heavy)).foregroundColor(pal.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(pal.tile))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("إغلاق")
            VStack(alignment: .leading, spacing: 1) {
                Text("سورة \(MushafData.name(surah.n))")
                    .zFont(20, .heavy).foregroundColor(pal.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text("\(surah.type == "Meccan" ? "مكية" : "مدنية") · \(arNum(surah.ayahs.count)) آية · الجزء \(arNum(MushafData.juz(ofSurah: surah.n)))")
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .zFont(12, .semibold).foregroundColor(pal.muted)
            }
            Spacer(minLength: 0)
            Button {
                store.mushafFontSize = max(20, store.mushafFontSize - 2)
                store.haptic()
            } label: {
                Image(systemName: "textformat.size.smaller")
                    .font(.system(size: 16, weight: .bold)).foregroundColor(pal.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(pal.tile))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("تصغير الخط")
            Button {
                store.mushafFontSize = min(38, store.mushafFontSize + 2)
                store.haptic()
            } label: {
                Image(systemName: "textformat.size.larger")
                    .font(.system(size: 16, weight: .bold)).foregroundColor(pal.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(pal.tile))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("تكبير الخط")
            Button { store.toggleFavoriteSurah(surah.n) } label: {
                Image(systemName: store.favoriteSurahs.contains(surah.n) ? "heart.fill" : "heart")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(store.favoriteSurahs.contains(surah.n)
                                     ? hexColor(0xFF7BAC) : pal.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(pal.tile))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("المفضلة")
        }
        .padding(.horizontal, 16).padding(.top, 18).padding(.bottom, 10)
    }

    func ayahCard(_ pal: Palette, number: Int, text: String) -> some View {
        let bookmarked = store.bookmarkSurah == surah.n && store.bookmarkAyah == number
        return VStack(alignment: .leading, spacing: 10) {
            Text(text)
                .font(.system(size: store.mushafFontSize, weight: .semibold, design: .serif))
                .foregroundColor(pal.ink)
                .lineSpacing(9)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(bookmarked ? store.accent : pal.bg)
                        .frame(width: 36, height: 36)
                    Text(arNum(number)).zFont(13, .heavy)
                        .foregroundColor(bookmarked ? .black : pal.ink)
                }
                if bookmarked {
                    Text("علامة قراءتك").zFont(12, .heavy).foregroundColor(pal.muted)
                }
                Spacer()
                Button {
                    explicitBookmark = true
                    store.setBookmark(surah: surah.n, ayah: number)
                    store.showToast("اتحفظت علامة القراءة — سورة \(MushafData.name(surah.n)) آية \(arNum(number))")
                } label: {
                    Image(systemName: bookmarked ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(bookmarked ? store.accent : pal.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(pal.bg))
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("حفظ علامة القراءة هنا")
                Button {
                    UIPasteboard.general.string =
                        "﴿ \(text) ﴾ — سورة \(MushafData.name(surah.n)) · الآية \(arNum(number))"
                    store.haptic()
                    store.showToast("اتنسخت الآية")
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 14, weight: .bold)).foregroundColor(pal.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(pal.bg))
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("نسخ الآية")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .stroke(bookmarked ? store.accent : pal.line,
                    lineWidth: bookmarked ? 2 : 1))
    }
}
