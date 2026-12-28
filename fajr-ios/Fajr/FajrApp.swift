import SwiftUI
import UIKit
import UserNotifications

// فجر | Fajr — native SwiftUI recreation of the approved trial preview
// (fjr-m-yn-tsmym v11 settings + fjr-m-yn-lntrw sunrise intro).
// Design patterns recreated natively from the saved packages:
// Apple HIG grouped settings, shadcn surface tokens, Material 3
// Expressive colour/shape, Lucide-style line icons (SF Symbols),
// GSAP-style staggered card motion with the preview's order/timing.

func hexColor(_ hex: UInt) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255)
}

struct FajrPalette: Identifiable {
    let id: Int
    let name: String
    let primary: Color
    let accent: Color
    static let all: [FajrPalette] = [
        FajrPalette(id: 0, name: "كحلي الفجر", primary: hexColor(0x1D2A6B), accent: hexColor(0xF28C3C)),
        FajrPalette(id: 1, name: "زمردي ذهبي", primary: hexColor(0x006C4C), accent: hexColor(0xE9A23B)),
        FajrPalette(id: 2, name: "بنفسجي مرجاني", primary: hexColor(0x5B3DF0), accent: hexColor(0xFF6B4A)),
        FajrPalette(id: 3, name: "أزرق سماوي", primary: hexColor(0x0B5CAD), accent: hexColor(0x22B8CF)),
        FajrPalette(id: 4, name: "عنبري دافئ", primary: hexColor(0x9A4A00), accent: hexColor(0xF2B03C)),
        FajrPalette(id: 5, name: "وردي ليلي", primary: hexColor(0x8E2450), accent: hexColor(0xE75480))
    ]
}

final class Store: ObservableObject {
    // Appearance / fonts
    @AppStorage("fajr.appearance") var appearance = "system"
    @AppStorage("fajr.palette") var paletteID = 0
    @AppStorage("fajr.cardRadius") var cardRadius = 20.0
    @AppStorage("fajr.uiFont") var uiFontName = "system"
    @AppStorage("fajr.ayahFont") var ayahFontName = "serif"
    @AppStorage("fajr.fontScale") var fontScale = 1.0
    @AppStorage("fajr.ayahScale") var ayahScale = 1.0
    @AppStorage("fajr.lineSpacing") var lineSpacing = 8.0
    // Motion
    @AppStorage("fajr.m.on") var motionOn = true
    @AppStorage("fajr.m.style") var motionStyle = "soft"     // soft/spring/calm
    @AppStorage("fajr.m.speed") var motionSpeed = "normal"   // slow/normal/fast
    @AppStorage("fajr.m.strength") var motionStrength = "medium"
    @AppStorage("fajr.m.page") var mPage = true
    @AppStorage("fajr.m.cards") var mCards = true
    @AppStorage("fajr.m.cardStyle") var cardStyle = "rise"   // rise/zoom/flip/fade
    @AppStorage("fajr.m.scrollReveal") var mScrollReveal = true
    @AppStorage("fajr.m.press") var mPress = true
    @AppStorage("fajr.m.numbers") var mNumbers = true
    @AppStorage("fajr.m.bar") var mBar = true
    @AppStorage("fajr.m.panels") var mPanels = true
    @AppStorage("fajr.m.haptics") var hapticsOn = true
    @AppStorage("fajr.m.hapticStrength") var hapticStrength = "medium"
    @AppStorage("fajr.m.reduce") var respectReduce = true
    // Location / times
    @AppStorage("fajr.city") var cityName = "القاهرة"
    @AppStorage("fajr.lat") var latitude = 30.0444
    @AppStorage("fajr.lon") var longitude = 31.2357
    @AppStorage("fajr.method") var methodRaw = "egyptian"
    @AppStorage("fajr.madhab") var madhabRaw = "standard"
    @AppStorage("fajr.hour24") var hour24 = false
    @AppStorage("fajr.showSunrise") var showSunrise = true
    @AppStorage("fajr.adjustments") var adjustmentsRaw = ""
    // Alarm
    @AppStorage("fajr.alarm.on") var alarmOn = true
    @AppStorage("fajr.alarm.sound") var adhanSound = "makkah"
    @AppStorage("fajr.alarm.before") var remindBefore = 10
    @AppStorage("fajr.alarm.iqama") var iqamaMinutes = 15
    @AppStorage("fajr.alarm.iqamaOn") var iqamaOn = false
    @AppStorage("fajr.alarm.fajrWake") var fajrWake = false
    @AppStorage("fajr.alarm.qiyam") var qiyamAlarm = false
    @AppStorage("fajr.alarm.bellOff") var bellOffRaw = ""
    // Salawat
    @AppStorage("fajr.salawat.on") var salawatOn = true
    @AppStorage("fajr.salawat.text") var salawatText = "اللهم صلِّ وسلِّم على نبينا محمد ﷺ"
    @AppStorage("fajr.salawat.repeat") var salawatRepeat = "hourly"
    @AppStorage("fajr.salawat.goal") var salawatGoal = 100
    @AppStorage("fajr.salawat.count") var salawatCount = 0
    @AppStorage("fajr.salawat.day") var salawatDay = ""
    // Language
    @AppStorage("fajr.lang") var lang = "ar"
    @AppStorage("fajr.arabicNumerals") var arabicNumerals = false
    @AppStorage("fajr.dateFormat") var dateFormat = "hijriGregorian"
    @AppStorage("fajr.notifLang") var notifLang = "ar"
    // Progress
    @AppStorage("fajr.prayed") var prayedRaw = ""
    @AppStorage("fajr.prayedDay") var prayedDay = ""
    @AppStorage("fajr.bookmarkSurah") var bookmarkSurah = 1
    @AppStorage("fajr.bookmarkAyah") var bookmarkAyah = 1
    @AppStorage("fajr.wardDone") var wardDone = 0
    @AppStorage("fajr.wardDay") var wardDay = ""
    @AppStorage("fajr.tasbeehPhrase") var tasbeehPhrase = 0
    @AppStorage("fajr.tasbeehTarget") var tasbeehTarget = 33
    @AppStorage("fajr.tasbeehTotal") var tasbeehTotal = 0
    // Widgets (1.1)
    @AppStorage("fajr.widget.showCountdown") var widgetShowCountdown = true
    @AppStorage("fajr.widget.showHijri") var widgetShowHijri = true
    @AppStorage("fajr.widget.style") var widgetStyle = "solid"
    @AppStorage("fajr.widget.liveActivity") var widgetLiveActivity = false
    @AppStorage("fajr.barStyle") var barStyle = "fajr" // fajr (default) / google

