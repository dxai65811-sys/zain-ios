import SwiftUI
import UIKit
import UserNotifications

// MARK: - Build 93 additions (Dx remaining additions, same system)
// 1 emerald-glass home quick icons (HomeView), 2 prayer
// tracking/streak, 3 smart wird, 4 focus mode, 5 qada,
// 6 saved duas. Real persistence in UserDefaults, L10n 7
// languages, motion switches/reduce honoured, no dead options.

enum PrayerStore {
    static let five: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    /// "2026-12-26:fajr,dhuhr;2026-12-25:..." city-day keys.
    static func load() -> [String: Set<String>] {
        var out: [String: Set<String>] = [:]
        for part in (UserDefaults.standard.string(forKey: "prayerTracking") ?? "")
            .split(separator: ";") {
            let kv = part.split(separator: ":", maxSplits: 1)
            guard kv.count == 2 else { continue }
            let valid = Set(five.map(\.rawValue))
            out[String(kv[0])] = Set(kv[1].split(separator: ",")
                .map(String.init).filter { valid.contains($0) })
        }
        return out
    }
    static func save(_ map: [String: Set<String>]) {
        // Keep the last 400 days only, and never a future day:
        // future entries (clock change / poisoned restore) would
        // inflate the streak and pre-mark prayers not yet prayed.
        let today = HomeData.todayKey
        let keys = map.keys.filter { $0 <= today }.sorted().suffix(400)
        let raw = keys.map { "\($0):\(map[$0]!.sorted().joined(separator: ","))" }
            .joined(separator: ";")
        UserDefaults.standard.set(raw, forKey: "prayerTracking")
    }
    static func todayDone() -> Set<String> { load()[HomeData.todayKey] ?? [] }
    /// Done set for an explicit city-day key (yesterday makeup).
    static func done(onDayKey key: String) -> Set<String> { load()[key] ?? [] }
    static var yesterdayKey: String {
        CityDay.key(CityDay.addingDays(-1, to: Date()))
    }
    /// Toggle one prayer on today or yesterday only. Future days
    /// can never be marked (a restored/poisoned future entry is
    /// also dropped on save), and yesterday stays editable so a
    /// prayer prayed late can still be recorded the next morning.
    /// Returns the previous raw value for undo.
    @discardableResult
    static func toggle(_ prayer: Prayer, dayKey: String? = nil) -> String {
        let key = dayKey ?? HomeData.todayKey
        let previous = UserDefaults.standard.string(forKey: "prayerTracking") ?? ""
        guard key == HomeData.todayKey || key == yesterdayKey else {
            return previous
        }
        var map = load()
        var set = map[key] ?? []
        if set.contains(prayer.rawValue) { set.remove(prayer.rawValue) }
        else { set.insert(prayer.rawValue) }
        map[key] = set
        save(map)
        return previous
    }
    static func restoreRaw(_ raw: String) {
        if raw.isEmpty {
            UserDefaults.standard.removeObject(forKey: "prayerTracking")
        } else {
            UserDefaults.standard.set(raw, forKey: "prayerTracking")
        }
    }
    /// Consecutive complete (5/5) days ending today, or
    /// yesterday while today is still in progress.
    static func streak() -> Int {
        let map = load()
        let cal = CityDay.gregorian
        var day = Date()
        if (map[CityDay.key(day)] ?? []).count < 5 {
            guard let y = cal.date(byAdding: .day, value: -1, to: day)
            else { return 0 }
            day = y
        }
        var count = 0
        while (map[CityDay.key(day)] ?? []).count >= 5 {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day)
            else { break }
            day = prev
        }
        return count
    }
    static func qada() -> [String: Int] {
        var out: [String: Int] = [:]
        let valid = Set(five.map(\.rawValue))
        for part in (UserDefaults.standard.string(forKey: "qadaCounts") ?? "")
            .split(separator: ",") {
            let kv = part.split(separator: ":")
            // Clamp on load too: a poisoned/restored value must
            // not display or total outside the stepper's bounds.
            if kv.count == 2, valid.contains(String(kv[0])),
               let v = Int(kv[1]) {
                out[String(kv[0])] = min(qadaMax, max(0, v))
            }
        }
        return out
    }
    /// Upper bound: ~100 years of one prayer. A runaway stepper /
    /// poisoned restore must not store absurd counts.
    static let qadaMax = 36_500
    static func setQada(_ prayer: Prayer, _ value: Int) {
        var map = qada()
        map[prayer.rawValue] = min(qadaMax, max(0, value))
        let raw = five.map { "\($0.rawValue):\(map[$0.rawValue] ?? 0)" }
            .joined(separator: ",")
        UserDefaults.standard.set(raw, forKey: "qadaCounts")
    }
    static func restoreQadaRaw(_ raw: String) {
        if raw.isEmpty {
            UserDefaults.standard.removeObject(forKey: "qadaCounts")
        } else {
            UserDefaults.standard.set(raw, forKey: "qadaCounts")
        }
    }
}

