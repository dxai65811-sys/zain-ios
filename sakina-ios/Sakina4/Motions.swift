import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Website motion system (`lry-ysy-skyn`) ported natively.
/// Build 106: entrance re-armed after tab switch (scroll
/// arrivals animate, first screen settled), no safety-timer
/// reveal (actual visibility only), entrance switch = first
/// screen / reveal switch = scroll arrival on tab pages,
/// gold progress strip removed (106), settings rows opaque on
/// scroll arrival. Build 105 (18 build-104 audit problems):
/// page transition .52s opaque transform-only in RootView;
/// card entrance/reveal triggered by REAL scroll visibility
/// (onScrollVisibilityChange on iOS 18, appear/disappear on
/// iOS 17), never by lazy-row build, with stagger delay only
/// for the first screen (index <= 5, max .275s) so no card
/// sits blank ~1.1s while scrolling; fast-scroll arrivals
/// appear settled; settings icons/shine register on the
/// shared 30fps clock only while their row is actually
/// visible; one merged scroll tracker per page feeds bar
/// hide/show + progress; switches are honest (entrance
/// switch alone arms settings rows, page switch alone arms
/// the page transition + tooltip).
/// Cached motion-switch reads: MotionPrefs.on() runs in
/// body/animation modifiers for nearly every row and card,
/// and each call was two UserDefaults reads. Values are
/// cached and invalidated by
/// UserDefaults.didChangeNotification (fires for in-process
/// @AppStorage writes), so a switch flip is seen on the next
/// render; system Reduce Motion is still checked live on
/// every call.
enum MotionDefaultsCache {
    private static let lock = NSLock()
    private static var values: [String: Bool] = [:]
    private static var pageStyleValue: String?
    private static var observer: NSObjectProtocol?
    private static func ensureObserver() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil, queue: nil) { _ in
            lock.lock()
            values.removeAll()
            pageStyleValue = nil
            lock.unlock()
        }
    }
    static func bool(_ key: String, default fallback: Bool) -> Bool {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let hit = values[key] { return hit }
        let value = UserDefaults.standard.object(forKey: key) as? Bool
            ?? fallback
        values[key] = value
        return value
    }
    static var pageStyle: String {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let pageStyleValue { return pageStyleValue }
        let value = UserDefaults.standard.string(forKey: "motionPageStyle")
            ?? "slide"
        pageStyleValue = value
        return value
    }
}

enum MotionPrefs {
    /// System Reduce Motion is authoritative alongside the app
    /// switch, checked live; the stored switches are cached
    /// (see MotionDefaultsCache).
    static func on(_ key: String) -> Bool {
        if UIAccessibility.isReduceMotionEnabled { return false }
        if MotionDefaultsCache.bool("motionReduceAll", default: false) {
            return false
        }
        return MotionDefaultsCache.bool(key, default: true)
    }
    static var hapticsOn: Bool {
        MotionDefaultsCache.bool("haptics", default: true)
    }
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
    /// Bar indicator slide + tooltip (build 106): their OWN
    /// switch, not the page-motion switch (page off must not
    /// freeze the bar) and not bar-hide (bar always visible
    /// must still slide). Default on; Reduce Motion gates it
    /// like every switch. No settings row yet — key is ready
    /// for one, and @AppStorage("motionBar") reads it live.
    static var bar: Bool { on("motionBar") }
    /// Switch mapping: the qibla needle is a live sensor
    /// motion, not a card entrance, and the recitation ayah
    /// highlight is not a rolling counter. They get their own
    /// keys (default on, gated by Reduce Motion like every
    /// switch) so turning card entrances or counters off does
    /// not freeze the compass or the ayah follow.
    static var compass: Bool { on("motionCompass") }
    static var ayahFollow: Bool { on("motionAyahFollow") }
    static var reduceAll: Bool {
        MotionDefaultsCache.bool("motionReduceAll", default: false)
            || UIAccessibility.isReduceMotionEnabled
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
    static var presentedDepth: Int { sheetState.depth }
    /// Presented-chain depth plus the depth of a sheet that is
    /// currently DISMISSING. `presentedDepth` alone drops the
    /// moment dismissal starts, so an entrance checking only
    /// depth played underneath the still-visible closing sheet
    /// (build 97); `dismissingDepth` keeps that cover visible
    /// to the wait until it has actually lifted.
    static var sheetState: (depth: Int, dismissingDepth: Int) {
        var depth = 0
        var dismissingDepth = 0
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                var vc = window.rootViewController
                var chain = 0
                while let presented = vc?.presentedViewController {
                    if presented.isBeingDismissed {
                        dismissingDepth = max(dismissingDepth, chain + 1)
                        break
                    }
                    chain += 1
                    vc = presented
                }
                depth = max(depth, chain)
            }
        }
        return (depth, dismissingDepth)
    }
    /// Sheet depth from the shared monitor when it is running
    /// (cheap, already polled); a fresh window walk only when
    /// nobody retains the monitor.
    static var currentSheetDepth: Int {
        SheetMonitor.shared.isRunning
            ? SheetMonitor.shared.depth : presentedDepth
    }
    /// Waits until no sheet covers the caller. `ownDepth` is the
    /// caller's sheetDepth environment value: content inside one
    /// sheet (ownDepth 1) only waits for a sheet presented over
    /// IT, instead of freezing its own icons (audit BIG2).
    /// The default is 1, not 0: the audio waveform/equaliser
    /// loops (Sections.swift) call this without a depth, and
    /// with 0 they waited forever inside their own sheet — dead
    /// in exactly the place they should move. Root-page callers
    /// that must pause under any sheet pass ownDepth: 0
    /// explicitly (home carousel). The monitor is retained only
    /// for the duration of an actual wait, so an uncovered
    /// caller starts no timer at all.
    /// Returns true if it actually waited (a sheet was covering
    /// the caller, or was dismissing when first checked).
    @discardableResult
    static func waitWhileSheetPresented(ownDepth: Int = 1) async -> Bool {
        // Fresh walk, not the monitor's polled depth: the
        // monitor can lag a just-presented (or just-dismissing)
        // sheet by its poll interval, and a stale depth at or
        // below ownDepth used to end this wait immediately
        // under a real cover (build 97).
        func covered() -> Bool {
            let state = sheetState
            return state.depth > ownDepth
                || state.dismissingDepth > ownDepth
        }
        guard covered() else { return false }
        SheetMonitor.shared.retain()
        defer { SheetMonitor.shared.release() }
        // While the monitor still reports a cover, sleep on
        // its polled depth instead of every waiting card
        // walking the window chain every 150ms (dozens of
        // walks per second under a sheet). The fresh walk
        // runs only once the monitor says uncovered, which
        // is exactly when the dismissing-sheet state the
        // monitor cannot see must be checked.
        while !Task.isCancelled {
            if SheetMonitor.shared.depth <= ownDepth,
               !covered() { break }
            try? await Task.sleep(nanoseconds: 400_000_000)
        }
        return true
    }
    /// Interruptible sleep for animation loops: returns false as
    /// soon as a sheet covers the caller (checked every 150ms) or
    /// the task is cancelled, so a loop mid-cycle can snap to rest
    /// instead of finishing its cycle under the sheet (the old
    /// crescent kept tilting ~5.2s under a sheet).
    @discardableResult
    static func sleepUnlessCovered(seconds: Double, ownDepth: Int = 0) async -> Bool {
        var remaining = seconds
        while remaining > 0 {
            if Task.isCancelled || currentSheetDepth > ownDepth { return false }
            let step = min(remaining, 0.4)
            try? await Task.sleep(nanoseconds: UInt64(step * 1_000_000_000))
            remaining -= step
        }
        return !Task.isCancelled && currentSheetDepth <= ownDepth
    }
    static var pageStyle: String { MotionDefaultsCache.pageStyle }
    // Website curve shapes AND durations, exact (build 93):
    // page .52 cubic(.32,.72,.24,1); entrance GSAP back.out(1.55)
    // .65 (easeOutBack cubic approx); reveal power3.out .75;
    // settingsRow .5 cubic(.32,.9,.3,1); iconPop .55
    // cubic(.32,1.4,.4,1); press .18 cubic(.34,1.56,.64,1);
    // bar .45 + opacity .35; indicator .52 cubic(.34,1.3,.64,1);
    // toast .34; sheet .32.
    static var pageCurve: Animation { .timingCurve(0.32, 0.72, 0.24, 1, duration: 0.52) }
    static var entranceCurve: Animation { .timingCurve(0.175, 0.885, 0.32, 1.275, duration: 0.65) }
    static var revealCurve: Animation { .timingCurve(0.22, 1, 0.36, 1, duration: 0.75) } // power3.out
    static var settingsRowCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.5) }
    static var iconPopCurve: Animation { .timingCurve(0.32, 1.4, 0.4, 1, duration: 0.55) }
    static var pressCurve: Animation { .timingCurve(0.34, 1.56, 0.64, 1, duration: 0.18) }
    static var barCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.45) }
    static var indicatorCurve: Animation { .timingCurve(0.34, 1.3, 0.64, 1, duration: 0.52) }
    static var toastCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.34) }
    static var sheetCurve: Animation { .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.32) }
    /// Present/dismiss a sheet with the website .32 curve.
    /// SwiftUI has no sheet-duration API on iOS 17, so the curve
    /// is supplied as the presentation transaction animation at
    /// the call site (withAnimation around the state change);
    /// page-motion off / Reduce Motion presents instantly.
    static func presentSheet(_ body: () -> Void) {
        perform("motionPage", sheetCurve, body)
    }
    /// Top safe-area inset of the key window (iOS 17 scroll
    /// reporter baseline; 0 when no window is up yet).
    static var topSafeInset: CGFloat {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows where window.isKeyWindow {
                return window.safeAreaInsets.top
            }
        }
        return 0
    }
    static var bottomSafeInset: CGFloat {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows where window.isKeyWindow {
                return window.safeAreaInsets.bottom
            }
        }
        return 0
    }
}

