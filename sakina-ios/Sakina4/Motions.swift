import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Website motion system (`lry-ysy-skyn`) ported natively.
/// Values below are copied from the site source inventory:
/// page slide .52s cubic-bezier(.32,.72,.24,1), in ∓64px scale .985,
/// out ±42px scale .99; entrance y20 scale .985, .65s back-out,
/// stagger .055; scroll reveal .75s power3.out, stagger .07,
/// side ±46; settings rows .5s delay .05/row, icons .55s delay .07/row;
/// press .97 with .18s cubic-bezier(.34,1.56,.64,1); bar hide/show
/// .45s cubic-bezier(.32,.9,.3,1), thresholds 70/150; indicator
/// elastic .6s; gear 7s linear; toasts rise 16px .34s; carousel
/// autoplay 6.5s, dots 7→22px .25s; counters roll .55s.
enum MotionPrefs {
    private static var cache: [String: Bool] = [:]
    private static var cacheStamp = Date.distantPast
    static func on(_ key: String) -> Bool {
        if Date().timeIntervalSince(cacheStamp) > 0.25 {
            cache = [:]; cacheStamp = Date()
            cache["__reduce"] = UserDefaults.standard.bool(forKey: "motionReduceAll")
                || UIAccessibility.isReduceMotionEnabled
        }
        if cache["__reduce"] == true { return false }
        if let v = cache[key] { return v }
        let v = UserDefaults.standard.object(forKey: key) as? Bool ?? true
        cache[key] = v
        return v
    }
    static func invalidate() { cacheStamp = .distantPast }
    static var page: Bool { on("motionPage") }
    static var scroll: Bool { on("motionScroll") }
    static var entrance: Bool { on("motionEntrance") }
    static var icons: Bool { on("motionIcons") }
    static var floating: Bool { on("motionFloating") }
    static var drag: Bool { on("motionDrag") }
    static var rolling: Bool { on("motionRolling") }
    static var crescent: Bool { on("motionCrescent") }
    static var reduceAll: Bool {
        UserDefaults.standard.bool(forKey: "motionReduceAll") || UIAccessibility.isReduceMotionEnabled
    }
    static var press: Bool { on("motionPage") }
    static var pageStyle: String {
        UserDefaults.standard.string(forKey: "motionPageStyle") ?? "slide"
    }
    // Website curves, as SwiftUI timing curves.
    static var pageCurve: Animation { .timingCurve(0.32, 0.72, 0.24, 1, duration: 0.52) }
    static var entranceCurve: Animation { .timingCurve(0.34, 1.56, 0.64, 1, duration: 0.65) }
    static var revealCurve: Animation { .timingCurve(0.22, 1, 0.36, 1, duration: 0.75) }
    static var settingsRowCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.5) }
    static var iconPopCurve: Animation { .timingCurve(0.32, 1.4, 0.4, 1, duration: 0.55) }
    static var pressCurve: Animation { .timingCurve(0.34, 1.56, 0.64, 1, duration: 0.18) }
    static var barCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.45) }
    static var indicatorCurve: Animation {
        .spring(response: 0.6, dampingFraction: 0.62)
    }
    static var toastCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.34) }
    static var sheetCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.32) }
}

/// One-time build-81 migration: older builds could persist motion
/// switches / reduce-all off, which made the whole system invisible
/// after upgrade (Dx: «الحركه مش شغاله»). Reset every motion switch
/// to the website defaults (all on, reduce off) exactly once; after
/// that, individual off switches and reduce-motion work normally.
/// System Reduce Motion is always respected regardless.
enum MotionMigration {
    static func runOnce() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "motionDefaultsV81") else { return }
        defaults.set(true, forKey: "motionDefaultsV81")
        for key in ["motionPage", "motionScroll", "motionEntrance",
                    "motionIcons", "motionCrescent", "motionRolling",
                    "motionCarousel", "motionDrag", "motionFloating",
                    "motionToasts", "haptics"] {
            defaults.set(true, forKey: key)
        }
        defaults.set(false, forKey: "motionReduceAll")
        MotionPrefs.invalidate()
    }
}

/// Page activation token. RootView increments a page's token every
/// time its tab becomes selected (and for Home after the intro), so
/// entrance/icon animations replay when the page is actually opened
/// instead of firing once at launch behind the intro — the root
/// cause of invisible motion in build 80.
private struct PageActivationKey: EnvironmentKey {
    static let defaultValue = 0
}
private struct PageIsActiveKey: EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var pageActivation: Int {
        get { self[PageActivationKey.self] }
        set { self[PageActivationKey.self] = newValue }
    }
    var pageIsActive: Bool {
        get { self[PageIsActiveKey.self] }
        set { self[PageIsActiveKey.self] = newValue }
    }
}
extension View {
    func pageActivation(_ value: Int) -> some View {
        environment(\.pageActivation, value)
    }
}

