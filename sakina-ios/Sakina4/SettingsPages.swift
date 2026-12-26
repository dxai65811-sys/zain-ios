import SwiftUI
import UIKit
import CoreLocation

// MARK: - الموقع والمواقيت (sheet)

final class SetLocationFinder: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onFound: ((CLLocationCoordinate2D) -> Void)?
    var onFail: (() -> Void)?
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    func start() {
        switch manager.authorizationStatus {
        case .denied, .restricted: onFail?()
        case .notDetermined: manager.requestWhenInUseAuthorization()
        default: manager.requestLocation()
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else if manager.authorizationStatus == .denied {
            onFail?()
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let coord = locations.first?.coordinate { onFound?(coord) }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        onFail?()
    }
}

struct LocationPage: View {
    @AppStorage("cityName") private var cityName = CityPreset.cairo.name
    @AppStorage("method") private var method = CalculationMethod.egyptian.rawValue
    @AppStorage("madhab") private var madhab = AsrMadhab.standard.rawValue
    @AppStorage("minuteAdjust") private var minuteAdjust = 0
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @StateObject private var finder = SetLocationFinder()

    /// Website city list (name, country, lat, lng, method) — the app's
    /// presets plus Istanbul and London from the website.
    private let cities: [(String, String, Double, Double, String)] = [
        ("القاهرة", "مصر", 30.0444, 31.2357, "egyptian"),
        ("الإسكندرية", "مصر", 31.2001, 29.9187, "egyptian"),
        ("مكة المكرمة", "السعودية", 21.4225, 39.8262, "ummAlQura"),
        ("المدينة المنورة", "السعودية", 24.5247, 39.5692, "ummAlQura"),
        ("الرياض", "السعودية", 24.7136, 46.6753, "ummAlQura"),
        ("دبي", "الإمارات", 25.2048, 55.2708, "dubai"),
        ("أبوظبي", "الإمارات", 24.4539, 54.3773, "dubai"),
        ("الكويت", "الكويت", 29.3759, 47.9774, "kuwait"),
        ("الدوحة", "قطر", 25.2854, 51.5310, "qatar"),
        ("عمّان", "الأردن", 31.9454, 35.9284, "muslimWorldLeague"),
        ("القدس", "فلسطين", 31.7683, 35.2137, "muslimWorldLeague"),
        ("إسطنبول", "تركيا", 41.0082, 28.9784, "turkey"),
        ("لندن", "بريطانيا", 51.5074, -0.1278, "muslimWorldLeague")
    ]

    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: L10n.t("locationCity"),
                           subtitle: setText("المواقيت تُحسب فعليًا لمدينتك وتاريخ اليوم — اختر المدينة وطريقة الحساب",
                                             "locationCity"))
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Button { useMyLocation() } label: {
                        Text(setText("استخدم موقعي الحالي", "yourLocation"))
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                       startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressStyle())
                    SetCard {
                        ForEach(Array(cities.enumerated()), id: \.offset) { index, city in
                            if index > 0 { SetDivider() }
                            Button { select(city) } label: {
                                HStack(spacing: 13) {
                                    SetIcon(symbol: "mappin.and.ellipse",
                                            colors: [SetPal.hex(0xe0, 0x55, 0x6b),
                                                     SetPal.hex(0xb0, 0x2a, 0x44)])
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(CityNames.display(city.0)).font(.system(size: 15.5, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text("\(CityNames.display(city.1)) — \((CalculationMethod(rawValue: city.4) ?? .egyptian).localizedName)")
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(SetPal.muted(scheme))
                                    }
                                    Spacer()
                                    if Prefs.city.name == city.0 {
                                        Text(setText("الحالية", "usedNow")).font(.caption2.bold())
                                            .foregroundStyle(Theme.emeraldText(scheme))
                                            .padding(.horizontal, 10).padding(.vertical, 4)
                                            .background(SetPal.emerald2.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                                .padding(.horizontal, 16).padding(.vertical, 13)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                    Text(L10n.t("method")).font(.headline)
                    SetCard {
                        ForEach(Array(CalculationMethod.allCases.enumerated()), id: \.offset) { index, m in
                            if index > 0 { SetDivider() }
                            Button {
                                method = m.rawValue
                                syncAll()
                                toasts.show("\(L10n.t("method")): \(m.localizedName)", icon: "mappin.and.ellipse")
                            } label: {
                                HStack {
                                    Text(m.localizedName).foregroundStyle(.primary)
                                    Spacer()
                                    if method == m.rawValue {
                                        Text(setText("الحالية", "usedNow")).font(.caption2.bold())
                                            .foregroundStyle(Theme.emeraldText(scheme))
                                            .padding(.horizontal, 10).padding(.vertical, 4)
                                            .background(SetPal.emerald2.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 13)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                    Text(setText("حساب العصر", "madhab")).font(.headline)
                    HStack(spacing: 0) {
                        asrButton(AsrMadhab.standard.rawValue, setText("الجمهور", "madhab_standard"))
                        asrButton(AsrMadhab.hanafi.rawValue, setText("الحنفية", "madhab_hanafi"))
                    }
                    .padding(4)
                    .background(SetPal.line(scheme).opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    HStack {
                        Text("\(L10n.t("manualAdjust")): \(minuteAdjust)")
                        Spacer()
                        Stepper("", value: $minuteAdjust, in: -30...30).labelsHidden()
                    }
                    .padding(16)
                    .background(SetPal.card(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .stroke(SetPal.line(scheme), lineWidth: 1))
                    Text("\(CityNames.display(Prefs.city.name)) — \(L10n.t("qiblaFrom")) \(L10n.num(qiblaBearing))° \(L10n.t("fromNorth")).")
                        .font(.caption).foregroundStyle(SetPal.muted(scheme))
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(L10n.t("locationCity"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: minuteAdjust) { _, _ in syncAll() }
    }

    private var qiblaBearing: Int {
        let lat = Prefs.city.latitude * .pi / 180
        let dLon = (39.8262 - Prefs.city.longitude) * .pi / 180
        let kaabaLat = 21.4225 * .pi / 180
        let y = sin(dLon)
        let x = cos(lat) * tan(kaabaLat) - sin(lat) * cos(dLon)
        var deg = atan2(y, x) * 180 / .pi
        if deg < 0 { deg += 360 }
        return Int(deg.rounded())
    }

    private func asrButton(_ key: String, _ label: String) -> some View {
        Button {
            madhab = key
            syncAll()
            toasts.show(setText("حساب العصر: \(label)", "madhab"), icon: "sun.min.fill")
        } label: {
            Text(label).font(.subheadline.weight(madhab == key ? .bold : .regular))
                .foregroundStyle(madhab == key ? .primary : SetPal.muted(scheme))
                .frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(madhab == key ? SetPal.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func select(_ city: (String, String, Double, Double, String)) {
        cityName = city.0
        method = city.4
        UserDefaults.standard.set(city.0, forKey: "customCityName")
        UserDefaults.standard.set(city.2, forKey: "customCityLat")
        UserDefaults.standard.set(city.3, forKey: "customCityLng")
        syncAll()
        toasts.show("\(L10n.t("cityChanged")) \(CityNames.display(city.0))", icon: "mappin.and.ellipse")
    }

    private func useMyLocation() {
        finder.onFound = { coord in
            UserDefaults.standard.set("موقعي الحالي", forKey: "customCityName")
            UserDefaults.standard.set(coord.latitude, forKey: "customCityLat")
            UserDefaults.standard.set(coord.longitude, forKey: "customCityLng")
            cityName = "موقعي الحالي"
            syncAll()
            toasts.show(setText("تم تحديد موقعك — المواقيت والقبلة حسب مكانك", "yourLocation"),
                        icon: "location.fill")
        }
        finder.onFail = {
            toasts.show(setText("لم يتم السماح بالموقع — اختر مدينتك من القائمة", "locationDenied"),
                        icon: "location.slash.fill")
        }
        finder.start()
    }

    private func syncAll() {
        WidgetSync.sync()
        NotificationScheduler.rescheduleAll()
    }
}

// MARK: - التخزين والنسخ الاحتياطي (sheet)

struct StoragePage: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var confirmReset = false
    @State private var backupText = ""
    @State private var showShare = false
    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: setText("التخزين والنسخ الاحتياطي", "storage"),
                           subtitle: setText("المصحف محفوظ داخل التطبيق، وتقدّمك على جهازك — صدّره كنسخة تحتفظ بيها",
                                             "storageSubtitle"))
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SetCard {
                        storageRow(title: setText("المصحف كاملًا", "mushaf"),
                                   desc: setText("١١٤ سورة — ٦٢٣٦ آية، داخل التطبيق نفسه", "surahs114"),
                                   chip: setText("محفوظ", "doneWord"))
                        SetDivider()
                        storageRow(title: setText("الأذكار والأدعية", "adhkar"),
                                   desc: setText("صباح ومساء ونوم وبعد الصلاة", "adhkar"),
                                   chip: setText("محفوظة", "doneWord"))
                        SetDivider()
                        storageRow(title: setText("إعداداتك وتقدّمك", "settings"),
                                   desc: setText("الواجهة والحركات والعلامات والعدادات", "settings"),
                                   chip: setText("على جهازك", "localAccount"))
                    }
                    HStack(spacing: 12) {
                        Button {
                            URLCache.shared.removeAllCachedResponses()
                            toasts.show(setText("تم مسح المؤقت — المصحف المحفوظ وتقدّمك زي ما هما",
                                                "cacheCleared"), icon: "trash.fill")
                        } label: {
                            Text(setText("مسح المؤقت", "clearCache")).font(.headline)
                                .foregroundStyle(Theme.emeraldText(scheme))
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(SetPal.card(scheme))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16)
                                    .stroke(SetPal.line(scheme), lineWidth: 1))
                        }
                        .buttonStyle(PressStyle())
                        Button { exportBackup() } label: {
                            Text(setText("تصدير نسخة احتياطية", "backup")).font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                           startPoint: .top, endPoint: .bottom))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(PressStyle())
                    }
                    Text(setText("النسخة الاحتياطية ملف صغير فيه إعداداتك وتقدّمك الحالي — احفظه عندك.",
                                 "backupPlainNote"))
                        .font(.caption).foregroundStyle(SetPal.muted(scheme))
                    Text(L10n.t("restoreBackup")).font(.headline)
                    TextField(L10n.t("pasteBackup"), text: $backupText, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(14)
                        .background(SetPal.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(SetPal.line(scheme), lineWidth: 1))
                    Button { restoreBackup() } label: {
                        Text(L10n.t("restoreBackup")).font(.headline).foregroundStyle(Theme.emeraldText(scheme))
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(SetPal.emerald2.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressStyle())
                    Button(role: .destructive) { confirmReset = true } label: {
                        Text(L10n.t("resetAppData")).font(.headline)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("التخزين والنسخ الاحتياطي", "storage"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { ShareSheet(items: [backupText]) }
        .confirmationDialog(L10n.t("resetAppData"), isPresented: $confirmReset) {
            Button(L10n.t("reset"), role: .destructive) {
                NotificationScheduler.cancelAll()
                if let domain = Bundle.main.bundleIdentifier {
                    UserDefaults.standard.removePersistentDomain(forName: domain)
                }
                WidgetSync.sync()
                toasts.show(L10n.t("doneWord"), icon: "arrow.counterclockwise")
            }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
    }

    private func storageRow(title: String, desc: String, chip: String) -> some View {
        HStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15.5, weight: .semibold))
                Text(desc).font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
            Text(chip).font(.caption2.bold()).foregroundStyle(Theme.emeraldText(scheme))
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(SetPal.emerald2.opacity(0.12)).clipShape(Capsule())
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    private func exportBackup() {
        // Complete backup: settings AND progress (khatma, counters,
        // bookmarks, last reading/listening, adhan choices, Ramadan).
        let keys = ["interface", "language", "languageExplicit", "appearance", "accentTheme",
                    "cityName", "method", "madhab", "minuteAdjust", "quranFontSize",
                    "fontFamily", "bookmarks", "homeOrder", "homeOrderSimple", "accountName",
                    "accountVerified", "ayahBookmarks", "haptics", "notifOn", "reminder10",
                    "salawatOn", "ramadanAlerts", "widgetFace", "widgetStyle",
                    "customCityName", "customCityLat", "customCityLng",
                    "motionReduceAll", "motionPage", "motionPageStyle", "motionScroll",
                    "motionEntrance", "motionIcons", "motionCrescent", "motionRolling",
                    "motionCarousel", "motionDrag", "motionFloating", "motionToasts",
                    "motionPress", "motionAudio", "motionReveal", "motionBarHide",
                    "khatmaPagesTotal", "khatmaPlanName", "khatmaPlanPages", "khatmaPlan",
                    "khatmaDone", "khatmaWirdDate", "khatmaWirdToday",
                    "tasbeehCount", "tasbeehTotal", "tasbeehTarget", "tasbeehPhrase",
                    "salawatCount", "salawatTarget", "salawatDate",
                    "dhikrCounts", "dhikrCountsDate", "adhkarDoneCount", "adhkarDoneDate",
                    "lastSurah", "lastAyah", "mushafSegment", "mushafPageMode",
                    "recitFavourites", "recitLastSurah", "recitLastReader",
                    "recitLastPosition", "recitLastDuration", "recitRepeatMode", "recitSpeed",
                    "adhanChoice", "adhanVolume", "adhanFade", "adhanFadeOn",
                    "adhanVibrate", "adhanFajrSpecial", "prayerTblTab", "settingsPath"]
        var dict: [String: Any] = [:]
        for k in keys {
            if let v = UserDefaults.standard.object(forKey: k) { dict[k] = v }
        }
        for prayer in Prayer.allCases where prayer.isPrayer {
            if let v = UserDefaults.standard.object(forKey: "bell-\(prayer.rawValue)") {
                dict["bell-\(prayer.rawValue)"] = v
            }
            if let v = UserDefaults.standard.object(forKey: "adhanFor_\(prayer.rawValue)") {
                dict["adhanFor_\(prayer.rawValue)"] = v
            }
        }
        dict["_sakinaBackup"] = 2
        if let data = try? JSONSerialization.data(withJSONObject: dict),
           let text = String(data: data, encoding: .utf8) {
            backupText = text
            showShare = true
            toasts.show(setText("تم تصدير النسخة الاحتياطية", "backup"), icon: "doc.on.doc.fill")
        }
    }

    private func restoreBackup() {
        let stringKeys: Set<String> = ["interface", "language", "appearance", "accentTheme",
            "cityName", "method", "madhab", "fontFamily", "bookmarks", "homeOrder",
            "homeOrderSimple", "accountName", "ayahBookmarks", "widgetFace", "widgetStyle",
            "customCityName", "motionPageStyle", "khatmaPlanName", "khatmaPlan",
            "khatmaDone", "khatmaWirdDate", "tasbeehPhrase", "salawatDate",
            "dhikrCounts", "dhikrCountsDate", "adhkarDoneDate", "recitFavourites",
            "recitLastReader", "adhanChoice", "settingsPath",
            "adhanFor_fajr", "adhanFor_dhuhr", "adhanFor_asr",
            "adhanFor_maghrib", "adhanFor_isha"]
        let intKeys: Set<String> = ["minuteAdjust", "tasbeehTotal", "tasbeehCount",
            "tasbeehTarget", "salawatCount", "salawatTarget", "khatmaPagesTotal",
            "khatmaPlanPages", "khatmaWirdToday", "adhkarDoneCount", "lastSurah",
            "lastAyah", "mushafSegment", "recitLastSurah", "recitRepeatMode",
            "prayerTblTab"]
        let doubleKeys: Set<String> = ["quranFontSize", "customCityLat", "customCityLng",
            "recitLastPosition", "recitLastDuration", "recitSpeed",
            "adhanVolume", "adhanFade"]
        let boolKeys: Set<String> = ["haptics", "notifOn", "reminder10", "salawatOn",
            "ramadanAlerts", "languageExplicit", "accountVerified", "mushafPageMode",
            "adhanFadeOn", "adhanVibrate", "adhanFajrSpecial",
            "motionReduceAll", "motionPage", "motionScroll", "motionEntrance", "motionIcons",
            "motionCrescent", "motionRolling", "motionCarousel", "motionDrag",
            "motionFloating", "motionToasts", "motionPress", "motionAudio",
            "motionReveal", "motionBarHide",
            "bell-fajr", "bell-dhuhr", "bell-asr", "bell-maghrib", "bell-isha"]
        guard let data = backupText.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              !dict.isEmpty else {
            toasts.show(L10n.t("invalidBackup"), icon: "xmark.circle.fill")
            return
        }
        var applied = 0
        for (k, v) in dict {
            if stringKeys.contains(k), let s = v as? String, !s.isEmpty {
                UserDefaults.standard.set(s, forKey: k); applied += 1
            } else if intKeys.contains(k), let n = v as? NSNumber {
                UserDefaults.standard.set(n.intValue, forKey: k); applied += 1
            } else if doubleKeys.contains(k), let n = v as? NSNumber {
                UserDefaults.standard.set(n.doubleValue, forKey: k); applied += 1
            } else if boolKeys.contains(k), let b = v as? Bool {
                UserDefaults.standard.set(b, forKey: k); applied += 1
            }
        }
        if applied == 0 {
            toasts.show(L10n.t("invalidBackup"), icon: "xmark.circle.fill")
            return
        }
        NotificationScheduler.rescheduleAll()
        WidgetSync.sync()
        toasts.show(L10n.t("restored"), icon: "checkmark.seal.fill")
    }
}

// MARK: - الحركات والمؤثرات (inline card, website system)

struct MotionsInline: View {
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionPageStyle") private var pageStyle = "slide"
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionEntrance") private var entranceOn = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionCrescent") private var crescentOn = true
    @AppStorage("motionRolling") private var rollingOn = true
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("motionCarousel") private var carouselOn = true
    @AppStorage("motionDrag") private var dragOn = true
    @AppStorage("motionFloating") private var floatingOn = true
    @AppStorage("motionToasts") private var toastsOn = true
    @AppStorage("motionPress") private var pressOn = true
    @AppStorage("motionAudio") private var audioOn = true
    @AppStorage("motionReveal") private var revealOn = true
    @AppStorage("motionBarHide") private var barHideOn = true
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var demo = ""
    @State private var demoTick = 0
    @State private var showDemoCalendar = false
    @State private var showDemoSearch = false

    var body: some View {
        ScrollViewReader { proxy in
        VStack(alignment: .leading, spacing: 0) {
            SetSectionHead(title: L10n.t("motionSection"),
                           side: setText("كلها اختيارية", "motionSubtitle"))
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    SetIcon(symbol: "sparkles",
                            colors: [SetPal.gold2, SetPal.gold])
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("reduceMotion")).font(.system(size: 16.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text(setText("يوقف كل الحركات مرة واحدة — أهدى للعين وأخف على البطارية، واختياراتك تحت محفوظة",
                                     "reduceMotionNote"))
                            .font(.caption).foregroundStyle(.white.opacity(0.8))
                    }
                    Spacer()
                    Toggle("", isOn: $reduceAll).labelsHidden().tint(SetPal.gold2)
                }
                .padding(16)
                .background(LinearGradient(colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                                    SetPal.hex(0x07, 0x3d, 0x2b)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                VStack(spacing: 0) {
                    if !demo.isEmpty {
                        demoView.padding(16).id("motionDemo")
                        SetDivider()
                    }
                    motionRow(symbol: "arrow.left.arrow.right",
                              colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)],
                              title: setText("حركة التنقّل بين الصفحات", "motionPage"),
                              desc: setText("الصفحة تنزلق باتجاه التبويب عند التنقل", "motionPageDesc"),
                              binding: $pageOn) { demo = "page"; demoTick += 1 }
                    styleSegment
                    SetDivider()
                    motionRow(symbol: "arrow.up.arrow.down",
                              colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                              title: setText("حركات التمرير", "motionScroll"),
                              desc: setText("شريط ذهبي يبيّن تقدّمك وانت نازل", "motionScrollDesc"),
                              binding: $scrollOn) { demo = "scroll"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "square.3.layers.3d",
                              colors: [SetPal.hex(0x2f, 0x7f, 0xe0), SetPal.hex(0x15, 0x5b, 0xb5)],
                              title: setText("حركات دخول البطاقات", "motionEntrance"),
                              desc: setText("عناصر الصفحة تدخل ورا بعض بنعومة كل ما تفتح قسم",
                                            "motionEntranceDesc"),
                              binding: $entranceOn) { demo = "entrance"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "star.fill",
                              colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                              title: setText("أيقونات الإعدادات المتحركة", "motionIcons"),
                              desc: setText("كل أيقونة في الإعدادات بتتحرك بحركتها — الجرس يرن والقلب ينبض والموقع يقفز",
                                            "motionIconsDesc"),
                              binding: $iconsOn) { demo = "icons"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "moon.fill",
                              colors: [SetPal.hex(0x3a, 0x4a, 0x8c), SetPal.hex(0x1b, 0x24, 0x40)],
                              title: setText("الهلال ثلاثي الأبعاد والميلان", "motionCrescent"),
                              desc: setText("الهلال الثلاثي يميل بهدوء في بطاقة الصلاة — إيقافه يخلّيه ثابت وأخف",
                                            "motionCrescentDesc"),
                              binding: $crescentOn) { demo = "crescent"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "number",
                              colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                              title: setText("العدّادات المتحركة", "motionRolling"),
                              desc: setText("أرقام العدّ التنازلي والسبحة تتدحرج بدل ما تقفز",
                                            "motionRollingDesc"),
                              binding: $rollingOn) { demo = "rolling"; demoTick += 33 }
                    SetDivider()
                    motionRow(symbol: "hand.point.up.left.fill",
                              colors: [SetPal.hex(0x2f, 0x7f, 0xe0), SetPal.hex(0x15, 0x5b, 0xb5)],
                              title: L10n.t("motionPress"),
                              desc: L10n.t("motionPressDesc"),
                              binding: $pressOn) { demo = "press"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "hand.tap.fill",
                              colors: [SetPal.hex(0xe0, 0x55, 0x6b), SetPal.hex(0xb0, 0x2a, 0x44)],
                              title: setText("الاهتزاز عند اللمس", "haptics"),
                              desc: setText("نبضة خفيفة مع كل ضغطة وعدّة سبحة، زي تطبيقات آيفون الأصلية",
                                            "motionHapticsDesc"),
                              binding: $hapticsOn, alwaysEnabled: true) { haptic(true) }
                    SetDivider()
                    motionRow(symbol: "rectangle.stack.fill",
                              colors: [SetPal.hex(0x1a, 0x9d, 0xb5), SetPal.hex(0x0d, 0x6e, 0x80)],
                              title: L10n.t("motionCarousel"), desc: L10n.t("motionCarouselDesc"),
                              binding: $carouselOn) { demo = "carousel"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "line.3.horizontal",
                              colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)],
                              title: L10n.t("motionDrag"), desc: L10n.t("motionDragDesc"),
                              binding: $dragOn) { demo = "drag"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "ellipsis.circle.fill",
                              colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)],
                              title: L10n.t("motionFloating"), desc: L10n.t("motionFloatingDesc"),
                              binding: $floatingOn) { demo = "floating"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "bell.badge.fill",
                              colors: [SetPal.hex(0xe3, 0xb3, 0x4e), SetPal.hex(0xa8, 0x7c, 0x1e)],
                              title: L10n.t("motionToasts"), desc: L10n.t("motionToastsDesc"),
                              binding: $toastsOn) {
                        toasts.show(L10n.t("toastTry"), icon: "sparkles")
                    }
                    SetDivider()
                    motionRow(symbol: "waveform",
                              colors: [SetPal.hex(0x0e, 0x5c, 0x43), SetPal.hex(0x07, 0x3d, 0x2b)],
                              title: L10n.t("motionAudio"), desc: L10n.t("motionAudioDesc"),
                              binding: $audioOn) { demo = "audio"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "eye.fill",
                              colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                              title: L10n.t("motionReveal"), desc: L10n.t("motionRevealDesc"),
                              binding: $revealOn) { demo = "reveal"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "dock.rectangle",
                              colors: [SetPal.hex(0x3a, 0x4a, 0x8c), SetPal.hex(0x1b, 0x24, 0x40)],
                              title: L10n.t("motionBarHide"), desc: L10n.t("motionBarHideDesc"),
                              binding: $barHideOn) { demo = "barhide"; demoTick += 1 }
                }
                .background(SetPal.card(scheme))
            }
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(SetPal.line(scheme), lineWidth: 1))
        }
        .id("motionsInline")
        .onChange(of: demoTick) { _, _ in
            // Demo lives above the rows: bring it into view so
            // trying a lower row is never off-screen (#4).
            DispatchQueue.main.async {
                MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.45)) {
                    proxy.scrollTo("motionDemo", anchor: .center)
                }
            }
        }
        }
    }

    private var styleSegment: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(setText("أسلوب حركة التنقّل", "motionPage")).font(.caption.bold())
                .foregroundStyle(SetPal.muted(scheme))
            HStack(spacing: 0) {
                styleButton("slide", setText("انزلاق", "motionPageSlide"))
                styleButton("fade", setText("تلاشٍ", "motionPageFade"))
                styleButton("stack", setText("تكديس", "motionPageStack"))
                styleButton("cube", setText("مكعب", "motionPageCube"))
            }
            .padding(4)
            .background(SetPal.line(scheme).opacity(0.45))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(.horizontal, 16).padding(.bottom, 14)
    }

    private func styleButton(_ key: String, _ label: String) -> some View {
        Button { pageStyle = key; demo = "page"; demoTick += 1 } label: {
            Text(label).font(.subheadline.weight(pageStyle == key ? .bold : .regular))
                .foregroundStyle(pageStyle == key ? .primary : SetPal.muted(scheme))
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .background(pageStyle == key ? SetPal.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func motionRow(symbol: String, colors: [Color], title: String, desc: String,
                           binding: Binding<Bool>, alwaysEnabled: Bool = false,
                           tryAction: @escaping () -> Void) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(SetPal.muted(scheme))
                Button(L10n.t("tryIt")) {
                    if binding.wrappedValue && (alwaysEnabled || (!reduceAll && !systemReduce)) { tryAction() }
                    else { toasts.show(L10n.t("motionTryOff"), icon: "sparkles") }
                }
                .font(.caption.bold())
                .foregroundStyle(binding.wrappedValue && (alwaysEnabled || (!reduceAll && !systemReduce)) ? SetPal.emerald2 : SetPal.muted(scheme))
            }
            Spacer()
            Toggle("", isOn: binding).labelsHidden().tint(SetPal.emerald2)
                .disabled(!alwaysEnabled && (reduceAll || systemReduce))
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .opacity(alwaysEnabled || !(reduceAll || systemReduce) ? 1 : 0.55)
    }

    @ViewBuilder private var demoView: some View {
        switch demo {
        case "rolling":
            HStack {
                Text(setText("العدّادات المتحركة", "motionRolling"))
                Spacer()
                RollingNumber(value: demoTick, size: 28)
            }
        case "icons":
            HStack(spacing: 14) {
                ForEach(Array(["bell.fill", "heart.fill", "globe", "mappin.and.ellipse",
                               "moon.fill"].enumerated()), id: \.offset) { i, s in
                    SetIcon(symbol: s, colors: [SetPal.emerald2, SetPal.gold], motionIndex: i, popReplay: demoTick)
                }
            }.id(demoTick)
        case "carousel":
            CarouselDemo(tick: demoTick)
        case "drag":
            VStack(spacing: 8) {
                ForEach(demoTick % 2 == 0 ? ["A", "B", "C"] : ["B", "A", "C"], id: \.self) { c in
                    HStack { Image(systemName: "line.3.horizontal"); Text(c); Spacer() }
                        .padding(10).background(SetPal.emerald2.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .animation(MotionPrefs.anim("motionDrag", .spring(response: 0.4, dampingFraction: 0.8)), value: demoTick)
        case "scroll":
            // Scroll demo = progress bar filling + rows revealing,
            // distinct from the entrance demo below.
            VStack(spacing: 10) {
                ScrollDemoBar(tick: demoTick)
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 14).fill(SetPal.emerald2.opacity(0.15))
                        .frame(height: 44).revealOnAppear(i)
                }
            }.id(demoTick)
        case "entrance":
            VStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 14).fill(SetPal.gold.opacity(0.18))
                        .frame(height: 44).staggeredEntry(i, replay: demoTick)
                }
            }.id(demoTick)
        case "floating":
            HStack {
                Spacer()
                FloatingQuickMenu(actions: [
                    ("calendar", L10n.t("calendar"), { showDemoCalendar = true }),
                    ("magnifyingglass", L10n.t("quickSearch"), { showDemoSearch = true })
                ], autoOpen: true)
            }.id(demoTick)
            .sheet(isPresented: $showDemoCalendar) { CalendarSheet() }
            .sheet(isPresented: $showDemoSearch) {
                QuickSearchSheet(tab: Binding(
                    get: { 4 },
                    set: { NotificationCenter.default.post(
                        name: .goToTab, object: nil, userInfo: ["tab": $0]) }))
            }
        case "reveal":
            VStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 14).fill(SetPal.emerald2.opacity(0.15))
                        .frame(height: 44).revealOnAppear(i)
                }
            }.id(demoTick)
        case "barhide":
            BarHideDemo(tick: demoTick)
        case "audio":
            WaveformBars(active: true, progress: 0.45).id(demoTick)
        case "press":
            PressDemo(tick: demoTick)
        case "crescent":
            HStack { Spacer(); TripleCrescent(); Spacer() }.id(demoTick)
        default:
            PageDemo(tick: demoTick).id(demoTick)
        }
    }
}

