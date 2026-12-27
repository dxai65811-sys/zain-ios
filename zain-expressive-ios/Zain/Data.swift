import Foundation
import UserNotifications
import CoreLocation

enum AdhkarData {
    static let morning: [(String, Int)] = [
        ("أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", 1),
        ("اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", 1),
        ("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", 100),
        ("لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", 10),
        ("رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", 3),
        ("اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا", 1),
        ("حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ", 7),
        ("بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", 3)
    ]
    static let evening: [(String, Int)] = [
        ("أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", 1),
        ("اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", 1),
        ("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", 100),
        ("أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", 3),
        ("بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", 3),
        ("اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ وَأُشْهِدُ حَمَلَةَ عَرْشِكَ أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ", 1),
        ("حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ", 7),
        ("رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", 3)
    ]
    static let phrases = ["سبحان الله", "الحمد لله", "الله أكبر", "لا إله إلا الله",
                          "أستغفر الله", "سبحان الله وبحمده", "اللهم صلِّ على محمد ﷺ"]
}

enum Notifications {
    static func requestAndReschedule(store: Store) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            if granted { DispatchQueue.main.async { reschedule(store: store) } }
        }
    }
    static func reschedule(store: Store) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard store.notifPrayer || store.notifAdhkar else { return }
        let calc = store.calculator
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = store.city.timeZone
        var count = 0
        for dayOffset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
            if store.notifPrayer {
                for item in calc.times(on: day).ordered where item.prayer.isPrayer && store.bellOn(item.prayer) {
                    for (suffix, date, title, body) in [
                        ("adhan", item.time, "حان وقت صلاة \(item.prayer.name)",
                         "حي على الصلاة — \(store.cityName)"),
                        ("remind", item.time.addingTimeInterval(-Double(store.remindBefore) * 60),
                         "صلاة \(item.prayer.name) بعد \(store.remindBefore) دقيقة", store.cityName)
                    ] where date > Date() && count < 60 {
                        let content = UNMutableNotificationContent()
                        content.title = title; content.body = body
                        content.sound = store.adhanSound == "none" ? nil : .default
                        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                        center.add(UNNotificationRequest(
                            identifier: "zain-\(item.prayer.rawValue)-\(suffix)-\(dayOffset)",
                            content: content, trigger: trigger))
                        count += 1
                    }
                }
            }
            if store.notifAdhkar {
                for (hour, title) in [(7, "أذكار الصباح"), (17, "أذكار المساء")] {
                    var comps = cal.dateComponents([.year, .month, .day], from: day)
                    comps.hour = hour; comps.minute = 0
                    guard let date = cal.date(from: comps), date > Date(), count < 62 else { continue }
                    let content = UNMutableNotificationContent()
                    content.title = title; content.body = "حصنك اليومي في زين"; content.sound = .default
                    center.add(UNNotificationRequest(
                        identifier: "zain-adhkar-\(hour)-\(dayOffset)", content: content,
                        trigger: UNCalendarNotificationTrigger(
                            dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: date),
                            repeats: false)))
                    count += 1
                }
            }
        }
    }
}

final class LocationHelper: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    @Published var coordinate: CLLocationCoordinate2D? = nil
    @Published var denied = false
    private let manager = CLLocationManager()
    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = 1
    }
    func startHeading() {
        manager.requestWhenInUseAuthorization()
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }
    func stopHeading() { manager.stopUpdatingHeading() }
    func requestLocation() {
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        coordinate = locations.last?.coordinate
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        denied = true
    }
}