/// One shared sheet-depth monitor for the whole app, publishing
/// only on change. Views compare `depth` against their
/// sheetDepth environment value: covered only when depth > own
/// depth, so a sheet's own content keeps moving. Build 95
/// audit: no perpetual 250ms poll — the timer runs only while
/// subscribed AND the app is active (lifecycle observers stop/
/// restart it), polls fast (.2s) only while a sheet is up or
/// just changed, and idles at 1.5s otherwise (build 97; a new sheet is
/// still caught within that idle step, and entrances walk
/// the window chain fresh instead of trusting this poll),
/// with tolerance so
/// the system can coalesce wakeups. RootView no longer retains
/// it unconditionally; subscribers retain only while they
/// actually need depth (icons while able to move, entrance
/// waits while covered, RootView while the bar is hidden).
final class SheetMonitor: ObservableObject {
    static let shared = SheetMonitor()
    @Published private(set) var depth = 0
    private var timer: Timer?
    private var subscribers = 0
    private var lastChange = Date.distantPast
    private var lifecycleObservers: [NSObjectProtocol] = []
    var isRunning: Bool { timer != nil }
    private init() { }
    func retain() {
        subscribers += 1
        guard subscribers == 1 else { return }
        depth = MotionPrefs.presentedDepth
        lastChange = Date()
        let center = NotificationCenter.default
        lifecycleObservers = [
            center.addObserver(
                forName: UIApplication.willResignActiveNotification,
                object: nil, queue: .main) { [weak self] _ in
                self?.stopTimer()
            },
            center.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil, queue: .main) { [weak self] _ in
                guard let self, self.subscribers > 0 else { return }
                self.depth = MotionPrefs.presentedDepth
                self.lastChange = Date()
                self.schedule()
            },
        ]
        schedule()
    }
    func release() {
        subscribers = max(0, subscribers - 1)
        guard subscribers == 0 else { return }
        stopTimer()
        for observer in lifecycleObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        lifecycleObservers = []
    }
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    private func schedule() {
        stopTimer()
        guard subscribers > 0,
              UIApplication.shared.applicationState == .active else { return }
        // Fast only around a sheet transition / while covered
        // (dismiss must unpause promptly); slow idle check for
        // a newly presented sheet otherwise.
        let fast = depth > 0 || Date().timeIntervalSince(lastChange) < 1.5
        let interval = fast ? 0.2 : 1.5
        let t = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.timer = nil
            let d = MotionPrefs.presentedDepth
            if d != self.depth {
                self.depth = d
                self.lastChange = Date()
            }
            self.schedule()
        }
        t.tolerance = fast ? interval * 0.25 : 0.4
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
}

/// Per-icon motion channel: each live icon observes
/// ONLY its own channel, so the shared 30fps clock does
/// not redraw every retained icon. The clock writes
/// `localElapsed` only while this icon is inside a moving
/// window (plus one final rest frame), so icons in their rest
/// phase, under a sheet, or with motion off cost no redraws.
final class IconMotionChannel: ObservableObject {
    @Published private(set) var localElapsed: Double = 0
    fileprivate var key = ""
    fileprivate var delay: Double = 0
    fileprivate var period: Double = 3.8
    fileprivate var windows: [(Double, Double)] = [(0, 0.44)]
    fileprivate var continuous = false
    fileprivate var epoch: Double = 0
    fileprivate var wasMoving = false
    /// Last published localElapsed, so a continuous channel
    /// (bar gear) can be capped below the 30fps frame rate.
    fileprivate var lastPublished: Double = -1
    fileprivate func publish(_ value: Double) {
        if abs(value - localElapsed) > 0.0001 { localElapsed = value }
    }
}

/// One shared motion clock for every settings icon, shine and
/// selected bar icon (build 93; channels + session epochs in
/// build 94). A single 30fps timer runs only while at least one
/// icon is registered as able to move; views register only when
/// visible, page-active, uncovered by a sheet, scene-active and
/// their switch is on, and unregister otherwise — so motion off
/// / covered / hidden stops the timer instead of freezing a
/// publish loop. Phase is measured from the appearance session
/// (`key`: one tab activation, one sheet presentation, or one
/// demo replay), not from app launch: the first icon of a
/// session sets the epoch, lazy rows joining later inherit it
/// and are already cycling like the website DOM, and the epoch
/// is dropped when the session's last icon unregisters.
final class IconMotionClock {
    static let shared = IconMotionClock()
    private var timer: Timer?
    private var lastTick = Date()
    private(set) var elapsed: Double = 0
    private var channels: [ObjectIdentifier: IconMotionChannel] = [:]
    private var sessionEpoch: [String: Double] = [:]
    private var sessionRefs: [String: Int] = [:]
    /// Epochs survive a sheet covering the page (all icons
    /// unregister, then re-register on close): phase continues
    /// instead of restarting from zero after every sheet.
    private var sessionReleasedAt: [String: Date] = [:]
    private init() { }

