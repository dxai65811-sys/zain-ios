import SwiftUI
import UIKit
import UserNotifications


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
        FajrPalette(id: 0, name: "أخضر فجر وكهرماني", primary: hexColor(0x0E4A36), accent: hexColor(0xE39A2D))
    ]
}

final class Store: ObservableObject {
    // Appearance / fonts
    @AppStorage("fajr.appearance") var appearance = "light"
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
    @AppStorage("fajr.prayedUpdated") var prayedUpdated = 0.0
    @AppStorage("fajr.bookmarkSurah") var bookmarkSurah = 1
    @AppStorage("fajr.bookmarkAyah") var bookmarkAyah = 1
    @AppStorage("fajr.tasbeehPhrase") var tasbeehPhrase = 0
    @AppStorage("fajr.tasbeehTarget") var tasbeehTarget = 33
    @AppStorage("fajr.tasbeehTotal") var tasbeehTotal = 0
    @AppStorage("fajr.tasbeehCurrent") var tasbeehCurrent = 0
    @AppStorage("fajr.adhkarCategoryChosen") var adhkarCategoryChosen = false
    @AppStorage("fajr.timeZoneID") var timeZoneID = ""
    // Widgets (1.1)
    @AppStorage("fajr.widget.showCountdown") var widgetShowCountdown = true
    @AppStorage("fajr.widget.showHijri") var widgetShowHijri = true
    @AppStorage("fajr.widget.style") var widgetStyle = "solid"
    @AppStorage("fajr.widget.liveActivity") var widgetLiveActivity = false
    @AppStorage("fajr.barStyle") var barStyle = "google" // google (default, Sakina-style) / fajr glass option
    @AppStorage("fajr.interfaceStyle") var interfaceStyle = "classic" // classic / liquidGlass
    @AppStorage("fajr.liquidTint") var liquidTint = "dawn"
    @AppStorage("fajr.liquidBar") var liquidBar = "google" // google / fajr glass, inside Liquid Glass
    @AppStorage("fajr.homeOrder") var homeOrderRaw = "prayers,noor,achievement,duas,quick,studio"

    @AppStorage("fajr.m.power") var motionPower = 70.0
    @AppStorage("fajr.adhkarCounts") var adhkarCountsRaw = ""
    @AppStorage("fajr.tasbeehToday") var tasbeehToday = 0
    @AppStorage("fajr.tasbeehDay") var tasbeehDay = ""
    @AppStorage("fajr.tasbeehRounds") var tasbeehRounds = 0
    @AppStorage("fajr.streak") var streakCount = 0
    @AppStorage("fajr.streakDay") var streakDay = ""
    @AppStorage("fajr.wardPercent") var wardPercent = 0.0
    @AppStorage("fajr.wardDay2") var wardDay2 = ""
    @AppStorage("fajr.favSurahs") var favSurahsRaw = ""
    @AppStorage("fajr.adhkarVisited") var adhkarVisited = false
    @AppStorage("fajr.mushaf.transliteration") var showSurahTransliteration = true
    @AppStorage("fajr.mushaf.progress") var readProgressRaw = ""

    @Published var tab = 0
    @Published var previousTab = 0
    @Published var showSearch = false
    @Published var showAssistant = false
    @Published var showStudio = false
    @Published var studioKind = 0
    @Published var selectedAyahText: String? = nil
    @Published var selectedAyahSource: String? = nil
    @Published var focusWard = false
    @Published var focusAdhkarCategory: Int? = nil
    @Published var adhkarCategory = 0
    @Published var requestedSurah: Int? = nil
    @Published var toasts: [ToastItem] = []
    @Published var innerPageCount = 0
    @Published var openSettingsPage: String? = nil
    @Published var replayIntro = false
    @Published var introFinished = false

