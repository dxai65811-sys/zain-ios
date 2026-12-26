import SwiftUI

@main
struct SakinaApp: App {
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
            if MotionPrefs.page {
                withAnimation(MotionPrefs.pageCurve) { tab = newTab }
            } else {
                tab = newTab
            }
            activationSeq += 1; activations[newTab] = activationSeq
            // Tooltip only when motion is on; token so a rapid second
            // tap is not hidden early by the first tap's timer.
            if MotionPrefs.page {
                barTipToken += 1
                let token = barTipToken
                withAnimation(MotionPrefs.barCurve) { barTip = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                    if barTipToken == token {
                        withAnimation(MotionPrefs.barCurve) { barTip = false }
                    }
                }
            } else { barTip = false }
        })
    }

    /// Page transition in the chosen style (slide/fade/stack/cube).
    /// Before build 88 the root always slid, so the fade/stack/cube
    /// choices in Settings changed nothing on tab switches.
    private var pageTransition: AnyTransition {
        guard MotionPrefs.page else { return .identity }
        let forward = tab >= previousTab
        // RTL: forward enters from the left; LTR mirrors it.
        let dir: CGFloat = L10n.isRTL ? 1 : -1
        let inX: CGFloat = (forward ? -64 : 64) * dir
        let outX: CGFloat = (forward ? 42 : -42) * dir
        switch MotionPrefs.pageStyle {
        case "fade":
            return .opacity
        case "stack":
            return .asymmetric(
                insertion: .opacity.combined(with: .offset(x: inX * 1.5)),
                removal: .opacity.combined(with: .scale(scale: 0.94)))
        case "cube":
            return .asymmetric(
                insertion: .modifier(
                    active: PageCubeModifier(angle: forward ? 52 : -52,
                                             anchor: forward ? .leading : .trailing),
                    identity: PageCubeModifier(angle: 0,
                                               anchor: forward ? .leading : .trailing)),
                removal: .modifier(
                    active: PageCubeModifier(angle: forward ? -52 : 52,
                                             anchor: forward ? .trailing : .leading),
                    identity: PageCubeModifier(angle: 0,
                                               anchor: forward ? .trailing : .leading)))
        default:
            return .asymmetric(
                insertion: .opacity.combined(with: .offset(x: inX))
                    .combined(with: .scale(scale: 0.985)),
                removal: .opacity.combined(with: .offset(x: outX))
                    .combined(with: .scale(scale: 0.99)))
        }
    }

    var body: some View {
        // Build 85: only the selected page exists. Builds <=84 kept all
        // five pages alive in a ZStack (opacity 0) — every page's
        // TimelineViews, repeatForever icon loops and scroll trackers
        // ran permanently, and pushing the widget section stacked its
        // heavy stage on top of all of them. That load persisted in
        // Release (84), so the pages themselves are now unmounted.
        ZStack {
            Group {
            switch tab {
            case 1: PrayerView()
            case 2: MushafView()
            case 3: AdhkarView()
            case 4: SettingsView()
            default: HomeView(tab: tabBinding)
            }
            }
        }
        .pageActivation(activations[tab])
        .environment(\.pageIsActive, !showIntro)
        .id(tab)
        .transition(pageTransition)
        // One animation only (in tabBinding): the extra
        // .animation(value: tab) stacked a second curve (audit #4).
        .fontWeight(fontFamily == "heavy" ? .heavy : nil)
        .fontDesign(AppFont.design)
        .tint(Theme.emerald)
        .environmentObject(toasts)
        // Website bar: floating glass capsule, centre الرئيسية raised.
        .overlay(alignment: .bottom) {
            VStack(spacing: 8) {
                if barTip && !barHidden {
                    // Tooltip sits above the selected tab, not centre.
                    GeometryReader { geo in
                        let slot = (geo.size.width - 12) / 5
                        let order = L10n.isRTL ? (4 - tab) : tab
                        Text([L10n.t("homeTab"), L10n.t("prayerTimes"), L10n.t("mushaf"), L10n.t("adhkar"), L10n.t("settings")][tab])
                            .font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Theme.emerald).clipShape(Capsule())
                            .fixedSize()
                            .position(x: 6 + slot * (CGFloat(order) + 0.5), y: 14)
                    }
                    .frame(height: 28)
                    .transition(.opacity.combined(with: .offset(y: 6)))
                }
                WebsiteTabBar(tab: tabBinding, visible: !barHidden, motionActive: !showIntro)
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
                    if MotionPrefs.reduceAll { showIntro = false }
                    else { withAnimation(.easeOut(duration: 0.45)) { showIntro = false } }
                    activationSeq += 1; activations[tab] = activationSeq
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
    @State private var wave: Double = 0
    @State private var angle: Double = 0
    private var active: Bool { visible && iconsOn && !reduceAll && !systemReduce }
    // Sine wave from neutral: icons no longer start tilted, and the
    // loop is a cancellable task that stops when the bar hides, the
    // switch goes off, or Reduce Motion is on (audit 88 #5).
    private var s: Double { wave }
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 21, weight: .regular))
            .scaleEffect(tag == 0 ? 1 + 0.16 * s : 1)
            .shadow(color: tag == 0 ? Theme.gold.opacity(0.75 * max(0, s)) : .clear,
                    radius: tag == 0 ? 6 * max(0, s) : 0)
            .rotationEffect(.degrees(
                tag == 4 ? angle
                : tag == 1 ? 8 * s
                : tag == 3 ? -7 * s : 0))
            .rotation3DEffect(.degrees(tag == 2 ? 24 * s : 0),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .offset(y: tag == 3 ? -3 * s : 0)
            .task(id: "\(active)-\(iconsOn)-\(reduceAll)-\(systemReduce)") { await loop() }
    }
    private func loop() async {
        guard active else {
            withAnimation(.easeOut(duration: 0.25)) { wave = 0; angle = 0 }
            return
        }
        // One cycle, then rest, then repeat; signed wave so sway
        // goes both ways; gear resets to zero at rest (#11).
        while !Task.isCancelled {
            await MotionPrefs.waitWhileSheetPresented()
            if Task.isCancelled { break }
            if tag == 4 {
                withAnimation(.linear(duration: 7)) { angle = 360 }
                for _ in 0..<14 {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if Task.isCancelled || MotionPrefs.sheetPresented { break }
                }
                angle = 0
            } else {
                let duration: Double = tag == 0 ? 0.9 : tag == 3 ? 0.55 : 1.1
                withAnimation(.easeInOut(duration: duration)) { wave = 1 }
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: duration * 2)) { wave = -1 }
                try? await Task.sleep(nanoseconds: UInt64(duration * 2 * 1_000_000_000))
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: duration)) { wave = 0 }
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            }
            // Rest between cycles — the icon is not in perpetual motion.
            try? await Task.sleep(nanoseconds: 1_600_000_000)
        }
        withAnimation(.easeOut(duration: 0.25)) { wave = 0; angle = 0 }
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
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.22), radius: 17, y: 14)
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
                .font(.system(size: 21, weight: .regular))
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
                Text(item.title).font(.system(size: 11.5, weight: .semibold))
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
                                radius: 10, y: 8)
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
    /// hide/show system. Attach to the ScrollView itself.
    @ViewBuilder func barScrollTracking(tab: Int) -> some View {
        if #available(iOS 18.0, *) {
            self.onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top
            } action: { _, y in
                NotificationCenter.default.post(
                    name: .barScrollOffset, object: nil,
                    userInfo: ["tab": tab, "y": y])
            }
        } else {
            self
        }
    }
}



/// Cube page transition face: rotates around the shared vertical
/// edge with perspective, fading as it turns away.
struct PageCubeModifier: ViewModifier {
    let angle: Double
    let anchor: UnitPoint
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0),
                              anchor: anchor, perspective: 0.55)
            .opacity(1 - min(1, abs(angle) / 52) * 0.65)
    }
}