    func register(_ channel: IconMotionChannel, key: String,
                  delay: Double, period: Double,
                  windows: [(Double, Double)],
                  continuous: Bool = false) {
        let id = ObjectIdentifier(channel)
        if channels[id] != nil {
            // Re-registration (index/replay change): keep the
            // session epoch when the key is unchanged.
            if channel.key != key {
                releaseSession(channel.key)
                channel.epoch = retainSession(key)
                channel.key = key
            }
        } else {
            channel.key = key
            channel.epoch = retainSession(key)
            channels[id] = channel
        }
        channel.delay = delay
        channel.period = period
        channel.windows = windows
        channel.continuous = continuous
        channel.wasMoving = false
        channel.lastPublished = -1
        // Land on the correct phase immediately (lazy row joining
        // a running session), even if that phase is rest.
        channel.publish(max(0, elapsed - channel.epoch))
        startTimerIfNeeded()
    }

    func unregister(_ channel: IconMotionChannel) {
        let id = ObjectIdentifier(channel)
        guard channels.removeValue(forKey: id) != nil else { return }
        releaseSession(channel.key)
        channel.wasMoving = false
        if channels.isEmpty {
            timer?.invalidate()
            timer = nil
        }
    }

    private func retainSession(_ key: String) -> Double {
        // Prune epochs idle for over a minute (tab epochs are
        // single-use; sheet-covered page epochs are reused).
        let cutoff = Date().addingTimeInterval(-60)
        for (k, at) in sessionReleasedAt where at < cutoff
            && (sessionRefs[k] ?? 0) == 0 {
            sessionReleasedAt.removeValue(forKey: k)
            sessionEpoch.removeValue(forKey: k)
        }
        sessionRefs[key, default: 0] += 1
        sessionReleasedAt.removeValue(forKey: key)
        if let epoch = sessionEpoch[key] { return epoch }
        sessionEpoch[key] = elapsed
        return elapsed
    }
    private func releaseSession(_ key: String) {
        guard let n = sessionRefs[key] else { return }
        if n <= 1 {
            sessionRefs.removeValue(forKey: key)
            sessionReleasedAt[key] = Date()
        } else {
            sessionRefs[key] = n - 1
        }
    }

    private func startTimerIfNeeded() {
        guard !channels.isEmpty else { return }
        // A newly registered icon may be mid-window while the
        // clock sleeps until the next resting wake: tick now.
        timer?.invalidate()
        timer = nil
        lastTick = Date()
        scheduleTick(after: 1.0 / 30.0)
    }
    /// One-shot chain: 30fps only while some icon is inside a
    /// moving window; while every icon rests, sleep until the
    /// next window opens instead of waking 30x/s to publish
    /// nothing (build 95 perpetual-timer fix).
    private func scheduleTick(after interval: Double) {
        let t = Timer(timeInterval: max(0.001, interval),
                      repeats: false) { [weak self] _ in
            self?.timer = nil
            self?.tick()
        }
        // Resting sleeps may coalesce; moving frames may not.
        t.tolerance = interval > 0.1 ? 0.05 : 0.002
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    private func nextWakeDelay() -> Double {
        // No .5s cap: while every icon rests, sleep straight to
        // the next window/delay instead of waking twice a second
        // to publish nothing (build 95 audit). tick() advances
        // elapsed by the real dt, so a long sleep stays in phase.
        // Build 105: continuous channel (bar gear) also runs
        // at the full 30fps — 15/20fps read as judder next to
        // the website (audit MED4). Only VISIBLE icons are
        // registered, so the cost stays bounded.
        var best = Double.infinity
        for channel in channels.values {
            if channel.continuous {
                best = min(best, 1.0 / 30.0)
                continue
            }
            let local = max(0, elapsed - channel.epoch)
            let t = local - channel.delay
            if t < 0 { best = min(best, -t); continue }
            let f = t.truncatingRemainder(dividingBy: channel.period)
                / channel.period
            if channel.windows.contains(where: { f >= $0.0 && f <= $0.1 }) {
                return 1.0 / 30.0
            }
            for w in channel.windows {
                let delta = w.0 > f ? (w.0 - f) * channel.period
                    : (1 - f + w.0) * channel.period
                best = min(best, delta)
            }
        }
        return best.isFinite ? max(1.0 / 30.0, best) : 1.0
    }

    private func tick() {
        let now = Date()
        let dt = now.timeIntervalSince(lastTick)
        lastTick = now
        // Build 105: no scroll freeze (audit MED4 — icons
        // froze mid-scroll then jumped). Only visible icons
        // are registered, and each publishes only its own
        // channel, so scrolling stays smooth.
        guard dt > 0 else {
            if !channels.isEmpty { scheduleTick(after: 1.0 / 30.0) }
            return
        }
        // Long dt is a resting sleep (or suspension): phase is
        // wall-clock, so advance by all of it instead of
        // discarding it and lagging behind real time.
        elapsed += dt
        for channel in channels.values {
            let local = max(0, elapsed - channel.epoch)
            let moving: Bool
            if channel.continuous {
                moving = true
            } else if let f = Self.cycle(elapsed: local,
                                          delay: channel.delay,
                                          period: channel.period) {
                moving = channel.windows.contains { f >= $0.0 && f <= $0.1 }
            } else {
                moving = false
            }
            if channel.continuous {
                if local - channel.lastPublished >= 1.0 / 30.0 {
                    channel.lastPublished = local
                    channel.publish(local)
                }
            } else if moving || channel.wasMoving {
                channel.publish(local)
            }
            channel.wasMoving = moving
        }
        if !channels.isEmpty { scheduleTick(after: nextWakeDelay()) }
    }

    /// Keyframe interpolation with ease-in-out between points,
    /// matching CSS keyframes (points are (fraction, value)).
    static func key(_ points: [(Double, Double)], _ f: Double) -> Double {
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
    /// `elapsed` is session-local (see IconMotionChannel).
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
            if dt > 0.001 && dt < 0.25 && delta <= 120 {
                if delta > 2 {
                    scrollingUntil = now.addingTimeInterval(0.22)
                }
                // Build 106: 900pt/s was an ordinary flick;
                // only a real fling (~1800pt/s) settles cards.
                if delta / CGFloat(dt) > 1800 {
                    fastUntil = now.addingTimeInterval(0.18)
                }
            }
        }
        lastY = y
        lastAt = now
    }
    var isFastScrolling: Bool { Date() < fastUntil }
    /// Any recent scroll movement (build 99): icon clock
    /// pauses while the user is scrolling, so the bar gear
    /// and settings icons do not spin/redraw under the finger.
    private var scrollingUntil = Date.distantPast
    var isScrolling: Bool { Date() < scrollingUntil }
    /// Tab switch / page open: the shared lastY belongs to the
    /// previous page; without this the first offset report of
    /// the new page can read as a fast scroll and suppress its
    /// entrance/reveal (build 95).
    func reset() {
        lastY = nil
        fastUntil = .distantPast
    }
}