    var isLiquidGlass: Bool { interfaceStyle == "liquidGlass" }
    var palette: FajrPalette { FajrPalette.all[min(max(paletteID, 0), FajrPalette.all.count - 1)] }
    var method: CalculationMethod { CalculationMethod(rawValue: methodRaw) ?? .egyptian }
    var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .standard }
    var city: CityPreset { CityPreset(name: cityName, latitude: latitude, longitude: longitude, timeZoneID: timeZoneID.isEmpty ? nil : timeZoneID) }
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
        if set.contains(p.rawValue) {
            set.remove(p.rawValue)
            bellOffRaw = set.sorted().joined(separator: ",")
            // Turning a bell on must actually ring: enable the master
            // alarm and ask for notification permission if needed.
            alarmOn = true
            Notifications.requestAndReschedule(store: self)
        } else {
            set.insert(p.rawValue)
            bellOffRaw = set.sorted().joined(separator: ",")
            Notifications.reschedule(store: self)
        }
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
        prayedUpdated = Date().timeIntervalSince1970
        haptic()
        syncWidgets()
    }
    func salawatToday() -> Int { salawatDay == todayKey() ? salawatCount : 0 }
    func addSalawat() {
        if salawatDay != todayKey() { salawatDay = todayKey(); salawatCount = 0 }
        salawatCount += 1
        haptic()
        syncWidgets()
        if salawatCount == salawatGoal { showToast(tr("أتممت هدف الصلاة على النبي ﷺ اليوم")) }
    }
    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard hapticsOn else { return }
        let s: UIImpactFeedbackGenerator.FeedbackStyle =
            hapticStrength == "light" ? .light : (hapticStrength == "strong" ? .heavy : style)
        UIImpactFeedbackGenerator(style: s).impactOccurred()
    }
    func showToast(_ text: String, undo: (() -> Void)? = nil) {
        let item = ToastItem(text: text, undo: undo)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
            toasts.append(item)
            if toasts.count > 3 { toasts.removeFirst(toasts.count - 3) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                self.toasts.removeAll { $0.id == item.id }
            }
        }
    }
    func dismissToast(_ item: ToastItem) {
        withAnimation { toasts.removeAll { $0.id == item.id } }
    }
    // Adhkar counts persisted per category/item
    func adhkarCount(category: String, index: Int) -> Int {
        for part in adhkarCountsRaw.split(separator: ",") {
            let kv = part.split(separator: ":")
            if kv.count == 2, kv[0] == Substring("\(category)-\(index)") { return Int(kv[1]) ?? 0 }
        }
        return 0
    }
    func setAdhkarCount(_ value: Int, category: String, index: Int) {
        var dict: [String: Int] = [:]
        for part in adhkarCountsRaw.split(separator: ",") {
            let kv = part.split(separator: ":")
            if kv.count == 2 { dict[String(kv[0])] = Int(kv[1]) ?? 0 }
        }
        dict["\(category)-\(index)"] = value
        adhkarCountsRaw = dict.filter { $0.value > 0 }
            .map { "\($0.key):\($0.value)" }.sorted().joined(separator: ",")
    }
    func tasbeehTodayCount() -> Int { tasbeehDay == todayKey() ? tasbeehToday : 0 }
    func addTasbeeh() {
        if tasbeehDay != todayKey() { tasbeehDay = todayKey(); tasbeehToday = 0 }
        tasbeehToday += 1
        tasbeehTotal += 1
    }
    func markStreakDay() {
        let today = todayKey()
        guard streakDay != today else { return }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = city.timeZone
        let yesterday = cal.date(byAdding: .day, value: -1, to: Date())
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = city.timeZone
        streakCount = (yesterday.map { f.string(from: $0) } == streakDay) ? streakCount + 1 : 1
        streakDay = today
    }
    func wardToday() -> Double { wardDay2 == todayKey() ? wardPercent : 0 }
    func setWardToday(_ value: Double) { wardDay2 = todayKey(); wardPercent = value }
    func isFavSurah(_ n: Int) -> Bool {
        favSurahsRaw.split(separator: ",").contains(Substring(String(n)))
    }
    func toggleFavSurah(_ n: Int) {
        var set = Set(favSurahsRaw.split(separator: ",").map(String.init))
        if set.contains(String(n)) { set.remove(String(n)) } else { set.insert(String(n)) }
        favSurahsRaw = set.sorted().joined(separator: ",")
    }
    /// Furthest ayah reached per surah, stored as "surah:ayah,surah:ayah".
    func readProgress(surah: Int) -> Int {
        for part in readProgressRaw.split(separator: ",") {
            let kv = part.split(separator: ":")
            if kv.count == 2, Int(kv[0]) == surah { return Int(kv[1]) ?? 0 }
        }
        return 0
    }
    func recordReadProgress(surah: Int, ayah: Int) {
        guard ayah > readProgress(surah: surah) else { return }
        var entries: [String] = []
        for part in readProgressRaw.split(separator: ",") {
            let kv = part.split(separator: ":")
            if kv.count == 2, Int(kv[0]) != surah { entries.append(String(part)) }
        }
        entries.append("\(surah):\(ayah)")
        readProgressRaw = entries.sorted().joined(separator: ",")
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
            s = s.replacingOccurrences(of: "AM", with: tr("ص")).replacingOccurrences(of: "PM", with: tr("م"))
            return s
        }
        return f.string(from: date)
    }
    func t(_ key: String) -> String { L10n.t(key, lang) }

    /// One achievement formula for the home card and the studio card.
    var achievement: (value: Double, prayed: Int, adhkar: Double, tasbeeh: Int) {
        let prayed = Prayer.allCases.filter { $0.isPrayer && self.prayed($0) }.count
        let adhkar = FajrData.categories.indices.map { index in
            let items = FajrData.categories[index].items
            guard !items.isEmpty else { return 0.0 }
            let done = items.indices.filter {
                adhkarCount(category: FajrData.categories[index].id, index: $0)
                    >= items[$0].count
            }.count
            return Double(done) / Double(items.count)
        }.max() ?? 0
        let tasbeeh = min(tasbeehTodayCount(), 33)
        let value = Double(prayed) / 5 * 0.30 + adhkar * 0.25
            + Double(tasbeeh) / 33 * 0.20 + wardToday() * 0.25
        return (min(max(value, 0), 1), prayed, adhkar, tasbeeh)
    }
}

