import SwiftUI
import UIKit
import CoreLocation
import UserNotifications
import AuthenticationServices

// MARK: - بيانات القرآن

struct Surah: Codable, Identifiable, Hashable {
    let n: Int; let name: String; let en: String; let type: String; let ayahs: [String]
    var id: Int { n }
    var typeAr: String { type == "Meccan" ? "مكية" : "مدنية" }
    /// الآيات بعد فصل البسملة عن الآية الأولى (عدا الفاتحة والتوبة).
    var displayAyahs: [String] {
        guard n != 1, n != 9, let first = ayahs.first else { return ayahs }
        let basmala = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        if first.hasPrefix(basmala) {
            let rest = String(first.dropFirst(basmala.count)).trimmingCharacters(in: .whitespaces)
            if !rest.isEmpty { return [rest] + Array(ayahs.dropFirst()) }
        }
        return ayahs
    }
    var showsBasmala: Bool { n != 1 && n != 9 }
}

func normalizeArabic(_ s: String) -> String {
    var out = ""
    for scalar in s.unicodeScalars {
        let v = scalar.value
        if (0x064B...0x065F).contains(v) || v == 0x0670 || (0x06D6...0x06ED).contains(v) || v == 0x0640 { continue }
        switch scalar {
        case "أ", "إ", "آ", "ٱ": out += "ا"
        case "ة": out += "ه"
        case "ى": out += "ي"
        case "ؤ": out += "و"
        case "ئ": out += "ي"
        default: out.unicodeScalars.append(scalar)
        }
    }
    return out.lowercased()
}

struct AyahHit: Identifiable, Hashable {
    let surah: Surah; let ayahIndex: Int; let text: String
    var id: String { "\(surah.n)-\(ayahIndex)" }
}

final class QuranStore: ObservableObject {
    @Published var surahs: [Surah] = []
    @Published var loadFailed = false
    @Published var loading = true
    init() {
        DispatchQueue.global(qos: .userInitiated).async {
            var decoded: [Surah]? = nil
            if let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
               let data = try? Data(contentsOf: url) {
                decoded = try? JSONDecoder().decode([Surah].self, from: data)
            }
            DispatchQueue.main.async {
                self.loading = false
                if let decoded, decoded.count == 114 { self.surahs = decoded }
                else { self.loadFailed = true }
            }
        }
    }
}

// MARK: - المدن والمواقيت

struct SakinaCity: Identifiable, Hashable {
    let name: String; let lat: Double; let lon: Double; let tz: String; let method: String
    var id: String { name }
    static let all: [SakinaCity] = [
        SakinaCity(name: "القاهرة", lat: 30.0444, lon: 31.2357, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الجيزة", lat: 30.0131, lon: 31.2089, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الإسكندرية", lat: 31.2001, lon: 29.9187, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "المنصورة", lat: 31.0409, lon: 31.3785, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "طنطا", lat: 30.7865, lon: 31.0004, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسيوط", lat: 27.1809, lon: 31.1837, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "الأقصر", lat: 25.6872, lon: 32.6396, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "أسوان", lat: 24.0889, lon: 32.8998, tz: "Africa/Cairo", method: "egyptian"),
        SakinaCity(name: "مكة المكرمة", lat: 21.4225, lon: 39.8262, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "المدينة المنورة", lat: 24.4672, lon: 39.6111, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "الرياض", lat: 24.7136, lon: 46.6753, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "جدة", lat: 21.4858, lon: 39.1925, tz: "Asia/Riyadh", method: "ummAlQura"),
        SakinaCity(name: "دبي", lat: 25.2048, lon: 55.2708, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "أبوظبي", lat: 24.4539, lon: 54.3773, tz: "Asia/Dubai", method: "dubai"),
        SakinaCity(name: "الكويت", lat: 29.3759, lon: 47.9774, tz: "Asia/Kuwait", method: "kuwait"),
        SakinaCity(name: "الدوحة", lat: 25.2854, lon: 51.5310, tz: "Asia/Qatar", method: "qatar"),
        SakinaCity(name: "عمّان", lat: 31.9454, lon: 35.9284, tz: "Asia/Amman", method: "muslimWorldLeague"),
        SakinaCity(name: "القدس", lat: 31.7683, lon: 35.2137, tz: "Asia/Jerusalem", method: "muslimWorldLeague"),
    ]
    static func named(_ name: String) -> SakinaCity { all.first(where: { $0.name == name }) ?? all[0] }
}

enum SakinaTheme {
    static let emerald = Color(red: 0.05, green: 0.42, blue: 0.34)
    static let gold = Color(red: 0.78, green: 0.62, blue: 0.25)
    static func bg(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.04, green: 0.07, blue: 0.06) : Color(red: 0.98, green: 0.96, blue: 0.90)
    }
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.09, green: 0.13, blue: 0.11) : Color.white
    }
}

