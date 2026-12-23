
import SwiftUI

struct Surah: Codable, Identifiable, Hashable {
    let n: Int; let name: String; let en: String; let type: String; let ayahs: [String]
    var id: Int { n }
    var typeAr: String { type == "Meccan" ? "مكية" : "مدنية" }
}

final class QuranStore: ObservableObject {
    @Published var surahs: [Surah] = []
    init() {
        if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Surah].self, from: data) {
            surahs = decoded
        }
    }
}

let emerald = Color(red: 0.05, green: 0.42, blue: 0.34)
let gold = Color(red: 0.78, green: 0.62, blue: 0.25)
let ivory = Color(red: 0.98, green: 0.96, blue: 0.90)

struct ContentView: View {
    @StateObject private var store = QuranStore()
    var body: some View {
        TabView {
            MushafView().tabItem { Label("المصحف", systemImage: "book.closed.fill") }
            AdhkarView().tabItem { Label("الأذكار", systemImage: "sparkles") }
            PrayerView().tabItem { Label("المواقيت", systemImage: "clock.fill") }
            SettingsView().tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .tint(emerald)
        .environmentObject(store)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct MushafView: View {
    @EnvironmentObject var store: QuranStore
    @State private var query = ""
    @AppStorage("lastSurah") private var lastSurah = 1
    @AppStorage("bookmarks") private var bookmarksRaw = ""
    var bookmarks: Set<Int> { Set(bookmarksRaw.split(separator: ",").compactMap { Int($0) }) }
    var filtered: [Surah] {
        if query.isEmpty { return store.surahs }
        return store.surahs.filter { $0.name.contains(query) || $0.en.lowercased().contains(query.lowercased()) || String($0.n) == query }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if let last = store.surahs.first(where: { $0.n == lastSurah }) {
                        NavigationLink(value: last) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("أكمل القراءة").font(.caption).foregroundStyle(.white.opacity(0.8))
                                    Text("سورة \(last.name)").font(.title3.bold()).foregroundStyle(.white)
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill").font(.largeTitle).foregroundStyle(gold)
                            }
                            .padding().background(emerald).clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                    }
                    ForEach(filtered) { surah in
                        NavigationLink(value: surah) {
                            HStack(spacing: 12) {
                                Text("\(surah.n)").font(.subheadline.bold()).foregroundStyle(emerald)
                                    .frame(width: 42, height: 42)
                                    .background(gold.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 12))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("سورة \(surah.name)").font(.headline).foregroundStyle(.primary)
                                    Text("\(surah.ayahs.count) آية • \(surah.typeAr)").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if bookmarks.contains(surah.n) {
                                    Image(systemName: "bookmark.fill").foregroundStyle(gold)
                                }
                                Image(systemName: "chevron.left").font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(12).background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    if filtered.isEmpty { Text("لا توجد نتائج").foregroundStyle(.secondary).padding() }
                }.padding()
            }
            .background(ivory.opacity(0.5))
            .navigationTitle("سكينة")
            .searchable(text: $query, prompt: "ابحث عن سورة")
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0) }
        }
    }
}

struct ReaderView: View {
    let surah: Surah
    @AppStorage("fontSize") private var fontSize = 26.0
    @AppStorage("lastSurah") private var lastSurah = 1
    @AppStorage("bookmarks") private var bookmarksRaw = ""
    var isBookmarked: Bool { bookmarksRaw.split(separator: ",").contains("\(surah.n)") }
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("سورة \(surah.name)").font(.title.bold()).foregroundStyle(emerald)
                Text("\(surah.ayahs.count) آية • \(surah.typeAr)").font(.caption).foregroundStyle(.secondary)
                ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { idx, ayah in
                    Text("\(ayah) ﴿\(idx + 1)﴾")
                        .font(.system(size: fontSize, design: .serif))
                        .lineSpacing(12).frame(maxWidth: .infinity, alignment: .trailing)
                        .padding().background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }.padding()
        }
        .background(ivory.opacity(0.5))
        .navigationTitle("سورة \(surah.name)").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
                    if set.contains("\(surah.n)") { set.remove("\(surah.n)") } else { set.insert("\(surah.n)") }
                    bookmarksRaw = set.joined(separator: ",")
                } label: { Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark") }
            }
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button("تكبير الخط") { fontSize = min(40, fontSize + 2) }
                    Button("تصغير الخط") { fontSize = max(18, fontSize - 2) }
                } label: { Image(systemName: "textformat.size") }
            }
        }
        .onAppear { lastSurah = surah.n }
    }
}

