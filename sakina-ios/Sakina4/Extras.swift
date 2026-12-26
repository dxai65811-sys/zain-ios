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
    @State private var selected: Date = Calendar.current.startOfDay(for: Date())

    var cal: Calendar { hijriMode ? Calendar(identifier: .islamicUmmAlQura) : .current }
    var otherCal: Calendar { hijriMode ? .current : Calendar(identifier: .islamicUmmAlQura) }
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
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
        }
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
                navButton("chevron.right") { monthOffset -= 1 }
                navButton("chevron.left") { monthOffset += 1 }
            }
        }
        .padding(.bottom, 6)
    }

    func navButton(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(AppFont.ui(size: 15, weight: .bold))
                .foregroundStyle(scheme == .dark ? Theme.hex(0x7f, 0xd6, 0xb4) : Theme.emerald2)
                .frame(width: 38, height: 38)
                .background(Theme.soft(scheme)).clipShape(Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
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
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .background(on ? Theme.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .shadow(color: on ? .black.opacity(0.1) : .clear, radius: 4, y: 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    /// Localised weekday initials/names, Sunday first like the grid.
    var weekdayNames: [String] {
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang)
        return f.shortWeekdaySymbols ?? []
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
    var cells: [Date?] {
        var comps = cal.dateComponents([.year, .month], from: baseDate)
        comps.day = 1
        guard let first = cal.date(from: comps) else { return [] }
        let blanks = Calendar.current.component(.weekday, from: first) - 1
        let days = cal.range(of: .day, in: .month, for: baseDate)?.count ?? 30
        let dates = (0..<days).map { cal.date(byAdding: .day, value: $0, to: first) }
        return Array(repeating: nil, count: blanks) + dates
    }

    var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                if let date { dayCell(date) } else { Color.clear.aspectRatio(0.84, contentMode: .fit) }
            }
        }
    }

    func dayCell(_ date: Date) -> some View {
        let isToday = Calendar.current.isDateInToday(date)
        let isSel = Calendar.current.isDate(date, inSameDayAs: selected)
        let white = isWhiteDay(date)
        return Button { selected = Calendar.current.startOfDay(for: date) } label: {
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
            .frame(maxWidth: .infinity)
            .aspectRatio(0.84, contentMode: .fit)
            .background(isSel ? (scheme == .dark ? Theme.emerald2 : Theme.emerald) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13)
                .stroke(isToday && !isSel ? Theme.gold : Color.clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    var detail: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(Fmt.hijri(selected))")
                .font(AppFont.ui(size: 14.5, weight: .bold))
                .foregroundStyle(scheme == .dark ? Theme.hex(0x7f, 0xd6, 0xb4) : Theme.emerald2)
            Text(Fmt.gregorian(selected)).font(AppFont.ui(size: 14.5))
            if Calendar.current.isDateInToday(selected) {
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

    var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang)
        f.calendar = cal
        f.dateFormat = "MMMM yyyy"
        return f.string(from: baseDate)
    }
    func isWhiteDay(_ date: Date) -> Bool {
        [13, 14, 15].contains(Calendar(identifier: .islamicUmmAlQura).component(.day, from: date))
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
         (L10n.t("accountCard"), "person.crop.circle.fill", 4), (L10n.t("locationCity"), "location.fill", 4),
         (L10n.t("morningAdhkar"), "sunrise.fill", 3), (L10n.t("eveningAdhkar"), "sunset.fill", 3),
         (L10n.t("sleepAdhkar"), "moon.fill", 3), (L10n.t("salawat"), "heart.fill", 3),
         (L10n.t("allFeatures"), "square.grid.2x2.fill", 0), (L10n.t("dailyWird"), "book.closed.fill", 2),
         (L10n.t("whiteDays"), "moon.stars.fill", -2), (L10n.t("nearbyMosques"), "building.columns.fill", 0)]
    }
    var filteredSections: [(String, String, Int)] {
        debouncedQuery.isEmpty ? sections
            : sections.filter { ArabicSearch.matches($0.0, debouncedQuery) }
    }
    var filteredSurahs: [Surah] {
        if debouncedQuery.isEmpty { return [] }
        let q = debouncedQuery
        return surahs.filter { ArabicSearch.matches($0.name, q) || $0.en.lowercased().contains(q.lowercased()) || "\($0.n)" == q }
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
                            Button {
                                UserDefaults.standard.set(surah.n, forKey: "pendingSurah")
                                UserDefaults.standard.set(1, forKey: "pendingAyah")
                                tab = 2; dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    GradientIcon(symbol: "book.fill", colors: [.indigo, .purple], size: 34)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(surah.name).foregroundStyle(.primary)
                                        Text("\(surah.en) • \(surah.ayahs.count) \(L10n.t("ayahs"))")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
                if filteredSections.isEmpty && filteredSurahs.isEmpty {
                    Text(L10n.t("noResults")).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(SetPal.bg(scheme))
            .tint(Theme.gold)
            .searchable(text: $query, prompt: L10n.t("quickSearch"))
            .navigationTitle(L10n.t("quickSearch"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
            .sheet(isPresented: $showRamadan) { RamadanView() }
            .sheet(isPresented: $showCalendar) { CalendarSheet() }
            .sheet(isPresented: $showMosques) { MosquesSheet() }
            // onNavigate dismisses this search sheet as well, so a
            // destination chosen inside «كل المميزات» is not left
            // covered by the search sheet underneath it.
            .sheet(isPresented: $showFeatures) {
                FeaturesSheet(tab: $tab, onNavigate: { dismiss() })
            }
            .task(id: query) {
                // Debounce: don't rescan sections+surahs per keystroke.
                try? await Task.sleep(nanoseconds: 250_000_000)
                if !Task.isCancelled { debouncedQuery = query }
            }
            .task { if surahs.isEmpty { surahs = await Task.detached { QuranStore.load() }.value } }
        }
    }
    /// Results land on the exact destination, not the tab root.
    func openSection(_ title: String, _ target: Int) {
        let adhkarCats: [String: String] = [
            L10n.t("morningAdhkar"): "morning", L10n.t("eveningAdhkar"): "evening",
            L10n.t("sleepAdhkar"): "sleep", L10n.t("tasbeeh"): "tasbeeh",
            L10n.t("salawat"): "salawat"]
        if let cat = adhkarCats[title] {
            UserDefaults.standard.set(cat, forKey: "adhkarCategory"); tab = 3; dismiss(); return
        }
        if title == L10n.t("qiblaWord") {
            UserDefaults.standard.set(true, forKey: "pendingQibla"); tab = 1; dismiss(); return
        }
        if title == L10n.t("nearbyMosques") { showMosques = true; return }
        if title == L10n.t("allFeatures") { showFeatures = true; return }
        let settingsDests: [String: String] = [
            L10n.t("interface"): "interface", L10n.t("widgetSection"): "widget",
            L10n.t("about"): "about", L10n.t("motionSection"): "motions",
            L10n.t("fonts"): "fonts", L10n.t("language"): "language",
            L10n.t("appearance"): "appearance", L10n.t("storage"): "storage",
            L10n.t("accountCard"): "perks", L10n.t("locationCity"): "location"]
        if let key = settingsDests[title] {
            UserDefaults.standard.set(key, forKey: "settingsDest"); tab = 4; dismiss(); return
        }
        if target == -1 { showRamadan = true }
        else if target == -2 { showCalendar = true }
        else { tab = target; dismiss() }
    }
}