/// Motion defaults migration (build 94): fill in switches that
/// were never stored, exactly once — never overwrite a stored
/// choice. The v93 version forced every motion switch and
/// haptics back on and reduce-all off, silently undoing a
/// deliberate off (including haptics) on upgrade. System Reduce
/// Motion is always respected regardless. Run from the App
/// init, before any view reads the defaults.
enum MotionMigration {
    /// Shared key name: the full-reset code (SettingsPages
    /// resetAllAppData, removePersistentDomain) wipes this flag
    /// with every other default, so the flag alone cannot stop
    /// the v95 repair re-running after a reset and force-
    /// enabling motion the user turned off post-reset (build 95
    /// audit BIG1). The durable marker is therefore a file in
    /// Application Support, which that reset does not delete
    /// (it clears defaults, caches, temp and audio downloads).
    /// The defaults flag is kept as a second copy / for the
    /// reset owner to preserve if it ever scopes the wipe.
    static let v95FlagKey = "motionDefaultsV95"
    private static var v95MarkerURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory,
                                 in: .userDomainMask).first?
            .appendingPathComponent("motionDefaultsV95.done")
    }
    private static var v95Done: Bool {
        if UserDefaults.standard.bool(forKey: v95FlagKey) { return true }
        guard let url = v95MarkerURL else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }
    private static func markV95Done() {
        // Defaults only (build 102): the marker FILE write
        // is verifyMigrationMarker's job, off the launch
        // path — atomic writes + retries in App.init could
        // stall cold launch before the first frame.
        UserDefaults.standard.set(true, forKey: v95FlagKey)
    }
    static func runOnce() {
        let defaults = UserDefaults.standard
        // Build 95 one-time repair: Dx reported NO motion at
        // all in builds 93/94. The v94 migration only filled
        // missing keys, so switches stored OFF by an older
        // build (or reduce-all stored ON) stayed off and the
        // whole motion system was dead on his phone. Turn every
        // motion switch ON and reduce-all OFF exactly once;
        // after this the switches are his again — including
        // after a full data reset, which must not re-arm this
        // repair (see v95FlagKey). System Reduce Motion is
        // still respected everywhere regardless.
        if !v95Done {
            markV95Done()
            for key in ["motionPage", "motionScroll", "motionEntrance",
                        "motionIcons", "motionCrescent", "motionRolling",
                        "motionCarousel", "motionDrag", "motionFloating",
                        "motionPress", "motionToasts", "motionAudio",
                        "motionReveal", "motionBarHide", "motionBar",
                        "motionCompass",
                        "motionAyahFollow"] {
                defaults.set(true, forKey: key)
            }
            defaults.set(false, forKey: "motionReduceAll")
        } else if !defaults.bool(forKey: v95FlagKey) {
            // Marker survived a reset that wiped the flag:
            // restore the flag copy WITHOUT touching switches.
            defaults.set(true, forKey: v95FlagKey)
        }
        guard !defaults.bool(forKey: "motionDefaultsV94") else { return }
        defaults.set(true, forKey: "motionDefaultsV94")
        for key in ["motionPage", "motionScroll", "motionEntrance",
                    "motionIcons", "motionCrescent", "motionRolling",
                    "motionCarousel", "motionDrag", "motionFloating", "motionPress",
                    "motionToasts", "motionAudio", "motionReveal",
                    "motionBarHide", "motionBar", "motionCompass",
                    "motionAyahFollow",
                    "haptics"] where defaults.object(forKey: key) == nil {
            defaults.set(true, forKey: key)
        }
        if defaults.object(forKey: "motionReduceAll") == nil {
            defaults.set(false, forKey: "motionReduceAll")
        }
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
/// Appearance-session key for icon phase (build 94): RootView
/// sets one per tab activation, PresentedSheetContent one per
/// sheet presentation. Icons sharing a key share an epoch.
private struct MotionEpochKey: EnvironmentKey {
    static let defaultValue = "root"
}
/// Optional toast center for sheet overlays: optional so a
/// sheet presented outside RootView's environment renders
/// without toasts instead of crashing on a missing
/// @EnvironmentObject.
private struct ToastCenterKey: EnvironmentKey {
    static let defaultValue: ToastCenter? = nil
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
    var motionEpochKey: String {
        get { self[MotionEpochKey.self] }
        set { self[MotionEpochKey.self] = newValue }
    }
    var toastCenter: ToastCenter? {
        get { self[ToastCenterKey.self] }
        set { self[ToastCenterKey.self] = newValue }
    }
}
extension View {
    func pageActivation(_ value: Int) -> some View {
        environment(\.pageActivation, value)
    }
    /// Apply to the ROOT of every sheet/full-screen-cover
    /// content so its icons/loops know they are the presented
    /// layer, not the covered page. Nested sheets stack: each
    /// application adds one level.
    func presentedSheetContent() -> some View {
        modifier(PresentedSheetContent())
    }
    /// Pushed subpage: show the tab bar again on push (only
    /// tab-root scroll views report offsets). Apply to pushed
    /// destination roots.
    func subpageBarReset() -> some View {
        modifier(SubpageTopMask())
            .onAppear {
                NotificationCenter.default.post(name: .subpagePushed, object: nil)
            }
    }
}
/// Opaque top-safe-area mask for pushed subpages (build 99):
/// the root mask sits under the navigation stack, so subpage
/// content clipped under the status bar.
struct SubpageTopMask: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            Theme.bg(scheme)
                .frame(height: MotionPrefs.topSafeInset)
                .frame(maxWidth: .infinity)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
struct PresentedSheetContent: ViewModifier {
    @Environment(\.sheetDepth) private var depth
    @Environment(\.motionEpochKey) private var epochKey
    @Environment(\.toastCenter) private var toasts
    /// One epoch per presentation, so sheet icons phase from
    /// the sheet opening, not from the covered page.
    @State private var token = UUID().uuidString
    func body(content: Content) -> some View {
        content
            .environment(\.sheetDepth, depth + 1)
            // The sheet is the active layer: it must not inherit
            // pageIsActive == false from the covered page (that
            // froze the audio waveform/equaliser, countdowns and
            // icon idle inside their own sheet). Loops that must
            // also pause under a NESTED sheet gate on
            // SheetMonitor.depth > sheetDepth.
            .environment(\.pageIsActive, true)
            .environment(\.motionEpochKey, epochKey + "/" + token)
            // Toasts (incl. undo) render inside the sheet too:
            // the root overlay sits under the presented sheet, so
            // a toast fired from a sheet was invisible until it
            // closed and its undo expired unseen. Nested sheets
            // stack their own overlay; only the topmost shows.
            .overlay(alignment: .bottom) {
                if let toasts { ToastOverlay(toasts: toasts) }
            }
    }
}
/// Pushed subpages use the page transition only; entranceEnabled
/// false suppresses card stagger during a push.
/// Shared row visibility (build 99, BIG5): the row's single
/// entrance gate publishes this; icon pop/idle/shine inside
/// read it instead of each running its own GeometryReader
/// gate (was 3-4 measurement gates per settings row).
private struct RowVisibleKey: EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var rowVisible: Bool {
        get { self[RowVisibleKey.self] }
        set { self[RowVisibleKey.self] = newValue }
    }
}
private struct EntranceEnabledKey: EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var entranceEnabled: Bool {
        get { self[EntranceEnabledKey.self] }
        set { self[EntranceEnabledKey.self] = newValue }
    }
}
/// True inside an already-animating entrance container, so
/// nested entrances stay settled (no double animation,
/// e.g. reading-section head inside its row entry).
private struct InsideEntranceKey: EnvironmentKey {
    static let defaultValue = false
}
extension EnvironmentValues {
    var insideEntrance: Bool {
        get { self[InsideEntranceKey.self] }
        set { self[InsideEntranceKey.self] = newValue }
    }
}