func haptic(_ enabled: Bool) {
    if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}

// MARK: - اللغات
enum L10n {
    static var lang: String { UserDefaults.standard.string(forKey: "language") ?? "ar" }
    static let table: [String:[String:String]] = [
        "prayerTimes":["ar":"المواقيت","en":"Prayer Times","tr":"Namaz Vakitleri","fr":"Horaires de prière","ur":"نماز کے اوقات","id":"Jadwal Salat","ms":"Waktu Solat"],
        "mushaf":["ar":"المصحف","en":"Quran","tr":"Kur'an","fr":"Coran","ur":"قرآن","id":"Al-Qur'an","ms":"Al-Quran"],
        "adhkar":["ar":"الأذكار","en":"Adhkar","tr":"Zikirler","fr":"Invocations","ur":"اذکار","id":"Zikir","ms":"Zikir"],
        "settings":["ar":"الإعدادات","en":"Settings","tr":"Ayarlar","fr":"Réglages","ur":"ترتیبات","id":"Pengaturan","ms":"Tetapan"],
        "nextPrayer":["ar":"الصلاة القادمة","en":"Next Prayer","tr":"Sonraki Namaz","fr":"Prochaine prière","ur":"اگلی نماز","id":"Salat Berikutnya","ms":"Solat Seterusnya"],
        "appearance":["ar":"المظهر","en":"Appearance","tr":"Görünüm","fr":"Apparence","ur":"ظاہری شکل","id":"Tampilan","ms":"Penampilan"],
        "language":["ar":"اللغة","en":"Language","tr":"Dil","fr":"Langue","ur":"زبان","id":"Bahasa","ms":"Bahasa"],
        "fonts":["ar":"الخطوط","en":"Fonts","tr":"Yazı Tipleri","fr":"Polices","ur":"فونٹس","id":"Font","ms":"Fon"],
        "storage":["ar":"التخزين","en":"Storage","tr":"Depolama","fr":"Stockage","ur":"اسٹوریج","id":"Penyimpanan","ms":"Storan"],
        "about":["ar":"حول","en":"About","tr":"Hakkında","fr":"À propos","ur":"بارے میں","id":"Tentang","ms":"Perihal"],
    ]
    static func t(_ key:String)->String{ table[key]?[lang] ?? table[key]?["ar"] ?? key }
    static var isRTL: Bool { lang=="ar" || lang=="ur" }
}

// MARK: - الجذر

struct ContentView: View {
    @StateObject private var store = QuranStore()
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("language") private var language = "ar"
    @State private var showIntro = true
    var body: some View {
        ZStack {
            TabView {
                PrayerView().tabItem { Label(L10n.t("prayerTimes"), systemImage: "clock.fill") }
                MushafView().tabItem { Label(L10n.t("mushaf"), systemImage: "book.closed.fill") }
                AdhkarView().tabItem { Label(L10n.t("adhkar"), systemImage: "sparkles") }
                SettingsView().tabItem { Label(L10n.t("settings"), systemImage: "gearshape.fill") }
            }
            .tint(SakinaTheme.emerald)
            if showIntro {
                IntroView { withAnimation { showIntro = false } }
                    .transition(.opacity)
            }
        }
        .environmentObject(store)
        .environment(\.layoutDirection, (language=="ar"||language=="ur") ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
    }
}

struct IntroView: View {
    let done: () -> Void
    @State private var finished = false
    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.10, blue: 0.08).ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "moon.stars.fill").font(.system(size: 64)).foregroundStyle(SakinaTheme.gold)
                Text("سكينة").font(.system(size: 44, weight: .bold, design: .serif)).foregroundStyle(.white)
                Text("مصحف وأذكار ومواقيت صلاة").foregroundStyle(.white.opacity(0.75))
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.caption).foregroundStyle(SakinaTheme.gold)
            }
        }
        .onTapGesture { finish() }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { finish() } }
    }
    func finish() { if !finished { finished = true; done() } }
}

