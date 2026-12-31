import SwiftUI
import UIKit
import WidgetKit
import UserNotifications

// Zain 4.0 — "mimo" system from the approved preview
// (zyn-m-yn-lnzm-ljdyd): light #f4f4f2 / black dark, lime accent,
// black active-task card, boards, floating black bar, motion system
// (BlurFade stagger, spring bar indicator, press physics) recreated
// natively in SwiftUI with the preview's own values.

func hexColor(_ hex: UInt) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255)
}

struct ZainTheme: Identifiable {
    let id: Int
    let name: String
    let accent: Color
    var rgb: (Double, Double, Double) {
        switch id {
        case 1: return (47/255, 208/255, 140/255)
        case 2: return (110/255, 195/255, 245/255)
        case 3: return (255/255, 138/255, 61/255)
        case 4: return (255/255, 123/255, 172/255)
        case 5: return (233/255, 196/255, 106/255)
        default: return (205/255, 234/255, 58/255)
        }
    }
    static let all: [ZainTheme] = [
        ZainTheme(id: 0, name: "ليموني", accent: hexColor(0xCDEA3A)),
        ZainTheme(id: 1, name: "زمردي", accent: hexColor(0x2FD08C)),
        ZainTheme(id: 2, name: "سماوي", accent: hexColor(0x6EC3F5)),
        ZainTheme(id: 3, name: "برتقالي", accent: hexColor(0xFF8A3D)),
        ZainTheme(id: 4, name: "وردي", accent: hexColor(0xFF7BAC)),
        ZainTheme(id: 5, name: "ذهبي", accent: hexColor(0xE9C46A))
    ]
}

final class Store: ObservableObject {
    @AppStorage("zain.theme") var themeID = 0
    @AppStorage("zain.appearance") var appearance = "system"
    @AppStorage("zain.fontScale") var fontScale = 1.0
    @AppStorage("zain.city") var cityName = "القاهرة"
    @AppStorage("zain.lat") var latitude = 30.0444
    @AppStorage("zain.lon") var longitude = 31.2357
    @AppStorage("zain.method") var methodRaw = "egyptian"
    @AppStorage("zain.madhab") var madhabRaw = "standard"
    @AppStorage("zain.notifPrayer") var notifPrayer = true
    @AppStorage("zain.notifAdhkar") var notifAdhkar = true
    @AppStorage("zain.adhanSound") var adhanSound = "system"
    @AppStorage("zain.remindBefore") var remindBefore = 10
    @AppStorage("zain.bellOff") var bellOffRaw = ""
    @AppStorage("zain.motionLevel") var motionLevel = "full" // full/light/off
    @AppStorage("zain.m.haptics") var mHaptics = true
    @AppStorage("zain.tasbeehPhrase") var tasbeehPhrase = 0
    @AppStorage("zain.tasbeehTarget") var tasbeehTarget = 33
    @AppStorage("zain.tasbeehTotal") var tasbeehTotal = 0
    @AppStorage("zain.tasbeehRounds") var tasbeehRounds = 0
    @AppStorage("zain.tasbeehDay") var tasbeehDay = ""
    @AppStorage("zain.donePrayers") var donePrayersRaw = ""
    @AppStorage("zain.doneDay") var doneDay = ""
    @AppStorage("zain.adhkarProgress") var adhkarProgress = 0.0
    @AppStorage("zain.streak") var streak = 0
    @AppStorage("zain.streakDay") var streakDay = ""
    @AppStorage("zain.profileName") var profileName = "علاء"
    @AppStorage("zain.useCurrentLocation") var useCurrentLocation = false
    @AppStorage("zain.minuteAdjustment") var minuteAdjustment = 0
    @AppStorage("zain.adhkarCounts") var adhkarCountsRaw = "{}"
    @AppStorage("zain.adhkarDay") var adhkarDay = ""
    @AppStorage("zain.tasbeehCount") var tasbeehCount = 0
    @AppStorage("zain.doneHistory") var doneHistoryRaw = ""
    @AppStorage("zain.notifAsked") var notifAsked = false
    @AppStorage("zain.adhkarReminderDelay") var adhkarReminderDelay = 20
    @AppStorage("zain.mushafFontSize") var mushafFontSize = 26.0
    @AppStorage("zain.bookmarkSurah") var bookmarkSurah = 1
    @AppStorage("zain.bookmarkAyah") var bookmarkAyah = 1
    @AppStorage("zain.favoriteSurahs") var favoriteSurahsRaw = ""
    @Published var notifAuthorized: Bool? = nil
    private var timesCache: [String: DayPrayerTimes] = [:]