    @Published var tab = 0
    @Published var innerPageCount = 0
    @Published var showIntro = true
    @Published var toast: String? = nil
    @Published var openSettingsPage: String? = nil
    @Published var focusMode = false
    @Published var toastUndo: (() -> Void)? = nil

    var palette: FajrPalette { FajrPalette.all[min(max(paletteID, 0), FajrPalette.all.count - 1)] }
    var method: CalculationMethod { CalculationMethod(rawValue: methodRaw) ?? .egyptian }
    var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .standard }
    var city: CityPreset { CityPreset(name: cityName, latitude: latitude, longitude: longitude) }
    var calculator: PrayerCalculator {
        PrayerCalculator(latitude: latitude, longitude: longitude,
                         method: method, madhab: madhab, timeZone: city.timeZone)
    }
    var reduceMotion: Bool { respectReduce && UIAccessibility.isReduceMotionEnabled }
    var motionActive: Bool { motionOn && !reduceMotion }
    var speedFactor: Double { motionSpeed == "slow" ? 1.45 : (motionSpeed == "fast" ? 0.65 : 1.0) }
    var strengthFactor: Double { motionStrength == "light" ? 0.55 : (motionStrength == "strong" ? 1.5 : 1.0) }

    func adjustment(for prayer: Prayer) -> Int {
        for part in adjustmentsRaw.split(separator: ",") {
            let kv = part.split(separator: ":")
            if kv.count == 2, kv[0] == Substring(prayer.rawValue) { return Int(kv[1]) ?? 0 }
        }
        return 0
    }
    func setAdjustment(_ minutes: Int, for prayer: Prayer) {
        var dict: [String: Int] = [:]
        for p in Prayer.allCases { dict[p.rawValue] = adjustment(for: p) }
        dict[prayer.rawValue] = minutes
        adjustmentsRaw = dict.filter { $0.value != 0 }
            .map { "\($0.key):\($0.value)" }.sorted().joined(separator: ",")
        Notifications.reschedule(store: self)
    }
    func times(on date: Date = Date()) -> DayPrayerTimes {
        var base = calculator.times(on: date)
        for prayer in Prayer.allCases {
            let adj = adjustment(for: prayer)
            if adj != 0, let t = base.times[prayer] {
                base.times[prayer] = t.addingTimeInterval(Double(adj) * 60)
            }
        }
        return base
    }
    func nextPrayer(at now: Date = Date()) -> (Prayer, Date) {
        let today = times(on: now)
        for (prayer, time) in today.ordered where prayer.isPrayer && time > now {
            return (prayer, time)
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = city.timeZone
        let tomorrow = cal.date(byAdding: .day, value: 1, to: now) ?? now
        return (.fajr, times(on: tomorrow).time(for: .fajr))
    }
    func bellOn(_ p: Prayer) -> Bool { !bellOffRaw.split(separator: ",").contains(Substring(p.rawValue)) }
    func toggleBell(_ p: Prayer) {
        var set = Set(bellOffRaw.split(separator: ",").map(String.init))
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        bellOffRaw = set.sorted().joined(separator: ",")
        Notifications.reschedule(store: self)
    }
    private func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = city.timeZone
        return f.string(from: Date())
    }
    func prayed(_ p: Prayer) -> Bool {
        prayedDay == todayKey() && prayedRaw.split(separator: ",").contains(Substring(p.rawValue))
    }
    func togglePrayed(_ p: Prayer) {
        if prayedDay != todayKey() { prayedDay = todayKey(); prayedRaw = "" }
        var set = Set(prayedRaw.split(separator: ",").map(String.init))
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        prayedRaw = set.sorted().joined(separator: ",")
        haptic()
        syncWidgets()
    }
    func salawatToday() -> Int { salawatDay == todayKey() ? salawatCount : 0 }
    func addSalawat() {
        if salawatDay != todayKey() { salawatDay = todayKey(); salawatCount = 0 }
        salawatCount += 1
        haptic()
        syncWidgets()
        if salawatCount == salawatGoal { showToast("أتممت هدف الصلاة على النبي ﷺ اليوم") }
    }
    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard hapticsOn else { return }
        let s: UIImpactFeedbackGenerator.FeedbackStyle =
            hapticStrength == "light" ? .light : (hapticStrength == "strong" ? .heavy : style)
        UIImpactFeedbackGenerator(style: s).impactOccurred()
    }
    func showToast(_ text: String, undo: (() -> Void)? = nil) {
        toastUndo = undo
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
            withAnimation { if self.toast == text { self.toast = nil } }
        }
    }
    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let scaled = size * CGFloat(fontScale)
        switch uiFontName {
        case "rounded": return .system(size: scaled, weight: weight, design: .rounded)
        case "serif": return .system(size: scaled, weight: weight, design: .serif)
        default: return .system(size: scaled, weight: weight)
        }
    }
    func ayahFont(_ size: CGFloat) -> Font {
        let scaled = size * CGFloat(ayahScale)
        switch ayahFontName {
        case "system": return .system(size: scaled)
        case "rounded": return .system(size: scaled, design: .rounded)
        default: return .system(size: scaled, design: .serif)
        }
    }
    func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeZone = city.timeZone
        f.locale = Locale(identifier: arabicNumerals ? "ar_EG" : "en_US_POSIX")
        f.dateFormat = hour24 ? "HH:mm" : "h:mm a"
        if !hour24 && !arabicNumerals {
            var s = f.string(from: date)
            s = s.replacingOccurrences(of: "AM", with: "ص").replacingOccurrences(of: "PM", with: "م")
            return s
        }
        return f.string(from: date)
    }
    func t(_ key: String) -> String { L10n.t(key, lang) }
}

