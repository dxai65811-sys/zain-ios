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
    @AppStorage("fajr.mushaf.indexView") private var indexMode = true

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
            toggleButton(icon: "list.bullet.rectangle.fill", active: indexMode, theme: theme) {
                indexMode = true
            }
            toggleButton(icon: "square.grid.2x2.fill", active: !indexMode, theme: theme) {
                indexMode = false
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
                if indexMode {
                    indexBrowser(theme)
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                        GridItem(.flexible(), spacing: 12)],
                              spacing: 12) {
                        ForEach(visible) { surah in surahCard(surah, theme) }
                    }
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

    // Index view (website): surahs grouped under juz headings,
    // wide card with a mihrab arch, watermark number and progress
    // ring; the open surah sits on a deep-green card.
    @ViewBuilder
    private func indexBrowser(_ theme: Theme) -> some View {
        let grouped = chip == "all" && search.isEmpty
        if grouped {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(juzGroups, id: \.juz) { group in
                    juzHead(group.juz, count: group.surahs.count, theme)
                    ForEach(group.surahs) { surah in indexCard(surah, theme) }
                }
            }
        } else {
            VStack(spacing: 10) {
                ForEach(visible) { surah in indexCard(surah, theme) }
            }
        }
    }

    private var juzGroups: [(juz: Int, surahs: [Surah])] {
        var groups: [(juz: Int, surahs: [Surah])] = []
        for surah in visible {
            let juz = JuzMap.juz(ofSurah: surah.n)
            if groups.last?.juz == juz {
                groups[groups.count - 1].surahs.append(surah)
            } else {
                groups.append((juz, [surah]))
            }
        }
        return groups
    }

    private func juzHead(_ juz: Int, count: Int, _ theme: Theme) -> some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: [DS.green700, DS.green950],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(DS.amber.opacity(0.55), lineWidth: 1))
                    .rotationEffect(.degrees(45))
                Text("\(juz)").font(store.font(13.5, .bold))
                    .foregroundColor(hexColor(0xFBE3AE))
            }
            .frame(width: 36, height: 36)
            Text(store.tr("الجزء \(juz)")).font(store.font(16, .bold))
                .foregroundColor(theme.ink)
            LinearGradient(colors: [theme.border, .clear],
                           startPoint: .leading, endPoint: .trailing)
                .frame(height: 1)
            Text(store.tr("\(count) سورة")).font(store.font(11.5, .semibold))
                .foregroundColor(theme.ink3)
        }
        .padding(.top, 10)
    }

    private func archBadge(_ surah: Surah, selected: Bool,
                           width: CGFloat = 57, height: CGFloat = 73) -> some View {
        VStack(spacing: 0) {
            Text(store.tr("سورة")).font(store.font(10, .semibold))
                .foregroundColor(hexColor(0xCFE3D6))
            Text("\(surah.n)").font(store.font(21, .bold))
                .foregroundColor(hexColor(0xFBE3AE))
        }
        .frame(width: width, height: height)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 30, bottomLeadingRadius: 16,
                                   bottomTrailingRadius: 16, topTrailingRadius: 30,
                                   style: .continuous)
                .fill(selected
                      ? AnyShapeStyle(Color.white.opacity(0.1))
                      : AnyShapeStyle(LinearGradient(
                            colors: [DS.green700, DS.green950],
                            startPoint: .top, endPoint: .bottom)))
                .overlay(UnevenRoundedRectangle(
                            topLeadingRadius: 30, bottomLeadingRadius: 16,
                            bottomTrailingRadius: 16, topTrailingRadius: 30,
                            style: .continuous)
                    .stroke(DS.amber.opacity(selected ? 0.65 : 0.6), lineWidth: 1))
                .overlay(UnevenRoundedRectangle(
                            topLeadingRadius: 26, bottomLeadingRadius: 13,
                            bottomTrailingRadius: 13, topTrailingRadius: 26,
                            style: .continuous)
                    .stroke(hexColor(0xFBE3AE).opacity(0.38), lineWidth: 1)
                    .padding(4))
        )
    }

    private func progressRing(_ surah: Surah, selected: Bool, _ theme: Theme) -> some View {
        ZStack {
            Circle().stroke(selected ? Color.white.opacity(0.22) : theme.surface2,
                            lineWidth: 4)
            Circle().trim(from: 0, to: max(progress(surah), 0.001))
                .stroke(DS.amber, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((progress(surah) * 100).rounded()))٪")
                .font(store.font(10.5, .bold))
                .foregroundColor(selected ? .white : theme.ink)
        }
        .frame(width: 42, height: 42)
    }

    private func metaLine(_ surah: Surah, selected: Bool, _ theme: Theme) -> some View {
        HStack(spacing: 6) {
            Circle().fill(surah.type == "Meccan" ? DS.green600 : DS.amber)
                .frame(width: 7, height: 7)
            Text("\(surah.ayahs.count) \(store.tr("آية")) · \(typeName(surah)) · \(store.tr("الجزء \(JuzMap.juz(ofSurah: surah.n))"))")
                .font(store.font(12.5, .medium))
                .foregroundColor(selected ? hexColor(0xCFE3D6) : theme.ink2)
                .lineLimit(1)
        }
    }

    private func indexCard(_ surah: Surah, _ theme: Theme) -> some View {
        let selected = surah.n == selectedSurah
        return ZStack(alignment: .trailing) {
            Text("\(surah.n)")
                .font(.system(size: 96, weight: .bold, design: .serif))
                .foregroundColor(selected ? Color.white.opacity(0.08)
                                 : (theme.dark ? DS.amberLight.opacity(0.09)
                                               : DS.green800.opacity(0.055)))
                .padding(.trailing, 52)
                .allowsHitTesting(false)
            HStack(spacing: 15) {
                archBadge(surah, selected: selected)
                Button { open(surah) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 9) {
                            Text(surah.name)
                                .font(store.ayahFont(28))
                                .foregroundColor(selected ? .white : theme.ink)
                                .lineLimit(1).minimumScaleFactor(0.75)
                            if selected {
                                Text(store.tr("الآن"))
                                    .font(store.font(10.5, .bold))
                                    .foregroundColor(hexColor(0x2A1C05))
                                    .padding(.horizontal, 10).padding(.vertical, 3)
                                    .background(Capsule().fill(DS.amber))
                            }
                        }
                        if store.showSurahTransliteration {
                            Text(SurahNames.localized(surah, lang: store.lang == "ar" ? "en" : store.lang))
                                .font(store.font(11.5))
                                .foregroundColor(selected ? hexColor(0xB9D2C2) : theme.ink3)
                                .lineLimit(1)
                        }
                        metaLine(surah, selected: selected, theme)
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                VStack(spacing: 9) {
                    favButton(surah, theme)
                    progressRing(surah, selected: selected, theme)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 15)
        }
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(selected
                  ? AnyShapeStyle(LinearGradient(colors: [DS.green800, DS.green950],
                                                 startPoint: .topLeading,
                                                 endPoint: .bottomTrailing))
                  : AnyShapeStyle(theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(selected ? Color.clear : theme.border, lineWidth: 1.5))
            .shadow(color: selected ? DS.green950.opacity(0.34)
                                    : Color.black.opacity(theme.dark ? 0.25 : 0.05),
                    radius: selected ? 17 : 10, y: selected ? 8 : 4))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func surahCard(_ surah: Surah, _ theme: Theme) -> some View {
        let selected = surah.n == selectedSurah
        return ZStack(alignment: .bottom) {
            VStack(spacing: 9) {
                archBadge(surah, selected: selected, width: 53, height: 67)
                Button { open(surah) } label: {
                    VStack(spacing: 2) {
                        Text(surah.name)
                            .font(store.ayahFont(24))
                            .foregroundColor(selected ? .white : theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.75)
                        if store.showSurahTransliteration {
                            Text(SurahNames.localized(surah, lang: store.lang == "ar" ? "en" : store.lang))
                                .font(store.font(11.5))
                                .foregroundColor(selected ? hexColor(0xB9D2C2) : theme.ink3)
                                .lineLimit(1)
                        }
                        metaLine(surah, selected: selected, theme)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12).padding(.top, 19).padding(.bottom, 17)
            .frame(maxWidth: .infinity)
            VStack {
                HStack {
                    Spacer()
                    favButton(surah, theme)
                }
                Spacer()
            }
            .padding(10)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(selected ? Color.white.opacity(0.22) : theme.surface2)
                    Rectangle()
                        .fill(LinearGradient(colors: [DS.amberLight, DS.green600],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * progress(surah))
                }
            }
            .frame(height: 4)
        }
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(selected
                  ? AnyShapeStyle(LinearGradient(colors: [DS.green800, DS.green950],
                                                 startPoint: .topLeading,
                                                 endPoint: .bottomTrailing))
                  : AnyShapeStyle(theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(selected ? Color.clear : theme.border, lineWidth: 1.5))
            .shadow(color: Color.black.opacity(theme.dark ? 0.25 : 0.05),
                    radius: 10, y: 4))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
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
