import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Website motion system (`lry-ysy-skyn`) ported natively, build 90
/// re-architecture, build 92 audit pass. ONE live page at a time,
/// transform-only, always fully opaque: page slide .28s, cards rise
/// ≤8pt opaque with ≤.06s total stagger, settled by ~.34s.
/// Build 92: settings icons no longer each run pop+idle+shine
/// perpetual task loops — one shared IconMotionClock drives every
/// idle/shine transform, and one SheetMonitor (single 150ms poll)
/// pauses everything under a sheet immediately, while content
/// inside the sheet itself keeps moving (sheetDepth environment).
enum MotionPrefs {
    /// System Reduce Motion is authoritative alongside the app
    /// switch, no cache (audit 88 #1).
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
    static var press: Bool { on("motionPress") }
    static var carousel: Bool { on("motionCarousel") }
    static var toasts: Bool { on("motionToasts") }
    static var audio: Bool { on("motionAudio") }
    static var reveal: Bool { on("motionReveal") }
    static var barHide: Bool { on("motionBarHide") }
    /// Build 92 switch-mapping fix (audit MED-motion8): the qibla
    /// needle is a live sensor motion, not a card entrance, and the
    /// recitation ayah highlight is not a rolling counter. They get
    /// their own keys (default on, gated by Reduce Motion like every
    /// switch) instead of borrowing motionEntrance / motionRolling,
    /// so turning card entrances or counters off no longer freezes
    /// the compass or the ayah follow. Call sites must read these
    /// (Sections.swift qibla needle + ayah zoom — see report).
    static var compass: Bool { on("motionCompass") }
    static var ayahFollow: Bool { on("motionAyahFollow") }
    static var reduceAll: Bool {
        UserDefaults.standard.bool(forKey: "motionReduceAll") || UIAccessibility.isReduceMotionEnabled
    }
    /// Animation for a switch, nil when that switch (or Reduce
    /// Motion, app or system) is off.
    static func anim(_ key: String, _ animation: Animation) -> Animation? {
        on(key) ? animation : nil
    }
    static func perform(_ key: String, _ animation: Animation,
                        _ body: () -> Void) {
        if on(key) { withAnimation(animation, body) } else { body() }
    }
    /// Depth of the presented-controller chain (0 = no sheet).
    /// Walked fresh — the old 1s cache meant loops kept animating
    /// up to a second (plus their own cycle) under a new sheet.
    /// Only SheetMonitor polls this (one timer app-wide); views
    /// observe the monitor instead of polling themselves.
    static var presentedDepth: Int {
        var depth = 0
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                var vc = window.rootViewController
                var chain = 0
                while let presented = vc?.presentedViewController {
                    if presented.isBeingDismissed { break }
                    chain += 1
                    vc = presented
                }
                depth = max(depth, chain)
            }
        }
        return depth
    }
    static var sheetPresented: Bool { presentedDepth > 0 }
    /// Waits until no sheet covers the caller. `ownDepth` is the
    /// caller's sheetDepth environment value: content inside one
    /// sheet (ownDepth 1) only waits for a sheet presented over
    /// IT, instead of freezing its own icons (audit BIG2).
    /// Checks every 150ms so pause/resume is prompt; the old
    /// version slept a full second between cached checks.
    static func waitWhileSheetPresented(ownDepth: Int = 0) async {
        while presentedDepth > ownDepth && !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 150_000_000)
        }
    }
    /// Interruptible sleep for animation loops: returns false as
    /// soon as a sheet covers the caller (checked every 100ms) or
    /// the task is cancelled, so a loop mid-cycle can snap to rest
    /// instead of finishing its cycle under the sheet (the old
    /// crescent kept tilting ~5.2s under a sheet).
    @discardableResult
    static func sleepUnlessCovered(seconds: Double, ownDepth: Int = 0) async -> Bool {
        var remaining = seconds
        while remaining > 0 {
            if Task.isCancelled || presentedDepth > ownDepth { return false }
            let step = min(remaining, 0.1)
            try? await Task.sleep(nanoseconds: UInt64(step * 1_000_000_000))
            remaining -= step
        }
        return !Task.isCancelled && presentedDepth <= ownDepth
    }
    static var pageStyle: String {
        UserDefaults.standard.string(forKey: "motionPageStyle") ?? "slide"
    }
    // Website curve shapes, native durations (see header).
    static var pageCurve: Animation { .timingCurve(0.32, 0.72, 0.24, 1, duration: 0.28) }
    static var entranceCurve: Animation { .timingCurve(0.22, 1.0, 0.36, 1, duration: 0.26) }
    static var revealCurve: Animation { .timingCurve(0.22, 1, 0.36, 1, duration: 0.30) }
    static var settingsRowCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.24) }
    static var iconPopCurve: Animation { .timingCurve(0.32, 1.4, 0.4, 1, duration: 0.32) }
    static var pressCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.12) }
    static var barCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.28) }
    static var indicatorCurve: Animation {
        .spring(response: 0.34, dampingFraction: 0.82)
    }
    static var toastCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.24) }
    static var sheetCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.26) }
}