struct AdditionCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let subtitle: String
    let symbol: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                EmeraldGlassIcon(symbol: symbol, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(AppFont.ui(size: 17, weight: .bold))
                    Text(subtitle).font(AppFont.ui(size: 12.5))
                        .foregroundStyle(SetPal.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            content
        }
        .padding(16)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius)
            .stroke(SetPal.line(scheme), lineWidth: 1))
    }
}

/// Emerald-glass icon (build 93 addition 1, design1): radial
/// highlight, emerald gradient, gold border, inner top light,
/// shine sweep on the shared clock, glyph idle motion.
struct EmeraldGlassIcon: View {
    let symbol: String
    var size: CGFloat = 52
    var motionIndex: Int? = nil
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.4)
            .fill(LinearGradient(
                colors: [Theme.hex(0x14, 0x7a, 0x5a), Theme.hex(0x06, 0x3d, 0x2b)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(
                RadialGradient(colors: [Color.white.opacity(0.34), .clear],
                               center: UnitPoint(x: 0.28, y: 0.18),
                               startRadius: 2, endRadius: size * 0.75)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.4)))
            .overlay(
                AnimatedSymbol(symbol: symbol, popIndex: motionIndex)
                    .font(AppFont.ui(size: size * 0.46, weight: .regular))
                    .foregroundStyle(Color(red: 242 / 255, green: 213 / 255,
                                           blue: 140 / 255)))
            .modifier(IconShine(index: motionIndex ?? 0,
                                pageActive: motionIndex != nil))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.4))
            .overlay(RoundedRectangle(cornerRadius: size * 0.4)
                .stroke(Color(red: 221 / 255, green: 177 / 255,
                              blue: 94 / 255).opacity(0.55), lineWidth: 1))
            .shadow(color: Theme.hex(0x06, 0x3d, 0x2b).opacity(0.28),
                    radius: 7, y: 4)
            .accessibilityHidden(true)
    }
}

// MARK: 2 — Prayer tracking + streak (المواقيت + home)