struct BarHideDemo: View {
    let tick: Int
    @State private var hidden = false
    var body: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 14).fill(SetPal.emerald2.opacity(0.15))
                .frame(height: 44)
            Capsule().fill(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                          startPoint: .leading, endPoint: .trailing))
                .frame(height: 34)
                .offset(y: hidden ? 44 : 0)
                .opacity(hidden ? 0 : 1)
        }
        .frame(height: 92).clipped()
        .task(id: tick) {
            hidden = false
            try? await Task.sleep(nanoseconds: 500_000_000)
            MotionPrefs.perform("motionBarHide", MotionPrefs.barCurve) { hidden = true }
            try? await Task.sleep(nanoseconds: 900_000_000)
            MotionPrefs.perform("motionBarHide", MotionPrefs.barCurve) { hidden = false }
        }
    }
}

struct PressDemo: View {
    let tick: Int
    @State private var pressed = false
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(height: 56)
            .overlay(Text(L10n.t("motionPress")).font(.headline).foregroundStyle(.white))
            .scaleEffect(pressed ? 0.98 : 1)
            .task(id: tick) {
                pressed = false
                for _ in 0..<2 {
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    MotionPrefs.perform("motionPress", MotionPrefs.pressCurve) { pressed = true }
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    MotionPrefs.perform("motionPress", MotionPrefs.pressCurve) { pressed = false }
                }
            }
    }
}