enum L10n {
    static let table: [String: [String: String]] = [
        "home": ["ar": "الرئيسية", "en": "Home", "tr": "Ana Sayfa", "fr": "Accueil"],
        "times": ["ar": "المواقيت", "en": "Prayer Times", "tr": "Vakitler", "fr": "Horaires"],
        "mushaf": ["ar": "المصحف", "en": "Quran", "tr": "Kur'an", "fr": "Coran"],
        "adhkar": ["ar": "الأذكار", "en": "Adhkar", "tr": "Zikirler", "fr": "Adhkar"],
        "settings": ["ar": "الإعدادات", "en": "Settings", "tr": "Ayarlar", "fr": "Réglages"],
        "nextPrayer": ["ar": "الصلاة القادمة", "en": "Next Prayer", "tr": "Sonraki Namaz", "fr": "Prochaine prière"],
        "fajr": ["ar": "الفجر", "en": "Fajr", "tr": "İmsak", "fr": "Fajr"],
        "sunrise": ["ar": "الشروق", "en": "Sunrise", "tr": "Güneş", "fr": "Lever du soleil"],
        "dhuhr": ["ar": "الظهر", "en": "Dhuhr", "tr": "Öğle", "fr": "Dhuhr"],
        "asr": ["ar": "العصر", "en": "Asr", "tr": "İkindi", "fr": "Asr"],
        "maghrib": ["ar": "المغرب", "en": "Maghrib", "tr": "Akşam", "fr": "Maghrib"],
        "isha": ["ar": "العشاء", "en": "Isha", "tr": "Yatsı", "fr": "Isha"]
    ]
    static func t(_ key: String, _ lang: String) -> String {
        table[key]?[lang] ?? table[key]?["ar"] ?? key
    }
}

