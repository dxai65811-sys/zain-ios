import SwiftUI

struct Surah: Decodable, Identifiable {
    let n: Int
    let name: String
    let en: String
    let type: String
    let ayahs: [String]
    var id: Int { n }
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
    @State private var fontSize = 26.0

    private var filtered: [Surah] {
        var list = quran.surahs
        switch chip {
        case "fav": list = list.filter { store.isFavSurah($0.n) }
        case "short": list = list.filter { $0.ayahs.count <= 20 }
        case "juz15": list = list.filter { $0.n == 17 || $0.n == 18 }
        default: break
        }
        let query = search.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            list = list.filter {
                normalizedArabic($0.name).contains(normalizedArabic(query))
                    || $0.en.lowercased().contains(query.lowercased())
                    || String($0.n) == query
            }
        }
        return list
    }
    private var visible: [Surah] {
        expanded || !search.isEmpty || chip != "all" ? filtered : Array(filtered.prefix(8))
    }
    private var readerSurah: Surah? { quran.surahs.first { $0.n == selectedSurah } }

    var body: some View {
        let theme = Theme(scheme: scheme)
        ScreenScroll {
            continueHero.cardMotion(0)
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("ابحث في المصحف"), badge: store.tr("١١٤ سورة"))
                searchField(theme)
                ChipRow(options: [("all", store.tr("كل السور")), ("fav", store.tr("المفضلة")),
                                  ("short", store.tr("قصار السور")), ("juz15", store.tr("الجزء ١٥")),
                                  ("last", store.tr("آخر قراءة"))],
                        selection: $chip)
                surahList(theme)
            }.cardMotion(1)
            if let surah = readerSurah {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(title: store.tr("القراءة"), badge: store.tr("سورة \(surah.name)"))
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
                Text(store.tr("سورة " + (QuranNames.names[safe: store.bookmarkSurah - 1] ?? "الكهف") + " · الآية \(store.bookmarkAyah)"))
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

    private func surahList(_ theme: Theme) -> some View {
        VStack(spacing: 0) {
            if quran.surahs.isEmpty {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(store.tr("جارٍ تحميل المصحف…")).font(store.font(15)).foregroundColor(theme.ink2)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else if visible.isEmpty {
                Text(chip == "fav" ? store.tr("لا سور مفضلة بعد — اضغط نجمة أي سورة")
                     : store.tr("لا توجد سورة مطابقة لبحثك"))
                    .font(store.font(15)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else {
                ForEach(Array(visible.enumerated()), id: \.element.id) { index, surah in
                    HStack(spacing: 12) {
                        DiamondNumber(number: surah.n, filled: surah.n == selectedSurah)
                        Button {
                            selectedSurah = surah.n
                            selectedAyah = 1
                            store.haptic()
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.tr("سورة \(surah.name)"))
                                    .font(store.ayahFont(20)).foregroundColor(theme.ink)
                                Text(store.tr("\(surah.ayahs.count) آية · " + (surah.type == "Meccan" ? "مكية" : "مدنية")))
                                    .font(store.font(13)).foregroundColor(theme.ink2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button { store.toggleFavSurah(surah.n); store.haptic() } label: {
                            Image(systemName: store.isFavSurah(surah.n) ? "star.fill" : "star")
                                .foregroundColor(store.isFavSurah(surah.n) ? DS.amber : theme.ink3)
                                .frame(width: 36, height: 36)
                        }
                        .buttonStyle(PressStyle())
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13)).foregroundColor(theme.ink3)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    if index < visible.count - 1 {
                        Divider().background(theme.border).padding(.leading, 72)
                    }
                }
                if !expanded && search.isEmpty && chip == "all" && filtered.count > 8 {
                    Divider().background(theme.border)
                    Button {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
                            expanded = true
                        }
                    } label: {
                        Text(store.tr("عرض كل السور الـ١١٤"))
                            .font(store.font(15, .bold)).foregroundColor(DS.green700)
                            .frame(maxWidth: .infinity).padding(.vertical, 15)
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .dsCard(theme, radius: 28)
    }

    private func reader(_ surah: Surah, _ theme: Theme) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(store.tr("سورة \(surah.name)")).font(store.ayahFont(27)).foregroundColor(theme.ink)
                Text(store.tr((surah.type == "Meccan" ? "مكية" : "مدنية") + " · \(surah.ayahs.count) آية"))
                    .font(store.font(13)).foregroundColor(theme.ink2)
            }
            if surah.n != 1 && surah.n != 9 {
                Text(store.tr("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"))
                    .font(store.ayahFont(24)).foregroundColor(DS.green700)
                    .multilineTextAlignment(.center)
            }
            LazyVStack(spacing: 10) {
                ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { index, ayah in
                    Button {
                        selectedAyah = index + 1
                        store.bookmarkSurah = surah.n
                        store.bookmarkAyah = index + 1
                        store.selectedAyahText = ayah
                        store.selectedAyahSource = store.tr("سورة \(surah.name) · الآية \(index + 1)")
                        store.haptic()
                        store.showToast(store.tr("حُدّدت الآية \(index + 1) من سورة \(surah.name) للفيديو"))
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Text(ayah)
                                .font(store.ayahFont(CGFloat(fontSize)))
                                .lineSpacing(CGFloat(store.lineSpacing) + 8)
                                .multilineTextAlignment(.leading)
                                .foregroundColor(theme.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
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
            }
            HStack(spacing: 10) {
                toolButton(store.tr("تصغير الخط"), "textformat.size.smaller", theme) {
                    fontSize = max(fontSize - 2, 19)
                }
                toolButton(store.tr("تكبير الخط"), "textformat.size.larger", theme) {
                    fontSize = min(fontSize + 2, 38)
                }
                toolButton(store.tr("حفظ موضعي"), "bookmark.fill", theme) {
                    let oldSurah = store.bookmarkSurah
                    let oldAyah = store.bookmarkAyah
                    store.bookmarkSurah = surah.n
                    store.bookmarkAyah = selectedAyah
                    store.showToast(store.tr("حُفظ موضعك: سورة \(surah.name) الآية \(selectedAyah)")) {
                        store.bookmarkSurah = oldSurah
                        store.bookmarkAyah = oldAyah
                    }
                }
            }
            FajrButton(title: store.tr("فيديو من الآية المحددة"), icon: "video.fill") {
                if let ayah = surah.ayahs[safe: selectedAyah - 1] {
                    store.selectedAyahText = ayah
                    store.selectedAyahSource = store.tr("سورة \(surah.name) · الآية \(selectedAyah)")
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