/// One shared sheet-depth monitor for the whole app (build 92,
/// BIG1/BIG2): a single 150ms timer while anything subscribes,
/// publishing only on change. Previously every icon/shine/
/// carousel loop polled the window hierarchy itself (cached 1s),
/// so pausing was both expensive and late, and sheet content
/// froze its own icons because "a sheet exists" was the only
/// signal. Views compare `depth` against their sheetDepth
/// environment value: covered only when depth > own depth.
final class SheetMonitor: ObservableObject {
    static let shared = SheetMonitor()
    @Published private(set) var depth = 0
    private var timer: Timer?
    private var subscribers = 0
    private init() { }
    func retain() {
        subscribers += 1
        guard timer == nil else { return }
        depth = MotionPrefs.presentedDepth
        let t = Timer(timeInterval: 0.15, repeats: true) { [weak self] _ in
            guard let self else { return }
            let d = MotionPrefs.presentedDepth
            if d != self.depth { self.depth = d }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    func release() {
        subscribers = max(0, subscribers - 1)
        if subscribers == 0 {
            timer?.invalidate()
            timer = nil
        }
    }
}

/// One shared idle clock for every settings icon + shine (build
/// 92, BIG1). Previously each icon ran its own pop task, idle
/// task and shine task — dozens of perpetual loops with staggered
/// sleeps keeping the display link and main thread busy. Now a
/// single timer flips `phase` on a 4.5s cycle (1.3s active window
/// covering the ≤.72s stagger + .5s motion, 3.2s rest); each icon
/// derives its transform from phase with its own stagger delay.
/// Views gate the transform themselves (visible, page active,
/// switch on, not covered by a sheet), so the clock can keep its
/// cheap cycle while covered icons sit at rest.
final class IconMotionClock: ObservableObject {
    static let shared = IconMotionClock()
    @Published private(set) var phase = false
    private var work: DispatchWorkItem?
    private var subscribers = 0
    private init() { }
    func retain() {
        subscribers += 1
        if subscribers == 1 { scheduleCycle() }
    }
    func release() {
        subscribers = max(0, subscribers - 1)
        if subscribers == 0 {
            work?.cancel()
            work = nil
            phase = false
        }
    }
    private func schedule(after seconds: Double, _ action: @escaping () -> Void) {
        work?.cancel()
        let item = DispatchWorkItem(block: action)
        work = item
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }
    private func scheduleCycle() {
        // First pulse after .9s so the mount pop/entry finishes
        // before idle starts (no entry+pop+idle stack at mount).
        schedule(after: 0.9) { [weak self] in
            guard let self, self.subscribers > 0 else { return }
            self.phase = true
            self.schedule(after: 1.3) { [weak self] in
                guard let self, self.subscribers > 0 else { return }
                self.phase = false
                self.schedule(after: 3.2) { [weak self] in
                    guard let self, self.subscribers > 0 else { return }
                    self.scheduleCycle()
                }
            }
        }
    }
}

/// Scroll velocity tracker (build 92, MED-motion7): reveal/entry
/// modifiers consult it so rows built during a fast scroll appear
/// settled instead of rising under the user's finger. Fed by the
/// scroll-tracking modifiers below; a single shared instance, no
/// per-row geometry.
final class ScrollActivity {
    static let shared = ScrollActivity()
    private var lastY: CGFloat?
    private var lastAt = Date.distantPast
    private var fastUntil = Date.distantPast
    private init() { }
    func note(y: CGFloat) {
        let now = Date()
        if let lastY {
            let dt = now.timeIntervalSince(lastAt)
            let delta = abs(y - lastY)
            // delta > 120pt between reports is a page jump, not a
            // scroll; only real fast scrolling suppresses entry.
            if dt > 0.001 && dt < 0.25 && delta <= 120
                && delta / CGFloat(dt) > 900 {
                fastUntil = now.addingTimeInterval(0.18)
            }
        }
        lastY = y
        lastAt = now
    }
    var isFastScrolling: Bool { Date() < fastUntil }
}

/// One-time build-81 migration: older builds could persist motion
/// switches / reduce-all off, which made the whole system invisible
/// after upgrade. Reset every motion switch to the website defaults
/// (all on, reduce off) exactly once. System Reduce Motion is
/// always respected regardless.
enum MotionMigration {
    static func runOnce() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "motionDefaultsV81") else { return }
        defaults.set(true, forKey: "motionDefaultsV81")
        for key in ["motionPage", "motionScroll", "motionEntrance",
                    "motionIcons", "motionCrescent", "motionRolling",
                    "motionCarousel", "motionDrag", "motionFloating", "motionPress",
                    "motionToasts", "motionAudio", "motionReveal",
                    "motionBarHide", "motionCompass", "motionAyahFollow",
                    "haptics"] {
            defaults.set(true, forKey: key)
        }
        defaults.set(false, forKey: "motionReduceAll")
        MotionPrefs.invalidate()
    }
}