// MARK: - Card motion (preview: staggered entrance, re-armed per tab)

struct CardMotion: ViewModifier {
    @EnvironmentObject var store: Store
    let index: Int
    @State private var shown = false

    func body(content: Content) -> some View {
        let active = store.motionActive && store.mCards
        let strength = store.strengthFactor
        let offsetY: CGFloat = !shown && active
            ? (store.cardStyle == "rise" ? 26 * strength : 0) : 0
        let scale: CGFloat = !shown && active
            ? (store.cardStyle == "zoom" ? 1 - 0.08 * strength : 1) : 1
        let flip: Double = !shown && active && store.cardStyle == "flip" ? -14 * strength : 0
        return content
            .opacity(shown || !active ? 1 : 0)
            .offset(y: offsetY)
            .scaleEffect(scale)
            .rotation3DEffect(.degrees(flip), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .onAppear { arm() }
            .onChange(of: store.tab) { _ in
                shown = false
                arm()
            }
            .onChange(of: store.motionOn) { _ in arm() }
            .onChange(of: store.mCards) { _ in arm() }
    }
    private func arm() {
        guard store.motionActive && store.mCards else { shown = true; return }
        let base: Double = store.motionStyle == "calm" ? 0.7 : (store.motionStyle == "spring" ? 0.5 : 0.55)
        let duration = base * store.speedFactor
        let delay = Double(min(index, 10)) * 0.06 * store.speedFactor
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            withAnimation(.spring(response: duration, dampingFraction: store.motionStyle == "spring" ? 0.68 : 0.86)
                .delay(delay)) { shown = true }
        }
    }
}

extension View {
    func cardMotion(_ index: Int) -> some View { modifier(CardMotion(index: index)) }
    func fajrCard(_ store: Store) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: CGFloat(store.cardRadius), style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
        )
    }
}

