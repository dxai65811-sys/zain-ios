import Foundation
import UserNotifications

/// جدولة التنبيهات بأولوية وسقف صارم داخل حد iOS (64):
/// الصلوات أولًا، ثم الأذكار، ثم الصلاة على النبي بما تبقّى.
/// الحذف والإضافة متسلسلان (لا سباق)، وإعادة الجدولة مُجمّعة (debounce).
@MainActor
enum NotificationScheduler {
    private static let prefix = "zain."
    private static let maxPending = 60
    private static var pendingTask: Task<Void, Never>?

    static func reschedule(settings: AppSettings) {
        pendingTask?.cancel()
        pendingTask = Task {
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            await performReschedule(settings: settings)
        }
    }

    private struct Candidate {
        let priority: Int
        let date: Date
        let identifier: String
        let title: String
        let body: String
    }

    private static func performReschedule(settings: AppSettings) async {
        let center = UNUserNotificationCenter.current()

        // حذف القديم وانتظاره قبل إضافة الجديد.
        let existing = await center.pendingNotificationRequests()
        let ours = existing.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !ours.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ours)
        }

        guard settings.notificationsEnabled || settings.adhkarRemindersEnabled
                || settings.salawatEnabled else { return }

        // طلب الإذن مرة واحدة فقط عند عدم الحسم.
        let status = await center.notificationSettings().authorizationStatus
        if status == .notDetermined {
            let granted = (try? await center.requestAuthorization(
                options: [.alert, .sound, .badge])) ?? false
            guard granted else { return }
        } else if status == .denied {
            return
        }

        let calculator = settings.calculator
        let calendar = Calendar.current
        let now = Date()
        var candidates: [Candidate] = []

        for dayOffset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            let times = calculator.times(on: day)

            if settings.notificationsEnabled {
                for prayer in Prayer.allCases where prayer.isPrayer && settings.alertEnabled(for: prayer) {
                    let fireDate = times.time(for: prayer)
                        .addingTimeInterval(-Double(settings.notifyMinutesBefore) * 60)
                    guard fireDate > now else { continue }
                    let title: String
                    let body: String
                    if settings.notifyMinutesBefore > 0 {
                        title = "اقتربت صلاة \(prayer.name) 🕌"
                        body = "متبقي \(settings.notifyMinutesBefore) دقائق على أذان \(prayer.name) في \(settings.effectiveCityName)."
                    } else {
                        title = "حان الآن وقت صلاة \(prayer.name) 🕌"
                        body = "حسب التوقيت المحلي لمدينة \(settings.effectiveCityName)."
                    }
                    candidates.append(Candidate(
                        priority: 0, date: fireDate,
                        identifier: "\(prefix)prayer.\(prayer.rawValue).\(dayOffset)",
                        title: title, body: body))
                }
            }

            if settings.adhkarRemindersEnabled {
                let morning = times.time(for: .fajr).addingTimeInterval(30 * 60)
                if morning > now {
                    candidates.append(Candidate(
                        priority: 1, date: morning,
                        identifier: "\(prefix)adhkar.morning.\(dayOffset)",
                        title: "أذكار الصباح 🌅",
                        body: "ابدأ يومك بذكر الله، أذكار الصباح بانتظارك في زيـن."))
                }
                let evening = times.time(for: .asr).addingTimeInterval(30 * 60)
                if evening > now {
                    candidates.append(Candidate(
                        priority: 1, date: evening,
                        identifier: "\(prefix)adhkar.evening.\(dayOffset)",
                        title: "أذكار المساء 🌙",
                        body: "اختم يومك بذكر الله، أذكار المساء بانتظارك في زيـن."))
                }
            }
        }

        if settings.salawatEnabled {
            let variants = [
                "اللهم صلِّ وسلِّم على نبينا محمد ﷺ",
                "اللهم صلِّ على محمد وعلى آل محمد ﷺ",
                "صلُّوا على النبي ﷺ"
            ]
            var fire = now.addingTimeInterval(Double(settings.salawatIntervalMinutes) * 60)
            var index = 0
            while index < 24, fire.timeIntervalSince(now) <= 3 * 24 * 3600 {
                let hour = calendar.component(.hour, from: fire)
                let quiet = settings.salawatQuietHours && (hour >= 23 || hour < 6)
                if !quiet {
                    candidates.append(Candidate(
                        priority: 2, date: fire,
                        identifier: "\(prefix)salawat.\(index)",
                        title: "الصلاة على النبي ﷺ",
                        body: variants[index % variants.count]))
                    index += 1
                }
                fire = fire.addingTimeInterval(Double(settings.salawatIntervalMinutes) * 60)
            }
        }

        // الأولوية ثم الأقرب زمنيًا، بسقف صارم.
        let selected = candidates
            .sorted { ($0.priority, $0.date) < ($1.priority, $1.date) }
            .prefix(maxPending)

        for candidate in selected {
            let content = UNMutableNotificationContent()
            content.title = candidate.title
            content.body = candidate.body
            content.sound = .default
            let components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute], from: candidate.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: candidate.identifier, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
