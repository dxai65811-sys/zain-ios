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
    /// Page transition (build 94 engine): outgoing page stays
    /// unmounted the moment the transition starts (build 98
    /// video: two pages composited for .52s — the outgoing
    /// page visible at the edges, the incoming page's cards
    /// still at entrance opacity 0 — read as translucent
    /// ghosting and doubled the layer tree mid-slide). One
    /// live opaque page slides/fades over the opaque ground;
    /// hit-testing is off during the .52s so a tap mid-slide
    /// cannot open a sheet over the transition. Bar taps
    /// during it queue as pendingTab
    /// (latest wins; tapping the incoming tab cancels the
    /// queue). Style/direction are captured at start so changing
    /// the style mid-transition cannot jump the pose. All
    /// timing is one cancellable task: pose next runloop,
    /// finish .52s after the animation actually starts, tooltip
    /// follow action at 580ms. Card entrance is armed on every
    /// page open / interface switch (entranceForCurrent).
    @State private var transitioning = false
    @State private var pendingTab: Int? = nil
    @State private var transitionStyle = "slide"
    @State private var transitionForward = true
    @State private var transitionTask: Task<Void, Never>? = nil
    @State private var tooltipTask: Task<Void, Never>? = nil
    @State private var entranceForCurrent = true
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("motionPage") private var pageMotion = true
    @State private var activations = [0, 0, 0, 0, 0]
    @State private var activationSeq = 0
    @State private var showIntro = true
    @State private var barHidden = false
    @State private var barTip = false
    /// Tabs whose tooltip already showed this session: tooltip
    /// once per tab, not on every tap.
    @State private var barTipShown: Set<Int> = []
    /// MED5 warning signature already shown this session, so
    /// the banner/sound warning does not toast on every
    /// foregrounding.
    @State private var notifStyleWarned = ""
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var sheetsRetained = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("motionBarHide") private var barHideMotion = true
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var barScroll = BarScrollTracker()

    private var tabBinding: Binding<Int> {
        Binding(get: { tab }, set: { newTab in
            if transitioning {
                // Queue latest; tapping the incoming tab settles
                // here instead of scrolling it to top mid-slide.
                pendingTab = newTab == tab ? nil : newTab
                return
            }
            guard newTab != tab else {
                NotificationCenter.default.post(name: .scrollToTop, object: nil,
                                                userInfo: ["tab": newTab])
                return
            }
            startTransition(to: newTab)
        })
    }

    private func startTransition(to newTab: Int) {
        transitionForward = newTab > tab
        transitionStyle = MotionPrefs.pageStyle
        barHidden = false
        barScroll.lastY = 0
        activationSeq += 1; activations[newTab] = activationSeq
        // Card entrance replays on EVERY page open, like the
        // website (build 94 armed it for Home's first open
        // only, so Prayer/Mushaf/Adhkar cards never entered
        // and Home entered once per launch — a main reason
        // the app read as motionless on the phone).
        entranceForCurrent = true
        ScrollActivity.shared.reset()
        tooltipTask?.cancel()
        barTip = false
        guard MotionPrefs.page else {
            transitionTask?.cancel()
            transitioning = false
            tab = newTab
            return
        }
        transitioning = true
        let showTip = !barTipShown.contains(newTab)
        if showTip { barTipShown.insert(newTab) }
        transitionTask?.cancel()
        // Single live page: the old page unmounts now
        // (removal transition is identity, see page slot),
        // the new page inserts with the .52s website curve
        // over the opaque ground.
        withAnimation(MotionPrefs.pageCurve) {
            tab = newTab
        }
        transitionTask = Task {
            try? await Task.sleep(nanoseconds: 520_000_000)
            guard !Task.isCancelled else { return }
            finishTransition()
        }
        if showTip {
            tooltipTask = Task {
                try? await Task.sleep(nanoseconds: 580_000_000)
                guard !Task.isCancelled, MotionPrefs.page,
                      !barHidden else { return }
                withAnimation(.easeOut(duration: 0.18)) { barTip = true }
                try? await Task.sleep(nanoseconds: 800_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.18)) { barTip = false }
            }
        }
    }

    private func finishTransition() {
        transitioning = false
        if let pending = pendingTab {
            pendingTab = nil
            if pending != tab { startTransition(to: pending) }
        }
    }

    /// Page transition (website timing .52s pageCurve):
    /// ONE live page, opaque transform-only for slide/stack/
    /// cube (incoming slide 64pt from the forward side scale
    /// .985, stack 96pt, cube 28° around the shared edge),
    /// over the opaque page ground. Fade is the one opacity
    /// style: incoming fades over the ground, never over a
    /// second live page. Direction mirrors in RTL/LTR and
    /// forward/back.
    private var dirSign: CGFloat { L10n.isRTL ? 1 : -1 }
    private var inX: CGFloat { (transitionForward ? -64 : 64) * dirSign }
    private var cubeInAnchor: UnitPoint {
        (transitionForward != L10n.isRTL) ? .leading : .trailing
    }
    private var cubeInAngle: Double {
        (transitionForward ? 28 : -28) * Double(dirSign)
    }
    private var pageTransition: AnyTransition {
        guard MotionPrefs.page else { return .identity }
        switch transitionStyle {
        case "fade":
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 0.99, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "stack":
            return .modifier(
                active: PageSlideModifier(x: inX * 1.5, scale: 1, opacity: 1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "cube":
            return .modifier(
                active: PageCubeModifier(angle: cubeInAngle,
                                         anchor: cubeInAnchor),
                identity: PageCubeModifier(angle: 0,
                                           anchor: cubeInAnchor))
        default:
            // Incoming page is OPAQUE (transform only): fading
            // it in over a fading-out page made both pages
            // translucent at once — the ghosting in Dx's
            // build-94 video — and hid the slide itself.
            return .modifier(
                active: PageSlideModifier(x: inX, scale: 0.985, opacity: 1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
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
        transitionTask?.cancel()
        tooltipTask?.cancel()
        barHidden = false
        barTip = false
        finishTransition()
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
        // Only the selected page exists, ever (build 98
        // video ghosting fix): the old page unmounts at
        // transition start, the new page inserts opaque
        // over the ground. The transition is scoped to the
        // page slot only, so the bar, its indicator
        // namespace and the toast/intro overlays are never
        // recreated mid-transition.
        ZStack {
            pageGround.ignoresSafeArea()
            ForEach(0..<5, id: \.self) { t in
                // Old intro system (restored build 101, Dx:
                // «رجع الانترو القديم»): page mounts under the
                // intro exactly as build 97, pageIsActive false
                // until it lifts.
                if t == tab {
                    pageView(t)
                        .pageActivation(activations[t])
                        .environment(\.motionEpochKey,
                                     "tab\(t)-\(activations[t])")
                        .environment(\.pageIsActive, !showIntro && !transitioning)
                        // Entrance starts AFTER the .52s slide
                        // (build 99, BIG4): pageIsActive above is
                        // false while transitioning, so entrance
                        // tasks wait instead of playing mid-slide.
                        .environment(\.entranceEnabled,
                                     entranceForCurrent)
                        // No page touches during the slide: a tap
                        // could open a sheet over the transition.
                        // Bar taps still queue via tabBinding.
                        .allowsHitTesting(!transitioning && !showIntro)
                        // Opaque ground behind the page at all
                        // times, in the page's own ground
                        // colour, so no frame ever composites
                        // the page over anything translucent.
                        .background(pageGround)
                        // Removal is instant (identity): only
                        // the incoming page animates, so two
                        // pages are never composited together.
                        .transition(.asymmetric(
                            insertion: pageTransition,
                            removal: .identity))
                }
            }
        }
        // Bottom clearance for the floating bar is each
        // page's own bottom content padding (>=124pt, bar
        // top sits ~109pt above the screen bottom; Home
        // 168pt clears the + button too) so the last card
        // can always scroll clear of the bar (build 98
        // video: adhkar/mushaf cards clipped under it).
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
        // One page animation only (in startTransition).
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
            WebsiteTabBar(tab: tabBinding, visible: !barHidden, motionActive: !showIntro && !transitioning && !barHidden)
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
                                                .offset(y: barTip ? -18 : -14)
                                        }
                                    }
                            }
                        }
                        .frame(height: 28)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
                .opacity(barHidden ? 0 : 1)
                // Website bar: opacity .35, transform .45 — each
                // animation scoped to its own modifier.
                .animation(MotionPrefs.barHide
                           ? .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.35)
                           : nil, value: barHidden)
                .offset(y: barHidden ? 120 : 0)
                .allowsHitTesting(!barHidden)
                // Hidden bar must also leave the accessibility
                // tree, not just hit-testing (VoiceOver could
                // still reach the off-screen tab buttons).
                .accessibilityHidden(barHidden)
                .animation(MotionPrefs.barHide ? MotionPrefs.barCurve : nil,
                           value: barHidden)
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
            if !on {
                barHidden = false
                barTip = false
                tooltipTask?.cancel()
            }
        }
        .onChange(of: pageMotion) { _, on in
            // Page motion off mid-transition: settle immediately
            // instead of leaving a frozen ghost page mounted.
            if !on {
                transitionTask?.cancel()
                tooltipTask?.cancel()
                barTip = false
                finishTransition()
            }
        }
        .onChange(of: reduceAll) { _, on in
            if on { settleForReduceMotion() }
        }
        .onChange(of: systemReduce) { _, on in
            if on { settleForReduceMotion() }
        }
        .onDisappear {
            transitionTask?.cancel()
            tooltipTask?.cancel()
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
            guard MotionPrefs.barHide, !showIntro, !transitioning,
                  sheets.depth == 0,
                  let info = note.userInfo,
                  let pageTab = info["tab"] as? Int, pageTab == tab,
                  let y = info["y"] as? CGFloat else { return }
            // Website: hide scrolling down past 150, show on any
            // scroll up or near the top (y < 70).
            if y < 70 {
                if barHidden { barHidden = false }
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
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @Namespace private var indicatorNS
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
            // Build 99: near-opaque ground instead of live
            // ultra-thin blur re-sampled every scroll frame.
            RoundedRectangle(cornerRadius: 24)
                .fill(Theme.card(scheme).opacity(1))
        )
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.18), radius: 8, y: 5)
        .animation(MotionPrefs.page ? MotionPrefs.indicatorCurve : nil, value: tab)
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


