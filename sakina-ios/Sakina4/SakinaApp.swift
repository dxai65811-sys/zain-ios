import SwiftUI
import BackgroundTasks

@main
struct SakinaApp: App {
    init() {
        AdhanNotificationDelegate.install()
        NotificationRenewal.register()
    }
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

/// Background renewal of the prayer-notification window (build
/// 92): without it the ~7-day scheduled window only renews when
/// the app is opened. Registered at launch (identifier is in
/// Info.plist BGTaskSchedulerPermittedIdentifiers via
/// project.yml), submitted when the app backgrounds and
/// resubmitted +6h from the handler itself. The handler only
/// reschedules — never prompts (requestIfNeeded: false) — and
/// completes immediately; iOS decides actual run timing, so
/// this extends coverage but is not a guarantee.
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
            refresh.expirationHandler = {
                refresh.setTaskCompleted(success: false)
            }
            NotificationScheduler.rescheduleAll(requestIfNeeded: false)
            submit()
            refresh.setTaskCompleted(success: true)
        }
    }
    static func submit() {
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
    @State private var previousTab = 0
    /// Build 93 page transition: outgoing page stays mounted,
    /// frozen (pageIsActive false, hit-testing off, inner
    /// animations disabled) for the .52s website transition,
    /// then unmounts. Taps during the transition queue as
    /// pendingTab and run right after; a 1.1s safety clears a
    /// stuck transition. Card entrance is armed only for the
    /// first open / after an interface switch.
    @State private var outgoingTab: Int? = nil
    @State private var outgoingPose = false
    @State private var pendingTab: Int? = nil
    @State private var transitionToken = 0
    @State private var entranceArmed = true
    @State private var entranceForCurrent = true
    @AppStorage("interface") private var interface = "simple"
    @State private var activations = [0, 0, 0, 0, 0]
    @State private var activationSeq = 0
    @State private var showIntro = true
    @State private var barHidden = false
    @State private var barTip = false
    @State private var barTipToken = 0
    /// Tabs whose tooltip already showed this session (build 92,
    /// MED-motion2: tooltip once per tab, not on every tap).
    @State private var barTipShown: Set<Int> = []
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var sheetsRetained = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("motionScroll") private var scrollMotion = true
    @AppStorage("motionBarHide") private var barHideMotion = true
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var barScroll = BarScrollTracker()

    /// Website navigation (build 93): direction-aware .52s page
    /// transition, pending tap queued during it, follow actions
    /// (tooltip) after 580ms, safety clear at 1100ms, same-tab
    /// tap scrolls to top.
    private var tabBinding: Binding<Int> {
        Binding(get: { tab }, set: { newTab in
            guard newTab != tab else {
                NotificationCenter.default.post(name: .scrollToTop, object: nil,
                                                userInfo: ["tab": newTab])
                return
            }
            if outgoingTab != nil {
                pendingTab = newTab
                return
            }
            startTransition(to: newTab)
        })
    }

    private func startTransition(to newTab: Int) {
        previousTab = tab
        barHidden = false
        barScroll.lastY = 0; barScroll.anchorY = 0
        activationSeq += 1; activations[newTab] = activationSeq
        entranceForCurrent = entranceArmed
        entranceArmed = false
        barTipToken += 1
        let tipToken = barTipToken
        barTip = false
        guard MotionPrefs.page else {
            outgoingTab = nil
            outgoingPose = false
            tab = newTab
            return
        }
        outgoingTab = tab
        outgoingPose = false
        transitionToken += 1
        let token = transitionToken
        // Next runloop: the outgoing page first renders frozen
        // at identity in its slot, then both poses animate.
        DispatchQueue.main.async {
            guard transitionToken == token else { return }
            withAnimation(MotionPrefs.pageCurve) {
                tab = newTab
                outgoingPose = true
            }
        }
        // Tooltip once per tab per session, after the 580ms
        // follow-action delay so it never stacks on the slide.
        if !barTipShown.contains(newTab) {
            barTipShown.insert(newTab)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.58) {
                guard barTipToken == tipToken else { return }
                withAnimation(.easeOut(duration: 0.18)) { barTip = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    if barTipToken == tipToken {
                        withAnimation(.easeOut(duration: 0.18)) { barTip = false }
                    }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
            guard transitionToken == token else { return }
            finishTransition()
        }
        // Safety: never leave a frozen page mounted past 1.1s.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            guard transitionToken == token, outgoingTab != nil else { return }
            finishTransition()
        }
    }

    private func finishTransition() {
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            outgoingTab = nil
            outgoingPose = false
        }
        if let pending = pendingTab {
            pendingTab = nil
            if pending != tab { startTransition(to: pending) }
        }
    }

    /// Page transition, build 93 (website View Transitions,
    /// lightweight): both pages .52s pageCurve. Incoming slide
    /// -64px scale .985 opacity 0 (stack -96, fade scale .99);
    /// outgoing +42 scale .99 opacity 0 (stack scale .94
    /// opacity .55 brightness .9) via pose modifiers on the
    /// frozen outgoing page, removed after .52s, interruptible
    /// through the pending queue. Direction mirrors in RTL/LTR
    /// and forward/back like --vt-in/--vt-out.
    private var forward: Bool { tab >= previousTab }
    private var dirSign: CGFloat { L10n.isRTL ? 1 : -1 }
    private var inX: CGFloat { (forward ? -64 : 64) * dirSign }
    private var outX: CGFloat { (forward ? 42 : -42) * dirSign }
    private var pageTransition: AnyTransition {
        guard MotionPrefs.page else { return .identity }
        switch MotionPrefs.pageStyle {
        case "fade":
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 0.99, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "stack":
            return .modifier(
                active: PageSlideModifier(x: inX * 1.5, scale: 1, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "cube":
            return .modifier(
                active: PageCubeModifier(angle: forward ? 28 : -28,
                                         anchor: forward ? .leading : .trailing),
                identity: PageCubeModifier(angle: 0,
                                           anchor: forward ? .leading : .trailing))
        default:
            return .modifier(
                active: PageSlideModifier(x: inX, scale: 0.985, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        }
    }
    /// Outgoing pose values at transition end (identity at rest).
    private var outPose: (x: CGFloat, scale: CGFloat, opacity: Double,
                          brightness: Double) {
        guard outgoingPose else { return (0, 1, 1, 0) }
        switch MotionPrefs.pageStyle {
        case "fade": return (0, 1, 0, 0)
        case "stack": return (0, 0.94, 0.55, -0.1)
        case "cube": return (0, 1, 0, 0)
        default: return (outX, 0.99, 0, 0)
        }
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

    var body: some View {
        // Only the selected page exists (build 85), and build 90
        // scopes .id(tab)/transition to the PAGE ONLY. They used
        // to sit on the whole root ZStack with the bar/toast/intro
        // overlays attached after them, so every tap recreated
        // the entire subtree — tab bar, indicator namespace and
        // icon loops included — mid-transition. Now the bar is
        // stable, its indicator truly slides, and the opaque
        // ground means the incoming page never composites over
        // the outgoing one or the window.
        ZStack {
            Theme.bg(scheme).ignoresSafeArea()
            // Constant ForEach slots: the outgoing page keeps its
            // identity (and scroll position) while frozen under
            // the incoming page; only these two pages ever mount.
            ForEach(0..<5, id: \.self) { t in
                if t == tab || t == outgoingTab {
                    let isOutgoing = t == outgoingTab && t != tab
                    pageView(t)
                        .pageActivation(activations[t])
                        .environment(\.pageIsActive, !showIntro && !isOutgoing)
                        .environment(\.entranceEnabled,
                                     t == tab && entranceForCurrent)
                        .transaction { tr in
                            if isOutgoing { tr.disablesAnimations = true }
                        }
                        .allowsHitTesting(!isOutgoing)
                        .offset(x: isOutgoing ? outPose.x : 0)
                        .scaleEffect(isOutgoing ? outPose.scale : 1)
                        .opacity(isOutgoing ? outPose.opacity : 1)
                        .brightness(isOutgoing ? outPose.brightness : 0)
                        .zIndex(t == tab ? 1 : 0)
                        .transition(pageTransition)
                }
            }
        }
        // One animation only (in tabBinding): the extra
        // .animation(value: tab) stacked a second curve (audit #4).
        .fontWeight(fontFamily == "heavy" ? .heavy : nil)
        .fontDesign(AppFont.design)
        .tint(Theme.emerald)
        .environmentObject(toasts)
        // Website bar: floating glass capsule, centre الرئيسية raised.
        .overlay(alignment: .bottom) {
            // Tooltip is an overlay on the bar, not a VStack row:
            // as a row it grew the stack and shoved the bar up
            // 36pt, then dropped it back — visible bar jump on
            // every tap, on top of covering content for ~2s.
            WebsiteTabBar(tab: tabBinding, visible: !barHidden, motionActive: !showIntro)
                .overlay(alignment: .top) {
                    if barTip && !barHidden {
                        // Five equal slots matching the bar buttons;
                        // no GeometryReader measure per tap
                        // (SMALL-motion3).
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
                .animation(MotionPrefs.barHide ? MotionPrefs.barOpacityCurve : nil,
                           value: barHidden)
                .offset(y: barHidden ? 120 : 0)
                .allowsHitTesting(!barHidden)
                .animation(MotionPrefs.barHide ? MotionPrefs.barCurve : nil, value: barHidden)
        }
        // ToastOverlay receives the center explicitly: overlay content is not a
        // descendant of the environmentObject modifier above, and reading a
        // missing @EnvironmentObject is a fatal error at launch.
        .overlay(alignment: .bottom) { ToastOverlay(toasts: toasts) }
        .overlay {
            if showIntro {
                IntroView {
                    guard showIntro else { return }
                    // Quick lift over the already-settled, opaque
                    // home page. No activation bump: pageIsActive
                    // flipping already restarts what must restart,
                    // and the bump re-fired entrance replays so
                    // home ghosted in a second time after the intro.
                    if MotionPrefs.reduceAll || !MotionPrefs.page {
                        showIntro = false
                    } else {
                        withAnimation(.easeInOut(duration: 0.45)) { showIntro = false }
                    }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            if !sheetsRetained { sheetsRetained = true; sheets.retain() }
            MotionMigration.runOnce()
            // Migration: a forced Arabic default from older builds must not
            // override the device language unless the user explicitly chose.
            if !UserDefaults.standard.bool(forKey: "languageExplicit") {
                UserDefaults.standard.removeObject(forKey: "language")
                UserDefaults(suiteName: "group.com.dx.sakina")?.removeObject(forKey: "sakina.language")
                language = ""
            }
            // Renew the 7-day notification window on every launch
            // (no permission prompt, no-op if nothing is enabled).
            NotificationScheduler.rescheduleAll(requestIfNeeded: false)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                NotificationScheduler.rescheduleAll(requestIfNeeded: false)
            } else if phase == .background {
                NotificationRenewal.submit()
            }
        }
        .onChange(of: sheets.depth) { _, depth in
            // Sheet dismissed: bar comes back instead of staying
            // hidden from pre-sheet scrolling (MED-motion1).
            if depth == 0 { barHidden = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: .subpagePushed)) { _ in
            // Pushed subpage: show the bar (it used to stay hidden
            // because subpages never reported scroll offsets).
            barHidden = false
            barScroll.lastY = 0; barScroll.anchorY = 0
        }
        .onReceive(NotificationCenter.default.publisher(for: .goToTab)) { note in
            if let target = note.userInfo?["tab"] as? Int { tabBinding.wrappedValue = target }
        }
        .onChange(of: scrollMotion) { _, on in
            if !on { barTip = false }
        }
        .onChange(of: barHideMotion) { _, on in
            if !on { barHidden = false }
        }
        .onChange(of: reduceAll) { _, on in
            if on { barHidden = false; barTip = false }
        }
        .onChange(of: systemReduce) { _, on in
            if on { barHidden = false; barTip = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: .barScrollOffset)) { note in
            // Website system: hide scrolling down past 150, show scrolling
            // up or near the top. Fed by onScrollGeometryChange on each
            // page's ScrollView — the old preference reporter sat inside
            // LazyVStacks, got recycled off-screen, and the bar reappeared.
            guard MotionPrefs.barHide, let info = note.userInfo,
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
        // presentation, which no per-view switch could reach (#1).
        // Page-motion OFF is scoped instead via
        // pageMotionTransaction() on each NavigationStack, so it
        // stops push/sheet animation without killing press/icon
        // motion app-wide (build 92, BIG5).
        .transaction { t in
            if systemReduce || reduceAll {
                t.animation = nil
                t.disablesAnimations = true
            }
        }
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: L10n.lang))
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        // Build 92 (BIG6): NO .id() on the root for language/font/
        // theme. The old identity swap rebuilt the whole app,
        // losing tab + navigation place and replaying every
        // entrance/icon motion. @AppStorage language/fontFamily/
        // accentTheme above already re-renders this view, and
        // Theme/L10n/AppFont read the new values in place, so the
        // change applies app-wide with state preserved.
        // Reading dynamicTypeSize (via this no-op animation value)
        // re-renders the root when text size changes so AppFont's
        // scaled fonts refresh live.
        .animation(nil, value: dynamicTypeSize)
        .onChange(of: language) { _, _ in barTip = false }
        .onChange(of: interface) { _, _ in entranceArmed = true }
        .onChange(of: accentTheme) { _, _ in barTip = false }
    }
}

/// Last scroll offset held outside @State/@Published so per-frame scroll
/// updates never re-evaluate the root view; only the hide/show toggle does.
final class BarScrollTracker: ObservableObject {
    var lastY: CGFloat = 0
    var anchorY: CGFloat = 0
}

/// Zero-height reporter placed at the top of a page's scroll content.
struct BarScrollReporter: View {
    let tab: Int
    var body: some View {
        // Anchor only (scroll-to-top target). Offset reporting is
        // ScrollReporter17 on the content container — this row's
        // old preference reporter fought it on iOS 17 (#3).
        Color.clear.frame(height: 0)
    }
}

/// Per-icon motion for the selected bar tab (build 93, website
/// tabHome/tabClock/tabBook/tabMoon/icGear): cycle 3.6s
/// ease-in-out, rest after 56%, full amplitudes — home y-3
/// scale 1.14, clock +24/-18, mushaf rotateY 38 scale 1.12,
/// crescent -17 scale 1.12, gear 7s linear continuous while
/// visible (website; rests only when hidden/off/reduce/sheet).
/// Driven by the shared IconMotionClock, no per-icon loop.
struct BarIconMotion: View {
    let tag: Int
    let symbol: String
    var visible: Bool = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.sheetDepth) private var sheetDepth
    @ObservedObject private var sheets = SheetMonitor.shared
    @ObservedObject private var clock = IconMotionClock.shared
    @State private var retained = false
    private var active: Bool {
        visible && iconsOn && !reduceAll && !systemReduce
            && scenePhase == .active && sheets.depth <= sheetDepth
    }
    /// (rotation, scale, offsetY, rotationY)
    private var pose: (Double, Double, Double, Double) {
        guard active else { return (0, 1, 0, 0) }
        if tag == 4 {
            let angle = clock.elapsed.truncatingRemainder(dividingBy: 7) / 7 * 360
            return (angle, 1, 0, 0)
        }
        guard let f = IconMotionClock.cycle(elapsed: clock.elapsed,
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
            .onAppear {
                if !retained {
                    retained = true
                    sheets.retain()
                    clock.retain(depth: sheetDepth)
                }
            }
            .onDisappear {
                if retained {
                    retained = false
                    sheets.release()
                    clock.release(depth: sheetDepth)
                }
            }
            .accessibilityHidden(true)
    }
}

/// The website's tab bar with its complete system, recreated natively:
/// floating glass, radius 24, inset 14, bottom 12, padding 6, card 88%
/// over blur, 1pt line border, shadow 0 14 34 rgba(4,30,20,.22).
/// Order الرئيسية / المواقيت / المصحف / الأذكار / الإعدادات — no raised
/// centre disc. Buttons flex equally, icon 21, label 11.5 semibold,
/// padding 8/6, muted; the emerald indicator (radius 17; dark
/// emerald2) slides elastically to the selected button, whose
/// icon+label turn white. The settings gear spins one revolution
/// in 3.6s then rests 2.4s while selected. Hiding on scroll is
/// wired in RootView. Build 92 (MED-motion5): one material layer
/// (was material + 88% card fill stacked) and cheaper shadows,
/// since the bar floats over scrolling content.
struct WebsiteTabBar: View {
    @Binding var tab: Int
    var visible: Bool = true
    var motionActive: Bool = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.colorScheme) private var scheme
    @Namespace private var indicatorNS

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
            RoundedRectangle(cornerRadius: 24).fill(.ultraThinMaterial)
        )
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.18), radius: 8, y: 5)
        .animation(MotionPrefs.page ? MotionPrefs.indicatorCurve : nil, value: tab)
    }

    @ViewBuilder
    func icon(_ item: Item, selected: Bool) -> some View {
        if selected && iconsOn && MotionPrefs.icons {
            // Approved preview skyn-hrk-yqwnt-lbr-lhly: every selected
            // bar icon moves with its own motion, like the gear.
            BarIconMotion(tag: item.tag, symbol: item.symbol, visible: visible && motionActive)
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
    /// Reports this ScrollView's real content offset for the website bar
    /// hide/show system. Attach to the ScrollView itself. Quantized
    /// to 4pt so scrolling does not post a notification per frame
    /// into the root view (hide/show thresholds are 40/60pt), and
    /// silent while the bar-hide switch is off.
    func barScrollTracking(tab: Int) -> some View {
        modifier(BarScrollTracking(tab: tab))
    }
}
struct BarScrollTracking: ViewModifier {
    let tab: Int
    @AppStorage("motionBarHide") private var barHideOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @State private var lastY: CGFloat = -100
    private var tracking: Bool { barHideOn && !reduceAll }
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGFloat.self) { geo in
                // Constant while off: no action, no notification,
                // no root updates (build 92, MED-motion1).
                guard tracking else { return 0 }
                return geo.contentOffset.y + geo.contentInsets.top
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



/// Cube page transition face: rotates in around the shared
/// vertical edge over the opaque ground. Build 90: 28° and at
/// most 25% fade (was 52° fading to 35% opacity with the old
/// page showing through — the worst ghost of the four styles).
struct PageCubeModifier: ViewModifier {
    let angle: Double
    let anchor: UnitPoint
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0),
                              anchor: anchor, perspective: 0.55)
            .opacity(1 - min(1, abs(angle) / 28) * 0.25)
    }
}
