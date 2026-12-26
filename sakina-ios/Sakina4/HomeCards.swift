import SwiftUI
import UIKit
import UserNotifications

/// Real, computed home data shared by both interfaces. No placeholder values:
/// every number below comes from the prayer calculator, the Hijri calendar,
/// or counters the user actually advanced on this device.
enum HomeData {
    static var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return L10n.t("goodMorning") }
        if h < 18 { return L10n.t("goodDay") }
        return L10n.t("goodEvening")
    }

    /// Duha (sunrise + 20 min), Islamic midnight and last third of the night,
    /// computed from today's Maghrib and tomorrow's Fajr.
    static func nightMarks() -> (duha: Date, midnight: Date, lastThird: Date) {
        let calc = Prefs.calculator
        let today = calc.times(on: Date())
        let tomorrow = calc.times(on: Date().addingTimeInterval(86400))
        let maghrib = today.time(for: .maghrib)
        let fajr = tomorrow.time(for: .fajr)
        let night = max(0, fajr.timeIntervalSince(maghrib))
        return (today.time(for: .sunrise).addingTimeInterval(20 * 60),
                maghrib.addingTimeInterval(night / 2),
                maghrib.addingTimeInterval(night * 2 / 3))
    }

    static func prayersPassed() -> Int {
        Prefs.calculator.times(on: Date()).ordered
            .filter { $0.prayer.isPrayer && $0.time <= Date() }.count
    }

    static var todayKey: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    /// Daily wird goal = the khatma plan's pages/day. Legacy plans
    /// stored 4/2/20 pages for month/two-months/Ramadan, which never
    /// finish 604 pages in that span; map them to 21/11/21.
    static var wirdGoal: Int {
        let stored = UserDefaults.standard.object(forKey: "khatmaPlanPages") as? Int ?? 21
        let name = UserDefaults.standard.string(forKey: "khatmaPlanName") ?? ""
        if stored == 4 && name.contains("شهر") && !name.contains("شهرين") { return 21 }
        if stored == 2 && name.contains("شهرين") { return 11 }
        if stored == 20 && name.contains("رمضان") { return 21 }
        return max(1, stored)
    }

    /// Wird pages read today — one source of truth, the same counter
    /// the khatma sheet advances (was a separate capped-at-4 counter).
    static var wirdPages: Int {
        UserDefaults.standard.string(forKey: "khatmaWirdDate") == todayKey
            ? UserDefaults.standard.integer(forKey: "khatmaWirdToday") : 0
    }

    static func addWirdPage() {
        UserDefaults.standard.set(todayKey, forKey: "khatmaWirdDate")
        UserDefaults.standard.set(wirdPages + 1, forKey: "khatmaWirdToday")
    }

    /// Morning + evening adhkar completion from the real tap counters.
    static func adhkarProgress() -> (done: Int, total: Int) {
        // Counts belong to today only; yesterday's progress never carries over.
        guard UserDefaults.standard.string(forKey: "dhikrCountsDate") == todayKey else {
            let items = AdhkarData.items(for: "morning") + AdhkarData.items(for: "evening")
            return (0, max(1, items.reduce(0) { $0 + $1.target }))
        }
        let raw = UserDefaults.standard.string(forKey: "dhikrCounts") ?? ""
        var counts: [String: Int] = [:]
        for part in raw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { counts[String(pieces[0])] = v }
        }
        let items = AdhkarData.items(for: "morning") + AdhkarData.items(for: "evening")
        let done = items.reduce(0) { $0 + min(counts[$1.id] ?? 0, $1.target) }
        let total = items.reduce(0) { $0 + $1.target }
        return (done, max(1, total))
    }

    static func hijriDay(_ date: Date = Date()) -> Int {
        Calendar(identifier: .islamicUmmAlQura).component(.day, from: date)
    }

    /// Days until the next white day (13th) when not inside 13–15.
    static func daysToWhiteDays() -> Int {
        let day = hijriDay()
        if (13...15).contains(day) { return 0 }
        if day < 13 { return 13 - day }
        // Next month: approximate with the real calendar by scanning forward.
        for offset in 1...32 {
            if hijriDay(Date().addingTimeInterval(Double(offset) * 86400)) == 13 { return offset }
        }
        return 0
    }

    static let verses: [(String, String)] = [
        ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", "الشرح ٦"),
        ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", "الرعد ٢٨"),
        ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", "طه ١١٤"),
        ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", "البقرة ١٥٣"),
        ("﴿فَاذْكُرُونِي أَذْكُرْكُمْ﴾", "البقرة ١٥٢"),
        ("﴿وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا﴾", "الطلاق ٢"),
        ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", "البقرة ١٥٣")
    ]

    static var verseOfDay: (String, String) {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return verses[day % verses.count]
    }

    static let dhikrs: [String] = [
        "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
        "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ",
        "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
        "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ"
    ]
}

/// Hourly salawat reminder, scheduled for real through UserNotifications.
enum SalawatReminder {
    static func setEnabled(_ on: Bool) { NotificationScheduler.rescheduleAll() }
}