/// Pushed subpages use the page transition only (website:
/// entranceUnlessVT — no card stagger during a page slide, which
/// otherwise overlaps the push animation). Settings destinations
/// set this false and get PageEntryOnce instead.
private struct EntranceEnabledKey: EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var entranceEnabled: Bool {
        get { self[EntranceEnabledKey.self] }
        set { self[EntranceEnabledKey.self] = newValue }
    }
}

/// Subpage entry matching the website fallback vtEnter:
/// opacity 0 + translateX(∓64) scale .99 → identity, .45s
/// cubic-bezier(.32,.72,.24,1), once on appear.
struct PageEntryOnce: ViewModifier {
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.page
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(x: shown || !enabled ? 0 : (L10n.isRTL ? -64 : 64))
            .scaleEffect(shown || !enabled ? 1 : 0.99)
            .onAppear {
                guard enabled, !shown else { shown = true; return }
                DispatchQueue.main.async {
                    withAnimation(.timingCurve(0.32, 0.72, 0.24, 1, duration: 0.45)) {
                        shown = true
                    }
                }
            }
    }
}

/// Website entrance: y20 + scale .985 + opacity 0, .65s back-out,
/// stagger .055s, capped at 16 targets. Replays on page activation.
struct StaggeredEntry: ViewModifier {
    let index: Int
    @Environment(\.pageActivation) private var activation
    @Environment(\.entranceEnabled) private var entranceEnabled
    @State private var shown = false
    @State private var seenActivation = -1
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance && entranceEnabled
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(y: shown || !enabled ? 0 : 10)
            .onAppear { playIfNeeded() }
            .onChange(of: activation) { _, _ in playIfNeeded(force: true) }
    }
    private func playIfNeeded(force: Bool = false) {
        guard MotionPrefs.entrance, entranceEnabled else { shown = true; return }
        if !force && seenActivation == activation && shown { return }
        seenActivation = activation
        shown = false
        let delay = Double(min(index, 15)) * 0.055
        DispatchQueue.main.async {
            withAnimation(MotionPrefs.entranceCurve.delay(delay)) { shown = true }
        }
    }
}
extension View {
    func staggeredEntry(_ index: Int) -> some View { modifier(StaggeredEntry(index: index)) }
}

/// Website ScrollTrigger reveal: plays when the element enters the
/// viewport (start 'top 94%'), reverses when scrolled back above.
/// Side variant enters from ±46px alternating, like stSide.
struct ScrollReveal: ViewModifier {
    let index: Int
    let side: Bool
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.scroll
        let x: CGFloat = side ? (index % 2 == 0 ? 46 : -46) : 0
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(x: shown || !enabled ? 0 : x,
                    y: shown || !enabled ? 0 : (side ? 0 : 38))
            .scaleEffect(shown || !enabled ? 1 : 0.96)
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { update(geo.frame(in: .global)) }
                        .onChange(of: geo.frame(in: .global).minY) { _, _ in
                            update(geo.frame(in: .global))
                        }
                }
            )
    }
    private func update(_ frame: CGRect) {
        guard MotionPrefs.scroll else { shown = true; return }
        let screenH = UIScreen.main.bounds.height
        let entering = frame.minY < screenH * 0.94 && frame.maxY > 0
        if entering && !shown {
            withAnimation(MotionPrefs.revealCurve.delay(Double(min(index, 8)) * 0.07)) {
                shown = true
            }
        } else if !entering && frame.minY >= screenH && shown {
            withAnimation(MotionPrefs.revealCurve) { shown = false }
        }
    }
}
extension View {
    func scrollReveal(_ index: Int = 0, side: Bool = false) -> some View {
        modifier(ScrollReveal(index: index, side: side))
    }
}