/// Real visibility gate (build 106): actual on-screen
/// visibility on every iOS version — iOS 18
/// onScrollVisibilityChange plus a frame-intersection
/// check, iOS 17 the frame check alone (onAppear alone
/// fired for below-fold lazy/non-lazy rows, so loops ran
/// unseen). Non-scroll contexts (sheet waveform) report
/// visible from their real frame, no timer involved.
struct ViewportVisibilityGate: ViewModifier {
    @Binding var visible: Bool
    var near: Binding<Bool>? = nil
    var active: Bool = true
    func body(content: Content) -> some View {
        content.modifier(VisibilityReporter { v in
            guard active else { return }
            if visible != v { visible = v }
            if let near, near.wrappedValue != v {
                near.wrappedValue = v
            }
        })
    }
}
extension View {
    func viewportVisibilityGate(_ visible: Binding<Bool>,
                                near: Binding<Bool>? = nil,
                                active: Bool = true) -> some View {
        modifier(ViewportVisibilityGate(visible: visible,
                                        near: near, active: active))
    }
}

/// Build 106 entrance/reveal, one modifier behind every
/// entrance API, matching the website templates:
/// - Plays only when the card is REALLY visible
///   (VisibilityReporter: iOS 18 scroll-visibility +
///   frame intersection, iOS 17 frame intersection).
///   The build-105 900ms safety timer is GONE: it
///   revealed below-fold cards unseen, killing their
///   scroll motion. Non-scroll contexts report visible
///   from their actual frame, so nothing stays blank.
/// - Honest switches: a card first seen on page open is
///   governed by `openEnabled` (entrance/page/reveal
///   switch per API); a card first reported hidden and
///   later scrolled into view is governed by
///   `scrollEnabled` (the reveal switch on tab pages,
///   whose cards use staggeredEntry — reveal was a dead
///   switch there). Scroll arrivals use `scrollCurve`.
/// - Disarmed at open (tab-switch slide,
///   entranceEnabled false): visible cards settle
///   instantly with no flash, below-fold cards stay
///   pending and animate when scrolled to after the
///   page re-arms — card scroll motion no longer dies
///   after the first tab switch.
/// - Re-arms on page open (pageActivation change, e.g.
///   interface switch on Home) and when `rearmKey`
///   (the APIs' previously-unused `key:`) changes.
/// - Stagger delay for the first screen (index <= 5,
///   .055 each, max .275s); scroll arrivals cascade in
///   small batches (.04 steps, max .12s). Fast-scroll
///   arrivals (real fling only) appear settled.
/// - Hit testing / VoiceOver return when the animation
///   actually starts, not during the stagger delay.
/// Motion off / Reduce Motion shows the card settled.
private struct SimpleEntrance: ViewModifier {
    let index: Int
    let rise: CGFloat
    var side: Bool = false
    var scaleFrom: CGFloat = 0.985
    let curve: Animation
    var scrollCurve: Animation? = nil
    let openEnabled: Bool
    let scrollEnabled: Bool
    var replay: Int? = nil
    var rearmKey: String? = nil
    /// Reports real visibility out (settings rows feed
    /// `rowVisible` so only visible icons animate).
    var visibility: Binding<Bool>? = nil
    @Environment(\.pageActivation) private var pageActivation
    @State private var shown = false
    @State private var started = false
    @State private var isVisible = false
    @State private var everHidden = false
    /// 0 unknown, 1 first seen at open, 2 scroll arrival.
    @State private var arrival = 0
    @State private var playToken = 0

    private var animateEnabled: Bool {
        arrival == 2 ? scrollEnabled : openEnabled
    }
    private var delay: Double {
        if replay != nil { return Double(min(max(index, 0), 5)) * 0.055 }
        if arrival == 2 {
            return Double(max(index, 0) % 4) * 0.04
        }
        if index <= 5 { return Double(max(index, 0)) * 0.055 }
        return Double(max(index, 0) % 4) * 0.04
    }
    private var xOffset: CGFloat {
        guard side, !shown, animateEnabled else { return 0 }
        return L10n.isRTL ? 24 : -24
    }
    func body(content: Content) -> some View {
        content
            .opacity(shown || !animateEnabled ? 1 : 0)
            .scaleEffect(shown || !animateEnabled ? 1 : scaleFrom)
            .offset(x: xOffset,
                    y: shown || !animateEnabled ? 0 : rise)
            .allowsHitTesting(started || !animateEnabled)
            .accessibilityHidden(!started && animateEnabled)
            .environment(\.insideEntrance, true)
            .modifier(VisibilityReporter { v in
                if !v {
                    everHidden = true
                } else if arrival == 0 {
                    arrival = everHidden ? 2 : 1
                }
                if isVisible != v { isVisible = v }
                if let visibility, visibility.wrappedValue != v {
                    visibility.wrappedValue = v
                }
            })
            .task(id: "\(isVisible)-\(playToken)-\(openEnabled)-\(scrollEnabled)-\(arrival)") {
                await playIfVisible()
            }
            .onChange(of: replay) { _, _ in
                rearm(forceVisible: true)
            }
            .onChange(of: pageActivation) { _, _ in
                // Page re-opened in place (interface switch):
                // replay visible cards, re-pend below-fold.
                // Tab switches remount the page fresh, and
                // subpages/sheets never see this change.
                if replay == nil { rearm(forceVisible: false) }
            }
            .onChange(of: rearmKey) { _, _ in
                if replay == nil { rearm(forceVisible: false) }
            }
    }
    private func rearm(forceVisible: Bool) {
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { shown = false; started = false }
        if forceVisible {
            everHidden = false
            arrival = 1
            isVisible = true
        } else {
            everHidden = !isVisible
            arrival = isVisible ? 1 : 0
        }
        playToken += 1
    }
    private func playIfVisible() async {
        guard isVisible, !shown else { return }
        guard animateEnabled else {
            // Settled, no flash: first-screen card while
            // disarmed / its switch off. Below-fold cards
            // never reach here until actually visible.
            shown = true; started = true; return
        }
        if arrival == 2, replay == nil,
           ScrollActivity.shared.isFastScrolling {
            shown = true; started = true; return
        }
        if delay > 0 {
            try? await Task.sleep(
                nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled, !shown, isVisible else { return }
        }
        started = true
        withAnimation(arrival == 2 ? (scrollCurve ?? curve) : curve) {
            shown = true
        }
    }
}

/// Shared actual-visibility reporter (build 106).
/// Visible means: appeared, and (iOS 18 scroll-visibility
/// once it reports, otherwise) the view's real frame
/// intersects the screen by at least ~12% of its height.
/// The frame check covers iOS 17, non-scroll contexts,
/// and the initial below-fold state iOS 18 may never
/// report — with no timer that could reveal unseen.
struct VisibilityReporter: ViewModifier {
    let onChange: (Bool) -> Void
    @State private var appeared = false
    @State private var scrollVisible: Bool? = nil
    @State private var frameVisible: Bool? = nil

