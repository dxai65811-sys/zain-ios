import SwiftUI
import BackgroundTasks
import UserNotifications

@main
struct SakinaApp: App {
    init() {
        // SMALL7: restore the migration flag/marker from the
        // backup marker BEFORE the migration decides whether
        // to re-run its force-enable repair.
        // Before any view reads motion defaults (defaults only,
        // cheap). Marker FILE verification is deferred off the
        // launch path (build 101): atomic file writes + retries
        // in App.init can stall cold launch before first frame.
        // Build 102: restore marker flags BEFORE runOnce
        // (cheap fileExists reads only, no writes on the
        // launch path). The deferred restore in build 101
        // ran after runOnce, so a reset that wiped the flag
        // re-armed the force-enable repair before the
        // restore could stop it.
        Self.restoreMigrationMarkerIfNeeded()
        MotionMigration.runOnce()
        DispatchQueue.global(qos: .utility).async {
            Self.verifyMigrationMarker()
        }
        AdhanNotificationDelegate.install()
        NotificationRenewal.register()
    }
    var body: some Scene {
        WindowGroup { RootView() }
    }

    /// Migration-marker verification (build 96 audit): the
    /// one-time motion repair marks itself done with a defaults
    /// flag plus a marker file in Application Support (the file
    /// is what survives a full reset's defaults wipe). Both
    /// writes were silent `try?`/fire-and-forget: if the file
    /// write failed, the next reset wiped the flag and the
    /// repair re-ran, force-enabling motion switches the user
    /// had turned off. After runOnce() the repair has either
    /// just run or was already done, so the marker must exist:
    /// verify it by read-back, retry the write, keep a second
    /// marker in Documents as fallback (SMALL7), and if every
    /// file write still fails fall back to re-asserting +
    /// flushing the defaults flags. Never touches the
    /// switches themselves.
    /// Primary marker (Application Support — the one
    /// MotionMigration checks) + backup marker (Documents,
    /// build 98 SMALL7). A full reset clears defaults/caches/
    /// temp/audio but neither directory, so either file
    /// surviving stops the repair re-running; the backup
    /// covers a primary write that failed while Documents
    /// was writable (and vice versa).
    private static var migrationMarkerURLs: [URL] {
        [.applicationSupportDirectory, .documentDirectory].compactMap {
            FileManager.default.urls(for: $0, in: .userDomainMask).first?
                .appendingPathComponent("motionDefaultsV95.done")
        }
    }
    private static func markerOK(_ url: URL) -> Bool {
        // Empty file counts (MotionMigration writes Data()).
        (try? Data(contentsOf: url)) != nil
    }
    /// Write + read-back verify, with retries. A directory
    /// squatting on the marker path (write always fails,
    /// read always fails) is removed — it is our own marker
    /// path, never user data.
    @discardableResult
    private static func writeMarker(_ url: URL) -> Bool {
        if markerOK(url) { return true }
        for _ in 0..<3 {
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(
                atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                try? FileManager.default.removeItem(at: url)
            }
            try? FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try? Data("done".utf8).write(to: url, options: .atomic)
            if markerOK(url) { return true }
        }
        return false
    }
    /// Before runOnce(): if either marker survived but the
    /// defaults flag was wiped (reset) and/or the primary
    /// marker is missing, restore both so the migration sees
    /// "done" and never force-enables motion again.
    private static func restoreMigrationMarkerIfNeeded() {
        // Reads only (build 102): marker file writes happen
        // in verifyMigrationMarker off the launch path.
        guard migrationMarkerURLs.contains(where: markerOK)
        else { return }
        UserDefaults.standard.set(true, forKey: "motionDefaultsV95")
        UserDefaults.standard.set(true, forKey: "motionDefaultsV94")
    }
    /// Internal (not private): reset/restore in SettingsPages
    /// re-verify at the moment of danger, not only at launch.
    static func verifyMigrationMarker() {
        let defaults = UserDefaults.standard
        for flag in ["motionDefaultsV94", "motionDefaultsV95"] {
            defaults.set(true, forKey: flag)
        }
        // Both markers, each verified by read-back; one
        // surviving is enough (init restores from either).
        var anyMarker = false
        for url in migrationMarkerURLs where writeMarker(url) {
            anyMarker = true
        }
        // Flags read back + flushed regardless: if every file
        // write failed, the defaults copy (preserved across
        // reset by resetAllAppData) is the last line, and it
        // must at least survive an immediate kill.
        for flag in ["motionDefaultsV94", "motionDefaultsV95"]
        where !defaults.bool(forKey: flag) {
            defaults.set(true, forKey: flag)
        }
        if !anyMarker { defaults.synchronize() }
    }
}