    @Published var tab = 0
    @Published var adhkarCat = 0 // 0 morning 1 evening 2 after 3 duas
    @Published var toast: String? = nil
    @Published var showTasbeeh = false

    var theme: ZainTheme { ZainTheme.all[min(max(themeID, 0), 5)] }
    var accent: Color { theme.accent }
    var method: CalculationMethod { CalculationMethod(rawValue: methodRaw) ?? .egyptian }
    var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .standard }
    var city: CityPreset { CityPreset(name: cityName, latitude: latitude, longitude: longitude) }
    var calculator: PrayerCalculator {
        PrayerCalculator(latitude: latitude, longitude: longitude,
                         method: method, madhab: madhab, timeZone: city.timeZone,
                         minuteAdjustment: minuteAdjustment)
    }
    func prayerTimes(on date: Date) -> DayPrayerTimes {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = city.timeZone
        let key = "\(dayKeyInCity(date))|\(latitude)|\(longitude)|\(methodRaw)|\(madhabRaw)|\(minuteAdjustment)|\(city.timeZone.identifier)"
        if let cached = timesCache[key] { return cached }
        let value = calculator.times(on: date)
        if timesCache.count > 8 { timesCache.removeAll() }
        timesCache[key] = value
        return value
    }
    func dayKeyInCity(_ date: Date = Date()) -> String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = city.timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    var motionOn: Bool { motionLevel != "off" }
    var motionFull: Bool { motionLevel == "full" }

    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }
    func rolloverIfNeeded() {
        let today = dayKeyInCity()
        if doneDay != today {
            doneDay = today; donePrayersRaw = ""
        }
        if adhkarDay != today {
            adhkarDay = today; adhkarCountsRaw = "{}"; adhkarProgress = 0
        }
        if tasbeehDay != today {
            tasbeehDay = today; tasbeehTotal = 0; tasbeehRounds = 0; tasbeehCount = 0
        }
        pruneHistory()
        objectWillChange.send()
    }
    var doneHistory: Set<String> {
        Set(doneHistoryRaw.split(separator: ",").map(String.init))
    }
    func pruneHistory() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = city.timeZone
        let cutoff = cal.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        let keep = doneHistory.filter { $0 >= dayKeyInCity(cutoff) }
        if keep.count != doneHistory.count {
            doneHistoryRaw = keep.sorted().joined(separator: ",")
        }
    }
    var currentStreak: Int {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = city.timeZone
        var cursor = Date()
        if !doneHistory.contains(dayKeyInCity(cursor)) {
            cursor = cal.date(byAdding: .day, value: -1, to: cursor) ?? cursor
            guard doneHistory.contains(dayKeyInCity(cursor)) else { return 0 }
        }
        var count = 0
        while doneHistory.contains(dayKeyInCity(cursor)) {
            count += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }
    var donePrayers: Set<String> { Set(donePrayersRaw.split(separator: ",").map(String.init)) }
    func toggleDone(_ p: Prayer) {
        rolloverIfNeeded()
        var set = donePrayers
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        donePrayersRaw = set.sorted().joined(separator: ",")
        var history = doneHistory
        // A streak day means all five prayers done, not just one tap.
        if set.count >= 5 { history.insert(dayKeyInCity()) } else { history.remove(dayKeyInCity()) }
        doneHistoryRaw = history.sorted().joined(separator: ",")
        haptic(.medium)
    }
    // Adhkar counts survive leaving the section and relaunching; they
    // reset only when the city-local day changes.
    var adhkarCounts: [String: Int] {
        get {
            guard adhkarDay == dayKeyInCity(),
                  let data = adhkarCountsRaw.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([String: Int].self, from: data)
            else { return [:] }
            return decoded
        }
        set {
            adhkarDay = dayKeyInCity()
            if let data = try? JSONEncoder().encode(newValue),
               let text = String(data: data, encoding: .utf8) {
                adhkarCountsRaw = text
            }
            adhkarProgress = dailyAdhkarProgress
        }
    }
    func adhkarCount(cat: Int, index: Int) -> Int {
        adhkarCounts["v2-\(cat)-\(index)"] ?? 0
    }
    func setAdhkarCount(cat: Int, index: Int, value: Int) {
        var counts = adhkarCounts
        counts["v2-\(cat)-\(index)"] = max(0, value)
        adhkarCounts = counts
    }
    func resetAdhkar(cat: Int) {
        var counts = adhkarCounts
        counts = counts.filter { !$0.key.hasPrefix("v2-\(cat)-") }
        adhkarCounts = counts
    }
    /// All four categories (morning, evening, after prayer, duas),
    /// each dhikr weighted equally (a 100x dhikr no longer swallows
    /// the whole percentage).
    var dailyAdhkarProgress: Double {
        let lists = [AdhkarData.morning, AdhkarData.evening,
                     AdhkarData.afterPrayer, AdhkarData.duas]
        var sum = 0.0; var total = 0
        for (cat, list) in lists.enumerated() {
            for (idx, item) in list.enumerated() {
                total += 1
                sum += min(Double(adhkarCount(cat: cat, index: idx)) / Double(max(item.count, 1)), 1)
            }
        }
        return total == 0 ? 0 : sum / Double(total)
    }
    var favoriteSurahs: Set<Int> {
        Set(favoriteSurahsRaw.split(separator: ",").compactMap { Int($0) })
    }
    func toggleFavoriteSurah(_ n: Int) {
        var set = favoriteSurahs
        if set.contains(n) { set.remove(n) } else { set.insert(n) }
        favoriteSurahsRaw = set.sorted().map(String.init).joined(separator: ",")
        haptic()
    }
    func setBookmark(surah: Int, ayah: Int) {
        bookmarkSurah = surah
        bookmarkAyah = ayah
        haptic(.medium)
    }
    /// Clears today's counters, tasks, streak, bookmark and favourites.
    /// Settings (city, theme, motion) are kept.
    func resetProgress() {
        donePrayersRaw = ""
        doneHistoryRaw = ""
        adhkarCountsRaw = "{}"
        adhkarProgress = 0
        tasbeehCount = 0
        tasbeehTotal = 0
        tasbeehRounds = 0
        bookmarkSurah = 1
        bookmarkAyah = 1
        favoriteSurahsRaw = ""
        objectWillChange.send()
    }
    /// Accent darkened enough to read as text on a light background
    /// (lime/gold/sky on cream were low contrast).
    func accentText(_ scheme: ColorScheme) -> Color {
        if scheme == .dark { return accent }
        let rgb = theme.rgb
        let f = 0.52
        return Color(red: rgb.0 * f, green: rgb.1 * f, blue: rgb.2 * f)
    }
    var profileInitial: String {
        let trimmed = profileName.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "ز" : String(trimmed.prefix(1))
    }
    func exportBackup() -> String {
        let dict: [String: String] = [
            "profileName": profileName, "cityName": cityName,
            "latitude": "\(latitude)", "longitude": "\(longitude)",
            "methodRaw": methodRaw, "madhabRaw": madhabRaw,
            "themeID": "\(themeID)", "appearance": appearance,
            "bookmarkSurah": "\(bookmarkSurah)", "bookmarkAyah": "\(bookmarkAyah)",
            "favoriteSurahsRaw": favoriteSurahsRaw,
            "doneHistoryRaw": doneHistoryRaw,
            "adhkarCountsRaw": adhkarCountsRaw, "adhkarDay": adhkarDay,
            "tasbeehTotal": "\(tasbeehTotal)", "tasbeehRounds": "\(tasbeehRounds)",
            "mushafFontSize": "\(mushafFontSize)", "fontScale": "\(fontScale)"
        ]
        if let data = try? JSONEncoder().encode(dict),
           let text = String(data: data, encoding: .utf8) { return text }
        return "{}"
    }
    @discardableResult
    func importBackup(_ text: String) -> Bool {
        guard let data = text.data(using: .utf8),
              let dict = try? JSONDecoder().decode([String: String].self, from: data),
              dict["cityName"] != nil else { return false }
        profileName = dict["profileName"] ?? profileName
        cityName = dict["cityName"] ?? cityName
        latitude = Double(dict["latitude"] ?? "") ?? latitude
        longitude = Double(dict["longitude"] ?? "") ?? longitude
        methodRaw = dict["methodRaw"] ?? methodRaw
        madhabRaw = dict["madhabRaw"] ?? madhabRaw
        themeID = Int(dict["themeID"] ?? "") ?? themeID
        appearance = dict["appearance"] ?? appearance
        bookmarkSurah = Int(dict["bookmarkSurah"] ?? "") ?? bookmarkSurah
        bookmarkAyah = Int(dict["bookmarkAyah"] ?? "") ?? bookmarkAyah
        favoriteSurahsRaw = dict["favoriteSurahsRaw"] ?? favoriteSurahsRaw
        doneHistoryRaw = dict["doneHistoryRaw"] ?? doneHistoryRaw
        adhkarCountsRaw = dict["adhkarCountsRaw"] ?? adhkarCountsRaw
        adhkarDay = dict["adhkarDay"] ?? adhkarDay
        tasbeehTotal = Int(dict["tasbeehTotal"] ?? "") ?? tasbeehTotal
        tasbeehRounds = Int(dict["tasbeehRounds"] ?? "") ?? tasbeehRounds
        mushafFontSize = Double(dict["mushafFontSize"] ?? "") ?? mushafFontSize
        fontScale = Double(dict["fontScale"] ?? "") ?? fontScale
        useCurrentLocation = false
        applySettingsChange()
        objectWillChange.send()
        return true
    }
    func bellOn(_ p: Prayer) -> Bool { !bellOffRaw.split(separator: ",").contains(Substring(p.rawValue)) }
    func toggleBell(_ p: Prayer) {
        var set = Set(bellOffRaw.split(separator: ",").map(String.init))
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        bellOffRaw = set.sorted().joined(separator: ",")
        Notifications.refreshAndSchedule(store: self)
        haptic()
    }
    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard mHaptics else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    func showToast(_ text: String) {
        withAnimation(motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation(self.motionOn ? .easeOut(duration: 0.25) : nil) { if self.toast == text { self.toast = nil } }
        }
    }
    func go(_ tab: Int) {
        haptic()
        withAnimation(motionOn ? .spring(response: 0.45, dampingFraction: 0.82) : nil) { self.tab = tab }
    }
    func syncShared() {
        SharedStore.saveLocation(latitude: latitude, longitude: longitude, cityName: cityName,
                                 timeZoneID: city.timeZone.identifier)
        SharedStore.defaults.set(methodRaw, forKey: SharedStore.Key.method)
        SharedStore.defaults.set(madhabRaw, forKey: SharedStore.Key.madhab)
        SharedStore.defaults.set(minuteAdjustment, forKey: SharedStore.Key.minuteAdjustment)
        let rgb = theme.rgb
        SharedStore.defaults.set(rgb.0, forKey: SharedStore.Key.accentRed)
        SharedStore.defaults.set(rgb.1, forKey: SharedStore.Key.accentGreen)
        SharedStore.defaults.set(rgb.2, forKey: SharedStore.Key.accentBlue)
        WidgetCenter.shared.reloadAllTimelines()
    }
    func applySettingsChange() {
        timesCache.removeAll()
        syncShared()
        Notifications.refreshAndSchedule(store: self)
    }
}