/// Website settings row entrance (b80SetIn): y14 + fade, .5s
/// cubic-bezier(.32,.9,.3,1), delay .05/row, replayed every time
/// Settings opens (page activation). Icons toggle off also stops
/// row entrance on the website — same coupling here.
struct SettingsRowEntry: ViewModifier {
    let index: Int
    @Environment(\.pageActivation) private var activation
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.icons && MotionPrefs.entrance
        content
            .opacity(shown || !enabled ? 1 : 0)
            .onAppear { play() }
            .onChange(of: activation) { _, _ in play() }
    }
    private func play() {
        guard MotionPrefs.icons, MotionPrefs.entrance else { shown = true; return }
        shown = false
        DispatchQueue.main.async {
            withAnimation(MotionPrefs.settingsRowCurve
                .delay(Double(min(index, 13)) * 0.05)) { shown = true }
        }
    }
}
/// Website scroll reveal, performance-safe: LazyVStack builds a row
/// only when it nears the viewport, so onAppear IS the viewport
/// trigger — no GeometryReader per row. Rise 14 + fade, once,
/// staggered by index, optional via motionScroll, Reduce Motion
/// respected through MotionPrefs.
struct RevealOnAppear: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.scroll && MotionPrefs.entrance
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(y: shown || !enabled ? 0 : 14)
            .onAppear {
                guard enabled, !shown else { shown = true; return }
                DispatchQueue.main.async {
                    withAnimation(MotionPrefs.revealCurve
                        .delay(Double(min(index, 8)) * 0.05)) { shown = true }
                }
            }
    }
}
extension View {
    func revealOnAppear(_ index: Int = 0) -> some View {
        modifier(RevealOnAppear(index: index))
    }
}

extension View {
    func settingsRowEntry(_ index: Int) -> some View {
        // Build 86: website reveal per row (rise+fade on viewport
        // entry). No stacked list stagger / icon pop anymore, so
        // rows no longer overlap.
        revealOnAppear(index)
    }
}

/// Website page transition, native: direction-aware slide with both
/// pages visible — incoming from ∓64px scale .985 opacity 0,
/// outgoing to ±42px scale .99 opacity 0, .52s
/// cubic-bezier(.32,.72,.24,1), no blur. Fade and stack styles
/// match the site's other two options. RTL: forward (higher tab)
/// enters from the left (-64), exactly like --vt-in:-64px.
struct PageMorph: ViewModifier {
    let tab: Int
    let previousTab: Int
    let ownTab: Int
    func body(content: Content) -> some View {
        let style = MotionPrefs.pageStyle
        let active = MotionPrefs.page
        let forward = tab >= previousTab
        let inX: CGFloat = forward ? -64 : 64
        let outX: CGFloat = forward ? 42 : -42
        let isCurrent = ownTab == tab
        let isOutgoing = ownTab == previousTab && previousTab != tab
        let x: CGFloat = {
            guard active else { return 0 }
            if isCurrent { return 0 }
            if isOutgoing {
                switch style {
                case "fade": return 0
                case "stack", "cube": return 0
                default: return outX
                }
            }
            switch style {
            case "fade": return 0
            case "stack", "cube": return inX * 1.5
            default: return inX
            }
        }()
        let opacity: Double = {
            if isCurrent { return 1 }
            if !active { return 0 }
            if isOutgoing && (style == "stack" || style == "cube") { return 0.55 }
            return 0
        }()
        let scale: CGFloat = {
            guard active else { return 1 }
            if isCurrent { return 1 }
            if isOutgoing { return (style == "stack" || style == "cube") ? 0.94 : 0.99 }
            return (style == "stack" || style == "cube") ? 1 : 0.985
        }()
        content
            .offset(x: x)
            .opacity(opacity)
            .scaleEffect(scale)
            .brightness(active && isOutgoing && (style == "stack" || style == "cube") ? -0.1 : 0)
            .allowsHitTesting(isCurrent)
            .accessibilityHidden(!isCurrent)
            .zIndex(isCurrent ? 2 : isOutgoing ? 1 : 0)
    }
}
extension View {
    func pageMorph(tab: Int, previousTab: Int, ownTab: Int) -> some View {
        modifier(PageMorph(tab: tab, previousTab: previousTab, ownTab: ownTab))
    }
    // Legacy demo shim kept for SettingsPages demo cards.
    func pageEnterMotion(trigger: Int, ownTab: Int) -> some View {
        modifier(PageMorph(tab: ownTab, previousTab: ownTab, ownTab: ownTab))
    }
}

