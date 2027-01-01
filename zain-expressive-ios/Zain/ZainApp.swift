import SwiftUI
import UIKit
import Combine
import WidgetKit
import UserNotifications
import BackgroundTasks

// Zain 4.0 — "mimo" system from the approved preview
// (zyn-m-yn-lnzm-ljdyd): light #f4f4f2 / black dark, lime accent,
// black active-task card, boards, floating black bar, motion system
// (BlurFade stagger, spring bar indicator, press physics) recreated
// natively in SwiftUI with the preview's own values.

/// Arabic-Indic digits for surah/juz/ayah/count numerals, matching
/// the dates and references (western digits stay in the countdown).
func arNum(_ n: Int) -> String {
    let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
    return String(String(n).map { ch in
        ch.isNumber ? digits[Int(String(ch)) ?? 0] : ch
    })
}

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
    @AppStorage("zain.timeZoneID") var timeZoneID = "Africa/Cairo"
    @AppStorage("zain.adhkarSound") var adhkarSound = "system"
    @AppStorage("zain.hijriAdjustment") var hijriAdjustment = 0
    @AppStorage("zain.prevCityName") var prevCityName = ""
    @AppStorage("zain.prevLat") var prevLatitude = 0.0
    @AppStorage("zain.prevLon") var prevLongitude = 0.0
    @AppStorage("zain.prevTimeZoneID") var prevTimeZoneID = ""
    @Published var notifAuthorized: Bool? = nil
    private var timesCache: [String: DayPrayerTimes] = [:]

    @Published var tab = 0
    @Published var adhkarCat = 0 // 0 morning 1 evening 2 after 3 duas
    @Published var toast: String? = nil
    @Published var showTasbeeh = false
    /// Settings -> Mushaf requests (favourites tab / open bookmark).
    @Published var mushafTabRequest: Int? = nil
    @Published var openBookmarkRequest = false

    var theme: ZainTheme { ZainTheme.all[min(max(themeID, 0), 5)] }
    var accent: Color { theme.accent }
    var method: CalculationMethod { CalculationMethod(rawValue: methodRaw) ?? .egyptian }
    var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .standard }
    var city: CityPreset {
        // The zone is persisted with the city itself, never re-derived
        // from the name alone (Taif/Dammam/Sharjah fell back to Cairo).
        let zone = TimeZone(identifier: timeZoneID) != nil
            ? timeZoneID : CityPreset.timeZoneID(forCityName: cityName)
        return CityPreset(name: cityName, latitude: latitude,
                          longitude: longitude, timeZoneID: zone)
    }
    /// Remember the chosen city before switching to current location,
    /// so a denied permission restores it instead of mixing places.
    func beginCurrentLocation() {
        if !useCurrentLocation && cityName != "موقعي الحالي" {
            prevCityName = cityName; prevLatitude = latitude
            prevLongitude = longitude; prevTimeZoneID = timeZoneID
        }
        useCurrentLocation = true
    }
    func cancelCurrentLocation() {
        useCurrentLocation = false
        if !prevCityName.isEmpty {
            cityName = prevCityName; latitude = prevLatitude
            longitude = prevLongitude
            timeZoneID = prevTimeZoneID.isEmpty
                ? CityPreset.timeZoneID(forCityName: prevCityName) : prevTimeZoneID
        }
        applySettingsChange()
    }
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
    @AppStorage("zain.lastRolloverAt") var lastRolloverAt = 0.0
    func rolloverIfNeeded() {
        let today = dayKeyInCity()
        // Travelling / switching city across a date line changes the
        // day key within hours; that must not wipe today's progress.
        // Only a real new day (~20h+ since the last rollover) clears.
        let now = Date().timeIntervalSince1970
        let travelOnly = lastRolloverAt > 0 && now - lastRolloverAt < 20 * 3600
            && (doneDay != today || adhkarDay != today || tasbeehDay != today)
        if travelOnly {
            doneDay = today; adhkarDay = today; tasbeehDay = today
            objectWillChange.send()
            return
        }
        var changed = false
        if doneDay != today {
            doneDay = today; donePrayersRaw = ""; changed = true
        }
        if adhkarDay != today {
            adhkarDay = today; adhkarCountsRaw = "{}"; adhkarProgress = 0
            changed = true
        }
        if tasbeehDay != today {
            tasbeehDay = today; tasbeehTotal = 0; tasbeehRounds = 0
            tasbeehCount = 0; changed = true
        }
        pruneHistory()
        if changed {
            lastRolloverAt = now
            objectWillChange.send()
        }
    }
    private var historyCache: (raw: String, set: Set<String>)? = nil
    var doneHistory: Set<String> {
        if let cache = historyCache, cache.raw == doneHistoryRaw { return cache.set }
        let set = Set(doneHistoryRaw.split(separator: ",").map(String.init))
        historyCache = (doneHistoryRaw, set)
        return set
    }
    func pruneHistory() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = city.timeZone
        let cutoff = cal.date(byAdding: .day, value: -400, to: Date()) ?? Date()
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
    private var doneCache: (raw: String, set: Set<String>)? = nil
    var donePrayers: Set<String> {
        if let cache = doneCache, cache.raw == donePrayersRaw { return cache.set }
        let set = Set(donePrayersRaw.split(separator: ",").map(String.init))
        doneCache = (donePrayersRaw, set)
        return set
    }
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
    private var countsCache: (raw: String, day: String, counts: [String: Int])? = nil
    var adhkarCounts: [String: Int] {
        get {
            // Cached decode: progress math reads this dozens of times
            // per render and used to re-decode JSON every read.
            if let cache = countsCache, cache.raw == adhkarCountsRaw,
               cache.day == adhkarDay { return cache.counts }
            guard adhkarDay == dayKeyInCity(),
                  let data = adhkarCountsRaw.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([String: Int].self, from: data)
            else { return [:] }
            countsCache = (adhkarCountsRaw, adhkarDay, decoded)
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
        let list: [DhikrItem]
        switch cat {
        case 1: list = AdhkarData.evening
        case 2: list = AdhkarData.afterPrayer
        case 3: list = AdhkarData.duas
        default: list = AdhkarData.morning
        }
        let cap = index >= 0 && index < list.count ? list[index].count : 0
        var counts = adhkarCounts
        counts["v2-\(cat)-\(index)"] = min(max(0, value), cap)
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
        // Equal weight per CATEGORY (morning/evening/after/duas),
        // equal weight per dhikr inside it.
        var categorySum = 0.0; var categories = 0
        for (cat, list) in lists.enumerated() where !list.isEmpty {
            let inner = list.indices.reduce(0.0) {
                $0 + min(Double(adhkarCount(cat: cat, index: $1))
                         / Double(max(list[$1].count, 1)), 1)
            } / Double(list.count)
            categorySum += inner; categories += 1
        }
        return categories == 0 ? 0 : categorySum / Double(categories)
    }
    private var favoritesCache: (raw: String, set: Set<Int>)? = nil
    var favoriteSurahs: Set<Int> {
        if let cache = favoritesCache, cache.raw == favoriteSurahsRaw { return cache.set }
        let set = Set(favoriteSurahsRaw.split(separator: ",").compactMap { Int($0) })
        favoritesCache = (favoriteSurahsRaw, set)
        return set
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
        let f = 0.42
        return Color(red: rgb.0 * f, green: rgb.1 * f, blue: rgb.2 * f)
    }
    var profileInitial: String {
        let trimmed = profileName.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "ز" : String(trimmed.prefix(1))
    }
    /// Complete backup: progress AND every setting. Precise current
    /// coordinates are rounded to ~1 km so sharing a backup does not
    /// share an exact location.
    func exportBackup() -> String {
        let lat = useCurrentLocation ? (latitude * 100).rounded() / 100 : latitude
        let lon = useCurrentLocation ? (longitude * 100).rounded() / 100 : longitude
        let dict: [String: String] = [
            "profileName": profileName, "cityName": cityName,
            "latitude": "\(lat)", "longitude": "\(lon)",
            "timeZoneID": timeZoneID,
            "methodRaw": methodRaw, "madhabRaw": madhabRaw,
            "themeID": "\(themeID)", "appearance": appearance,
            "bookmarkSurah": "\(bookmarkSurah)", "bookmarkAyah": "\(bookmarkAyah)",
            "favoriteSurahsRaw": favoriteSurahsRaw,
            "doneHistoryRaw": doneHistoryRaw,
            "donePrayersRaw": donePrayersRaw, "doneDay": doneDay,
            "adhkarCountsRaw": adhkarCountsRaw, "adhkarDay": adhkarDay,
            "tasbeehTotal": "\(tasbeehTotal)", "tasbeehRounds": "\(tasbeehRounds)",
            "tasbeehCount": "\(tasbeehCount)", "tasbeehTarget": "\(tasbeehTarget)",
            "tasbeehPhrase": "\(tasbeehPhrase)", "tasbeehDay": tasbeehDay,
            "mushafFontSize": "\(mushafFontSize)", "fontScale": "\(fontScale)",
            "notifPrayer": "\(notifPrayer)", "notifAdhkar": "\(notifAdhkar)",
            "bellOffRaw": bellOffRaw, "remindBefore": "\(remindBefore)",
            "adhkarReminderDelay": "\(adhkarReminderDelay)",
            "adhanSound": adhanSound, "adhkarSound": adhkarSound,
            "motionLevel": motionLevel, "mHaptics": "\(mHaptics)",
            "minuteAdjustment": "\(minuteAdjustment)",
            "hijriAdjustment": "\(hijriAdjustment)",
            "updateAutoCheck": "\(UserDefaults.standard.object(forKey: "zain.update.autoCheck") as? Bool ?? true)"
        ]
        if let data = try? JSONEncoder().encode(dict),
           let text = String(data: data, encoding: .utf8) { return text }
        return "{}"
    }
    /// Validated import: every value is range-checked and finite, so
    /// a tampered backup cannot poison coordinates, fonts or the
    /// bookmark. Caller confirms with the user before calling.
    @discardableResult
    func importBackup(_ text: String) -> Bool {
        guard let data = text.data(using: .utf8),
              let dict = try? JSONDecoder().decode([String: String].self, from: data),
              let city = dict["cityName"], !city.isEmpty, city.count <= 60
        else { return false }
        func finite(_ key: String, _ range: ClosedRange<Double>) -> Double? {
            guard let value = Double(dict[key] ?? ""), value.isFinite,
                  range.contains(value) else { return nil }
            return value
        }
        func intIn(_ key: String, _ range: ClosedRange<Int>) -> Int? {
            guard let value = Int(dict[key] ?? ""), range.contains(value)
            else { return nil }
            return value
        }
        profileName = String((dict["profileName"] ?? profileName).prefix(40))
        cityName = city
        if let v = finite("latitude", -90...90) { latitude = v }
        if let v = finite("longitude", -180...180) { longitude = v }
        if let zone = dict["timeZoneID"], TimeZone(identifier: zone) != nil {
            timeZoneID = zone
        } else {
            timeZoneID = CityPreset.timeZoneID(forCityName: city)
        }
        if let v = dict["methodRaw"], CalculationMethod(rawValue: v) != nil { methodRaw = v }
        if let v = dict["madhabRaw"], AsrMadhab(rawValue: v) != nil { madhabRaw = v }
        if let v = intIn("themeID", 0...5) { themeID = v }
        if let v = dict["appearance"], ["system", "light", "dark"].contains(v) { appearance = v }
        if let v = intIn("bookmarkSurah", 1...114) { bookmarkSurah = v }
        if let v = intIn("bookmarkAyah", 1...286) {
            bookmarkAyah = min(v, MushafData.ayahCount(bookmarkSurah))
        }
        if let v = dict["favoriteSurahsRaw"] {
            favoriteSurahsRaw = v.split(separator: ",")
                .compactMap { Int($0) }.filter { (1...114).contains($0) }
                .sorted().map(String.init).joined(separator: ",")
        }
        if let v = dict["doneHistoryRaw"] {
            doneHistoryRaw = v.split(separator: ",").map(String.init)
                .filter { $0.count == 10 && $0.allSatisfy { $0.isNumber || $0 == "-" } }
                .sorted().joined(separator: ",")
        }
        if let v = dict["donePrayersRaw"] {
            donePrayersRaw = v.split(separator: ",").map(String.init)
                .filter { Prayer(rawValue: $0)?.isPrayer == true }
                .sorted().joined(separator: ",")
        }
        if let v = dict["doneDay"], v.count == 10 { doneDay = v }
        if let v = dict["adhkarCountsRaw"],
           let raw = v.data(using: .utf8),
           let counts = try? JSONDecoder().decode([String: Int].self, from: raw) {
            let clean = counts.filter { $0.value >= 0 && $0.value <= 100000 }
            if let encoded = try? JSONEncoder().encode(clean),
               let text = String(data: encoded, encoding: .utf8) {
                adhkarCountsRaw = text
            }
        }
        if let v = dict["adhkarDay"], v.count == 10 { adhkarDay = v }
        if let v = intIn("tasbeehTotal", 0...10000000) { tasbeehTotal = v }
        if let v = intIn("tasbeehRounds", 0...1000000) { tasbeehRounds = v }
        if let v = intIn("tasbeehCount", 0...10000) { tasbeehCount = v }
        if let v = intIn("tasbeehTarget", 1...10000) { tasbeehTarget = v }
        if let v = intIn("tasbeehPhrase", 0...20) { tasbeehPhrase = v }
        if let v = dict["tasbeehDay"], v.count == 10 { tasbeehDay = v }
        if let v = finite("mushafFontSize", 20...38) { mushafFontSize = v }
        if let v = finite("fontScale", 0.85...1.3) { fontScale = v }
        if let v = dict["notifPrayer"] { notifPrayer = v == "true" }
        if let v = dict["notifAdhkar"] { notifAdhkar = v == "true" }
        if let v = dict["bellOffRaw"] {
            bellOffRaw = v.split(separator: ",").map(String.init)
                .filter { Prayer(rawValue: $0)?.isPrayer == true }
                .sorted().joined(separator: ",")
        }
        if let v = intIn("remindBefore", 0...60) { remindBefore = v }
        if let v = intIn("adhkarReminderDelay", 0...120) { adhkarReminderDelay = v }
        if let v = dict["adhanSound"], ["system", "none"].contains(v) { adhanSound = v }
        if let v = dict["adhkarSound"], ["system", "none"].contains(v) { adhkarSound = v }
        if let v = dict["motionLevel"], ["full", "light", "off"].contains(v) { motionLevel = v }
        if let v = dict["mHaptics"] { mHaptics = v == "true" }
        if let v = intIn("minuteAdjustment", -5...5) { minuteAdjustment = v }
        if let v = intIn("hijriAdjustment", -2...2) { hijriAdjustment = v }
        if let v = dict["updateAutoCheck"] {
            UserDefaults.standard.set(v == "true", forKey: "zain.update.autoCheck")
        }
        useCurrentLocation = false
        adhkarProgress = dailyAdhkarProgress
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
    private var toastGeneration = 0
    func showToast(_ text: String) {
        toastGeneration += 1
        let generation = toastGeneration
        withAnimation(motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            // A repeated identical toast restarts its own timer
            // instead of being cleared early by the first one.
            guard generation == self.toastGeneration else { return }
            withAnimation(self.motionOn ? .easeOut(duration: 0.25) : nil) { self.toast = nil }
        }
    }
    func go(_ tab: Int) {
        haptic()
        withAnimation(motionOn ? .spring(response: 0.45, dampingFraction: 0.82) : nil) { self.tab = tab }
    }
    private var lastSyncSignature = ""
    func syncShared() {
        // Widget reloads are budgeted by WidgetKit: only reload when
        // something the widget shows actually changed.
        let signature = [cityName, "\(latitude)", "\(longitude)",
                         city.timeZone.identifier, methodRaw, madhabRaw,
                         "\(minuteAdjustment)", "\(themeID)", appearance]
            .joined(separator: "|")
        let changed = signature != lastSyncSignature
        lastSyncSignature = signature
        SharedStore.saveLocation(latitude: latitude, longitude: longitude, cityName: cityName,
                                 timeZoneID: city.timeZone.identifier)
        SharedStore.defaults.set(methodRaw, forKey: SharedStore.Key.method)
        SharedStore.defaults.set(madhabRaw, forKey: SharedStore.Key.madhab)
        SharedStore.defaults.set(minuteAdjustment, forKey: SharedStore.Key.minuteAdjustment)
        let rgb = theme.rgb
        SharedStore.defaults.set(rgb.0, forKey: SharedStore.Key.accentRed)
        SharedStore.defaults.set(rgb.1, forKey: SharedStore.Key.accentGreen)
        SharedStore.defaults.set(rgb.2, forKey: SharedStore.Key.accentBlue)
        SharedStore.defaults.set(appearance, forKey: SharedStore.Key.appearance)
        if changed { WidgetCenter.shared.reloadAllTimelines() }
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
        let contrast = UIAccessibility.isDarkerSystemColorsEnabled
        if contrast {
            return scheme == .dark
                ? Palette(bg: .black, ink: .white, muted: hexColor(0xD8D8DE),
                          card: hexColor(0x1D1D1F), tile: hexColor(0x26262A),
                          nav: hexColor(0x1D1D1F), line: hexColor(0x55555C),
                          row: hexColor(0x26262A))
                : Palette(bg: hexColor(0xF4F4F2), ink: .black,
                          muted: hexColor(0x3F3F3A), card: hexColor(0x101010),
                          tile: .white, nav: hexColor(0x0D0D0D),
                          line: hexColor(0xB9B9B2), row: .white)
        }
        return scheme == .dark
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
        default: return 1.5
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
    // Lazy lists destroy and recreate cards while scrolling; a
    // session record keyed by page+index stops the replay flicker.
    private static var sessionTab = -2
    private static var playedKeys: Set<String> = []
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
            .onChange(of: store.adhkarCat) { _, _ in
                // The adhkar cards are the same views with new
                // content; replay their entry for the new category.
                if page == 1 { playedForTab = -2; playIfNeeded(active: active, full: full) }
            }
    }
    func playIfNeeded(active: Bool, full: Bool) {
        // Cards on hidden pages stay ready; they play on entry.
        guard page == -1 || page == store.tab else { shown = false; playedForTab = -2; return }
        if Self.sessionTab != store.tab {
            Self.sessionTab = store.tab
            Self.playedKeys.removeAll()
        }
        let key = "\(page)-\(index)-\(page == 1 ? store.adhkarCat : 0)"
        if Self.playedKeys.contains(key) { shown = true; return }
        guard playedForTab != store.tab else { return }
        playedForTab = store.tab
        Self.playedKeys.insert(key)
        guard active else { shown = true; return }
        shown = false
        // Only the first screenful staggers; cards first seen while
        // scrolling appear at once instead of leaving blank gaps.
        let delay = index < 8
            ? min(Double(index) * (full ? 0.07 : 0.035), full ? 0.42 : 0.18) : 0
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
    @Environment(\.zainPage) var page
    var color: Color = .white
    var eyeColor: Color = .black
    var size: CGFloat = 74
    @State private var blink = false
    @State private var float = false
    @State private var alive = true
    @State private var blinkGeneration = 0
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
        .onAppear { startIfVisible() }
        .onChange(of: store.tab) { _, _ in startIfVisible() }
        .onChange(of: store.motionLevel) { _, _ in startIfVisible() }
        .onDisappear {
            alive = false; blinkGeneration += 1; float = false; blink = false
        }
    }
    func startIfVisible() {
        // Hidden pages keep their views alive; their mascots must not
        // keep floating/blinking (and burning frames) off-screen.
        let visible = page == -1 || page == store.tab
        alive = visible
        guard visible, store.motionFull,
              !UIAccessibility.isReduceMotionEnabled else {
            float = false; blink = false; return
        }
        withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { float = true }
        blinkGeneration += 1
        blinkLoop(generation: blinkGeneration)
    }
    func blinkLoop(generation: Int) {
        // One loop only: every restart bumps the generation, so
        // loops from earlier appearances die instead of stacking.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            guard generation == blinkGeneration, alive else { return }
            withAnimation(.easeInOut(duration: 0.09)) { blink = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                guard generation == blinkGeneration else { return }
                withAnimation(.easeInOut(duration: 0.09)) { blink = false }
                if store.motionFull && alive
                    && (page == -1 || page == store.tab) {
                    blinkLoop(generation: generation)
                }
            }
        }
    }
}