// MARK: - Palette (preview CSS variables, literal)
struct Palette {
    let bg: Color, ink: Color, muted: Color, card: Color, tile: Color, nav: Color, line: Color, row: Color
    static func of(_ scheme: ColorScheme) -> Palette {
        scheme == .dark
            ? Palette(bg: .black, ink: .white, muted: hexColor(0xAEAEB2), card: hexColor(0x1D1D1F),
                      tile: hexColor(0x212124), nav: hexColor(0x1D1D1F), line: hexColor(0x3A3A3C), row: hexColor(0x212124))
            : Palette(bg: hexColor(0xF4F4F2), ink: hexColor(0x0D0D0D), muted: hexColor(0x6F6F6A),
                      card: hexColor(0x101010), tile: .white, nav: hexColor(0x0D0D0D),
                      line: hexColor(0xE6E6E1), row: .white)
    }
}

struct ZFontModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    let size: Double
    let weight: Font.Weight
    let scale: Double
    var factor: Double {
        switch dynamicTypeSize {
        case .xSmall: return 0.88
        case .small: return 0.94
        case .medium: return 1
        case .large: return 1.06
        case .xLarge: return 1.13
        case .xxLarge: return 1.2
        case .xxxLarge: return 1.28
        default: return 1.36
        }
    }
    func body(content: Content) -> some View {
        content.font(.system(size: size * scale * factor, weight: weight, design: .rounded))
    }
}
extension View {
    func zFont(_ size: Double, _ weight: Font.Weight = .regular, scale: Double = 1) -> some View {
        modifier(ZFontModifier(size: size, weight: weight, scale: scale))
    }
}

