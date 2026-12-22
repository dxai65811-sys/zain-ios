import Foundation
import UserNotifications

/// جدولة تنبيهات الصلوات والأذكار لسبعة أيام قادمة (ضمن حد iOS البالغ 64 تنبيهًا).
@MainActor
enum NotificationScheduler {
    private static let prefix = "zain."

    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(settings: AppSettings) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ours = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: ours)
        }

        guard settings.notificationsEnabled || settings.adhkarRemindersEnabled || settings.salawatEnabled else { return }

        Task {
            let granted = await requestPermission()
            guard granted else { return }

            let calculator = settings.calculator
            let calendar = Calendar.current
            let now = Date()

            if settings.salawatEnabled {
                // تذكير اختياري بالصلاة على النبي ﷺ كل فترة، مع احترام ساعات الهدوء.
                let variants = [
                    "اللهم صلِّ وسلِّم على نبينا محمد ﷺ",
                    "اللهم صلِّ على محمد وعلى آل محمد ﷺ",
                    "صلُّوا على النبي ﷺ"
                ]
                var fire = now.addingTimeInterval(Double(settings.salawatIntervalMinutes) * 60)
                var index = 0
                while index < 24 {
                    let hour = calendar.component(.hour, from: fire)
                    let quiet = settings.salawatQuietHours && (hour >= 23 || hour < 6)
                    if !quiet {
                        let content = UNMutableNotificationContent()
                        content.title = "الصلاة على النبي ﷺ"
                        content.body = variants[index % variants.count]
                        content.sound = .default
                        schedule(identifier: "\(prefix)salawat.\(index)", content: content, at: fire)
                        index += 1
                    }
                    fire = fire.addingTimeInterval(Double(settings.salawatIntervalMinutes) * 60)
                    if fire.timeIntervalSince(now) > 3 * 24 * 3600 { break }
                }
            }

            for dayOffset in 0..<7 {
                guard let day = calendar.date(byAdding: .day, value: dayOffset, to: now) else { continue }
                let times = calculator.times(on: day)

                if settings.notificationsEnabled {
                    for prayer in Prayer.allCases where prayer.isPrayer && settings.alertEnabled(for: prayer) {
                        let fireDate = times.time(for: prayer)
                            .addingTimeInterval(-Double(settings.notifyMinutesBefore) * 60)
                        guard fireDate > now else { continue }

                        let content = UNMutableNotificationContent()
                        if settings.notifyMinutesBefore > 0 {
                            content.title = "اقتربت صلاة \(prayer.name) 🕌"
                            content.body = "متبقي \(settings.notifyMinutesBefore) دقائق على أذان \(prayer.name) في \(settings.effectiveCityName)."
                        } else {
                            content.title = "حان الآن وقت صلاة \(prayer.name) 🕌"
                            content.body = "حسب التوقيت المحلي لمدينة \(settings.effectiveCityName)."
                        }
                        content.sound = .default
                        schedule(
                            identifier: "\(prefix)prayer.\(prayer.rawValue).\(dayOffset)",
                            content: content,
                            at: fireDate
                        )
                    }
                }

                if settings.adhkarRemindersEnabled {
                    // أذكار الصباح بعد الفجر بنصف ساعة، وأذكار المساء بعد العصر بنصف ساعة.
                    let morning = times.time(for: .fajr).addingTimeInterval(30 * 60)
                    if morning > now {
                        let content = UNMutableNotificationContent()
                        content.title = "أذكار الصباح 🌅"
                        content.body = "ابدأ يومك بذكر الله، أذكار الصباح بانتظارك في زيـن."
                        content.sound = .default
                        schedule(identifier: "\(prefix)adhkar.morning.\(dayOffset)", content: content, at: morning)
                    }

                    let evening = times.time(for: .asr).addingTimeInterval(30 * 60)
                    if evening > now {
                        let content = UNMutableNotificationContent()
                        content.title = "أذكار المساء 🌙"
                        content.body = "اختم يومك بذكر الله، أذكار المساء بانتظارك في زيـن."
                        content.sound = .default
                        schedule(identifier: "\(prefix)adhkar.evening.\(dayOffset)", content: content, at: evening)
                    }
                }
            }
        }
    }

    private static func schedule(identifier: String, content: UNMutableNotificationContent, at date: Date) {
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
