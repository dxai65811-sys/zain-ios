import SwiftUI

// MARK: - Mushaf page, website system exactly (صفحة المصحف بنظام الموقع)
// Header with gold diamond + subtitle, emerald continue card with progress,
// «كل السور» head + count, website search field, one grouped list with
// emerald gradient number squares (website .li + .app-ic), ajza and
// bookmarks tabs, reader with gold-framed page mode / ayah list mode,
// smaller/bigger/bookmark/copy tools and prev/next surah like the website.

struct Surah: Decodable, Identifiable, Hashable {
    let n: Int
    let name: String
    let en: String
    let type: String
    let ayahs: [String]
    var id: Int { n }
    /// Arabic name in Arabic/Urdu, transliteration otherwise.
    var displayName: String {
        (L10n.lang == "ar" || L10n.lang == "ur") ? name : en
    }
    var typeName: String {
        type.lowercased().contains("med") || type.contains("مدنية")
            ? L10n.t("medinan") : L10n.t("meccan")
    }
    /// Ayah text for display. quran.json prefixes the basmala to
    /// ayah 1 of every surah except At-Tawba (112 surahs; Al-Fatiha
    /// ayah 1 IS the basmala), and the reader already shows it once
    /// as a header — strip the prefix so it is not duplicated.
    /// Matching is on the first four words with diacritics removed,
    /// which covers both spellings in the data (بِسْمِ in 110 surahs,
    /// بِّسْمِ with shadda in At-Tin 95 and Al-Qadr 97); the rest of
    /// the ayah is returned byte-for-byte. Only ayah 1 is touched,
    /// so the basmala inside An-Naml 30 stays.
    func displayAyah(at index: Int) -> String {
        guard ayahs.indices.contains(index) else { return "" }
        let text = ayahs[index]
        guard index == 0, n != 1, n != 9 else { return text }
        let parts = text.split(separator: " ", maxSplits: 4,
                               omittingEmptySubsequences: false)
        guard parts.count == 5 else { return text }
        let head = parts[0...3].map { Self.undiacritized(String($0)) }
            .joined(separator: " ")
        guard head == "بسم الله الرحمن الرحيم" else { return text }
        return String(parts[4])
    }
    private static func undiacritized(_ word: String) -> String {
        var result = ""
        for scalar in word.unicodeScalars {
            switch scalar.value {
            case 0x0640, 0x064B...0x0652, 0x0670, 0x06D6...0x06ED:
                continue // tatweel + harakat + Qur'anic marks
            case 0x0671, 0x0622, 0x0623, 0x0625:
                result.append("ا") // ٱ آ أ إ → ا
            default:
                result.unicodeScalars.append(scalar)
            }
        }
        return result
    }
}

/// Continue-reading progress by real ayah position in the whole
/// mushaf (ayahs before this surah + ayah inside it) / 6236 —
/// not surah number / 114, which put Al-Baqarah ayah 1 at ~2%
/// and An-Nas ayah 1 at 100%. Counts match quran.json exactly.
enum ReadingProgress {
    static let ayahCounts: [Int] = [
        7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
        128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
        34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38,
        29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18,
        12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29,
        19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8,
        11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6
    ]
    static var totalAyahs: Int { ayahCounts.reduce(0, +) } // 6236
    static func fraction(surah: Int, ayah: Int) -> Double {
        guard (1...ayahCounts.count).contains(surah) else { return 0 }
        let before = ayahCounts.prefix(surah - 1).reduce(0, +)
        let inside = min(max(1, ayah), ayahCounts[surah - 1])
        return Double(before + inside) / Double(totalAyahs)
    }
    static func percent(surah: Int, ayah: Int) -> Int {
        Int((fraction(surah: surah, ayah: ayah) * 100).rounded())
    }
}

enum QuranStore {
    /// One shared decode (build 99, BIG2): every caller used
    /// to re-read + re-decode all 6236 ayahs. Callers still
    /// load via Task.detached; the cache makes repeats free.
    private static var cache: [Surah]? = nil
    private static let lock = NSLock()
    static func load() -> [Surah] {
        // Hold the lock across the decode (build 102): the
        // check-then-decode race let two detached callers
        // decode all 6236 ayahs twice at launch.
        lock.lock(); defer { lock.unlock() }
        if let cache { return cache }
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Surah].self, from: data)
        else { return [] }
        cache = decoded
        return decoded
    }
}

