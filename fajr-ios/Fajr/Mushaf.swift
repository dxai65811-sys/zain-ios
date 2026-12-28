import SwiftUI

struct Surah: Decodable, Identifiable {
    let n: Int
    let name: String
    let en: String
    let type: String
    let ayahs: [String]
    var id: Int { n }
}

/// Surah names in the four interface languages. Arabic stays the base
/// text; the other three are the standard transliterations used in
/// Turkish, French and English mushafs.
enum SurahNames {
    static let turkish = "Fâtiha,Bakara,Âl-i İmrân,Nisâ,Mâide,En'âm,A'râf,Enfâl,Tevbe,Yûnus,Hûd,Yûsuf,Ra'd,İbrâhîm,Hicr,Nahl,İsrâ,Kehf,Meryem,Tâhâ,Enbiyâ,Hac,Mü'minûn,Nûr,Furkân,Şuarâ,Neml,Kasas,Ankebût,Rûm,Lokmân,Secde,Ahzâb,Sebe,Fâtır,Yâsîn,Sâffât,Sâd,Zümer,Mü'min,Fussilet,Şûrâ,Zuhruf,Duhân,Câsiye,Ahkâf,Muhammed,Fetih,Hucurât,Kâf,Zâriyât,Tûr,Necm,Kamer,Rahmân,Vâkıa,Hadîd,Mücâdele,Haşr,Mümtehine,Saf,Cum'a,Münâfikûn,Teğâbün,Talâk,Tahrîm,Mülk,Kalem,Hâkka,Meâric,Nûh,Cin,Müzzemmil,Müddessir,Kıyâme,İnsân,Mürselât,Nebe,Nâziât,Abese,Tekvîr,İnfitâr,Mutaffifîn,İnşikâk,Bürûc,Târık,A'lâ,Ğâşiye,Fecr,Beled,Şems,Leyl,Duhâ,İnşirâh,Tîn,Alak,Kadir,Beyyine,Zilzâl,Âdiyât,Kâria,Tekâsür,Asr,Hümeze,Fîl,Kureyş,Mâûn,Kevser,Kâfirûn,Nasr,Mesed,İhlâs,Felak,Nâs"
        .split(separator: ",").map(String.init)
    static let french = "Al-Fatiha,Al-Baqara,Aal-e-Imran,An-Nisa,Al-Ma'ida,Al-An'am,Al-A'raf,Al-Anfal,At-Tawba,Yunus,Hud,Yusuf,Ar-Ra'd,Ibrahim,Al-Hijr,An-Nahl,Al-Isra,Al-Kahf,Maryam,Ta-Ha,Al-Anbiya,Al-Hajj,Al-Mu'minun,An-Nur,Al-Furqan,Ash-Shu'ara,An-Naml,Al-Qasas,Al-Ankabut,Ar-Rum,Luqman,As-Sajda,Al-Ahzab,Saba,Fatir,Ya-Sin,As-Saffat,Sad,Az-Zumar,Ghafir,Fussilat,Ash-Shura,Az-Zukhruf,Ad-Dukhan,Al-Jathiya,Al-Ahqaf,Muhammad,Al-Fath,Al-Hujurat,Qaf,Adh-Dhariyat,At-Tur,An-Najm,Al-Qamar,Ar-Rahman,Al-Waqi'a,Al-Hadid,Al-Mujadila,Al-Hashr,Al-Mumtahana,As-Saff,Al-Jumu'a,Al-Munafiqun,At-Taghabun,At-Talaq,At-Tahrim,Al-Mulk,Al-Qalam,Al-Haqqa,Al-Ma'arij,Nuh,Al-Jinn,Al-Muzzammil,Al-Muddaththir,Al-Qiyama,Al-Insan,Al-Mursalat,An-Naba,An-Nazi'at,Abasa,At-Takwir,Al-Infitar,Al-Mutaffifin,Al-Inshiqaq,Al-Buruj,At-Tariq,Al-A'la,Al-Ghashiya,Al-Fajr,Al-Balad,Ash-Shams,Al-Layl,Ad-Duha,Ash-Sharh,At-Tin,Al-Alaq,Al-Qadr,Al-Bayyina,Az-Zalzala,Al-Adiyat,Al-Qari'a,At-Takathur,Al-Asr,Al-Humaza,Al-Fil,Quraysh,Al-Ma'un,Al-Kawthar,Al-Kafirun,An-Nasr,Al-Masad,Al-Ikhlas,Al-Falaq,An-Nas"
        .split(separator: ",").map(String.init)

