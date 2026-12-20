import Foundation
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    @Published var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: "zain.theme") }
    }
    @Published var method: CalculationMethod {
        didSet {
            defaults.set(method.rawValue, forKey: "zain.method")
            SharedStore.defaults.set(method.rawValue, forKey: SharedStore.Key.method)
            onScheduleAffectingChange?()
        }
    }
    @Published var madhab: AsrMadhab {
        didSet {
            defaults.set(madhab.rawValue, forKey: "zain.madhab")
            SharedStore.defaults.set(madhab.rawValue, forKey: SharedStore.Key.madhab)
            onScheduleAffectingChange?()
        }
    }
    @Published var manualCity: CityPreset {
        didSet {
            if let data = try? JSONEncoder().encode(manualCity) {
                defaults.set(data, forKey: "zain.manualCity")
            }
            if !useDeviceLocation { syncSharedLocation() }
            onScheduleAffectingChange?()
        }
    }
    @Published var useDeviceLocation: Bool {
        didSet {
            defaults.set(useDeviceLocation, forKey: "zain.useDeviceLocation")
            if !useDeviceLocation { syncSharedLocation() }
            onScheduleAffectingChange?()
        }
    }
    @Published var autoTheme: Bool {
        didSet { defaults.set(autoTheme, forKey: "zain.autoTheme") }
    }
    @Published var singleSectionColor: Bool {
        didSet { defaults.set(singleSectionColor, forKey: "zain.singleSectionColor") }
    }
    @Published var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: "zain.language") }
    }
    @Published var fontChoice: AppFont {
        didSet { defaults.set(fontChoice.rawValue, forKey: "zain.font") }
    }
    @Published var adhkarFontSize: Double {
        didSet { defaults.set(adhkarFontSize, forKey: "zain.adhkarFontSize") }
    }
    @Published var notificationsEnabled: Bool {
        didSet {
            defaults.set(notificationsEnabled, forKey: "zain.notificationsEnabled")
            onScheduleAffectingChange?()
        }
    }
    @Published var notifyMinutesBefore: Int {
        didSet {
            defaults.set(notifyMinutesBefore, forKey: "zain.notifyMinutesBefore")
            onScheduleAffectingChange?()
        }
    }
    @Published var adhkarRemindersEnabled: Bool {
        didSet {
            defaults.set(adhkarRemindersEnabled, forKey: "zain.adhkarReminders")
            onScheduleAffectingChange?()
        }
    }
    /// تنبيه لكل صلاة على حدة.
    @Published var prayerAlerts: [String: Bool] {
        didSet {
            defaults.set(prayerAlerts, forKey: "zain.prayerAlerts")
            onScheduleAffectingChange?()
        }
    }

    /// موقع الجهاز الحالي (يُحدّث من LocationManager).
    @Published var deviceCoordinate: (latitude: Double, longitude: Double)?
    @Published var deviceCityName: String?

    /// يُستدعى عند أي تغيير يؤثر على جدولة التنبيهات.
    var onScheduleAffectingChange: (() -> Void)?

    private let defaults = UserDefaults.standard

    init() {
        theme = AppTheme(rawValue: defaults.string(forKey: "zain.theme") ?? "") ?? .emerald
        autoTheme = defaults.object(forKey: "zain.autoTheme") as? Bool ?? false
        singleSectionColor = defaults.object(forKey: "zain.singleSectionColor") as? Bool ?? false
        language = AppLanguage(rawValue: defaults.string(forKey: "zain.language") ?? "") ?? .arabic
        fontChoice = AppFont(rawValue: defaults.string(forKey: "zain.font") ?? "") ?? .serif
        method = CalculationMethod(rawValue: defaults.string(forKey: "zain.method") ?? "") ?? .egyptian
        madhab = AsrMadhab(rawValue: defaults.string(forKey: "zain.madhab") ?? "") ?? .standard
        if let data = defaults.data(forKey: "zain.manualCity"),
           let city = try? JSONDecoder().decode(CityPreset.self, from: data) {
            manualCity = city
        } else {
            manualCity = .cairo
        }
        useDeviceLocation = defaults.object(forKey: "zain.useDeviceLocation") as? Bool ?? true
        let savedFont = defaults.double(forKey: "zain.adhkarFontSize")
        adhkarFontSize = savedFont > 0 ? savedFont : 21
        notificationsEnabled = defaults.object(forKey: "zain.notificationsEnabled") as? Bool ?? true
        notifyMinutesBefore = defaults.object(forKey: "zain.notifyMinutesBefore") as? Int ?? 0
        adhkarRemindersEnabled = defaults.object(forKey: "zain.adhkarReminders") as? Bool ?? true
        prayerAlerts = defaults.dictionary(forKey: "zain.prayerAlerts") as? [String: Bool]
            ?? Dictionary(uniqueKeysWithValues: Prayer.allCases.filter(\.isPrayer).map { ($0.rawValue, true) })
    }

    var effectiveCoordinate: (latitude: Double, longitude: Double) {
        if useDeviceLocation, let deviceCoordinate {
            return deviceCoordinate
        }
        return (manualCity.latitude, manualCity.longitude)
    }

    var effectiveCityName: String {
        if useDeviceLocation, let deviceCityName, !deviceCityName.isEmpty {
            return deviceCityName
        }
        if useDeviceLocation, deviceCoordinate != nil {
            return "موقعي الحالي"
        }
        return manualCity.name
    }

    var calculator: PrayerCalculator {
        PrayerCalculator(
            latitude: effectiveCoordinate.latitude,
            longitude: effectiveCoordinate.longitude,
            method: method,
            madhab: madhab
        )
    }

    func alertEnabled(for prayer: Prayer) -> Bool {
        prayerAlerts[prayer.rawValue] ?? true
    }

    func setAlert(_ enabled: Bool, for prayer: Prayer) {
        prayerAlerts[prayer.rawValue] = enabled
    }

    func updateDeviceLocation(latitude: Double, longitude: Double, cityName: String?) {
        deviceCoordinate = (latitude, longitude)
        if let cityName { deviceCityName = cityName }
        if useDeviceLocation {
            SharedStore.saveLocation(
                latitude: latitude,
                longitude: longitude,
                cityName: cityName ?? "موقعي الحالي"
            )
        }
    }

    private func syncSharedLocation() {
        SharedStore.saveLocation(
            latitude: manualCity.latitude,
            longitude: manualCity.longitude,
            cityName: manualCity.name
        )
    }
}


enum AppLanguage: String, CaseIterable, Identifiable {
    case arabic = "ar", english = "en", turkish = "tr", french = "fr"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .arabic: return "العربية"
        case .english: return "English"
        case .turkish: return "Türkçe"
        case .french: return "Français"
        }
    }
    var isRTL: Bool { self == .arabic }
    func t(_ ar: String, _ en: String, _ tr: String, _ fr: String) -> String {
        switch self {
        case .arabic: return ar
        case .english: return en
        case .turkish: return tr
        case .french: return fr
        }
    }
}

enum AppFont: String, CaseIterable, Identifiable {
    case serif, rounded, classic, mono
    var id: String { rawValue }
    var name: String {
        switch self {
        case .serif: return "الأميري الكلاسيكي"
        case .rounded: return "المستدير العصري"
        case .classic: return "النظام الأنيق"
        case .mono: return "المونو المميز"
        }
    }
    var design: Font.Design {
        switch self {
        case .serif: return .serif
        case .rounded: return .rounded
        case .classic: return .default
        case .mono: return .monospaced
        }
    }
}