/// Static surah/juz number badge: no pulse, no per-row task (BIG1).
struct SurahNumberBadge: View {
    var text: String = ""
    var symbol: String? = nil
    var colors: [Color] = [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)]
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(LinearGradient(colors: colors,
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: 38, height: 38)
            .overlay(Group {
                if let symbol {
                    Image(systemName: symbol)
                        .font(AppFont.ui(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                } else {
                    Text(text).font(AppFont.ui(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                }
            })
            .accessibilityHidden(true)
    }
}

struct MushafView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageIsActive) private var outerPageActive
    @State private var surahs: [Surah] = []
    @State private var loaded = false
    @State private var query = SessionState.mushafQuery  // per-launch only
    @State private var debouncedQuery = ""
    @AppStorage("bookmarks") private var bookmarksRaw = ""
    @AppStorage("ayahBookmarks") private var ayahBookmarksRaw = ""
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 1
    @AppStorage("mushafSegment") private var segment = 0
    @State private var pendingReader: Surah?
    @State private var pendingAyah = 1

    /// Standard juz' starting points (surah, ayah).
    static let ajza: [(Int, Int)] = [
        (1,1),(2,142),(2,253),(3,93),(4,24),(4,148),(5,82),(6,111),(7,88),(8,41),
        (9,93),(11,6),(12,53),(15,1),(17,1),(18,75),(21,1),(23,1),(25,21),(27,56),
        (29,46),(33,31),(36,28),(39,32),(41,47),(46,1),(51,31),(58,1),(67,1),(78,1)
    ]

    /// Search result cache (build 95): `filtered` is read several
    /// times per body pass and re-ran Arabic normalisation over
    /// 114 names each time.
    private static var filteredCache: [String: [Surah]] = [:]
    var filtered: [Surah] {
        if debouncedQuery.isEmpty { return surahs }
        let q = debouncedQuery
        let key = "\(q)|\(surahs.count)|\(L10n.lang)"
        if let cached = Self.filteredCache[key] { return cached }
        let result = surahs.filter {
            ArabicSearch.matches($0.name, q)
                || $0.en.lowercased().contains(q.lowercased())
                || "\($0.n)" == q || L10n.num($0.n) == q
        }
        if Self.filteredCache.count > 32 { Self.filteredCache.removeAll() }
        Self.filteredCache[key] = result
        return result
    }
    /// Cached by raw value: surahRow read this twice per
    /// row, rebuilding the Set from the stored string on
    /// every row body pass (build 98 smoothness).
    private static var bookmarkSetCache: [String: Set<String>] = [:]
    var bookmarkSet: Set<String> {
        if let hit = Self.bookmarkSetCache[bookmarksRaw] { return hit }
        let set = Set(bookmarksRaw.split(separator: ",").map(String.init))
        if Self.bookmarkSetCache.count > 8 {
            Self.bookmarkSetCache.removeAll()
        }
        Self.bookmarkSetCache[bookmarksRaw] = set
        return set
    }
    var bookmarkedSurahs: [Surah] {
        let set = Set(bookmarksRaw.split(separator: ",").map(String.init))
        return surahs.filter { set.contains("\($0.n)") }
    }
    var continueSurah: Surah? {
        surahs.first(where: { $0.n == max(1, lastSurah) }) ?? surahs.first
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    BarScrollReporter(tab: 2).id("pageTop")
                    header.scrollReveal(0, key: "mushaf-header")
                    // Search pinned at the top, visible on every
                    // tab (build 106) — was buried inside the
                    // surahs section only.
                    searchField.scrollReveal(1, key: "mushaf-search")
                    segmentPills.scrollReveal(2, key: "mushaf-segments")
                    if !loaded {
                        VStack(spacing: 12) {
                            ProgressView()
                            Text(L10n.t("loadingQuran")).foregroundStyle(SetPal.muted(scheme))
                        }
                        .frame(maxWidth: .infinity).padding(.top, 60)
                    } else if surahs.isEmpty {
                        Text(L10n.t("loadFailed")).foregroundStyle(SetPal.muted(scheme))
                            .frame(maxWidth: .infinity).padding(.top, 60)
                    } else {
                        if segment == 0 {
                            continueCard.scrollReveal(3, key: "mushaf-continue")
                                .padding(.top, 16)
                            surahsSection
                        } else if segment == 1 {
                            ajzaList
                        } else {
                            bookmarksList
                        }
                        recitationsEntry.scrollReveal(8, key: "mushaf-recit")
                        Text(L10n.t("tapSurahReader"))
                            .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                            .frame(maxWidth: .infinity).padding(.top, 16)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 124)
                .scrollReporter17(tab: 2, page: 2)
            }
            .onReceive(NotificationCenter.default.publisher(for: .scrollToTop)) { note in
                guard (note.userInfo?["tab"] as? Int) == 2 else { return }
                if pendingReader != nil { pendingReader = nil; return }
                if MotionPrefs.scroll {
                    withAnimation(.easeInOut(duration: 0.45)) { proxy.scrollTo("pageTop", anchor: .top) }
                } else { proxy.scrollTo("pageTop", anchor: .top) }
            }
            }
            .coordinateSpace(name: "barScroll2")
            .barScrollTracking(tab: 2)
            .scrollProgressTracking(page: 2)
            .overlay(alignment: .top) { ScrollProgressOverlay(page: 2) }
            .background(SetPal.bg(scheme))
            .navigationBarHidden(true)
            .environment(\.pageIsActive, outerPageActive && pendingReader == nil && !showRecitations)
            .navigationDestination(item: Binding(
                get: { pendingReader },
                set: { newValue in
                    if MotionPrefs.page { pendingReader = newValue }
                    else {
                        var t = Transaction(); t.disablesAnimations = true
                        withTransaction(t) { pendingReader = newValue }
                    }
                })) { surah in
                SurahReader(surah: surah, startAyah: pendingAyah, allSurahs: surahs)
            }
            .onChange(of: query) { _, value in SessionState.mushafQuery = value }
            .onAppear { debouncedQuery = query; openPending() }
            .task(id: query) {
                try? await Task.sleep(nanoseconds: 250_000_000)
                if !Task.isCancelled { debouncedQuery = query }
            }
            .onChange(of: loaded) { _, _ in openPending() }
            .onReceive(NotificationCenter.default.publisher(
                for: UserDefaults.didChangeNotification)) { _ in
                // Quick-search/home link set while this tab was
                // already alive: onAppear alone missed it.
                openPending()
            }
            .task {
                if !loaded {
                    let result = await Task.detached(priority: .userInitiated) { QuranStore.load() }.value
                    surahs = result
                    loaded = true
                }
            }
        }
    }

    @State private var showRecitations = false
    var recitationsEntry: some View {
        Button { MotionPrefs.presentSheet { showRecitations = true } } label: {
            HStack(spacing: 12) {
                Image(systemName: "headphones").foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("recitations")).font(.headline).foregroundStyle(.primary)
                    Text(L10n.t("recitationsSubtitle")).font(.caption)
                        .foregroundStyle(SetPal.muted(scheme))
                }
                Spacer()
                Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                    .foregroundStyle(SetPal.muted(scheme))
            }
            .padding(14).background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .padding(.top, 12)
        .sheet(isPresented: $showRecitations) {
            NavigationStack { RecitationsPage().subpageBarReset() }
                    .presentedSheetContent()
        }
    }
    /// Capsule search, always at the top (all tabs).
    var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(AppFont.ui(size: 16)).foregroundStyle(SetPal.muted(scheme))
            TextField(L10n.t("searchSurahHint"), text: $query)
                .font(AppFont.ui(size: 15)).autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(SetPal.muted(scheme))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                .accessibilityLabel(biText("مسح البحث", "Clear search"))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
        .background(SetPal.card(scheme))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(SetPal.line(scheme), lineWidth: 1))
        .padding(.bottom, 4)
    }

    var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                DynText(text: setText("المصحف", "mushaf"), size: 27, weight: .bold)
                Rectangle().fill(SetPal.gold).frame(width: 9, height: 9)
                    .rotationEffect(.degrees(45))
            }
            Text(L10n.t("mushafSub")).font(AppFont.ui(size: 13))
                .foregroundStyle(SetPal.muted(scheme))
        }
        .padding(.bottom, 16)
    }

    var continueCard: some View {
        Group {
            if let surah = continueSurah {
                NavigationLink {
                    SurahReader(surah: surah, startAyah: lastSurah > 0 ? max(1, lastAyah) : 1,
                                allSurahs: surahs)
                } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(lastSurah > 0 ? L10n.t("continueReading") : L10n.t("startReading"))
                            .font(AppFont.ui(size: 19, weight: .bold)).foregroundStyle(.white)
                        Text(lastSurah > 0
                             ? "\(L10n.t("surah")) \(surah.displayName) — \(L10n.t("ayah")) \(L10n.num(min(max(1, lastAyah), surah.ayahs.count))) \(L10n.t("of")) \(L10n.num(surah.ayahs.count)) • \(L10n.percent(ReadingProgress.percent(surah: lastSurah, ayah: lastAyah)))"
                             : "\(L10n.t("surah")) \(surah.displayName) — \(L10n.num(surah.ayahs.count)) \(L10n.t("ayahs"))")
                            .font(AppFont.ui(size: 13.5)).foregroundStyle(.white.opacity(0.82))
                            .padding(.top, 4)
                        if lastSurah > 0 {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.22))
                                    Capsule().fill(SetPal.gold2)
                                        .frame(width: geo.size.width
                                               * CGFloat(ReadingProgress.fraction(surah: lastSurah,
                                                                                  ayah: lastAyah)))
                                }
                            }
                            .frame(height: 6).padding(.top, 14)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
        }
    }

    var segmentPills: some View {
        HStack(spacing: 4) {
            pill(0, L10n.t("allSurahs"))
            pill(1, L10n.t("ajzaWord"))
            pill(2, L10n.t("bookmarks"))
        }
        .padding(4)
        .background(SetPal.line(scheme).opacity(0.45))
        .clipShape(Capsule())
        .padding(.top, 10)
    }
    func pill(_ tag: Int, _ title: String) -> some View {
        Button { MotionPrefs.perform("motionPage", .easeInOut(duration: 0.2)) { segment = tag } } label: {
            Text(title).font(AppFont.ui(size: 14, weight: .semibold))
                .foregroundStyle(segment == tag ? .white : SetPal.muted(scheme))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(segment == tag ? SetPal.emerald : Color.clear)
                .clipShape(Capsule())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
    }

    // Group, not VStack/SetCard: rows stay direct LazyVStack children
    // so only visible surah rows build (114 rows built before).
    var surahsSection: some View {
        Group {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t("allSurahs")).font(AppFont.ui(size: 19, weight: .bold))
                Spacer()
                Text(L10n.t("surahsAyahsCount")).font(AppFont.ui(size: 12.5))
                    .foregroundStyle(SetPal.muted(scheme))
            }
            .padding(.horizontal, 2).padding(.top, 24).padding(.bottom, 12)
            .scrollReveal(4, key: "mushaf-surahsHead")
            if filtered.isEmpty {
                Text(L10n.t("noSurahFound")).font(AppFont.ui(size: 14))
                    .foregroundStyle(SetPal.muted(scheme))
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else {
                // Grouped-list style (build 106): one joined
                // card, dividers between rows, rounded only at
                // the group ends. Rows stay LazyVStack children.
                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, surah in
                    groupedRow(index: index, count: filtered.count) {
                        surahRow(surah)
                    }
                    .scrollReveal(index + 5, key: "surah-\(surah.n)")
                }
            }
        }
    }

    /// Grouped-list chrome for one row of a joined card.
    func groupedRow<Content: View>(index: Int, count: Int,
                                   @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
            if index < count - 1 {
                SetDivider()
            }
        }
        .background(SetPal.card(scheme))
        .clipShape(UnevenRoundedRectangle(
            topLeadingRadius: index == 0 ? 18 : 0,
            bottomLeadingRadius: index == count - 1 ? 18 : 0,
            bottomTrailingRadius: index == count - 1 ? 18 : 0,
            topTrailingRadius: index == 0 ? 18 : 0))
        .overlay(UnevenRoundedRectangle(
            topLeadingRadius: index == 0 ? 18 : 0,
            bottomLeadingRadius: index == count - 1 ? 18 : 0,
            bottomTrailingRadius: index == count - 1 ? 18 : 0,
            topTrailingRadius: index == 0 ? 18 : 0)
            .stroke(SetPal.line(scheme), lineWidth: 1))
    }

    func surahRow(_ surah: Surah) -> some View {
        NavigationLink {
            SurahReader(surah: surah, allSurahs: surahs)
        } label: {
            HStack(spacing: 13) {
                SurahNumberBadge(text: L10n.num(surah.n))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(L10n.t("surah")) \(surah.displayName)")
                        .font(AppFont.ui(size: 15.5, weight: .semibold)).foregroundStyle(.primary)
                    Text("\(L10n.num(surah.ayahs.count)) \(L10n.t("ayahs")) • \(surah.typeName)"
                         + (bookmarkSet.contains("\(surah.n)")
                            ? " — \(L10n.t("hasBookmark"))" : ""))
                        .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                }
                Spacer()
                if bookmarkSet.contains("\(surah.n)") {
                    Image(systemName: "bookmark.fill").foregroundStyle(Theme.goldText(scheme))
                        .font(AppFont.ui(size: 14))
                }
                Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                    .font(AppFont.ui(size: 13, weight: .semibold))
                    .foregroundStyle(SetPal.muted(scheme))
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    /// Ajza entries matching the top search (juz number or surah).
    var ajzaEntries: [(Int, (Int, Int), Surah)] {
        Self.ajza.enumerated().compactMap { idx, start in
            guard let surah = surahs.first(where: { $0.n == start.0 }) else { return nil }
            if !debouncedQuery.isEmpty,
               !ArabicSearch.matches(surah.name, debouncedQuery),
               !surah.en.lowercased().contains(debouncedQuery.lowercased()),
               "\(idx + 1)" != debouncedQuery, L10n.num(idx + 1) != debouncedQuery {
                return nil
            }
            return (idx, start, surah)
        }
    }

    var ajzaList: some View {
        Group {
            if ajzaEntries.isEmpty {
                Text(L10n.t("noSurahFound")).font(AppFont.ui(size: 14))
                    .foregroundStyle(SetPal.muted(scheme))
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else {
                ForEach(Array(ajzaEntries.enumerated()), id: \.element.0) { row, entry in
                    groupedRow(index: row, count: ajzaEntries.count) {
                        NavigationLink {
                            SurahReader(surah: entry.2, startAyah: entry.1.1, allSurahs: surahs)
                        } label: {
                            HStack(spacing: 13) {
                                SurahNumberBadge(text: L10n.num(entry.0 + 1),
                                                 colors: [SetPal.gold2, SetPal.gold])
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(L10n.t("juzWord")) \(L10n.num(entry.0 + 1))")
                                        .font(AppFont.ui(size: 15.5, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(L10n.t("surah")) \(entry.2.displayName) • \(L10n.t("ayah")) \(L10n.num(entry.1.1))")
                                        .font(AppFont.ui(size: 12.5))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                                Spacer()
                                Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                    .font(AppFont.ui(size: 13, weight: .semibold))
                                    .foregroundStyle(SetPal.muted(scheme))
                            }
                            .padding(.horizontal, 16).padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                    .scrollReveal(row + 5, key: "juz-\(entry.0)")
                }
            }
        }
        .padding(.top, 16)
    }

    var filteredBookmarkedSurahs: [Surah] {
        guard !debouncedQuery.isEmpty else { return bookmarkedSurahs }
        return bookmarkedSurahs.filter {
            ArabicSearch.matches($0.name, debouncedQuery)
                || $0.en.lowercased().contains(debouncedQuery.lowercased())
                || "\($0.n)" == debouncedQuery || L10n.num($0.n) == debouncedQuery
        }
    }
    var filteredAyahBookmarks: [(Int, Int)] {
        guard !debouncedQuery.isEmpty else { return ayahBookmarkPairs }
        return ayahBookmarkPairs.filter { pair in
            guard let surah = surahs.first(where: { $0.n == pair.0 }) else { return false }
            return ArabicSearch.matches(surah.name, debouncedQuery)
                || surah.en.lowercased().contains(debouncedQuery.lowercased())
                || "\(pair.0)" == debouncedQuery || L10n.num(pair.0) == debouncedQuery
        }
    }

    var bookmarksList: some View {
        Group {
            if filteredBookmarkedSurahs.isEmpty && filteredAyahBookmarks.isEmpty {
                Text(debouncedQuery.isEmpty ? L10n.t("noBookmarks") : L10n.t("noSurahFound"))
                    .font(AppFont.ui(size: 14))
                    .foregroundStyle(SetPal.muted(scheme))
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else {
                ForEach(Array(filteredBookmarkedSurahs.enumerated()), id: \.element.id) { index, surah in
                    groupedRow(index: index, count: filteredBookmarkedSurahs.count) {
                        surahRow(surah)
                    }
                    .scrollReveal(index + 5, key: "bm-surah-\(surah.n)")
                }
                ForEach(Array(filteredAyahBookmarks.enumerated()), id: \.offset) { index, pair in
                    if let surah = surahs.first(where: { $0.n == pair.0 }) {
                        groupedRow(index: index, count: filteredAyahBookmarks.count) {
                            NavigationLink {
                                SurahReader(surah: surah, startAyah: pair.1, allSurahs: surahs)
                            } label: {
                                HStack(spacing: 13) {
                                    SurahNumberBadge(symbol: "bookmark.fill",
                                                     colors: [SetPal.gold2, SetPal.gold])
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(L10n.t("surah")) \(surah.displayName)")
                                            .font(AppFont.ui(size: 15.5, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text("\(L10n.t("ayah")) \(L10n.num(pair.1))")
                                            .font(AppFont.ui(size: 12.5))
                                            .foregroundStyle(SetPal.muted(scheme))
                                    }
                                    Spacer()
                                    Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                        .font(AppFont.ui(size: 13, weight: .semibold))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                                .padding(.horizontal, 16).padding(.vertical, 14)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        }
                        .padding(.top, index == 0 && !filteredBookmarkedSurahs.isEmpty ? 12 : 0)
                        .scrollReveal(index + 5, key: "bm-ayah-\(pair.0)-\(pair.1)")
                    }
                }
            }
        }
        .padding(.top, 16)
    }
    var ayahBookmarkPairs: [(Int, Int)] {
        ayahBookmarksRaw.split(separator: ",").compactMap { part in
            let bits = part.split(separator: ":")
            guard bits.count == 2, let s = Int(bits[0]), let a = Int(bits[1]) else { return nil }
            return (s, a)
        }
        .sorted { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 < $1.1 }
    }
}

extension MushafView {
    /// Quick-search deep link: open the exact surah (and ayah) requested.
    func openPending() {
        let n = UserDefaults.standard.integer(forKey: "pendingSurah")
        guard n > 0 else { return }
        guard loaded else { return } // retried on loaded change
        UserDefaults.standard.set(0, forKey: "pendingSurah")
        let ayah = UserDefaults.standard.integer(forKey: "pendingAyah")
        UserDefaults.standard.set(0, forKey: "pendingAyah")
        guard let surah = surahs.first(where: { $0.n == n }) else { return }
        pendingAyah = min(max(1, ayah), max(1, surah.ayahs.count))
        pendingReader = surah
    }
}

/// Per-ayah frames in the reader's scroll space (build 95):
/// page mode renders each ayah as its own Text inside the chunk
/// card, so continue-reading saves the EXACT ayah crossing the
/// top — not a proportional estimate inside a 10-ayah group,
/// which was wrong whenever ayah lengths differed.
private struct ChunkFrameKey: PreferenceKey {
    static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect],
                       nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

struct SurahReader: View {
    let surah: Surah
    var startAyah: Int = 1
    var allSurahs: [Surah] = []
    init(surah: Surah, startAyah: Int = 1, allSurahs: [Surah] = []) {
        self.surah = surah
        self.startAyah = startAyah
        self.allSurahs = allSurahs
        // Start at the stored size: initialising at 24 then
        // jumping to the stored size on appear reflowed the page.
        let stored = UserDefaults.standard.object(forKey: "quranFontSize") as? Double
        _fontSize = State(initialValue: min(40, max(16, stored ?? 24)))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @AppStorage("mushafPageMode") private var pageMode = true
    @AppStorage("ayahBookmarks") private var ayahBookmarksRaw = ""
    @AppStorage("quranFontSize") private var storedFontSize = 24.0
    @State private var fontSize = 24.0
    @AppStorage("bookmarks") private var bookmarksRaw = ""
    @Environment(\.toastCenter) private var toastCenterOpt
    /// Topmost visible ayah (list mode) / chunk-start ayah (page
    /// mode), tracked for continue-reading. lastSavedAyah guards
    /// the initial/resume position from being re-saved as a scroll.
    @State private var visibleID: Int? = nil
    /// Exact saved ayah (never a chunk start unless the user really
    /// stopped at a chunk start) — MED-app14.
    @State private var lastSavedAyah = 1
    @State private var resumeUntil = Date.distantPast
    @State private var hasMoved = false
    /// Visible id once the resume scroll settled. Only movement
    /// away from THIS baseline counts as reading: a short surah
    /// that fits the screen reports ayah 1 at the top, which used
    /// to overwrite the saved continue position with 1.
    @State private var baselineID: Int? = nil
    /// Furthest ayah reached this session, so scrolling back and
    /// forth cannot double-count wird pages.
    @State private var sessionMaxAyah = 1
    /// Exact top ayah in page mode, from per-ayah frames
    /// (build 95 audit #8: continue-reading saved the chunk's
    /// first ayah — 21, 31… — wherever inside the chunk the
    /// user stopped). Name kept from the estimate era.
    @State private var estimatedAyah: Int? = nil
    @State private var bottomVisible = false
    @State private var showShareAyah = false
    @State private var shareAyahText = ""
    /// Page-mode frame-measure throttle (build 97): preference
    /// changes fire per scroll frame; apply at most ~8x/sec with
    /// a trailing pass so the settled position is never missed.
    @State private var pendingChunkFrames: [Int: CGRect] = [:]
    @State private var lastChunkMeasure = Date.distantPast
    @State private var chunkMeasureScheduled = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var lastWirdCreditAt = Date()
    /// Ayahs credited in THIS reader entry (build 95 cap) and
    /// today's persisted per-surah high-water mark, so leaving
    /// and re-entering at an earlier ayah cannot re-credit ayahs
    /// already counted today.
    @State private var entryCreditedAyahs = 0
    static let wirdEntryCapAyahs = 200
    static let wirdStopCapAyahs = 40
    static func wirdCreditedMaxToday(surah: Int) -> Int {
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: "wirdCreditDate") == HomeData.todayKey
        else { return 0 }
        for part in (defaults.string(forKey: "wirdCreditMax") ?? "").split(separator: ",") {
            let bits = part.split(separator: ":")
            if bits.count == 2, Int(bits[0]) == surah {
                return Int(bits[1]) ?? 0
            }
        }
        return 0
    }
    static func recordWirdCreditedMax(surah: Int, ayah: Int) {
        let defaults = UserDefaults.standard
        var map: [Int: Int] = [:]
        if defaults.string(forKey: "wirdCreditDate") == HomeData.todayKey {
            for part in (defaults.string(forKey: "wirdCreditMax") ?? "").split(separator: ",") {
                let bits = part.split(separator: ":")
                if bits.count == 2, let s = Int(bits[0]), let a = Int(bits[1]) {
                    map[s] = a
                }
            }
        }
        map[surah] = max(map[surah] ?? 0, ayah)
        defaults.set(HomeData.todayKey, forKey: "wirdCreditDate")
        defaults.set(map.sorted { $0.key < $1.key }
                        .map { "\($0.key):\($0.value)" }.joined(separator: ","),
                     forKey: "wirdCreditMax")
    }
    private var currentCandidate: Int? {
        pageMode ? estimatedAyah : visibleID
    }

    var bookmarked: Bool { Set(bookmarksRaw.split(separator: ",").map(String.init)).contains("\(surah.n)") }
    var prevSurah: Surah? { allSurahs.first(where: { $0.n == surah.n - 1 }) }
    var nextSurah: Surah? { allSurahs.first(where: { $0.n == surah.n + 1 }) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(L10n.t("surah")) \(surah.displayName)")
                            .font(AppFont.ui(size: 27, weight: .bold))
                        Text("\(L10n.t("surah")) \(L10n.num(surah.n)) — \(L10n.num(surah.ayahs.count)) \(L10n.t("ayahs")) • \(surah.typeName)")
                            .font(AppFont.ui(size: 13)).foregroundStyle(SetPal.muted(scheme))
                    }
                    .padding(.bottom, 16)
                    if surah.n != 1 && surah.n != 9 {
                        Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                            .font(AppFont.quranExact(size: fontSize))
                            .frame(maxWidth: .infinity).multilineTextAlignment(.center)
                            .padding(.bottom, 14)
                    }
                    if pageMode {
                        ForEach(pageChunks, id: \.0) { chunk in
                            VStack(alignment: .trailing, spacing: 10) {
                                ForEach(chunk.1, id: \.self) { ayahNumber in
                                    Text("\(surah.displayAyah(at: ayahNumber - 1)) ﴿\(L10n.num(ayahNumber))﴾")
                                        .font(AppFont.quranExact(size: fontSize)).lineSpacing(10)
                                        .multilineTextAlignment(.trailing)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                }
                            }
                                .padding(18)
                                .background(scheme == .dark
                                            ? SetPal.hex(0x10, 0x24, 0x1c)
                                            : Color(red: 0.98, green: 0.95, blue: 0.87))
                                .foregroundStyle(scheme == .dark
                                                 ? SetPal.hex(0xf2, 0xef, 0xe4)
                                                 : Color(red: 0.12, green: 0.10, blue: 0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16)
                                    .stroke(SetPal.gold, lineWidth: 2))
                                // ONE measurement per chunk card
                                // (build 99), not per ayah.
                                .background(GeometryReader { geo in
                                    Color.clear.preference(
                                        key: ChunkFrameKey.self,
                                        value: [chunk.0: geo.frame(
                                            in: .named("surahReaderScroll"))])
                                })
                                .padding(.bottom, 12)
                                .id(chunk.0)
                        }
                    } else {
                        ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { idx, _ in
                            let ayah = surah.displayAyah(at: idx)
                            VStack(alignment: .trailing, spacing: 6) {
                                Text(ayah).font(AppFont.quranExact(size: fontSize))
                                    .multilineTextAlignment(.trailing).lineSpacing(8)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                HStack {
                                    Text("﴿\(L10n.num(idx + 1))﴾").font(.caption)
                                        .foregroundStyle(Theme.goldText(scheme))
                                    Spacer()
                                    Button {
                                        UIPasteboard.general.string =
                                            "\(ayah) — \(surah.displayName) \(L10n.num(idx + 1))"
                                        toastCenterOpt?.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .frame(width: 44, height: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                                    .accessibilityLabel(L10n.t("copyWord"))
                                    Button {
                                        shareAyahText = "\(ayah) — \(surah.displayName) \(L10n.num(idx + 1))"
                                        MotionPrefs.presentSheet { showShareAyah = true }
                                    } label: {
                                        Image(systemName: "square.and.arrow.up")
                                            .frame(width: 44, height: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                                    .accessibilityLabel(L10n.t("shareWord"))
                                }
                            }
                            .padding(12)
                            .id(idx + 1)
                            .background(ayahBookmarksRaw.split(separator: ",")
                                            .contains("\(surah.n):\(idx + 1)")
                                        ? SetPal.gold.opacity(0.18)
                                        : SetPal.card(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .stroke(SetPal.line(scheme), lineWidth: 1))
                            .padding(.bottom, 10)
                            .contextMenu {
                                Button { toggleAyahBookmark(idx + 1) } label: {
                                    Label(ayahBookmarksRaw.split(separator: ",")
                                            .contains("\(surah.n):\(idx + 1)")
                                          ? L10n.t("removeBookmark")
                                          : L10n.t("addBookmark"),
                                          systemImage: "bookmark")
                                }
                            }
                        }
                    }
                    toolsRow(proxy)
                    navRow
                        .onAppear { bottomVisible = true }
                        .onDisappear { bottomVisible = false }
                    Button { MotionPrefs.presentSheet { dismiss() } } label: {
                        Text(L10n.t("doneWord")).font(AppFont.ui(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                       startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18)).padding(.top, 10)
                }
                .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 124)
                .scrollTargetLayout()
            }
            .scrollPosition(id: $visibleID, anchor: .top)
            .coordinateSpace(name: "surahReaderScroll")
            .onPreferenceChange(ChunkFrameKey.self) { frames in
                guard pageMode, !frames.isEmpty else { return }
                pendingChunkFrames = frames
                let now = Date()
                if now.timeIntervalSince(lastChunkMeasure) >= 0.12 {
                    lastChunkMeasure = now
                    applyChunkFrames(frames)
                } else if !chunkMeasureScheduled {
                    // Trailing pass: the final settled frames are
                    // applied even if scrolling stops mid-window.
                    chunkMeasureScheduled = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
                        chunkMeasureScheduled = false
                        lastChunkMeasure = Date()
                        applyChunkFrames(pendingChunkFrames)
                    }
                }
            }
            .background(SetPal.bg(scheme))
            .onAppear {
                lastSavedAyah = min(max(1, startAyah), max(1, surah.ayahs.count))
                // No re-credit on re-entry: today's credited
                // high-water for this surah is the floor.
                sessionMaxAyah = max(lastSavedAyah,
                                     Self.wirdCreditedMaxToday(surah: surah.n))
                entryCreditedAyahs = 0
                estimatedAyah = lastSavedAyah
                lastWirdCreditAt = Date()
                hasMoved = false
                baselineID = nil
                if startAyah > 1 {
                    // Resume at the chunk containing the exact saved
                    // ayah (page mode) or the ayah itself (list);
                    // ignore positions scrolled past on the way.
                    resumeUntil = Date().addingTimeInterval(1.4)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.45)) {
                            proxy.scrollTo(pageMode ? chunkStart(for: startAyah) : startAyah,
                                           anchor: .top)
                        }
                    }
                }
                // Baseline after any resume scroll settles (short
                // surahs included: wherever the top sits then is
                // "not moved yet", not a new saved position).
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    baselineID = currentCandidate ?? startAyah
                }
            }
            // Deliberate reading only (MED-app14 + MED-motion6): the
            // position saves after a 1.2s dwell at a settled ayah,
            // debounced by task cancellation — fast scroll-through
            // and casual peeking never overwrite the saved place,
            // and defaults are written once per stop, not per ayah.
            .task(id: "\(currentCandidate ?? -1)-\(baselineID ?? -1)") {
                guard let visible = currentCandidate, Date() >= resumeUntil,
                      let baselineID else { return }
                if visible != baselineID { hasMoved = true }
                guard hasMoved else { return }
                let candidate = min(max(1, visible), surah.ayahs.count)
                guard candidate != lastSavedAyah else { return }
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                if Task.isCancelled { return }
                advanceSmartWird(to: candidate)
                lastSavedAyah = candidate
                UserDefaults.standard.set(surah.n, forKey: "lastSurah")
                UserDefaults.standard.set(candidate, forKey: "lastAyah")
            }
            // Reaching the end counts too (build 95 audit #8): a
            // short surah that fits the screen never "moves", so
            // reading it whole never updated the saved place. The
            // dwell is proportional for short surahs so a casual
            // peek does not overwrite the continue position.
            .task(id: bottomVisible) {
                guard bottomVisible else { return }
                let count = surah.ayahs.count
                let dwell = count <= 10
                    ? max(4.0, Double(count) * 1.2) : 1.2
                try? await Task.sleep(
                    nanoseconds: UInt64(dwell * 1_000_000_000))
                if Task.isCancelled || !bottomVisible { return }
                guard count > 0, lastSavedAyah != count else { return }
                advanceSmartWird(to: count)
                lastSavedAyah = count
                UserDefaults.standard.set(surah.n, forKey: "lastSurah")
                UserDefaults.standard.set(count, forKey: "lastAyah")
            }
            .task(id: fontSize) {
                // Coalesce font-size writes (MED-motion6).
                try? await Task.sleep(nanoseconds: 500_000_000)
                if !Task.isCancelled, fontSize != storedFontSize {
                    storedFontSize = fontSize
                }
            }
            .onChange(of: pageMode) { _, isPage in
                // Keep the exact ayah across modes; only the scroll
                // target changes (chunk id vs ayah id).
                visibleID = isPage ? chunkStart(for: lastSavedAyah) : lastSavedAyah
            }
        }
        .navigationTitle("\(L10n.t("surah")) \(surah.displayName)")
        .navigationBarTitleDisplayMode(.inline)
        .subpageBarReset()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { pageMode.toggle() } label: {
                    Image(systemName: pageMode ? "list.bullet" : "book.pages")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                .accessibilityLabel(pageMode ? L10n.t("listMode") : L10n.t("pageMode"))
            }
        }
        // No save on open: continue/juz'/bookmark jumps and casual
        // peeks alike only become the saved place after a dwell
        // (see the candidate task above) — or on leaving after a
        // real move, so a first-second scroll-and-exit is kept.
        .onDisappear { savePositionOnLeave() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { savePositionOnLeave() }
        }
        .sheet(isPresented: $showShareAyah) {
            ShareSheet(items: [shareAyahText]).presentedSheetContent()
        }
    }

    /// Exact ayah from page-mode frames: the first ayah whose
    /// frame still extends below the top edge is at the top of
    /// the screen (lazy rows above are unbuilt, so the smallest
    /// such ayah reported is the topmost visible one).
    func applyChunkFrames(_ frames: [Int: CGRect]) {
        guard pageMode, !frames.isEmpty else { return }
        // Chunk frames keyed by chunk-start ayah (build 99):
        // topmost chunk still extending below the top edge,
        // ayah estimated inside it by text-length weight.
        guard let top = frames.filter({ $0.value.maxY > 0 })
            .min(by: { $0.key < $1.key })
            ?? frames.max(by: { $0.key < $1.key }) else { return }
        let start = top.key
        let frame = top.value
        let chunkAyahs = pageChunks.first { $0.0 == start }?.1
            ?? [start]
        var ayah = start
        if frame.height > 0, frame.minY < 0 {
            let fraction = min(1, max(0, -frame.minY / frame.height))
            let weights = chunkAyahs.map {
                Double(max(1, surah.displayAyah(at: $0 - 1).count))
            }
            let total = weights.reduce(0, +)
            var acc = 0.0
            for (i, w) in weights.enumerated() {
                acc += w / total
                if fraction <= acc { ayah = chunkAyahs[i]; break }
                ayah = chunkAyahs[i]
            }
        }
        let clamped = min(max(1, ayah), max(1, surah.ayahs.count))
        if estimatedAyah != clamped { estimatedAyah = clamped }
    }

    /// Leaving (or backgrounding) after a real move saves at
    /// once instead of waiting out the dwell — including a move
    /// inside the first second, before the baseline lands. A
    /// casual peek (no move away from the start ayah, or still
    /// inside the resume scroll) never overwrites the place.
    func savePositionOnLeave() {
        guard let visible = currentCandidate, Date() >= resumeUntil
        else { return }
        let candidate = min(max(1, visible), max(1, surah.ayahs.count))
        let start = min(max(1, startAyah), max(1, surah.ayahs.count))
        guard candidate != lastSavedAyah,
              hasMoved || candidate != start else { return }
        advanceSmartWird(to: candidate)
        lastSavedAyah = candidate
        UserDefaults.standard.set(surah.n, forKey: "lastSurah")
        UserDefaults.standard.set(candidate, forKey: "lastAyah")
    }

    /// Reading advances the smart wird: forward ayahs beyond the
    /// session maximum convert at ~10 ayahs/page (6236/604) with
    /// the remainder carried, into the same daily wird + khatma
    /// counters the home/khatma cards show. Deliberate dwell
    /// saves only — opening/peeking never advances it.
    func advanceSmartWird(to candidate: Int) {
        guard candidate > sessionMaxAyah else { return }
        let delta = candidate - sessionMaxAyah
        // Capped credit (build 95): a jump is repositioning, not
        // reading. Credit per stop is capped by elapsed reading
        // time AND a hard per-stop cap (a long idle then a jump
        // used to earn unbounded allowance), and total credit
        // per reader entry is capped. The baseline and today's
        // persisted high-water still move to the candidate, so
        // the uncredited jump cannot be re-credited by scrolling
        // back/forth or by leaving and re-entering today.
        let elapsed = Date().timeIntervalSince(lastWirdCreditAt)
        let allowed = min(Self.wirdStopCapAyahs,
                          20 + Int(max(0, elapsed) / 6))
        let credited = min(delta, allowed,
                           max(0, Self.wirdEntryCapAyahs - entryCreditedAyahs))
        sessionMaxAyah = candidate
        lastWirdCreditAt = Date()
        Self.recordWirdCreditedMax(surah: surah.n, ayah: candidate)
        guard credited > 0 else { return }
        entryCreditedAyahs += credited
        let defaults = UserDefaults.standard
        // Carry is date-bound: yesterday's remainder never
        // farms today's wird.
        let carry = defaults.string(forKey: "wirdCarryDate") == HomeData.todayKey
            ? defaults.integer(forKey: "wirdAyahCarry") : 0
        let pages = (carry + credited) / 10
        defaults.set(HomeData.todayKey, forKey: "wirdCarryDate")
        defaults.set((carry + credited) % 10, forKey: "wirdAyahCarry")
        guard pages > 0 else { return }
        let todayPages = defaults.string(forKey: "khatmaWirdDate") == HomeData.todayKey
            ? defaults.integer(forKey: "khatmaWirdToday") : 0
        defaults.set(HomeData.todayKey, forKey: "khatmaWirdDate")
        defaults.set(todayPages + pages, forKey: "khatmaWirdToday")
        defaults.set(min(604, defaults.integer(forKey: "khatmaPagesTotal") + pages),
                     forKey: "khatmaPagesTotal")
        WidgetSync.sync()
    }

    func toolsRow(_ proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 10) {
            toolButton(L10n.t("readerSmaller")) {
                fontSize = max(16, fontSize - 2)
                keepPlace(proxy)
            }
            toolButton(L10n.t("readerBigger")) {
                fontSize = min(40, fontSize + 2)
                keepPlace(proxy)
            }
            toolButton(bookmarked ? L10n.t("removeBookmark") : L10n.t("addBookmark")) {
                let wasBookmarked = bookmarked
                var set = Set(bookmarksRaw.split(separator: ",").compactMap { Int($0) })
                if wasBookmarked { set.remove(surah.n) } else { set.insert(surah.n) }
                bookmarksRaw = set.sorted().map(String.init).joined(separator: ",")
                toastCenterOpt?.show(wasBookmarked ? L10n.t("bookmarkRemoved") : L10n.t("bookmarkAdded"),
                            icon: "bookmark.fill")
            }
            toolButton(L10n.t("copyWord"), primary: true) {
                UIPasteboard.general.string = surahCopyText
                toastCenterOpt?.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
            }
        }
        .padding(.top, 6)
    }
    /// Font resize reflows the text; re-anchor to the saved ayah
    /// so the reader does not jump to a different place.
    func keepPlace(_ proxy: ScrollViewProxy) {
        let target = pageMode ? chunkStart(for: lastSavedAyah) : lastSavedAyah
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            proxy.scrollTo(target, anchor: .top)
        }
    }
    func toolButton(_ title: String, primary: Bool = false,
                    action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(AppFont.ui(size: 13.5, weight: .bold))
                .foregroundStyle(primary ? .white : SetPal.emerald2)
                .lineLimit(2).minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(primary ? SetPal.emerald : SetPal.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .stroke(SetPal.line(scheme), lineWidth: primary ? 0 : 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    var navRow: some View {
        HStack(spacing: 10) {
            if let prev = prevSurah {
                NavigationLink {
                    SurahReader(surah: prev, allSurahs: allSurahs)
                } label: { navLabel(L10n.t("prevSurah")) }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            if let next = nextSurah {
                NavigationLink {
                    SurahReader(surah: next, allSurahs: allSurahs)
                } label: { navLabel(L10n.t("nextSurah")) }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
        }
        .padding(.top, 10)
    }
    func navLabel(_ title: String) -> some View {
        Text(title).font(AppFont.ui(size: 14, weight: .bold))
            .foregroundStyle(Theme.emeraldText(scheme))
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(SetPal.line(scheme), lineWidth: 1))
    }

    /// Ayah numbers grouped in tens (chunk start + its ayahs),
    /// computed once per surah. Each ayah renders as its own
    /// Text so its frame — and the saved continue position —
    /// is exact (build 95).
    var pageChunks: [(Int, [Int])] {
        if let cached = Self.chunkCache[surah.n] { return cached }
        let chunks = stride(from: 0, to: surah.ayahs.count, by: 10).map { start in
            (start + 1, Array((start + 1)...min(start + 10, surah.ayahs.count)))
        }
        Self.chunkCache[surah.n] = chunks
        return chunks
    }
    private static var chunkCache: [Int: [(Int, [Int])]] = [:]
    func chunkStart(for ayah: Int) -> Int { ((max(1, ayah) - 1) / 10) * 10 + 1 }
    /// One basmala rule everywhere (MED-app15): a copied ayah never
    /// carries the basmala prefix (displayAyah); a copied surah
    /// carries it once as a header — except Al-Fatiha, where it IS
    /// ayah 1, and At-Tawba, which has none.
    var surahCopyText: String {
        var lines = ["\(L10n.t("surah")) \(surah.displayName)"]
        if surah.n != 1 && surah.n != 9 {
            lines.append("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
        }
        lines.append(surah.ayahs.indices
            .map { "\(surah.displayAyah(at: $0)) ﴿\(L10n.num($0 + 1))﴾" }
            .joined(separator: " "))
        return lines.joined(separator: "\n")
    }

    func toggleAyahBookmark(_ ayah: Int) {
        var pairs = Set(ayahBookmarkPairsLocal)
        let key = "\(surah.n):\(ayah)"
        let wasBookmarked = pairs.contains(key)
        if wasBookmarked { pairs.remove(key) } else { pairs.insert(key) }
        ayahBookmarksRaw = pairs
            .compactMap { pair -> (Int, Int)? in
                let bits = pair.split(separator: ":")
                guard bits.count == 2, let s = Int(bits[0]), let a = Int(bits[1])
                else { return nil }
                return (s, a)
            }
            .sorted { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 < $1.1 }
            .map { "\($0.0):\($0.1)" }
            .joined(separator: ",")
        toastCenterOpt?.show(wasBookmarked ? L10n.t("bookmarkRemoved") : L10n.t("bookmarkAdded"),
                    icon: "bookmark.fill")
    }
    var ayahBookmarkPairsLocal: [String] {
        ayahBookmarksRaw.split(separator: ",").map(String.init)
    }
}
