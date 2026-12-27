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
    @StateObject private var quran = QuranStore()
    @State private var search = ""

    var filtered: [Surah] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return quran.surahs }
        return quran.surahs.filter {
            $0.name.contains(query) || $0.en.lowercased().contains(query.lowercased())
                || String($0.n) == query
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    continueCard.cardMotion(0)
                    if quran.surahs.isEmpty {
                        VStack(spacing: 10) {
                            ProgressView()
                            Text("جارٍ تحميل المصحف…").font(store.font(15)).foregroundColor(.secondary)
                        }
                        .padding(.top, 60)
                    } else {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, surah in
                            NavigationLink { SurahReader(surah: surah).hideFajrBar() } label: {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Image(systemName: "diamond")
                                            .font(.system(size: 46))
                                            .foregroundColor(store.palette.accent)
                                        Text("\(surah.n)").font(store.font(14, .bold))
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("سورة \(surah.name)")
                                            .font(store.ayahFont(21)).foregroundColor(.primary)
                                        Text("\(surah.en) • \(surah.type == "Meccan" ? "مكية" : "مدنية") • \(surah.ayahs.count) آية")
                                            .font(store.font(13)).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if surah.n == store.bookmarkSurah {
                                        Image(systemName: "bookmark.fill")
                                            .foregroundColor(store.palette.accent)
                                    }
                                    Image(systemName: "chevron.left").foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressStyle())
                            .fajrCard(store)
                            .cardMotion(min(index, 8))
                        }
                        if filtered.isEmpty {
                            Text("لا توجد سورة مطابقة لبحثك")
                                .font(store.font(15)).foregroundColor(.secondary)
                                .padding(.top, 40)
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 104)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(store.t("mushaf"))
            .searchable(text: $search, prompt: "ابحث باسم السورة أو رقمها")
            .onAppear { quran.load() }
        }
    }

    private var continueCard: some View {
        Group {
            if let surah = quran.surahs.first(where: { $0.n == store.bookmarkSurah }) {
                NavigationLink { SurahReader(surah: surah, startAyah: store.bookmarkAyah).hideFajrBar() } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 26)).foregroundColor(.white)
                            .frame(width: 54, height: 54)
                            .background(RoundedRectangle(cornerRadius: 18).fill(store.palette.accent))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("أكمل القراءة").font(store.font(17, .bold)).foregroundColor(.primary)
                            Text("سورة \(surah.name) • الآية \(store.bookmarkAyah)")
                                .font(store.font(14)).foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.left").foregroundColor(.secondary)
                    }
                    .padding(16).contentShape(Rectangle())
                }
                .buttonStyle(PressStyle()).fajrCard(store)
            } else {
                HStack(spacing: 14) {
                    Image(systemName: "book.fill")
                        .font(.system(size: 26)).foregroundColor(.white)
                        .frame(width: 54, height: 54)
                        .background(RoundedRectangle(cornerRadius: 18).fill(store.palette.accent))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("المصحف كاملًا").font(store.font(17, .bold))
                        Text("١١٤ سورة • ٦٢٣٦ آية").font(store.font(14)).foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(16).fajrCard(store)
            }
        }
    }
}

struct SurahReader: View {
    @EnvironmentObject var store: Store
    let surah: Surah
    var startAyah: Int = 1
    @State private var fontSize = 26.0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 18) {
                    if surah.n != 1 && surah.n != 9 {
                        Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                            .font(store.ayahFont(28))
                            .multilineTextAlignment(.center)
                            .padding(.top, 8)
                    }
                    ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { index, ayah in
                        Button {
                            store.bookmarkSurah = surah.n
                            store.bookmarkAyah = index + 1
                            store.haptic()
                            store.showToast("حُفظ موضعك: سورة \(surah.name) الآية \(index + 1)")
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Text(ayah)
                                    .font(store.ayahFont(CGFloat(fontSize)))
                                    .lineSpacing(CGFloat(store.lineSpacing) + 8)
                                    .multilineTextAlignment(.leading)
                                    .foregroundColor(.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                ZStack {
                                    Image(systemName: "diamond")
                                        .font(.system(size: 40))
                                        .foregroundColor(store.palette.accent)
                                    Text("\(index + 1)").font(store.font(12, .bold))
                                }
                            }
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                                .fill(store.bookmarkSurah == surah.n && store.bookmarkAyah == index + 1
                                      ? store.palette.accent.opacity(0.14)
                                      : Color(uiColor: .secondarySystemGroupedBackground)))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                        .id(index + 1)
                    }
                    Text("اضغط أي آية لحفظ موضع القراءة")
                        .font(store.font(13)).foregroundColor(.secondary)
                        .padding(.bottom, 20)
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("سورة \(surah.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("تكبير الخط", systemImage: "textformat.size.larger") {
                            fontSize = min(fontSize + 3, 44)
                        }
                        Button("تصغير الخط", systemImage: "textformat.size.smaller") {
                            fontSize = max(fontSize - 3, 18)
                        }
                        Button("حفظ أول السورة", systemImage: "bookmark") {
                            store.bookmarkSurah = surah.n
                            store.bookmarkAyah = 1
                            store.showToast("حُفظ موضعك في سورة \(surah.name)")
                        }
                    } label: {
                        Image(systemName: "textformat.size")
                    }
                }
            }
            .onAppear {
                if startAyah > 1 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        withAnimation { proxy.scrollTo(startAyah, anchor: .top) }
                    }
                }
            }
        }
    }
}