/// Page activation token: RootView increments a page's token every
/// time its tab becomes selected, so entrance/icon animations can
/// replay when the page is actually opened.
private struct PageActivationKey: EnvironmentKey {
    static let defaultValue = 0
}
private struct PageIsActiveKey: EnvironmentKey {
    static let defaultValue = true
}
/// How many sheets deep this view sits (0 = root page, 1 = inside
/// one sheet…). Set by `presentedSheetContent()` on sheet content;
/// loops pause only when SheetMonitor.depth exceeds this, so a
/// sheet's own icons keep moving while the page under it rests.
private struct SheetDepthKey: EnvironmentKey {
    static let defaultValue = 0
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
    var sheetDepth: Int {
        get { self[SheetDepthKey.self] }
        set { self[SheetDepthKey.self] = newValue }
    }
}
extension View {
    func pageActivation(_ value: Int) -> some View {
        environment(\.pageActivation, value)
    }
    /// Apply to the ROOT of every sheet/full-screen-cover content
    /// so its icons/loops know they are the presented layer, not
    /// the covered page (build 92, BIG2). Nested sheets stack:
    /// each application adds one level.
    func presentedSheetContent() -> some View {
        modifier(PresentedSheetContent())
    }
    /// Push/sheet animations actually stop when the page-motion
    /// switch is off (build 92, BIG5): apply to each
    /// NavigationStack (and to views presenting sheets) — the
    /// transaction kills the system push/presentation animation
    /// only in that subtree, leaving press/icon motion alone.
    /// Reduce Motion (system or app) also stops them here.
    func pageMotionTransaction() -> some View {
        modifier(PageMotionTransaction())
    }
    /// Pushed subpage: show the tab bar again on push (build 92,
    /// MED-motion1 — the bar used to stay hidden on subpages
    /// because only tab-root scroll views reported offsets).
    /// Apply to pushed destination roots.
    func subpageBarReset() -> some View {
        onAppear {
            NotificationCenter.default.post(name: .subpagePushed, object: nil)
        }
    }
}
struct PresentedSheetContent: ViewModifier {
    @Environment(\.sheetDepth) private var depth
    func body(content: Content) -> some View {
        content.environment(\.sheetDepth, depth + 1)
    }
}
struct PageMotionTransaction: ViewModifier {
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    func body(content: Content) -> some View {
        content.transaction { t in
            if !pageOn || reduceAll || systemReduce {
                t.animation = nil
                t.disablesAnimations = true
            }
        }
    }
}

