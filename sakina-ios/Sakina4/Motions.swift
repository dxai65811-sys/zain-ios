import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Website motion system (`lry-ysy-skyn`) ported natively, build 90
/// re-architecture for a fast, ghost-free feel like the website.
/// The site animates a compositor snapshot; the native equivalent
/// is ONE live page at a time, transform-only, always fully opaque:
/// no whole-page opacity/scale/blur, no outgoing page kept alive
/// under the incoming one, no card entrance stacked after the page
/// slide (that stack — .52s slide at partial opacity, then cards
/// at 15% for a further .52s+stagger+.55s — was the washed-out
/// ghosting in Dx's build-89 video, ~1.4s to a readable page).
/// Page slide .28s, cards rise ≤10pt opaque from frame one with
/// ≤.08s total stagger, everything settled by ~.34s.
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
    /// Cached for 1s: every icon/shine/carousel loop used to
    /// enumerate all windows every 400ms — dozens of polls a
    /// second on the main thread during page transitions.
    private static var sheetCache = false
    private static var sheetCacheAt = Date.distantPast
    static var sheetPresented: Bool {
        let now = Date()
        if now.timeIntervalSince(sheetCacheAt) < 1 { return sheetCache }
        sheetCacheAt = now
        sheetCache = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .contains { $0.rootViewController?.presentedViewController != nil }
        return sheetCache
    }
    static func waitWhileSheetPresented() async {
        while sheetPresented && !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }
    }
    static var pageStyle: String {
        UserDefaults.standard.string(forKey: "motionPageStyle") ?? "slide"
    }
    // Website curve shapes, native durations: the site's .52s
    // slide runs on a snapshot, so it reads fast; the same .52s
    // on a live heavy page reads as lag. Same beziers, snappier.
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

/// Subpage entry: identity. The system push already slides the
/// page; any extra whole-page fade/scale stacks a second motion
/// on it and ghosts the cards underneath.
struct PageEntryOnce: ViewModifier {
    func body(content: Content) -> some View { content }
}

/// Card entrance, build 90: transform-only and always opaque.
/// The old version held cards at 15% opacity until the .52s page
/// slide finished, then faded them in over .55s — the washed-out
/// ghost page in Dx's video. Now a card is fully readable on the
/// first frame and merely rises 10pt, starting immediately with
/// at most .08s of stagger, settled by ~.34s. No scale (scaled
/// text blurs and labels overlap neighbouring rows mid-flight).
/// Plays on mount only: tab pages unmount when left, so mounting
/// IS the activation — the old static activation stamps, elapsed
/// maths and activation/envActive replays only added double
/// restarts (e.g. Home re-ghosting when the intro lifted).
struct StaggeredEntry: ViewModifier {
    let index: Int
    var replay: Int? = nil
    @Environment(\.entranceEnabled) private var entranceEnabled
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance && (entranceEnabled || replay != nil)
        content
            .offset(y: shown || !enabled ? 0 : 10)
            .onAppear { play() }
            .onChange(of: replay) { _, _ in
                shown = false; play()
            }
    }
    private func play() {
        guard MotionPrefs.entrance, entranceEnabled || replay != nil else {
            shown = true; return
        }
        let delay = Double(min(max(index, 0), 4)) * 0.02
        withAnimation(MotionPrefs.entranceCurve.delay(delay)) { shown = true }
    }
}
extension View {
    func staggeredEntry(_ index: Int, replay: Int? = nil) -> some View {
        modifier(StaggeredEntry(index: index, replay: replay))
    }
}

/// Scroll reveal, build 90: no GeometryReader per row (each one
/// fired state updates on every scroll frame and during page
/// transitions), no opacity-0 start, no reverse-hide when a row
/// scrolls back below the fold (that left blank cards on the way
/// back up). Lazy containers build rows as they near the
/// viewport, so onAppear is the trigger; rows in a plain VStack
/// settle unseen and are simply present when scrolled to —
/// never blank, never ghosted. Opaque rise/side-slide only.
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
                    y: shown || !enabled ? 0 : (side ? 0 : 12))
            .onAppear {
                guard enabled else { shown = true; return }
                let delay = Double(min(max(index, 0), 4)) * 0.02
                withAnimation(MotionPrefs.revealCurve.delay(delay)) { shown = true }
            }
    }
}
extension View {
    func scrollReveal(_ index: Int = 0, side: Bool = false) -> some View {
        modifier(ScrollReveal(index: index, side: side))
    }
}