// MARK: - المواقيت

struct PrayerView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @State private var now = Date()
    private let tick = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var city: SakinaCity { SakinaCity.named(cityName) }
    var calc: PrayerCalculator {
        var c = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                 method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                 madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        c.timeZone = TimeZone(identifier: city.tz) ?? .current
        return c
    }
    /// الصلاة القادمة من الصلوات الخمس فقط (الشروق ليس صلاة).
    func nextPrayer(at date: Date) -> (Prayer, Date) {
        let today = calc.times(on: date)
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > date {
            return (entry.prayer, entry.time)
        }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date
        return (.fajr, calc.times(on: tomorrow).time(for: .fajr))
    }
    static let hijriFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "ar")
        f.dateFormat = "EEEE، d MMMM yyyy"
        return f
    }()
    static let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar_EG"); f.timeStyle = .short; return f
    }()
    func timeString(_ date: Date) -> String {
        let f = Self.timeFormatter
        f.timeZone = TimeZone(identifier: city.tz)
        return f.string(from: date)
    }

    var body: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 6) {
                        Text(Self.hijriFormatter.string(from: now) + " هـ")
                            .font(.caption).foregroundStyle(.white.opacity(0.85))
                        Text(L10n.t("nextPrayer")).font(.caption).foregroundStyle(.white.opacity(0.8))
                        Text(next.0.name).font(.largeTitle.bold()).foregroundStyle(.white)
                        Text(timeString(next.1)).font(.title3).foregroundStyle(SakinaTheme.gold)
                        CountdownView(target: next.1)
                        Text(city.name).font(.caption).foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(24).frame(maxWidth: .infinity)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 24))

                    ForEach(today.ordered, id: \.prayer) { entry in
                        HStack {
                            Image(systemName: entry.prayer.systemImage)
                                .foregroundStyle(entry.prayer == next.0 ? SakinaTheme.gold : SakinaTheme.emerald)
                            Text(entry.prayer.name).font(.headline)
                            if entry.prayer == .sunrise {
                                Text("(علامة وقت)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(timeString(entry.time)).font(.headline)
                                .foregroundStyle(entry.prayer == next.0 ? SakinaTheme.gold : .primary)
                        }
                        .padding().background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    QiblaView(calc: calc, cityName: city.name)
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("مواقيت الصلاة")
            .onReceive(tick) { now = $0 }
        }
    }
}

struct CountdownView: View {
    let target: Date
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, Int(target.timeIntervalSince(context.date)))
            Text("متبقي \(remaining / 3600):\(String(format: "%02d", (remaining % 3600) / 60)):\(String(format: "%02d", remaining % 60))")
                .font(.headline.monospacedDigit()).foregroundStyle(.white)
        }
    }
}

// MARK: - القبلة

final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double? = nil
    private let manager = CLLocationManager()
    override init() {
        super.init()
        manager.delegate = self
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        if let old = heading, abs(old - value) < 1 { return }
        heading = value
    }
}