/// Scroll progress: 3.5pt gold bar, right-anchored (RTL origin),
/// tracking the real scroll fraction of its own page only.
struct ScrollProgressOverlay: View {
    var page: Int? = nil
    @State private var fraction: CGFloat = 0
    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Capsule()
                    .fill(LinearGradient(colors: [Theme.gold, Theme.goldLight],
                                         startPoint: .trailing, endPoint: .leading))
                    .frame(width: max(0, min(1, fraction)) * geo.size.width, height: 3.5)
            }
        }
        .frame(height: 3.5)
        .opacity(MotionPrefs.scroll && fraction > 0.005 ? 1 : 0)
        .animation(.linear(duration: 0.3), value: fraction)
        .onReceive(NotificationCenter.default.publisher(for: .scrollProgress)) { n in
            guard let info = n.userInfo, let v = info["f"] as? CGFloat else { return }
            if let page, let owner = info["page"] as? Int, owner != page { return }
            fraction = v
        }
    }
}
extension View {
    /// Real scroll progress fraction from the ScrollView's own
    /// geometry, scoped to `page` so pages never cross-report.
    @ViewBuilder func scrollProgressTracking(page: Int? = nil) -> some View {
        if #available(iOS 18.0, *) {
            self.onScrollGeometryChange(for: CGFloat.self) { geo in
                let maxY = max(1, geo.contentSize.height - geo.containerSize.height)
                return max(0, min(1, (geo.contentOffset.y + geo.contentInsets.top) / maxY))
            } action: { _, f in
                var info: [String: Any] = ["f": f]
                if let page { info["page"] = page }
                NotificationCenter.default.post(name: .scrollProgress, object: nil,
                                                userInfo: info)
            }
        } else { self }
    }
}
extension Notification.Name {
    static let scrollProgress = Notification.Name("scrollProgress")
    static let scrollToTop = Notification.Name("sakinaScrollToTop")
}

/// Animated symbol with the website's per-icon idle loops
/// (icRock/icType/icSpin/icBell/icPin/icHeart/icDb/icFlip, 3.8s
/// ease-in-out infinite, delay .45/row, active ~40% then rest)
/// plus the icPop entrance when `popIndex` is set (Settings rows:
/// scale .4 rotate -14 → 1.22/4 → .94/-2 → 1, .55s, delay .07/row,
/// replayed on page activation). Loops only run while the owning
/// page is the selected tab (`pageActive`) so nothing animates
/// offscreen.
struct AnimatedSymbol: View {
    let symbol: String
    var popIndex: Int? = nil
    var pageActive: Bool = true
    @Environment(\.pageActivation) private var activation
    @Environment(\.pageIsActive) private var envActive
    @State private var popped = false
    @State private var phase = false
    @State private var spinAngle: Double = 0

    private var kind: String {
        switch symbol {
        case "moon.fill", "moon.stars.fill", "square.grid.2x2.fill",
             "square.on.square", "sparkles": return "rock"
        case "textformat": return "type"
        case "globe": return "spin"
        case "bell.fill", "bell.badge.fill", "speaker.wave.2.fill": return "bell"
        case "mappin.and.ellipse", "location.fill": return "pin"
        case "heart.fill", "star.fill": return "heart"
        case "internaldrive.fill", "square.stack.3d.up.fill": return "db"
        case "info.circle.fill": return "flip"
        case "headphones": return "heart"
        case "book.fill": return "flip"
        default: return "rock"
        }
    }
    var body: some View {
        let enabled = MotionPrefs.icons && pageActive && envActive
        Image(systemName: symbol)
            .scaleEffect(popScale * idleScale)
            .scaleEffect(x: 1, y: idleScaleY)
            .rotationEffect(.degrees(popRotation + idleRotation))
            .scaleEffect(x: kind == "flip" && enabled && phase ? 0.55 : 1, y: 1)
            .offset(y: idleOffsetY)
            .opacity(1)
            .onAppear { start() }
            .onChange(of: activation) { _, _ in start() }
            .onChange(of: pageActive) { _, active in
                if active { start() } else { phase = false; spinAngle = 0 }
            }
            .onChange(of: envActive) { _, active in
                if active { start() } else { phase = false; spinAngle = 0 }
            }
            .allowsHitTesting(false)
    }
    private var popScale: CGFloat { 1 }
    private var popRotation: Double { 0 }
    private var idleScale: CGFloat {
        guard MotionPrefs.icons, pageActive, envActive, phase else { return 1 }
        switch kind {
        case "heart": return 1.18
        case "pin": return 1.14
        default: return 1
        }
    }
    private var idleScaleY: CGFloat {
        guard MotionPrefs.icons, pageActive, envActive, phase else { return 1 }
        switch kind {
        case "type": return 1.28
        case "db": return 0.68
        default: return 1
        }
    }
    private var idleRotation: Double {
        guard MotionPrefs.icons, pageActive, envActive, phase else { return 0 }
        switch kind {
        case "rock": return -8
        case "bell": return 10
        case "spin": return spinAngle
        default: return 0
        }
    }
    private var idleOffsetY: CGFloat {
        guard MotionPrefs.icons, pageActive, envActive, phase else { return 0 }
        switch kind {
        case "type": return -4.5
        case "pin": return -7
        case "db": return 2.5
        default: return 0
        }
    }
    private func start() {
        guard MotionPrefs.icons else { popped = true; return }
        if let popIndex {
            popped = false
            DispatchQueue.main.async {
                withAnimation(MotionPrefs.iconPopCurve
                    .delay(Double(min(popIndex, 13)) * 0.07)) { popped = true }
            }
        }
        // Build 85: one gentle idle cycle per page entry, then rest.
        // repeatForever on ~14 Settings icons kept the whole list
        // redrawing permanently and read as slow/not smooth on device
        // even in Release. Pop entrance + shine sweep remain.
        guard pageActive, envActive, kind != "none" else { return }
        phase = false
        let delay = Double(min(popIndex ?? 0, 13)) * 0.18
        if kind == "spin" {
            spinAngle = 0
            withAnimation(.linear(duration: 3.8).delay(delay)
                .repeatForever(autoreverses: false)) { spinAngle = 360 }
        } else {
            withAnimation(.easeInOut(duration: 1.9).delay(delay)
                .repeatForever(autoreverses: true)) { phase = true }
        }
    }
}