/// Settings row entrance, build 90: opaque 8pt rise on mount,
/// stagger capped at .08s total. Settings unmounts when its tab
/// is left, so mount is the replay; returning from a pushed
/// subpage keeps rows settled instead of re-ghosting them (the
/// old static stamp + activation replay + opacity 0 did both).
struct SettingsRowEntry: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.entrance
        content
            .offset(y: shown || !enabled ? 0 : 8)
            .onAppear {
                guard enabled else { shown = true; return }
                let delay = Double(min(max(index, 0), 5)) * 0.016
                withAnimation(MotionPrefs.settingsRowCurve.delay(delay)) { shown = true }
            }
    }
}
/// Reveal on appear, build 90: opaque 10pt rise, capped stagger,
/// once. Was opacity 0 + .75s curve + up to .4s delay, so lazy
/// rows sat invisible after being built.
struct RevealOnAppear: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let enabled = MotionPrefs.reveal
        content
            .offset(y: shown || !enabled ? 0 : 10)
            .onAppear {
                guard enabled else { shown = true; return }
                let delay = Double(min(max(index, 0), 4)) * 0.02
                withAnimation(MotionPrefs.revealCurve.delay(delay)) { shown = true }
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
        // Per-row opaque rise in visual order; Settings remounts
        // per tab visit, so the entry replays naturally.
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
        // No .animation on fraction: a .3s linear chase restarted
        // every scroll frame, so the bar trailed the finger and
        // kept the display link busy after scrolling stopped.
        .onReceive(NotificationCenter.default.publisher(for: .scrollProgress)) { n in
            guard let info = n.userInfo, let v = info["f"] as? CGFloat,
                  abs(v - fraction) > 0.002 || (v == 0) != (fraction == 0)
            else { return }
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
    /// Quantized: reports only on a real change, not per frame.
    func scrollProgressTracking(page: Int? = nil) -> some View {
        modifier(ScrollProgressTracking(page: page))
    }
}
struct ScrollProgressTracking: ViewModifier {
    var page: Int? = nil
    @State private var last: CGFloat = -1
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGFloat.self) { geo in
                let maxY = max(1, geo.contentSize.height - geo.containerSize.height)
                return max(0, min(1, (geo.contentOffset.y + geo.contentInsets.top) / maxY))
            } action: { _, f in
                guard abs(f - last) > 0.002 else { return }
                last = f
                var info: [String: Any] = ["f": f]
                if let page { info["page"] = page }
                NotificationCenter.default.post(name: .scrollProgress, object: nil,
                                                userInfo: info)
            }
        } else { content }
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
    @State private var lastY: CGFloat = -100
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
        // Quantized to 2pt: was two notifications per scroll frame.
        guard abs(y - lastY) >= 2 else { return }
        lastY = y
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

