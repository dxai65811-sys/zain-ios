import SwiftUI

/// Website calendar sheet exactly (تقويم الموقع بنظامه): head with title +
/// Hijri/Gregorian sub, round nav buttons, هجري/ميلادي mode toggle, weekday
/// row, grid (big day + small other-calendar day, gold dot on white days,
/// gold ring today, emerald selected), detail card. One sheet for every
/// entry point: Home both interfaces, Prayer, Adhkar, search, white days.
struct CalendarSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var hijriMode = true
    @State private var monthOffset = 0
    @State private var selected: Date = CityDay.startOfDay()

    var cal: Calendar { hijriMode ? CityDay.hijri : CityDay.gregorian }
    var otherCal: Calendar { hijriMode ? CityDay.gregorian : CityDay.hijri }
    var baseDate: Date { cal.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    head
                    modeToggle
                    weekdayRow
                    grid
                    detail
                }
                .padding(16)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("hijriCalendar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }.buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15)) } }
        }
        .presentedSheetContent()
    }

    var head: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(monthTitle).font(AppFont.ui(size: 20, weight: .bold))
                Text("\(Fmt.hijri(Date())) • \(Fmt.gregorian(Date()))")
                    .font(AppFont.ui(size: 13)).foregroundStyle(Theme.muted(scheme))
            }
            Spacer()
            HStack(spacing: 6) {
                navButton("chevron.right",
                          label: biText("الشهر السابق", "Previous month")) {
                    monthOffset -= 1
                }
                navButton("chevron.left",
                          label: biText("الشهر التالي", "Next month")) {
                    monthOffset += 1
                }
            }
        }
        .padding(.bottom, 6)
    }

    func navButton(_ symbol: String, label: String,
                   _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(AppFont.ui(size: 15, weight: .bold))
                .foregroundStyle(scheme == .dark ? Theme.hex(0x7f, 0xd6, 0xb4) : Theme.emerald2)
                .frame(width: 44, height: 44)
                .background(Theme.soft(scheme)).clipShape(Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }

    var modeToggle: some View {
        HStack(spacing: 3) {
            modeButton(setText("هجري", "hijri"), on: hijriMode) {
                hijriMode = true; monthOffset = 0
            }
            modeButton(setText("ميلادي", "gregorian"), on: !hijriMode) {
                hijriMode = false; monthOffset = 0
            }
        }
        .padding(3)
        .background(Theme.soft(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.top, 12).padding(.bottom, 14)
    }

    func modeButton(_ title: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(AppFont.ui(size: 13.5, weight: .bold))
                .foregroundStyle(on ? Theme.ink(scheme) : Theme.muted(scheme))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(on ? Theme.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .shadow(color: on ? .black.opacity(0.1) : .clear, radius: 4, y: 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    /// Localised weekday initials/names, Sunday first like the grid.
    private static var weekdayCache: [String: [String]] = [:]
    var weekdayNames: [String] {
        if let cached = Self.weekdayCache[L10n.lang] { return cached }
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang)
        let names = f.shortWeekdaySymbols ?? []
        Self.weekdayCache[L10n.lang] = names
        return names
    }
    var weekdayRow: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(weekdayNames, id: \.self) { day in
                Text(day).font(AppFont.ui(size: 12, weight: .bold))
                    .foregroundStyle(Theme.muted(scheme)).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .padding(.bottom, 6)
    }

    /// Cells with leading blanks so day 1 sits under its real weekday
    /// (grid starts Sunday, like the website).
    /// Month cells cached (build 95): `cells` was recomputed on
    /// every render (and read again by the grid), rebuilding ~42
    /// calendar dates each time.
    private static var cellsCache: [String: [Date?]] = [:]
    var cells: [Date?] {
        let key = "\(hijriMode)|\(monthOffset)|\(CityDay.key())|\(CityDay.timeZone.identifier)"
        if let cached = Self.cellsCache[key] { return cached }
        var comps = cal.dateComponents([.year, .month], from: baseDate)
        comps.day = 1
        guard let first = cal.date(from: comps) else { return [] }
        let blanks = CityDay.gregorian.component(.weekday, from: first) - 1
        let days = cal.range(of: .day, in: .month, for: baseDate)?.count ?? 30
        let dates = (0..<days).map { cal.date(byAdding: .day, value: $0, to: first) }
        let result = Array(repeating: nil, count: blanks) + dates
        if Self.cellsCache.count > 24 { Self.cellsCache.removeAll() }
        Self.cellsCache[key] = result
        return result
    }

    var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                if let date { dayCell(date) } else { Color.clear.aspectRatio(0.84, contentMode: .fit) }
            }
        }
    }

    func dayCell(_ date: Date) -> some View {
        let isToday = CityDay.gregorian.isDateInToday(date)
        let isSel = CityDay.gregorian.isDate(date, inSameDayAs: selected)
        let white = isWhiteDay(date)
        return Button { selected = CityDay.startOfDay(date) } label: {
            ZStack(alignment: .bottom) {
                VStack(spacing: 1) {
                    Text(L10n.num(cal.component(.day, from: date)))
                        .font(AppFont.ui(size: 16, weight: .bold))
                    Text(L10n.num(otherCal.component(.day, from: date)))
                        .font(AppFont.ui(size: 10.5, weight: .semibold))
                        .foregroundStyle(isSel ? Theme.hex(0xbf, 0xe3, 0xd2) : Theme.muted(scheme))
                }
                if white {
                    Circle().fill(Theme.gold).frame(width: 5, height: 5).padding(.bottom, 5)
                }
            }
            .foregroundStyle(isSel ? .white : Theme.ink(scheme))
            .frame(maxWidth: .infinity, minHeight: 44)
            .aspectRatio(0.84, contentMode: .fit)
            .background(isSel ? (scheme == .dark ? Theme.emerald2 : Theme.emerald) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13)
                .stroke(isToday && !isSel ? Theme.gold : Color.clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("\(Fmt.hijri(date)), \(Fmt.gregorian(date))")
        .accessibilityAddTraits(isSel ? [.isSelected] : [])
    }

    var detail: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(Fmt.hijri(selected))")
                .font(AppFont.ui(size: 14.5, weight: .bold))
                .foregroundStyle(scheme == .dark ? Theme.hex(0x7f, 0xd6, 0xb4) : Theme.emerald2)
            Text(Fmt.gregorian(selected)).font(AppFont.ui(size: 14.5))
            if CityDay.gregorian.isDateInToday(selected) {
                Text(L10n.t("todayWord")).font(AppFont.ui(size: 13, weight: .bold))
                    .foregroundStyle(Theme.goldText(scheme))
            }
            if isWhiteDay(selected) {
                Text("🌕 \(L10n.t("whiteDaysInfo"))").font(AppFont.ui(size: 13.5))
            } else {
                Text(L10n.t("whiteDaysInfo")).font(AppFont.ui(size: 13.5))
                    .foregroundStyle(Theme.muted(scheme))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(Theme.soft(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .padding(.top, 14)
    }

    private static var monthFormatterCache: [String: DateFormatter] = [:]
    var monthTitle: String {
        let key = L10n.lang + "|" + (hijriMode ? "hijri" : "greg")
            + "|" + CityDay.timeZone.identifier
        let f: DateFormatter
        if let cached = Self.monthFormatterCache[key] {
            f = cached
        } else {
            f = DateFormatter()
            f.locale = Locale(identifier: L10n.lang)
            f.calendar = cal
            f.timeZone = CityDay.timeZone
            f.dateFormat = "MMMM yyyy"
            Self.monthFormatterCache[key] = f
        }
        let titleKey = key + "|\(monthOffset)|\(CityDay.key())"
        if let cached = Self.monthTitleCache[titleKey] { return cached }
        let title = f.string(from: baseDate)
        if Self.monthTitleCache.count > 24 { Self.monthTitleCache.removeAll() }
        Self.monthTitleCache[titleKey] = title
        return title
    }
    private static var monthTitleCache: [String: String] = [:]
    private static var whiteDayCache: [String: Bool] = [:]
    func isWhiteDay(_ date: Date) -> Bool {
        let key = CityDay.key(date) + "|" + CityDay.timeZone.identifier
        if let cached = Self.whiteDayCache[key] { return cached }
        let result = [13, 14, 15].contains(CityDay.hijri.component(.day, from: date))
        if Self.whiteDayCache.count > 128 { Self.whiteDayCache.removeAll() }
        Self.whiteDayCache[key] = result
        return result
    }
}

/// Search index built once (off the main thread) when quick search
/// opens: normalised ayah text for all 6236 ayahs + every adhkar
/// text. Queries then scan pre-normalised strings instead of
/// re-normalising the mushaf per keystroke/render.
struct QuickSearchIndex {
    struct AyahHit: Identifiable {
        let surah: Int; let ayah: Int
        let surahName: String; let surahEn: String; let text: String
        var id: String { "\(surah):\(ayah)" }
        var displaySurahName: String {
            (L10n.lang == "ar" || L10n.lang == "ur") ? surahName : surahEn
        }
    }
    struct DhikrHit: Identifiable {
        let category: String; let itemID: String; let text: String
        var id: String { "\(category):\(itemID)" }
    }
    var ayahNorm: [(surah: Int, ayah: Int, name: String, en: String,
                    text: String, norm: String)] = []
    var dhikrNorm: [(category: String, itemID: String, text: String, norm: String)] = []
    var surahNorm: [Int: String] = [:]

    /// ArabicSearch.norm plus Qur'anic annotation marks
    /// (U+06D6…U+06ED, e.g. ۚ ۖ) that ayah text carries.
    static func norm(_ text: String) -> String {
        var stripped = ""
        for scalar in text.unicodeScalars
        where !(0x06D6...0x06ED).contains(scalar.value) {
            stripped.unicodeScalars.append(scalar)
        }
        return ArabicSearch.norm(stripped)
    }

    static func build(surahs: [Surah]) -> QuickSearchIndex {
        var index = QuickSearchIndex()
        for surah in surahs {
            index.surahNorm[surah.n] = norm(surah.name) + " "
                + norm(surah.en) + " \(surah.n) " + L10n.num(surah.n)
            for (offset, text) in surah.ayahs.enumerated() {
                index.ayahNorm.append((surah.n, offset + 1, surah.name,
                                       surah.en,
                                       surah.displayAyah(at: offset),
                                       norm(text)))
            }
        }
        let categories: [(String, [DhikrItem])] = [
            ("morning", AdhkarData.morning), ("evening", AdhkarData.evening),
            ("sleep", AdhkarData.sleep), ("prayer", AdhkarData.afterPrayer),
            ("duas", AdhkarData.duas), ("ramadan", AdhkarData.ramadan),
            ("waking", AdhkarData.waking), ("home", AdhkarData.home),
            ("mosque", AdhkarData.mosque), ("travel", AdhkarData.travel),
        ]
        for (key, items) in categories {
            for item in items {
                index.dhikrNorm.append((key, item.id, item.text, norm(item.text)))
            }
        }
        return index
    }

    func searchAyahs(_ query: String, cap: Int = 100) -> [AyahHit] {
        let q = Self.norm(query.trimmingCharacters(in: .whitespaces))
        guard q.count >= 2 else { return [] }
        var hits: [AyahHit] = []
        for entry in ayahNorm where entry.norm.contains(q) {
            hits.append(AyahHit(surah: entry.surah, ayah: entry.ayah,
                                surahName: entry.name,
                                surahEn: entry.en, text: entry.text))
            if hits.count >= cap { break }
        }
        return hits
    }
    func searchAdhkar(_ query: String, cap: Int = 50) -> [DhikrHit] {
        let q = Self.norm(query.trimmingCharacters(in: .whitespaces))
        guard q.count >= 2 else { return [] }
        var hits: [DhikrHit] = []
        for entry in dhikrNorm where entry.norm.contains(q) {
            hits.append(DhikrHit(category: entry.category,
                                 itemID: entry.itemID, text: entry.text))
            if hits.count >= cap { break }
        }
        return hits
    }
}

struct QuickSearchSheet: View {
    @Binding var tab: Int
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @State private var debouncedQuery = ""
    @State private var showRamadan = false
    @State private var showCalendar = false
    @State private var showMosques = false
    @State private var showFeatures = false
    @State private var surahs: [Surah] = []
    @State private var index: QuickSearchIndex? = nil
    @State private var ayahHits: [QuickSearchIndex.AyahHit] = []
    @State private var dhikrHits: [QuickSearchIndex.DhikrHit] = []
    @State private var searching = false

    var sections: [(String, String, Int)] {
        [(L10n.t("homeTab"), "house.fill", 0), (L10n.t("prayerTimes"), "clock.fill", 1),
         (L10n.t("mushaf"), "book.fill", 2), (L10n.t("adhkar"), "sparkles", 3),
         (L10n.t("settings"), "gearshape.fill", 4), (L10n.t("ramadanWord"), "moon.stars.fill", -1),
         (L10n.t("calendar"), "calendar", -2), (L10n.t("tasbeeh"), "circle.grid.cross.fill", 3),
         (L10n.t("qiblaWord"), "location.north.fill", 1), (L10n.t("interface"), "rectangle.3.group.fill", 4),
         (L10n.t("widgetSection"), "square.grid.2x2.fill", 4),
         (L10n.t("about"), "info.circle.fill", 4), (L10n.t("motionSection"), "wand.and.stars", 4),
         (L10n.t("fonts"), "textformat", 4), (L10n.t("language"), "globe", 4),
         (L10n.t("appearance"), "circle.lefthalf.filled", 4), (L10n.t("storage"), "internaldrive.fill", 4),
         (L10n.t("locationCity"), "location.fill", 4),
         (L10n.t("adhanSounds"), "speaker.wave.2.fill", 4),
         (L10n.t("recitations"), "headphones", 4),
         (L10n.t("iconsSection"), "app.badge.fill", 4),
         (L10n.t("morningAdhkar"), "sunrise.fill", 3), (L10n.t("eveningAdhkar"), "sunset.fill", 3),
         (L10n.t("sleepAdhkar"), "moon.fill", 3), (L10n.t("afterPrayer"), "checkmark.circle.fill", 3),
         (L10n.t("duas"), "hands.sparkles.fill", 3),
         (L10n.t("wakingAdhkar"), "sunrise.fill", 3), (L10n.t("homeAdhkar"), "house.fill", 3),
         (L10n.t("mosqueAdhkar"), "building.columns.fill", 3),
         (L10n.t("travelAdhkar"), "airplane", 3),
         (L10n.t("salawat"), "heart.fill", 3),
         (L10n.t("allFeatures"), "square.grid.2x2.fill", 0), (L10n.t("dailyWird"), "book.closed.fill", 2),
         (L10n.t("whiteDays"), "moon.stars.fill", -2), (L10n.t("nearbyMosques"), "building.columns.fill", 0)]
    }
    /// Filtered results cached by query+language (build 95):
    /// both were recomputed several times per body pass
    /// (nothingFound + each section), re-normalising per render.
    private static var sectionCache: [String: [(String, String, Int)]] = [:]
    private static var surahCache: [String: [Surah]] = [:]
    var filteredSections: [(String, String, Int)] {
        if debouncedQuery.isEmpty { return sections }
        let key = debouncedQuery + "|" + L10n.lang
        if let cached = Self.sectionCache[key] { return cached }
        let result = sections.filter { ArabicSearch.matches($0.0, debouncedQuery) }
        if Self.sectionCache.count > 32 { Self.sectionCache.removeAll() }
        Self.sectionCache[key] = result
        return result
    }
    var filteredSurahs: [Surah] {
        let q = debouncedQuery.trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return [] }
        let key = "\(q)|\(L10n.lang)|\(surahs.count)|\(index == nil)"
        if let cached = Self.surahCache[key] { return cached }
        let normQ = QuickSearchIndex.norm(q)
        let result = surahs.filter {
            index?.surahNorm[$0.n]?.contains(normQ)
                ?? ArabicSearch.matches($0.name, q)
        }
        if Self.surahCache.count > 32 { Self.surahCache.removeAll() }
        Self.surahCache[key] = result
        return result
    }
    private var nothingFound: Bool {
        !debouncedQuery.trimmingCharacters(in: .whitespaces).isEmpty
            && !searching && filteredSections.isEmpty
            && filteredSurahs.isEmpty && ayahHits.isEmpty && dhikrHits.isEmpty
    }
    var body: some View {
        NavigationStack {
            List {
                if !filteredSections.isEmpty {
                    Section(L10n.t("searchSections")) {
                        ForEach(Array(filteredSections.enumerated()), id: \.offset) { _, item in
                            Button { openSection(item.0, item.2) } label: {
                                HStack(spacing: 12) {
                                    GradientIcon(symbol: item.1, colors: [Theme.emerald, Theme.gold], size: 34)
                                    Text(item.0).foregroundStyle(Theme.ink(scheme))
                                }
                            }
                        }
                    }
                }
                if !filteredSurahs.isEmpty {
                    Section(L10n.t("searchSurahs")) {
                        ForEach(filteredSurahs) { surah in
                            Button { openSurah(surah.n, ayah: 1) } label: {
                                HStack(spacing: 12) {
                                    GradientIcon(symbol: "book.fill", colors: [.indigo, .purple], size: 34)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(surah.displayName)
                                            .foregroundStyle(.primary)
                                        Text("\((L10n.lang == "ar" || L10n.lang == "ur") ? surah.en : surah.name) • \(L10n.num(surah.ayahs.count)) \(L10n.t("ayahs"))")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
                if !ayahHits.isEmpty {
                    Section(setText("آيات", "ayahs")) {
                        ForEach(ayahHits) { hit in
                            Button { openSurah(hit.surah, ayah: hit.ayah) } label: {
                                HStack(spacing: 12) {
                                    GradientIcon(symbol: "text.book.closed.fill",
                                                 colors: [Theme.emerald, Theme.gold], size: 34)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(hit.text).foregroundStyle(.primary)
                                            .lineLimit(2)
                                        Text("\(L10n.t("surah")) \(hit.displaySurahName) • \(L10n.num(hit.ayah))")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
                if !dhikrHits.isEmpty {
                    Section(L10n.t("adhkar")) {
                        ForEach(dhikrHits) { hit in
                            Button { openDhikr(hit) } label: {
                                HStack(spacing: 12) {
                                    GradientIcon(symbol: "sparkles",
                                                 colors: [Theme.violet, Theme.gold], size: 34)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(hit.text).foregroundStyle(.primary)
                                            .lineLimit(2)
                                        Text(AdhkarCats.meta(hit.category).title)
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
                if searching {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text(setText("جارٍ البحث…", "searchingWord"))
                            .foregroundStyle(.secondary)
                    }
                } else if nothingFound {
                    Text(L10n.t("noResults")).foregroundStyle(.secondary)
                }
            }
            .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.15))
            .scrollContentBackground(.hidden)
            .background(SetPal.bg(scheme))
            .tint(Theme.gold)
            .searchable(text: $query, prompt: L10n.t("quickSearch"))
            .navigationTitle(L10n.t("quickSearch"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }.buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15)) } }
            // Destinations presented over search: closing them
            // (their «تم») closes search too, instead of leaving the
            // user on a search sheet they must dismiss a second time.
            .sheet(isPresented: $showRamadan, onDismiss: { MotionPrefs.presentSheet { dismiss() } }) { RamadanView().presentedSheetContent() }
            .sheet(isPresented: $showCalendar, onDismiss: { MotionPrefs.presentSheet { dismiss() } }) { CalendarSheet().presentedSheetContent() }
            .sheet(isPresented: $showMosques, onDismiss: { MotionPrefs.presentSheet { dismiss() } }) { MosquesSheet().presentedSheetContent() }
            // onNavigate dismisses this search sheet as well, so a
            // destination chosen inside «كل المميزات» is not left
            // covered by the search sheet underneath it.
            .sheet(isPresented: $showFeatures, onDismiss: { MotionPrefs.presentSheet { dismiss() } }) {
                FeaturesSheet(tab: $tab, onNavigate: { MotionPrefs.presentSheet { dismiss() } })
                    .presentedSheetContent()
            }
            .task(id: query) {
                // Debounce: don't rescan per keystroke.
                try? await Task.sleep(nanoseconds: 250_000_000)
                if !Task.isCancelled { debouncedQuery = query }
            }
            .task {
                if surahs.isEmpty {
                    let loaded = await Task.detached { QuranStore.load() }.value
                    surahs = loaded
                    index = await Task.detached {
                        QuickSearchIndex.build(surahs: loaded)
                    }.value
                }
            }
            .task(id: "\(debouncedQuery)|\(index == nil)") {
                let q = debouncedQuery
                guard let index,
                      q.trimmingCharacters(in: .whitespaces).count >= 2 else {
                    ayahHits = []; dhikrHits = []; searching = false
                    return
                }
                searching = true
                let result = await Task.detached {
                    (index.searchAyahs(q), index.searchAdhkar(q))
                }.value
                if !Task.isCancelled {
                    ayahHits = result.0
                    dhikrHits = result.1
                    searching = false
                }
            }
        }
        .presentedSheetContent()
    }
    private func openSurah(_ surah: Int, ayah: Int) {
        UserDefaults.standard.set(surah, forKey: "pendingSurah")
        UserDefaults.standard.set(ayah, forKey: "pendingAyah")
        tab = 2; MotionPrefs.presentSheet { dismiss() }
    }
    private func openDhikr(_ hit: QuickSearchIndex.DhikrHit) {
        // adhkarCategory is the existing hook AdhkarView consumes;
        // pendingDhikrID records the exact item for a future
        // scroll/highlight hook in AdhkarCategorySheet.
        UserDefaults.standard.set(hit.itemID, forKey: "pendingDhikrID")
        UserDefaults.standard.set(hit.category, forKey: "adhkarCategory")
        tab = 3; MotionPrefs.presentSheet { dismiss() }
    }
    /// Results land on the exact destination, not the tab root.
    func openSection(_ title: String, _ target: Int) {
        let adhkarCats: [String: String] = [
            L10n.t("morningAdhkar"): "morning", L10n.t("eveningAdhkar"): "evening",
            L10n.t("sleepAdhkar"): "sleep", L10n.t("afterPrayer"): "prayer",
            L10n.t("duas"): "duas", L10n.t("wakingAdhkar"): "waking",
            L10n.t("homeAdhkar"): "home", L10n.t("mosqueAdhkar"): "mosque",
            L10n.t("travelAdhkar"): "travel",
            L10n.t("tasbeeh"): "tasbeeh", L10n.t("salawat"): "salawat"]
        if let cat = adhkarCats[title] {
            UserDefaults.standard.set(cat, forKey: "adhkarCategory"); tab = 3; MotionPrefs.presentSheet { dismiss() }; return
        }
        if title == L10n.t("qiblaWord") {
            UserDefaults.standard.set(true, forKey: "pendingQibla"); tab = 1; MotionPrefs.presentSheet { dismiss() }; return
        }
        if title == L10n.t("nearbyMosques") { MotionPrefs.presentSheet { showMosques = true }; return }
        if title == L10n.t("allFeatures") { MotionPrefs.presentSheet { showFeatures = true }; return }
        let settingsDests: [String: String] = [
            L10n.t("interface"): "interface", L10n.t("widgetSection"): "widget",
            L10n.t("about"): "about", L10n.t("motionSection"): "motions",
            L10n.t("fonts"): "fonts", L10n.t("language"): "language",
            L10n.t("appearance"): "appearance", L10n.t("storage"): "storage",
            L10n.t("locationCity"): "location",
            L10n.t("adhanSounds"): "adhan", L10n.t("recitations"): "recitations",
            L10n.t("iconsSection"): "icons"]
        if let key = settingsDests[title] {
            UserDefaults.standard.set(key, forKey: "settingsDest"); tab = 4; MotionPrefs.presentSheet { dismiss() }; return
        }
        if target == -1 { MotionPrefs.presentSheet { showRamadan = true } }
        else if target == -2 { MotionPrefs.presentSheet { showCalendar = true } }
        else { tab = target; MotionPrefs.presentSheet { dismiss() } }
    }
}