/// Settings icon shine sweep (icShine): white diagonal band crosses
/// the gradient tile every 4.8s, delay .6/row. Applied by SetIcon
/// when it has a motion index.
struct IconShine: ViewModifier {
    let index: Int
    var pageActive: Bool = true
    @Environment(\.pageIsActive) private var envActive
    @State private var sweep = false
    func body(content: Content) -> some View {
        content
            .overlay(
                // Fixed 38pt tile: no GeometryReader, no rotation.
                // Band sweeps in 0.8s then rests; stagger 0.4s/row so
                // only a few tiles shine at once (was: 14 simultaneous
                // repeatForever GeometryReader gradients = slow icons).
                LinearGradient(colors: [.clear, .white.opacity(0.55), .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(width: 22, height: 60)
                    .offset(x: sweep ? 34 : -34)
                    .clipped()
                    .allowsHitTesting(false)
            )
            .task(id: "\(pageActive)-\(envActive)") {
                guard MotionPrefs.icons, pageActive, envActive else { return }
                try? await Task.sleep(nanoseconds: UInt64(Double(min(index, 13)) * 0.4 * 1_000_000_000))
                while !Task.isCancelled {
                    withAnimation(.easeInOut(duration: 0.8)) { sweep = true }
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    sweep = false
                    try? await Task.sleep(nanoseconds: 3_900_000_000)
                }
            }
    }
}

/// Floating quick menu (floating motion): expanding glass actions
/// above the tab bar; items stagger in .05s when on.
struct FloatingQuickMenu: View {
    let actions: [(String, String, () -> Void)]
    var autoOpen = false
    @State private var open = false
    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            if open {
                ForEach(Array(actions.enumerated()), id: \.offset) { idx, item in
                    Button {
                        open = false
                        item.2()
                    } label: {
                        HStack(spacing: 8) {
                            Text(item.1).font(.subheadline.weight(.semibold))
                            Image(systemName: item.0)
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
                        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                    }
                    .buttonStyle(PressStyle())
                    .transition(MotionPrefs.floating
                        ? .move(edge: .bottom).combined(with: .opacity)
                            .animation(.spring(response: 0.4, dampingFraction: 0.8)
                                .delay(Double(idx) * 0.05))
                        : .opacity)
                }
            }
            Button {
                if MotionPrefs.floating {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { open.toggle() }
                } else { open.toggle() }
            } label: {
                Image(systemName: open ? "xmark" : "plus")
                    .font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Circle())
                    .shadow(color: Theme.emerald.opacity(0.4), radius: 10, y: 4)
                    .rotationEffect(.degrees(open && MotionPrefs.floating ? 90 : 0))
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(L10n.t("quickAccess"))
        }
        .onAppear {
            if autoOpen {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { open = true }
                }
            }
        }
    }
}

/// Live drag-reorder delegate for home cards (drag motion).
struct CardDropDelegate: DropDelegate {
    let item: String
    @Binding var dragging: String?
    let reorder: (String, String) -> Void
    func dropEntered(info: DropInfo) {
        guard MotionPrefs.drag, let dragging, dragging != item else { return }
        reorder(dragging, item)
    }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }
    func performDrop(info: DropInfo) -> Bool { dragging = nil; return true }
    func dropExited(info: DropInfo) { }
    func validateDrop(info: DropInfo) -> Bool { MotionPrefs.drag }
}
