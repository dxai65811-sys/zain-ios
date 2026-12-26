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
    // Website curve shapes AND durations, exact (build 93):
    // page .52 cubic(.32,.72,.24,1); entrance GSAP back.out(1.55)
    // .65 (easeOutBack cubic approx); reveal power3.out .75;
    // settingsRow .5 cubic(.32,.9,.3,1); iconPop .55
    // cubic(.32,1.4,.4,1); press .18 cubic(.34,1.56,.64,1);
    // bar .45 + opacity .35; indicator .52 cubic(.34,1.3,.64,1);
    // toast .34; sheet .32.
    static var pageCurve: Animation { .timingCurve(0.32, 0.72, 0.24, 1, duration: 0.52) }
    static var entranceCurve: Animation { .timingCurve(0.175, 0.885, 0.32, 1.275, duration: 0.65) }
    static var revealCurve: Animation { .timingCurve(0.215, 0.61, 0.355, 1, duration: 0.75) }
    static var settingsRowCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.5) }
    static var iconPopCurve: Animation { .timingCurve(0.32, 1.4, 0.4, 1, duration: 0.55) }
    static var pressCurve: Animation { .timingCurve(0.34, 1.56, 0.64, 1, duration: 0.18) }
    static var barCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.45) }
    static var barOpacityCurve: Animation { .easeInOut(duration: 0.35) }
    static var indicatorCurve: Animation { .timingCurve(0.34, 1.3, 0.64, 1, duration: 0.52) }
    static var toastCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.34) }
    static var sheetCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.32) }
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