struct ScrollDemoBar: View {
    let tick: Int
    @State private var fraction: CGFloat = 0
    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Capsule().fill(LinearGradient(colors: [Theme.gold, Theme.goldLight],
                                              startPoint: .trailing, endPoint: .leading))
                    .frame(width: geo.size.width * fraction, height: 3.5)
            }
        }
        .frame(height: 3.5)
        .task(id: tick) {
            fraction = 0
            MotionPrefs.perform("motionScroll", .easeInOut(duration: 1.2)) { fraction = 0.85 }
        }
    }
}

/// Real page-transition demo: two mini pages slide past each other
/// with the website values (in ∓64 scale .985, out ±42 scale .99,
/// .52s cubic-bezier(.32,.72,.24,1)) in the chosen style.
struct PageDemo: View {
    let tick: Int
    @AppStorage("motionPageStyle") private var pageStyle = "slide"
    @State private var forward = true
    var body: some View {
        ZStack {
            demoCard(title: setText("الصفحة الأولى", "motionPage"), gold: false)
                .offset(x: forward && pageStyle == "slide" ? 42 : 0)
                .opacity(forward ? (pageStyle == "stack" ? 0.55 : pageStyle == "cube" ? 0.35 : 0) : 1)
                .scaleEffect(forward ? (pageStyle == "stack" ? 0.94 : 0.99) : 1)
                .rotation3DEffect(.degrees(forward && pageStyle == "cube" ? -52 : 0),
                                  axis: (x: 0, y: 1, z: 0),
                                  anchor: .trailing, perspective: 0.55)
            demoCard(title: setText("الصفحة الثانية", "motionPage"), gold: true)
                .offset(x: forward ? 0 : (pageStyle == "fade" || pageStyle == "cube"
                                          ? 0 : pageStyle == "stack" ? -96 : -64))
                .opacity(forward ? 1 : (pageStyle == "cube" ? 0.35 : 0))
                .scaleEffect(forward ? 1 : 0.985)
                .rotation3DEffect(.degrees(forward || pageStyle != "cube" ? 0 : 52),
                                  axis: (x: 0, y: 1, z: 0),
                                  anchor: .leading, perspective: 0.55)
        }
        .frame(height: 92).clipped()
        .onAppear {
            forward = false
            DispatchQueue.main.async {
                MotionPrefs.perform("motionPage", MotionPrefs.pageCurve) { forward = true }
            }
        }
        .id(tick)
    }
    private func demoCard(title: String, gold: Bool) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(LinearGradient(colors: gold ? [SetPal.gold2, SetPal.gold]
                                              : [SetPal.emerald2, SetPal.emerald],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(Text(title).font(.headline).foregroundStyle(.white))
    }
}

/// Carousel demo that actually advances (website autoplay 6.5s;
/// demo advances faster so the motion is visible on tap).
struct CarouselDemo: View {
    let tick: Int
    @State private var index = 0
    var body: some View {
        VStack(spacing: 8) {
            TabView(selection: $index) {
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 16)
                        .fill(LinearGradient(colors: [SetPal.emerald2, SetPal.gold],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(Text("\(i + 1)").font(.title.bold()).foregroundStyle(.white))
                        .padding(.horizontal, 4).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 90)
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    Capsule().fill(i == index ? Theme.gold : Theme.line(.light))
                        .frame(width: i == index ? 22 : 7, height: 7)
                }
            }
            .animation(MotionPrefs.anim("motionCarousel", .easeInOut(duration: 0.25)), value: index)
        }
        .task(id: tick) {
            index = 0
            for _ in 0..<3 {
                try? await Task.sleep(nanoseconds: 900_000_000)
                MotionPrefs.perform("motionCarousel", .easeInOut(duration: 0.45)) { index = (index + 1) % 3 }
            }
        }
    }
}

