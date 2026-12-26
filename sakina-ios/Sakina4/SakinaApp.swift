import SwiftUI

@main
struct SakinaApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @AppStorage("language") private var language = ""
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("fontFamily") private var fontFamily = "default"
    @AppStorage("accentTheme") private var accentTheme = "emerald"
    @StateObject private var toasts = ToastCenter()
    @State private var tab = 0
    @State private var previousTab = 0
    @State private var activations = [0, 0, 0, 0, 0]
    @AppStorage("introSeenFor") private var introSeenFor = ""
    @State private var showIntro = true
    @State private var barHidden = false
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
            barScroll.lastY = 0
            if MotionPrefs.page {
                withAnimation(MotionPrefs.pageCurve) { tab = newTab }
            } else {
                tab = newTab
            }
            activations[newTab] += 1
        })
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                HomeView(tab: tabBinding).pageActivation(activations[0]).environment(\.pageIsActive, tab == 0)
                    .pageMorph(tab: tab, previousTab: previousTab, ownTab: 0)
                PrayerView().pageActivation(activations[1]).environment(\.pageIsActive, tab == 1)
                    .pageMorph(tab: tab, previousTab: previousTab, ownTab: 1)
                MushafView().pageActivation(activations[2]).environment(\.pageIsActive, tab == 2)
                    .pageMorph(tab: tab, previousTab: previousTab, ownTab: 2)
                AdhkarView().pageActivation(activations[3]).environment(\.pageIsActive, tab == 3)
                    .pageMorph(tab: tab, previousTab: previousTab, ownTab: 3)
                SettingsView().pageActivation(activations[4]).environment(\.pageIsActive, tab == 4)
                    .pageMorph(tab: tab, previousTab: previousTab, ownTab: 4)
            }
            .animation(MotionPrefs.page ? MotionPrefs.pageCurve : nil, value: tab)
        }
        .fontWeight(fontFamily == "heavy" ? .heavy : nil)
        .tint(Theme.emerald)
        .environmentObject(toasts)
        // Website bar: floating glass capsule, centre الرئيسية raised.
        .overlay(alignment: .bottom) {
            WebsiteTabBar(tab: tabBinding, visible: !barHidden)
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
                .offset(y: barHidden ? 120 : 0)
                .opacity(barHidden ? 0 : 1)
                .allowsHitTesting(!barHidden)
                .animation(MotionPrefs.scroll ? MotionPrefs.barCurve : nil, value: barHidden)
        }
        // ToastOverlay receives the center explicitly: overlay content is not a
        // descendant of the environmentObject modifier above, and reading a
        // missing @EnvironmentObject is a fatal error at launch.
        .overlay(alignment: .bottom) { ToastOverlay(toasts: toasts) }
        .overlay {
            if showIntro {
                IntroView {
                    if MotionPrefs.reduceAll { showIntro = false }
                    else { withAnimation(.easeOut(duration: 0.45)) { showIntro = false } }
                    activations[tab] += 1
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
            introSeenFor = "4.0"
        }
        .onReceive(NotificationCenter.default.publisher(for: .goToTab)) { note in
            if let target = note.userInfo?["tab"] as? Int { tabBinding.wrappedValue = target }
        }
        .onReceive(NotificationCenter.default.publisher(for: .barScrollOffset)) { note in
            // Website system: hide scrolling down past 150, show scrolling
            // up or near the top. Fed by onScrollGeometryChange on each
            // page's ScrollView — the old preference reporter sat inside
            // LazyVStacks, got recycled off-screen, and the bar reappeared.
            guard MotionPrefs.scroll, let info = note.userInfo,
                  let pageTab = info["tab"] as? Int, pageTab == tab,
                  let y = info["y"] as? CGFloat else { return }
            if y < 70 || y < barScroll.lastY - 4 { if barHidden { barHidden = false } }
            else if y > 150 && y > barScroll.lastY + 4 { if !barHidden { barHidden = true } }
            barScroll.lastY = y
        }
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        .id(L10n.lang)
    }
}

/// Last scroll offset held outside @State/@Published so per-frame scroll
/// updates never re-evaluate the root view; only the hide/show toggle does.
final class BarScrollTracker: ObservableObject {
    var lastY: CGFloat = 0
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
        Color.clear.frame(height: 0)
            .background(GeometryReader { geo in
                Color.clear.preference(
                    key: BarScrollKey.self,
                    value: [tab: -geo.frame(in: .named("barScroll\(tab)")).minY])
            })
    }
}

struct SpinningGear: View {
    @State private var angle: Double = 0
    var body: some View {
        Image(systemName: "gearshape")
            .font(.system(size: 21, weight: .regular))
            .rotationEffect(.degrees(angle))
            .onAppear {
                withAnimation(.linear(duration: 7).repeatForever(autoreverses: false)) {
                    angle = 360
                }
            }
    }
}

/// Per-icon motion for the selected bar tab (approved preview
/// «حركة أيقونات البار الحالي»): الرئيسية pulse + gold glow,
/// المواقيت clock sway, المصحف page-flip tilt, الأذكار tasbeeh
/// bounce, الإعدادات gear spin. Runs only while selected.
struct BarIconMotion: View {
    let tag: Int
    let symbol: String
    @State private var phase = false
    @State private var angle: Double = 0
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 21, weight: .regular))
            .scaleEffect(tag == 0 && phase ? 1.18 : 1)
            .shadow(color: tag == 0 && phase ? Theme.gold.opacity(0.9) : .clear,
                    radius: tag == 0 && phase ? 7 : 0)
            .rotationEffect(.degrees(
                tag == 4 ? angle
                : tag == 1 && phase ? 12
                : tag == 1 ? -12
                : tag == 3 && phase ? -10 : 0))
            .rotation3DEffect(.degrees(tag == 2 ? (phase ? 32 : -32) : 0),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .offset(y: tag == 3 && phase ? -3.5 : 0)
            .onAppear { start() }
    }
    private func start() {
        if tag == 4 {
            withAnimation(.linear(duration: 7).repeatForever(autoreverses: false)) {
                angle = 360
            }
        } else {
            let duration: Double = tag == 0 ? 0.9 : tag == 3 ? 0.55 : 1.1
            withAnimation(.easeInOut(duration: duration)
                .repeatForever(autoreverses: true)) { phase = true }
        }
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
        if selected && visible && MotionPrefs.icons {
            // Approved preview skyn-hrk-yqwnt-lbr-lhly: every selected
            // bar icon moves with its own motion, like the gear.
            BarIconMotion(tag: item.tag, symbol: item.symbol)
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