/// Press animation + haptic for tappable cards (Dx's standing requirement).
struct PressStyle: ButtonStyle {
    @AppStorage("haptics") private var hapticsOn = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && MotionPrefs.press ? 0.98 : 1)
            .animation(MotionPrefs.press ? MotionPrefs.pressCurve : nil, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { haptic(hapticsOn) }
            }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

/// «كل المميزات» — every real section of the app, tappable to its tab.
struct FeaturesSheet: View {
    @Binding var tab: Int
    /// Set when presented over another sheet (quick search): called
    /// instead of dismiss() on navigation, so the sheet underneath
    /// is dismissed too and the destination is actually visible.
    var onNavigate: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var showRamadan = false
    @State private var showCalendar = false
    @State private var showQibla = false
    @State private var showMosques = false
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    feature("clock.fill", L10n.t("prayerTimes"), CityNames.display(Prefs.city.name)) { go(1) }
                    feature("book.fill", L10n.t("mushaf"), L10n.t("surahs114")) { go(2) }
                    feature("sparkles", L10n.t("adhkar"), L10n.t("morningAdhkar")) { adhkar("morning") }
                    feature("circle.grid.cross.fill", L10n.t("tasbeeh"), "") { adhkar("tasbeeh") }
                    feature("hands.sparkles.fill", L10n.t("duas"), "") { adhkar("duas") }
                    feature("location.north.fill", L10n.t("qiblaWord"), L10n.t("kaabaDirection")) { showQibla = true }
                    feature("moon.stars.fill", L10n.t("ramadanWord"), RamadanInfo.daysLabel) { showRamadan = true }
                    feature("calendar", L10n.t("calendar"), Fmt.hijri(Date())) { showCalendar = true }
                    feature("moon.stars.fill", L10n.t("whiteDays"), "") { showCalendar = true }
                    feature("book.closed.fill", L10n.t("dailyWird"), "\(L10n.num(HomeData.wirdPages)) / \(L10n.num(HomeData.wirdGoal))") { go(2) }
                    feature("heart.fill", L10n.t("salawat"), "") { adhkar("salawat") }
                    feature("headphones", L10n.t("recitations"), L10n.t("recitationsSubtitle")) { settingsDest("recitations") }
                    feature("speaker.wave.2.fill", L10n.t("adhanSounds"), L10n.t("adhanSubtitle")) { settingsDest("adhan") }
                    feature("building.columns.fill", L10n.t("nearbyMosques"), CityNames.display(Prefs.city.name)) { showMosques = true }
                    feature("square.grid.2x2.fill", L10n.t("widgetSection"), L10n.t("widgetSubtitle")) { settings("widget") }
                    feature("wand.and.stars", L10n.t("motionSection"), L10n.t("motionSubtitle")) { settings("motions") }
                    feature("rectangle.3.group.fill", L10n.t("interface"), "") { settings("interface") }
                    feature("person.crop.circle.fill", L10n.t("perksTitle"), L10n.t("optionalSignIn")) { settings("perks") }
                    feature("gearshape.fill", L10n.t("settings"), L10n.t("interface")) { go(4) }
                }
                .padding(16)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("allFeatures"))
            .toolbar { Button(L10n.t("doneWord")) { dismiss() } }
            .sheet(isPresented: $showRamadan) { RamadanView() }
            .sheet(isPresented: $showCalendar) { CalendarSheet() }
            .sheet(isPresented: $showQibla) { QiblaSheet() }
            .sheet(isPresented: $showMosques) { MosquesSheet() }
        }
    }
    func leave() {
        if let onNavigate { onNavigate() } else { dismiss() }
    }
    func go(_ target: Int) { tab = target; leave() }
    func settingsDest(_ dest: String) {
        UserDefaults.standard.set(dest, forKey: "settingsDest")
        tab = 4; leave()
    }
    func adhkar(_ category: String) {
        UserDefaults.standard.set(category, forKey: "adhkarCategory"); go(3)
    }
    func settings(_ dest: String) {
        UserDefaults.standard.set(dest, forKey: "settingsDest"); go(4)
    }
    func feature(_ icon: String, _ title: String, _ sub: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                GradientIcon(symbol: icon, colors: [Theme.emerald, Theme.gold], size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    if !sub.isEmpty { Text(sub).font(.subheadline).foregroundStyle(.secondary) }
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundStyle(.secondary)
            }
            .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(PressStyle())
    }
}

/// «تعليم الصلاة» — the five prayers with today's real times.
struct LearnPrayerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Prefs.calculator.times(on: Date()).ordered, id: \.prayer) { entry in
                        HStack(spacing: 12) {
                            GradientIcon(symbol: entry.prayer.systemImage,
                                         colors: [Theme.emerald, .teal], size: 40)
                            Text(entry.prayer.name).font(.headline)
                            Spacer()
                            Text(Fmt.time(entry.time)).font(.headline.monospacedDigit())
                                .foregroundStyle(Theme.emeraldText(scheme))
                        }
                        .padding(14).background(Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    Text("\(CityNames.display(Prefs.city.name)) • \(Fmt.hijri(Date()))")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("learnPrayer"))
            .toolbar { Button(L10n.t("doneWord")) { dismiss() } }
        }
    }
}
