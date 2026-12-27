import SwiftUI
import UIKit
import CoreLocation
import UserNotifications

// MARK: - الموقع والمواقيت (sheet)

final class SetLocationFinder: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onFound: ((CLLocationCoordinate2D) -> Void)?
    var onFail: (() -> Void)?
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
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
        // Fresh fix only: requestLocation first delivers the
        // cached (possibly pre-travel) coordinate. Wait for a
        // current one instead of stamping the old place as
        // "my current location".
        guard let location = locations.last,
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy < 5000,
              abs(location.timestamp.timeIntervalSinceNow) < 120
        else { return }
        onFound?(location.coordinate)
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
    /// True once the user picks a method themselves: choosing a
    /// city afterwards must not silently overwrite their method.
    @AppStorage("methodManual") private var methodManual = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @StateObject private var finder = SetLocationFinder()
    @State private var refreshedStaleLocation = false

    /// Website city list (name, country, lat, lng, method, IANA zone)
    /// — the app's presets plus Istanbul and London from the website.
    /// The zone is the city's own: times are computed, displayed,
    /// notified and widgeted in it, not the device zone (#12).
    private let cities: [(String, String, Double, Double, String, String)] = [
        ("القاهرة", "مصر", 30.0444, 31.2357, "egyptian", "Africa/Cairo"),
        ("الإسكندرية", "مصر", 31.2001, 29.9187, "egyptian", "Africa/Cairo"),
        ("مكة المكرمة", "السعودية", 21.4225, 39.8262, "ummAlQura", "Asia/Riyadh"),
        ("المدينة المنورة", "السعودية", 24.4672, 39.6111, "ummAlQura", "Asia/Riyadh"),
        ("الرياض", "السعودية", 24.7136, 46.6753, "ummAlQura", "Asia/Riyadh"),
        ("دبي", "الإمارات", 25.2048, 55.2708, "dubai", "Asia/Dubai"),
        ("أبوظبي", "الإمارات", 24.4539, 54.3773, "dubai", "Asia/Dubai"),
        ("الكويت", "الكويت", 29.3759, 47.9774, "kuwait", "Asia/Kuwait"),
        ("الدوحة", "قطر", 25.2854, 51.5310, "qatar", "Asia/Qatar"),
        ("عمّان", "الأردن", 31.9454, 35.9284, "muslimWorldLeague", "Asia/Amman"),
        ("القدس", "فلسطين", 31.7683, 35.2137, "muslimWorldLeague", "Asia/Jerusalem"),
        ("إسطنبول", "تركيا", 41.0082, 28.9784, "turkey", "Europe/Istanbul"),
        ("لندن", "بريطانيا", 51.5074, -0.1278, "muslimWorldLeague", "Europe/London")
    ]

    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: L10n.t("locationCity"),
                           subtitle: setText("المواقيت تُحسب فعليًا لمدينتك وتاريخ اليوم — اختر المدينة وطريقة الحساب",
                                             "timesComputedCity"))
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Button { useMyLocation() } label: {
                        Text(setText("استخدم موقعي الحالي", "useMyLocation"))
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                       startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    SetCard {
                        ForEach(Array(cities.enumerated()), id: \.offset) { index, city in
                            if index > 0 { SetDivider() }
                            Button { select(city) } label: {
                                HStack(spacing: 13) {
                                    SetIcon(symbol: "mappin.and.ellipse",
                                            colors: [SetPal.hex(0xe0, 0x55, 0x6b),
                                                     SetPal.hex(0xb0, 0x2a, 0x44)])
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(CityNames.display(city.0)).font(AppFont.ui(size: 15.5, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text("\(CityNames.display(city.1)) — \((CalculationMethod(rawValue: city.4) ?? .egyptian).localizedName)")
                                            .font(AppFont.ui(size: 12.5))
                                            .foregroundStyle(Theme.muted(scheme))
                                    }
                                    Spacer()
                                    if Prefs.city.name == city.0 {
                                        Text(setText("الحالية", "currentWord")).font(.caption2.bold())
                                            .foregroundStyle(Theme.emeraldText(scheme))
                                            .padding(.horizontal, 10).padding(.vertical, 4)
                                            .background(SetPal.emerald2.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                        .font(AppFont.ui(size: 13, weight: .semibold))
                                        .foregroundStyle(Theme.muted(scheme))
                                }
                                .padding(.horizontal, 16).padding(.vertical, 13)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        }
                    }
                    Text(L10n.t("method")).font(.headline)
                    SetCard {
                        ForEach(Array(CalculationMethod.allCases.enumerated()), id: \.offset) { index, m in
                            if index > 0 { SetDivider() }
                            Button {
                                method = m.rawValue
                                methodManual = true
                                syncAll()
                                toastCenterOpt?.show("\(L10n.t("method")): \(m.localizedName)", icon: "mappin.and.ellipse")
                            } label: {
                                HStack {
                                    Text(m.localizedName).foregroundStyle(.primary)
                                    Spacer()
                                    if method == m.rawValue {
                                        Text(setText("الحالية", "currentWord")).font(.caption2.bold())
                                            .foregroundStyle(Theme.emeraldText(scheme))
                                            .padding(.horizontal, 10).padding(.vertical, 4)
                                            .background(SetPal.emerald2.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 13)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        }
                    }
                    Text(setText("حساب العصر", "asrCalculation")).font(.headline)
                    HStack(spacing: 0) {
                        asrButton(AsrMadhab.standard.rawValue, L10n.t("madhab_standard"))
                        asrButton(AsrMadhab.hanafi.rawValue, L10n.t("madhab_hanafi"))
                    }
                    .padding(4)
                    .background(Theme.line(scheme).opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    HStack {
                        Text("\(L10n.t("manualAdjust")): \(L10n.num(minuteAdjust)) \(L10n.t("minutesWord"))")
                        Spacer()
                        Stepper("", value: $minuteAdjust, in: -30...30).labelsHidden()
                        .accessibilityLabel(L10n.t("manualAdjust"))
                        .accessibilityValue(L10n.num(minuteAdjust))
                    }
                    .padding(16)
                    .background(Theme.card(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .stroke(Theme.line(scheme), lineWidth: 1))
                    Text("\(CityNames.display(Prefs.city.name)) — \(L10n.t("qiblaFrom")) \(L10n.num(qiblaBearing))° \(L10n.t("fromNorth")).")
                        .font(.caption).foregroundStyle(Theme.muted(scheme))
                    if Prefs.city.name == "موقعي الحالي" {
                        Text(currentLocationAgeText)
                            .font(.caption)
                            .foregroundStyle(currentLocationStale ? .orange
                                             : Theme.muted(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 124)
            }
        }
        .background(Theme.bg(scheme))
        .navigationTitle(L10n.t("locationCity"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: minuteAdjust) { _, _ in syncAll() }
        .onAppear {
            // Travelled since "my location" was stored? Refresh
            // it once instead of computing times for the old
            // place under a "current location" label.
            if currentLocationStale, !refreshedStaleLocation {
                refreshedStaleLocation = true
                useMyLocation()
            }
        }
    }

    private var currentLocationStale: Bool {
        guard Prefs.city.name == "موقعي الحالي" else { return false }
        let updated = UserDefaults.standard.double(forKey: "customCityUpdatedAt")
        let tzChanged = UserDefaults.standard.string(forKey: "customCityTimeZoneID")
            != TimeZone.current.identifier
        return updated == 0
            || Date().timeIntervalSince1970 - updated > 86_400
            || tzChanged
    }
    private var currentLocationAgeText: String {
        let updated = UserDefaults.standard.double(forKey: "customCityUpdatedAt")
        guard updated > 0 else {
            return biText("موقعك الحالي محتاج تحديث — اضغط «استخدم موقعي الحالي»",
                          "Your current location needs refreshing — tap Use my location")
        }
        let date = Date(timeIntervalSince1970: updated)
        return biText("آخر تحديث لموقعك: \(Fmt.gregorian(date))",
                      "Location last updated: \(Fmt.gregorian(date))")
            + (currentLocationStale
               ? biText(" — بيتم تحديثه دلوقتي لو سافرت",
                        " — refreshing now in case you travelled")
               : "")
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
            toastCenterOpt?.show(setTextFmt("حساب العصر: \(label)", "asrCalculationColon", "\(label)"), icon: "sun.min.fill")
        } label: {
            Text(label).font(.subheadline.weight(madhab == key ? .bold : .regular))
                .foregroundStyle(madhab == key ? .primary : Theme.muted(scheme))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(madhab == key ? Theme.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
    }

    private func select(_ city: (String, String, Double, Double, String, String)) {
        cityName = city.0
        // City default method applies only until the user picks
        // a method themselves; never overwrite it silently.
        if !methodManual { method = city.4 }
        UserDefaults.standard.removeObject(forKey: "customCityUpdatedAt")
        UserDefaults.standard.set(city.0, forKey: "customCityName")
        UserDefaults.standard.set(city.2, forKey: "customCityLat")
        UserDefaults.standard.set(city.3, forKey: "customCityLng")
        UserDefaults.standard.set(city.5, forKey: "customCityTimeZoneID")
        UserDefaults(suiteName: WidgetSync.appGroup)?
            .set(city.5, forKey: "sakina.timeZoneID")
        syncAll()
        let methodName = (CalculationMethod(rawValue: method) ?? .egyptian).localizedName
        toastCenterOpt?.show("\(L10n.t("cityChanged")) \(CityNames.display(city.0)) — \(L10n.t("method")): \(methodName)",
                    icon: "mappin.and.ellipse")
    }

    private func useMyLocation() {
        finder.onFound = { coord in
            UserDefaults.standard.set("موقعي الحالي", forKey: "customCityName")
            UserDefaults.standard.set(coord.latitude, forKey: "customCityLat")
            UserDefaults.standard.set(coord.longitude, forKey: "customCityLng")
            UserDefaults.standard.set(Date().timeIntervalSince1970,
                                      forKey: "customCityUpdatedAt")
            // My location means the device zone, stored explicitly so
            // the widget does not fall back to a preset city's zone.
            UserDefaults.standard.set(TimeZone.current.identifier,
                                      forKey: "customCityTimeZoneID")
            UserDefaults(suiteName: WidgetSync.appGroup)?
                .set(TimeZone.current.identifier, forKey: "sakina.timeZoneID")
            cityName = "موقعي الحالي"
            syncAll()
            toastCenterOpt?.show(setText("تم تحديد موقعك — المواقيت والقبلة حسب مكانك", "locationSetNote"),
                        icon: "location.fill")
        }
        finder.onFail = {
            toastCenterOpt?.show(setText("لم يتم السماح بالموقع — اختر مدينتك من القائمة", "locationDeniedChoose"),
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
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var confirmReset = false
    @State private var backupText = ""
    @State private var showShare = false
    @State private var confirmRestore = false
    @State private var pendingRestore: [String: Any] = [:]
    @State private var restoreError: String? = nil
    @State private var confirmClearCache = false
    @State private var confirmDeleteAudio = false
    @State private var sizeTick = 0
    /// nil until measured: chips show "…" instead of flashing a
    /// false zero size first (build 95 audit, small #9).
    @State private var sizes: (quran: Int64, audio: Int64, cache: Int64, app: Int64)? = nil
    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: setText("التخزين والنسخ الاحتياطي", "storageAndBackup"),
                           subtitle: setText("المصحف محفوظ داخل التطبيق، وتقدّمك على جهازك — صدّره كنسخة تحتفظ بيها",
                                             "storageDescLong"))
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SetCard {
                        // Real measured sizes (build 92), not labels.
                        storageRow(title: setText("المصحف كاملًا", "fullQuran"),
                                   desc: setText("١١٤ سورة — ٦٢٣٦ آية، داخل التطبيق نفسه", "surahsInsideApp"),
                                   chip: sizes.map { sizeLabel($0.quran) } ?? "…")
                        SetDivider()
                        storageRow(title: L10n.t("audioDownloadsWord"),
                                   desc: setText("أذان وتلاوات محمّلة للاستماع دون إنترنت", "offlineAudioDesc"),
                                   chip: sizes.map { sizeLabel($0.audio) } ?? "…")
                        SetDivider()
                        storageRow(title: L10n.t("cache"),
                                   desc: setText("ملفات مؤقتة وذاكرة صوت مؤقتة", "tempAndAudioCache"),
                                   chip: sizes.map { sizeLabel($0.cache) } ?? "…")
                        SetDivider()
                        storageRow(title: setText("إعداداتك وتقدّمك", "yourSettingsProgress"),
                                   desc: setText("الواجهة والحركات والعلامات والعدادات", "interfaceMotionBookmarks"),
                                   chip: sizes.map { sizeLabel($0.app) } ?? "…")
                    }
                    .id(sizeTick)
                    HStack(spacing: 12) {
                        Button { confirmClearCache = true } label: {
                            Text(setText("مسح المؤقت", "clearCacheShort")).font(.headline)
                                .foregroundStyle(Theme.emeraldText(scheme))
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Theme.card(scheme))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16)
                                    .stroke(Theme.line(scheme), lineWidth: 1))
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        Button { exportBackup() } label: {
                            Text(setText("تصدير نسخة احتياطية", "exportBackup")).font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                           startPoint: .top, endPoint: .bottom))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                    Text(L10n.t("clearTempNote"))
                        .font(.caption).foregroundStyle(Theme.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                    if let sizes, sizes.audio > 0 {
                        Button(role: .destructive) { confirmDeleteAudio = true } label: {
                            Text("\(L10n.t("deleteAudioDownloads")) — \(sizeLabel(sizes.audio))")
                                .font(.headline)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(Theme.card(scheme))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16)
                                    .stroke(Theme.line(scheme), lineWidth: 1))
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                    Text(setText("النسخة الاحتياطية ملف صغير فيه إعداداتك وتقدّمك الحالي — احفظه عندك.",
                                 "backupFileNote"))
                        .font(.caption).foregroundStyle(Theme.muted(scheme))
                    if UserDefaults.standard.string(forKey: "customCityName") == "موقعي الحالي" {
                        Text(biText("تنبيه: النسخة فيها إحداثيات موقعك الحالي الدقيقة — شاركها بس مع اللي تثق فيه",
                                    "Note: this backup contains your precise current-location coordinates — only share it with people you trust"))
                            .font(.caption).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(L10n.t("backupPlainNote"))
                        .font(.caption).foregroundStyle(Theme.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(L10n.t("restoreBackup")).font(.headline)
                    TextField(L10n.t("pasteBackup"), text: $backupText, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(14)
                        .background(Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(Theme.line(scheme), lineWidth: 1))
                    Button { restoreBackup() } label: {
                        Text(L10n.t("restoreBackup")).font(.headline).foregroundStyle(Theme.emeraldText(scheme))
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(SetPal.emerald2.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    if let restoreError {
                        Text(restoreError).font(.caption).foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button(role: .destructive) { confirmReset = true } label: {
                        Text(L10n.t("resetAppData")).font(.headline)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                }
                .padding(.horizontal, 20).padding(.bottom, 124)
            }
        }
        .background(Theme.bg(scheme))
        .onAppear { Self.pruneDailyKeys() }
        .task(id: sizeTick) {
            let computed = await Task.detached(priority: .utility) {
                (Self.quranDataBytes, Self.audioDownloadBytes,
                 Self.cacheBytes, Self.appDataBytes)
            }.value
            if !Task.isCancelled { sizes = computed }
        }
        .navigationTitle(setText("التخزين والنسخ الاحتياطي", "storageAndBackup"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { ShareSheet(items: [backupText]).presentedSheetContent() }
        .confirmationDialog(
            setText("استعادة النسخة هتستبدل إعداداتك وتقدّمك الحاليين. أكمل؟", "restoreReplaceConfirm"),
            isPresented: $confirmRestore, titleVisibility: .visible) {
            Button(setText("استبدل واستعد", "replaceAndRestore"), role: .destructive) {
                applyRestore(pendingRestore)
                pendingRestore = [:]
            }
            Button(L10n.t("cancel"), role: .cancel) { pendingRestore = [:] }
        }
        .confirmationDialog(L10n.t("clearCacheConfirm"), isPresented: $confirmClearCache,
                            titleVisibility: .visible) {
            Button(L10n.t("clearCache"), role: .destructive) { clearTemporaryFiles() }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
        .confirmationDialog(L10n.t("deleteAudioDownloads"), isPresented: $confirmDeleteAudio,
                            titleVisibility: .visible) {
            Button(L10n.t("deleteAudioDownloads"), role: .destructive) {
                deleteAudioDownloads()
            }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
        .confirmationDialog(L10n.t("resetAppData"), isPresented: $confirmReset) {
            Button(L10n.t("reset"), role: .destructive) { resetAllAppData() }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
    }

    private func storageRow(title: String, desc: String, chip: String) -> some View {
        HStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(desc).font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
            }
            Spacer()
            Text(chip).font(.caption2.bold()).foregroundStyle(Theme.emeraldText(scheme))
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(SetPal.emerald2.opacity(0.12)).clipShape(Capsule())
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    // MARK: Real storage sizes + clearing (build 92)

    private static var audioFolder: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory,
                                 in: .userDomainMask).first?
            .appendingPathComponent("SakinaAudio", isDirectory: true)
    }
    private static func directoryBytes(_ url: URL?) -> Int64 {
        guard let url,
              let items = FileManager.default.enumerator(
                at: url, includingPropertiesForKeys: [.fileSizeKey],
                options: [.skipsHiddenFiles]) else { return 0 }
        var total: Int64 = 0
        for case let file as URL in items {
            total += Int64((try? file.resourceValues(
                forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
        return total
    }
    private static var audioDownloadBytes: Int64 { directoryBytes(audioFolder) }
    private static var cacheBytes: Int64 {
        let caches = FileManager.default.urls(for: .cachesDirectory,
                                              in: .userDomainMask).first
        let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
        // URLCache disk storage lives INSIDE the caches directory:
        // adding currentDiskUsage counted it twice (audit #9).
        return directoryBytes(caches) + directoryBytes(tmp)
    }
    private static var quranDataBytes: Int64 {
        guard let url = Bundle.main.url(forResource: "quran",
                                        withExtension: "json"),
              let size = (try? url.resourceValues(
                forKeys: [.fileSizeKey]))?.fileSize else { return 0 }
        return Int64(size)
    }
    private static var appDataBytes: Int64 {
        // Preferences plist(s): standard + App Group containers.
        var total: Int64 = 0
        let fm = FileManager.default
        if let lib = fm.urls(for: .libraryDirectory,
                             in: .userDomainMask).first {
            total += directoryBytes(
                lib.appendingPathComponent("Preferences", isDirectory: true))
        }
        if let group = fm.containerURL(
            forSecurityApplicationGroupIdentifier: WidgetSync.appGroup) {
            total += directoryBytes(
                group.appendingPathComponent("Library/Preferences",
                                             isDirectory: true))
        }
        return total
    }
    private func sizeLabel(_ bytes: Int64) -> String {
        let f = ByteCountFormatter()
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }
    /// Temporary files incl. streamed-audio cache; offline
    /// downloads (Application Support/SakinaAudio) are NOT touched.
    private func clearTemporaryFiles(quiet: Bool = false) {
        URLCache.shared.removeAllCachedResponses()
        let fm = FileManager.default
        let bases: [URL?] = [fm.urls(for: .cachesDirectory, in: .userDomainMask).first,
                             URL(fileURLWithPath: NSTemporaryDirectory())]
        for base in bases {
            guard let base,
                  let items = try? fm.contentsOfDirectory(
                    at: base, includingPropertiesForKeys: nil) else { continue }
            for item in items { try? fm.removeItem(at: item) }
        }
        sizeTick += 1
        if !quiet { toastCenterOpt?.show(L10n.t("cacheCleared"), icon: "trash.fill") }
    }
    private func deleteAudioDownloads(quiet: Bool = false) {
        AudioDownloads.shared.resetState()
        if let folder = Self.audioFolder {
            try? FileManager.default.removeItem(at: folder)
        }
        sizeTick += 1
        if !quiet { toastCenterOpt?.show(L10n.t("doneWord"), icon: "trash.fill") }
    }
    /// Full reset (build 92): notifications, standard + App Group
    /// defaults, downloaded audio, caches, alternate icon.
    private func resetAllAppData() {
        // Motion migration flags survive the wipe: clearing them
        // re-ran the one-time migration on next launch and forced
        // every motion switch back on, undoing switches the user
        // turned off after the reset in the same session.
        let motionFlags = ["motionDefaultsV94", "motionDefaultsV95",
                           SettingsRepair106.flagKey]
            .filter { UserDefaults.standard.bool(forKey: $0) }
        // Epoch first: any notification work already in flight
        // (scheduler/focus/preview) is dropped, never re-added
        // after the reset removes everything (audit #5).
        NotificationScheduler.invalidatePendingWork()
        DhikrCounts.clearPending()
        AudioDownloads.shared.resetState()
        AudioEngine.shared.stop()
        // ALL pending alerts, including focus reminders and the
        // adhan preview (prefix cancel left those behind to fire
        // after a full reset).
        UNUserNotificationCenter.current()
            .removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current()
            .removeAllDeliveredNotifications()
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }
        if let group = UserDefaults(suiteName: WidgetSync.appGroup) {
            for key in Array(group.dictionaryRepresentation().keys) {
                group.removeObject(forKey: key)
            }
        }
        for flag in motionFlags {
            UserDefaults.standard.set(true, forKey: flag)
        }
        // SMALL7: the reset is the moment a failed marker write
        // bites — re-verify/retry the durable marker now (and
        // re-assert both flags), not only at next launch.
        SakinaApp.verifyMigrationMarker()
        SleepTimerStore.shared.cancel()
        deleteAudioDownloads(quiet: true)
        clearTemporaryFiles(quiet: true)
        if UIApplication.shared.supportsAlternateIcons,
           UIApplication.shared.alternateIconName != nil {
            UIApplication.shared.setAlternateIconName(nil) { _ in }
        }
        // Clear the App Group instead of re-syncing defaults:
        // a fresh sync stamp over Cairo defaults presented the
        // reset state to widgets as synced user data. Empty
        // group = widgets show their honest default note.
        WidgetSync.resetToDefault()
        // Delayed sweeps: a scheduler pass already inside its add
        // loop when the reset landed can have center.add calls
        // processed after removeAllPending above, resurrecting
        // alerts. The old single 2s sweep (build 98 BIG4) missed
        // adds the system processed later than that, so sweep
        // repeatedly out to 30s — only while this reset is still
        // the latest epoch and every alert toggle is still off
        // (a re-enable meanwhile wins). Focus/preview ids are
        // swept only in the first pass: a focus session or
        // preview the user starts after the reset is legitimate
        // and must not be deleted by a later sweep, while
        // scheduler prefixes can never be legitimate with every
        // toggle off.
        let resetEpoch = NotificationScheduler.epoch
        let resetAt = Date()
        for (index, delay) in [2.0, 6.0, 15.0, 30.0].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard resetEpoch == NotificationScheduler.epoch,
                      !["notifOn", "salawatOn", "ramadanAlerts"].contains(
                        where: { UserDefaults.standard.bool(forKey: $0) })
                else { return }
                let center = UNUserNotificationCenter.current()
                center.getPendingNotificationRequests { pending in
                    guard resetEpoch == NotificationScheduler.epoch,
                          !["notifOn", "salawatOn", "ramadanAlerts"]
                            .contains(where: {
                                UserDefaults.standard.bool(forKey: $0)
                            })
                    else { return }
                    center.removePendingNotificationRequests(
                        withIdentifiers: pending.filter { request in
                            if NotificationScheduler.prefixes.contains(
                                where: { request.identifier.hasPrefix($0) }) {
                                return true
                            }
                            // First pass only, and only requests
                            // that predate the reset: a preview
                            // fires 3s after scheduling and a
                            // focus end matches focusEndAt, so a
                            // session/preview started AFTER the
                            // reset is never swept.
                            guard index == 0 else { return false }
                            switch request.identifier {
                            case "adhan-preview":
                                let fire = (request.trigger
                                    as? UNTimeIntervalNotificationTrigger)?
                                    .nextTriggerDate()
                                return fire.map {
                                    $0 <= resetAt.addingTimeInterval(3.5)
                                } ?? true
                            case "sakinaFocus5", "sakinaFocusEnd":
                                return UserDefaults.standard.double(
                                    forKey: "focusEndAt")
                                    <= resetAt.timeIntervalSince1970
                            default:
                                return false
                            }
                        }.map(\.identifier))
                }
            }
        }
        sizeTick += 1
        toastCenterOpt?.show(L10n.t("doneWord"), icon: "arrow.counterclockwise")
    }

    /// Daily step keys (step-<date>-<id>, written by Home) would
    /// otherwise accumulate forever; keep only today's.
    static func pruneDailyKeys() {
        let defaults = UserDefaults.standard
        let todayPrefix = "step-\(HomeData.todayKey)-"
        for key in defaults.dictionaryRepresentation().keys
        where key.hasPrefix("step-") && !key.hasPrefix(todayPrefix) {
            defaults.removeObject(forKey: key)
        }
    }

    private func exportBackup() {
        Self.pruneDailyKeys()
        // Complete backup: settings AND progress (khatma, counters,
        // bookmarks, last reading/listening, adhan choices, Ramadan).
        let keys = ["interface", "language", "languageExplicit", "appearance", "accentTheme",
                    "cityName", "method", "madhab", "minuteAdjust", "quranFontSize",
                    "fontFamily", "bookmarks", "homeOrder", "homeOrderSimple", "accountName",
                    "accountVerified", "ayahBookmarks", "haptics", "notifOn", "reminder10",
                    "salawatOn", "ramadanAlerts", "widgetFace", "widgetStyle",
                    "customCityName", "customCityLat", "customCityLng",
                    "customCityTimeZoneID",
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
                    "adhanVibrate", "adhanFajrSpecial", "prayerTblTab", "settingsPath",
                    "prayerTracking", "qadaCounts", "savedDuaDraft",
                    "focusMinutes", "focusCount", "motionCompass",
                    "motionAyahFollow", "methodManual", "wirdAyahCarry",
                    "wirdCreditDate", "wirdCreditMax", "wirdCarryDate",
                    "recitSleepEnds", "motionDefaultsV94", "motionDefaultsV95",
                    SettingsRepair106.flagKey]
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
        // Saved duas are Data in defaults: carry them base64 so
        // the backup is complete (tracking/qada/duas/focus were
        // silently missing before build 94).
        for key in UserDefaults.standard.dictionaryRepresentation().keys
        where key.hasPrefix("quickUse-") {
            dict[key] = UserDefaults.standard.integer(forKey: key)
        }
        if let duas = UserDefaults.standard.data(forKey: "savedDuas") {
            dict["savedDuasB64"] = duas.base64EncodedString()
        }
        // Today's home steps + chosen alternate icon were missing
        // from the backup (build 95 audit, small #9).
        for id in ["pray", "wird", "adhkar"] {
            let key = "step-\(HomeData.todayKey)-\(id)"
            if let v = UserDefaults.standard.object(forKey: key) {
                dict[key] = v
            }
        }
        dict["alternateIconName"] =
            UIApplication.shared.alternateIconName ?? ""
        dict["_sakinaBackup"] = 3
        if let data = try? JSONSerialization.data(withJSONObject: dict),
           let text = String(data: data, encoding: .utf8) {
            backupText = text
            MotionPrefs.presentSheet { showShare = true }
            toastCenterOpt?.show(setText("تم تصدير النسخة الاحتياطية", "backupExported"), icon: "doc.on.doc.fill")
        }
    }

    /// Validate FIRST, apply only after confirmation (#8): marker and
    /// version, strict JSON types (a number is not a Bool and vice
    /// versa), enum membership and numeric ranges. Any invalid entry
    /// rejects the WHOLE backup — nothing is half-applied.
    private func restoreBackup() {
        restoreError = nil
        guard let validated = validatedBackup() else {
            restoreError = L10n.t("invalidBackup")
            toastCenterOpt?.show(L10n.t("invalidBackup"), icon: "xmark.circle.fill")
            return
        }
        pendingRestore = validated
        confirmRestore = true
    }

    private func validatedBackup() -> [String: Any]? {
        let stringKeys: Set<String> = ["interface", "language", "appearance", "accentTheme",
            "cityName", "method", "madhab", "fontFamily", "bookmarks", "homeOrder",
            "homeOrderSimple", "accountName", "ayahBookmarks", "widgetFace", "widgetStyle",
            "customCityName", "customCityTimeZoneID", "motionPageStyle", "khatmaPlanName",
            "khatmaPlan", "khatmaDone", "khatmaWirdDate", "tasbeehPhrase", "salawatDate",
            "dhikrCounts", "dhikrCountsDate", "adhkarDoneDate", "recitFavourites",
            "recitLastReader", "adhanChoice", "settingsPath",
            "alternateIconName",
            "wirdCreditDate", "wirdCreditMax", "wirdCarryDate",
            "prayerTracking", "qadaCounts", "savedDuasB64", "savedDuaDraft",
            "adhanFor_fajr", "adhanFor_dhuhr", "adhanFor_asr",
            "adhanFor_maghrib", "adhanFor_isha"]
        let intRanges: [String: ClosedRange<Int>] = [
            "minuteAdjust": -30...30, "tasbeehTotal": 0...10_000_000,
            "tasbeehCount": 0...10_000_000, "tasbeehTarget": 1...100_000,
            "salawatCount": 0...10_000_000, "salawatTarget": 1...100_000,
            "khatmaPagesTotal": 0...1_000_000, "khatmaPlanPages": 0...604,
            "khatmaWirdToday": 0...604, "adhkarDoneCount": 0...100_000,
            "lastSurah": 1...114, "lastAyah": 1...286, "mushafSegment": 0...10,
            "recitLastSurah": 0...114, "recitRepeatMode": 0...2, "prayerTblTab": 0...1,
            "focusMinutes": 1...240, "focusCount": 0...100_000,
            "wirdAyahCarry": 0...9]
        let doubleRanges: [String: ClosedRange<Double>] = [
            "quranFontSize": 12...60, "customCityLat": -90...90,
            "customCityLng": -180...180, "recitLastPosition": 0...100_000,
            "recitLastDuration": 0...100_000, "recitSpeed": 0.25...3,
            "adhanVolume": 0...1, "adhanFade": 0...60,
            // Export writes the sleep-timer end as epoch seconds
            // (build 98 BIG2: it was exported but not allowlisted,
            // so restore rejected the app's own backup). Accept
            // any plausible epoch; applyRestore drops it as a
            // transient timer instead of re-arming it.
            "recitSleepEnds": 0...4_102_444_800]
        let boolKeys: Set<String> = ["haptics", "notifOn", "reminder10", "salawatOn",
            "ramadanAlerts", "languageExplicit", "accountVerified", "mushafPageMode",
            "adhanFadeOn", "adhanVibrate", "adhanFajrSpecial",
            "motionReduceAll", "motionPage", "motionScroll", "motionEntrance", "motionIcons",
            "motionCrescent", "motionRolling", "motionCarousel", "motionDrag",
            "motionFloating", "motionToasts", "motionPress", "motionAudio",
            "motionReveal", "motionBarHide", "motionCompass",
            "motionAyahFollow", "methodManual",
            "motionDefaultsV94", "motionDefaultsV95", "settingsRepairV106",
            "bell-fajr", "bell-dhuhr", "bell-asr", "bell-maghrib", "bell-isha"]
        let enumValues: [String: Set<String>] = [
            "interface": ["simple", "distinctive"],
            "language": ["", "device", "ar", "en", "tr", "fr", "ur", "id", "ms"],
            "appearance": ["system", "light", "dark"],
            "accentTheme": ["emerald", "blackgold", "navy"],
            "method": Set(CalculationMethod.allCases.map(\.rawValue)),
            "madhab": Set(AsrMadhab.allCases.map(\.rawValue)),
            "fontFamily": ["default", "serif", "rounded", "georgia", "palatino",
                           "avenir", "helvetica", "times", "courier", "heavy"],
            "widgetFace": ["strong", "calm"],
            "widgetStyle": ["emerald", "blackGold", "glass"],
            "motionPageStyle": ["slide", "fade", "stack", "cube"],
            "adhanChoice": Set(AdhanCatalog.all.map(\.id)),
            "adhanFor_fajr": Set(AdhanCatalog.all.map(\.id)),
            "adhanFor_dhuhr": Set(AdhanCatalog.all.map(\.id)),
            "adhanFor_asr": Set(AdhanCatalog.all.map(\.id)),
            "adhanFor_maghrib": Set(AdhanCatalog.all.map(\.id)),
            "adhanFor_isha": Set(AdhanCatalog.all.map(\.id)),
            "recitLastReader": Set(RecitationCatalog.all.map(\.id)),
            "alternateIconName": Set([""] + (1...12).map { "AltIcon\($0)" })]
        func isJSONBool(_ v: Any) -> Bool {
            CFGetTypeID(v as CFTypeRef) == CFBooleanGetTypeID()
        }
        // Sensitive strings are whitelist-validated (build 92): an
        // arbitrary settingsPath opened a blank page, arbitrary
        // orders/bookmarks/counters poisoned home/mushaf state.
        func validSensitiveString(_ key: String, _ str: String) -> Bool {
            func tokens(_ raw: String) -> [String] {
                raw.isEmpty ? [] : raw.split(separator: ",").map(String.init)
            }
            func intTokens(_ raw: String, _ range: ClosedRange<Int>,
                           max: Int) -> Bool {
                let parts = tokens(raw)
                return parts.count <= max && Set(parts).count == parts.count
                    && parts.allSatisfy { Int($0).map(range.contains) ?? false }
            }
            func dateOK(_ raw: String) -> Bool {
                if raw.isEmpty { return true }
                let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
                f.locale = Locale(identifier: "en_US_POSIX")
                f.isLenient = false
                return raw.count == 10 && f.date(from: raw) != nil
            }
            switch key {
            case "settingsPath":
                // Only real destinations, at most one level (the app
                // itself never pushes deeper from settings root).
                let dests: Set<String> = ["interface", "widget", "about",
                    "motions", "fonts", "language", "appearance", "storage",
                    "location", "perks", "ramadan", "icons", "adhan",
                    "recitations"]
                let parts = tokens(str)
                return parts.count <= 1 && parts.allSatisfy(dests.contains)
            case "cityName", "customCityName":
                let known = Set(CityPreset.all.map(\.name))
                    .union(["موقعي الحالي", "إسطنبول", "لندن", ""])
                return known.contains(str)
            case "homeOrder":
                let allowed: Set<String> = ["next", "grid", "white",
                    "ramadan", "quick", "salawat", "wird", "verse",
                    "moment", "progress"]
                let parts = tokens(str)
                return !parts.isEmpty && parts.count <= allowed.count
                    && Set(parts).count == parts.count
                    && parts.allSatisfy(allowed.contains)
            case "homeOrderSimple":
                let allowed: Set<String> = ["m-prayer", "m-circles",
                    "m-rows", "m-steps", "m-salawat"]
                let parts = tokens(str)
                return !parts.isEmpty && parts.count <= allowed.count
                    && Set(parts).count == parts.count
                    && parts.allSatisfy(allowed.contains)
            case "bookmarks", "recitFavourites":
                return intTokens(str, 1...114, max: 114)
            case "ayahBookmarks":
                let parts = tokens(str)
                return parts.count <= 6236 && parts.allSatisfy { part in
                    let bits = part.split(separator: ":")
                    guard bits.count == 2, let surah = Int(bits[0]),
                          let ayah = Int(bits[1]) else { return false }
                    return (1...114).contains(surah) && (1...286).contains(ayah)
                }
            case "khatmaDone":
                // Year-keyed "1447:1" tokens (Ramadan khatma);
                // bare day ints from older backups still accepted.
                let parts = tokens(str)
                return parts.count <= 62 && Set(parts).count == parts.count
                    && parts.allSatisfy { part in
                        let bits = part.split(separator: ":")
                        if bits.count == 1 {
                            return Int(bits[0]).map { (1...31).contains($0) } ?? false
                        }
                        guard bits.count == 2, let year = Int(bits[0]),
                              let day = Int(bits[1]) else { return false }
                        return (1300...1600).contains(year) && (1...31).contains(day)
                    }
            case "khatmaPlan":
                return ["half", "full", "double"].contains(str)
            case "dhikrCounts":
                let parts = tokens(str)
                return parts.count <= 200 && parts.allSatisfy { part in
                    let bits = part.split(separator: ":")
                    guard bits.count == 2, bits[0].count <= 8,
                          bits[0].allSatisfy({ $0.isLetter || $0.isNumber }),
                          let v = Int(bits[1]) else { return false }
                    return (0...100_000).contains(v)
                }
            case "dhikrCountsDate", "adhkarDoneDate", "salawatDate",
                 "khatmaWirdDate", "wirdCreditDate", "wirdCarryDate":
                return dateOK(str)
            case "wirdCreditMax":
                // "surah:ayah,..." per-surah high-water marks
                // written by the mushaf wird credit (build 98
                // BIG2: exported but not allowlisted).
                let parts = tokens(str)
                let surahs = parts.compactMap {
                    Int($0.split(separator: ":").first ?? "")
                }
                return parts.count <= 114
                    && Set(surahs).count == parts.count
                    && parts.allSatisfy { part in
                        let bits = part.split(separator: ":")
                        guard bits.count == 2, let surah = Int(bits[0]),
                              let ayah = Int(bits[1]) else { return false }
                        return (1...114).contains(surah)
                            && (1...286).contains(ayah)
                    }
            case "tasbeehPhrase":
                return ["سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", "سُبْحَانَ اللَّهِ",
                        "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ",
                        "لَا إِلَهَ إِلَّا اللَّهُ", "أَسْتَغْفِرُ اللَّهَ"]
                    .contains(str)
            case "prayerTracking":
                let days = str.isEmpty ? [] : str.split(separator: ";")
                let validPrayers: Set<String> = ["fajr", "dhuhr", "asr",
                                                 "maghrib", "isha"]
                return days.count <= 400 && days.allSatisfy { day in
                    let kv = day.split(separator: ":", maxSplits: 1)
                    guard kv.count == 2, dateOK(String(kv[0])) else { return false }
                    let names = kv[1].split(separator: ",").map(String.init)
                    return Set(names).count == names.count
                        && names.allSatisfy(validPrayers.contains)
                }
            case "qadaCounts":
                let parts = tokens(str)
                let validPrayers: Set<String> = ["fajr", "dhuhr", "asr",
                                                 "maghrib", "isha"]
                return parts.count <= 5 && parts.allSatisfy { part in
                    let bits = part.split(separator: ":")
                    guard bits.count == 2,
                          validPrayers.contains(String(bits[0])),
                          let v = Int(bits[1]) else { return false }
                    return (0...36_500).contains(v)
                }
            case "savedDuasB64":
                guard str.count <= 600_000,
                      let data = Data(base64Encoded: str),
                      let list = try? JSONDecoder().decode(
                        [SavedDua].self, from: data) else { return false }
                return list.count <= SavedDuasStore.maxCount
                    && list.allSatisfy {
                        $0.text.count <= SavedDuasStore.maxLength
                            && !$0.id.isEmpty && $0.id.count <= 64
                    }
            case "savedDuaDraft":
                return str.count <= SavedDuasStore.maxLength
            case "accountName", "khatmaPlanName":
                return str.count <= 60
                    && str.unicodeScalars.allSatisfy {
                        !CharacterSet.controlCharacters.contains($0)
                    }
            default:
                return str.count <= 1000
            }
        }
        guard backupText.utf8.count <= 1_000_000,
              let data = backupText.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let marker = dict["_sakinaBackup"] as? NSNumber,
              !isJSONBool(marker), marker.doubleValue == marker.doubleValue.rounded(),
              (1...3).contains(marker.intValue) else { return nil }
        var validated: [String: Any] = [:]
        for (k, v) in dict where k != "_sakinaBackup" {
            if stringKeys.contains(k) {
                guard let str = v as? String, str.count <= 100_000,
                      enumValues[k]?.contains(str) ?? true,
                      validSensitiveString(k, str) else { return nil }
                if k == "customCityTimeZoneID",
                   TimeZone(identifier: str) == nil { return nil }
                validated[k] = str
            } else if let range = intRanges[k] {
                guard let n = v as? NSNumber, !isJSONBool(v),
                      n.doubleValue == n.doubleValue.rounded(),
                      range.contains(n.intValue) else { return nil }
                validated[k] = n.intValue
            } else if let range = doubleRanges[k] {
                guard let n = v as? NSNumber, !isJSONBool(v),
                      n.doubleValue.isFinite,
                      range.contains(n.doubleValue) else { return nil }
                validated[k] = n.doubleValue
            } else if boolKeys.contains(k) {
                guard isJSONBool(v), let b = v as? Bool else { return nil }
                validated[k] = b
            } else if k.hasPrefix("step-") {
                // step-<yyyy-MM-dd>-<pray|wird|adhkar> = Bool
                let parts = k.split(separator: "-")
                guard parts.count == 5,
                      ["pray", "wird", "adhkar"].contains(String(parts[4])),
                      isJSONBool(v), let b = v as? Bool else { return nil }
                let date = "\(parts[1])-\(parts[2])-\(parts[3])"
                let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
                f.locale = Locale(identifier: "en_US_POSIX")
                f.isLenient = false
                guard date.count == 10, f.date(from: date) != nil
                else { return nil }
                validated[k] = b
            } else if k.hasPrefix("quickUse-"), k.count <= 40,
                      let n = v as? NSNumber, !isJSONBool(v),
                      n.doubleValue == n.doubleValue.rounded(),
                      (0...100_000).contains(n.intValue) {
                validated[k] = n.intValue
            } else {
                return nil // unknown key: not a Sakina backup we trust
            }
        }
        // City/coordinate consistency: a backup naming a preset
        // city must carry that city's coordinates (only "my
        // location" may carry arbitrary precise coordinates).
        if let name = validated["customCityName"] as? String,
           name != "موقعي الحالي", !name.isEmpty,
           let lat = validated["customCityLat"] as? Double,
           let lng = validated["customCityLng"] as? Double {
            let known: [String: [(Double, Double)]] = [
                "القاهرة": [(30.0444, 31.2357)],
                "الإسكندرية": [(31.2001, 29.9187)],
                "مكة المكرمة": [(21.4225, 39.8262)],
                "المدينة المنورة": [(24.4672, 39.6111), (24.5247, 39.5692)],
                "الرياض": [(24.7136, 46.6753)],
                "دبي": [(25.2048, 55.2708)],
                "أبوظبي": [(24.4539, 54.3773)],
                "الكويت": [(29.3759, 47.9774)],
                "الدوحة": [(25.2854, 51.5310)],
                "عمّان": [(31.9454, 35.9284)],
                "القدس": [(31.7683, 35.2137)],
                "إسطنبول": [(41.0082, 28.9784)],
                "لندن": [(51.5074, -0.1278)],
            ]
            if let options = known[name],
               !options.contains(where: {
                   abs($0.0 - lat) < 0.05 && abs($0.1 - lng) < 0.05
               }) {
                return nil
            }
        }
        return validated.isEmpty ? nil : validated
    }

    /// Every key a backup may carry (export list). Restore is a
    /// true replace: keys absent from the backup are cleared, not
    /// left over from the current install. Sole exception below:
    /// motion migration flags absent from an old backup are set,
    /// because restored switches are post-migration values and
    /// clearing the flags would let the migration overwrite them
    /// on next launch.
    private static let backupKeys: [String] = [
        "interface", "language", "languageExplicit", "appearance",
        "accentTheme", "cityName", "method", "madhab", "minuteAdjust",
        "quranFontSize", "fontFamily", "bookmarks", "homeOrder",
        "homeOrderSimple", "accountName", "accountVerified",
        "ayahBookmarks", "haptics", "notifOn", "reminder10", "salawatOn",
        "ramadanAlerts", "widgetFace", "widgetStyle", "customCityName",
        "customCityLat", "customCityLng", "customCityTimeZoneID",
        "motionReduceAll", "motionPage", "motionPageStyle", "motionScroll",
        "motionEntrance", "motionIcons", "motionCrescent", "motionRolling",
        "motionCarousel", "motionDrag", "motionFloating", "motionToasts",
        "motionPress", "motionAudio", "motionReveal", "motionBarHide",
        "khatmaPagesTotal", "khatmaPlanName", "khatmaPlanPages",
        "khatmaPlan", "khatmaDone", "khatmaWirdDate", "khatmaWirdToday",
        "tasbeehCount", "tasbeehTotal", "tasbeehTarget", "tasbeehPhrase",
        "salawatCount", "salawatTarget", "salawatDate", "dhikrCounts",
        "dhikrCountsDate", "adhkarDoneCount", "adhkarDoneDate",
        "lastSurah", "lastAyah", "mushafSegment", "mushafPageMode",
        "recitFavourites", "recitLastSurah", "recitLastReader",
        "recitLastPosition", "recitLastDuration", "recitRepeatMode",
        "recitSpeed", "adhanChoice", "adhanVolume", "adhanFade",
        "adhanFadeOn", "adhanVibrate", "adhanFajrSpecial", "prayerTblTab",
        "settingsPath", "prayerTracking", "qadaCounts", "savedDuasB64",
        "savedDuaDraft", "focusMinutes", "focusCount", "motionCompass",
        "motionAyahFollow", "methodManual", "wirdAyahCarry",
        "wirdCreditDate", "wirdCreditMax", "wirdCarryDate",
        "recitSleepEnds", "motionDefaultsV94", "motionDefaultsV95",
        "settingsRepairV106",
        "bell-fajr", "bell-dhuhr", "bell-asr", "bell-maghrib", "bell-isha",
        "adhanFor_fajr", "adhanFor_dhuhr", "adhanFor_asr",
        "adhanFor_maghrib", "adhanFor_isha"]

    private func applyRestore(_ validated: [String: Any]) {
        guard !validated.isEmpty else { return }
        // Nothing in flight may resurrect pre-restore state:
        // pending adhkar taps, a running focus session, its
        // reminders, the adhan preview, deep-link leftovers and
        // currently playing audio all stop first.
        NotificationScheduler.invalidatePendingWork()
        let restoreEpoch = NotificationScheduler.epoch
        DhikrCounts.clearPending()
        SleepTimerStore.shared.cancel()
        AudioEngine.shared.stop()
        // ALL pending, not only focus/preview (build 98 BIG4):
        // pre-restore scheduler alerts left pending could fire
        // with the old city/toggles when the restored toggles
        // are off, and rescheduleAll's async cancel could race
        // an in-flight add landing after it. The delayed
        // cleanup+rebuild below covers adds still in flight.
        UNUserNotificationCenter.current()
            .removeAllPendingNotificationRequests()
        for key in ["focusEndAt", "pendingSurah", "pendingAyah",
                    "pendingQibla", "pendingDhikrID", "adhkarCategory",
                    "settingsDest", "customCityUpdatedAt"] {
            UserDefaults.standard.removeObject(forKey: key)
        }
        Self.pruneDailyKeys()
        // Replace, don't merge: clear absent known keys first.
        for key in Self.backupKeys where validated[key] == nil {
            UserDefaults.standard.removeObject(forKey: key)
        }
        for key in UserDefaults.standard.dictionaryRepresentation().keys
        where (key.hasPrefix("quickUse-") || key.hasPrefix("step-"))
            && validated[key] == nil {
            UserDefaults.standard.removeObject(forKey: key)
        }
        for (k, v) in validated
        where k != "savedDuasB64" && k != "alternateIconName"
            // Transient sleep timer: accepted in validation so
            // the app's own export restores (BIG2), but never
            // re-armed by a restore — it would pause playback
            // after a later relaunch for a timer the user set
            // on another install/day.
            && k != "recitSleepEnds" {
            UserDefaults.standard.set(v, forKey: k)
        }
        UserDefaults.standard.removeObject(forKey: "recitSleepEnds")
        // Motion migration flags are forced true even when the
        // backup carries false (build 98 SMALL7): restored
        // switches are post-migration values, and a false flag
        // re-ran the one-time repair on next launch, force-
        // enabling motion the user had turned off.
        for flag in ["motionDefaultsV94", "motionDefaultsV95",
                     SettingsRepair106.flagKey] {
            UserDefaults.standard.set(true, forKey: flag)
        }
        SakinaApp.verifyMigrationMarker()
        // Chosen alternate icon (absent in old backups = keep the
        // current one; present = apply, "" = primary icon).
        if let icon = validated["alternateIconName"] as? String,
           UIApplication.shared.supportsAlternateIcons,
           UIApplication.shared.alternateIconName != (icon.isEmpty ? nil : icon) {
            UIApplication.shared.setAlternateIconName(
                icon.isEmpty ? nil : icon) { _ in }
        }
        if let b64 = validated["savedDuasB64"] as? String,
           let data = Data(base64Encoded: b64) {
            UserDefaults.standard.set(data, forKey: "savedDuas")
        } else {
            UserDefaults.standard.removeObject(forKey: "savedDuas")
        }
        // Restored language must actually apply: L10n reads the App
        // Group first, so write there too and mark it explicit, or
        // the old group value silently wins over the backup (#8).
        // Absent language = follow device (replace semantics).
        if validated["language"] == nil {
            UserDefaults.standard.set(false, forKey: "languageExplicit")
            UserDefaults(suiteName: WidgetSync.appGroup)?
                .removeObject(forKey: "sakina.language")
        }
        if let lang = validated["language"] as? String {
            if lang.isEmpty {
                // Backup had no explicit language: follow the device.
                UserDefaults.standard.removeObject(forKey: "language")
                UserDefaults.standard.set(false, forKey: "languageExplicit")
                UserDefaults(suiteName: WidgetSync.appGroup)?
                    .removeObject(forKey: "sakina.language")
            } else {
                UserDefaults.standard.set(true, forKey: "languageExplicit")
                UserDefaults(suiteName: WidgetSync.appGroup)?
                    .set(lang, forKey: "sakina.language")
            }
        }
        if let tz = validated["customCityTimeZoneID"] as? String {
            UserDefaults(suiteName: WidgetSync.appGroup)?
                .set(tz, forKey: "sakina.timeZoneID")
        } else {
            UserDefaults(suiteName: WidgetSync.appGroup)?
                .removeObject(forKey: "sakina.timeZoneID")
        }
        NotificationScheduler.rescheduleAll()
        WidgetSync.sync()
        // Delayed cleanup + rebuild (build 98 BIG4): a scheduler
        // pass in flight when the restore landed can have
        // center.add calls processed after removeAllPending /
        // rescheduleAll above, resurrecting pre-restore alerts
        // (same identifiers, old city/times) or alerts the
        // restored toggles have off. Pending requests carry no
        // epoch, so the only safe sweep is prefixes + rebuild
        // from current defaults — repeated once more later for
        // a slow system queue. Skipped if a reset/restore has
        // since bumped the epoch (that newer state owns the
        // schedule); a toggle/city change meanwhile is honoured
        // because the rebuild reads current defaults. Focus /
        // preview are NOT swept here: ones the user starts
        // after the restore are legitimate.
        for delay in [2.5, 9.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard restoreEpoch == NotificationScheduler.epoch
                else { return }
                let center = UNUserNotificationCenter.current()
                center.getPendingNotificationRequests { pending in
                    guard restoreEpoch == NotificationScheduler.epoch
                    else { return }
                    center.removePendingNotificationRequests(
                        withIdentifiers: pending.map(\.identifier).filter {
                            id in NotificationScheduler.prefixes.contains {
                                id.hasPrefix($0)
                            }
                        })
                    DispatchQueue.main.async {
                        guard restoreEpoch
                                == NotificationScheduler.epoch
                        else { return }
                        NotificationScheduler.rescheduleAll()
                    }
                }
            }
        }
        toastCenterOpt?.show(L10n.t("restored"), icon: "checkmark.seal.fill")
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
    @AppStorage("motionCompass") private var compassOn = true
    @AppStorage("motionAyahFollow") private var ayahFollowOn = true
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var demo = ""
    @State private var demoTick = 0
    @State private var showDemoCalendar = false
    @State private var showDemoSearch = false

    var body: some View {
        ScrollViewReader { proxy in
        VStack(alignment: .leading, spacing: 0) {
            SetSectionHead(title: L10n.t("motionSection"),
                           side: setText("كلها اختيارية", "allOptional"),
                           index: 0)
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    SetIcon(symbol: "sparkles",
                            colors: [SetPal.gold2, SetPal.gold],
                            motionIndex: 0)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("reduceMotion")).font(AppFont.ui(size: 16.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text(setText("يوقف كل الحركات مرة واحدة — أهدى للعين وأخف على البطارية، واختياراتك تحت محفوظة",
                                     "reduceMotionDesc2"))
                            .font(.caption).foregroundStyle(.white.opacity(0.8))
                    }
                    Spacer()
                    Toggle("", isOn: $reduceAll).labelsHidden().tint(SetPal.gold2)
                        .accessibilityLabel(L10n.t("reduceMotion"))
                }
                .padding(16)
                .background(LinearGradient(colors: [Theme.emerald,
                                                    Theme.emeraldDeep],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                VStack(spacing: 0) {
                    if !demo.isEmpty {
                        demoView.padding(16).id("motionDemo")
                        SetDivider()
                    }
                    motionRow(symbol: "arrow.left.arrow.right",
                              colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)],
                              title: setText("حركة التنقّل بين الصفحات", "pageTransitionMotion"),
                              desc: setText("الصفحة تنزلق باتجاه التبويب عند التنقل", "pageSlidesDesc"),
                              binding: $pageOn, index: 1) { demo = "page"; demoTick += 1 }
                    styleSegment
                    SetDivider()
                    motionRow(symbol: "arrow.up.arrow.down",
                              colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                              title: setText("حركات التمرير", "motionScroll"),
                              desc: setText("شريط ذهبي يبيّن تقدّمك وانت نازل", "goldProgressBar"),
                              binding: $scrollOn, index: 2) { demo = "scroll"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "square.3.layers.3d",
                              colors: [SetPal.hex(0x2f, 0x7f, 0xe0), SetPal.hex(0x15, 0x5b, 0xb5)],
                              title: setText("حركات دخول البطاقات", "motionEntrance"),
                              desc: setText("عناصر الصفحة تدخل ورا بعض بنعومة كل ما تفتح قسم",
                                            "entranceDesc2"),
                              binding: $entranceOn, index: 3) { demo = "entrance"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "star.fill",
                              colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                              title: setText("أيقونات الإعدادات المتحركة", "motionIcons"),
                              desc: setText("كل أيقونة في الإعدادات بتتحرك بحركتها — الجرس يرن والقلب ينبض والموقع يقفز",
                                            "iconsMotionDesc2"),
                              binding: $iconsOn, index: 4) { demo = "icons"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "moon.fill",
                              colors: [SetPal.hex(0x3a, 0x4a, 0x8c), SetPal.hex(0x1b, 0x24, 0x40)],
                              title: setText("الهلال ثلاثي الأبعاد والميلان", "motionCrescent"),
                              desc: setText("الهلال الثلاثي يميل بهدوء في بطاقة الصلاة — إيقافه يخلّيه ثابت وأخف",
                                            "crescentMotionDesc2"),
                              binding: $crescentOn, index: 5) { demo = "crescent"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "number",
                              colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                              title: setText("العدّادات المتحركة", "animatedCounters"),
                              desc: setText("أرقام العدّ التنازلي والسبحة تتدحرج بدل ما تقفز",
                                            "rollingDesc2"),
                              binding: $rollingOn, index: 6) { demo = "rolling"; demoTick += 33 }
                    SetDivider()
                    motionRow(symbol: "hand.point.up.left.fill",
                              colors: [SetPal.hex(0x2f, 0x7f, 0xe0), SetPal.hex(0x15, 0x5b, 0xb5)],
                              title: L10n.t("motionPress"),
                              desc: L10n.t("motionPressDesc"),
                              binding: $pressOn, index: 7) { demo = "press"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "hand.tap.fill",
                              colors: [SetPal.hex(0xe0, 0x55, 0x6b), SetPal.hex(0xb0, 0x2a, 0x44)],
                              title: setText("الاهتزاز عند اللمس", "hapticsOnTap"),
                              desc: setText("نبضة خفيفة مع كل ضغطة وعدّة سبحة، زي تطبيقات آيفون الأصلية",
                                            "hapticsDesc2"),
                              binding: $hapticsOn, index: 8, alwaysEnabled: true) { haptic(true) }
                    SetDivider()
                    motionRow(symbol: "rectangle.stack.fill",
                              colors: [SetPal.hex(0x1a, 0x9d, 0xb5), SetPal.hex(0x0d, 0x6e, 0x80)],
                              title: L10n.t("motionCarousel"), desc: L10n.t("motionCarouselDesc"),
                              binding: $carouselOn, index: 9) { demo = "carousel"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "line.3.horizontal",
                              colors: [Theme.emerald2, Theme.emeraldDeep],
                              title: L10n.t("motionDrag"), desc: L10n.t("motionDragDesc"),
                              binding: $dragOn, index: 10) { demo = "drag"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "ellipsis.circle.fill",
                              colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)],
                              title: L10n.t("motionFloating"), desc: L10n.t("motionFloatingDesc"),
                              binding: $floatingOn, index: 11) { demo = "floating"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "bell.badge.fill",
                              colors: [Theme.goldLight, SetPal.hex(0xa8, 0x7c, 0x1e)],
                              title: L10n.t("motionToasts"), desc: L10n.t("motionToastsDesc"),
                              binding: $toastsOn, index: 12) {
                        toastCenterOpt?.show(L10n.t("toastTry"), icon: "sparkles")
                    }
                    SetDivider()
                    motionRow(symbol: "waveform",
                              colors: [Theme.emerald, Theme.emeraldDeep],
                              title: L10n.t("motionAudio"), desc: L10n.t("motionAudioDesc"),
                              binding: $audioOn, index: 13) { demo = "audio"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "eye.fill",
                              colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                              title: L10n.t("motionReveal"), desc: L10n.t("motionRevealDesc"),
                              binding: $revealOn, index: 14) { demo = "reveal"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "dock.rectangle",
                              colors: [SetPal.hex(0x3a, 0x4a, 0x8c), SetPal.hex(0x1b, 0x24, 0x40)],
                              title: L10n.t("motionBarHide"), desc: L10n.t("motionBarHideDesc"),
                              binding: $barHideOn, index: 15) { demo = "barhide"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "location.north.line.fill",
                              colors: [Theme.emerald, Theme.emeraldDeep],
                              title: L10n.t("motionCompass"), desc: L10n.t("motionCompassDesc"),
                              binding: $compassOn, index: 16) { demo = "compass"; demoTick += 1 }
                    SetDivider()
                    motionRow(symbol: "text.book.closed.fill",
                              colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                              title: L10n.t("motionAyahFollow"), desc: L10n.t("motionAyahFollowDesc"),
                              binding: $ayahFollowOn, index: 17) { demo = "ayah"; demoTick += 1 }
                }
                .background(Theme.card(scheme))
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
            .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(Theme.line(scheme), lineWidth: 1))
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
            Text(setText("أسلوب حركة التنقّل", "transitionStyle")).font(.caption.bold())
                .foregroundStyle(Theme.muted(scheme))
            HStack(spacing: 0) {
                styleButton("slide", setText("انزلاق", "motionPageSlide"))
                styleButton("fade", setText("تلاشٍ", "motionPageFade"))
                styleButton("stack", setText("تكديس", "motionPageStack"))
                styleButton("cube", setText("مكعب", "cubeWord"))
            }
            .padding(4)
            .background(Theme.line(scheme).opacity(0.45))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(.horizontal, 16).padding(.bottom, 12)
    }

    private func styleButton(_ key: String, _ label: String) -> some View {
        Button { pageStyle = key; demo = "page"; demoTick += 1 } label: {
            Text(label).font(.subheadline.weight(pageStyle == key ? .bold : .regular))
                .foregroundStyle(pageStyle == key ? .primary : Theme.muted(scheme))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(pageStyle == key ? Theme.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
    }

    private func motionRow(symbol: String, colors: [Color], title: String, desc: String,
                           binding: Binding<Bool>, index: Int = 0,
                           alwaysEnabled: Bool = false,
                           tryAction: @escaping () -> Void) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors, motionIndex: index)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(Theme.muted(scheme))
                Button(L10n.t("tryIt")) {
                    if binding.wrappedValue && (alwaysEnabled || (!reduceAll && !systemReduce)) { tryAction() }
                    else { toastCenterOpt?.show(L10n.t("motionTryOff"), icon: "sparkles") }
                }
                .font(.caption.bold())
                .foregroundStyle(binding.wrappedValue && (alwaysEnabled || (!reduceAll && !systemReduce)) ? SetPal.emerald2 : Theme.muted(scheme))
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15))
            }
            Spacer()
            Toggle("", isOn: binding).labelsHidden().tint(SetPal.emerald2)
                .disabled(!alwaysEnabled && (reduceAll || systemReduce))
                .accessibilityLabel(title)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .opacity(alwaysEnabled || !(reduceAll || systemReduce) ? 1 : 0.55)
    }

    @ViewBuilder private var demoView: some View {
        switch demo {
        case "rolling":
            HStack {
                Text(setText("العدّادات المتحركة", "animatedCounters"))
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
                        .frame(height: 44).revealOnAppear(i, replay: demoTick, key: "demo-reveal-\(i)")
                }
            }.id(demoTick)
        case "entrance":
            VStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 14).fill(SetPal.gold.opacity(0.18))
                        .frame(height: 44).staggeredEntry(i, replay: demoTick, key: "demo-entrance-\(i)")
                }
            }.id(demoTick)
        case "floating":
            HStack {
                Spacer()
                FloatingQuickMenu(actions: [
                    ("calendar", L10n.t("calendar"), { MotionPrefs.presentSheet { showDemoCalendar = true } }),
                    ("magnifyingglass", L10n.t("quickSearch"), { MotionPrefs.presentSheet { showDemoSearch = true } })
                ], autoOpen: true)
            }.id(demoTick)
            .sheet(isPresented: $showDemoCalendar) { CalendarSheet().presentedSheetContent() }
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
                        .frame(height: 44).revealOnAppear(i, replay: demoTick, key: "demo-reveal-\(i)")
                }
            }.id(demoTick)
        case "barhide":
            BarHideDemo(tick: demoTick)
        case "audio":
            // Decorative seeded shape, not a real recording's
            // peaks and not a seek bar: label it as the preview
            // it is, visibly and for VoiceOver.
            VStack(spacing: 4) {
                WaveformBars(active: true, progress: 0.45)
                Text(biText("شكل موجة تقريبي — معاينة للحركة بس",
                            "Approximate waveform shape — motion preview only"))
                    .font(AppFont.ui(size: 11))
                    .foregroundStyle(Theme.muted(scheme))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .id(demoTick)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(biText("شكل موجة تقريبي — معاينة للحركة بس",
                                       "Approximate waveform shape — motion preview only"))
        case "press":
            PressDemo(tick: demoTick)
        case "compass":
            HStack { Spacer(); StaticQiblaCompass(bearing: 136, heading: Double(demoTick % 2) * 40, distanceKm: 1280).scaleEffect(0.72).frame(height: 210); Spacer() }.id(demoTick)
        case "ayah":
            VStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    Text(biText("آية \(i + 1) — تتبع التلاوة", "Ayah \(i + 1) — recitation follow"))
                        .font(AppFont.ui(size: 15, weight: i == demoTick % 3 ? .bold : .regular))
                        .foregroundStyle(i == demoTick % 3 ? SetPal.emerald2 : Theme.muted(scheme))
                        .frame(maxWidth: .infinity).padding(10)
                        .background((i == demoTick % 3 ? SetPal.emerald2 : Theme.muted(scheme)).opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }.id(demoTick)
        case "crescent":
            HStack { Spacer(); TripleCrescent(); Spacer() }.id(demoTick)
        default:
            PageTransitionDemo(tick: demoTick).id(demoTick)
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
            MotionsInline().padding(.horizontal, 16).padding(.bottom, 124)
        }
        .background(Theme.bg(scheme))
        .navigationTitle(L10n.t("motionSection"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - مزايا حساب سكينة (full page, real on-device data)

struct PerksPage: View {
    let name: String
    @AppStorage("accountName") private var accountName = ""
    @AppStorage("accountVerified") private var verified = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(setText("مزايا سكينة", "sakinaPerks"))
                        .font(AppFont.ui(size: 24, weight: .bold)).foregroundStyle(.white)
                    Text(setText("مزايا حقيقية شغالة على جهازك من غير أي حساب.",
                                 "realPerksNoAccount"))
                        .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                    if !name.isEmpty {
                        Text("\(L10n.t("hello")) \(name)").font(.headline)
                            .foregroundStyle(SetPal.gold2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(LinearGradient(colors: [Theme.emerald,
                                                    Theme.emeraldDeep],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 24))

                // Name setting (build 97): the greeting path was
                // dead — accountName could only arrive via a
                // restored backup. Entering a name here stores it
                // and opens the legacy greeting gate, so the home
                // greeting (and this page) use it; clearing the
                // name closes the gate again. No account is
                // created or verified — it is on-device only.
                SetCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(setText("تخصيص باسمك", "personalizeName"))
                            .font(AppFont.ui(size: 15.5, weight: .semibold))
                        Text(L10n.t("perkEarly"))
                            .font(.caption).foregroundStyle(Theme.muted(scheme))
                        HStack(spacing: 10) {
                            TextField(biText("اسمك", "Your name"),
                                      text: $accountName)
                                .font(AppFont.ui(size: 16))
                                .autocorrectionDisabled()
                                .submitLabel(.done)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 48)
                                .background(Theme.card(scheme))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14)
                                    .stroke(Theme.line(scheme), lineWidth: 1))
                            if !accountName.isEmpty {
                                Button { accountName = "" } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(Theme.muted(scheme))
                                        .frame(width: 44, height: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                                .accessibilityLabel(biText("مسح الاسم", "Clear name"))
                            }
                        }
                        if !accountName.trimmingCharacters(
                            in: .whitespaces).isEmpty {
                            Text(HomeData.greeting)
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.emeraldText(scheme))
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                }
                .onChange(of: accountName) { _, value in
                    let trimmed = value.trimmingCharacters(
                        in: .whitespaces)
                    if trimmed.count > 40 {
                        accountName = String(trimmed.prefix(40))
                        return
                    }
                    verified = !trimmed.isEmpty
                }

                Text(biText("مزايا شغالة على جهازك", "Features working on your device")).font(.headline)
                SetCard {
                    perkRow(symbol: "bookmark.fill",
                            colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                            title: setText("حفظ تقدّمك", "saveYourProgress"),
                            desc: setText("علامتك في المصحف ووردك وأذكارك محفوظة على جهازك",
                                          "progressSavedDevice"))
                    SetDivider()
                    perkRow(symbol: "doc.on.doc.fill",
                            colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                            title: setText("نسخة احتياطية", "backupWord"),
                            desc: setText("إعداداتك وواجهتك وحركاتك ترجع من نسخة تشاركها بنفسك",
                                          "backupRestoreDesc"))
                    SetDivider()
                    perkRow(symbol: "chart.bar.fill",
                            colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                            title: setText("إحصائياتك وسلسلتك", "statsAndStreak"),
                            desc: L10n.t("perkStats"))
                    SetDivider()
                    perkRow(symbol: "person.fill",
                            colors: [Theme.goldLight, SetPal.hex(0xa8, 0x7c, 0x1e)],
                            title: setText("تخصيص باسمك", "personalizeName"),
                            desc: L10n.t("perkEarly"))
                }

                SetSectionHead(title: setText("إحصائياتك على جهازك", "statsOnDevice"), side: "")
                SetCard {
                    statRow(L10n.t("statsAdhkar"),
                            "\(L10n.num(HomeData.adhkarProgress().done)) / \(L10n.num(HomeData.adhkarProgress().total))")
                    SetDivider()
                    statRow(L10n.t("statsTasbeeh"),
                            L10n.num(UserDefaults.standard.integer(forKey: "tasbeehTotal")))
                    SetDivider()
                    statRow(L10n.t("dailyWird"), "\(L10n.num(HomeData.wirdPages)) / \(L10n.num(HomeData.wirdGoal))")
                    SetDivider()
                    statRow(L10n.t("prayersPassedToday"), "\(L10n.num(HomeData.prayersPassed())) / \(L10n.num(5))")
                    SetDivider()
                    statRow(L10n.t("statsBookmarks"), L10n.num(bookmarkCount))
                    if lastSurah > 0 {
                        SetDivider()
                        statRow(L10n.t("continueReading"), "\(L10n.t("surah")) \(L10n.num(lastSurah))")
                    }
                }

                Text(setText("كل المزايا شغالة على جهازك من غير حساب: المواقيت والمصحف والأذكار والقبلة وإحصائياتك محفوظة على الجهاز.",
                             "allPerksNoAccount"))
                    .font(.caption).foregroundStyle(Theme.muted(scheme))
            }
            .padding(16).padding(.bottom, 124)
        }
        .background(Theme.bg(scheme))
        .navigationTitle(setText("مزايا سكينة", "sakinaPerks"))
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
                Text(title).font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(Theme.muted(scheme))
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
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var showShare = false
    /// Localized from existing L10n keys only (build 97); the
    /// credit line has no L10n key and stays the Arabic
    /// attribution shown throughout the app.
    private var shareText: String {
        "\(L10n.t("sakinaTaglineFull"))\n"
            + "\(L10n.t("fullQuran")) \(L10n.num(114)) \(L10n.t("surah"))، "
            + "\(L10n.t("prayerTimesTitle"))، \(L10n.t("adhkarAndTasbeeh"))، "
            + "\(L10n.t("qiblaWord"))، \(L10n.t("ramadanWord"))، "
            + "\(L10n.t("widgetSection")).\n"
            + L10n.t("developerCredit")
    }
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
                            .font(AppFont.ui(size: 40)).foregroundStyle(Theme.emeraldText(scheme))
                    }
                    Text(L10n.t("appNameWord")).font(AppFont.ui(size: 34, weight: .bold)).foregroundStyle(.white)
                    Text(L10n.t("aboutTagline")).foregroundStyle(.white.opacity(0.85))
                    Text("\(L10n.t("version")) \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""))")
                        .font(.caption.bold()).foregroundStyle(SetPal.gold2)
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .background(Color.white.opacity(0.12)).clipShape(Capsule())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28).padding(.horizontal, 20)
                .background(LinearGradient(colors: [Theme.emerald,
                                                    Theme.emeraldDeep],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 24))

                HStack(spacing: 12) {
                    statCard(L10n.num(114), setText("سورة", "surah"))
                    statCard(L10n.num(6236), setText("آية", "ayahs"))
                    statCard(L10n.num(7), setText("لغات", "languagesWord"))
                }

                SetSectionHead(title: setText("مميزات سكينة", "sakinaFeatures"),
                               side: setText("كلها شغالة في التطبيق", "allWorkingInApp"))
                SetCard {
                    featureRow(symbol: "clock.fill",
                               colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                               title: setText("مواقيت الصلاة", "prayerTimesTitle"),
                               desc: setText("عدّاد حي للصلاة القادمة وتنبيه عند الأذان", "liveCountdownAlert"))
                    SetDivider()
                    featureRow(symbol: "book.fill",
                               colors: [Theme.emerald2, Theme.emeraldDeep],
                               title: setText("المصحف كاملًا", "fullQuran"),
                               desc: setText("١١٤ سورة و٦٢٣٦ آية، وتابع من حيث وقفت", "surahsContinueWhere"))
                    SetDivider()
                    featureRow(symbol: "sparkles",
                               colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)],
                               title: setText("الأذكار والسبحة", "adhkarAndTasbeeh"),
                               desc: setText("أذكار الصباح والمساء والنوم وعدّاد إلكتروني", "adhkarCounterDesc"))
                    SetDivider()
                    featureRow(symbol: "location.north.fill",
                               colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                               title: setText("اتجاه القبلة", "qiblaDirectionWord"),
                               desc: setText("بوصلة حية توجّهك للكعبة من مدينتك", "qiblaDirection"))
                    SetDivider()
                    featureRow(symbol: "square.grid.2x2.fill",
                               colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)],
                               title: setText("واجهتان على ذوقك", "twoInterfacesTaste"),
                               desc: setText("«البسيط» الهادئ و«المميز» الغني — بدّل بينهما من الإعدادات",
                                             "simpleDistinctiveDesc"))
                    SetDivider()
                    featureRow(symbol: "moon.stars.fill",
                               colors: [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x0d, 0x14, 0x28)],
                               title: setText("قسم رمضان الموسمي", "ramadanSeasonal"),
                               desc: setText("عدّاد وإمساكية وإفطار وسحور وختمة — يبرز قرب الشهر ويهدى بعده",
                                             "ramadanSectionDesc"))
                    SetDivider()
                    featureRow(symbol: "wand.and.stars",
                               colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                               title: setText("حركات اختيارية", "optionalMotion"),
                               desc: setText("كل حركة ليها مفتاحها في «الحركات والمؤثرات»", "eachMotionSwitch"))
                    SetDivider()
                    featureRow(symbol: "square.on.square",
                               colors: [SetPal.hex(0x1a, 0x9d, 0xb5), SetPal.hex(0x0d, 0x6e, 0x80)],
                               title: L10n.t("widgetSection"),
                               desc: setText("«الأقوى» و«الهدوء» للشاشة الرئيسية والقفل", "strongCalmScreens"))
                }

                HStack(spacing: 12) {
                    Button { MotionPrefs.presentSheet { showShare = true } } label: {
                        Label(setText("شارك التطبيق", "shareApp"), systemImage: "square.and.arrow.up")
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                                       startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    Button {
                        UIPasteboard.general.string = shareText
                        toastCenterOpt?.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                    } label: {
                        Label(setText("نسخ المعلومات", "copyInfo"), systemImage: "doc.on.doc")
                            .font(.headline).foregroundStyle(Theme.emeraldText(scheme))
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Theme.card(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .stroke(Theme.line(scheme), lineWidth: 1))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                }

                VStack(spacing: 4) {
                    Text(L10n.t("developerCredit"))
                        .font(.headline).foregroundStyle(SetPal.gold2)
                    Text(setText("سكينة — طمأنينة في كل لحظة", "sakinaTaglineFull"))
                        .font(.caption).foregroundStyle(.white.opacity(0.75))
                }
                .frame(maxWidth: .infinity)
                .padding(18)
                .background(Color.black.opacity(0.88))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .padding(16).padding(.bottom, 124)
        }
        .background(Theme.bg(scheme))
        .navigationTitle(L10n.t("aboutSakina"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { ShareSheet(items: [shareText]).presentedSheetContent() }
    }

    private func statCard(_ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.title2.bold()).foregroundStyle(Theme.emeraldText(scheme))
            Text(label).font(.caption).foregroundStyle(Theme.muted(scheme))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line(scheme), lineWidth: 1))
    }

    private func featureRow(symbol: String, colors: [Color], title: String, desc: String) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(Theme.muted(scheme))
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }
}