    private func report(appeared: Bool, scroll: Bool?,
                        frame: Bool?) {
        // Unknown is not hidden: content onAppear can beat
        // the geometry check, and reporting false then
        // would misclassify a first-screen card as a
        // scroll arrival. Only a real frame/scroll report
        // (or disappearance) speaks.
        guard let known = scroll ?? frame else {
            if !appeared { onChange(false) }
            return
        }
        onChange(appeared && known)
    }
    private func intersectsScreen(_ frame: CGRect) -> Bool {
        let screen = UIScreen.main.bounds
        let overlap = frame.intersection(screen)
        guard frame.height > 0, overlap.width > 0 else { return false }
        return overlap.height >= min(frame.height * 0.12, 24)
    }
    func body(content: Content) -> some View {
        Group {
            if #available(iOS 18.0, *) {
                content.onScrollVisibilityChange(threshold: 0.12) { v in
                    scrollVisible = v
                    report(appeared: appeared, scroll: v,
                           frame: frameVisible)
                }
            } else {
                content
            }
        }
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear {
                        let v = intersectsScreen(
                            geo.frame(in: .global))
                        frameVisible = v
                        report(appeared: appeared,
                               scroll: scrollVisible, frame: v)
                    }
                    .onChange(of: "\(Int((geo.frame(in: .global).minY / 24).rounded()))-\(Int((geo.frame(in: .global).maxY / 24).rounded()))") { _, _ in
                        // iOS 18 scroll-visibility owns ongoing
                        // reports once it has spoken; the frame
                        // check owns iOS 17 and non-scroll.
                        if #available(iOS 18.0, *),
                           scrollVisible != nil { return }
                        let v = intersectsScreen(
                            geo.frame(in: .global))
                        guard frameVisible != v else { return }
                        frameVisible = v
                        report(appeared: appeared,
                               scroll: scrollVisible, frame: v)
                    }
            }
        )
        .onAppear {
            appeared = true
            report(appeared: true, scroll: scrollVisible,
                   frame: frameVisible)
        }
        .onDisappear {
            appeared = false
            scrollVisible = nil
            frameVisible = nil
            report(appeared: false, scroll: nil, frame: nil)
        }
    }
}

/// Subpage entry: website page settle .52s pageCurve,
/// opacity + y20 + scale .985, gated by the page switch.
struct PageEntryOnce: ViewModifier {
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    func body(content: Content) -> some View {
        let on = pageOn && !reduceAll && !systemReduce
        content.modifier(SimpleEntrance(
            index: 0, rise: 20, scaleFrom: 0.985,
            curve: MotionPrefs.pageCurve,
            openEnabled: on, scrollEnabled: on))
    }
}

/// Card entrance (website playEntrance): y20 + fade +
/// scale .985, .65s back-out, first-screen stagger only.
/// `entranceEnabled` false (tab switch / pushed subpage)
/// shows cards settled — the page transition carries the
/// motion, no transparent re-entry flash.
struct StaggeredEntry: ViewModifier {
    let index: Int
    var replay: Int? = nil
    var key: String? = nil
    @Environment(\.entranceEnabled) private var entranceEnabled
    @Environment(\.insideEntrance) private var insideEntrance
    @AppStorage("motionEntrance") private var entranceOn = true
    @AppStorage("motionReveal") private var revealOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    func body(content: Content) -> some View {
        // Tab-page cards: entrance switch governs the
        // first screen, reveal switch governs cards
        // scrolled into view (build 106 — reveal was
        // dead on tab pages, entrance died after the
        // first tab switch). entranceEnabled disarms
        // only the open arrival (tab slide / subpage);
        // scroll arrivals stay armed.
        let base = !reduceAll && !systemReduce
            && (!insideEntrance || replay != nil)
        content.modifier(SimpleEntrance(
            index: index, rise: 20, scaleFrom: 0.985,
            curve: MotionPrefs.entranceCurve,
            scrollCurve: MotionPrefs.revealCurve,
            openEnabled: base && entranceOn
                && (entranceEnabled || replay != nil),
            scrollEnabled: base && revealOn,
            replay: replay, rearmKey: key))
    }
}
/// Grouped home cards stagger sub-cards themselves; the
/// outer group gets no entrance transform.
struct GroupedCardEntry: ViewModifier {
    let grouped: Bool
    let index: Int
    let key: String
    func body(content: Content) -> some View {
        if grouped { content }
        else { content.staggeredEntry(index, key: key) }
    }
}
extension View {
    func staggeredEntry(_ index: Int, replay: Int? = nil,
                        key: String? = nil) -> some View {
        modifier(StaggeredEntry(index: index, replay: replay, key: key))
    }
}

/// Scroll reveal (website stReveal): y24 + fade, .75s
/// power3.out, triggered by real visibility; `side`
/// slides in from the leading edge (website side rows).
struct ScrollReveal: ViewModifier {
    let index: Int
    let side: Bool
    var replay: Int? = nil
    var key: String? = nil
    @Environment(\.insideEntrance) private var insideEntrance
    @AppStorage("motionReveal") private var revealOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    func body(content: Content) -> some View {
        let on = revealOn && !reduceAll && !systemReduce
            && (!insideEntrance || replay != nil)
        content.modifier(SimpleEntrance(
            index: index, rise: side ? 0 : 24, side: side,
            scaleFrom: 1,
            curve: MotionPrefs.revealCurve,
            openEnabled: on, scrollEnabled: on,
            replay: replay, rearmKey: key))
    }
}
extension View {
    func scrollReveal(_ index: Int = 0, side: Bool = false,
                      replay: Int? = nil, key: String? = nil) -> some View {
        modifier(ScrollReveal(index: index, side: side,
                              replay: replay, key: key))
    }
}

/// Settings row entrance: y14 + fade, .5s website curve,
/// armed by the ENTRANCE switch alone (honest switch —
/// build 104 also armed it from reveal). Reports real
/// row visibility into `rowVisible`, so icon pop/idle/
/// shine run only for rows actually on screen.
struct SettingsRowEntry: ViewModifier {
    let index: Int
    var key: String? = nil
    @Environment(\.entranceEnabled) private var entranceEnabled
    @Environment(\.insideEntrance) private var insideEntrance
    @AppStorage("motionEntrance") private var entranceOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var rowVisible = false
    func body(content: Content) -> some View {
        content
            .environment(\.rowVisible, rowVisible)
            .modifier(SimpleEntrance(
                index: index, rise: 14, scaleFrom: 1,
                curve: MotionPrefs.settingsRowCurve,
                // Build 106 (Dx video): rows scrolled into
                // view settle OPAQUE with no fade/offset —
                // fading, offset rows ghosted and overlapped
                // neighbours during scroll. Entrance motion
                // is first-screen only, entrance switch only.
                openEnabled: entranceOn && entranceEnabled
                    && !insideEntrance
                    && !reduceAll && !systemReduce,
                scrollEnabled: false,
                rearmKey: key,
                visibility: $rowVisible))
    }
}
/// Reveal on appear: y24 + fade, .75s power3.out, real
/// visibility. Inside a settings-row entry (reading
/// section head) it stays settled — no double animation.
struct RevealOnAppear: ViewModifier {
    let index: Int
    var replay: Int? = nil
    var key: String? = nil
    @Environment(\.insideEntrance) private var insideEntrance
    @AppStorage("motionReveal") private var revealOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    func body(content: Content) -> some View {
        let on = revealOn && !reduceAll && !systemReduce
            && (!insideEntrance || replay != nil)
        content.modifier(SimpleEntrance(
            index: index, rise: 24, scaleFrom: 1,
            curve: MotionPrefs.revealCurve,
            openEnabled: on, scrollEnabled: on,
            replay: replay, rearmKey: key))
    }
}
extension View {
    func revealOnAppear(_ index: Int = 0, replay: Int? = nil,
                        key: String? = nil) -> some View {
        modifier(RevealOnAppear(index: index, replay: replay, key: key))
    }
    func settingsRowEntry(_ index: Int, key: String? = nil) -> some View {
        modifier(SettingsRowEntry(index: index, key: key))
    }
}