/// Pushed subpages use the page transition only; entranceEnabled
/// false suppresses card stagger during a push.
private struct EntranceEnabledKey: EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var entranceEnabled: Bool {
        get { self[EntranceEnabledKey.self] }
        set { self[EntranceEnabledKey.self] = newValue }
    }
}

/// Subpage entry: identity. The system push already slides the
/// page; any extra whole-page fade/scale stacks a second motion
/// on it and ghosts the cards underneath.
struct PageEntryOnce: ViewModifier {
    func body(content: Content) -> some View { content }
}

/// Card entrance: transform-only, always opaque, 8pt rise,
/// stagger capped at .06s total, settled by ~.32s. Plays on mount
/// only (tab pages unmount when left, so mounting is activation)
/// and is skipped entirely during a fast scroll (MED-motion7).
struct StaggeredEntry: ViewModifier {
    let index: Int
    var replay: Int? = nil
    @Environment(\.entranceEnabled) private var entranceEnabled
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance && (entranceEnabled || replay != nil)
        content
            .offset(y: shown || !enabled ? 0 : 8)
            .onAppear { play() }
            .onChange(of: replay) { _, _ in
                shown = false; play()
            }
    }
    private func play() {
        guard MotionPrefs.entrance, entranceEnabled || replay != nil,
              !ScrollActivity.shared.isFastScrolling else {
            shown = true; return
        }
        let delay = Double(min(max(index, 0), 3)) * 0.02
        withAnimation(MotionPrefs.entranceCurve.delay(delay)) { shown = true }
    }
}
extension View {
    func staggeredEntry(_ index: Int, replay: Int? = nil) -> some View {
        modifier(StaggeredEntry(index: index, replay: replay))
    }
}

/// Scroll reveal: no GeometryReader per row, no opacity-0 start,
/// no reverse-hide. Lazy containers build rows as they near the
/// viewport, so onAppear is the trigger; during a fast scroll the
/// row appears settled (no motion under the finger).
struct ScrollReveal: ViewModifier {
    let index: Int
    let side: Bool
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.reveal
        let dir: CGFloat = layoutDirection == .rightToLeft ? 1 : -1
        let x: CGFloat = side ? (index % 2 == 0 ? 18 : -18) * dir : 0
        content
            .offset(x: shown || !enabled ? 0 : x,
                    y: shown || !enabled ? 0 : (side ? 0 : 10))
            .onAppear {
                guard enabled, !ScrollActivity.shared.isFastScrolling else {
                    shown = true; return
                }
                let delay = Double(min(max(index, 0), 3)) * 0.02
                withAnimation(MotionPrefs.revealCurve.delay(delay)) { shown = true }
            }
    }
}
extension View {
    func scrollReveal(_ index: Int = 0, side: Bool = false) -> some View {
        modifier(ScrollReveal(index: index, side: side))
    }
}

/// Settings row entrance: opaque 8pt rise on mount, stagger
/// capped at .06s. Returning from a pushed subpage keeps rows
/// settled; fast-scroll rows appear settled.
struct SettingsRowEntry: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance
        content
            .offset(y: shown || !enabled ? 0 : 8)
            .onAppear {
                guard enabled, !ScrollActivity.shared.isFastScrolling else {
                    shown = true; return
                }
                let delay = Double(min(max(index, 0), 3)) * 0.02
                withAnimation(MotionPrefs.settingsRowCurve.delay(delay)) { shown = true }
            }
    }
}
/// Reveal on appear: opaque 8pt rise, capped stagger, once;
/// settled instantly during a fast scroll.
struct RevealOnAppear: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.reveal
        content
            .offset(y: shown || !enabled ? 0 : 8)
            .onAppear {
                guard enabled, !ScrollActivity.shared.isFastScrolling else {
                    shown = true; return
                }
                let delay = Double(min(max(index, 0), 3)) * 0.02
                withAnimation(MotionPrefs.revealCurve.delay(delay)) { shown = true }
            }
    }
}
extension View {
    func revealOnAppear(_ index: Int = 0) -> some View {
        modifier(RevealOnAppear(index: index))
    }
    func settingsRowEntry(_ index: Int) -> some View {
        modifier(SettingsRowEntry(index: index))
    }
}

