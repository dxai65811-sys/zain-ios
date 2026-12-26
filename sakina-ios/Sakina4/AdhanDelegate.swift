import Foundation
import UserNotifications

/// Notification tap handling (build 91 #7). Honest contract: a
/// scheduled iOS alert can only carry the system sound (or a bundled
/// clip of at most 30 seconds) — it cannot stream the chosen
/// muezzin's full adhan, and no fake generated tone is bundled.
/// Tapping the prayer notification opens the app and plays the
/// chosen muezzin's full recording in-app instead.
///
/// Wiring (one line, owned by whoever edits SakinaApp.swift):
/// add `init() { AdhanNotificationDelegate.install() }` inside
/// `struct SakinaApp: App`. Installing from RootView.onAppear also
/// works, but App init is earlier and safer for cold-launch taps.
final class AdhanNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AdhanNotificationDelegate()

    static func install() {
        UNUserNotificationCenter.current().delegate = shared
    }

    /// Alert arriving while the app is open: show it with the system
    /// sound; the full adhan starts only when the user taps it.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        DispatchQueue.main.async {
            NotificationCenter.default.post(
                name: .goToTab, object: nil, userInfo: ["tab": 1])
            // Only the at-time prayer alert (and its preview) plays
            // the adhan; the 10-minute reminder, Ramadan and salawat
            // alerts just open the app.
            guard (info["kind"] as? String) == "prayer" else { return }
            let prayer = info["prayer"] as? String ?? ""
            let defaults = UserDefaults.standard
            let muezzinID = (info["muezzin"] as? String)
                ?? defaults.string(forKey: "adhanFor_\(prayer)")
                ?? defaults.string(forKey: "adhanChoice")
                ?? "makkah"
            let muezzin = AdhanCatalog.byID(muezzinID)
            let track = AdhanCatalog.trackID(muezzin.id)
            let url = AudioDownloads.shared.localURL(for: track) ?? muezzin.url
            let volume = defaults.object(forKey: "adhanVolume") as? Double ?? 0.8
            let fadeOn = defaults.object(forKey: "adhanFadeOn") as? Bool ?? true
            let fade = defaults.object(forKey: "adhanFade") as? Double ?? 10
            AudioEngine.shared.play(
                id: track, url: url,
                title: L10n.lang == "ar" || L10n.lang == "ur" ? muezzin.ar : muezzin.en,
                subtitle: L10n.t("adhanSounds"),
                volume: volume, fadeSeconds: fadeOn ? fade : 0)
        }
        completionHandler()
    }
}