// MARK: - Motion: BlurFade stagger, re-armed on every section entry.
// Pages stay alive (scroll/search state survives tab switches), so a
// card replays only when ITS page becomes the active tab, and never
// replays just because it scrolled off and back on.
private struct ZainPageKey: EnvironmentKey { static let defaultValue = -1 }
extension EnvironmentValues {
    var zainPage: Int {
        get { self[ZainPageKey.self] }
        set { self[ZainPageKey.self] = newValue }
    }
}
struct BlurFade: ViewModifier {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.zainPage) var page
    let index: Int
    @State private var shown = false
    @State private var playedForTab = -2
    func body(content: Content) -> some View {
        let level = reduceMotion ? "off" : store.motionLevel
        let full = level == "full"
        let active = level != "off"
        content
            .opacity(!active || shown ? 1 : 0)
            .blur(radius: !full || shown ? 0 : 8)
            .offset(y: !active || shown ? 0 : (full ? 26 : 10))
            .scaleEffect(!full || shown ? 1 : 0.97)
            .onAppear { playIfNeeded(active: active, full: full) }
            .onChange(of: store.tab) { _, _ in playIfNeeded(active: active, full: full) }
    }
    func playIfNeeded(active: Bool, full: Bool) {
        // Cards on hidden pages stay ready; they play on entry.
        guard page == -1 || page == store.tab else { shown = false; playedForTab = -2; return }
        guard playedForTab != store.tab else { return }
        playedForTab = store.tab
        guard active else { shown = true; return }
        shown = false
        let delay = min(Double(index) * (full ? 0.07 : 0.035), full ? 0.42 : 0.18)
        withAnimation(.spring(response: full ? 0.55 : 0.42, dampingFraction: 0.85)
            .delay(delay)) { shown = true }
    }
}
extension View {
    func blurFade(_ index: Int = 0) -> some View { modifier(BlurFade(index: index)) }
}

struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let enabled = UserDefaults.standard.string(forKey: "zain.motionLevel") != "off"
            && !UIAccessibility.isReduceMotionEnabled
        return configuration.label
            .scaleEffect(enabled && configuration.isPressed ? 0.94 : 1)
            .animation(enabled ? .spring(response: 0.3, dampingFraction: 0.65) : nil,
                       value: configuration.isPressed)
    }
}

// Mascot blob (preview hero mark) with blinking eyes + float
struct Mascot: View {
    @EnvironmentObject var store: Store
    var color: Color = .white
    var eyeColor: Color = .black
    var size: CGFloat = 74
    @State private var blink = false
    @State private var float = false
    @State private var alive = true
    var body: some View {
        ZStack {
            Circle().fill(color).frame(width: size * 0.72, height: size * 0.72).offset(x: -size * 0.16, y: size * 0.1)
            Circle().fill(color).frame(width: size * 0.62, height: size * 0.62).offset(x: size * 0.18, y: -size * 0.08)
            Circle().fill(color).frame(width: size * 0.8, height: size * 0.66).offset(y: size * 0.14)
            HStack(spacing: size * 0.16) {
                Capsule().fill(eyeColor).frame(width: size * 0.09, height: blink ? size * 0.02 : size * 0.2)
                Capsule().fill(eyeColor).frame(width: size * 0.09, height: blink ? size * 0.02 : size * 0.2)
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
        .offset(y: float && store.motionFull ? -5 : 0)
        .onAppear {
            alive = true
            guard store.motionFull && !UIAccessibility.isReduceMotionEnabled else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { float = true }
            blinkLoop()
        }
        .onDisappear { alive = false; float = false; blink = false }
    }
    func blinkLoop() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            withAnimation(.easeInOut(duration: 0.09)) { blink = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.easeInOut(duration: 0.09)) { blink = false }
                if store.motionFull && alive { blinkLoop() }
            }
        }
    }
}

@main
struct ZainApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(store.appearance == "dark" ? .dark :
                                      store.appearance == "light" ? .light : nil)
                .environment(\.layoutDirection, .rightToLeft)
                .onAppear { store.rolloverIfNeeded(); store.syncShared() }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    store.rolloverIfNeeded()
                    store.syncShared()
                    Notifications.refreshAndSchedule(store: store)
                }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                    store.rolloverIfNeeded()
                    Notifications.refreshAndSchedule(store: store)
                }
        }
    }
}

