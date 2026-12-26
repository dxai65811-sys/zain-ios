import SwiftUI

@main
struct SakinaApp: App {
    init() { AdhanNotificationDelegate.install() }
    var body: some Scene {
        WindowGroup { RootView() }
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
    @State private var activations = [0, 0, 0, 0, 0]
    @State private var activationSeq = 0
    @State private var showIntro = true
    @State private var barHidden = false
    @State private var barTip = false
    @State private var barTipToken = 0
    @AppStorage("motionScroll") private var scrollMotion = true
    @AppStorage("motionBarHide") private var barHideMotion = true
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.colorScheme) private var scheme
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var barScroll = BarScrollTracker()

    /// Website navigation: direction-aware page transition, entrance
    /// replay on the newly opened page, same-tab tap scrolls to top.
    private var tabBinding: Binding<Int> {
        Binding(get: { tab }, set: { newTab in
            guard newTab != tab else {
                NotificationCenter.default.post(name: .scrollToTop, object: nil,
                                                userInfo: ["tab": newTab])
                return
            }
            previousTab = tab
            barHidden = false
            barScroll.lastY = 0; barScroll.anchorY = 0
            // One transaction for tab + activation: setting the
            // activation after the animated tab change forced a
            // second render pass and re-fired entrance replays on
            // the incoming page mid-slide.
            activationSeq += 1; activations[newTab] = activationSeq
            if MotionPrefs.page {
                withAnimation(MotionPrefs.pageCurve) { tab = newTab }
            } else {
                tab = newTab
            }
            // Brief tooltip (was 1.1s + .45s fades over content);
            // token so a rapid second tap is not hidden early.
            if MotionPrefs.page {
                barTipToken += 1
                let token = barTipToken
                withAnimation(.easeOut(duration: 0.15)) { barTip = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                    if barTipToken == token {
                        withAnimation(.easeOut(duration: 0.15)) { barTip = false }
                    }
                }
            } else { barTip = false }
        })
    }

    /// Page transition, build 90 architecture: ONE live page.
    /// Removal is always .identity — the outgoing page unmounts
    /// on the tap instead of staying alive, translucent and
    /// scaled under the incoming page for .52s (two heavy pages
    /// compositing = the ghost overlap and slow response in
    /// Dx's video). Insertion is transform-only over the opaque
    /// root ground: no opacity, no scale, so text stays crisp
    /// and labels never double up. Fade keeps a short opacity
    /// insertion, but fades from the ground, not from the old
    /// page. Total .28s.
    private var pageTransition: AnyTransition {
        guard MotionPrefs.page else { return .identity }
        let forward = tab >= previousTab
        // RTL: forward enters from the left; LTR mirrors it.
        let dir: CGFloat = L10n.isRTL ? 1 : -1
        let inX: CGFloat = (forward ? -28 : 28) * dir
        switch MotionPrefs.pageStyle {
        case "fade":
            return .asymmetric(insertion: .opacity, removal: .identity)
        case "stack":
            return .asymmetric(
                insertion: .offset(x: inX * 1.6),
                removal: .identity)
        case "cube":
            return .asymmetric(
                insertion: .modifier(
                    active: PageCubeModifier(angle: forward ? 28 : -28,
                                             anchor: forward ? .leading : .trailing),
                    identity: PageCubeModifier(angle: 0,
                                               anchor: forward ? .leading : .trailing)),
                removal: .identity)
        default:
            return .asymmetric(
                insertion: .offset(x: inX),
                removal: .identity)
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
            Group {
            switch tab {
            case 1: PrayerView()
            case 2: MushafView()
            case 3: AdhkarView()
            case 4: SettingsView()
            default: HomeView(tab: tabBinding)
            }
            }
            .pageActivation(activations[tab])
            .environment(\.pageIsActive, !showIntro)
            .id(tab)
            .transition(pageTransition)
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
                        GeometryReader { geo in
                            let slot = (geo.size.width - 12) / 5
                            let order = L10n.isRTL ? (4 - tab) : tab
                            Text([L10n.t("homeTab"), L10n.t("prayerTimes"), L10n.t("mushaf"), L10n.t("adhkar"), L10n.t("settings")][tab])
                                .font(AppFont.ui(size: 12, weight: .bold)).foregroundStyle(.white)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(Theme.emerald).clipShape(Capsule())
                                .fixedSize()
                                .position(x: 6 + slot * (CGFloat(order) + 0.5), y: -18)
                        }
                        .frame(height: 28)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
                .offset(y: barHidden ? 120 : 0)
                .opacity(barHidden ? 0 : 1)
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
                    if MotionPrefs.reduceAll { showIntro = false }
                    else { withAnimation(.easeOut(duration: 0.22)) { showIntro = false } }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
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
            }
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
            // Anchor accumulation: slow scrolling adds up past the
            // threshold instead of never beating a per-event delta.
            if y < 70 {
                if barHidden { barHidden = false }
                barScroll.anchorY = y
            } else if y - barScroll.anchorY > 60 {
                if !barHidden { barHidden = true }
                barScroll.anchorY = y
            } else if barScroll.anchorY - y > 40 {
                if barHidden { barHidden = false }
                barScroll.anchorY = y
            }
            barScroll.lastY = y
        }
        // Reduce Motion (system or app) disables every animation
        // transaction, including navigation push and sheet
        // presentation, which no per-view switch could reach (#1).
        .transaction { t in
            if systemReduce || reduceAll {
                t.animation = nil
                t.disablesAnimations = true
            }
        }
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        // Rebuild on language/font/theme change so the chosen font
        // design and accent colours apply app-wide, not per page.
        .id("\(L10n.lang)|\(fontFamily)|\(accentTheme)")
    }
}