struct PrayerTrackingCard: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var refresh = 0
    /// false = today, true = yesterday (makeup recording). Future
    /// days are never offered: a prayer cannot be marked prayed
    /// before its day, and today's not-yet-due prayers are locked.
    @State private var showYesterday = false
    private var dayKey: String {
        showYesterday ? PrayerStore.yesterdayKey : HomeData.todayKey
    }
    /// Prayers whose time has arrived today (all of yesterday's).
    private var dueToday: Set<String> {
        let now = Date()
        return Set(PrayerDayCache.times(on: now).ordered
            .filter { $0.prayer.isPrayer && $0.time <= now }
            .map { $0.prayer.rawValue })
    }
    var body: some View {
        let done = PrayerStore.done(onDayKey: dayKey)
        let due = showYesterday ? Set(PrayerStore.five.map(\.rawValue)) : dueToday
        AdditionCard(title: L10n.t("prayerTracking"),
                     subtitle: "\(L10n.t("streakDays")): \(L10n.num(PrayerStore.streak())) \(L10n.t("dayWord")) • \(L10n.num(done.count))/\(L10n.num(5))",
                     symbol: "checkmark.seal.fill") {
            HStack(spacing: 8) {
                dayPill(yesterday: false)
                dayPill(yesterday: true)
                Spacer()
            }
            HStack(spacing: 8) {
                ForEach(PrayerStore.five, id: \.rawValue) { prayer in
                    let on = done.contains(prayer.rawValue)
                    let locked = !due.contains(prayer.rawValue) && !on
                    Button {
                        let before = PrayerStore.toggle(prayer, dayKey: dayKey)
                        refresh += 1
                        toasts.show(prayer.localizedName, icon: "checkmark.seal.fill") {
                            PrayerStore.restoreRaw(before)
                            refresh += 1
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(AppFont.ui(size: 22))
                                .foregroundStyle(on ? Theme.emerald2
                                                 : SetPal.muted(scheme))
                            Text(prayer.localizedName)
                                .font(AppFont.ui(size: 12, weight: .semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .opacity(locked ? 0.45 : 1)
                        .background(on ? SetPal.emerald.opacity(0.10)
                                       : SetPal.line(scheme).opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.16))
                    .disabled(locked)
                    .accessibilityLabel("\(prayer.localizedName) — \(L10n.t("markPrayed"))")
                    .accessibilityValue(on ? L10n.t("doneBadge")
                                        : locked ? L10n.t("statusComing") : "")
                }
            }
            .id(refresh)
        }
    }
    private func dayPill(yesterday: Bool) -> some View {
        Button { showYesterday = yesterday } label: {
            Text(yesterday ? biText("أمس — تعويض", "Yesterday — makeup")
                           : L10n.t("todayWord"))
                .font(AppFont.ui(size: 12.5, weight: .bold))
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .contentShape(Capsule())
                .background(showYesterday == yesterday
                            ? Theme.emerald2 : SetPal.line(scheme).opacity(0.4))
                .foregroundStyle(showYesterday == yesterday ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityValue(showYesterday == yesterday
                            ? L10n.t("doneBadge") : "")
    }
}

struct PrayerTrackingHomeRow: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let done = PrayerStore.todayDone()
        Button(action: action) {
            HStack(spacing: 14) {
                EmeraldGlassIcon(symbol: "checkmark.seal.fill", size: 50,
                                 motionIndex: 0)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("prayerTracking"))
                        .font(AppFont.ui(size: 17.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("\(L10n.num(done.count))/\(L10n.num(5)) • \(L10n.t("streakDays")) \(L10n.num(PrayerStore.streak()))")
                        .font(AppFont.ui(size: 13.5))
                        .foregroundStyle(SetPal.muted(scheme))
                }
                Spacer()
                HStack(spacing: 4) {
                    ForEach(PrayerStore.five, id: \.rawValue) { prayer in
                        Circle()
                            .fill(done.contains(prayer.rawValue)
                                  ? Theme.emerald2 : SetPal.line(scheme))
                            .frame(width: 9, height: 9)
                    }
                }
            }
            .padding(16)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(SetPal.line(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: 3 — Smart wird (المصحف + home)

struct SmartWirdCard: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let lastSurah = UserDefaults.standard.integer(forKey: "lastSurah")
        let lastAyah = max(1, UserDefaults.standard.integer(forKey: "lastAyah"))
        let percent = lastSurah > 0
            ? ReadingProgress.percent(surah: lastSurah, ayah: lastAyah) : 0
        Button(action: action) {
            HStack(spacing: 14) {
                EmeraldGlassIcon(symbol: "book.fill", size: 50, motionIndex: 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("continueWhereStopped"))
                        .font(AppFont.ui(size: 17.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(lastSurah > 0
                         ? "\(L10n.t("surah")) \(L10n.num(lastSurah)) — \(L10n.t("ayah")) \(L10n.num(lastAyah)) • \(L10n.t("wirdGoalToday")) \(L10n.num(HomeData.wirdPages))/\(L10n.num(HomeData.wirdGoal))"
                         : "\(L10n.t("wirdGoalToday")) \(L10n.num(HomeData.wirdPages))/\(L10n.num(HomeData.wirdGoal)) \(L10n.t("pagesWord"))")
                        .font(AppFont.ui(size: 13.5))
                        .foregroundStyle(SetPal.muted(scheme))
                        .lineLimit(2)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(SetPal.line(scheme).opacity(0.6))
                            Capsule().fill(LinearGradient(
                                colors: [Theme.emerald2, Theme.gold],
                                startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width
                                       * CGFloat(min(100, max(0, percent))) / 100)
                        }
                    }
                    .frame(height: 5).padding(.top, 4)
                }
                Spacer()
                Text(L10n.percent(percent))
                    .font(AppFont.ui(size: 12, weight: .bold))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(SetPal.line(scheme).opacity(0.45))
                    .foregroundStyle(SetPal.muted(scheme))
                    .clipShape(Capsule())
            }
            .padding(16)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(SetPal.line(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: 4 — Focus mode (المواقيت)

struct FocusModeCard: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @AppStorage("focusMinutes") private var minutes = 15
    @AppStorage("focusEndAt") private var endAt = 0.0
    @AppStorage("focusCount") private var count = 0
    @State private var refresh = 0
    /// Set when notification permission is denied: the session
    /// still runs in-app, but the user is told reminders will not
    /// arrive instead of the toggle silently pretending.
    @State private var permissionDenied = false
    /// Identity of the current session: stopping, finishing or
    /// starting a newer session invalidates any permission
    /// request / notification add still in flight for the old
    /// one (build 96 audit: reminders returning after reset,
    /// and an 'on' toast after the user already turned it off).
    @State private var sessionToken = UUID()
    private var active: Bool { endAt > Date().timeIntervalSince1970 }
    var body: some View {
        AdditionCard(title: L10n.t("focusTitle"),
                     subtitle: L10n.t("focusSub"),
                     symbol: "moon.stars.fill") {
            if active {
                ActiveTicker(interval: 1) { now in
                    let left = max(0, Int(ceil(endAt - now.timeIntervalSince1970)))
                    Text("\(L10n.num(left / 60)):\(String(format: "%02d", left % 60))")
                        .font(AppFont.ui(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .frame(maxWidth: .infinity)
                        .onChange(of: left) { _, value in
                            // Session end is a state transition, not
                            // a stuck 0:00: clear endAt the moment
                            // the countdown reaches zero.
                            if value == 0 { finishSession() }
                        }
                }
                if permissionDenied {
                    Text(biText("الإشعارات مقفولة — الجلسة شغالة داخل التطبيق بس من غير تنبيهات",
                                "Notifications are off — the session runs in-app without alerts"))
                        .font(AppFont.ui(size: 12.5))
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(AppFont.quran(size: 22))
                    .frame(maxWidth: .infinity)
                HStack(spacing: 10) {
                    Button {
                        count += 1
                        haptic(true)
                    } label: {
                        Text("\(L10n.t("focusCount")) \(L10n.num(count))")
                            .font(AppFont.ui(size: 15, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.emerald2).foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.96, duration: 0.1))
                    Button { stop() } label: {
                        Text(L10n.t("focusStop"))
                            .font(AppFont.ui(size: 15, weight: .bold))
                            .padding(.horizontal, 18)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                            .background(SetPal.line(scheme).opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressStyle())
                }
            } else {
                HStack(spacing: 8) {
                    ForEach([10, 15, 30], id: \.self) { m in
                        Button { minutes = m } label: {
                            Text("\(L10n.num(m)) \(L10n.t("minutesWord"))")
                                .font(AppFont.ui(size: 14, weight: .bold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .contentShape(Capsule())
                                .background(minutes == m ? Theme.emerald2
                                            : SetPal.line(scheme).opacity(0.4))
                                .foregroundStyle(minutes == m ? .white : .primary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityValue(minutes == m ? L10n.t("doneBadge") : "")
                    }
                }
                Button { start() } label: {
                    Text(L10n.t("focusStart"))
                        .font(AppFont.ui(size: 16, weight: .bold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(LinearGradient(
                            colors: [Theme.emerald2, Theme.emerald],
                            startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
            }
        }
        .id(refresh)
        .onAppear {
            if endAt > 0 && !active { finishSession() }
            // Reflect real permission state for a running session.
            if active {
                UNUserNotificationCenter.current().getNotificationSettings { settings in
                    DispatchQueue.main.async {
                        // MED5: banners off in iOS Settings is
                        // still .authorized — the reminder would
                        // never show, so warn the same way.
                        permissionDenied = settings.authorizationStatus == .denied
                            || settings.alertSetting == .disabled
                            || settings.alertStyle == .none
                    }
                }
            }
        }
    }
    /// Natural end: clear state + pending reminders, tell the user.
    /// (Previously endAt stayed in the past and the card sat at
    /// 0:00 until the next onAppear, with reminders left pending.)
    private func finishSession() {
        guard endAt > 0 else { return }
        sessionToken = UUID()
        endAt = 0
        refresh += 1
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["sakinaFocus5", "sakinaFocusEnd"])
        toasts.show(L10n.t("focusDone"), icon: "moon.stars.fill")
    }
    private func start() {
        count = 0
        permissionDenied = false
        let token = UUID()
        sessionToken = token
        let sessionMinutes = minutes
        let sessionEnd = Date().addingTimeInterval(Double(sessionMinutes) * 60)
            .timeIntervalSince1970
        endAt = sessionEnd
        refresh += 1
        // Epoch + session identity: a reset/restore (or stop, or a
        // newer session) during the permission prompt must not let
        // this session's reminders land afterwards — a focus
        // reminder arriving after a full reset was audit #5.
        let epoch = NotificationScheduler.epoch
        // Silent reminders (no sound): one after 5 minutes of
        // adhkar (only when the session is longer than that), one
        // at session end. They REPLACE any previous focus pair and
        // are counted in the shared 64-notification budget: the
        // scheduler always reserves 2 focus slots + 1 preview
        // slot, so starting focus after a full schedule cannot
        // push pending past the iOS 64 cap (audit #10).
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(
            withIdentifiers: ["sakinaFocus5", "sakinaFocusEnd"])
        center.requestAuthorization(options: [.alert, .badge]) { granted, _ in
            DispatchQueue.main.async {
                // Stopped / finished / reset / replaced while the
                // permission prompt was up: schedule nothing and
                // show no 'on' toast for a session that is off.
                guard epoch == NotificationScheduler.epoch,
                      sessionToken == token,
                      endAt == sessionEnd else { return }
                guard granted else {
                    // Honest state: session runs, alerts will not.
                    permissionDenied = true
                    toasts.show(biText("الإشعارات مقفولة من إعدادات iOS — الجلسة بدأت من غير تنبيهات",
                                       "Notifications are off in iOS Settings — session started without alerts"),
                                icon: "bell.slash.fill")
                    return
                }
                // MED5: granted authorization with banners off
                // in iOS Settings still shows nothing. Schedule
                // anyway (re-enabling banners revives them) but
                // tell the user instead of pretending.
                center.getNotificationSettings { settings in
                    DispatchQueue.main.async {
                        guard epoch == NotificationScheduler.epoch,
                              sessionToken == token,
                              endAt == sessionEnd,
                              settings.alertSetting == .disabled
                                || settings.alertStyle == .none
                        else { return }
                        permissionDenied = true
                        toasts.show(biText("بانر الإشعارات مقفول من إعدادات iOS — الجلسة بدأت لكن التنبيه مش هيظهر",
                                           "Notification banners are off in iOS Settings — session started but alerts will not show"),
                                    icon: "bell.slash.fill")
                    }
                }
                var plan: [(String, Double, String)] = []
                if sessionMinutes > 5 {
                    plan.append(("sakinaFocus5", 300, L10n.t("focusSilentReminder")))
                }
                plan.append(("sakinaFocusEnd", Double(sessionMinutes) * 60,
                             L10n.t("focusDone")))
                for (id, delay, body) in plan {
                    let content = UNMutableNotificationContent()
                    content.title = L10n.t("focusTitle")
                    content.body = body
                    content.sound = nil
                    content.userInfo = ["kind": "focus"]
                    let trigger = UNTimeIntervalNotificationTrigger(
                        timeInterval: delay, repeats: false)
                    let expectedFire = Date().addingTimeInterval(delay)
                    // Epoch/token check at ADD COMPLETION, not
                    // only before the add: a reset/stop landing
                    // while the system was registering the
                    // request used to let the reminder return
                    // after everything was removed. If this
                    // session is no longer current, remove the
                    // request again — but only when the pending
                    // request's fire date is this session's, so
                    // a newer session reusing the identifier is
                    // never removed by the stale completion.
                    center.add(UNNotificationRequest(
                        identifier: id, content: content, trigger: trigger)) { _ in
                        DispatchQueue.main.async {
                            guard epoch != NotificationScheduler.epoch
                                    || sessionToken != token
                                    || endAt != sessionEnd else { return }
                            center.getPendingNotificationRequests { pending in
                                let stale = pending.contains { request in
                                    guard request.identifier == id,
                                          let t = request.trigger
                                            as? UNTimeIntervalNotificationTrigger,
                                          let fire = t.nextTriggerDate()
                                    else { return false }
                                    return abs(fire.timeIntervalSince(
                                        expectedFire)) < 2
                                }
                                if stale {
                                    center.removePendingNotificationRequests(
                                        withIdentifiers: [id])
                                }
                            }
                        }
                    }
                }
                // Single toast, shown only once permission is
                // known and the session is still on (the old
                // immediate toast stacked with the denied toast
                // and appeared even after a quick stop).
                toasts.show(L10n.t("focusStart"), icon: "moon.stars.fill")
            }
        }
    }
    private func stop() {
        sessionToken = UUID()
        endAt = 0
        refresh += 1
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["sakinaFocus5", "sakinaFocusEnd"])
    }
}

// MARK: 5 — Qada missed prayers (المواقيت)

struct QadaCard: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var refresh = 0
    /// Prayer awaiting confirmation before its count is cleared
    /// to zero (a single stray tap must not wipe a large debt).
    @State private var confirmClear: Prayer? = nil
    var body: some View {
        let counts = PrayerStore.qada()
        let total = PrayerStore.five.reduce(0) { $0 + (counts[$1.rawValue] ?? 0) }
        AdditionCard(title: L10n.t("qadaTitle"),
                     subtitle: "\(L10n.t("qadaSub")) • \(L10n.t("qadaTotal")): \(L10n.num(total))",
                     symbol: "arrow.uturn.backward.circle.fill") {
            VStack(spacing: 0) {
                ForEach(Array(PrayerStore.five.enumerated()), id: \.element.rawValue) { idx, prayer in
                    if idx > 0 { SetDivider() }
                    HStack(spacing: 12) {
                        Text(prayer.localizedName)
                            .font(AppFont.ui(size: 15.5, weight: .semibold))
                        Spacer()
                        stepper(prayer: prayer, value: counts[prayer.rawValue] ?? 0)
                    }
                    .padding(.vertical, 8)
                }
            }
            .id(refresh)
        }
        .confirmationDialog(
            biText("تصفير قضاء \(confirmClear?.localizedName ?? "")؟",
                   "Clear the qada count for \(confirmClear?.localizedName ?? "")?"),
            isPresented: Binding(get: { confirmClear != nil },
                                 set: { if !$0 { confirmClear = nil } }),
            titleVisibility: .visible) {
            Button(biText("صفّر العدد", "Clear count"), role: .destructive) {
                if let prayer = confirmClear {
                    changeQada(prayer, to: 0)
                }
                confirmClear = nil
            }
            Button(L10n.t("cancel"), role: .cancel) { confirmClear = nil }
        }
    }
    /// Every qada change is undoable from its toast; the raw
    /// previous value is restored exactly.
    private func changeQada(_ prayer: Prayer, to value: Int) {
        let before = UserDefaults.standard.string(forKey: "qadaCounts") ?? ""
        PrayerStore.setQada(prayer, value)
        let after = UserDefaults.standard.string(forKey: "qadaCounts") ?? ""
        refresh += 1
        toasts.show("\(prayer.localizedName): \(L10n.num(min(PrayerStore.qadaMax, max(0, value))))",
                    icon: "arrow.uturn.backward.circle.fill") {
            // Undo only if nothing newer changed qada since
            // (build 99): restoring `before` blindly wiped
            // later changes.
            guard (UserDefaults.standard.string(forKey: "qadaCounts") ?? "") == after
            else { return }
            PrayerStore.restoreQadaRaw(before)
            refresh += 1
        }
    }
    private func stepper(prayer: Prayer, value: Int) -> some View {
        HStack(spacing: 12) {
            Button {
                // Decrementing the last one to zero from a large
                // count is one tap; clearing is confirmed below.
                changeQada(prayer, to: value - 1)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(AppFont.ui(size: 26))
                    .foregroundStyle(value > 0 ? Theme.emerald2
                                     : SetPal.muted(scheme))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
            .disabled(value == 0)
            .accessibilityLabel("\(prayer.localizedName) −")
            Text(L10n.num(value))
                .font(AppFont.ui(size: 17, weight: .bold))
                .monospacedDigit().frame(minWidth: 36)
            Button {
                changeQada(prayer, to: value + 1)
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(AppFont.ui(size: 26))
                    .foregroundStyle(Theme.goldText(scheme))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
            .accessibilityLabel("\(prayer.localizedName) +")
            .disabled(value >= PrayerStore.qadaMax)
            if value > 0 {
                Button { confirmClear = prayer } label: {
                    Image(systemName: "trash")
                        .font(AppFont.ui(size: 15))
                        .foregroundStyle(.red.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("\(L10n.t("deleteWord")) — \(prayer.localizedName)")
            }
        }
    }
}

// MARK: 6 — Saved duas (الأذكار)

struct SavedDua: Identifiable, Codable {
    var id: String
    var text: String
    var createdAt: Double
}

enum SavedDuasStore {
    /// Hard limits, enforced on load/save/add/edit and mirrored
    /// in backup validation: at most 200 duas of 2000 chars.
    static let maxCount = 200
    static let maxLength = 2000
    static func load() -> [SavedDua] {
        guard let data = UserDefaults.standard.data(forKey: "savedDuas"),
              let list = try? JSONDecoder().decode([SavedDua].self, from: data)
        else { return [] }
        var seen = Set<String>()
        return list.filter {
            !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && $0.text.count <= maxLength
                && seen.insert($0.id).inserted
        }.prefix(maxCount).map { $0 }
    }
    static func save(_ list: [SavedDua]) {
        var seen = Set<String>()
        let capped = Array(list.filter {
            !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && $0.text.count <= maxLength
                && seen.insert($0.id).inserted
        }.prefix(maxCount))
        if let data = try? JSONEncoder().encode(capped) {
            UserDefaults.standard.set(data, forKey: "savedDuas")
        }
    }
}

struct SavedDuasCard: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var duas: [SavedDua] = SavedDuasStore.load()
    /// Draft persists across tab switches / app kills (was @State
    /// only: leaving the tab silently lost a half-written dua).
    @AppStorage("savedDuaDraft") private var draft = ""
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var editing: SavedDua? = nil
    @State private var editText = ""
    var body: some View {
        AdditionCard(title: L10n.t("savedDuas"),
                     subtitle: L10n.t("savedDuasSub"),
                     symbol: "hands.sparkles.fill") {
            HStack(spacing: 8) {
                TextField(L10n.t("duaPlaceholder"), text: $draft, axis: .vertical)
                    .font(AppFont.ui(size: 15))
                    .lineLimit(1...3)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(SetPal.line(scheme).opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Button { add() } label: {
                    Text(editing == nil ? L10n.t("saveWord")
                         : biText("حفظ التعديل", "Save edit"))
                        .font(AppFont.ui(size: 14, weight: .bold))
                        .padding(.horizontal, 16).frame(minHeight: 44)
                        .background(Theme.emerald2).foregroundStyle(.white)
                        .contentShape(RoundedRectangle(cornerRadius: 12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(PressStyle())
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                          || draft.count > SavedDuasStore.maxLength
                          || (editing == nil && duas.count >= SavedDuasStore.maxCount))
            }
            if draft.count > SavedDuasStore.maxLength
                || duas.count >= SavedDuasStore.maxCount {
                Text(biText("الحد الأقصى \(L10n.num(SavedDuasStore.maxCount)) دعاء، و\(L10n.num(SavedDuasStore.maxLength)) حرف للدعاء الواحد",
                            "Limit: \(SavedDuasStore.maxCount) duas, \(SavedDuasStore.maxLength) characters each"))
                    .font(AppFont.ui(size: 12))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if editing != nil {
                Button {
                    editing = nil
                    draft = ""
                } label: {
                    Text(L10n.t("cancel"))
                        .font(AppFont.ui(size: 13, weight: .bold))
                        .foregroundStyle(.red)
                        .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if duas.isEmpty {
                Text(L10n.t("noSavedDuas"))
                    .font(AppFont.ui(size: 13.5))
                    .foregroundStyle(SetPal.muted(scheme))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(duas.enumerated()), id: \.element.id) { idx, dua in
                        if idx > 0 { SetDivider() }
                        HStack(alignment: .top, spacing: 10) {
                            Text(dua.text)
                                .font(AppFont.ui(size: 15))
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            iconButton("pencil", biText("تعديل", "Edit")) {
                                editing = dua
                                draft = dua.text
                            }
                            iconButton("doc.on.doc", L10n.t("copyWord")) {
                                UIPasteboard.general.string = dua.text
                                toasts.show(L10n.t("duaCopied"), icon: "doc.on.doc.fill")
                            }
                            iconButton("square.and.arrow.up", L10n.t("shareWord")) {
                                shareItems = [dua.text]
                                MotionPrefs.presentSheet { showShare = true }
                            }
                            iconButton("trash", L10n.t("deleteWord")) {
                                delete(dua)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: shareItems).presentedSheetContent()
        }
        .onAppear { duas = SavedDuasStore.load() }
    }
    private func iconButton(_ symbol: String, _ label: String,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(AppFont.ui(size: 15, weight: .semibold))
                .foregroundStyle(Theme.emeraldText(scheme))
                .frame(width: 44, height: 44)
                .background(SetPal.line(scheme).opacity(0.4))
                .clipShape(Circle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.16))
        .accessibilityLabel(label)
    }
    private func add() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= SavedDuasStore.maxLength else { return }
        if let editing {
            // Edit in place: same id/position, undoable.
            let before = duas
            if let idx = duas.firstIndex(where: { $0.id == editing.id }) {
                duas[idx].text = text
            }
            SavedDuasStore.save(duas)
            self.editing = nil
            draft = ""
            toasts.show(L10n.t("duaSaved"), icon: "pencil") {
                duas = before
                SavedDuasStore.save(duas)
            }
            return
        }
        guard duas.count < SavedDuasStore.maxCount else { return }
        let dua = SavedDua(id: UUID().uuidString, text: text,
                           createdAt: Date().timeIntervalSince1970)
        duas.insert(dua, at: 0)
        SavedDuasStore.save(duas)
        draft = ""
        toasts.show(L10n.t("duaSaved"), icon: "hands.sparkles.fill")
    }
    private func delete(_ dua: SavedDua) {
        if editing?.id == dua.id { editing = nil; draft = "" }
        guard let idx = duas.firstIndex(where: { $0.id == dua.id }) else { return }
        duas.remove(at: idx)
        SavedDuasStore.save(duas)
        toasts.show(L10n.t("duaDeleted"), icon: "trash.fill") {
            duas.insert(dua, at: min(idx, duas.count))
            SavedDuasStore.save(duas)
        }
    }
}