struct MotionsPage: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            MotionsInline().padding(.horizontal, 16).padding(.bottom, 110)
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(L10n.t("motionSection"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - مزايا حساب سكينة (full page, real on-device data)

struct PerksPage: View {
    let name: String
    @AppStorage("accountVerified") private var verified = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(setText("مزايا سكينة", "perksTitle"))
                        .font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                    Text(setText("مزايا حقيقية شغالة على جهازك من غير أي حساب.",
                                 "optionalSignIn"))
                        .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                    if verified && !name.isEmpty {
                        Text("\(L10n.t("hello")) \(name)").font(.headline)
                            .foregroundStyle(SetPal.gold2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(LinearGradient(colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                                    SetPal.hex(0x07, 0x3d, 0x2b)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 24))

                Text(setText("لما تسجّل في التطبيق، تكسب إيه؟", "perksTitle")).font(.headline)
                SetCard {
                    perkRow(symbol: "bookmark.fill",
                            colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                            title: setText("حفظ تقدّمك", "perkSync"),
                            desc: setText("علامتك في المصحف ووردك وأذكارك محفوظة على جهازك",
                                          "perkSync"))
                    SetDivider()
                    perkRow(symbol: "doc.on.doc.fill",
                            colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                            title: setText("نسخة احتياطية", "backup"),
                            desc: setText("إعداداتك وواجهتك وحركاتك ترجع من نسخة تشاركها بنفسك",
                                          "backup"))
                    SetDivider()
                    perkRow(symbol: "chart.bar.fill",
                            colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                            title: setText("إحصائياتك وسلسلتك", "perkStats"),
                            desc: L10n.t("perkStats"))
                    SetDivider()
                    perkRow(symbol: "person.fill",
                            colors: [SetPal.hex(0xe3, 0xb3, 0x4e), SetPal.hex(0xa8, 0x7c, 0x1e)],
                            title: setText("تخصيص باسمك", "perkEarly"),
                            desc: L10n.t("perkEarly"))
                }

                SetSectionHead(title: setText("إحصائياتك على جهازك", "perkStats"), side: "")
                SetCard {
                    statRow(L10n.t("statsAdhkar"),
                            "\(HomeData.adhkarProgress().done) / \(HomeData.adhkarProgress().total)")
                    SetDivider()
                    statRow(L10n.t("statsTasbeeh"),
                            "\(UserDefaults.standard.integer(forKey: "tasbeehTotal"))")
                    SetDivider()
                    statRow(L10n.t("dailyWird"), "\(L10n.num(HomeData.wirdPages)) / \(L10n.num(HomeData.wirdGoal))")
                    SetDivider()
                    statRow(L10n.t("prayersPassedToday"), "\(L10n.num(HomeData.prayersPassed())) / \(L10n.num(5))")
                    SetDivider()
                    statRow(L10n.t("statsBookmarks"), "\(bookmarkCount)")
                    if lastSurah > 0 {
                        SetDivider()
                        statRow(L10n.t("continueReading"), "\(L10n.t("surah")) \(lastSurah)")
                    }
                }

                Text(setText("كل المزايا شغالة على جهازك من غير حساب: المواقيت والمصحف والأذكار والقبلة وإحصائياتك محفوظة على الجهاز.",
                             "optionalSignIn"))
                    .font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            .padding(16).padding(.bottom, 110)
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("مزايا سكينة", "perksTitle"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var bookmarkCount: Int {
        let marks = (UserDefaults.standard.string(forKey: "bookmarks") ?? "")
            .split(separator: ",").filter { !$0.isEmpty }.count
        let ayahMarks = (UserDefaults.standard.string(forKey: "ayahBookmarks") ?? "")
            .split(separator: ",").filter { !$0.isEmpty }.count
        return marks + ayahMarks
    }
    private var lastSurah: Int { UserDefaults.standard.integer(forKey: "lastSurah") }

    private func perkRow(symbol: String, colors: [Color], title: String, desc: String) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(Theme.emeraldText(scheme))
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }
}

// MARK: - حول سكينة (full page, website system)

struct AboutPage: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var showShare = false
    private let shareText = "سكينة — طمأنينة في كل لحظة\nمصحف كامل ١١٤ سورة، مواقيت صلاة، أذكار وسبحة، قبلة، رمضان وويدجت.\nالحقوق محفوظة للمبرمج علاء عبد السلام"
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                                 startPoint: .top, endPoint: .bottom))
                            .frame(width: 86, height: 86)
                            .shadow(color: SetPal.gold.opacity(0.55), radius: 14)
                        Image(systemName: "moon.fill")
                            .font(.system(size: 40)).foregroundStyle(Theme.emeraldText(scheme))
                    }
                    Text("سكينة").font(.system(size: 34, weight: .bold)).foregroundStyle(.white)
                    Text(L10n.t("aboutTagline")).foregroundStyle(.white.opacity(0.85))
                    Text("\(L10n.t("version")) \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""))")
                        .font(.caption.bold()).foregroundStyle(SetPal.gold2)
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .background(Color.white.opacity(0.12)).clipShape(Capsule())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28).padding(.horizontal, 20)
                .background(LinearGradient(colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                                    SetPal.hex(0x07, 0x3d, 0x2b)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 24))

                HStack(spacing: 12) {
                    statCard(L10n.num(114), setText("سورة", "surah"))
                    statCard(L10n.num(6236), setText("آية", "ayahs"))
                    statCard(L10n.num(7), setText("لغات", "language"))
                }

                SetSectionHead(title: setText("مميزات سكينة", "allFeatures"),
                               side: setText("كلها شغالة في التطبيق", "allFeatures"))
                SetCard {
                    featureRow(symbol: "clock.fill",
                               colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                               title: setText("مواقيت الصلاة", "prayerTimesTitle"),
                               desc: setText("عدّاد حي للصلاة القادمة وتنبيه عند الأذان", "prayerTimesTitle"))
                    SetDivider()
                    featureRow(symbol: "book.fill",
                               colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)],
                               title: setText("المصحف كاملًا", "mushaf"),
                               desc: setText("١١٤ سورة و٦٢٣٦ آية، وتابع من حيث وقفت", "surahs114"))
                    SetDivider()
                    featureRow(symbol: "sparkles",
                               colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)],
                               title: setText("الأذكار والسبحة", "adhkar"),
                               desc: setText("أذكار الصباح والمساء والنوم وعدّاد إلكتروني", "adhkar"))
                    SetDivider()
                    featureRow(symbol: "location.north.fill",
                               colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                               title: setText("اتجاه القبلة", "qiblaWord"),
                               desc: setText("بوصلة حية توجّهك للكعبة من مدينتك", "qiblaDirection"))
                    SetDivider()
                    featureRow(symbol: "square.grid.2x2.fill",
                               colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)],
                               title: setText("واجهتان على ذوقك", "interface"),
                               desc: setText("«البسيط» الهادئ و«المميز» الغني — بدّل بينهما من الإعدادات",
                                             "interface"))
                    SetDivider()
                    featureRow(symbol: "moon.stars.fill",
                               colors: [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x0d, 0x14, 0x28)],
                               title: setText("قسم رمضان الموسمي", "khatma"),
                               desc: setText("عدّاد وإمساكية وإفطار وسحور وختمة — يبرز قرب الشهر ويهدى بعده",
                                             "khatma"))
                    SetDivider()
                    featureRow(symbol: "wand.and.stars",
                               colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                               title: setText("حركات اختيارية", "motionSection"),
                               desc: setText("كل حركة ليها مفتاحها في «الحركات والمؤثرات»", "motionSubtitle"))
                    SetDivider()
                    featureRow(symbol: "square.on.square",
                               colors: [SetPal.hex(0x1a, 0x9d, 0xb5), SetPal.hex(0x0d, 0x6e, 0x80)],
                               title: L10n.t("widgetSection"),
                               desc: setText("«الأقوى» و«الهدوء» للشاشة الرئيسية والقفل", "widgetSubtitle"))
                }

                HStack(spacing: 12) {
                    Button { showShare = true } label: {
                        Label(setText("شارك التطبيق", "shareAyah"), systemImage: "square.and.arrow.up")
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                       startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressStyle())
                    Button {
                        UIPasteboard.general.string = shareText
                        toasts.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                    } label: {
                        Label(setText("نسخ المعلومات", "copyAyah"), systemImage: "doc.on.doc")
                            .font(.headline).foregroundStyle(Theme.emeraldText(scheme))
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(SetPal.card(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .stroke(SetPal.line(scheme), lineWidth: 1))
                    }
                    .buttonStyle(PressStyle())
                }

                VStack(spacing: 4) {
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(.headline).foregroundStyle(SetPal.gold2)
                    Text(setText("سكينة — طمأنينة في كل لحظة", "aboutTagline"))
                        .font(.caption).foregroundStyle(.white.opacity(0.75))
                }
                .frame(maxWidth: .infinity)
                .padding(18)
                .background(Color.black.opacity(0.88))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .padding(16).padding(.bottom, 110)
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(L10n.t("aboutSakina"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { ShareSheet(items: [shareText]) }
    }

    private func statCard(_ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.title2.bold()).foregroundStyle(Theme.emeraldText(scheme))
            Text(label).font(.caption).foregroundStyle(SetPal.muted(scheme))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
    }

    private func featureRow(symbol: String, colors: [Color], title: String, desc: String) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }
}
