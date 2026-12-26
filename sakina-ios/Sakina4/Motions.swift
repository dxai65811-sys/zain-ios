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
    /// Build 89: system Reduce Motion is authoritative alongside the
    /// app switch, and there is no cache — a cached value made switch
    /// changes lag and hid the system setting entirely (audit 88 #1).
    static func on(_ key: String) -> Bool {
        if UIAccessibility.isReduceMotionEnabled { return false }
        if UserDefaults.standard.bool(forKey: "motionReduceAll") { return false }
        return UserDefaults.standard.object(forKey: key) as? Bool ?? true
    }
    static func invalidate() { }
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
    static var press: Bool { on("motionPress") }
    static var carousel: Bool { on("motionCarousel") }
    static var toasts: Bool { on("motionToasts") }
    static var audio: Bool { on("motionAudio") }
    static var reveal: Bool { on("motionReveal") }
    static var barHide: Bool { on("motionBarHide") }
    /// Animation for a switch, nil when that switch (or Reduce
    /// Motion, app or system) is off — every direct .animation in
    /// the app routes through here (build 90, audit 89 #1/#2/#8).
    static func anim(_ key: String, _ animation: Animation) -> Animation? {
        on(key) ? animation : nil
    }
    static func perform(_ key: String, _ animation: Animation,
                        _ body: () -> Void) {
        if on(key) { withAnimation(animation, body) } else { body() }
    }
    /// True while any sheet/full-screen cover is presented, so
    /// loops under it pause instead of animating unseen (#7).
    static var sheetPresented: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .contains { $0.rootViewController?.presentedViewController != nil }
    }
    static func waitWhileSheetPresented() async {
        while sheetPresented && !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 400_000_000)
        }
    }
    static var pageStyle: String {
        UserDefaults.standard.string(forKey: "motionPageStyle") ?? "slide"
    }
    // Website curves, as SwiftUI timing curves.
    static var pageCurve: Animation { .timingCurve(0.32, 0.72, 0.24, 1, duration: 0.52) }
    static var entranceCurve: Animation { .timingCurve(0.22, 1.0, 0.36, 1, duration: 0.55) }
    static var revealCurve: Animation { .timingCurve(0.22, 1, 0.36, 1, duration: 0.75) }
    static var settingsRowCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.5) }
    static var iconPopCurve: Animation { .timingCurve(0.32, 1.4, 0.4, 1, duration: 0.55) }
    static var pressCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.18) }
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
                    "motionCarousel", "motionDrag", "motionFloating", "motionPress",
                    "motionToasts", "motionAudio", "motionReveal",
                    "motionBarHide", "haptics"] {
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
/// opacity 0 + scale .99 → identity, .45s (no x offset: the
/// system push already slides; a second slide overlapped cards)
/// cubic-bezier(.32,.72,.24,1), once on appear.
struct PageEntryOnce: ViewModifier {
    // Build 89: identity. The system push already slides the page;
    // the extra whole-page fade/scale stacked a second motion on it
    // (audit 88: subpages had 3 motions at once).
    func body(content: Content) -> some View { content }
}

/// Website entrance: y20 + scale .985 + opacity 0, .65s back-out,
/// stagger .055s, capped at 16 targets. Replays on page activation.
struct StaggeredEntry: ViewModifier {
    let index: Int
    var replay: Int? = nil
    @Environment(\.pageActivation) private var activation
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.entranceEnabled) private var entranceEnabled
    @State private var shown = false
    @State private var seenActivation = -1
    @State private var lastPlayAt = Date.distantPast
    private static var stampActivation = -1
    private static var stamp = Date.distantPast
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance && (entranceEnabled || replay != nil)
        content
            // Partially visible during the page slide, then settles:
            // entrance no longer stacks a full second motion on the
            // transition, and the page never slides in blank (#10).
            .opacity(shown || !enabled ? 1 : 0.15)
            .offset(y: shown || !enabled ? 0 : 8)
            .scaleEffect(shown || !enabled ? 1 : 0.995)
            .onAppear { playIfNeeded() }
            .onChange(of: activation) { _, _ in playIfNeeded(force: true) }
            .onChange(of: envActive) { _, active in
                if active { playIfNeeded(force: true) }
            }
            .onChange(of: replay) { _, _ in
                Self.stamp = Date(); playIfNeeded(force: true)
            }
    }
    private func playIfNeeded(force: Bool = false) {
        guard MotionPrefs.entrance, entranceEnabled || replay != nil else { shown = true; return }
        // Home must not play behind the intro (#10).
        guard envActive else { shown = false; return }
        if Self.stampActivation != activation {
            Self.stampActivation = activation; Self.stamp = Date()
        }
        let elapsed = Date().timeIntervalSince(Self.stamp)
        // A card first built while scrolling (long after the page
        // opened) appears at once — it must not sit blank waiting
        // out an entrance delay (audit 88 #3).
        if elapsed > 0.9 { shown = true; return }
        if !force && seenActivation == activation && shown { return }
        // Activation + pageIsActive both fire after the intro:
        // one play, not a double restart (#10).
        if seenActivation == activation,
           Date().timeIntervalSince(lastPlayAt) < 0.2 { return }
        seenActivation = activation
        lastPlayAt = Date()
        shown = false
        // Short stagger only; the page transition itself carries the
        // movement, cards no longer wait .38s invisible (audit #4).
        let delay = max(0, 0.52 + Double(min(index, 8)) * 0.045 - elapsed)
        DispatchQueue.main.async {
            withAnimation(MotionPrefs.entranceCurve.delay(delay)) { shown = true }
        }
    }
}
extension View {
    func staggeredEntry(_ index: Int, replay: Int? = nil) -> some View {
        modifier(StaggeredEntry(index: index, replay: replay))
    }
}