struct PressStyle: ButtonStyle {
    @EnvironmentObject var store: Store
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && store.motionActive && store.mPress ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

// MARK: - Notifications

enum Notifications {
    static func requestAndReschedule(store: Store) {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                if granted { DispatchQueue.main.async { reschedule(store: store) } }
            }
    }
    static func reschedule(store: Store) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard store.alarmOn || store.salawatOn else { return }
        let cal = Calendar.current
        var count = 0
        if store.alarmOn {
            for dayOffset in 0..<7 {
                guard let day = cal.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
                let times = store.times(on: day)
                for (prayer, time) in times.ordered where prayer.isPrayer && store.bellOn(prayer) {
                    guard time > Date(), count < 56 else { continue }
                    add(id: "fajr-\(dayOffset)-\(prayer.rawValue)", at: time,
                        title: "حان وقت صلاة \(prayer.name)",
                        body: "\(store.cityName) • \(store.timeString(time))")
                    count += 1
                    if store.remindBefore > 0 {
                        let before = time.addingTimeInterval(Double(-store.remindBefore) * 60)
                        if before > Date() && count < 56 {
                            add(id: "fajr-b-\(dayOffset)-\(prayer.rawValue)", at: before,
                                title: "صلاة \(prayer.name) بعد \(store.remindBefore) دقيقة",
                                body: store.salawatText)
                            count += 1
                        }
                    }
                    if store.iqamaOn && count < 56 {
                        let iqama = time.addingTimeInterval(Double(store.iqamaMinutes) * 60)
                        if iqama > Date() {
                            add(id: "fajr-i-\(dayOffset)-\(prayer.rawValue)", at: iqama,
                                title: "إقامة صلاة \(prayer.name)", body: store.cityName)
                            count += 1
                        }
                    }
                }
                if store.fajrWake, let fajr = times.times[.fajr], count < 56 {
                    let wake = fajr.addingTimeInterval(-30 * 60)
                    if wake > Date() {
                        add(id: "fajr-wake-\(dayOffset)", at: wake,
                            title: "استيقظ لصلاة الفجر", body: "الفجر بعد ٣٠ دقيقة")
                        count += 1
                    }
                }
                if store.qiyamAlarm, let fajr = times.times[.fajr], count < 56 {
                    let qiyam = fajr.addingTimeInterval(-90 * 60)
                    if qiyam > Date() {
                        add(id: "fajr-qiyam-\(dayOffset)", at: qiyam,
                            title: "وقت قيام الليل", body: "ركعتان في جوف الليل خير من الدنيا وما فيها")
                        count += 1
                    }
                }
            }
        }
        if store.salawatOn && count < 60 {
            let content = UNMutableNotificationContent()
            content.title = "الصلاة على النبي ﷺ"
            content.body = store.salawatText
            content.sound = .default
            let interval: TimeInterval = store.salawatRepeat == "30m" ? 1800
                : (store.salawatRepeat == "3h" ? 10800 : 3600)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: true)
            center.add(UNNotificationRequest(identifier: "fajr-salawat",
                                             content: content, trigger: trigger))
        }
    }
    private static func add(id: String, at date: Date, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
    static func test() {
        let content = UNMutableNotificationContent()
        content.title = "منبه فجر"
        content.body = "هذا تنبيه تجريبي من تطبيق فجر"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "fajr-test", content: content, trigger: trigger))
    }
}

// MARK: - App