/// Scroll progress strip REMOVED (build 106, Dx:
/// «ايه الشريط الي بالاصفر ده… مخلي التطبيق مش متناسق»).
/// The overlay renders nothing; call sites keep compiling
/// and scroll tracking below still feeds bar hide/show +
/// fast-scroll detection, just no gold strip is drawn.
struct ScrollProgressOverlay: View {
    var page: Int? = nil
    var body: some View {
        Color.clear.frame(height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
extension View {
    /// Real scroll progress fraction, scoped to `page`.
    /// Build 105: tab pages (page != nil) are fed by the ONE
    /// merged BarScrollTracking geometry observer — this
    /// modifier is then a no-op, ending the dual tracking
    /// that posted two notifications per 4pt of scroll.
    /// Subpages (page == nil) keep their own observer.
    /// Switch off = constant transform, no action fires.
    func scrollProgressTracking(page: Int? = nil) -> some View {
        modifier(ScrollProgressTracking(page: page))
    }
}
struct ScrollProgressTracking: ViewModifier {
    var page: Int? = nil
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var last: CGFloat = -1
    private var tracking: Bool {
        page == nil && scrollOn && !reduceAll && !systemReduce
    }
    func body(content: Content) -> some View {
        if page != nil {
            content
        } else if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGPoint.self) { geo in
                guard tracking else { return .zero }
                let maxY = max(1, geo.contentSize.height - geo.containerSize.height)
                let y = geo.contentOffset.y + geo.contentInsets.top
                // Quantized in the transform itself so the
                // action fires on bucket changes, not per frame.
                let f = max(0, min(1, y / maxY))
                return CGPoint(x: (f / 0.002).rounded() * 0.002,
                               y: (y / 4).rounded() * 4)
            } action: { _, point in
                guard tracking else { return }
                // Fast-scroll detection only; the gold
                // progress strip is removed (build 106).
                ScrollActivity.shared.note(y: point.y)
                last = point.x
            }
        } else { content }
    }
}
/// iOS 17 scroll reporter on the scroll CONTENT container
/// (the bar-hide fallback on iOS 17 — BarScrollTracking's
/// onScrollGeometryChange is iOS 18-only and an outer
/// frame cannot measure scroll offset):
/// one observer posts both bar offset and progress fraction
/// (iOS 18 uses the merged BarScrollTracking instead).
/// Detached when both switches are off / Reduce Motion on.
/// Offset is from the top safe-area baseline; progress
/// denominator is content minus visible container height.
struct ScrollReporter17: ViewModifier {
    var tab: Int? = nil
    var page: Int? = nil
    @AppStorage("motionBarHide") private var barHideOn = true
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var lastY: CGFloat = -100
    private var detached: Bool {
        (!barHideOn && !scrollOn) || reduceAll || systemReduce
    }
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
        } else if detached {
            content
        } else {
            content.background(
                GeometryReader { geo in
                    Color.clear
                        // 8pt bucket: measuring/reporting every
                        // 2pt was per-frame work on iOS 17.
                        .onChange(of: (geo.frame(in: .global).minY / 8).rounded()) { _, bucket in
                            report(minY: bucket * 8, height: geo.size.height)
                        }
                        .onAppear {
                            report(minY: geo.frame(in: .global).minY,
                                   height: geo.size.height)
                        }
                }
            )
        }
    }
    private func report(minY: CGFloat, height: CGFloat) {
        let y = max(0, MotionPrefs.topSafeInset - minY)
        ScrollActivity.shared.note(y: y)
        // Quantized to 4pt: was two notifications per scroll frame.
        guard abs(y - lastY) >= 4 else { return }
        // Direction travels with the post (build 106):
        // RootView must not infer it from a stale lastY.
        let direction = y > lastY ? 1 : -1
        lastY = y
        if let tab, barHideOn {
            NotificationCenter.default.post(
                name: .barScrollOffset, object: nil,
                userInfo: ["tab": tab, "y": y,
                           "direction": direction])
        }
        // Gold progress strip removed (build 106): no
        // progress fraction is posted any more.
        _ = height; _ = page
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

/// Animated symbol (build 93 keyframes; build 94 engine):
/// website per-icon idle keyframes (rock/type/spin/bell/pin/
/// heart/db/flip/swap) at full amplitude, cycle 3.8s, delay
/// .45/row from the appearance-session epoch, rest after ~44%
/// of the cycle. Only indexed (settings/home/demo) icons are
/// live; a plain glyph elsewhere is a static Image that does
/// not observe the clock or sheet monitor at all. Unknown
/// symbols rest instead of rocking by default. The live view
/// registers its channel only while visible, page-active,
/// uncovered, scene-active and the icon switch is on.
struct AnimatedSymbol: View {
    let symbol: String
    var popIndex: Int? = nil
    var popReplay: Int? = nil
    var pageActive: Bool = true
    var body: some View {
        if let popIndex {
            LiveAnimatedSymbol(symbol: symbol, index: popIndex,
                               popReplay: popReplay,
                               pageActive: pageActive)
        } else {
            Image(systemName: symbol)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct LiveAnimatedSymbol: View {
    let symbol: String
    let index: Int
    var popReplay: Int? = nil
    var pageActive: Bool = true
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.motionEpochKey) private var epochKey
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var channel = IconMotionChannel()
    @ObservedObject private var sheets = SheetMonitor.shared
    @Environment(\.rowVisible) private var visible
    @State private var sheetsRetained = false
    @State private var demoID = UUID().uuidString

    private var kind: String {
        switch symbol {
        case "moon.fill", "moon.stars.fill", "moon", "wand.and.stars",
             "sun.max.fill", "sunrise", "sunrise.fill": return "rock"
        case "textformat", "square.grid.2x2.fill", "square.grid.2x2",
             "book.fill", "book", "book.closed", "book.closed.fill",
             "text.book.closed.fill", "number",
             "rectangle.stack.fill": return "type"
        case "globe": return "spin"
        case "bell.fill", "bell.badge.fill", "bell", "speaker.wave.2.fill",
             "waveform", "clock.fill", "clock": return "bell"
        case "mappin.and.ellipse", "location.fill", "location.north",
             "location.north.fill", "location.north.line.fill": return "pin"
        case "heart.fill", "star.fill", "star", "sparkles", "headphones",
             "hand.tap.fill", "hand.point.up.left.fill",
             "hands.sparkles", "hands.sparkles.fill",
             "checkmark.seal.fill": return "heart"
        case "internaldrive.fill", "square.stack.3d.up.fill",
             "square.3.layers.3d", "dock.rectangle",
             "app.badge.fill", "square.on.square": return "db"
        case "info.circle.fill", "eye.fill": return "flip"
        case "arrow.left.arrow.right", "arrow.up.arrow.down": return "swap"
        default: return "none"
        }
    }
    /// Everything except sheet coverage: while this is false the
    /// view does not even retain the sheet monitor.
    private var baseEnabled: Bool {
        visible && gateActive
    }
    /// baseEnabled without the visibility signal itself:
    /// drives whether the viewport gate measures at all.
    private var gateActive: Bool {
        pageActive && envActive && iconsOn && !reduceAll
            && !systemReduce && scenePhase == .active && kind != "none"
    }
    private var active: Bool {
        baseEnabled && sheets.depth <= sheetDepth
    }
    private var sessionKey: String {
        popReplay != nil ? "demo-\(demoID)-\(popReplay ?? 0)" : epochKey
    }
    private var registrationID: String {
        "\(active)-\(sessionKey)-\(index)-\(kind)"
    }
    /// (rotation, scaleX, scaleY, offsetX, offsetY, rotationY)
    private var pose: (Double, Double, Double, Double, Double, Double) {
        guard active,
              let f = IconMotionClock.cycle(
                elapsed: channel.localElapsed,
                delay: Double(index) * 0.45, period: 3.8)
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
            // Build 105: `visible` is the row's REAL scroll
            // visibility (SettingsRowEntry), so off-screen
            // icons unregister from the clock and stop
            // retaining the sheet monitor.
            .onDisappear {
                IconMotionClock.shared.unregister(channel)
                if sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
            }
            .task(id: "\(registrationID)-\(baseEnabled)") { sync() }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
    private func sync() {
        if baseEnabled && !sheetsRetained {
            sheetsRetained = true
            sheets.retain()
        } else if !baseEnabled && sheetsRetained {
            sheetsRetained = false
            sheets.release()
        }
        if active {
            IconMotionClock.shared.register(
                channel, key: sessionKey,
                delay: Double(index) * 0.45, period: 3.8,
                windows: [(0, 0.44)])
        } else {
            IconMotionClock.shared.unregister(channel)
        }
    }
}

/// Settings icon shine sweep (build 93, website icShine): white
/// .5 diagonal band, cycle 4.8s, delay .6/row from the session
/// epoch, rests off-tile until 55% then traverses by 85%
/// (1.44s traverse). Same gating/engine as AnimatedSymbol; a
/// non-live tile (pageActive false) is plain content with no
/// clock or sheet-monitor observation.
struct IconShine: ViewModifier {
    let index: Int
    var pageActive: Bool = true
    var popReplay: Int? = nil
    func body(content: Content) -> some View {
        if pageActive {
            content.modifier(LiveIconShine(index: index,
                                           popReplay: popReplay))
        } else {
            content
        }
    }
}

private struct LiveIconShine: ViewModifier {
    let index: Int
    var popReplay: Int? = nil
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.motionEpochKey) private var epochKey
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var channel = IconMotionChannel()
    @ObservedObject private var sheets = SheetMonitor.shared
    @Environment(\.rowVisible) private var visible
    @State private var sheetsRetained = false
    @State private var demoID = UUID().uuidString
    private var baseEnabled: Bool { visible && gateActive }
    /// Shine runs only while its row is really visible.
    private var gateActive: Bool {
        envActive && iconsOn && !reduceAll
            && !systemReduce && scenePhase == .active
    }
    private var active: Bool {
        baseEnabled && sheets.depth <= sheetDepth
    }
    private var sessionKey: String {
        popReplay != nil ? "demo-\(demoID)-\(popReplay ?? 0)" : epochKey
    }
    private var registrationID: String {
        "\(active)-\(sessionKey)-\(index)"
    }
    /// Band centre x: -36 (clipped) until 55%, +36 by 85%.
    private var bandX: CGFloat {
        guard active,
              let f = IconMotionClock.cycle(
                elapsed: channel.localElapsed,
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
            .onDisappear {
                IconMotionClock.shared.unregister(channel)
                if sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
            }
            .task(id: "\(registrationID)-\(baseEnabled)") { sync() }
    }
    private func sync() {
        if baseEnabled && !sheetsRetained {
            sheetsRetained = true
            sheets.retain()
        } else if !baseEnabled && sheetsRetained {
            sheetsRetained = false
            sheets.release()
        }
        if active {
            IconMotionClock.shared.register(
                channel, key: sessionKey,
                delay: Double(index) * 0.6, period: 4.8,
                windows: [(0.55, 0.85)])
        } else {
            IconMotionClock.shared.unregister(channel)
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
                        .frame(minHeight: 44)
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

/// Page-transition «try it» demo: the CURRENT transition —
/// both pages .52s pageCurve, opaque transform-only for
/// slide/stack/cube (incoming 64pt scale .985, outgoing 42pt
/// scale .99; stack 96pt / scale .94 brightness -.1; cube
/// 28° around the shared edge; fade is the one opacity style,
/// incoming only), mirrored in RTL exactly like RootView.
/// Stops cleanly when the page switch turns off mid-demo.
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
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { shown = false }
            guard motionOn else { shown = true; return }
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled, motionOn else { return }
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
    private var dirSign: CGFloat { L10n.isRTL ? 1 : -1 }
    private var inTransition: AnyTransition {
        switch pageStyle {
        case "fade":
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 0.99, opacity: 0),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "stack":
            return .modifier(
                active: PageSlideModifier(x: -96 * dirSign, scale: 1, opacity: 1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "cube":
            return .modifier(
                active: PageCubeModifier(angle: 28 * dirSign,
                                         anchor: L10n.isRTL ? .trailing : .leading),
                identity: PageCubeModifier(angle: 0,
                                           anchor: L10n.isRTL ? .trailing : .leading))
        default:
            return .modifier(
                active: PageSlideModifier(x: -64 * dirSign, scale: 0.985, opacity: 1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        }
    }
    private var outTransition: AnyTransition {
        switch pageStyle {
        case "fade":
            // Outgoing stays opaque under the fading-in page.
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 1, opacity: 1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "stack":
            return .modifier(
                active: PageSlideModifier(x: 0, scale: 0.94, opacity: 1,
                                          brightness: -0.1),
                identity: PageSlideModifier(x: 0, scale: 1, opacity: 1))
        case "cube":
            return .modifier(
                active: PageCubeModifier(angle: -28 * dirSign,
                                         anchor: L10n.isRTL ? .leading : .trailing),
                identity: PageCubeModifier(angle: 0,
                                           anchor: L10n.isRTL ? .leading : .trailing))
        default:
            return .modifier(
                active: PageSlideModifier(x: 42 * dirSign, scale: 0.99, opacity: 1),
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


/// Prayer-card scroll scrub (website stScrubCard), build
/// 105: system scrollTransition phase drives a light
/// scale .97 / opacity .85 / y-6 parallax as the hero
/// leaves the top — no GeometryReader, no @State churn
/// per scroll frame, and no fade-to-.5 ghosting.
struct PrayerScrub: ViewModifier {
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    private var enabled: Bool { scrollOn && !reduceAll && !systemReduce }
    func body(content: Content) -> some View {
        if enabled {
            content.scrollTransition(.interactive) { view, phase in
                let p = min(1, max(0, -phase.value))
                return view
                    .scaleEffect(1 - 0.03 * p)
                    .opacity(1 - 0.15 * Double(p))
                    .offset(y: -6 * p)
            }
        } else {
            content
        }
    }
}
extension View {
    func prayerScrub() -> some View { modifier(PrayerScrub()) }
    /// Reports real scroll-viewport visibility (build 105:
    /// iOS 18 onScrollVisibilityChange, iOS 17 lazy-row
    /// appear/disappear), so carousels/countdowns pause
    /// below the fold instead of running unseen.
    func scrollVisibilityGate(_ visible: Binding<Bool>) -> some View {
        modifier(ScrollVisibilityGate(visible: visible))
    }
}
struct ScrollVisibilityGate: ViewModifier {
    @Binding var visible: Bool
    func body(content: Content) -> some View {
        content.viewportVisibilityGate($visible)
    }
}