/// Background renewal of the prayer-notification window (build
/// 92): without it the scheduled window (up to ~12 days of
/// prayers, budget permitting) only renews when
/// the app is opened. Registered at launch (identifier is in
/// Info.plist BGTaskSchedulerPermittedIdentifiers via
/// project.yml), submitted when the app backgrounds and
/// resubmitted +6h from the handler itself — but only while at
/// least one notification switch is on, so the self-renewing
/// task does not wake the app forever for a user with every
/// alert off (build 95 audit). The handler only reschedules —
/// never prompts (requestIfNeeded: false); iOS decides actual
/// run timing, so this extends coverage but is not a guarantee.
enum NotificationRenewal {
    static let identifier = "com.dx.sakina.notifRenew"
    static func register() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: identifier, using: nil
        ) { task in
            guard let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            // MED4: rescheduleAll is fire-and-forget async
            // (getNotificationSettings -> getPending -> adds,
            // no completion API), and the handler used to call
            // setTaskCompleted immediately — iOS could suspend
            // the app before the adds landed, so the renewal
            // silently never happened. Keep the task alive
            // until the pending set is observed stable (the
            // scheduler removes then re-adds, so the identifier
            // set changes while it works), bounded well inside
            // the BGAppRefresh budget, completing exactly once
            // (expiration wins if iOS cuts it short). The true
            // fix is a completion handler on the scheduler's
            // adds (PrayerView NotificationScheduler.schedule).
            let finishLock = NSLock()
            var finished = false
            func finish(_ success: Bool) {
                finishLock.lock()
                guard !finished else { finishLock.unlock(); return }
                finished = true
                finishLock.unlock()
                refresh.setTaskCompleted(success: success)
            }
            refresh.expirationHandler = { finish(false) }
            NotificationScheduler.rescheduleAll(requestIfNeeded: false)
            submit()
            let started = Date()
            var lastSignature: String? = nil
            var stableChecks = 0
            func poll() {
                let elapsed = Date().timeIntervalSince(started)
                UNUserNotificationCenter.current()
                    .getPendingNotificationRequests { pending in
                        finishLock.lock()
                        let done = finished
                        finishLock.unlock()
                        guard !done else { return }
                        let signature = pending
                            .map(\.identifier).sorted()
                            .joined(separator: ",")
                        if signature == lastSignature {
                            stableChecks += 1
                        } else {
                            lastSignature = signature
                            stableChecks = 0
                        }
                        // Minimum dwell so a not-yet-started
                        // scheduler (empty->empty) is not read
                        // as stable; hard cap at 25s.
                        if elapsed >= 5 && stableChecks >= 3 {
                            finish(true)
                            return
                        }
                        if elapsed >= 25 {
                            // Cap reached without stability:
                            // honest failure, not success.
                            finish(false)
                            return
                        }
                        DispatchQueue.global(qos: .utility)
                            .asyncAfter(deadline: .now() + 1) { poll() }
                    }
            }
            DispatchQueue.global(qos: .utility)
                .asyncAfter(deadline: .now() + 1) { poll() }
        }
    }
    static func submit() {
        let defaults = UserDefaults.standard
        let anyOn = ["notifOn", "salawatOn", "ramadanAlerts"]
            .contains { defaults.bool(forKey: $0) }
        guard anyOn else {
            BGTaskScheduler.shared.cancel(
                taskRequestWithIdentifier: identifier)
            return
        }
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 3600)
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
        try? BGTaskScheduler.shared.submit(request)
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("language") private var language = ""
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("fontFamily") private var fontFamily = "default"
    @AppStorage("accentTheme") private var accentTheme = "emerald"
    @StateObject private var toasts = ToastCenter()
    @State private var tab = 0
    /// Build 105: website directional page transition —
    /// browsing pages slides left/right by tab order
    /// (Dx: «نظام حركه بيودي يمين و شمال»), .52s pageCurve,
    /// opaque transform-only (incoming 64pt + scale .985,
    /// outgoing 42pt + scale .99, mirrored in RTL), one
    /// page slot over the opaque ground, outgoing page
    /// hit-test disabled, cards settled (no transparent
    /// re-entry flash). Styles slide/fade/stack/cube match
    /// the «جرّبها» demo exactly; page switch off = instant.
    @State private var tooltipTask: Task<Void, Never>? = nil
    @State private var entranceRestoreTask: Task<Void, Never>? = nil
    @State private var entranceForCurrent = true
    @State private var tabDirection = 1
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("motionPage") private var pageMotion = true
    @AppStorage("motionPageStyle") private var pageStyle = "slide"
    @State private var activations = [0, 0, 0, 0, 0]
    @State private var activationSeq = 0
    @State private var showIntro = true
    @State private var barHidden = false
    @State private var barTip = false
    /// MED5 warning signature already shown this session, so
    /// the banner/sound warning does not toast on every
    /// foregrounding.
    @State private var notifStyleWarned = ""
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var sheetsRetained = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("motionBarHide") private var barHideMotion = true
    @AppStorage("motionBar") private var barMotion = true
    /// Indicator/tooltip motion: own bar switch (build
    /// 106), never the page-motion or bar-hide switch.
    private var barMotionOn: Bool {
        barMotion && !reduceAll && !systemReduce
    }
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var barScroll = BarScrollTracker()

    private var tabBinding: Binding<Int> {
        Binding(get: { tab }, set: { newTab in
            guard newTab != tab else {
                NotificationCenter.default.post(name: .scrollToTop, object: nil,
                                                userInfo: ["tab": newTab])
                return
            }
            switchTab(to: newTab)
        })
    }

    private func switchTab(to newTab: Int) {
        barHidden = false
        barScroll.lastY = 0
        activationSeq += 1; activations[newTab] = activationSeq
        // First-screen cards settled during the directional
        // page slide (no transparent flash), then entrance
        // RE-ARMS once the slide lands (build 106: it was
        // set false and never restored, killing all card
        // scroll motion after the first tab switch).
        // Below-fold cards stay pending meanwhile and
        // animate when scrolled into view.
        entranceForCurrent = false
        entranceRestoreTask?.cancel()
        tabDirection = newTab > tab ? 1 : -1
        ScrollActivity.shared.reset()
        tooltipTask?.cancel()
        barTip = false
        if MotionPrefs.page {
            withAnimation(MotionPrefs.pageCurve) { tab = newTab }
        } else {
            tab = newTab
        }
        let settleMs: UInt64 = (pageMotion && !reduceAll
            && !systemReduce) ? 560 : 120
        entranceRestoreTask = Task {
            try? await Task.sleep(nanoseconds: settleMs * 1_000_000)
            guard !Task.isCancelled, tab == newTab else { return }
            entranceForCurrent = true
        }
        // Website tooltip on EVERY tab switch, promptly.
        // Gated by the bar switch, not page motion (106).
        if barMotionOn {
            tooltipTask = Task {
                try? await Task.sleep(nanoseconds: 120_000_000)
                guard !Task.isCancelled, barMotionOn,
                      !barHidden else { return }
                withAnimation(.easeOut(duration: 0.18)) { barTip = true }
                try? await Task.sleep(nanoseconds: 800_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.18)) { barTip = false }
            }
        }
    }

    /// Directional website page transition, mirrored in
    /// RTL and reversed when browsing back, identical
    /// poses to PageTransitionDemo («جرّبها» tells truth).
    private var pageTransition: AnyTransition {
        let dir: CGFloat = (L10n.isRTL ? 1 : -1)
            * CGFloat(tabDirection)
        switch pageStyle {
        case "fade":
            return .asymmetric(
                insertion: .modifier(
                    active: PageSlideModifier(x: 0, scale: 0.99, opacity: 0),
                    identity: PageSlideModifier(x: 0, scale: 1, opacity: 1)),
                removal: .modifier(
                    active: PageSlideModifier(x: 0, scale: 1, opacity: 1),
                    identity: PageSlideModifier(x: 0, scale: 1, opacity: 1)))
        case "stack":
            return .asymmetric(
                insertion: .modifier(
                    active: PageSlideModifier(x: -96 * dir, scale: 1, opacity: 1),
                    identity: PageSlideModifier(x: 0, scale: 1, opacity: 1)),
                removal: .modifier(
                    active: PageSlideModifier(x: 0, scale: 0.94, opacity: 1,
                                              brightness: -0.1),
                    identity: PageSlideModifier(x: 0, scale: 1, opacity: 1)))
        case "cube":
            return .asymmetric(
                insertion: .modifier(
                    active: PageCubeModifier(
                        angle: 28 * dir,
                        anchor: dir > 0 ? .trailing : .leading),
                    identity: PageCubeModifier(
                        angle: 0, anchor: dir > 0 ? .trailing : .leading)),
                removal: .modifier(
                    active: PageCubeModifier(
                        angle: -28 * dir,
                        anchor: dir > 0 ? .leading : .trailing),
                    identity: PageCubeModifier(
                        angle: 0, anchor: dir > 0 ? .leading : .trailing)))
        default:
            return .asymmetric(
                insertion: .modifier(
                    active: PageSlideModifier(x: -64 * dir, scale: 0.985, opacity: 1),
                    identity: PageSlideModifier(x: 0, scale: 1, opacity: 1)),
                removal: .modifier(
                    active: PageSlideModifier(x: 42 * dir, scale: 0.99, opacity: 1),
                    identity: PageSlideModifier(x: 0, scale: 1, opacity: 1)))
        }
    }

    /// SheetMonitor is retained only while the bar is hidden
    /// (the one state where RootView needs the dismiss event
    /// to restore it); icons/entrance waits retain it for
    /// themselves. No perpetual poll from the root.
    private func syncSheetMonitor() {
        if barHidden && !sheetsRetained {
            sheetsRetained = true
            sheets.retain()
        } else if !barHidden && sheetsRetained {
            sheetsRetained = false
            sheets.release()
        }
    }

    /// MED5: authorizationStatus alone is not the whole
    /// permission. A user who turned Banners and/or Sounds off
    /// for Sakina in iOS Settings is still .authorized, so
    /// every switch showed ON while nothing (or nothing
    /// audible) arrived. Detect the disabled presentation
    /// styles and warn once per distinct state per session;
    /// the switches themselves stay as the user set them.
    private func warnIfNotificationStyleDisabled() {
        let defaults = UserDefaults.standard
        let anyOn = ["notifOn", "salawatOn", "ramadanAlerts"]
            .contains { defaults.bool(forKey: $0) }
        guard anyOn else { return }
        UNUserNotificationCenter.current()
            .getNotificationSettings { settings in
                DispatchQueue.main.async {
                    guard settings.authorizationStatus == .authorized
                        || settings.authorizationStatus == .provisional
                        || settings.authorizationStatus == .ephemeral
                    else { return }
                    let bannerOff = settings.alertSetting == .disabled
                        || settings.alertStyle == .none
                    let soundOff = settings.soundSetting == .disabled
                    guard bannerOff || soundOff else {
                        notifStyleWarned = ""
                        return
                    }
                    let signature = "\(bannerOff)-\(soundOff)"
                    guard signature != notifStyleWarned else { return }
                    notifStyleWarned = signature
                    let message: String
                    if bannerOff && soundOff {
                        message = biText(
                            "التنبيهات مفعّلة في سكينة لكن البانر والصوت مقفولين من إعدادات iOS — فعّلهما من الإعدادات ← الإشعارات ← سكينة",
                            "Alerts are on in Sakina but banners and sound are off in iOS Settings — enable them in Settings > Notifications > Sakina")
                    } else if bannerOff {
                        message = biText(
                            "التنبيهات مفعّلة في سكينة لكن البانر مقفول من إعدادات iOS — فعّله من الإعدادات ← الإشعارات ← سكينة",
                            "Alerts are on in Sakina but banners are off in iOS Settings — enable them in Settings > Notifications > Sakina")
                    } else {
                        message = biText(
                            "التنبيهات مفعّلة في سكينة لكن صوت الإشعارات مقفول من إعدادات iOS — فعّله من الإعدادات ← الإشعارات ← سكينة",
                            "Alerts are on in Sakina but notification sound is off in iOS Settings — enable it in Settings > Notifications > Sakina")
                    }
                    toasts.show(message, icon: "bell.slash.fill")
                }
            }
    }

    private func settleForReduceMotion() {
        tooltipTask?.cancel()
        barHidden = false
        barTip = false
    }

    @ViewBuilder
    private func pageView(_ t: Int) -> some View {
        switch t {
        case 1: PrayerView()
        case 2: MushafView()
        case 3: AdhkarView()
        case 4: SettingsView()
        default: HomeView(tab: tabBinding)
        }
    }

    /// Ground colour of the current page: Home «البسيط»
    /// has its own modern ground, every other page (and
    /// Home «المميز») uses the website cream/green.
    private var pageGround: Color {
        Theme.bg(scheme, distinctive: tab == 0 && interface == "simple")
    }

    var body: some View {
        // Build 102 (BIG1): the intro is ALONE. Home, bar,
        // toast, quran warm-up and notification renewal all
        // mount only after it closes — in builds 98-101 the
        // page mounted and worked under the intro, starving
        // its close timer on the main thread (Dx: «التطبيق
        // مش بيفتح اصلا»).
        if showIntro {
            IntroView {
                guard showIntro else { return }
                entranceForCurrent = true
                ScrollActivity.shared.reset()
                activationSeq += 1
                activations[tab] = activationSeq
                if MotionPrefs.reduceAll || !MotionPrefs.entrance {
                    showIntro = false
                } else {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showIntro = false
                    }
                }
            }
            .transition(.opacity)
            .environment(\.layoutDirection,
                         L10n.isRTL ? .rightToLeft : .leftToRight)
            .preferredColorScheme(appearance == "dark" ? .dark
                                  : appearance == "light" ? .light : nil)
        } else {
            mainContent
                .transition(.opacity)
        }
    }

    @ViewBuilder
    private var mainContent: some View {
        let _ = dynamicTypeSize
        // Build 105 page slot: directional .52s transition
        // scoped here only (bar/indicator/toast untouched).
        // Both pages are opaque over the opaque ground,
        // transform-only, so no ghosting/overlap; the
        // outgoing page is hit-test disabled and unmounts
        // when the slide ends.
        ZStack {
            pageGround.ignoresSafeArea()
            ForEach(0..<5, id: \.self) { t in
                if t == tab {
                    pageView(t)
                        .pageActivation(activations[t])
                        .environment(\.motionEpochKey,
                                     "tab\(t)-\(activations[t])")
                        .environment(\.pageIsActive, true)
                        .environment(\.entranceEnabled,
                                     entranceForCurrent)
                        .background(pageGround)
                        .allowsHitTesting(t == tab)
                        .transition(pageTransition)
                }
            }
        }
        // Bottom clearance is each page's own content
        // padding (124pt; Home 168pt for the + button).
        // Bar top sits ~113pt above the screen bottom
        // (34 safe area + 12 padding + ~67 bar), so 124
        // is only ~11pt clear of the bar — not excessive
        // while the bar is present. The build-105 huge
        // blank gap was the bar hiding and never returning
        // on scroll up (stale-lastY bug, fixed below),
        // leaving that clearance empty.
        // Top mask (build 98 video: mushaf/home header and
        // search clipped under the status bar): page
        // NavigationStacks extend their scroll content
        // into the top safe area, so scrolled content slid
        // under the status bar with no cover. An opaque
        // ground strip over exactly the top safe area
        // clips it cleanly; the scroll-progress line sits
        // below this strip, inside the safe area.
        .overlay(alignment: .top) {
            pageGround
                .frame(height: MotionPrefs.topSafeInset)
                .frame(maxWidth: .infinity)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .fontWeight(fontFamily == "heavy" ? .heavy : nil)
        .fontDesign(AppFont.design)
        .tint(Theme.emerald)
        .environmentObject(toasts)
        .environment(\.toastCenter, toasts)
        // Website bar: floating glass capsule, five equal tabs.
        .overlay(alignment: .bottom) {
            // Tooltip is an overlay on the bar, not a VStack row:
            // as a row it grew the stack and shoved the bar up
            // 36pt, then dropped it back — visible bar jump on
            // every tap, on top of covering content for ~2s.
            // Build 107: Google Nav Bar (GNav pattern) in
            // «المميز» only, approved from preview
            // skyn-m-yn-google-nav-bar. «البسيط» keeps the
            // website bar below unchanged.
            Group {
                if interface == "distinctive" {
                    GoogleNavBar(tab: tabBinding)
                } else {
                    WebsiteTabBar(tab: tabBinding, visible: !barHidden, motionActive: !barHidden)
                }
            }
                .overlay(alignment: .top) {
                    if barTip && !barHidden {
                        // Five equal slots matching the bar buttons;
                        // no GeometryReader measure per tap
                        // (no per-tap measurement).
                        HStack(spacing: 0) {
                            ForEach(0..<5, id: \.self) { slot in
                                let order = tab // HStack already mirrors in RTL; reversing again put the tip over the mirrored tab
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .overlay {
                                        if slot == order {
                                            Text([L10n.t("homeTab"), L10n.t("prayerTimes"), L10n.t("mushaf"), L10n.t("adhkar"), L10n.t("settings")][tab])
                                                .font(AppFont.ui(size: 12, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(Theme.emerald)
                                                .clipShape(Capsule())
                                                .fixedSize()
                                                .offset(y: -18)
                                        }
                                    }
                            }
                        }
                        .frame(height: 28)
                        // Rise + fade in, sink + fade out (106).
                        .transition(.asymmetric(
                            insertion: .offset(y: 8)
                                .combined(with: .opacity),
                            removal: .offset(y: 4)
                                .combined(with: .opacity)))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
                // Website bar hide: opacity .35, slide .45,
                // separate curves (build 105).
                .opacity(barHidden ? 0 : 1)
                .animation(MotionPrefs.barHide
                           ? .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.35)
                           : nil, value: barHidden)
                .offset(y: barHidden ? 120 : 0)
                .animation(MotionPrefs.barHide ? MotionPrefs.barCurve : nil,
                           value: barHidden)
                .allowsHitTesting(!barHidden)
                .accessibilityHidden(barHidden)
        }
        // ToastOverlay receives the center explicitly: overlay content is not a
        // descendant of the environmentObject modifier above, and reading a
        // missing @EnvironmentObject is a fatal error at launch.
        .overlay(alignment: .bottom) { ToastOverlay(toasts: toasts) }
        .onOpenURL { url in
            guard url.scheme == "sakina" else { return }
            let host = url.host ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let target: Int
            switch host {
            case "prayer", "calendar": target = 1
            case "mushaf", "khatma": target = 2
            case "adhkar", "tasbeeh", "salawat": target = 3
            case "settings": target = 4
            default: target = 0
            }
            if target != tab { tabBinding.wrappedValue = target }
        }
        .onAppear {
            syncSheetMonitor()
            // Build 99 (SMALL1): Arabic is the default unless
            // the user explicitly chose a language. An English
            // device no longer makes the intro/app English.
            if !UserDefaults.standard.bool(forKey: "languageExplicit") {
                UserDefaults.standard.removeObject(forKey: "language")
                UserDefaults(suiteName: WidgetSync.appGroup)?.removeObject(forKey: "sakina.language")
                language = ""
            }
            // Notification-window renewal is deferred until the
            // intro finishes (see task below): rescheduling on
            // appear blocked the main thread and froze the
            // intro mid-animation (Dx: «الانترو مش كامل»).
        }
        .task(id: showIntro) {
            guard !showIntro else { return }
            // Build 102: stagger post-intro work so the first
            // interaction never shakes under accumulated load
            // (widget sync, notification renewal, quran warm,
            // key pruning all landed in one frame before).
            // Widget sync at open (was missing: widgets kept
            // yesterday's counters until some other sync).
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            WidgetSync.sync()
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            NotificationScheduler.rescheduleAll(requestIfNeeded: false)
            warnIfNotificationStyleDisabled()
            Task.detached(priority: .utility) {
                try? await Task.sleep(nanoseconds: 900_000_000)
                _ = QuranStore.load()
                let defaults = UserDefaults.standard
                let todayPrefix = "step-\(HomeData.todayKey)-"
                for key in defaults.dictionaryRepresentation().keys
                where key.hasPrefix("step-")
                    && !key.hasPrefix(todayPrefix) {
                    defaults.removeObject(forKey: key)
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                // Not while the intro is up: returning to the
                // foreground mid-intro used to bypass the intro
                // deferral and freeze it again. The task below
                // reschedules as soon as the intro finishes.
                if !showIntro {
                    NotificationScheduler.rescheduleAll(requestIfNeeded: false)
                    warnIfNotificationStyleDisabled()
                }
            } else if phase == .background {
                NotificationRenewal.submit()
            }
        }
        .onChange(of: sheets.depth) { _, depth in
            // Sheet dismissed: bar comes back instead of staying
            // hidden from pre-sheet scrolling.
            if depth == 0 { barHidden = false }
        }
        .onChange(of: barHidden) { _, _ in syncSheetMonitor() }
        .onReceive(NotificationCenter.default.publisher(for: .subpagePushed)) { _ in
            // Pushed subpage: show the bar (it used to stay hidden
            // because subpages never reported scroll offsets).
            barHidden = false
            // Build 102 (BIG6): lastY=0 made the first scroll
            // report after returning from a subpage (y>150)
            // read as scrolling down and hide the bar at
            // once. Seed high so the first report only
            // re-baselines.
            barScroll.lastY = .greatestFiniteMagnitude
        }
        .onReceive(NotificationCenter.default.publisher(for: .goToTab)) { note in
            if let target = note.userInfo?["tab"] as? Int { tabBinding.wrappedValue = target }
        }
        .onChange(of: barHideMotion) { _, on in
            // Bar-hide off = bar always visible. Tooltip /
            // indicator keep their own bar switch (106).
            if !on { barHidden = false }
        }
        .onChange(of: barMotion) { _, on in
            if !on {
                tooltipTask?.cancel()
                barTip = false
            }
        }
        .onChange(of: reduceAll) { _, on in
            if on { settleForReduceMotion() }
        }
        .onChange(of: systemReduce) { _, on in
            if on { settleForReduceMotion() }
        }
        .onDisappear {
            tooltipTask?.cancel()
            entranceRestoreTask?.cancel()
            if sheetsRetained {
                sheetsRetained = false
                sheets.release()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .barScrollOffset)) { note in
            // Website system: hide scrolling down past 150, show scrolling
            // up or near the top. Fed by onScrollGeometryChange on each
            // page's ScrollView — the old preference reporter sat inside
            // LazyVStacks, got recycled off-screen, and the bar reappeared.
            guard MotionPrefs.barHide, !showIntro,
                  sheets.depth == 0,
                  let info = note.userInfo,
                  let pageTab = info["tab"] as? Int, pageTab == tab,
                  let y = info["y"] as? CGFloat else { return }
            // Website (Dx, build 106): hide scrolling down
            // past 150, show IMMEDIATELY on any scroll up
            // or near the top (y < 70). Direction comes
            // with the post: sparse posts left lastY stale
            // (the hide point), so scroll-up at y=800 read
            // as still below lastY=160 and the bar only
            // returned at the page top.
            let direction = info["direction"] as? Int
            if y < 70 || direction == -1 {
                if barHidden { barHidden = false }
            } else if direction == 1 {
                if y > 150 && !barHidden { barHidden = true }
            } else if y > 150 && y > barScroll.lastY + 1 {
                if !barHidden { barHidden = true }
            } else if y < barScroll.lastY - 1 {
                if barHidden { barHidden = false }
            }
            barScroll.lastY = y
        }
        // Reduce Motion (system or app) disables every animation
        // transaction, including navigation push and sheet
        // presentation. Page-motion OFF alone does not use a
        // permanent transaction (that would kill press/icon/
        // entrance motion in the subtree); push is disabled in
        // the path setters and sheets present instantly.
        .transaction { t in
            if systemReduce || reduceAll {
                t.animation = nil
                t.disablesAnimations = true
            }
        }
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: L10n.lang))
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        // NO .id() on the root for language/font/theme: the old
        // identity swap rebuilt the whole app, losing tab +
        // navigation place and replaying every entrance/icon
        // motion. @AppStorage re-renders in place instead.
        // Reading dynamicTypeSize above re-renders the root when
        // text size changes so AppFont's scaled fonts refresh
        // live. (No .animation(nil, value:) here: it needlessly
        // sat in every root transaction.)
        .onChange(of: language) { _, _ in
            barTip = false
            tooltipTask?.cancel()
        }
        .onChange(of: interface) { _, _ in
            // Switching interface while already on Home replays
            // the card entrance (epoch bump + armed), instead
            // of waiting for a tab round-trip that never comes.
            if tab == 0 {
                entranceForCurrent = true
                activationSeq += 1
                activations[0] = activationSeq
            }
        }
        .onChange(of: accentTheme) { _, _ in
            barTip = false
            tooltipTask?.cancel()
        }
    }
}

/// Last scroll offset held outside @State/@Published so per-frame scroll
/// updates never re-evaluate the root view; only the hide/show toggle does.
final class BarScrollTracker: ObservableObject {
    var lastY: CGFloat = 0
}

/// Zero-height anchor at the top of a page's scroll content
/// (scroll-to-top target only; offset reporting is
/// BarScrollTracking on iOS 18 / ScrollReporter17 on iOS 17).
struct BarScrollReporter: View {
    let tab: Int
    var body: some View {
        Color.clear.frame(height: 0)
            .accessibilityHidden(true)
    }
}

/// Per-icon motion for the selected bar tab (website
/// tabHome/tabClock/tabBook/tabMoon/icGear): cycle 3.6s
/// ease-in-out, rest after 56%, full amplitudes — home y-3
/// scale 1.14, clock +24/-18, mushaf rotateY 38 scale 1.12,
/// crescent -17 scale 1.12, gear 7s linear continuous while
/// visible. Build 94 engine: own channel on the shared clock,
/// phase from when this tab became selected/visible, and no
/// registration at all while the bar is hidden, under the
/// intro, under a sheet, or motion is off.
struct BarIconMotion: View {
    let tag: Int
    let symbol: String
    var visible: Bool = true
    /// Changes on every tab selection so the icon's phase
    /// restarts from zero when its tab is chosen, instead of
    /// inheriting a retained session epoch from the last time
    /// this tab was selected (build 95 audit). Sheet cover /
    /// uncover keeps the same key, so phase continues there.
    var phaseKey: String = ""
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.sheetDepth) private var sheetDepth
    @StateObject private var channel = IconMotionChannel()
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var sheetsRetained = false
    private var baseEnabled: Bool {
        visible && iconsOn && !reduceAll && !systemReduce
            && scenePhase == .active
    }
    private var active: Bool {
        baseEnabled && sheets.depth <= sheetDepth
    }
    /// (rotation, scale, offsetY, rotationY)
    private var pose: (Double, Double, Double, Double) {
        guard active else { return (0, 1, 0, 0) }
        if tag == 4 {
            let angle = channel.localElapsed
                .truncatingRemainder(dividingBy: 7) / 7 * 360
            return (angle, 1, 0, 0)
        }
        guard let f = IconMotionClock.cycle(elapsed: channel.localElapsed,
                                            delay: 0, period: 3.6)
        else { return (0, 1, 0, 0) }
        let k = IconMotionClock.key
        switch tag {
        case 0:
            return (0,
                    k([(0, 1), (0.12, 1.14), (0.24, 0.96), (0.36, 1.05),
                       (0.48, 1), (1, 1)], f),
                    k([(0, 0), (0.12, -3), (0.24, 0), (0.36, -1.5),
                       (0.48, 0), (1, 0)], f), 0)
        case 1:
            return (k([(0, 0), (0.14, 24), (0.28, -18), (0.42, 10),
                       (0.56, 0), (1, 0)], f), 1, 0, 0)
        case 2:
            return (0,
                    k([(0, 1), (0.18, 1.12), (0.36, 1), (0.52, 1),
                       (1, 1)], f),
                    0,
                    k([(0, 0), (0.18, 38), (0.36, -14), (0.52, 0),
                       (1, 0)], f))
        default:
            return (k([(0, 0), (0.14, -17), (0.28, 13), (0.42, -6),
                       (0.56, 0), (1, 0)], f),
                    k([(0, 1), (0.14, 1.12), (0.28, 1), (0.56, 1),
                       (1, 1)], f), 0, 0)
        }
    }
    var body: some View {
        let pose = pose
        Image(systemName: symbol)
            .font(AppFont.ui(size: 21, weight: .regular))
            .scaleEffect(pose.1)
            .rotationEffect(.degrees(pose.0))
            .rotation3DEffect(.degrees(pose.3),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .offset(y: pose.2)
            .onDisappear {
                IconMotionClock.shared.unregister(channel)
                if sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
            }
            .task(id: "\(active)-\(baseEnabled)-\(tag)-\(phaseKey)") {
                if baseEnabled && !sheetsRetained {
                    sheetsRetained = true
                    sheets.retain()
                } else if !baseEnabled && sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
                if active {
                    IconMotionClock.shared.register(
                        channel, key: "bar-\(tag)-\(phaseKey)",
                        delay: 0, period: tag == 4 ? 7 : 3.6,
                        windows: [(0, 0.56)],
                        continuous: tag == 4)
                } else {
                    IconMotionClock.shared.unregister(channel)
                }
            }
            .accessibilityHidden(true)
    }
}

/// The website's tab bar, recreated natively: floating glass,
/// radius 24, inset 14, bottom 12, padding 6, one material
/// layer, 1pt line border. Order الرئيسية / المواقيت / المصحف /
/// الأذكار / الإعدادات — no raised centre disc. Buttons flex
/// equally, icon 21, label 11.5 semibold, padding 8/6, muted;
/// the emerald indicator (radius 17; dark emerald2) slides
/// with the website indicator curve to the selected button,
/// whose icon+label turn white and whose icon runs its own
/// idle motion (gear: 7s continuous). Hiding on scroll is
/// wired in RootView.
struct WebsiteTabBar: View {
    @Binding var tab: Int
    var visible: Bool = true
    var motionActive: Bool = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionBar") private var barOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @Namespace private var indicatorNS
    private var barMotionOn: Bool {
        barOn && !reduceAll && !systemReduce
    }
    @State private var selectionSeq = 0

    struct Item {
        let tag: Int
        let title: String
        let symbol: String
    }
    var items: [Item] {
        [Item(tag: 0, title: L10n.t("homeTab"), symbol: "house"),
         Item(tag: 1, title: L10n.t("prayerTimes"), symbol: "clock"),
         Item(tag: 2, title: L10n.t("mushaf"), symbol: "book"),
         Item(tag: 3, title: L10n.t("adhkar"), symbol: "moon"),
         Item(tag: 4, title: L10n.t("settings"), symbol: "gearshape")]
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.tag) { item in
                button(item)
            }
        }
        .padding(6)
        .background(
            // Build 106 glass like the website: live blur
            // material under an 88% card tint (was 100%
            // opaque, no blur — Dx/audit). One bar-sized
            // material layer, not per-card.
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 24)
                    .fill(Theme.card(scheme).opacity(0.88))
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.18), radius: 8, y: 5)
        // Sliding indicator: bar switch, not page (106).
        .animation(barMotionOn ? MotionPrefs.indicatorCurve : nil, value: tab)
        .onChange(of: tab) { _, _ in selectionSeq += 1 }
    }

    @ViewBuilder
    func icon(_ item: Item, selected: Bool) -> some View {
        if selected && iconsOn && !reduceAll && !systemReduce {
            // Every selected bar icon moves with its own motion.
            BarIconMotion(tag: item.tag, symbol: item.symbol,
                          visible: visible && motionActive,
                          phaseKey: "\(selectionSeq)")
        } else {
            Image(systemName: item.symbol)
                .font(AppFont.ui(size: 21, weight: .regular))
        }
    }

    func button(_ item: Item) -> some View {
        let selected = tab == item.tag
        return Button {
            tab = item.tag
        } label: {
            VStack(spacing: 2) {
                icon(item, selected: selected)
                    .allowsHitTesting(false)
                Text(item.title).font(AppFont.ui(size: 11.5, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .allowsHitTesting(false)
            }
            .foregroundStyle(selected ? .white : Theme.muted(scheme))
            .frame(maxWidth: .infinity)
            .padding(.top, 8).padding(.bottom, 6)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 17)
                        .fill(scheme == .dark ? Theme.emerald2 : Theme.emerald)
                        .shadow(color: Theme.hex(0x0b, 0x4f, 0x3a).opacity(0.30),
                                radius: 4, y: 2)
                        .matchedGeometryEffect(id: "tabIndicator", in: indicatorNS)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressMotionStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}


/// Google Nav Bar (GNav) for «المميز» only (build 107,
/// preview skyn-m-yn-google-nav-bar): the selected tab
/// expands into a coloured pill with icon + label, the
/// rest are icon-only. Native SwiftUI recreation, kept
/// deliberately light for the build-107 performance fix:
/// no per-button timers, no idle icon clock, one
/// matched-geometry pill animated only on selection,
/// Reduce Motion / bar switch respected, light haptic
/// via PressMotionStyle. Sakina colours, light/dark.
struct GoogleNavBar: View {
    @Binding var tab: Int
    @Environment(\.colorScheme) private var scheme
    @Namespace private var pillNS
    private struct Item {
        let tag: Int
        let title: String
        let symbol: String
        let color: Color
    }
    private var items: [Item] {
        [Item(tag: 0, title: L10n.t("homeTab"), symbol: "house.fill",
              color: Theme.emerald2),
         Item(tag: 1, title: L10n.t("prayerTimes"), symbol: "clock.fill",
              color: Theme.gold),
         Item(tag: 2, title: L10n.t("mushaf"), symbol: "book.fill",
              color: Theme.violet),
         Item(tag: 3, title: L10n.t("adhkar"), symbol: "moon.fill",
              color: Theme.hex(0x0e, 0x7a, 0x8a)),
         Item(tag: 4, title: L10n.t("settings"), symbol: "gearshape.fill",
              color: Theme.hex(0xb8, 0x5a, 0x2e))]
    }
    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.tag) { item in
                button(item)
            }
        }
        .padding(6)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 28)
                    .fill(Theme.card(scheme).opacity(0.88))
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 28)
            .stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.18),
                radius: 8, y: 5)
        // GNav expansion: one spring on selection only.
        .animation(MotionPrefs.bar
                   ? .spring(response: 0.38, dampingFraction: 0.82)
                   : nil, value: tab)
    }
    private func button(_ item: Item) -> some View {
        let selected = tab == item.tag
        return Button {
            tab = item.tag
        } label: {
            HStack(spacing: selected ? 6 : 0) {
                Image(systemName: item.symbol)
                    .font(AppFont.ui(size: 20, weight: .semibold))
                if selected {
                    Text(item.title)
                        .font(AppFont.ui(size: 13, weight: .bold))
                        .lineLimit(1)
                        .fixedSize()
                        .transition(.opacity.combined(
                            with: .move(edge: .trailing)))
                }
            }
            .foregroundStyle(selected ? item.color
                             : Theme.muted(scheme))
            .padding(.horizontal, selected ? 16 : 12)
            .frame(height: 50)
            .background {
                if selected {
                    Capsule()
                        .fill(item.color.opacity(
                            scheme == .dark ? 0.28 : 0.16))
                        .matchedGeometryEffect(id: "gnavPill",
                                               in: pillNS)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressMotionStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

extension Notification.Name {
    static let barScrollOffset = Notification.Name("barScrollOffset")
    static let goToTab = Notification.Name("sakinaGoToTab")
}

extension View {
    /// ONE merged scroll observer per tab page: a single
    /// onScrollGeometryChange (iOS 18) feeds bar hide/show
    /// + fast-scroll detection. Bar posts are sparse —
    /// only threshold/direction changes reach RootView,
    /// each carrying its direction so scroll-up always
    /// brings the bar back (build 106). On iOS 17 this
    /// is a no-op and ScrollReporter17 on the page's
    /// content container is the bar-hide fallback (an
    /// outer frame cannot measure scroll offset).
    func barScrollTracking(tab: Int) -> some View {
        modifier(BarScrollTracking(tab: tab))
    }
}
struct BarScrollTracking: ViewModifier {
    let tab: Int
    @AppStorage("motionBarHide") private var barHideOn = true
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var lastY: CGFloat = -100
    @State private var lastDirection = 0
    @State private var wasNearTop = true
    @State private var wasPastHide = false
    private var tracking: Bool {
        (barHideOn || scrollOn) && !reduceAll && !systemReduce
    }
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGPoint.self) { geo in
                guard tracking else { return .zero }
                let y = geo.contentOffset.y + geo.contentInsets.top
                let maxY = max(1, geo.contentSize.height
                               - geo.containerSize.height)
                let f = max(0, min(1, y / maxY))
                return CGPoint(x: (f / 0.002).rounded() * 0.002,
                               y: (y / 4).rounded() * 4)
            } action: { _, point in
                guard tracking else { return }
                ScrollActivity.shared.note(y: point.y)
                // Gold progress strip removed (build 106):
                // no progress fraction is posted.
                guard barHideOn else { lastY = point.y; return }
                let y = point.y
                let direction = y > lastY + 1 ? 1
                    : y < lastY - 1 ? -1 : lastDirection
                let nearTop = y < 70
                // Post only when RootView's decision can
                // change: entering/leaving the top zone, or
                // direction flip past the 150 hide threshold.
                if nearTop != wasNearTop
                    || (y > 150) != wasPastHide
                    || (y > 150 && direction != lastDirection) {
                    NotificationCenter.default.post(
                        name: .barScrollOffset, object: nil,
                        userInfo: ["tab": tab, "y": y,
                                   "direction": direction])
                }
                wasNearTop = nearTop
                wasPastHide = y > 150
                lastDirection = direction
                lastY = y
            }
        } else {
            content
        }
    }
}



/// Cube page transition face: rotates around the shared
/// vertical edge over the opaque ground, 28°, transform-only
/// for both pages (build 95 audit: the old fade — outgoing
/// to 10% opacity — made the cube vanish mid-turn instead of
/// rotating out; the opaque incoming ground covers it at
/// the end, so no fade is needed to hide the unmount).
struct PageCubeModifier: ViewModifier {
    let angle: Double
    let anchor: UnitPoint
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0),
                              anchor: anchor, perspective: 0.55)
    }
}