struct Dhikr: Identifiable { let id = UUID(); let text: String; let target: Int }
struct AdhkarView: View {
    let items = [
        Dhikr(text: "سُبْحَانَ اللَّهِ", target: 33),
        Dhikr(text: "الْحَمْدُ لِلَّهِ", target: 33),
        Dhikr(text: "اللَّهُ أَكْبَرُ", target: 33),
        Dhikr(text: "أَسْتَغْفِرُ اللَّهَ", target: 100),
        Dhikr(text: "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ", target: 100),
        Dhikr(text: "لَا إِلَهَ إِلَّا اللَّهُ", target: 100),
    ]
    @State private var counts: [UUID: Int] = [:]
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(items) { item in
                        let count = counts[item.id] ?? 0
                        Button {
                            counts[item.id] = count >= item.target ? 0 : count + 1
                        } label: {
                            VStack(spacing: 8) {
                                Text(item.text).font(.title3.bold()).foregroundStyle(.primary)
                                ProgressView(value: Double(count), total: Double(item.target)).tint(gold)
                                Text("\(count) / \(item.target)").font(.caption).foregroundStyle(.secondary)
                            }.padding().frame(maxWidth: .infinity)
                            .background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                }.padding()
            }.background(ivory.opacity(0.5)).navigationTitle("الأذكار")
        }
    }
}

struct PrayerView: View {
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("lat") private var lat = 30.0444
    @AppStorage("lon") private var lon = 31.2357
    var body: some View {
        let calc = PrayerCalculator(latitude: lat, longitude: lon, method: .egyptian, madhab: .standard)
        let today = calc.times(on: Date())
        let next = calc.nextAndPrevious(at: Date()).next
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 6) {
                        Text("الصلاة القادمة").font(.caption).foregroundStyle(.white.opacity(0.8))
                        Text(next.0.name).font(.largeTitle.bold()).foregroundStyle(.white)
                        Text(timeString(next.1)).font(.title3).foregroundStyle(gold)
                        Text(cityName).font(.caption).foregroundStyle(.white.opacity(0.8))
                    }.padding(24).frame(maxWidth: .infinity).background(emerald).clipShape(RoundedRectangle(cornerRadius: 24))
                    ForEach(today.ordered, id: \.prayer) { entry in
                        HStack {
                            Text(entry.prayer.name).font(.headline)
                            Spacer()
                            Text(timeString(entry.time)).font(.headline).foregroundStyle(entry.prayer == next.0 ? gold : .primary)
                        }.padding().background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }.padding()
            }.background(ivory.opacity(0.5)).navigationTitle("مواقيت الصلاة")
        }
    }
    func timeString(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar_EG"); f.timeStyle = .short; return f.string(from: date)
    }
}

struct SettingsView: View {
    @AppStorage("fontSize") private var fontSize = 26.0
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("lat") private var lat = 30.0444
    @AppStorage("lon") private var lon = 31.2357
    let cities: [(String, Double, Double)] = [
        ("القاهرة", 30.0444, 31.2357), ("الإسكندرية", 31.2001, 29.9187),
        ("الجيزة", 30.0131, 31.2089), ("المنصورة", 31.0409, 31.3785),
        ("أسيوط", 27.1809, 31.1837), ("أسوان", 24.0889, 32.8998),
        ("مكة المكرمة", 21.3891, 39.8579), ("المدينة المنورة", 24.5247, 39.5692),
        ("الرياض", 24.7136, 46.6753), ("دبي", 25.2048, 55.2708),
    ]
    var body: some View {
        NavigationStack {
            Form {
                Section("القراءة") {
                    VStack(alignment: .leading) {
                        Text("حجم خط المصحف: \(Int(fontSize))")
                        Slider(value: $fontSize, in: 18...40, step: 1).tint(emerald)
                    }
                }
                Section("المدينة لمواقيت الصلاة") {
                    Picker("المدينة", selection: $cityName) {
                        ForEach(cities, id: \.0) { Text($0.0).tag($0.0) }
                    }
                    .onChange(of: cityName) { _, new in
                        if let c = cities.first(where: { $0.0 == new }) { lat = c.1; lon = c.2 }
                    }
                }
                Section("حول") {
                    Text("سكينة — مصحف وأذكار ومواقيت صلاة").font(.headline)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام").foregroundStyle(.secondary)
                    Text("الإصدار 2.0").foregroundStyle(.secondary)
                }
            }.navigationTitle("الإعدادات")
        }
    }
}