/// One shared motion clock for every settings icon, shine and
/// selected bar icon (build 93). A single 30fps timer publishes
/// `elapsed`; each icon derives its exact website keyframe
/// transform from it (idle cycle 3.8s delay .45/row, shine 4.8s
/// delay .6/row, bar cycle 3.6s, gear 7s linear). No per-icon
/// loops or repeatForever. The clock freezes (no publish, phase
/// held) while every subscriber is covered by a sheet, and stops
/// entirely with no subscribers. Icons also gate themselves
/// (visible / page active / switch / reduce / scene), snapping
/// to rest when covered.
final class IconMotionClock: ObservableObject {
    static let shared = IconMotionClock()
    @Published private(set) var elapsed: Double = 0
    private var timer: Timer?
    private var lastTick = Date()
    private var depths: [Int: Int] = [:]
    private var subscribers: Int { depths.values.reduce(0, +) }
    private init() { }
    func retain(depth: Int = 0) {
        depths[depth, default: 0] += 1
        guard timer == nil else { return }
        lastTick = Date()
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            let now = Date()
            let dt = now.timeIntervalSince(self.lastTick)
            self.lastTick = now
            // Freeze while all subscribers sit under a sheet:
            // sheet content (depth >= presented depth) keeps moving.
            let presented = MotionPrefs.presentedDepth
            let anyUncovered = self.depths.keys.contains { $0 >= presented }
            if anyUncovered && dt > 0 && dt < 1 {
                self.elapsed += dt
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    func release(depth: Int = 0) {
        if let n = depths[depth] {
            if n <= 1 { depths.removeValue(forKey: depth) }
            else { depths[depth] = n - 1 }
        }
        if subscribers == 0 {
            timer?.invalidate()
            timer = nil
        }
    }
    /// Keyframe interpolation with ease-in-out between points,
    /// matching CSS keyframes (points are (fraction, value)).
    static func key(_ points: [(Double, Double)], at f: Double) -> Double {
        guard let first = points.first, let last = points.last else { return 0 }
        if f <= first.0 { return first.1 }
        if f >= last.0 { return last.1 }
        for i in 1..<points.count where f <= points[i].0 {
            let (f0, v0) = points[i - 1]
            let (f1, v1) = points[i]
            let u = f1 > f0 ? (f - f0) / (f1 - f0) : 1
            let eased = u * u * (3 - 2 * u)
            return v0 + (v1 - v0) * eased
        }
        return last.1
    }
    /// Cycle fraction for an icon: nil while its stagger delay
    /// has not elapsed yet (website animation-delay, rest pose).
    static func cycle(elapsed: Double, delay: Double,
                      period: Double) -> Double? {
        let t = elapsed - delay
        guard t >= 0 else { return nil }
        return t.truncatingRemainder(dividingBy: period) / period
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
        guard !defaults.bool(forKey: "motionDefaultsV93") else { return }
        defaults.set(true, forKey: "motionDefaultsV93")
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

/// Subpage entry (build 93): website page base fade .25s with
/// y6 rise, once on mount, gated by the page-motion switch.
/// The system push slides; this is the page's own settle, kept
/// light so it never ghosts the cards underneath.
struct PageEntryOnce: ViewModifier {
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.page
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(y: shown || !enabled ? 0 : 6)
            .onAppear {
                guard enabled else { shown = true; return }
                withAnimation(.easeOut(duration: 0.25)) { shown = true }
            }
    }
}

/// Card entrance (build 93, website playEntrance): y20,
/// opacity 0, scale .985 -> rest, .65s back.out(1.55), stagger
/// .055 up to 16 cards, starting after the website's 80ms.
/// Plays ONLY when entranceEnabled (first open / interface
/// switch — RootView arms it) or on an explicit replay (motion
/// demo); a tab switch is page transition only, never stacked
/// card entrance (website entranceUnlessVT). Skipped during a
/// fast scroll so rows never rise under the finger.
struct StaggeredEntry: ViewModifier {
    let index: Int
    var replay: Int? = nil
    @Environment(\.entranceEnabled) private var entranceEnabled
    @State private var shown = false
    private var armed: Bool { entranceEnabled || replay != nil }
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance && armed
        content
            .opacity(shown || !enabled ? 1 : 0)
            .scaleEffect(shown || !enabled ? 1 : 0.985)
            .offset(y: shown || !enabled ? 0 : 20)
            .onAppear { play() }
            .onChange(of: replay) { _, _ in
                shown = false; play()
            }
    }
    private func play() {
        guard MotionPrefs.entrance, armed,
              !ScrollActivity.shared.isFastScrolling else {
            shown = true; return
        }
        let delay = 0.08 + Double(min(max(index, 0), 15)) * 0.055
        withAnimation(MotionPrefs.entranceCurve.delay(delay)) { shown = true }
    }
}
extension View {
    func staggeredEntry(_ index: Int, replay: Int? = nil) -> some View {
        modifier(StaggeredEntry(index: index, replay: replay))
    }
}

/// Scroll reveal (build 93, website ScrollTrigger stReveal):
/// side rows x\u{00B1}46, stacked blocks y38 scale .96, opacity 0
/// -> rest, .75s power3.out, stagger .07. Lazy containers build
/// rows near the viewport (the 94% trigger), and leaving the
/// viewport resets the row so scrolling back up reverses and
/// replays it like toggleActions "play none none reverse".
/// During a fast scroll rows appear settled.
struct ScrollReveal: ViewModifier {
    let index: Int
    let side: Bool
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.reveal
        let dir: CGFloat = layoutDirection == .rightToLeft ? 1 : -1
        let x: CGFloat = side ? (index % 2 == 0 ? 46 : -46) * dir : 0
        content
            .opacity(shown || !enabled ? 1 : 0)
            .scaleEffect(shown || !enabled || side ? 1 : 0.96)
            .offset(x: shown || !enabled ? 0 : x,
                    y: shown || !enabled || side ? 0 : 38)
            .onAppear {
                guard enabled, !ScrollActivity.shared.isFastScrolling else {
                    shown = true; return
                }
                let delay = Double(min(max(index, 0), 8)) * 0.07
                withAnimation(MotionPrefs.revealCurve.delay(delay)) { shown = true }
            }
            .onDisappear { if enabled { shown = false } }
    }
}
extension View {
    func scrollReveal(_ index: Int = 0, side: Bool = false) -> some View {
        modifier(ScrollReveal(index: index, side: side))
    }
}

/// Settings row entrance (build 93): y14 + fade, .5s
/// cubic(.32,.9,.3,1), delay .05/row capped at .65s. Returning
/// from a pushed subpage keeps rows settled (mount only);
/// fast-scroll rows appear settled.
struct SettingsRowEntry: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance
        content
            .opacity(shown || !enabled ? 1 : 0)
            .offset(y: shown || !enabled ? 0 : 14)
            .onAppear {
                guard enabled, !ScrollActivity.shared.isFastScrolling else {
                    shown = true; return
                }
                let delay = min(Double(max(index, 0)) * 0.05, 0.65)
                withAnimation(MotionPrefs.settingsRowCurve.delay(delay)) { shown = true }
            }
    }
}
/// Reveal on appear: y34 + fade + scale .97, .75s power3.out,
/// stagger .07, resets offscreen (reverse on scroll up).
struct RevealOnAppear: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.reveal
        content
            .opacity(shown || !enabled ? 1 : 0)
            .scaleEffect(shown || !enabled ? 1 : 0.97)
            .offset(y: shown || !enabled ? 0 : 34)
            .onAppear {
                guard enabled, !ScrollActivity.shared.isFastScrolling else {
                    shown = true; return
                }
                let delay = Double(min(max(index, 0), 8)) * 0.07
                withAnimation(MotionPrefs.revealCurve.delay(delay)) { shown = true }
            }
            .onDisappear { if enabled { shown = false } }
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
            .animation(MotionPrefs.scroll
                       ? .easeOut(duration: 0.3) : nil, value: fraction)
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