struct QiblaView: View {
    let calc: PrayerCalculator
    let cityName: String
    @Environment(\.colorScheme) private var scheme
    @StateObject private var headingManager = HeadingManager()
    var body: some View {
        VStack(spacing: 10) {
            Text("اتجاه القبلة من \(cityName)").font(.headline)
            ZStack {
                Circle().stroke(SakinaTheme.gold.opacity(0.4), lineWidth: 2).frame(width: 150, height: 150)
                Image(systemName: "location.north.fill")
                    .font(.system(size: 44)).foregroundStyle(SakinaTheme.emerald)
                    .rotationEffect(.degrees(calc.qiblaBearing - (headingManager.heading ?? 0)))
                Text("ش").font(.caption.bold()).offset(y: -62)
            }
            Text("\(Int(calc.qiblaBearing.rounded()))° من الشمال • المسافة إلى الكعبة \(Int(calc.distanceToKaabaKm.rounded())) كم")
                .font(.caption).foregroundStyle(.secondary)
            if headingManager.heading == nil {
                Text("حرّك الهاتف لمعايرة البوصلة").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - المصحف

struct MushafView: View {
    @EnvironmentObject var store: QuranStore
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""

    var filtered: [Surah] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        if q.isEmpty { return store.surahs }
        return store.surahs.filter {
            normalizeArabic($0.name).contains(q) || $0.en.lowercased().contains(q) || String($0.n) == q
        }
    }
    var ayahHits: [AyahHit] {
        let q = normalizeArabic(query.trimmingCharacters(in: .whitespaces))
        guard q.count >= 3 else { return [] }
        var hits: [AyahHit] = []
        for surah in store.surahs {
            for (idx, ayah) in surah.displayAyahs.enumerated() where normalizeArabic(ayah).contains(q) {
                hits.append(AyahHit(surah: surah, ayahIndex: idx, text: ayah))
                if hits.count >= 50 { return hits }
            }
        }
        return hits
    }
    var bookmarkHits: [AyahHit] {
        bookmarksRaw.split(separator: ",").compactMap { part in
            let pieces = part.split(separator: ":")
            guard pieces.count == 2, let s = Int(pieces[0]), let a = Int(pieces[1]),
                  let surah = store.surahs.first(where: { $0.n == s }),
                  surah.displayAyahs.indices.contains(a) else { return nil }
            return AyahHit(surah: surah, ayahIndex: a, text: surah.displayAyahs[a])
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if store.loading {
                        ProgressView("جارٍ تحميل المصحف…").padding(.top, 60)
                    } else if store.loadFailed {
                        VStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                            Text("تعذّر تحميل بيانات المصحف").font(.headline)
                        }.padding(.top, 60)
                    } else {
                        if query.isEmpty, lastSurah > 0,
                           let last = store.surahs.first(where: { $0.n == lastSurah }) {
                            NavigationLink(value: AyahHit(surah: last, ayahIndex: lastAyah,
                                                          text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("أكمل القراءة").font(.caption).foregroundStyle(.white.opacity(0.8))
                                        Text("سورة \(last.name) • الآية \(lastAyah + 1)").font(.title3.bold()).foregroundStyle(.white)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill").font(.largeTitle).foregroundStyle(SakinaTheme.gold)
                                }
                                .padding().background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 20))
                            }
                        }
                        if !bookmarkHits.isEmpty && query.isEmpty {
                            NavigationLink {
                                BookmarksView(hits: bookmarkHits)
                            } label: {
                                HStack {
                                    Image(systemName: "bookmark.fill").foregroundStyle(SakinaTheme.gold)
                                    Text("العلامات المرجعية (\(bookmarkHits.count))").font(.headline).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.left").font(.caption).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        ForEach(filtered) { surah in
                            NavigationLink(value: surah) {
                                HStack(spacing: 12) {
                                    Text("\(surah.n)").font(.subheadline.bold()).foregroundStyle(SakinaTheme.emerald)
                                        .frame(width: 42, height: 42)
                                        .background(SakinaTheme.gold.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("سورة \(surah.name)").font(.headline).foregroundStyle(.primary)
                                        Text("\(surah.ayahs.count) آية • \(surah.typeAr)").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.left").font(.caption).foregroundStyle(.secondary)
                                }
                                .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        if !ayahHits.isEmpty {
                            Text("نتائج داخل الآيات").font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                            ForEach(ayahHits) { hit in
                                NavigationLink(value: hit) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("سورة \(hit.surah.name) • الآية \(hit.ayahIndex + 1)")
                                            .font(.caption.bold()).foregroundStyle(SakinaTheme.emerald)
                                        Text(hit.text).font(.body).foregroundStyle(.primary).lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                            }
                        }
                        if filtered.isEmpty && ayahHits.isEmpty {
                            Text("لا توجد نتائج").foregroundStyle(.secondary).padding()
                        }
                    }
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("سكينة")
            .searchable(text: $query, prompt: "ابحث عن سورة أو آية")
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0, startAyah: nil) }
            .navigationDestination(for: AyahHit.self) { ReaderView(surah: $0.surah, startAyah: $0.ayahIndex) }
        }
    }
}

struct BookmarksView: View {
    let hits: [AyahHit]
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(hits) { hit in
                    NavigationLink(value: hit) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("سورة \(hit.surah.name) • الآية \(hit.ayahIndex + 1)")
                                .font(.caption.bold()).foregroundStyle(SakinaTheme.emerald)
                            Text(hit.text).foregroundStyle(.primary).lineLimit(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12).background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
                if hits.isEmpty { Text("لا توجد علامات مرجعية بعد").foregroundStyle(.secondary).padding() }
            }.padding().frame(maxWidth: 700)
        }
        .background(SakinaTheme.bg(scheme))
        .navigationTitle("العلامات المرجعية")
    }
}

struct ReaderView: View {
    let surah: Surah
    let startAyah: Int?
    @Environment(\.colorScheme) private var scheme
    @AppStorage("fontSize") private var fontSize = 26.0
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("ayahBookmarks") private var bookmarksRaw = ""
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("fontFamily") private var fontFamily = "serif"
    @State private var selectedAyah: Int? = nil