extension Notification.Name {
    static let barScrollOffset = Notification.Name("barScrollOffset")
    static let goToTab = Notification.Name("sakinaGoToTab")
}

extension View {
    /// Reports this ScrollView's real content offset for the
    /// website bar hide/show system (iOS 18; iOS 17 uses
    /// ScrollReporter17). Attach to the ScrollView itself.
    /// Quantized to 4pt, silent while the bar-hide switch or
    /// Reduce Motion is off/on respectively.
    func barScrollTracking(tab: Int) -> some View {
        modifier(BarScrollTracking(tab: tab))
    }
}
struct BarScrollTracking: ViewModifier {
    let tab: Int
    @AppStorage("motionBarHide") private var barHideOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var lastY: CGFloat = -100
    private var tracking: Bool { barHideOn && !reduceAll && !systemReduce }
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGFloat.self) { geo in
                // Constant while off: no action, no notification,
                // no root updates. Quantized to 4pt in the
                // transform so the action fires on bucket
                // changes, not every scroll frame.
                guard tracking else { return 0 }
                let y = geo.contentOffset.y + geo.contentInsets.top
                return (y / 4).rounded() * 4
            } action: { _, y in
                guard tracking else { return }
                ScrollActivity.shared.note(y: y)
                guard abs(y - lastY) >= 4 else { return }
                lastY = y
                NotificationCenter.default.post(
                    name: .barScrollOffset, object: nil,
                    userInfo: ["tab": tab, "y": y])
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