@main
struct FajrApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(store.appearance == "dark" ? .dark
                                      : (store.appearance == "light" ? .light : nil))
                .tint(store.palette.accent)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        ZStack {
            TabView(selection: $store.tab) {
                HomeView()
                    .tabItem { Label(store.t("home"), systemImage: "sunrise.fill") }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(0)
                PrayerTimesView()
                    .tabItem { Label(store.t("times"), systemImage: "clock.fill") }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(1)
                MushafView()
                    .tabItem { Label(store.t("mushaf"), systemImage: "book.fill") }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(2)
                AdhkarView()
                    .tabItem { Label(store.t("adhkar"), systemImage: "hands.sparkles.fill") }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(3)
                SettingsView()
                    .tabItem { Label(store.t("settings"), systemImage: "gearshape.fill") }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(4)
            }
            if store.innerPageCount == 0 && !store.focusMode {
                VStack {
                    Spacer()
                    Group { if store.barStyle == "google" { GoogleNavBar() } else { FajrTabBar() } }
                        .padding(.bottom, 8)
                }
                .ignoresSafeArea(.keyboard)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let toast = store.toast {
                VStack {
                    Spacer()
                    HStack(spacing: 14) {
                        Text(toast).font(store.font(14, .semibold)).foregroundColor(.white)
                        if store.toastUndo != nil {
                            Button("تراجع") { store.toastUndo?(); store.toast = nil; store.toastUndo = nil }
                                .font(store.font(14, .bold)).foregroundColor(store.palette.accent)
                        }
                    }
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Capsule().fill(store.palette.primary))
                    .shadow(radius: 10, y: 4)
                    .padding(.bottom, 108)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                
            }
            if store.showIntro {
                IntroView { withAnimation(.easeOut(duration: 0.45)) { store.showIntro = false } }
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .onChange(of: store.showIntro) { showing in
            if !showing { Notifications.requestAndReschedule(store: store) }
        }
        .onAppear { store.syncWidgets() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { store.syncWidgets() }
        }
        .onOpenURL { url in
            switch url.host {
            case "times": store.tab = 1
            case "mushaf": store.tab = 2
            case "adhkar": store.tab = 3
            case "settings": store.tab = 4
            default: store.tab = 0
            }
            store.showIntro = false
        }
    }
}

// MARK: - Sunrise intro (approved preview)

struct IntroView: View {
    @EnvironmentObject var store: Store
    var onDone: () -> Void
    @State private var phase = 0
    private let stars: [(CGFloat, CGFloat, CGFloat)] = {
        var result: [(CGFloat, CGFloat, CGFloat)] = []
        for i in 0..<70 {
            let x = CGFloat((i * 137) % 100) / 100
            let y = CGFloat((i * 89) % 45) / 100
            let r = CGFloat(1 + (i % 3))
            result.append((x, y, r))
        }
        return result
    }()
    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: [hexColor(0x101840), hexColor(0x58346E), hexColor(0xF28C3C)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                ForEach(Array(stars.enumerated()), id: \.offset) { _, star in
                    Circle().fill(Color.white)
                        .frame(width: star.2, height: star.2)
                        .position(x: star.0 * geo.size.width, y: star.1 * geo.size.height)
                        .opacity(phase == 0 ? 0.9 : 0)
                }
                Circle()
                    .fill(RadialGradient(colors: [hexColor(0xFFD66E), hexColor(0xF28C3C)],
                                         center: .center, startRadius: 10, endRadius: 90))
                    .frame(width: 170, height: 170)
                    .shadow(color: hexColor(0xF28C3C).opacity(0.7), radius: 50)
                    .position(x: geo.size.width / 2,
                              y: geo.size.height * (phase == 0 ? 0.86 : 0.62))
                MosqueSilhouette()
                    .fill(hexColor(0x121430))
                    .frame(width: geo.size.width, height: geo.size.height * 0.34)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.83)
                VStack(spacing: 14) {
                    Spacer().frame(height: geo.size.height * 0.16)
                    Text("فجر")
                        .font(.system(size: 76, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                        .opacity(phase >= 1 ? 1 : 0)
                        .offset(y: phase >= 1 ? 0 : 24)
                    Text("﴿وَقُرْآنَ الْفَجْرِ ۖ إِنَّ قُرْآنَ الْفَجْرِ كَانَ مَشْهُودًا﴾")
                        .font(.system(size: 19, design: .serif))
                        .foregroundColor(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .opacity(phase >= 2 ? 1 : 0)
                    Spacer()
                    Button("تخطي") { onDone() }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 34).padding(.vertical, 12)
                        .background(Capsule().fill(Color.white.opacity(0.22)))
                        .padding(.bottom, 54)
                        .opacity(phase >= 2 ? 1 : 0)
                }
            }
        }
        .onAppear {
            let speed = store.motionActive ? store.speedFactor : 0.4
            withAnimation(.easeOut(duration: 1.6 * speed)) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9 * speed) {
                withAnimation(.easeOut(duration: 0.8 * speed)) { phase = 2 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0 * speed) { onDone() }
        }
        .onTapGesture { onDone() }
    }
}

struct MosqueSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.addRect(CGRect(x: 0, y: h * 0.72, width: w, height: h * 0.28))
        p.addRect(CGRect(x: w * 0.30, y: h * 0.42, width: w * 0.40, height: h * 0.34))
        p.move(to: CGPoint(x: w * 0.34, y: h * 0.44))
        p.addQuadCurve(to: CGPoint(x: w * 0.66, y: h * 0.44),
                       control: CGPoint(x: w * 0.50, y: -h * 0.06))
        p.closeSubpath()
        p.addRect(CGRect(x: w * 0.492, y: h * 0.02, width: w * 0.016, height: h * 0.16))
        for x in [w * 0.16, w * 0.84] {
            p.addRect(CGRect(x: x - w * 0.026, y: h * 0.30, width: w * 0.052, height: h * 0.46))
            p.move(to: CGPoint(x: x, y: h * 0.10))
            p.addLine(to: CGPoint(x: x - w * 0.045, y: h * 0.32))
            p.addLine(to: CGPoint(x: x + w * 0.045, y: h * 0.32))
            p.closeSubpath()
            p.addRect(CGRect(x: x - w * 0.05, y: h * 0.46, width: w * 0.10, height: h * 0.05))
        }
        return p
    }
}