/// Toast overlay reused inside sheets too, so confirmations are not
/// hidden behind the tasbeeh / reader sheets.
struct ToastOverlay: View {
    @EnvironmentObject var store: Store
    var body: some View {
        if let toast = store.toast {
            VStack {
                Spacer()
                Text(toast).zFont(14, .bold)
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Capsule().fill(store.accent))
                    .shadow(radius: 12, y: 6)
                    .padding(.horizontal, 24).padding(.bottom, 104)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .allowsHitTesting(false)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @Namespace private var barNS
    @State private var showIntro = true
    @StateObject private var rootLocation = LocationHelper()

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack(alignment: .bottom) {
            pal.bg.ignoresSafeArea()
            if !showIntro {
                // All pages stay alive: scroll position, mushaf search
                // and the loaded mushaf survive tab switches.
                ZStack {
                    pageView(0) { HomeView() }
                    pageView(1) { AdhkarView() }
                    pageView(2) { MushafView() }
                    pageView(3) { TimesView() }
                    pageView(4) { SettingsView() }
                }
                tabBar(pal)
            }
            ToastOverlay()
            if showIntro {
                IntroView(pal: pal) {
                    withAnimation(store.motionOn ? .easeInOut(duration: 0.45) : nil) { showIntro = false }
                    Notifications.refreshAndSchedule(store: store, requestIfNeeded: true)
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(store.motionOn ? .spring(response: 0.45, dampingFraction: 0.85) : nil, value: store.tab)
        .onAppear { refreshCurrentLocation() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            refreshCurrentLocation()
        }
        .onChange(of: rootLocation.coordinate?.latitude) { _, _ in applyRootLocation() }
        .onChange(of: rootLocation.coordinate?.longitude) { _, _ in applyRootLocation() }
        .sheet(isPresented: $store.showTasbeeh) {
            ZStack(alignment: .topLeading) {
                Palette.of(scheme).bg.ignoresSafeArea()
                TasbeehView().environmentObject(store).padding(.top, 54)
                ToastOverlay().environmentObject(store)
                Button { store.showTasbeeh = false } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(Palette.of(scheme).ink)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Palette.of(scheme).tile))
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("إغلاق السبحة")
                .padding(.leading, 20).padding(.top, 18)
            }
            .environment(\.layoutDirection, .rightToLeft)
            .presentationDetents([.large])
        }
    }

    func pageView<Content: View>(_ index: Int,
                                 @ViewBuilder content: () -> Content) -> some View {
        content()
            .environment(\.zainPage, index)
            .opacity(store.tab == index ? 1 : 0)
            .allowsHitTesting(store.tab == index)
            .accessibilityHidden(store.tab != index)
            .zIndex(store.tab == index ? 1 : 0)
    }

    /// "Current location" must not go stale after travelling: refresh
    /// silently on launch/foreground when permission already exists.
    /// Never prompts here.
    func refreshCurrentLocation() {
        guard store.useCurrentLocation else { return }
        rootLocation.refreshAuthorization()
        if rootLocation.authorized { rootLocation.requestLocation() }
    }
    func applyRootLocation() {
        guard store.useCurrentLocation, let coordinate = rootLocation.coordinate else { return }
        let moved = abs(store.latitude - coordinate.latitude) > 0.01
            || abs(store.longitude - coordinate.longitude) > 0.01
        store.latitude = coordinate.latitude
        store.longitude = coordinate.longitude
        store.cityName = "موقعي الحالي"
        if moved { store.applySettingsChange() } else { store.syncShared() }
    }

    func tabBar(_ pal: Palette) -> some View {
        let items = [("house.fill", "الرئيسية"), ("book.fill", "الأذكار"),
                     ("book.pages.fill", "المصحف"), ("clock.fill", "المواقيت"),
                     ("gearshape.fill", "الإعدادات")]
        return HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { i in
                Button { store.go(i) } label: {
                    ZStack {
                        if store.tab == i {
                            Capsule().fill(store.accent)
                                .matchedGeometryEffect(id: "barInd", in: barNS)
                        }
                        VStack(spacing: 2) {
                            Image(systemName: items[i].0)
                                .font(.system(size: 19, weight: .bold))
                            Text(items[i].1).zFont(10, .heavy).lineLimit(1)
                        }
                        .foregroundColor(store.tab == i ? .black : .white.opacity(0.72))
                        .scaleEffect(store.tab == i && store.motionFull ? 1.06 : 1)
                    }
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel(items[i].1)
                .accessibilityAddTraits(store.tab == i ? [.isSelected] : [])
            }
        }
        .padding(7)
        .background(Capsule().fill(pal.nav).shadow(color: .black.opacity(0.28), radius: 22, y: 10))
        .overlay(Capsule().stroke(pal.line.opacity(0.9), lineWidth: 1))
        .padding(.horizontal, 22).padding(.bottom, 12)
    }
}

struct PageScroll<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 20) {
                content
                Color.clear.frame(height: 104)
            }
            .padding(.horizontal, 20).padding(.top, 12)
        }
    }
}