/// Last scroll offset held outside @State/@Published so per-frame scroll
/// updates never re-evaluate the root view; only the hide/show toggle does.
final class BarScrollTracker: ObservableObject {
    var lastY: CGFloat = 0
    var anchorY: CGFloat = 0
}

/// Scroll offsets per tab, reported by each page's scroll content, so the
/// bar can hide/show exactly like the website's ScrollTrigger system.
struct BarScrollKey: PreferenceKey {
    static var defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
        value.merge(nextValue()) { _, new in new }
    }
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

/// Per-icon motion for the selected bar tab (approved preview
/// «حركة أيقونات البار الحالي»): الرئيسية pulse + gold glow,
/// المواقيت clock sway, المصحف page-flip tilt, الأذكار tasbeeh
/// bounce, الإعدادات gear spin. Runs only while selected.
struct BarIconMotion: View {
    let tag: Int
    let symbol: String
    var visible: Bool = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @State private var wave: Double = 0
    @State private var angle: Double = 0
    private var active: Bool {
        visible && iconsOn && !reduceAll && !systemReduce && scenePhase == .active
    }
    // Sine wave from neutral: icons no longer start tilted, and the
    // loop is a cancellable task that stops when the bar hides, the
    // switch goes off, or Reduce Motion is on (audit 88 #5).
    private var s: Double { wave }
    var body: some View {
        Image(systemName: symbol)
            .font(AppFont.ui(size: 21, weight: .regular))
            // Transform-only: the old animated shadow radius
            // re-rendered an offscreen shadow every frame.
            .scaleEffect(tag == 0 ? 1 + 0.12 * s : 1)
            .rotationEffect(.degrees(
                tag == 4 ? angle
                : tag == 1 ? 6 * s
                : tag == 3 ? -5 * s : 0))
            .rotation3DEffect(.degrees(tag == 2 ? 18 * s : 0),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .offset(y: tag == 3 ? -2 * s : 0)
            .task(id: active) { await loop() }
    }
    private func loop() async {
        guard active else { wave = 0; angle = 0; return }
        // One brief cycle, then a long rest; signed wave so sway
        // goes both ways; gear resets to zero at rest. Sheet
        // state checked once per cycle (cached), never polled —
        // the gear used to wake every 500ms for 7s to poll it.
        while !Task.isCancelled {
            if MotionPrefs.sheetPresented {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                continue
            }
            if tag == 4 {
                withAnimation(.linear(duration: 3.6)) { angle = 360 }
                try? await Task.sleep(nanoseconds: 3_600_000_000)
                angle = 0
            } else {
                let duration: Double = tag == 0 ? 0.7 : tag == 3 ? 0.45 : 0.85
                withAnimation(.easeInOut(duration: duration)) { wave = 1 }
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: duration * 2)) { wave = -1 }
                try? await Task.sleep(nanoseconds: UInt64(duration * 2 * 1_000_000_000))
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: duration)) { wave = 0 }
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            }
            try? await Task.sleep(nanoseconds: 2_400_000_000)
        }
        wave = 0; angle = 0
    }
}

/// The website's tab bar with its complete system, recreated natively:
/// floating glass, radius 24, inset 14, bottom 12, padding 6, card 88%
/// over blur, 1pt line border, shadow 0 14 34 rgba(4,30,20,.22).
/// Order الرئيسية / المواقيت / المصحف / الأذكار / الإعدادات — no raised
/// centre disc. Buttons flex equally, icon 21, label 11.5 semibold,
/// padding 8/6, muted; the emerald indicator (radius 17, shadow
/// 0 8 20 rgba(11,79,58,.35); dark emerald2) slides elastically to the
/// selected button, whose icon+label turn white. The settings gear
/// spins slowly (7s/rev) while selected, like the site. Hiding on
/// scroll is wired in RootView.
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
            ZStack {
                RoundedRectangle(cornerRadius: 24).fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 24)
                    .fill(Theme.card(scheme).opacity(0.88))
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.22), radius: 12, y: 8)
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
                        .shadow(color: Theme.hex(0x0b, 0x4f, 0x3a).opacity(0.35),
                                radius: 6, y: 4)
                        .matchedGeometryEffect(id: "tabIndicator", in: indicatorNS)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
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
    /// to 2pt so scrolling does not post a notification per frame
    /// into the root view (hide/show thresholds are 40/60pt).
    func barScrollTracking(tab: Int) -> some View {
        modifier(BarScrollTracking(tab: tab))
    }
}
struct BarScrollTracking: ViewModifier {
    let tab: Int
    @State private var lastY: CGFloat = -100
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top
            } action: { _, y in
                guard abs(y - lastY) >= 2 else { return }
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