/// Scroll progress: 3.5pt gold bar tracking its own page's real
/// scroll fraction. Build 92: scaleEffect instead of a
/// GeometryReader measure, reports quantized to .004, and the
/// receiver ignores reports entirely while the scroll switch is
/// off (MED-motion1/SMALL7).
struct ScrollProgressOverlay: View {
    var page: Int? = nil
    @AppStorage("motionScroll") private var scrollOn = true
    @State private var fraction: CGFloat = 0
    var body: some View {
        Capsule()
            .fill(LinearGradient(colors: [Theme.gold, Theme.goldLight],
                                 startPoint: .trailing, endPoint: .leading))
            .frame(maxWidth: .infinity)
            .frame(height: 3.5)
            .scaleEffect(x: max(0.0001, min(1, fraction)),
                         y: 1,
                         anchor: UnitPoint(x: L10n.isRTL ? 1 : 0, y: 0.5))
            .opacity(scrollOn && MotionPrefs.scroll && fraction > 0.005 ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: scrollOn) { _, on in
                if !on { fraction = 0 }
            }
            .onReceive(NotificationCenter.default.publisher(for: .scrollProgress)) { n in
                guard scrollOn, MotionPrefs.scroll,
                      let info = n.userInfo, let v = info["f"] as? CGFloat,
                      abs(v - fraction) > 0.004 || (v == 0) != (fraction == 0)
                else { return }
                if let page {
                    guard let owner = info["page"] as? Int, owner == page else { return }
                } else if info["page"] != nil { return }
                fraction = v
            }
    }
}
extension View {
    /// Real scroll progress fraction from the ScrollView's own
    /// geometry, scoped to `page`. When the scroll switch is off
    /// the geometry transform returns a constant, so no action
    /// fires and no notification posts (tracking truly stops).
    func scrollProgressTracking(page: Int? = nil) -> some View {
        modifier(ScrollProgressTracking(page: page))
    }
}
struct ScrollProgressTracking: ViewModifier {
    var page: Int? = nil
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @State private var last: CGFloat = -1
    private var tracking: Bool { scrollOn && !reduceAll }
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGPoint.self) { geo in
                guard tracking else { return .zero }
                let maxY = max(1, geo.contentSize.height - geo.containerSize.height)
                let y = geo.contentOffset.y + geo.contentInsets.top
                return CGPoint(x: max(0, min(1, y / maxY)), y: y)
            } action: { _, point in
                guard tracking else { return }
                ScrollActivity.shared.note(y: point.y)
                guard abs(point.x - last) > 0.004 else { return }
                last = point.x
                var info: [String: Any] = ["f": point.x]
                if let page { info["page"] = page }
                NotificationCenter.default.post(name: .scrollProgress, object: nil,
                                                userInfo: info)
            }
        } else { content }
    }
}
/// iOS 17 scroll reporter: attached to the scroll CONTENT
/// container. No-op on iOS 18+ (onScrollGeometryChange feeds the
/// same notifications) and fully detached when both the bar-hide
/// and scroll switches are off (build 92, MED-motion1).
struct ScrollReporter17: ViewModifier {
    var tab: Int? = nil
    var page: Int? = nil
    @AppStorage("motionBarHide") private var barHideOn = true
    @AppStorage("motionScroll") private var scrollOn = true
    @State private var lastY: CGFloat = -100
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
        } else if !barHideOn && !scrollOn {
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
        ScrollActivity.shared.note(y: y)
        // Quantized to 4pt: was two notifications per scroll frame.
        guard abs(y - lastY) >= 4 else { return }
        lastY = y
        if let tab, barHideOn {
            NotificationCenter.default.post(
                name: .barScrollOffset, object: nil,
                userInfo: ["tab": tab, "y": y])
        }
        guard scrollOn else { return }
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
    static let subpagePushed = Notification.Name("sakinaSubpagePushed")
}