struct SectionTitle: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    let title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(title).zFont(19, .heavy).foregroundColor(Palette.of(scheme).ink)
            Spacer()
            if let action {
                Button(action) { onAction?() }
                    .zFont(13, .semibold).foregroundColor(Palette.of(scheme).muted)
            }
        }
    }
}

private var timeFormatters: [String: DateFormatter] = [:]
func timeText(_ date: Date, tz: TimeZone) -> String {
    if let f = timeFormatters[tz.identifier] { return f.string(from: date) }
    let f = DateFormatter()
    f.locale = Locale(identifier: "ar_EG"); f.timeZone = tz; f.dateFormat = "h:mm a"
    timeFormatters[tz.identifier] = f
    return f.string(from: date)
}
func countdownText(_ seconds: TimeInterval) -> String {
    let s = max(0, Int(seconds))
    return String(format: "%02d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
}

// MARK: - Intro, transferred from the approved preview
// (zyn-m-yn-lntrw) value by value: the icon square (base art with the
// letter dots and bar fill removed) enters 680ms BlurFade spring,
// the four letter dots pop one by one (zay, ya, ya, noon) at
// 380/540/660/800ms, the bar inside the square, the 28-tick ruler and
// the Arabic percent rise together 0 -> 62 only (the icon's own fill)
// from the right between 450 and 1700ms, the slogan BlurFades in at
// 1720ms, hard end 2200ms, tap to skip, static final frame when
// motion is off. Light: #f4f4f2 screen, lime square, black word,
// off-white dots/fill. Dark: #060706 screen, black square, white
// word, lime dots/fill.
struct IntroView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    let pal: Palette
    var onDone: () -> Void
    @State private var squareIn = false
    @State private var dotsIn = [false, false, false, false]
    @State private var counterIn = false
    @State private var sloganIn = false
    @State private var hintIn = false
    @State private var value: Double = 0
    @State private var finished = false

    private var dark: Bool { scheme == .dark }
    private var lime: Color { hexColor(0xCDEA3A) }
    private var dotColor: Color { dark ? lime : hexColor(0xFAFAF7) }
    private var ink: Color { dark ? hexColor(0xFAFAF7) : hexColor(0x0A0A0B) }
    private var screenBg: Color { dark ? hexColor(0x060706) : hexColor(0xF4F4F2) }
    private var rulerLit: Color { dark ? lime : hexColor(0x0A0A0B) }
    private var rulerOff: Color { ink.opacity(0.16) }

    // Letter dots on the icon's 1024 grid, in pop order:
    // zay, ya (right), ya (left), noon.
    private let dots: [(x: Double, y: Double, r: Double)] = [
        (723.6, 306.9, 30), (609.4, 579.6, 26.5),
        (545.0, 579.6, 26.5), (347.8, 319.5, 29.5)
    ]

    var body: some View {
        GeometryReader { geo in
            let side = min(238, max(0, geo.size.width - 48) * 0.68)
            ZStack {
                screenBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    square(side)
                    IntroCounter(value: value, lit: rulerLit, off: rulerOff, ink: ink)
                        .frame(width: side)
                        .padding(.top, 26)
                        .opacity(counterIn ? 1 : 0)
                        .offset(y: counterIn ? 0 : 14)
                    Text("أذكارك ومواقيتك، رفيقك كل يوم")
                        .zFont(19, .semibold)
                        .foregroundColor(ink)
                        .multilineTextAlignment(.center)
                        .padding(.top, 22)
                        .opacity(sloganIn ? 1 : 0)
                        .blur(radius: sloganIn ? 0 : 10)
                        .offset(y: sloganIn ? 0 : 16)
                    Text("اضغط على الشاشة للتخطي")
                        .zFont(12.5, .medium)
                        .foregroundColor(ink.opacity(0.5))
                        .padding(.top, 10)
                        .opacity(hintIn ? 1 : 0)
                        .offset(y: hintIn ? 0 : 14)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 24)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onAppear { play() }
    }

    func square(_ side: CGFloat) -> some View {
        let k = side / 1024
        return ZStack(alignment: .topLeading) {
            Image("IntroIcon")
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
            // Bar fill inside the square, anchored right, 0 -> 62%.
            IntroFill(value: value, color: dotColor, k: k)
            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .fill(dotColor)
                    .frame(width: dots[i].r * 2 * k, height: dots[i].r * 2 * k)
                    .scaleEffect(dotsIn[i] ? 1 : 0)
                    .opacity(dotsIn[i] ? 1 : 0)
                    .position(x: dots[i].x * k, y: dots[i].y * k)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side * 0.23, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: side * 0.23, style: .continuous)
                .stroke(dark ? Color.white.opacity(0.09) : Color.black.opacity(0.06),
                        lineWidth: 1)
        )
        .shadow(color: dark ? .black.opacity(0.7)
                             : Color(red: 120 / 255, green: 150 / 255, blue: 10 / 255).opacity(0.55),
                radius: 34, y: 20)
        .scaleEffect(squareIn ? 1 : 0.9)
        .blur(radius: squareIn ? 0 : 16)
        .opacity(squareIn ? 1 : 0)
        .offset(y: squareIn ? 0 : 30)
    }

    func play() {
        let reduce = UIAccessibility.isReduceMotionEnabled
        if store.motionLevel == "light" && !reduce {
            // Light: gentle fade, no blur/pop, shorter.
            withAnimation(.easeOut(duration: 0.45)) { squareIn = true }
            dotsIn = [true, true, true, true]
            withAnimation(.easeOut(duration: 0.45).delay(0.15)) { counterIn = true }
            withAnimation(.easeInOut(duration: 0.8).delay(0.25)) { value = 62 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                withAnimation(.easeOut(duration: 0.4)) { sloganIn = true; hintIn = true }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { finish() }
            return
        }
        guard store.motionOn && !reduce else {
            squareIn = true; dotsIn = [true, true, true, true]
            counterIn = true; sloganIn = true; hintIn = true; value = 62
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { finish() }
            return
        }
        withAnimation(.spring(response: 0.68, dampingFraction: 0.72)) { squareIn = true }
        let delays = [0.38, 0.54, 0.66, 0.80]
        for i in 0..<4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delays[i]) {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) { dotsIn[i] = true }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.55)) { counterIn = true }
        }
        withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: 1.25).delay(0.45)) { value = 62 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.72) {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.6)) { sloganIn = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.95) {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.5)) { hintIn = true }
        }
        // Hard end at 2.2s, as in the preview: entry can never hang.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { finish() }
    }

    func finish() {
        guard !finished else { return }
        finished = true
        store.haptic()
        onDone()
    }
}

