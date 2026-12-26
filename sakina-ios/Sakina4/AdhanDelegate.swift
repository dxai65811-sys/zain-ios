import Foundation
import UIKit
import UserNotifications

/// Notification tap handling (build 91 #7). Honest contract: a
/// scheduled iOS alert can only carry the system sound (or a bundled
/// clip of at most 30 seconds) — it cannot stream the chosen
/// muezzin's full adhan, and no fake generated tone is bundled.
/// Tapping the prayer notification opens the app and plays the
/// chosen muezzin's full recording in-app instead.
///
/// Wiring: installed from `SakinaApp.init` (earliest point, so
/// cold-launch notification taps are routed too).
final class AdhanNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AdhanNotificationDelegate()

    static func install() {
        UNUserNotificationCenter.current().delegate = shared
    }

    /// Alert arriving while the app is open: show it with the
    /// system sound; the full adhan starts only when the user
    /// taps it. Silent alerts stay silent: focus reminders are
    /// scheduled with no sound on purpose, and presenting them
    /// with .sound played a default tone over the session
    /// (build 96 audit).
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let request = notification.request
        let kind = request.content.userInfo["kind"] as? String ?? ""
        let silent = kind == "focus"
            || request.identifier.hasPrefix("sakinaFocus")
            || request.content.sound == nil
        completionHandler(silent ? [.banner, .list] : [.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let request = response.notification.request
        let info = request.content.userInfo
        // Route by category. The scheduler tags prayer/reminder in
        // userInfo; Ramadan and salawat alerts carry no kind, so
        // fall back to their request-identifier prefixes
        // ("ramadan-iftar-…", "salawat-hourly", "prayer10-…").
        let kind: String = {
            if let tagged = info["kind"] as? String { return tagged }
            if request.identifier.hasPrefix("sakinaFocus") { return "focus" }
            if request.identifier.hasPrefix("ramadan-") { return "ramadan" }
            if request.identifier.hasPrefix("salawat-") { return "salawat" }
            if request.identifier.hasPrefix("prayer10-") { return "reminder" }
            if request.identifier.hasPrefix("prayer-") { return "prayer" }
            return ""
        }()
        DispatchQueue.main.async {
            let defaults = UserDefaults.standard
            switch kind {
            case "focus":
                NotificationCenter.default.post(
                    name: .goToTab, object: nil, userInfo: ["tab": 1])
                return
            case "ramadan":
                // Ramadan section lives as a Settings destination.
                defaults.set("ramadan", forKey: "settingsDest")
                NotificationCenter.default.post(
                    name: .goToTab, object: nil, userInfo: ["tab": 4])
                return
            case "salawat":
                defaults.set("salawat", forKey: "adhkarCategory")
                NotificationCenter.default.post(
                    name: .goToTab, object: nil, userInfo: ["tab": 3])
                return
            case "prayer", "reminder":
                NotificationCenter.default.post(
                    name: .goToTab, object: nil, userInfo: ["tab": 1])
            default:
                NotificationCenter.default.post(
                    name: .goToTab, object: nil, userInfo: ["tab": 0])
                return
            }
            // Only the at-time prayer alert (and its preview) plays
            // the adhan; the 10-minute reminder just opens Prayer.
            guard kind == "prayer" else { return }
            // A stale alert tapped long after its prayer (next
            // morning) opens Prayer but does not blast the adhan.
            // The adhan preview carries no fireAt, so fall back
            // to the notification's own delivery date — a preview
            // tapped hours later used to play as if fresh.
            let fireAt = (info["fireAt"] as? Double)
                ?? response.notification.date.timeIntervalSince1970
            if abs(Date().timeIntervalSince1970 - fireAt) > 1800 {
                return
            }
            let prayer = info["prayer"] as? String ?? ""
            // Single source of truth: the muezzin shown for this
            // prayer in «أصوات الأذان» is the one played here.
            // resolvedID persists the displayed default explicitly
            // instead of silently falling back to Makkah, and reads
            // the current choice rather than a stale userInfo copy
            // baked in when the alert was scheduled.
            let muezzin = AdhanCatalog.byID(
                AdhanCatalog.resolvedID(forPrayer: prayer))
            // «الاهتزاز» option: vibrate on the tap that starts the
            // adhan, as the settings copy promises.
            if defaults.object(forKey: "adhanVibrate") as? Bool ?? true {
                haptic(true) // honours haptics switch + Reduce Motion
            }
            let track = AdhanCatalog.trackID(muezzin.id)
            let url = AudioDownloads.shared.localURL(for: track) ?? muezzin.url
            let volume = defaults.object(forKey: "adhanVolume") as? Double ?? 0.8
            let fadeOn = defaults.object(forKey: "adhanFadeOn") as? Bool ?? true
            let fade = defaults.object(forKey: "adhanFade") as? Double ?? 10
            AudioEngine.shared.play(
                id: track, url: url,
                title: muezzin.displayName,
                subtitle: L10n.t("adhanSounds"),
                volume: volume, fadeSeconds: fadeOn ? fade : 0)
        }
        completionHandler()
    }
}