/// Cheap press motion (build 92, MED-motion10): transform-only
/// .98 scale over .12s, haptic gated centrally by haptic().
/// No shadow/opacity animation, so rapid counter taps don't stack
/// scale+shadow+ring renders. Use instead of ad-hoc press styles.
struct PressMotionStyle: ButtonStyle {
    @AppStorage("haptics") private var hapticsOn = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && MotionPrefs.press ? 0.98 : 1)
            .animation(MotionPrefs.press ? MotionPrefs.pressCurve : nil,
                       value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { haptic(hapticsOn) }
            }
    }
}

/// Animated symbol: website per-icon idle motions
/// (rock/type/spin/bell/pin/heart/db/flip) driven by the ONE
/// shared IconMotionClock, plus the pop entrance when `popIndex`
/// is set. Build 92 (BIG1): no per-icon perpetual task; idle runs
/// only for indexed (settings/demo) icons while visible, page
/// active, switch on, app active and not covered by a sheet —
/// plain GradientIcon glyphs elsewhere are static. When a sheet
/// covers the icon the transform snaps to rest immediately
/// (animation nil), and sheet content (sheetDepth ≥ depth) keeps
/// moving.
struct AnimatedSymbol: View {
    let symbol: String
    var popIndex: Int? = nil
    var popReplay: Int? = nil
    var pageActive: Bool = true
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @ObservedObject private var clock = IconMotionClock.shared
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var popped = false
    @State private var visible = false
    @State private var retained = false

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
            && scenePhase == .active
    }
    /// Idle only when indexed, visible, popped, enabled and not
    /// covered by a sheet presented over this view's layer.
    private var idleActive: Bool {
        popIndex != nil && visible && popped && enabled
            && sheets.depth <= sheetDepth
    }
    private var phaseOn: Bool { idleActive && clock.phase }
    private var stagger: Double { Double((popIndex ?? 0) % 5) * 0.18 }
    private var idleAnimation: Animation? {
        guard idleActive else { return nil }
        if kind == "spin" {
            // Spin in over 1.2s; snap back 360→0 (identical pose).
            return clock.phase ? .linear(duration: 1.2).delay(stagger) : nil
        }
        return .easeInOut(duration: 0.5).delay(stagger)
    }
    var body: some View {
        Image(systemName: symbol)
            .scaleEffect(popScale * idleScale)
            .scaleEffect(x: kind == "flip" && phaseOn ? 0.82 : 1,
                         y: idleScaleY)
            .rotationEffect(.degrees(popRotation + idleRotation))
            .offset(y: idleOffsetY)
            .animation(idleAnimation, value: "\(clock.phase)-\(idleActive)")
            .onAppear {
                visible = true
                if !retained && popIndex != nil {
                    retained = true
                    sheets.retain()
                    clock.retain()
                }
                playPop()
            }
            .onDisappear {
                visible = false
                if retained {
                    retained = false
                    sheets.release()
                    clock.release()
                }
            }
            .onChange(of: popReplay) { _, _ in
                popped = false; playPop()
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
    /// Icon pop: scale .7 rotate -6 → 1, .32s, stagger capped
    /// at .08s, starting on mount with the row rise.
    private var popScale: CGFloat {
        guard popIndex != nil, iconsOn, MotionPrefs.icons else { return 1 }
        return popped ? 1 : 0.7
    }
    private var popRotation: Double {
        guard popIndex != nil, iconsOn, MotionPrefs.icons else { return 0 }
        return popped ? 0 : -6
    }
    private func playPop() {
        guard let popIndex, MotionPrefs.icons else {
            popped = true; return
        }
        let delay = Double(min(max(popIndex, 0), 5)) * 0.016
        withAnimation(MotionPrefs.iconPopCurve.delay(delay)) { popped = true }
    }
    private var idleScale: CGFloat {
        guard phaseOn else { return 1 }
        switch kind {
        case "heart": return 1.10
        case "pin": return 1.08
        default: return 1
        }
    }
    private var idleScaleY: CGFloat {
        guard phaseOn else { return 1 }
        switch kind {
        case "type": return 1.10
        case "db": return 0.88
        default: return 1
        }
    }
    private var idleRotation: Double {
        guard idleActive else { return 0 }
        switch kind {
        case "rock": return clock.phase ? -6 : 0
        case "bell": return clock.phase ? 8 : 0
        case "spin": return clock.phase ? 360 : 0
        default: return 0
        }
    }
    private var idleOffsetY: CGFloat {
        guard phaseOn else { return 0 }
        switch kind {
        case "type": return -2
        case "pin": return -3
        case "db": return 1.5
        default: return 0
        }
    }
}

/// Settings icon shine sweep: gold diagonal band crosses the
/// gradient tile once per shared clock cycle (4.5s), .6s sweep
/// with the same stagger as the icon idle — one clock, no extra
/// perpetual task (build 92, BIG1). Same gating as AnimatedSymbol:
/// visible, page active, switch on, not covered by a sheet.
struct IconShine: ViewModifier {
    let index: Int
    var pageActive: Bool = true
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @ObservedObject private var clock = IconMotionClock.shared
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var visible = false
    @State private var retained = false
    private var active: Bool {
        pageActive && envActive && visible && iconsOn && !reduceAll
            && !systemReduce && scenePhase == .active
            && sheets.depth <= sheetDepth
    }
    func body(content: Content) -> some View {
        content
            .overlay {
                if active {
                    // Fixed 38pt tile: no GeometryReader. Gold band
                    // sweeps in .6s then rests off-tile; snap back
                    // is invisible (band fully clipped at -36).
                    LinearGradient(colors: [.clear,
                                            Color(red: 0.89, green: 0.70, blue: 0.31).opacity(0.75),
                                            .white.opacity(0.85),
                                            Color(red: 0.89, green: 0.70, blue: 0.31).opacity(0.75),
                                            .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: 22, height: 64)
                        .rotationEffect(.degrees(18))
                        .offset(x: clock.phase ? 36 : -36)
                        .animation(clock.phase
                                   ? .easeInOut(duration: 0.6)
                                       .delay(Double(index % 5) * 0.18)
                                   : nil,
                                   value: clock.phase)
                        .clipped()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .onAppear {
                visible = true
                if !retained && pageActive {
                    retained = true
                    sheets.retain()
                    clock.retain()
                }
            }
            .onDisappear {
                visible = false
                if retained {
                    retained = false
                    sheets.release()
                    clock.release()
                }
            }
    }
}

/// Floating quick menu (floating motion): expanding actions above
/// the tab bar; items stagger in .03s when on. Build 92
/// (MED-motion9): auto-open is a cancellable task (was an
/// uncancellable DispatchQueue timer), the menu closes on
/// disappear and instantly when the floating switch turns off
/// mid-demo. Solid card fill instead of ultraThinMaterial over
/// scrolling content (MED-motion5).
struct FloatingQuickMenu: View {
    let actions: [(String, String, () -> Void)]
    var autoOpen = false
    @AppStorage("motionFloating") private var floatingOn = true
    @Environment(\.colorScheme) private var scheme
    @State private var open = false
    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            if open {
                ForEach(Array(actions.enumerated()), id: \.offset) { idx, item in
                    Button {
                        setOpen(false)
                        item.2()
                    } label: {
                        HStack(spacing: 8) {
                            Text(item.1).font(.subheadline.weight(.semibold))
                            Image(systemName: item.0)
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(Theme.card(scheme).opacity(0.96), in: Capsule())
                        .overlay(Capsule().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
                        .shadow(color: .black.opacity(0.12), radius: 5, y: 2)
                    }
                    .buttonStyle(PressMotionStyle())
                    .accessibilityLabel(item.1)
                    .transition(MotionPrefs.floating
                        ? .move(edge: .bottom).combined(with: .opacity)
                            .animation(.spring(response: 0.32, dampingFraction: 0.85)
                                .delay(Double(min(idx, 4)) * 0.03))
                        : .identity)
                }
            }
            Button {
                setOpen(!open)
            } label: {
                Image(systemName: open ? "xmark" : "plus")
                    .font(AppFont.ui(size: 20, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Circle())
                    .shadow(color: Theme.emerald.opacity(0.35), radius: 6, y: 3)
                    .rotationEffect(.degrees(open && MotionPrefs.floating ? 90 : 0))
            }
            .buttonStyle(PressMotionStyle())
            .accessibilityLabel(L10n.t("quickAccess"))
            .accessibilityValue(open ? "1" : "0")
        }
        .task(id: autoOpen) {
            guard autoOpen else { return }
            try? await Task.sleep(nanoseconds: 100_000_000)
            if !Task.isCancelled { setOpen(true) }
        }
        .onChange(of: floatingOn) { _, on in
            if !on { open = false }
        }
        .onDisappear { open = false }
    }
    private func setOpen(_ value: Bool) {
        if MotionPrefs.floating {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                open = value
            }
        } else { open = value }
    }
}

/// Live drag-reorder delegate for home cards (drag motion).
/// validateDrop/dropEntered already refuse when the drag switch
/// is off; use `dragReorder(...)` at call sites so the drag
/// session itself never starts when off (build 92, BIG5).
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
/// Drag-reorder attachment that is simply absent when the drag
/// switch (or Reduce Motion) is off — no lift preview, no drag
/// session (build 92, BIG5). `enabled` carries call-site state
/// such as arrange mode.
struct DragReorderModifier: ViewModifier {
    let item: String
    @Binding var dragging: String?
    var enabled: Bool = true
    let reorder: (String, String) -> Void
    @AppStorage("motionDrag") private var dragOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    func body(content: Content) -> some View {
        if enabled && dragOn && !reduceAll && !systemReduce {
            content
                .onDrag {
                    dragging = item
                    return NSItemProvider(object: item as NSString)
                }
                .onDrop(of: [.text], delegate: CardDropDelegate(
                    item: item, dragging: $dragging, reorder: reorder))
        } else {
            content
        }
    }
}
extension View {
    func dragReorder(item: String, dragging: Binding<String?>,
                     enabled: Bool = true,
                     reorder: @escaping (String, String) -> Void) -> some View {
        modifier(DragReorderModifier(item: item, dragging: dragging,
                                     enabled: enabled, reorder: reorder))
    }
}

/// Page-transition «try it» demo, build 92 (MED-motion3): shows
/// the CURRENT transition — one opaque page, removal identity,
/// insertion offset 28pt (slide) / 45pt (stack) / fade / 28°
/// cube at ≥75% opacity, .28s pageCurve. The old demo still
/// showed the pre-90 ghost (two translucent scaled pages, .52s).
/// Stops cleanly when the page switch turns off mid-demo
/// (MED-motion9): task is keyed on tick + switch.
struct PageTransitionDemo: View {
    let tick: Int
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionPageStyle") private var pageStyle = "slide"
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var shown = false
    private var motionOn: Bool { pageOn && !reduceAll && !systemReduce }
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Theme.soft(.light))
                .overlay(Text(setText("الصفحة الأولى", "firstPage"))
                    .font(.headline).foregroundStyle(Theme.muted(.light)))
            if shown {
                demoCard
                    .transition(transition)
            }
        }
        .frame(height: 92).clipped()
        .task(id: "\(tick)-\(motionOn)-\(pageStyle)") {
            shown = false
            guard motionOn else { shown = true; return }
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(MotionPrefs.pageCurve) { shown = true }
        }
        .onDisappear { shown = false }
    }
    private var transition: AnyTransition {
        switch pageStyle {
        case "fade":
            return .asymmetric(insertion: .opacity, removal: .identity)
        case "stack":
            return .asymmetric(insertion: .offset(x: -45), removal: .identity)
        case "cube":
            return .asymmetric(
                insertion: .modifier(
                    active: PageCubeModifier(angle: 28, anchor: .leading),
                    identity: PageCubeModifier(angle: 0, anchor: .leading)),
                removal: .identity)
        default:
            return .asymmetric(insertion: .offset(x: -28), removal: .identity)
        }
    }
    private var demoCard: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(LinearGradient(colors: [Theme.emerald2, Theme.emerald],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(Text(setText("الصفحة الثانية", "secondPage"))
                .font(.headline).foregroundStyle(.white))
    }
}