    func readerFont(_ size: Double) -> Font {
        switch fontFamily {
        case "geeza": return .custom("GeezaPro", size: size)
        case "damascus": return .custom("Damascus", size: size)
        case "rounded": return .system(size: size, design: .rounded)
        default: return .system(size: size, design: .serif)
        }
    }
    func isBookmarked(_ idx: Int) -> Bool {
        bookmarksRaw.split(separator: ",").contains("\(surah.n):\(idx)")
    }
    func toggleBookmark(_ idx: Int) {
        var set = Set(bookmarksRaw.split(separator: ",").map(String.init))
        let key = "\(surah.n):\(idx)"
        if set.contains(key) { set.remove(key) } else { set.insert(key) }
        bookmarksRaw = set.sorted().joined(separator: ",")
        haptic(hapticsOn)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    VStack(spacing: 6) {
                        Text("سورة \(surah.name)").font(.title.bold()).foregroundStyle(SakinaTheme.emerald)
                        Text("\(surah.ayahs.count) آية • \(surah.typeAr)").font(.caption).foregroundStyle(.secondary)
                        if surah.showsBasmala {
                            Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                                .font(readerFont(fontSize)).padding(.top, 10)
                        }
                    }
                    .padding(.bottom, 14)

                    ForEach(Array(surah.displayAyahs.enumerated()), id: \.offset) { idx, ayah in
                        HStack(alignment: .top, spacing: 8) {
                            Button { toggleBookmark(idx) } label: {
                                Image(systemName: isBookmarked(idx) ? "bookmark.fill" : "bookmark")
                                    .foregroundStyle(isBookmarked(idx) ? SakinaTheme.gold : .secondary)
                            }
                            Text("\(ayah) ﴿\(idx + 1)﴾")
                                .font(readerFont(fontSize))
                                .lineSpacing(12)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .padding(.vertical, 10).padding(.horizontal, 12)
                        .background((selectedAyah == idx || startAyah == idx)
                                    ? SakinaTheme.gold.opacity(0.18) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .id(idx)
                        .onTapGesture {
                            selectedAyah = idx
                            lastSurah = surah.n; lastAyah = idx
                            haptic(hapticsOn)
                        }
                        Divider().opacity(0.4)
                    }
                }
                .padding()
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.gold.opacity(0.5), lineWidth: 1.5))
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("سورة \(surah.name)").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("تكبير الخط") { fontSize = min(40, fontSize + 2) }
                        Button("تصغير الخط") { fontSize = max(18, fontSize - 2) }
                    } label: { Image(systemName: "textformat.size") }
                }
            }
            .onAppear {
                if let startAyah {
                    lastSurah = surah.n; lastAyah = startAyah
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        withAnimation { proxy.scrollTo(startAyah, anchor: .center) }
                    }
                }
            }
        }
    }
}

// MARK: - الأذكار والسبحة

struct DhikrItem: Identifiable {
    let id: String; let text: String; let target: Int
}