// MARK: - Card motion (packages-site entrance transferred natively:
// rise 30pt, blur 7, scale .94, stagger 0.07s, spring overshoot;
// re-armed on section entry and after the intro, never under it)

struct ToastItem: Identifiable {
    let id = UUID()
    let text: String
    let undo: (() -> Void)?
}

struct CardMotion: ViewModifier {
    @EnvironmentObject var store: Store
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    @Environment(\.fajrTabIndex) private var tabIndex
    let index: Int
    @State private var progress = 0.0
    @State private var armTask: Task<Void, Never>?

    private var isCurrentTab: Bool { tabIndex < 0 || tabIndex == store.tab }

    func body(content: Content) -> some View {
        let active = store.motionActive && store.mCards
        let travel = 30 * store.motionPower / 70
        let remaining = active ? 1 - progress : 0
        return content
            .opacity(active ? progress : 1)
            .offset(y: remaining * travel)
            .scaleEffect(1 - remaining
                         * (interfaceStyle == "liquidGlass" ? 0.06 : 0.03))
            .blur(radius: remaining
                  * (interfaceStyle == "liquidGlass" ? 7 : 3))
            .onAppear {
                // Cards inside the paged TabView appear before their
                // section is ever shown, and the first page appears
                // under the intro. Arming then burned the whole
                // entrance unseen, which read as "no motion at all".
                // A neighbouring page waits part-entered, so swiping
                // towards it never reveals a blank page.
                if isCurrentTab { arm() } else { reset(to: 0.25) }
            }
            .onDisappear {
                armTask?.cancel()
                progress = 0
            }
            .onChange(of: store.tab) { newTab in
                if tabIndex < 0 || tabIndex == newTab {
                    reset(to: 0.25)
                    arm()
                } else {
                    armTask?.cancel()
                    reset(to: 0.25)
                }
            }
            .onChange(of: store.introFinished) { finished in
                if finished && isCurrentTab { reset(to: 0); arm() }
            }
            .onChange(of: store.interfaceStyle) { _ in
                reset(to: 0.25)
                if isCurrentTab { arm() }
            }
            .onChange(of: store.motionOn) { _ in arm() }
            .onChange(of: store.mCards) { _ in arm() }
    }