/// Animated symbol with the website's per-icon idle motions
/// (rock/type/spin/bell/pin/heart/db/flip) as brief cycles with
/// long rests, plus the pop entrance when `popIndex` is set.
/// Loops run only while the owning page is selected, uncovered
/// and the app is active, so nothing animates offscreen.
struct AnimatedSymbol: View {
    let symbol: String
    var popIndex: Int? = nil
    var popReplay: Int? = nil
    var pageActive: Bool = true
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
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
            && scenePhase == .active
    }
    var body: some View {
        Image(systemName: symbol)
            .scaleEffect(popScale * idleScale)
            .scaleEffect(x: kind == "flip" && enabled && phase ? 0.82 : 1,
                         y: idleScaleY)
            .rotationEffect(.degrees(popRotation + idleRotation))
            .offset(y: idleOffsetY)
            .onAppear { playPop() }
            .onChange(of: popReplay) { _, _ in
                popped = false; playPop()
            }
            // Idle loop as a cancellable task keyed ONLY on whether
            // it may run. It used to include the page activation,
            // so every tab tap restarted every icon loop (plus its
            // stagger sleep) in the middle of the page transition.
            .task(id: enabled) { await idleLoop() }
            .allowsHitTesting(false)
    }
    /// Icon pop: scale .7 rotate -6 → 1, .32s, stagger capped
    /// at .08s, starting on mount with the row rise — not after
    /// the page transition (icons sat at 40% size, tilted, for
    /// up to ~.95s). No shared static stamp across pages.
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
    /// Idle cycle: brief .5s out/back, then a long rest, so at
    /// any moment almost every icon is still and the display
    /// link can idle. Sheet state is checked once per cycle
    /// (cached), never polled.
    private func idleLoop() async {
        phase = false
        guard enabled else { return }
        let stagger = Double((popIndex ?? 0) % 5) * 0.18
        try? await Task.sleep(nanoseconds: UInt64(stagger * 1_000_000_000))
        while !Task.isCancelled {
            if MotionPrefs.sheetPresented {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                continue
            }
            if kind == "spin" {
                withAnimation(.linear(duration: 1.2)) { spinAngle += 360 }
                try? await Task.sleep(nanoseconds: 1_200_000_000)
            } else {
                withAnimation(.easeInOut(duration: 0.5)) { phase = true }
                try? await Task.sleep(nanoseconds: 500_000_000)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.5)) { phase = false }
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            try? await Task.sleep(nanoseconds: 3_400_000_000)
        }
        phase = false
    }
    private var idleScale: CGFloat {
        guard enabled, phase else { return 1 }
        switch kind {
        case "heart": return 1.10
        case "pin": return 1.08
        default: return 1
        }
    }
    private var idleScaleY: CGFloat {
        guard enabled, phase else { return 1 }
        switch kind {
        case "type": return 1.10
        case "db": return 0.88
        default: return 1
        }
    }
    private var idleRotation: Double {
        guard enabled else { return 0 }
        switch kind {
        case "rock": return phase ? -6 : 0
        case "bell": return phase ? 8 : 0
        case "spin": return spinAngle
        default: return 0
        }
    }
    private var idleOffsetY: CGFloat {
        guard enabled, phase else { return 0 }
        switch kind {
        case "type": return -2
        case "pin": return -3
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
    @Environment(\.scenePhase) private var scenePhase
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
            .task(id: "\(pageActive)-\(envActive)-\(iconsOn)-\(reduceAll)-\(systemReduce)-\(scenePhase)") {
                sweep = false
                guard iconsOn, !reduceAll, !systemReduce, pageActive, envActive,
                      scenePhase == .active else { return }
                try? await Task.sleep(nanoseconds: UInt64(Double(index % 5) * 0.3 * 1_000_000_000))
                while !Task.isCancelled {
                    if MotionPrefs.sheetPresented {
                        try? await Task.sleep(nanoseconds: 2_000_000_000)
                        continue
                    }
                    withAnimation(.easeInOut(duration: 0.6)) { sweep = true }
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    withAnimation(.easeOut(duration: 0.15)) { sweep = false }
                    // Long rest: only a tile or two shines at once.
                    try? await Task.sleep(nanoseconds: 5_500_000_000)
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
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { open = false }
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
                            .animation(.spring(response: 0.32, dampingFraction: 0.85)
                                .delay(Double(min(idx, 4)) * 0.03))
                        : .opacity)
                }
            }
            Button {
                if MotionPrefs.floating {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { open.toggle() }
                } else { open.toggle() }
            } label: {
                Image(systemName: open ? "xmark" : "plus")
                    .font(AppFont.ui(size: 20, weight: .bold)).foregroundStyle(.white)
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
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    if MotionPrefs.floating {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { open = true }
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