struct AdhkarView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("dhikrCounts") private var countsRaw = ""
    @AppStorage("haptics") private var hapticsOn = true
    @State private var category = "morning"
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("salawatCount") private var salawatCount = 0

    var counts: [String: Int] {
        var result: [String: Int] = [:]
        for part in countsRaw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let value = Int(pieces[1]) { result[String(pieces[0])] = value }
        }
        return result
    }
    func setCount(_ id: String, _ value: Int) {
        var dict = counts
        dict[id] = value
        countsRaw = dict.map { "\($0.key):\($0.value)" }.sorted().joined(separator: ",")
    }

    static let morning: [DhikrItem] = [
        DhikrItem(id: "m1", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
        DhikrItem(id: "m2", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", target: 1),
        DhikrItem(id: "m3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
        DhikrItem(id: "m4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
        DhikrItem(id: "m5", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", target: 3),
        DhikrItem(id: "m6", text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", target: 100),
    ]
    static let evening: [DhikrItem] = [
        DhikrItem(id: "e1", text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
        DhikrItem(id: "e2", text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", target: 1),
        DhikrItem(id: "e3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
        DhikrItem(id: "e4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
        DhikrItem(id: "e5", text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", target: 3),
        DhikrItem(id: "e6", text: "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ", target: 10),
    ]
    static let afterPrayer: [DhikrItem] = [
        DhikrItem(id: "p1", text: "أَسْتَغْفِرُ اللَّهَ", target: 3),
        DhikrItem(id: "p2", text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", target: 1),
        DhikrItem(id: "p3", text: "سُبْحَانَ اللَّهِ", target: 33),
        DhikrItem(id: "p4", text: "الْحَمْدُ لِلَّهِ", target: 33),
        DhikrItem(id: "p5", text: "اللَّهُ أَكْبَرُ", target: 33),
        DhikrItem(id: "p6", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", target: 1),
    ]
    var items: [DhikrItem] {
        switch category {
        case "evening": return Self.evening
        case "prayer": return Self.afterPrayer
        default: return Self.morning
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    Picker("القسم", selection: $category) {
                        Text("الصباح").tag("morning")
                        Text("المساء").tag("evening")
                        Text("بعد الصلاة").tag("prayer")
                        Text("السبحة").tag("tasbeeh")
                    }
                    .pickerStyle(.segmented)

                    if salawatOn {
                        Button { salawatCount += 1; haptic(hapticsOn) } label: {
                            VStack(spacing: 6) {
                                Text("الصلاة على النبي ﷺ").font(.headline).foregroundStyle(.primary)
                                Text("اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ").foregroundStyle(.primary)
                                Text("\(salawatCount)").font(.title.bold()).foregroundStyle(SakinaTheme.emerald)
                            }.padding().frame(maxWidth: .infinity)
                            .background(SakinaTheme.gold.opacity(0.15)).clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if category == "tasbeeh" {
                        TasbeehView()
                    } else {
                        ForEach(items) { item in
                            let count = counts[item.id] ?? 0
                            Button {
                                setCount(item.id, count >= item.target ? 0 : count + 1)
                                haptic(hapticsOn)
                            } label: {
                                VStack(spacing: 8) {
                                    Text(item.text).font(.title3.bold()).foregroundStyle(.primary)
                                        .multilineTextAlignment(.center)
                                    ProgressView(value: Double(min(count, item.target)), total: Double(item.target))
                                        .tint(SakinaTheme.gold)
                                    Text(count >= item.target ? "تم ✓ اضغط للتصفير" : "\(count) / \(item.target)")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                .padding().frame(maxWidth: .infinity)
                                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
                            }
                        }
                        Button("تصفير عدّادات هذا القسم") {
                            for item in items { setCount(item.id, 0) }
                        }
                        .foregroundStyle(.red)
                    }
                }
                .padding().frame(maxWidth: 700)
            }
            .background(SakinaTheme.bg(scheme))
            .navigationTitle("الأذكار")
        }
    }
}

struct TasbeehView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("tasbeehCount") private var count = 0
    @AppStorage("tasbeehTarget") private var target = 33
    @AppStorage("tasbeehPhrase") private var phrase = "سُبْحَانَ اللَّهِ"
    @AppStorage("haptics") private var hapticsOn = true
    let phrases = ["سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ", "أَسْتَغْفِرُ اللَّهَ",
                   "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ", "لَا إِلَهَ إِلَّا اللَّهُ"]
    var body: some View {
        VStack(spacing: 18) {
            Picker("الذكر", selection: $phrase) {
                ForEach(phrases, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            Picker("الهدف", selection: $target) {
                Text("33").tag(33); Text("99").tag(99); Text("100").tag(100); Text("500").tag(500)
            }
            .pickerStyle(.segmented)
            Button {
                count += 1
                if count >= target {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                } else { haptic(hapticsOn) }
            } label: {
                ZStack {
                    Circle().stroke(SakinaTheme.gold.opacity(0.35), lineWidth: 10).frame(width: 220, height: 220)
                    Circle().trim(from: 0, to: min(1, Double(count) / Double(max(target, 1))))
                        .stroke(SakinaTheme.emerald, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .frame(width: 220, height: 220).rotationEffect(.degrees(-90))
                    VStack {
                        Text(phrase).font(.headline).foregroundStyle(.primary)
                        Text("\(count)").font(.system(size: 56, weight: .bold)).foregroundStyle(SakinaTheme.emerald)
                        Text("من \(target)").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Button("تصفير") { count = 0 }.foregroundStyle(.red)
        }
        .padding().frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - الإعدادات

struct SettingsView: View {
    @AppStorage("fontSize") private var fontSize = 26.0
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("language") private var language = "ar"
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("notificationsOn") private var notificationsOn = false
    @State private var notificationNote = ""
    @AppStorage("language") private var language = "ar"
    @AppStorage("fontFamily") private var fontFamily = "serif"
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("alarmAdvance") private var alarmAdvance = 0
    @AppStorage("alarmSound") private var alarmSound = true
    @AppStorage("disabledPrayers") private var disabledPrayers = ""
    @AppStorage("appleUserID") private var appleUserID = ""
    @AppStorage("appleName") private var appleName = ""
    @State private var cacheSize = ""
    @State private var docsSize = ""
    @State private var storageNote = ""

    var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return "الإصدار \(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("المظهر") {
                    Picker("الوضع", selection: $appearance) {
                        Text("حسب الجهاز").tag("system")
                        Text("فاتح").tag("light")
                        Text("داكن").tag("dark")
                    }
                    Toggle("الاهتزاز عند العدّ واللمس", isOn: $hapticsOn)
                }
                Section("القراءة") {
                    VStack(alignment: .leading) {
                        Text("حجم خط المصحف: \(Int(fontSize))")
                        Slider(value: $fontSize, in: 18...40, step: 1).tint(SakinaTheme.emerald)
                    }
                }
                Section("مواقيت الصلاة") {
                    Picker("المدينة", selection: $cityName) {
                        ForEach(SakinaCity.all) { Text($0.name).tag($0.name) }
                    }
                    .onChange(of: cityName) { _, new in
                        methodRaw = SakinaCity.named(new).method
                        if notificationsOn { scheduleNotifications() }
                    }
                    Picker("طريقة الحساب", selection: $methodRaw) {
                        ForEach(CalculationMethod.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                    .onChange(of: methodRaw) { _, _ in if notificationsOn { scheduleNotifications() } }
                    Picker("مذهب العصر", selection: $madhabRaw) {
                        ForEach(AsrMadhab.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                    .onChange(of: madhabRaw) { _, _ in if notificationsOn { scheduleNotifications() } }
                    Toggle("تنبيهات الصلاة", isOn: $notificationsOn)
                        .onChange(of: notificationsOn) { _, on in
                            if on { requestAndSchedule() }
                            else {
                                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                                notificationNote = "تم إيقاف التنبيهات"
                            }
                        }
                    if !notificationNote.isEmpty {
                        Text(notificationNote).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section(L10n.t("language")) {
                    Picker(L10n.t("language"), selection: $language) {
                        Text("العربية").tag("ar"); Text("English").tag("en"); Text("Türkçe").tag("tr")
                        Text("Français").tag("fr"); Text("اردو").tag("ur"); Text("Bahasa Indonesia").tag("id"); Text("Bahasa Melayu").tag("ms")
                    }
                    Text("تُترجم واجهة التطبيق الرئيسية، وتبقى آيات القرآن والأذكار بالعربية.").font(.caption).foregroundStyle(.secondary)
                }
                Section(L10n.t("fonts")) {
                    Picker("خط المصحف", selection: $fontFamily) {
                        Text("نسخ كلاسيكي").tag("serif"); Text("جيزة").tag("geeza")
                        Text("دمشق").tag("damascus"); Text("مستدير").tag("rounded")
                    }
                    Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ").font(.title3)
                }
                Section("منبه الصلاة") {
                    Picker("التنبيه قبل الصلاة", selection: $alarmAdvance) {
                        Text("عند الوقت").tag(0); Text("قبل 5 دقائق").tag(5)
                        Text("قبل 10 دقائق").tag(10); Text("قبل 15 دقيقة").tag(15)
                    }.onChange(of: alarmAdvance) { _, _ in if notificationsOn { scheduleNotifications() } }
                    Toggle("صوت التنبيه", isOn: $alarmSound)
                        .onChange(of: alarmSound) { _, _ in if notificationsOn { scheduleNotifications() } }
                    ForEach(Prayer.allCases.filter { $0.isPrayer }) { prayer in
                        Toggle("تنبيه \(prayer.name)", isOn: Binding(
                            get: { !disabledPrayers.split(separator: ",").contains(prayer.rawValue) },
                            set: { on in
                                var set = Set(disabledPrayers.split(separator: ",").map(String.init))
                                if on { set.remove(prayer.rawValue) } else { set.insert(prayer.rawValue) }
                                disabledPrayers = set.sorted().joined(separator: ",")
                                if notificationsOn { scheduleNotifications() }
                            }))
                    }
                }
                Section("الصلاة على النبي ﷺ") {
                    Toggle("إظهار قسم الصلاة على النبي في الأذكار", isOn: $salawatOn)
                    Text("اختياري، ويظهر عدّاد خاص في قسم الأذكار عند تفعيله.").font(.caption).foregroundStyle(.secondary)
                }
                Section(L10n.t("storage")) {
                    LabeledContent("بيانات التطبيق الداخلية", value: docsSize)
                    LabeledContent("الذاكرة المؤقتة (الكاش)", value: cacheSize)
                    Button("مسح الذاكرة المؤقتة") { clearCache() }
                    if !storageNote.isEmpty { Text(storageNote).font(.caption).foregroundStyle(.secondary) }
                }
                Section("حساب Apple") {
                    if appleUserID.isEmpty {
                        SignInWithAppleButton(.signIn) { request in
                            request.requestedScopes = [.fullName, .email]
                        } onCompletion: { result in
                            if case .success(let auth) = result,
                               let cred = auth.credential as? ASAuthorizationAppleIDCredential {
                                appleUserID = cred.user
                                if let name = cred.fullName {
                                    appleName = [name.givenName, name.familyName].compactMap { $0 }.joined(separator: " ")
                                }
                            }
                        }
                        .frame(height: 44)
                        Text("تسجيل الدخول اختياري ويحفظ حالتك على الجهاز فقط. عند التثبيت بالتوقيع الجانبي قد يحتاج التوقيع تفعيل قدرة Sign in with Apple.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        LabeledContent("مسجل الدخول", value: appleName.isEmpty ? "Apple ID" : appleName)
                        Button("تسجيل الخروج", role: .destructive) { appleUserID = ""; appleName = "" }
                    }
                }
                Section(L10n.t("about")) {
                    Text("سكينة — مصحف وأذكار ومواقيت صلاة").font(.headline)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام").foregroundStyle(.secondary)
                    Text(version).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L10n.t("settings"))
            .onAppear { refreshStorage() }
        }
    }

    func requestAndSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    scheduleNotifications()
                    notificationNote = "التنبيهات مفعّلة للصلوات الخمس"
                } else {
                    notificationsOn = false
                    notificationNote = "لم يتم السماح بالتنبيهات من إعدادات الجهاز"
                }
            }
        }
    }

    func scheduleNotifications() {
        let city = SakinaCity.named(cityName)
        var calc = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                    method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                    madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        calc.timeZone = TimeZone(identifier: city.tz) ?? .current
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        var scheduled = 0
        for dayOffset in 0..<7 {
            guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
            let times = calc.times(on: day)
            for entry in times.ordered where entry.prayer.isPrayer && !disabledPrayers.split(separator: ",").contains(entry.prayer.rawValue) && entry.time.addingTimeInterval(TimeInterval(-alarmAdvance * 60)) > Date() && scheduled < 60 {
                let content = UNMutableNotificationContent()
                content.title = "حان وقت صلاة \(entry.prayer.name)"
                content.body = "مواقيت \(city.name)"
                content.sound = alarmSound ? .default : nil
                var comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: entry.time.addingTimeInterval(TimeInterval(-alarmAdvance * 60)))
                comps.timeZone = TimeZone(identifier: city.tz)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                center.add(UNNotificationRequest(identifier: "sakina-\(dayOffset)-\(entry.prayer.rawValue)",
                                                 content: content, trigger: trigger))
                scheduled += 1
            }
        }
    }

    func dirSize(_ url: URL?) -> String {
        guard let url, let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return "0 KB" }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }
    func refreshStorage() {
        cacheSize = dirSize(FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first)
        docsSize = dirSize(FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first)
    }
    func clearCache() {
        if let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first,
           let items = try? FileManager.default.contentsOfDirectory(at: caches, includingPropertiesForKeys: nil) {
            for item in items { try? FileManager.default.removeItem(at: item) }
        }
        URLCache.shared.removeAllCachedResponses()
        storageNote = "تم مسح الذاكرة المؤقتة"
        refreshStorage()
    }
}