    private func reset(to value: Double) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { progress = value }
    }

    private func arm() {
        armTask?.cancel()
        guard store.motionActive && store.mCards else { progress = 1; return }
        guard store.introFinished else { reset(to: 0); return }
        // Packages-site entrance transferred natively: BlurFade /
        // AnimatedContent rise with blur and scale, staggered card
        // by card, on a spring with a slight overshoot.
        let delay = Double(min(index, 10)) * 0.07 * store.speedFactor
        let response = 0.68 * store.speedFactor
        armTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 30_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: response,
                                  dampingFraction: 0.80)
                .delay(delay)) { progress = 1 }
        }
    }
}

extension View {
    func cardMotion(_ index: Int) -> some View { modifier(CardMotion(index: index)) }
}

struct PressStyle: ButtonStyle {
    @EnvironmentObject var store: Store
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && store.motionActive && store.mPress
        configuration.label
            .scaleEffect(pressed ? (interfaceStyle == "liquidGlass" ? 0.97 : 0.985) : 1)
            .brightness(pressed && interfaceStyle == "liquidGlass" ? 0.06 : 0)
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
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = store.city.timeZone
        // Collect every candidate first, then keep the nearest ones:
        // iOS caps pending requests at 64, and filling day by day used
        // to starve later days and the wake/qiyam alarms entirely.
        var events: [(id: String, date: Date, title: String, body: String)] = []
        if store.alarmOn {
            for dayOffset in 0..<10 {
                guard let day = cal.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
                let times = store.times(on: day)
                for (prayer, time) in times.ordered where prayer.isPrayer && store.bellOn(prayer) {
                    events.append(("fajr-\(dayOffset)-\(prayer.rawValue)", time,
                                   store.tr("حان وقت صلاة \(store.t(prayer.rawValue))"),
                                   "\(store.tr(store.cityName)) • \(store.timeString(time))"))
                    if store.remindBefore > 0 {
                        events.append(("fajr-b-\(dayOffset)-\(prayer.rawValue)",
                                       time.addingTimeInterval(Double(-store.remindBefore) * 60),
                                       store.tr("صلاة \(store.t(prayer.rawValue)) بعد \(store.remindBefore) دقيقة"),
                                       store.salawatText))
                    }
                    if store.iqamaOn {
                        events.append(("fajr-i-\(dayOffset)-\(prayer.rawValue)",
                                       time.addingTimeInterval(Double(store.iqamaMinutes) * 60),
                                       store.tr("إقامة صلاة \(store.t(prayer.rawValue))"),
                                       store.tr(store.cityName)))
                    }
                }
                if store.fajrWake, let fajr = times.times[.fajr] {
                    events.append(("fajr-wake-\(dayOffset)", fajr.addingTimeInterval(-30 * 60),
                                   store.tr("استيقظ لصلاة الفجر"), store.tr("الفجر بعد ٣٠ دقيقة")))
                }
                if store.qiyamAlarm, let fajr = times.times[.fajr] {
                    events.append(("fajr-qiyam-\(dayOffset)", fajr.addingTimeInterval(-90 * 60),
                                   store.tr("وقت قيام الليل"),
                                   store.tr("ركعتان في جوف الليل خير من الدنيا وما فيها")))
                }
            }
        }
        let now = Date()
        let budget = store.salawatOn ? 59 : 60
        for event in events.filter({ $0.date > now }).sorted(by: { $0.date < $1.date }).prefix(budget) {
            add(id: event.id, at: event.date, title: event.title, body: event.body,
                timeZone: store.city.timeZone)
        }
        if store.salawatOn {
            let content = UNMutableNotificationContent()
            content.title = store.tr("الصلاة على النبي ﷺ")
            content.body = store.salawatText
            content.sound = .default
            let interval: TimeInterval = store.salawatRepeat == "30m" ? 1800
                : (store.salawatRepeat == "2h" ? 7200 : 3600)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: true)
            center.add(UNNotificationRequest(identifier: "fajr-salawat",
                                             content: content, trigger: trigger))
        }
    }
    private static func add(id: String, at date: Date, title: String, body: String,
                            timeZone: TimeZone) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        var comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        comps.timeZone = timeZone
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
                .environment(\.layoutDirection, store.lang == "ar" ? .rightToLeft : .leftToRight)
                .preferredColorScheme(store.appearance == "dark" ? .dark
                                      : (store.appearance == "light" ? .light : nil))
                .tint(DS.green700)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @State private var showIntro = true

    private var titles: [(String, String)] {
        [(store.tr("صباح النور"), store.tr("\(store.cityName) · رفيقك من الفجر إلى العشاء")),
         (store.tr("المواقيت"), store.tr("صلوات اليوم والقبلة")),
         (store.tr("المصحف"), store.tr("بحث وقراءة ووِرد يومي")),
         (store.tr("الأذكار"), store.tr("حصنك في الصباح والمساء")),
         (store.tr("الإعدادات"), store.tr("المظهر والحركة والمنبهات"))]
    }

    var body: some View {
        let theme = Theme(scheme: scheme)
        ZStack {
            if store.isLiquidGlass {
                LiquidGlassBackground(scheme: scheme, tint: store.liquidTint,
                                      animated: store.motionActive)
            } else {
                theme.bg.ignoresSafeArea()
            }
            VStack(spacing: 0) {
                header(theme)
                TabView(selection: $store.tab) {
                    HomeView().tag(0)
                        .environment(\.fajrTabIndex, 0)
                    PrayerTimesView().tag(1)
                        .environment(\.fajrTabIndex, 1)
                    MushafView().tag(2)
                        .environment(\.fajrTabIndex, 2)
                    AdhkarView().tag(3)
                        .environment(\.fajrTabIndex, 3)
                    SettingsView().tag(4)
                        .environment(\.fajrTabIndex, 4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(store.motionActive && store.mPage
                           ? .spring(response: 0.42, dampingFraction: 0.9) : nil,
                           value: store.tab)
            }
            .background(store.isLiquidGlass ? Color.clear : theme.bg)
            if store.innerPageCount == 0 && !store.focusWard && store.focusAdhkarCategory == nil {
                VStack {
                    Spacer()
                    Group {
                        if store.isLiquidGlass {
                            if store.liquidBar == "fajr" { FajrTabBar() }
                            else { LiquidGlassTabBar() }
                        }
                        else if store.barStyle == "fajr" { FajrTabBar() }
                        else { GoogleNavBar() }
                    }
                        .padding(.bottom, 12)
                }
                .ignoresSafeArea(.keyboard)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if !store.toasts.isEmpty {
                VStack(spacing: 8) {
                    ForEach(store.toasts) { item in
                        HStack(spacing: 12) {
                            Image(systemName: "sparkles")
                                .foregroundColor(DS.amberLight)
                            Text(item.text).font(store.font(14, .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if let undo = item.undo {
                                Button(store.tr("تراجع")) { undo(); store.dismissToast(item) }
                                    .font(store.font(14, .bold))
                                    .foregroundColor(DS.amberLight)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(store.isLiquidGlass ? DS.green900.opacity(0.72) : DS.green900)
                            .shadow(color: Color.black.opacity(0.25), radius: 14, y: 6))
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    Spacer()
                }
                .padding(.horizontal, 18).padding(.top, 8)
                .zIndex(20)
            }
            if store.focusWard {
                WardFocusView().liquidSheetBackground().zIndex(30)
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
            }
            if let category = store.focusAdhkarCategory {
                AdhkarFocusView(categoryIndex: category).liquidSheetBackground().zIndex(30)
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
            }
            if showIntro {
                FajrIntroView {
                    store.introFinished = true
                    withAnimation(.easeOut(duration: 0.35)) { showIntro = false }
                    Notifications.requestAndReschedule(store: store)
                }
                .zIndex(40)
                .transition(.opacity)
            }
        }
        .environment(\.fajrInterfaceStyle, store.interfaceStyle)
        .environment(\.fajrLiquidTint, store.liquidTint)
        .sheet(isPresented: $store.showSearch) {
            QuickSearchSheet()
                .environment(\.fajrInterfaceStyle, store.interfaceStyle)
                .environment(\.fajrLiquidTint, store.liquidTint)
        }
        .sheet(isPresented: $store.showAssistant) {
            AssistantSheet()
                .environment(\.fajrInterfaceStyle, store.interfaceStyle)
                .environment(\.fajrLiquidTint, store.liquidTint)
        }
        .fullScreenCover(isPresented: $store.showStudio) {
            StudioSheet()
                .environment(\.fajrInterfaceStyle, store.interfaceStyle)
                .environment(\.fajrLiquidTint, store.liquidTint)
        }
        .onChange(of: store.tab) { newTab in
            if newTab == 3 { store.adhkarVisited = true }
            store.previousTab = newTab
        }
        .onAppear {
            store.syncWidgets()
        }
        .onChange(of: store.replayIntro) { replay in
            if replay {
                store.replayIntro = false
                store.introFinished = false
                withAnimation(.easeIn(duration: 0.2)) { showIntro = true }
            }
        }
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
        }
    }

    private func header(_ theme: Theme) -> some View {
        if store.isLiquidGlass {
            return AnyView(liquidGlassHeader(theme))
        }
        return AnyView(classicHeader(theme))
    }

    private func classicHeader(_ theme: Theme) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(LinearGradient(colors: [DS.green700, DS.green950],
                                             startPoint: .top, endPoint: .bottom))
                    .frame(width: 42, height: 42)
                Text(store.tr("ف")).font(store.font(16, .bold)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(titles[store.tab].0).font(store.font(21, .bold))
                    .foregroundColor(theme.ink)
                Text(titles[store.tab].1).font(store.font(12.5))
                    .foregroundColor(theme.ink2)
            }
            .id(store.tab)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
            Spacer()
            headerButton("magnifyingglass", theme) { store.showSearch = true }
            headerButton("sparkles", theme) { store.showAssistant = true }
        }
        .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
        .background(theme.bg)
        .animation(store.motionActive && store.mPage
                   ? .spring(response: 0.5, dampingFraction: 0.82) : nil,
                   value: store.tab)
    }

    private func liquidGlassHeader(_ theme: Theme) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [DS.amberLight, DS.green600, hexColor(0x2A7FFF)],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                    .frame(width: 46, height: 46)
                    .overlay(Circle().stroke(Color.white.opacity(0.72), lineWidth: 1))
                    .shadow(color: DS.green700.opacity(0.28), radius: 10, y: 5)
                Text(store.tr("ف")).font(store.font(17, .bold)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(titles[store.tab].0).font(store.font(21, .bold))
                    .foregroundColor(theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.82)
                Text(titles[store.tab].1).font(store.font(12.5))
                    .foregroundColor(theme.ink2)
                    .lineLimit(1).minimumScaleFactor(0.82)
            }
            .id(store.tab)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
            Spacer(minLength: 4)
            headerButton("magnifyingglass", theme) { store.showSearch = true }
            headerButton("sparkles", theme) { store.showAssistant = true }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .liquidGlassSurface(radius: 30, scheme: theme.scheme)
        .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 6)
        .animation(store.motionActive && store.mPage
                   ? .spring(response: 0.5, dampingFraction: 0.82) : nil,
                   value: store.tab)
    }

    private func headerButton(_ icon: String, _ theme: Theme,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(theme.ink)
                .frame(width: 42, height: 42)
                .background(
                    Circle().fill(store.isLiquidGlass
                                  ? Color.white.opacity(theme.dark ? 0.16 : 0.48)
                                  : theme.surface)
                        .overlay(Circle().stroke(store.isLiquidGlass
                                                 ? Color.white.opacity(theme.dark ? 0.24 : 0.70)
                                                 : theme.border, lineWidth: 1)))
        }
        .buttonStyle(PressStyle())
    }

}