/// Press motion (build 93, website): general .97 over .18s
/// cubic(.34,1.56,.64,1); cards/rows use PressStyle .985/.16
/// (HomeCards). Variants below carry the website overrides:
/// interface/widget .98/.12, ramadan grid .95/.15, counter
/// .9/.15, tasbeeh .96/.1, icon card .94/.16, rows .98/.16.
/// Haptic gated centrally by haptic().
struct PressMotionStyle: ButtonStyle {
    @AppStorage("haptics") private var hapticsOn = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && MotionPrefs.press ? 0.97 : 1)
            .animation(MotionPrefs.press ? MotionPrefs.pressCurve : nil,
                       value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { haptic(hapticsOn) }
            }
    }
}
struct PressVariantStyle: ButtonStyle {
    let scale: CGFloat
    let duration: Double
    @AppStorage("haptics") private var hapticsOn = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && MotionPrefs.press ? scale : 1)
            .animation(MotionPrefs.press
                       ? .timingCurve(0.34, 1.56, 0.64, 1, duration: duration)
                       : nil,
                       value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { haptic(hapticsOn) }
            }
    }
}

/// Animated symbol (build 93): website per-icon idle keyframes
/// (rock/type/spin/bell/pin/heart/db/flip/swap) at full
/// amplitude, cycle 3.8s, delay .45/row, rest after ~40% of the
/// cycle, driven by the ONE shared IconMotionClock. The tile
/// pop lives on SetIcon (whole tile); this is the glyph idle.
/// Runs only for indexed (settings/demo) icons while visible,
/// page active, switch on, app active and not covered by a
/// sheet — plain GradientIcon glyphs elsewhere are static.
/// Covered/hidden/off snaps to rest immediately.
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
    @State private var visible = false
    @State private var retained = false

    private var kind: String {
        switch symbol {
        case "moon.fill", "moon.stars.fill", "wand.and.stars": return "rock"
        case "textformat", "square.grid.2x2.fill", "book.fill",
             "text.book.closed.fill", "number": return "type"
        case "globe": return "spin"
        case "bell.fill", "bell.badge.fill", "speaker.wave.2.fill",
             "waveform": return "bell"
        case "mappin.and.ellipse", "location.fill",
             "location.north.fill", "location.north.line.fill": return "pin"
        case "heart.fill", "star.fill", "sparkles", "headphones",
             "hand.tap.fill", "hand.point.up.left.fill": return "heart"
        case "internaldrive.fill", "square.stack.3d.up.fill",
             "rectangle.stack.fill", "square.3.layers.3d",
             "dock.rectangle": return "db"
        case "info.circle.fill", "eye.fill": return "flip"
        case "arrow.left.arrow.right", "arrow.up.arrow.down": return "swap"
        case "clock.fill": return "bell"
        default: return "rock"
        }
    }
    private var enabled: Bool {
        iconsOn && !reduceAll && !systemReduce && pageActive && envActive
            && scenePhase == .active
    }
    private var idleActive: Bool {
        popIndex != nil && visible && enabled && sheets.depth <= sheetDepth
    }
    /// (rotation, scaleX, scaleY, offsetX, offsetY, rotationY)
    private var pose: (Double, Double, Double, Double, Double, Double) {
        guard idleActive,
              let f = IconMotionClock.cycle(
                elapsed: clock.elapsed,
                delay: Double(popIndex ?? 0) * 0.45, period: 3.8)
        else { return (0, 1, 1, 0, 0, 0) }
        let k = IconMotionClock.key
        switch kind {
        case "rock":
            return (k([(0, 0), (0.08, -16), (0.18, 14), (0.28, -8),
                       (0.38, 0), (1, 0)], f), 1, 1, 0, 0, 0)
        case "bell":
            return (k([(0, 0), (0.07, 20), (0.15, -17), (0.23, 11),
                       (0.31, -6), (0.40, 0), (1, 0)], f), 1, 1, 0, 0, 0)
        case "heart":
            let sc = k([(0, 1), (0.08, 1.34), (0.16, 0.92), (0.25, 1.24),
                        (0.36, 1), (1, 1)], f)
            return (0, sc, sc, 0, 0, 0)
        case "pin":
            return (0,
                    k([(0, 1), (0.12, 0.93), (0.24, 1.14), (0.34, 0.98),
                       (0.44, 1), (1, 1)], f),
                    k([(0, 1), (0.12, 1.08), (0.24, 0.84), (0.34, 1.02),
                       (0.44, 1), (1, 1)], f),
                    0,
                    k([(0, 0), (0.12, -5), (0.24, 0), (0.34, -2),
                       (0.44, 0), (1, 0)], f), 0)
        case "type":
            return (0, 1,
                    k([(0, 1), (0.10, 1.16), (0.20, 0.90), (0.30, 1.06),
                       (0.40, 1), (1, 1)], f),
                    0,
                    k([(0, 0), (0.10, -3.5), (0.20, 1.5), (0.30, -1.5),
                       (0.40, 0), (1, 0)], f), 0)
        case "db":
            return (0, 1,
                    k([(0, 1), (0.12, 0.74), (0.24, 1.14), (0.36, 1),
                       (1, 1)], f),
                    0,
                    k([(0, 0), (0.12, 2.5), (0.24, -1.5), (0.36, 0),
                       (1, 0)], f), 0)
        case "flip":
            let sc = k([(0, 1), (0.22, 1.18), (0.44, 1), (1, 1)], f)
            return (0, sc, sc, 0, 0,
                    k([(0, 0), (0.22, 180), (0.44, 360), (1, 360)], f))
        case "spin":
            return (k([(0, 0), (0.42, 360), (1, 360)], f), 1, 1, 0, 0, 0)
        case "swap":
            return (0, 1, 1,
                    k([(0, 0), (0.10, -4), (0.22, 4), (0.34, 0),
                       (1, 0)], f), 0, 0)
        default:
            return (0, 1, 1, 0, 0, 0)
        }
    }
    var body: some View {
        let pose = pose
        Image(systemName: symbol)
            .scaleEffect(x: pose.1, y: pose.2)
            .rotationEffect(.degrees(pose.0),
                            anchor: kind == "bell"
                                ? UnitPoint(x: 0.5, y: 0.12) : .center)
            .rotation3DEffect(.degrees(pose.5), axis: (x: 0, y: 1, z: 0),
                              perspective: 0.6)
            .offset(x: pose.3, y: pose.4)
            .onAppear {
                visible = true
                if !retained && popIndex != nil {
                    retained = true
                    sheets.retain()
                    clock.retain(depth: sheetDepth)
                }
            }
            .onDisappear {
                visible = false
                if retained {
                    retained = false
                    sheets.release()
                    clock.release(depth: sheetDepth)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Settings icon shine sweep (build 93, website icShine): white
/// .5 diagonal band, cycle 4.8s, delay .6/row, rests off-tile
/// until 55% then traverses by 85% (1.44s traverse), driven by
/// the shared clock. Same gating as AnimatedSymbol.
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
    /// Band centre x: -36 (clipped) until 55%, +36 by 85%.
    private var bandX: CGFloat {
        guard active,
              let f = IconMotionClock.cycle(
                elapsed: clock.elapsed,
                delay: Double(index) * 0.6, period: 4.8)
        else { return -36 }
        return CGFloat(IconMotionClock.key(
            [(0, -36), (0.55, -36), (0.85, 36), (1, 36)], f))
    }
    func body(content: Content) -> some View {
        content
            .overlay {
                if active {
                    LinearGradient(colors: [.clear,
                                            Color.white.opacity(0.5),
                                            .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: 18, height: 64)
                        .rotationEffect(.degrees(18))
                        .offset(x: bandX)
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
                    clock.retain(depth: sheetDepth)
                }
            }
            .onDisappear {
                visible = false
                if retained {
                    retained = false
                    sheets.release()
                    clock.release(depth: sheetDepth)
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
                            .animation(.timingCurve(0.32, 0.9, 0.3, 1, duration: 0.2)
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
            withAnimation(.timingCurve(0.32, 0.9, 0.3, 1, duration: 0.2)) {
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

/// Page-transition «try it» demo, build 93: the CURRENT
/// transition — both pages .52s pageCurve, incoming -64 scale
/// .985 fade, outgoing +42 scale .99 fade (stack -96 / scale
/// .94 opacity .55 brightness .9; fade scale .99). Stops
/// cleanly when the page switch turns off mid-demo.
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
            if !shown {
                demoCard(text: setText("الصفحة الأولى", "firstPage"),
                         colors: [Theme.soft(.light), Theme.soft(.light)],
                         fg: Theme.muted(.light))
                    .transition(outTransition)
            }
            if shown {
                demoCard(text: setText("الصفحة الثانية", "secondPage"),
                         colors: [Theme.emerald2, Theme.emerald], fg: .white)
                    .transition(inTransition)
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
    private func demoCard(text: String, colors: [Color], fg: Color) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(LinearGradient(colors: colors,
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(Text(text).font(.headline).foregroundStyle(fg))
    }
    private var inTransition: AnyTransition {
        switch pageStyle {
        case "fade":
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 0.99, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "stack":
            return .modifier(
                active: PageSlideModifier(x: -96, scale: 1, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "cube":
            return .modifier(
                active: PageCubeModifier(angle: 28, anchor: .leading),
                identity: PageCubeModifier(angle: 0, anchor: .leading))
        default:
            return .modifier(
                active: PageSlideModifier(x: -64, scale: 0.985, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        }
    }
    private var outTransition: AnyTransition {
        switch pageStyle {
        case "fade":
            return .opacity
        case "stack":
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 0.94, opacity: 0.55,
                                          brightness: -0.1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "cube":
            return .modifier(
                active: PageCubeModifier(angle: -28, anchor: .trailing),
                identity: PageCubeModifier(angle: 0, anchor: .trailing))
        default:
            return .modifier(
                active: PageSlideModifier(x: 42, scale: 0.99, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        }
    }
}

/// Website page-transition pose: translateX + scale + opacity
/// (+ brightness for stack-out), interpolated by pageCurve.
struct PageSlideModifier: ViewModifier {
    let x: CGFloat
    let scale: CGFloat
    let opacity: Double
    var brightness: Double = 0
    func body(content: Content) -> some View {
        content
            .offset(x: x)
            .scaleEffect(scale)
            .opacity(opacity)
            .brightness(brightness)
    }
}


/// Prayer-card scroll scrub (build 93, website stScrubCard):
/// as the card scrolls up it scales to .93, fades to .5 and
/// rises y-10 (parallax), driven by its own global position.
/// One GeometryReader on the hero only; gated by the scroll
/// switch / Reduce Motion, quantized so it never churns state.
struct PrayerScrub: ViewModifier {
    @State private var progress: CGFloat = 0
    @State private var last: CGFloat = -1
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.scroll
        content
            .scaleEffect(enabled ? 1 - 0.07 * progress : 1)
            .opacity(enabled ? 1 - 0.5 * progress : 1)
            .offset(y: enabled ? -10 * progress : 0)
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onChange(of: geo.frame(in: .global).minY) { _, minY in
                            guard enabled else { return }
                            let p = min(1, max(0, (150 - minY) / 280))
                            guard abs(p - last) > 0.02 else { return }
                            last = p
                            progress = p
                        }
                }
            )
    }
}
extension View {
    func prayerScrub() -> some View { modifier(PrayerScrub()) }
}