@main
struct ZainApp: App {
    @StateObject private var store = Store()
    @StateObject private var updates = UpdateManager()
    init() {
        // Foreground banners + tap routing from the first moment.
        UNUserNotificationCenter.current().delegate = Notifications.delegate
    }
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(updates)
                .preferredColorScheme(store.appearance == "dark" ? .dark :
                                      store.appearance == "light" ? .light : nil)
                .environment(\.layoutDirection, .rightToLeft)
                .onAppear {
                    Notifications.delegate.store = store
                    store.rolloverIfNeeded(); store.syncShared()
                }
                .onOpenURL { url in
                    // Widget taps land on their section (intro still
                    // plays first on a cold open, as requested).
                    switch url.host {
                    case "adhkar": store.tab = 1
                    case "mushaf": store.tab = 2
                    case "times": store.tab = 3
                    case "settings": store.tab = 4
                    default: store.tab = 0
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    store.rolloverIfNeeded()
                    store.syncShared()
                    Notifications.refreshAndSchedule(store: store)
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    // Top the notification schedule up in the
                    // background so coverage survives unopened days.
                    let request = BGAppRefreshTaskRequest(
                        identifier: "com.dx.zain.refresh")
                    request.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 3600)
                    try? BGTaskScheduler.shared.submit(request)
                }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                    store.rolloverIfNeeded()
                    Notifications.refreshAndSchedule(store: store)
                }
        }
        .backgroundTask(.appRefresh("com.dx.zain.refresh")) {
            await MainActor.run {
                store.rolloverIfNeeded()
                await Notifications.refreshAndScheduleAndWait(store: store)
                let request = BGAppRefreshTaskRequest(
                    identifier: "com.dx.zain.refresh")
                request.earliestBeginDate = Date(timeIntervalSinceNow: 12 * 3600)
                try? BGTaskScheduler.shared.submit(request)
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
    @EnvironmentObject var updates: UpdateManager
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.colorScheme) var scheme
    @Namespace private var barNS
    @State private var showIntro = true
    @State private var introRevealed = false
    @State private var visited: Set<Int> = [0]
    @StateObject private var rootLocation = LocationHelper()

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack(alignment: .bottom) {
            pal.bg.ignoresSafeArea()
            if introRevealed {
                // Pages mount only once the intro has fully faded,
                // so the home card motion is seen, not spent under
                // the fading intro. They then stay alive: scroll
                // position, mushaf search and the loaded mushaf
                // survive tab switches.
                ZStack {
                    // Pages mount on first visit (the mushaf no longer
                    // loads while you are still on Home), then stay
                    // alive so scroll/search state survives switches.
                    if visited.contains(0) { pageView(0) { HomeView() } }
                    if visited.contains(1) { pageView(1) { AdhkarView() } }
                    if visited.contains(2) { pageView(2) { MushafView() } }
                    if visited.contains(3) { pageView(3) { TimesView() } }
                    if visited.contains(4) { pageView(4) { SettingsView() } }
                }
                tabBar(pal)
            }
            ToastOverlay()
            if showIntro {
                IntroView {
                    let fade = store.motionOn
                        && !UIAccessibility.isReduceMotionEnabled
                    withAnimation(fade ? .easeInOut(duration: 0.4) : nil) {
                        showIntro = false
                    }
                    // Mount home after the fade so its card motion
                    // plays in front of the user, then (and only
                    // then) ask for notifications and check updates:
                    // no prompt ever sits on the intro or on the
                    // home entry motion.
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + (fade ? 0.42 : 0.05)) {
                        introRevealed = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                            Notifications.refreshAndSchedule(
                                store: store, requestIfNeeded: true)
                            updates.autoCheckIfNeeded()
                        }
                    }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .onChange(of: store.tab) { _, tab in visited.insert(tab) }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            // City-local midnight while standing in the app: tasks,
            // dates and the daily verse roll over without a relaunch.
            store.rolloverIfNeeded()
        }
        .onAppear { refreshCurrentLocation() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, introRevealed { updates.autoCheckIfNeeded() }
        }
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
        if rootLocation.denied {
            // Permission revoked: restore the chosen city instead of
            // mixing old coordinates with the device zone.
            store.cancelCurrentLocation()
            return
        }
        if rootLocation.authorized { rootLocation.requestLocation() }
    }
    func applyRootLocation() {
        guard store.useCurrentLocation, let coordinate = rootLocation.coordinate else { return }
        let moved = abs(store.latitude - coordinate.latitude) > 0.005
            || abs(store.longitude - coordinate.longitude) > 0.005
        store.latitude = coordinate.latitude
        store.longitude = coordinate.longitude
        store.cityName = "موقعي الحالي"
        store.timeZoneID = TimeZone.current.identifier
        if moved { store.applySettingsChange() } else { store.syncShared() }
    }

    /// Google Nav Bar, exactly like the approved preview: floating
    /// black capsule clear of the screen edges, only the selected
    /// section expands into a lime pill with its label beside the
    /// icon, the rest stay icon-only, pill slides between sections.
    func tabBar(_ pal: Palette) -> some View {
        let items = [("house.fill", "الرئيسية"), ("book.fill", "الأذكار"),
                     ("book.pages.fill", "المصحف"), ("clock.fill", "المواقيت"),
                     ("gearshape.fill", "الإعدادات")]
        // Fixed capsule width with a real budget: the bar no longer
        // resizes/recenters per label, and it fits 320pt screens and
        // large Dynamic Type. Selected pill takes the remainder.
        return GeometryReader { geo in
            let capsuleWidth = min(geo.size.width - 28, 400)
            let inactive: CGFloat = capsuleWidth < 340 ? 42 : 48
            let selectedWidth = capsuleWidth - 14 - inactive * 4 - 16
            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { i in
                    let selected = store.tab == i
                    Button { store.go(i) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: items[i].0)
                                .font(.system(size: 19, weight: .bold))
                            if selected {
                                Text(items[i].1).zFont(14, .heavy).lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .transition(.opacity)
                            }
                        }
                        .foregroundColor(selected ? .black : .white.opacity(0.72))
                        .frame(width: selected ? selectedWidth : inactive,
                               height: 52)
                        .background {
                            if selected {
                                Capsule().fill(store.accent)
                                    .matchedGeometryEffect(id: "barInd", in: barNS)
                            }
                        }
                        .contentShape(Capsule())
                    }
                    .buttonStyle(Pressable())
                    .accessibilityLabel(items[i].1)
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }
            .padding(7)
            .frame(width: capsuleWidth)
            .background(Capsule().fill(pal.nav)
                .shadow(color: .black.opacity(0.28), radius: 22, y: 10))
            .overlay(Capsule().stroke(pal.line.opacity(0.9), lineWidth: 1))
            .frame(maxWidth: .infinity)
        }
        .frame(height: 66)
        .padding(.bottom, 12)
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
        .scrollDismissesKeyboard(.interactively)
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
// 1450ms and the skip hint at 1650ms so both finish on screen, hard
// end 2500ms, tap to skip, static final frame when
// motion is off. Light: #f4f4f2 screen, lime square, black word,
// off-white dots/fill. Dark: #060706 screen, black square, white
// word, lime dots/fill.
struct IntroView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @Environment(\.scenePhase) var scenePhase
    var onDone: () -> Void
    @State private var squareIn = false
    @State private var dotsIn = [false, false, false, false]
    @State private var counterIn = false
    @State private var sloganIn = false
    @State private var hintIn = false
    @State private var value: Double = 0
    @State private var finished = false
    @State private var started = false
    @State private var startedAt = Date()
    @State private var playTask: Task<Void, Never>? = nil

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
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { finish(tapped: true) }
        .onAppear {
            guard !started else { return }
            started = true
            startedAt = Date()
            play()
        }
        .onChange(of: scenePhase) { _, phase in
            // Leaving mid-intro ends it cleanly instead of timers
            // bursting on return and compressing the sequence.
            if phase != .active { finish() }
        }
        .onReceive(NotificationCenter.default.publisher(
            for: UIApplication.didBecomeActiveNotification)) { _ in
            // Timers pause in the background; if the intro's time is
            // already spent, finish instead of replaying oddly.
            if Date().timeIntervalSince(startedAt) > 2.4 { finish() }
        }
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
            playTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 850_000_000)
                guard !Task.isCancelled, !finished else { return }
                withAnimation(.easeOut(duration: 0.4)) {
                    sloganIn = true; hintIn = true
                }
                try? await Task.sleep(nanoseconds: 650_000_000)
                guard !Task.isCancelled else { return }
                finish()
            }
            return
        }
        guard store.motionOn && !reduce else {
            squareIn = true; dotsIn = [true, true, true, true]
            counterIn = true; sloganIn = true; hintIn = true; value = 62
            playTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 900_000_000)
                guard !Task.isCancelled else { return }
                finish()
            }
            return
        }
        withAnimation(.spring(response: 0.68, dampingFraction: 0.72)) { squareIn = true }
        withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.55).delay(0.42)) {
            counterIn = true
        }
        withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: 1.25).delay(0.45)) {
            value = 62
        }
        // One cancellable timeline (not a pile of timers): dots at
        // 380/540/660/800ms, slogan 1450ms, hint 1650ms, hard end
        // 2500ms so slogan and hint actually complete on screen.
        playTask = Task { @MainActor in
            let steps: [(UInt64, Int)] = [
                (380_000_000, 0), (160_000_000, 1),
                (120_000_000, 2), (140_000_000, 3)
            ]
            for (delay, dot) in steps {
                try? await Task.sleep(nanoseconds: delay)
                guard !Task.isCancelled, !finished else { return }
                withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) {
                    dotsIn[dot] = true
                }
            }
            try? await Task.sleep(nanoseconds: 650_000_000)
            guard !Task.isCancelled, !finished else { return }
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.6)) {
                sloganIn = true
            }
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled, !finished else { return }
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.5)) {
                hintIn = true
            }
            try? await Task.sleep(nanoseconds: 850_000_000)
            guard !Task.isCancelled else { return }
            finish()
        }
    }

    func finish(tapped: Bool = false) {
        guard !finished else { return }
        finished = true
        playTask?.cancel()
        playTask = nil
        // Haptic only for the user's own tap-skip, never an
        // unexplained buzz when the intro ends by itself.
        if tapped { store.haptic() }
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
