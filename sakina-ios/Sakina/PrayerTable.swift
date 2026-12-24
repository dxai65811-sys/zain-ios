import SwiftUI

// MARK: - جدول مواقيت وإنجازات قابل للبحث والفرز
// المواقيت حقيقية من حساب التطبيق مع شارة «الأقرب» للصلاة الجاية،
// والإنجازات من تقدم المستخدم الفعلي على جهازه.

struct PrayerTableView: View {
    let calc: PrayerCalculator
    let city: SakinaCity
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var store: QuranStore
    @State private var query = ""
    @State private var sortMode = "time"
    @State private var now = Date()

    private var today: DayPrayerTimes { calc.times(on: now) }

    private var nextPrayer: Prayer {
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > now {
            return entry.prayer
        }
        return .fajr
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeStyle = .short
        f.timeZone = TimeZone(identifier: city.tz)
        return f.string(from: date)
    }

    private var prayerRows: [(Prayer, Date)] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        var rows = today.ordered.map { ($0.prayer, $0.time) }
        if !q.isEmpty {
            rows = rows.filter { normalizeArabic(prayerName($0.0)).contains(q) }
        }
        switch sortMode {
        case "name":
            rows.sort { prayerName($0.0) < prayerName($1.0) }
        case "progress":
            rows.sort { $0.1 > $1.1 }
        default:
            rows.sort { $0.1 < $1.1 }
        }
        return rows
    }

    private struct Achievement: Identifiable {
        let id: String
        let title: String
        let icon: String
        let value: String
        let fraction: Double
    }

    private var achievements: [Achievement] {
        let d = UserDefaults.standard
        var counts: [String: Int] = [:]
        for part in (d.string(forKey: "dhikrCounts") ?? "").split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { counts[String(pieces[0])] = v }
        }
        let allAdhkar = AdhkarView.morning + AdhkarView.evening + AdhkarView.afterPrayer
            + AdhkarView.sleep + AdhkarView.waking + AdhkarView.home + AdhkarView.mosque
        let doneAdhkar = allAdhkar.filter { (counts[$0.id] ?? 0) >= $0.target }.count
        let bookmarks = sortedBookmarkKeys(d.string(forKey: "ayahBookmarks") ?? "")
            .filter { !$0.isEmpty }.count
        let tasbeehTotal = d.integer(forKey: "tasbeehTotal")
        let tasbeehRounds = d.integer(forKey: "tasbeehRounds")
        let salawat = d.integer(forKey: "salawatCount")
        let lastSurah = d.integer(forKey: "lastSurah")
        let lastAyah = d.integer(forKey: "lastAyah")
        var readingFraction = 0.0
        var readingValue = "—"
        if lastSurah > 0, let surah = store.surahs.first(where: { $0.n == lastSurah }),
           !surah.displayAyahs.isEmpty {
            readingFraction = min(1, Double(lastAyah + 1) / Double(surah.displayAyahs.count))
            readingValue = "\(surah.displayName) — \(localizedNumber(lastAyah + 1)) \(L10n.t("of")) \(localizedNumber(surah.displayAyahs.count))"
        }
        let passed = today.ordered.filter { $0.prayer.isPrayer && $0.time <= now }.count
        var list: [Achievement] = [
            Achievement(id: "prayers", title: L10n.t("prayersWord"), icon: "clock.fill",
                        value: "\(localizedNumber(passed)) \(L10n.t("of")) \(localizedNumber(5))",
                        fraction: Double(passed) / 5),
            Achievement(id: "adhkar", title: L10n.t("adhkarAch"), icon: "sparkles",
                        value: "\(localizedNumber(doneAdhkar)) \(L10n.t("of")) \(localizedNumber(allAdhkar.count))",
                        fraction: allAdhkar.isEmpty ? 0 : Double(doneAdhkar) / Double(allAdhkar.count)),
            Achievement(id: "reading", title: L10n.t("readingAch"), icon: "book.closed.fill",
                        value: readingValue, fraction: readingFraction),
            Achievement(id: "bookmarks", title: L10n.t("bookmarksAch"), icon: "bookmark.fill",
                        value: localizedNumber(bookmarks),
                        fraction: min(1, Double(bookmarks) / 20)),
            Achievement(id: "tasbeeh", title: L10n.t("tasbeehAch"), icon: "circle.dotted",
                        value: "\(localizedNumber(tasbeehTotal)) • \(localizedNumber(tasbeehRounds)) \(L10n.t("rounds"))",
                        fraction: min(1, Double(tasbeehTotal) / 1000)),
            Achievement(id: "salawat", title: L10n.t("salawat"), icon: "moon.fill",
                        value: localizedNumber(salawat),
                        fraction: min(1, Double(salawat) / 100)),
        ]
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        if !q.isEmpty {
            list = list.filter { normalizeArabic($0.title).contains(q) }
        }
        switch sortMode {
        case "name": list.sort { $0.title < $1.title }
        case "progress": list.sort { $0.fraction > $1.fraction }
        default: break
        }
        return list
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(L10n.t("tableTitle")).font(sakinaAppFont(24, .bold))
                    Spacer()
                    TooltipButton(text: L10n.t("tableInfo"))
                }
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                    TextField(L10n.t("tableSearchHint"), text: $query)
                        .font(sakinaAppFont(16))
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                                .frame(width: 36, height: 36)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))

                HStack(spacing: 8) {
                    Text(L10n.t("sortBy")).font(sakinaAppFont(14, .semibold)).foregroundStyle(.secondary)
                    sortChip("time", L10n.t("sortTime"))
                    sortChip("name", L10n.t("sortName"))
                    sortChip("progress", L10n.t("sortProgress"))
                    Spacer()
                }

                Text("\(L10n.t("prayerTimesTitle")) — \(city.displayName)")
                    .font(sakinaAppFont(17, .bold))
                VStack(spacing: 0) {
                    ForEach(Array(prayerRows.enumerated()), id: \.offset) { index, row in
                        prayerRow(row.0, row.1)
                        if index < prayerRows.count - 1 {
                            Divider().padding(.leading, 52)
                        }
                    }
                    if prayerRows.isEmpty {
                        Text(L10n.t("noResults"))
                            .font(sakinaAppFont(15)).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity).padding(.vertical, 18)
                    }
                }
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20)
                    .stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))

                Text(L10n.t("achievements")).font(sakinaAppFont(17, .bold))
                VStack(spacing: 0) {
                    ForEach(Array(achievements.enumerated()), id: \.element.id) { index, item in
                        achievementRow(item)
                        if index < achievements.count - 1 {
                            Divider().padding(.leading, 52)
                        }
                    }
                    if achievements.isEmpty {
                        Text(L10n.t("noResults"))
                            .font(sakinaAppFont(15)).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity).padding(.vertical, 18)
                    }
                }
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20)
                    .stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            }
            .padding(18)
            .frame(maxWidth: 700)
        }
        .background(SakinaTheme.bg(scheme))
        .navigationTitle(L10n.t("tableTitle"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { now = Date() }
    }

    private func sortChip(_ mode: String, _ label: String) -> some View {
        Button { sortMode = mode } label: {
            HStack(spacing: 4) {
                Text(label).font(sakinaAppFont(14, .semibold))
                if sortMode == mode {
                    Image(systemName: "arrow.up.arrow.down").font(.system(size: 10, weight: .bold))
                }
            }
            .foregroundStyle(sortMode == mode ? .white : .primary)
            .padding(.horizontal, 14)
            .frame(minHeight: 38)
            .background(sortMode == mode ? SakinaTheme.emerald : SakinaTheme.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func prayerRow(_ prayer: Prayer, _ time: Date) -> some View {
        let isNext = prayer == nextPrayer
        let passed = time <= now && !isNext
        return HStack(spacing: 12) {
            Image(systemName: prayer.systemImage)
                .foregroundStyle(isNext ? SakinaTheme.goldText(scheme) : SakinaTheme.accentText(scheme))
                .frame(width: 40, height: 40)
                .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                            : Color(red: 0.93, green: 0.96, blue: 0.94))
                .clipShape(Circle())
            Text(prayerName(prayer)).font(sakinaAppFont(16, .semibold))
            if prayer == .sunrise {
                Text(L10n.t("timeMark")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
            if isNext {
                Text(L10n.t("nearest"))
                    .font(sakinaAppFont(12, .bold))
                    .foregroundStyle(Color(red: 0.25, green: 0.18, blue: 0.02))
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(SakinaTheme.gold).clipShape(Capsule())
            }
            Spacer()
            Text(passed ? L10n.t("passedWord") : L10n.t("upcomingWord"))
                .font(sakinaAppFont(12)).foregroundStyle(.secondary)
            Text(today.times[prayer] == nil ? "--:--" : timeString(time))
                .font(sakinaAppFont(16, .bold))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 56)
        .opacity(passed ? 0.55 : 1)
    }

    private func achievementRow(_ item: Achievement) -> some View {
        HStack(spacing: 12) {
            Image(systemName: item.icon)
                .foregroundStyle(SakinaTheme.accentText(scheme))
                .frame(width: 40, height: 40)
                .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                            : Color(red: 0.93, green: 0.96, blue: 0.94))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(item.title).font(sakinaAppFont(15, .semibold))
                    Spacer()
                    Text(item.value).font(sakinaAppFont(13, .bold))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.secondary.opacity(0.18)).frame(height: 5)
                        Capsule()
                            .fill(LinearGradient(colors: [SakinaTheme.emerald, SakinaTheme.gold],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * min(1, max(0, item.fraction)), height: 5)
                    }
                }
                .frame(height: 5)
                .environment(\.layoutDirection, .leftToRight)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }
}