/// Website ScrollTrigger reveal: plays when the element enters the
/// viewport (start 'top 94%'), reverses when scrolled back above.
/// Side variant enters from ±46px alternating, like stSide.
struct ScrollReveal: ViewModifier {
    let index: Int
    let side: Bool
    @Environment(\.entranceEnabled) private var entranceEnabled
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var shown = false
    func body(content: Content) -> some View {
        // Pushed subpages (entranceEnabled=false) get the system
        // push only — reveal must not stack on it (audit 88 #7).
        let enabled = MotionPrefs.reveal
        let dir: CGFloat = layoutDirection == .rightToLeft ? 1 : -1
        let x: CGFloat = side ? (index % 2 == 0 ? 46 : -46) * dir : 0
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
        guard MotionPrefs.reveal else { shown = true; return }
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
    // When this activation's entry began, so lazy rows built later
    // (scrolled into view) don't sit blank for their stagger delay.
    private static var stampActivation = -1
    private static var stamp = Date.distantPast
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(y: shown || !enabled ? 0 : 14)
            .onAppear { play() }
            .onChange(of: activation) { _, _ in play() }
    }
    private func play() {
        guard MotionPrefs.entrance else { shown = true; return }
        if Self.stampActivation != activation {
            Self.stampActivation = activation; Self.stamp = Date()
        }
        let elapsed = Date().timeIntervalSince(Self.stamp)
        if elapsed > 1.2 { shown = true; return }
        shown = false
        let delay = max(0, Double(min(index, 10)) * 0.04 - elapsed)
        DispatchQueue.main.async {
            withAnimation(MotionPrefs.settingsRowCurve.delay(delay)) { shown = true }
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
        let enabled = MotionPrefs.reveal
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
        // Website b80SetIn per row: rise 14 + fade, .05s/row in
        // visual order, replayed on Settings activation. (Build 86
        // swapped in revealOnAppear, losing the row order/replay.)
        modifier(SettingsRowEntry(index: index))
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
        .animation(MotionPrefs.scroll ? .linear(duration: 0.3) : nil, value: fraction)
        .onReceive(NotificationCenter.default.publisher(for: .scrollProgress)) { n in
            guard let info = n.userInfo, let v = info["f"] as? CGFloat else { return }
            // A page-scoped bar accepts only its own page's reports;
            // unscoped subpage reports used to move it (audit 88).
            if let page {
                guard let owner = info["page"] as? Int, owner == page else { return }
            } else if info["page"] != nil { return }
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
/// iOS 17 scroll reporter (build 90, audit 89 #3): attached to the
/// scroll CONTENT container, whose background geometry is never
/// recycled like a LazyVStack row was — bar hide/show and the gold
/// progress bar both work on iOS 17. No-op on iOS 18+, where
/// onScrollGeometryChange feeds the same notifications.
struct ScrollReporter17: ViewModifier {
    var tab: Int? = nil
    var page: Int? = nil
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
        } else {
            content.background(
                GeometryReader { geo in
                    Color.clear
                        .onChange(of: geo.frame(in: .global).minY) { _, minY in
                            report(offset: -minY, height: geo.size.height)
                        }
                        .onAppear {
                            report(offset: -geo.frame(in: .global).minY,
                                   height: geo.size.height)
                        }
                }
            )
        }
    }
    private func report(offset: CGFloat, height: CGFloat) {
        let y = max(0, offset)
        if let tab {
            NotificationCenter.default.post(
                name: .barScrollOffset, object: nil,
                userInfo: ["tab": tab, "y": y])
        }
        let maxY = max(1, height - UIScreen.main.bounds.height)
        var info: [String: Any] = ["f": max(0, min(1, y / maxY))]
        if let page { info["page"] = page }
        NotificationCenter.default.post(name: .scrollProgress,
                                        object: nil, userInfo: info)
    }
}
extension View {
    func scrollReporter17(tab: Int? = nil, page: Int? = nil) -> some View {
        modifier(ScrollReporter17(tab: tab, page: page))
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
    var popReplay: Int? = nil
    var pageActive: Bool = true
    @Environment(\.pageActivation) private var activation
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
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
    private var enabled: Bool {
        iconsOn && !reduceAll && !systemReduce && pageActive && envActive
    }
    var body: some View {
        Image(systemName: symbol)
            .scaleEffect(popScale * idleScale)
            .scaleEffect(x: kind == "flip" && enabled && phase ? 0.72 : 1,
                         y: idleScaleY)
            .rotationEffect(.degrees(popRotation + idleRotation))
            .offset(y: idleOffsetY)
            .onAppear { playPop() }
            .onChange(of: activation) { _, _ in playPop() }
            .onChange(of: popReplay) { _, _ in
                Self.popStamp = Date(); playPop()
            }
            .onChange(of: envActive) { _, active in
                if !active {
                    withAnimation(.easeOut(duration: 0.25)) { phase = false }
                }
            }
            // Idle loop as a cancellable task: it stops the moment
            // the page is covered by a subpage/sheet, the tab is
            // left, or the icons switch goes off — repeatForever
            // kept animating under pushed pages.
            .task(id: "\(activation)-\(enabled)-\(systemReduce)") { await idleLoop() }
            .allowsHitTesting(false)
    }
    /// icPop entrance: scale .4 rotate -14 → overshoot → 1,
    /// .55s back-out, delay .07/row after the page transition.
    private var popScale: CGFloat {
        guard popIndex != nil, iconsOn, MotionPrefs.icons else { return 1 }
        return popped ? 1 : 0.4
    }
    private var popRotation: Double {
        guard popIndex != nil, iconsOn, MotionPrefs.icons else { return 0 }
        return popped ? 0 : -14
    }
    private static var popStampActivation = -1
    private static var popStamp = Date.distantPast
    private func playPop() {
        guard let popIndex, MotionPrefs.icons, envActive else {
            popped = true; return
        }
        if Self.popStampActivation != activation {
            Self.popStampActivation = activation; Self.popStamp = Date()
        }
        let elapsed = Date().timeIntervalSince(Self.popStamp)
        if elapsed > 1.4 { popped = true; return }
        popped = false
        let delay = max(0, Double(min(popIndex, 10)) * 0.04 - elapsed)
        DispatchQueue.main.async {
            withAnimation(MotionPrefs.iconPopCurve.delay(delay)) { popped = true }
        }
    }
    /// Website idle cycle: 3.8s total, active ~40% (out .76s,
    /// back .76s) then resting ~60%, staggered .45s/row.
    private func idleLoop() async {
        phase = false
        guard enabled else { return }
        // Cyclic stagger: last rows no longer wait ~6s (audit #2).
        let stagger = Double((popIndex ?? 0) % 5) * 0.18
        try? await Task.sleep(nanoseconds: UInt64(stagger * 1_000_000_000))
        while !Task.isCancelled {
            await MotionPrefs.waitWhileSheetPresented()
            if Task.isCancelled { break }
            if kind == "spin" {
                withAnimation(.linear(duration: 1.52)) { spinAngle += 360 }
                try? await Task.sleep(nanoseconds: 1_520_000_000)
            } else {
                withAnimation(.easeInOut(duration: 0.76)) { phase = true }
                try? await Task.sleep(nanoseconds: 760_000_000)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.76)) { phase = false }
                try? await Task.sleep(nanoseconds: 760_000_000)
            }
            // Rest for the remainder of the 3.8s cycle.
            try? await Task.sleep(nanoseconds: 2_280_000_000)
        }
        phase = false
    }
    private var idleScale: CGFloat {
        guard enabled, phase else { return 1 }
        switch kind {
        case "heart": return 1.16
        case "pin": return 1.12
        default: return 1
        }
    }
    private var idleScaleY: CGFloat {
        guard enabled, phase else { return 1 }
        switch kind {
        case "type": return 1.16
        case "db": return 0.82
        default: return 1
        }
    }
    private var idleRotation: Double {
        guard enabled else { return 0 }
        switch kind {
        case "rock": return phase ? -9 : 0
        case "bell": return phase ? 12 : 0
        case "spin": return spinAngle
        default: return 0
        }
    }
    private var idleOffsetY: CGFloat {
        guard enabled, phase else { return 0 }
        switch kind {
        case "type": return -3
        case "pin": return -5
        case "db": return 1.5
        default: return 0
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
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @State private var sweep = false
    func body(content: Content) -> some View {
        content
            .overlay(
                // Fixed 38pt tile: no GeometryReader, no rotation.
                // Band sweeps in 0.8s then rests; stagger 0.4s/row so
                // only a few tiles shine at once (was: 14 simultaneous
                // repeatForever GeometryReader gradients = slow icons).
                // Gold shine (was a white band, invisible on the
                // light/gold tiles): gold → white core → gold.
                LinearGradient(colors: [.clear,
                                        Color(red: 0.89, green: 0.70, blue: 0.31).opacity(0.75),
                                        .white.opacity(0.85),
                                        Color(red: 0.89, green: 0.70, blue: 0.31).opacity(0.75),
                                        .clear],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: 22, height: 64)
                    .rotationEffect(.degrees(18))
                    .offset(x: sweep ? 36 : -36)
                    .clipped()
                    .allowsHitTesting(false)
            )
            .task(id: "\(pageActive)-\(envActive)-\(iconsOn)-\(reduceAll)-\(systemReduce)") {
                sweep = false
                guard iconsOn, !reduceAll, !systemReduce, pageActive, envActive else { return }
                // Cyclic stagger: last rows shine within ~1s, not 8.4s.
                try? await Task.sleep(nanoseconds: UInt64(Double(index % 5) * 0.25 * 1_000_000_000))
                while !Task.isCancelled {
                    await MotionPrefs.waitWhileSheetPresented()
                    if Task.isCancelled { break }
                    withAnimation(.easeInOut(duration: 0.8)) { sweep = true }
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    withAnimation(.easeOut(duration: 0.2)) { sweep = false }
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
                        if MotionPrefs.floating {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { open = false }
                        } else { open = false }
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
                    if MotionPrefs.floating {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { open = true }
                    } else { open = true }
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