    static func localized(_ surah: Surah, lang: String) -> String {
        switch lang {
        case "tr": return turkish[safe: surah.n - 1] ?? surah.en
        case "fr": return french[safe: surah.n - 1] ?? surah.en
        case "en": return surah.en
        default: return surah.name
        }
    }
    /// Every name a search may match, in every language.
    static func searchNames(_ surah: Surah) -> [String] {
        [surah.name, surah.en,
         turkish[safe: surah.n - 1] ?? "", french[safe: surah.n - 1] ?? ""]
    }
}

/// Juz boundaries as (surah, ayah) where each juz begins.
enum JuzMap {
    static let starts: [(surah: Int, ayah: Int)] = [
        (1, 1), (2, 142), (2, 253), (3, 93), (4, 24), (4, 148), (5, 82),
        (6, 111), (7, 88), (8, 41), (9, 93), (11, 6), (12, 53), (15, 1),
        (17, 1), (18, 75), (21, 1), (23, 1), (25, 21), (27, 56), (29, 46),
        (33, 31), (36, 28), (39, 32), (41, 47), (46, 1), (51, 31), (58, 1),
        (67, 1), (78, 1)
    ]
    /// Juz that contains the start of a surah.
    static func juz(ofSurah n: Int) -> Int {
        var result = 1
        for (index, start) in starts.enumerated() where start.surah <= n {
            result = index + 1
        }
        return result
    }
    /// Surahs that contain any part of a juz.
    static func surahs(inJuz juz: Int, all: [Surah]) -> [Surah] {
        guard juz >= 1, juz <= 30 else { return all }
        let from = starts[juz - 1]
        let to: (surah: Int, ayah: Int)? = juz < 30 ? starts[juz] : nil
        return all.filter { surah in
            if surah.n < from.surah { return false }
            if let to, surah.n > to.surah { return false }
            return true
        }
    }
}

final class QuranStore: ObservableObject {
    @Published var surahs: [Surah] = []
    @Published var loaded = false
    func load() {
        guard !loaded else { return }
        loaded = true
        DispatchQueue.global(qos: .userInitiated).async {
            var result: [Surah] = []
            if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode([Surah].self, from: data) {
                result = decoded
            }
            DispatchQueue.main.async { self.surahs = result }
        }
    }
}

