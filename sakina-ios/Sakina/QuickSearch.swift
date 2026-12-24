import SwiftUI

// MARK: - بحث سريع داخل التطبيق
// يوصل فعليًا للأقسام والسور والأذكار، بنتائج مصنفة.
// البحث في السور بالاسم العربي أو اللاتيني أو الرقم، وفي الأذكار بالنص.

enum QuickSearchAction {
    case tab(Int)
    case sheet(String)
    case surah(Surah)
    case adhkar(String)
}

struct QuickSearchView: View {
    let onAction: (QuickSearchAction) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: QuranStore
    @State private var query = ""
    @FocusState private var focused: Bool

    private var sections: [(String, String, QuickSearchAction)] {
        [
            (L10n.t("homeTab"), "house.fill", .tab(0)),
            (L10n.t("prayerTimes"), "clock.fill", .tab(1)),
            (L10n.t("mushaf"), "book.closed.fill", .tab(2)),
            (L10n.t("adhkar"), "sparkles", .tab(3)),
            (L10n.t("settings"), "gearshape.fill", .tab(4)),
            (L10n.t("tasbeeh"), "circle.dotted", .sheet("tasbeeh")),
            (L10n.t("qiblaWord"), "location.north.circle.fill", .sheet("qibla")),
            (L10n.t("calendar"), "calendar", .sheet("calendar")),
            (L10n.t("tableTitle"), "tablecells.fill", .sheet("table")),
            (L10n.t("morningAdhkar"), "sun.max.fill", .adhkar("morning")),
            (L10n.t("eveningAdhkar"), "moon.fill", .adhkar("evening")),
            (L10n.t("sleepAdhkar"), "bed.double.fill", .adhkar("sleep")),
        ]
    }

    private var normalizedQuery: String {
        normalizeArabic(query.trimmingCharacters(in: .whitespaces))
    }

    private var matchedSections: [(String, String, QuickSearchAction)] {
        let q = normalizedQuery
        guard !q.isEmpty else { return sections }
        return sections.filter { normalizeArabic($0.0).contains(q) }
    }

    private var matchedSurahs: [Surah] {
        let q = normalizedQuery
        guard !q.isEmpty else { return [] }
        let latin = query.lowercased().replacingOccurrences(of: "-", with: " ")
        return store.surahs.filter { surah in
            (store.normalizedNames[surah.n]?.contains(q) ?? false)
                || surah.searchAliases.contains(latin)
                || String(surah.n) == query.trimmingCharacters(in: .whitespaces)
        }
        .prefix(12)
        .map { $0 }
    }

    private var adhkarCategories: [(String, [DhikrItem])] {
        [
            ("morning", AdhkarView.morning), ("evening", AdhkarView.evening),
            ("prayer", AdhkarView.afterPrayer), ("sleep", AdhkarView.sleep),
            ("waking", AdhkarView.waking), ("home", AdhkarView.home),
            ("mosque", AdhkarView.mosque),
        ]
    }

    private var matchedAdhkar: [(String, DhikrItem)] {
        let q = normalizedQuery
        guard q.count >= 2 else { return [] }
        var result: [(String, DhikrItem)] = []
        for (category, items) in adhkarCategories {
            for item in items where normalizeArabic(item.text).contains(q) {
                result.append((category, item))
                if result.count >= 10 { return result }
            }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(SakinaTheme.accentText(scheme))
                        TextField(L10n.t("quickSearchSub"), text: $query)
                            .font(sakinaAppFont(17))
                            .focused($focused)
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
                    .frame(minHeight: 52)
                    .background(SakinaTheme.card(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(SakinaTheme.gold.opacity(0.6), lineWidth: 1))

                    if !matchedSections.isEmpty {
                        groupTitle(L10n.t("searchSections"))
                        ForEach(Array(matchedSections.enumerated()), id: \.offset) { _, item in
                            resultRow(icon: item.1, title: item.0, subtitle: nil) {
                                dismiss()
                                onAction(item.2)
                            }
                        }
                    }
                    if !matchedSurahs.isEmpty {
                        groupTitle(L10n.t("searchSurahs"))
                        ForEach(matchedSurahs) { surah in
                            resultRow(icon: "book.closed.fill",
                                      title: "\(L10n.t("surah")) \(surah.displayName)",
                                      subtitle: ayahCountText(surah.displayAyahs.count)) {
                                dismiss()
                                onAction(.surah(surah))
                            }
                        }
                    }
                    if !matchedAdhkar.isEmpty {
                        groupTitle(L10n.t("searchAdhkar"))
                        ForEach(Array(matchedAdhkar.enumerated()), id: \.offset) { _, pair in
                            resultRow(icon: "sparkles",
                                      title: pair.1.text,
                                      subtitle: "\(localizedNumber(pair.1.target)) \(L10n.t("timesWord"))") {
                                dismiss()
                                onAction(.adhkar(pair.0))
                            }
                        }
                    }
                    if !query.isEmpty && matchedSections.isEmpty
                        && matchedSurahs.isEmpty && matchedAdhkar.isEmpty {
                        Text(L10n.t("noResults"))
                            .font(sakinaAppFont(15)).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                    }
                }
                .padding(18)
                .frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle(L10n.t("quickSearch"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("cancel")) { dismiss() }
                }
            }
            .onAppear { focused = true }
        }
    }

    private func groupTitle(_ title: String) -> some View {
        Text(title)
            .font(sakinaAppFont(15, .bold))
            .foregroundStyle(SakinaTheme.goldText(scheme))
            .padding(.top, 4)
    }

    private func resultRow(icon: String, title: String, subtitle: String?,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                    .frame(width: 42, height: 42)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(sakinaAppFont(16, .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if let subtitle {
                        Text(subtitle).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: sakinaChevron).foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SakinaTheme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