// The icon bar's fill: track x262 y760 w500 h52 on the 1024 grid,
// anchored at the right edge (x762) and growing leftwards.
struct IntroFill: View, Animatable {
    var value: Double
    let color: Color
    let k: CGFloat
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    var body: some View {
        let w = max(0, 500 * value / 100) * k
        Capsule()
            .fill(color)
            .frame(width: w, height: 52 * k)
            .position(x: (762 - 500 * value / 200) * k, y: 786 * k)
            .opacity(value > 0.5 ? 1 : 0)
    }
}

// Percent (Arabic-Indic digits) on the right, 28-tick ruler filling
// right to left, head tick taller — one value drives all three.
struct IntroCounter: View, Animatable {
    var value: Double
    let lit: Color
    let off: Color
    let ink: Color
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    var body: some View {
        let litCount = Int((28 * value / 100).rounded())
        HStack(spacing: 12) {
            Text(arabicPercent(Int(value.rounded())))
                .zFont(15, .bold)
                .foregroundColor(ink)
                .frame(minWidth: 44, alignment: .trailing)
            HStack(spacing: 3) {
                ForEach(0..<28, id: \.self) { i in
                    // RTL row: i = 0 is the rightmost tick; lit ticks
                    // fill right to left, head is the leftmost lit one.
                    let isLit = i < litCount
                    let isHead = litCount > 0 && i == litCount - 1
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isLit ? lit : off)
                        .frame(maxWidth: .infinity)
                        .frame(height: isHead ? 22 : 14)
                }
            }
            .frame(height: 22, alignment: .center)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

func arabicPercent(_ n: Int) -> String {
    let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
    return String(String(n).map { ch in
        ch.isNumber ? digits[Int(String(ch)) ?? 0] : ch
    }) + "٪"
}