struct MushafView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @StateObject private var quran = QuranStore()
    @State private var search = ""
    @State private var chip = "all"
    @State private var expanded = false
    @State private var selectedSurah = 112
    @State private var selectedAyah = 1
    @AppStorage("fajr.mushaf.fontSize") private var fontSize = 26.0
    @AppStorage("fajr.mushaf.grid") private var gridMode = true

    private var filtered: [Surah] {
        var list = quran.surahs
        if chip == "fav" {
            list = list.filter { store.isFavSurah($0.n) }
        } else if chip == "short" {
            list = list.filter { $0.ayahs.count <= 20 }
        } else if chip.hasPrefix("juz"), let juz = Int(chip.dropFirst(3)) {
            list = JuzMap.surahs(inJuz: juz, all: list)
        }
        let query = search.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            let needle = normalizedArabic(query)
            list = list.filter { surah in
                String(surah.n) == query
                    || SurahNames.searchNames(surah).contains {
                        normalizedArabic($0).contains(needle)
                    }
            }
        }
        return list
    }
    private var visible: [Surah] {
        expanded || !search.isEmpty || chip != "all" ? filtered : Array(filtered.prefix(12))
    }
    private var readerSurah: Surah? { quran.surahs.first { $0.n == selectedSurah } }

    var body: some View {
        let theme = Theme(scheme: scheme)
        ScreenScroll {
            continueHero.cardMotion(0)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    SectionHead(title: store.tr("ابحث في المصحف"), badge: store.tr("١١٤ سورة"))
                    viewToggle(theme)
                }
                searchField(theme)
                ChipRow(options: chipOptions, selection: $chip)
                surahBrowser(theme)
            }.cardMotion(1)
            if let surah = readerSurah {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(title: store.tr("القراءة"),
                                badge: surahTitle(surah))
                    reader(surah, theme)
                }.cardMotion(2)
            }
        }
        .onAppear {
            quran.load()
            if let requested = store.requestedSurah {
                selectedSurah = requested
                selectedAyah = 1
                store.requestedSurah = nil
            }
        }
        .onChange(of: store.requestedSurah) { requested in
            if let requested {
                selectedSurah = requested
                selectedAyah = 1
                store.requestedSurah = nil
            }
        }
        .onChange(of: chip) { value in
            if value == "last" {
                selectedSurah = store.bookmarkSurah
                selectedAyah = store.bookmarkAyah
                chip = "all"
            }
        }
    }

    private var chipOptions: [(String, String)] {
        var options: [(String, String)] = [
            ("all", store.tr("كل السور")), ("fav", store.tr("المفضلة")),
            ("short", store.tr("قصار السور")), ("last", store.tr("آخر قراءة"))
        ]
        for juz in 1...30 {
            options.append(("juz\(juz)", store.tr("الجزء \(juz)")))
        }
        return options
    }

    private func surahTitle(_ surah: Surah) -> String {
        store.lang == "ar" ? "سورة \(surah.name)"
            : "\(store.tr("سورة")) \(SurahNames.localized(surah, lang: store.lang))"
    }
    private func typeName(_ surah: Surah) -> String {
        store.tr(surah.type == "Meccan" ? "مكية" : "مدنية")
    }
    private func progress(_ surah: Surah) -> Double {
        guard !surah.ayahs.isEmpty else { return 0 }
        return min(Double(store.readProgress(surah: surah.n)) / Double(surah.ayahs.count), 1)
    }

    private func viewToggle(_ theme: Theme) -> some View {
        HStack(spacing: 2) {
            toggleButton(icon: "square.grid.2x2.fill", active: gridMode, theme: theme) {
                gridMode = true
            }
            toggleButton(icon: "list.bullet", active: !gridMode, theme: theme) {
                gridMode = false
            }
        }
        .padding(3)
        .background(Capsule().fill(theme.surface2))
        .accessibilityLabel(store.tr("طريقة عرض السور"))
    }
    private func toggleButton(icon: String, active: Bool, theme: Theme,
                              action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { action() }
            store.haptic()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(active ? theme.ink : theme.ink3)
                .frame(width: 38, height: 30)
                .background(Capsule().fill(active ? theme.surface : Color.clear)
                    .shadow(color: active ? Color.black.opacity(0.08) : Color.clear,
                            radius: 4, y: 2))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var continueHero: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [DS.green950, DS.green700],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().stroke(DS.amber.opacity(0.35), lineWidth: 1.5)
                .frame(width: 170, height: 170).offset(x: -60, y: -80)
            Circle().stroke(DS.amber.opacity(0.2), lineWidth: 1.5)
                .frame(width: 240, height: 240).offset(x: -90, y: -110)
            VStack(alignment: .leading, spacing: 10) {
                Text(store.tr("أكمل من حيث وقفت"))
                    .font(store.font(12, .bold)).foregroundColor(DS.amberPale)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.16)))
                Text(bookmarkTitle)
                    .font(store.ayahFont(26)).foregroundColor(.white)
                Text(store.tr("أنجزت \(Int(store.wardToday() * 100))٪ من وِرد اليوم"))
                    .font(store.font(14)).foregroundColor(.white.opacity(0.85))
                DSProgress(value: store.wardToday(), color: DS.amberLight,
                           track: Color.white.opacity(0.22))
                HStack(spacing: 10) {
                    FajrButton(title: store.tr("تابع القراءة"), kind: .amber) {
                        selectedSurah = store.bookmarkSurah
                        selectedAyah = store.bookmarkAyah
                        store.haptic()
                    }
                    FajrButton(title: store.tr("تركيز"), kind: .glass) {
                        withAnimation { store.focusWard = true }
                    }
                }
            }
            .padding(22)
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: DS.green950.opacity(0.3), radius: 16, y: 9)
    }
    private var bookmarkTitle: String {
        if let surah = quran.surahs.first(where: { $0.n == store.bookmarkSurah }) {
            return "\(surahTitle(surah)) · \(store.tr("الآية")) \(store.bookmarkAyah)"
        }
        return store.tr("سورة الكهف · الآية \(store.bookmarkAyah)")
    }

    private func searchField(_ theme: Theme) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundColor(theme.ink3)
            TextField(store.tr("ابحث باسم السورة أو رقمها"), text: $search)
                .font(store.font(16)).foregroundColor(theme.ink)
            if !search.isEmpty {
                Button { search = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(theme.ink3)
                }
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(Capsule().fill(theme.surface)
            .overlay(Capsule().stroke(theme.border, lineWidth: 1)))
    }

    @ViewBuilder
    private func surahBrowser(_ theme: Theme) -> some View {
        if quran.surahs.isEmpty {
            HStack(spacing: 10) {
                ProgressView()
                Text(store.tr("جارٍ تحميل المصحف…")).font(store.font(15)).foregroundColor(theme.ink2)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 28)
            .dsCard(theme, radius: 28)
        } else if visible.isEmpty {
            Text(chip == "fav" ? store.tr("لا سور مفضلة بعد — اضغط نجمة أي سورة")
                 : store.tr("لا توجد سورة مطابقة لبحثك"))
                .font(store.font(15)).foregroundColor(theme.ink2)
                .frame(maxWidth: .infinity).padding(.vertical, 28)
                .dsCard(theme, radius: 28)
        } else {
            VStack(spacing: 12) {
                if gridMode {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                        GridItem(.flexible(), spacing: 12)],
                              spacing: 12) {
                        ForEach(visible) { surah in surahCard(surah, theme) }
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(visible.enumerated()), id: \.element.id) { index, surah in
                            surahRow(surah, theme)
                            if index < visible.count - 1 {
                                Divider().background(theme.border).padding(.leading, 72)
                            }
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .dsCard(theme, radius: 28)
                }
                if !expanded && search.isEmpty && chip == "all" && filtered.count > 12 {
                    Button {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
                            expanded = true
                        }
                    } label: {
                        Text(store.tr("عرض كل السور الـ١١٤"))
                            .font(store.font(15, .bold)).foregroundColor(DS.green700)
                            .frame(maxWidth: .infinity).padding(.vertical, 15)
                            .dsCard(theme, radius: 28)
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
    }

    private func open(_ surah: Surah) {
        selectedSurah = surah.n
        selectedAyah = max(store.readProgress(surah: surah.n), 1)
        store.haptic()
    }

    private func surahCard(_ surah: Surah, _ theme: Theme) -> some View {
        let selected = surah.n == selectedSurah
        return Button { open(surah) } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    DiamondNumber(number: surah.n, filled: selected)
                    Spacer()
                    favButton(surah, theme)
                }
                Text(surah.name)
                    .font(store.ayahFont(22)).foregroundColor(theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.75)
                if store.showSurahTransliteration && store.lang != "ar" {
                    Text(SurahNames.localized(surah, lang: store.lang))
                        .font(store.font(13, .semibold)).foregroundColor(DS.green700)
                        .lineLimit(1)
                }
                Text("\(surah.ayahs.count) \(store.tr("آية")) · \(typeName(surah)) · \(store.tr("الجزء \(JuzMap.juz(ofSurah: surah.n))"))")
                    .font(store.font(12)).foregroundColor(theme.ink2).lineLimit(1)
                if progress(surah) > 0 {
                    DSProgress(value: progress(surah), color: DS.amber,
                               track: theme.surface2, height: 5)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(selected ? DS.amberPale.opacity(scheme == .dark ? 0.16 : 0.75)
                               : theme.surface)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(selected ? DS.amber : theme.border,
                            lineWidth: selected ? 1.5 : 1))
                .shadow(color: Color.black.opacity(theme.dark ? 0.25 : 0.05),
                        radius: 10, y: 4))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }

    private func surahRow(_ surah: Surah, _ theme: Theme) -> some View {
        HStack(spacing: 12) {
            DiamondNumber(number: surah.n, filled: surah.n == selectedSurah)
            Button { open(surah) } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(surah.name)
                            .font(store.ayahFont(20)).foregroundColor(theme.ink)
                        if store.showSurahTransliteration && store.lang != "ar" {
                            Text(SurahNames.localized(surah, lang: store.lang))
                                .font(store.font(13, .semibold)).foregroundColor(DS.green700)
                                .lineLimit(1)
                        }
                    }
                    Text("\(surah.ayahs.count) \(store.tr("آية")) · \(typeName(surah)) · \(store.tr("الجزء \(JuzMap.juz(ofSurah: surah.n))"))")
                        .font(store.font(13)).foregroundColor(theme.ink2)
                    if progress(surah) > 0 {
                        DSProgress(value: progress(surah), color: DS.amber,
                                   track: theme.surface2, height: 5)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            favButton(surah, theme)
            Image(systemName: "chevron.left")
                .font(.system(size: 13)).foregroundColor(theme.ink3)
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(surah.n == selectedSurah
                    ? DS.amberPale.opacity(scheme == .dark ? 0.14 : 0.6) : Color.clear)
    }

    private func favButton(_ surah: Surah, _ theme: Theme) -> some View {
        Button { store.toggleFavSurah(surah.n); store.haptic() } label: {
            Image(systemName: store.isFavSurah(surah.n) ? "star.fill" : "star")
                .foregroundColor(store.isFavSurah(surah.n) ? DS.amber : theme.ink3)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(store.tr("المفضلة"))
    }

    /// The basmala is stored at the head of the first ayah of every
    /// surah except At-Tawba. The reader shows it once as a heading,
    /// so the first ayah is displayed without it — except Al-Fatiha,
    /// where it is the first ayah itself and no heading is added.
    private func displayAyah(_ surah: Surah, index: Int, text: String) -> String {
        guard index == 0, surah.n != 1, surah.n != 9 else { return text }
        // The basmala is the first four words; diacritic order varies
        // between surahs, so split on words instead of matching text.
        let words = text.split(separator: " ", maxSplits: 4)
        guard words.count == 5 else { return text }
        return String(words[4])
    }

    private func reader(_ surah: Surah, _ theme: Theme) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(surah.name).font(store.ayahFont(30)).foregroundColor(theme.ink)
                if store.lang != "ar" {
                    Text(SurahNames.localized(surah, lang: store.lang))
                        .font(store.font(15, .bold)).foregroundColor(DS.green700)
                }
                Text("\(typeName(surah)) · \(surah.ayahs.count) \(store.tr("آية")) · \(store.tr("الجزء \(JuzMap.juz(ofSurah: surah.n))"))")
                    .font(store.font(13)).foregroundColor(theme.ink2)
                if progress(surah) > 0 {
                    Text("\(store.tr("تقدم القراءة")) \(Int((progress(surah) * 100).rounded()))٪")
                        .font(store.font(12, .semibold)).foregroundColor(DS.amber)
                }
            }
            if surah.n != 1 && surah.n != 9 {
                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                    .font(store.ayahFont(24)).foregroundColor(DS.green700)
                    .multilineTextAlignment(.center)
            }
            LazyVStack(spacing: 10) {
                ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { index, ayah in
                    ayahRow(surah, index: index, ayah: ayah, theme: theme)
                }
            }
            if store.lang != "ar" {
                Text(store.tr("النص العربي هو الأساس، وترجمة معاني الآيات غير مضمّنة بعد."))
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 10) {
                toolButton(store.tr("السابقة"), "chevron.right", theme) {
                    if surah.n > 1 { selectedSurah = surah.n - 1; selectedAyah = 1 }
                }
                toolButton(store.tr("تصغير الخط"), "textformat.size.smaller", theme) {
                    fontSize = max(fontSize - 2, 19)
                }
                toolButton(store.tr("تكبير الخط"), "textformat.size.larger", theme) {
                    fontSize = min(fontSize + 2, 38)
                }
                toolButton(store.tr("التالية"), "chevron.left", theme) {
                    if surah.n < 114 { selectedSurah = surah.n + 1; selectedAyah = 1 }
                }
            }
            toolButton(store.tr("حفظ موضعي"), "bookmark.fill", theme) {
                let oldSurah = store.bookmarkSurah
                let oldAyah = store.bookmarkAyah
                store.bookmarkSurah = surah.n
                store.bookmarkAyah = selectedAyah
                store.recordReadProgress(surah: surah.n, ayah: selectedAyah)
                store.syncWidgets()
                store.showToast("\(store.tr("حُفظ موضعك")): \(surahTitle(surah)) · \(store.tr("الآية")) \(selectedAyah)") {
                    store.bookmarkSurah = oldSurah
                    store.bookmarkAyah = oldAyah
                }
            }
            FajrButton(title: store.tr("فيديو من الآية المحددة"), icon: "video.fill") {
                if let ayah = surah.ayahs[safe: selectedAyah - 1] {
                    store.selectedAyahText = displayAyah(surah, index: selectedAyah - 1, text: ayah)
                    store.selectedAyahSource = "\(surahTitle(surah)) · \(store.tr("الآية")) \(selectedAyah)"
                }
                store.studioKind = 4
                store.showStudio = true
            }
            FajrButton(title: store.tr("أتممت وِرد اليوم"), icon: "checkmark.circle.fill", kind: .soft) {
                let old = store.wardToday()
                store.setWardToday(1)
                store.markStreakDay()
                store.syncWidgets()
                store.showToast(store.tr("أتممت وِرد اليوم ✓")) { store.setWardToday(old) }
            }
        }
        .padding(20)
        .dsCard(theme, radius: 28)
    }

    private func ayahRow(_ surah: Surah, index: Int, ayah: String, theme: Theme) -> some View {
        let shown = displayAyah(surah, index: index, text: ayah)
        return Button {
            selectedAyah = index + 1
            store.recordReadProgress(surah: surah.n, ayah: index + 1)
            store.selectedAyahText = shown
            store.selectedAyahSource = "\(surahTitle(surah)) · \(store.tr("الآية")) \(index + 1)"
            store.haptic()
            store.showToast("\(store.tr("حُدّدت الآية")) \(index + 1) · \(surahTitle(surah))")
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Text(shown)
                    .font(store.ayahFont(CGFloat(fontSize)))
                    .lineSpacing(CGFloat(store.lineSpacing) + 8)
                    .multilineTextAlignment(.leading)
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
                ZStack {
                    Circle().fill(DS.amberPale).frame(width: 34, height: 34)
                    Text("\(index + 1)").font(store.font(13, .bold))
                        .foregroundColor(hexColor(0x8A5A10))
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(selectedAyah == index + 1
                      ? DS.amberPale.opacity(scheme == .dark ? 0.18 : 0.8)
                      : theme.surface2.opacity(0.55)))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    private func toolButton(_ title: String, _ icon: String, _ theme: Theme,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                Text(title).font(store.font(12, .semibold)).lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(theme.ink)
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(theme.surface2))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}
