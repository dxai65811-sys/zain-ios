import Foundation
import AVFoundation
import MediaPlayer
import UIKit
import Combine
import SwiftUI

/// One shared real-audio player for both «أصوات الأذان» and «التلاوات».
/// A single AVPlayer means the two sections can never overlap: starting a
/// recording in one section replaces whatever the other section was playing.
/// Playback clock isolated from the engine: currentTime ticks 4x/sec,
/// and as @Published on the engine it redrew both whole audio pages
/// (114-row list included) on every tick. Only leaf progress views
/// observe the clock now.
final class AudioClock: ObservableObject {
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
}

final class AudioEngine: NSObject, ObservableObject {
    static let shared = AudioEngine()
    let clock = AudioClock()
    var currentTime: Double {
        get { clock.currentTime }
        set { clock.currentTime = newValue }
    }
    var duration: Double {
        get { clock.duration }
        set { clock.duration = newValue }
    }

    @Published private(set) var trackID: String? = nil
    @Published private(set) var title: String = ""
    @Published private(set) var subtitle: String = ""
    @Published private(set) var isPlaying = false
    /// User intent, separate from isPlaying: during load / the
    /// initial resume seek isPlaying is still false, so a pause
    /// tap then used to be forgotten and the pending begin()
    /// started sound by itself (build 95 audit #3). Every async
    /// start checks this; pause()/stop() clear it.
    @Published private(set) var wantsPlayback = false
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String? = nil
    @Published private(set) var rate: Double = 1
    @Published private(set) var isLocalFile = false

    var progress: Double {
        duration > 0 ? min(1, max(0, currentTime / duration)) : 0
    }
    func isCurrent(_ id: String) -> Bool { trackID == id }
    func isPlayingTrack(_ id: String) -> Bool { trackID == id && isPlaying }

    private let player = AVPlayer()
    private var item: AVPlayerItem?
    private var cancellables: Set<AnyCancellable> = []
    private var timeObserver: Any?
    private var fadeTimer: Timer?
    private var targetVolume: Float = 0.8
    private var finishHandler: (() -> Void)?
    private var resumeAfterInterruption = false
    private var remoteCommandsReady = false
    private var lastNowPlayingAt: Double = -10
    /// Last play() request, kept so retry() can restart the exact
    /// track that failed (build 91 #11) instead of guessing.
    private struct Request {
        let id: String; let url: URL; let title: String; let subtitle: String
        let startAt: Double; var rate: Double; let volume: Double
        let fadeSeconds: Double; let onFinish: (() -> Void)?
    }
    /// Headphone-unplug guard (build 96 audit): the route-change
    /// notification can arrive off the main queue while a load /
    /// resume-seek is still in flight; pausing only in a
    /// main-queue hop let the pending begin() start sound on the
    /// loudspeaker for a blip. The handler pauses the player
    /// immediately and sets this flag (lock-guarded, it is
    /// written off-main); begin() checks it and stays silent,
    /// and an explicit play()/resume() clears it so a deliberate
    /// restart is never paused by the stale route event.
    private let routeLock = NSLock()
    private var routePausePending = false
    private func setRoutePausePending(_ value: Bool) {
        routeLock.lock(); routePausePending = value; routeLock.unlock()
    }
    private func takeRoutePausePending() -> Bool {
        routeLock.lock(); defer { routeLock.unlock() }
        let value = routePausePending
        routePausePending = false
        return value
    }
    /// Sleep-timer deadline enforcement inside the engine
    /// (build 96 audit): the timer store only paused when
    /// isPlaying was already true, so audio still loading /
    /// seeking at the deadline escaped and started afterwards.
    /// The engine arms its own check from the persisted
    /// deadline on every play/resume; it fires half a second
    /// late so the store gets first chance to pause + toast
    /// for the normal playing case, then pauses anything still
    /// wanting playback (the loading case) itself.
    private var sleepWork: DispatchWorkItem?
    private var lastRequest: Request?
    private var loadTimeout: DispatchWorkItem?
    private var stallTimeout: DispatchWorkItem?
    /// Monotonic play/stop generation. Every async callback that
    /// can restart playback (initial seek completion, fade tick,
    /// item-finished handler) captures the generation it belongs
    /// to; stop()/play() bump it, so a seek that lands after the
    /// user stopped or switched tracks can never resurrect audio
    /// (build 94 audit: seek race restarted after stop/switch).
    private var generation = 0
    /// True only when the current track played to its end, so a
    /// play tap on a finished track restarts it from zero instead
    /// of "resuming" at the end and instantly finishing again.
    private var finishedCurrent = false
    /// Initial resume-seek still in flight: resume() then only
    /// flips intent and lets begin() start at the target, instead
    /// of playing from zero until the seek lands.
    private var beginPending = false
    /// Deferred begin() while the initial resume seek is in
    /// flight (build 98, SMALL4): a user seek during that
    /// resume cancels the initial seek, and its completion
    /// used to call begin() immediately (sound from the wrong
    /// position, then a jump) — or, read the other way, the
    /// user's seek target was lost. Now the cancelled initial
    /// seek does not begin; the user seek's own completion
    /// runs pendingBegin, so playback starts at the seeked
    /// position. seekInFlight likewise defers resume() until
    /// an in-flight seek lands instead of playing pre-seek.
    private var pendingBegin: (() -> Void)?
    private var seekInFlight = 0
    /// A stream that has not become ready (or has buffered empty)
    /// for this long is an error with retry, never an endless spinner.
    private static let loadTimeoutSeconds: TimeInterval = 25
    private static let stallTimeoutSeconds: TimeInterval = 20

    private override init() {
        super.init()
        player.automaticallyWaitsToMinimizeStalling = true
        NotificationCenter.default.addObserver(
            self, selector: #selector(itemDidFinish),
            name: .AVPlayerItemDidPlayToEndTime, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(itemFailed(_:)),
            name: .AVPlayerItemFailedToPlayToEndTime, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(handleInterruption(_:)),
            name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(handleRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification, object: nil)
    }

    /// Returns false when the session could not be activated.
    /// Callers surface that in errorMessage AFTER initialising
    /// track state: setting it here was immediately overwritten
    /// by play()'s `errorMessage = nil`, so a failed activation
    /// showed a playing UI with no sound and no error (build 96
    /// audit: error message overwrite).
    @discardableResult
    private func activateSession() -> Bool {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            return true
        } catch {
            return false
        }
    }

    /// Arm the engine-side sleep-deadline check (see sleepWork).
    private func armSleepDeadlineCheck() {
        sleepWork?.cancel(); sleepWork = nil
        let ends = UserDefaults.standard.double(forKey: "recitSleepEnds")
        // Only a future deadline: an already-expired stored
        // value is the store's to clean up, and arming on it
        // would instantly pause fresh playback.
        guard ends > Date().timeIntervalSince1970 else { return }
        let delay = ends - Date().timeIntervalSince1970 + 0.5
        let gen = generation
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.generation == gen else { return }
            self.sleepWork = nil
            // Deadline may have been cancelled/extended since
            // arming: only act on the deadline we armed for.
            guard UserDefaults.standard.double(forKey: "recitSleepEnds") == ends
            else { return }
            guard self.isPlaying || self.wantsPlayback || self.isLoading
            else { return }
            self.pause()
            UserDefaults.standard.removeObject(forKey: "recitSleepEnds")
        }
        sleepWork = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + max(0, delay), execute: work)
    }

    /// Play a real recording (remote stream or downloaded local file).
    /// `startAt` resumes a saved position; `fadeSeconds` ramps volume in.
    func play(id: String, url: URL, title: String, subtitle: String,
              startAt: Double = 0, rate: Double = 1,
              volume: Double = 0.8, fadeSeconds: Double = 0,
              autoplay: Bool = true,
              onFinish: (() -> Void)? = nil) {
        generation += 1
        let gen = generation
        pendingBegin = nil
        seekInFlight = 0
        wantsPlayback = autoplay
        finishedCurrent = false
        setRoutePausePending(false)
        let sessionOK = activateSession()
        setupRemoteCommands()
        lastRequest = Request(id: id, url: url, title: title, subtitle: subtitle,
                              startAt: startAt, rate: rate, volume: volume,
                              fadeSeconds: fadeSeconds, onFinish: onFinish)
        loadTimeout?.cancel(); stallTimeout?.cancel()
        fadeTimer?.invalidate(); fadeTimer = nil
        cancellables.removeAll()
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        timeObserver = nil

        trackID = id
        self.title = title
        self.subtitle = subtitle
        self.rate = rate
        isLocalFile = url.isFileURL
        // A failed session activation is a visible error, not
        // silently cleared by track initialisation.
        errorMessage = sessionOK ? nil : L10n.t("audioLoadFailed")
        if !sessionOK { wantsPlayback = false }
        // Arm at load start, not only at begin(): a deadline
        // passing during a long load/seek must still stop the
        // pending start (sleep timer escaping loading audio).
        armSleepDeadlineCheck()
        isLoading = true
        isPlaying = false
        currentTime = max(0, startAt)
        duration = 0
        finishHandler = onFinish
        targetVolume = Float(min(1, max(0, volume)))

        let newItem = AVPlayerItem(url: url)
        newItem.preferredForwardBufferDuration = 8
        item = newItem
        player.replaceCurrentItem(with: newItem)
        player.volume = fadeSeconds > 0 ? 0 : targetVolume

        newItem.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self, self.item === newItem else { return }
                switch status {
                case .readyToPlay:
                    self.loadTimeout?.cancel(); self.loadTimeout = nil
                    let d = newItem.duration.seconds
                    if d.isFinite, d > 0 { self.duration = d }
                    if self.errorMessage == nil { self.isLoading = false }
                case .failed:
                    self.loadTimeout?.cancel(); self.loadTimeout = nil
                    self.stallTimeout?.cancel(); self.stallTimeout = nil
                    self.isLoading = false
                    self.isPlaying = false
                    self.errorMessage = L10n.t("audioLoadFailed")
                default:
                    break
                }
            }
            .store(in: &cancellables)

        newItem.publisher(for: \.duration)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in
                guard let self, self.item === newItem else { return }
                let d = value.seconds
                if d.isFinite, d > 0 { self.duration = d }
            }
            .store(in: &cancellables)

        newItem.publisher(for: \.isPlaybackBufferEmpty)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] empty in
                guard let self, self.item === newItem, self.isPlaying else { return }
                self.isLoading = empty
                if empty {
                    self.armStallTimeout(for: newItem)
                } else {
                    self.stallTimeout?.cancel(); self.stallTimeout = nil
                }
            }
            .store(in: &cancellables)

        newItem.publisher(for: \.isPlaybackLikelyToKeepUp)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] likely in
                guard let self, self.item === newItem, likely,
                      self.errorMessage == nil else { return }
                self.isLoading = false
                self.loadTimeout?.cancel(); self.loadTimeout = nil
                self.stallTimeout?.cancel(); self.stallTimeout = nil
            }
            .store(in: &cancellables)

        // Load watchdog: readyToPlay/likelyToKeepUp cancel it above.
        // Local files are exempt — they either open at once or fail.
        if !url.isFileURL {
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.item === newItem,
                      newItem.status != .readyToPlay else { return }
                self.failWithTimeout()
            }
            loadTimeout = work
            DispatchQueue.main.asyncAfter(
                deadline: .now() + Self.loadTimeoutSeconds, execute: work)
        }

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main) { [weak self] time in
                guard let self, self.item === newItem else { return }
                let t = time.seconds
                if t.isFinite { self.currentTime = max(0, t) }
                if abs(t - self.lastNowPlayingAt) >= 1 {
                    self.lastNowPlayingAt = t
                    self.updateNowPlaying()
                }
            }

        let begin = {
            // Only the live generation may start sound: a seek
            // completion arriving after stop()/a newer play() is
            // dropped instead of restarting the old track.
            guard self.generation == gen, self.item === newItem else { return }
            self.beginPending = false
            self.pendingBegin = nil
            // Headphones unplugged during load/seek: never start
            // on the loudspeaker, even for a blip.
            if self.takeRoutePausePending() {
                self.wantsPlayback = false
                self.player.pause()
                self.isPlaying = false
                self.isLoading = false
                self.updateNowPlaying()
                return
            }
            // Paused during load/seek (or loaded paused for a
            // reciter switch): stay silent until resume().
            guard self.wantsPlayback, self.errorMessage == nil else {
                self.isPlaying = false
                self.isLoading = false
                self.updateNowPlaying()
                return
            }
            self.player.play()
            // Current rate, not the rate captured at play() time:
            // a speed change during load/seek must be preserved
            // when sound actually starts (build 96 audit).
            self.player.rate = Float(self.rate)
            self.isPlaying = true
            self.armSleepDeadlineCheck()
            self.updateNowPlaying()
            if fadeSeconds > 0 { self.startFade(seconds: fadeSeconds, generation: gen) }
        }
        if startAt > 1 {
            beginPending = true
            pendingBegin = begin
            player.seek(to: CMTime(seconds: startAt, preferredTimescale: 600),
                        toleranceBefore: CMTime(seconds: 1, preferredTimescale: 600),
                        toleranceAfter: CMTime(seconds: 1, preferredTimescale: 600)) { finished in
                // finished == false: a user seek superseded this
                // resume seek. Do not begin here — the user
                // seek's completion runs pendingBegin at the
                // seeked position (SMALL4).
                guard finished else { return }
                DispatchQueue.main.async {
                    // A user seek started after this seek landed
                    // but before this hop: let its completion
                    // run pendingBegin at the seeked position.
                    guard self.seekInFlight == 0 else { return }
                    begin()
                }
            }
        } else {
            begin()
        }
    }

    private func armStallTimeout(for stalledItem: AVPlayerItem) {
        stallTimeout?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.item === stalledItem, self.isPlaying,
                  stalledItem.isPlaybackBufferEmpty else { return }
            self.failWithTimeout()
        }
        stallTimeout = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + Self.stallTimeoutSeconds, execute: work)
    }

    /// Timeout is a visible error state with retry, not a hang: the
    /// track stays current so the section banner can offer retry().
    private func failWithTimeout() {
        wantsPlayback = false
        loadTimeout?.cancel(); loadTimeout = nil
        stallTimeout?.cancel(); stallTimeout = nil
        player.pause()
        isPlaying = false
        isLoading = false
        errorMessage = L10n.t("audioLoadFailed")
        updateNowPlaying()
    }

    /// Restart the failed/timed-out track, resuming near where it
    /// stopped when it had already made progress.
    func retry() {
        guard let req = lastRequest else { return }
        let resumeAt = currentTime > 2 ? currentTime : req.startAt
        play(id: req.id, url: req.url, title: req.title, subtitle: req.subtitle,
             startAt: resumeAt, rate: req.rate, volume: req.volume,
             fadeSeconds: 0, onFinish: req.onFinish)
    }

    func pause() {
        // A deliberate pause cancels any pending auto-resume and
        // any not-yet-landed begin() from load/seek.
        wantsPlayback = false
        resumeAfterInterruption = false
        stallTimeout?.cancel(); stallTimeout = nil
        fadeTimer?.invalidate(); fadeTimer = nil
        player.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func resume() {
        guard trackID != nil else { return }
        // Finished, failed or stalled-out tracks restart for real:
        // pressing play at the end (or on an errored item) used to
        // flip isPlaying on a dead item and sit at 0:00/end.
        if finishedCurrent || errorMessage != nil || item == nil
            || item?.status == .failed {
            retryFromStart()
            return
        }
        setRoutePausePending(false)
        guard activateSession() else {
            wantsPlayback = false
            isPlaying = false
            errorMessage = L10n.t("audioLoadFailed")
            updateNowPlaying()
            return
        }
        wantsPlayback = true
        errorMessage = nil
        player.volume = targetVolume
        armSleepDeadlineCheck()
        // Initial resume seek or a user seek still landing:
        // intent is recorded and that seek's completion starts
        // playback at the landed position (SMALL4).
        if beginPending || seekInFlight > 0 {
            updateNowPlaying(); return
        }
        player.play()
        player.rate = Float(rate)
        isPlaying = true
        updateNowPlaying()
    }

    /// Restart the current/last track from the beginning (used by
    /// resume() after finish/failure; retry() keeps its position).
    private func retryFromStart() {
        guard let req = lastRequest else { return }
        play(id: req.id, url: req.url, title: req.title, subtitle: req.subtitle,
             startAt: 0, rate: req.rate, volume: req.volume,
             fadeSeconds: 0, onFinish: req.onFinish)
    }

    /// Toggle the same track; returns true when it handled the tap
    /// (paused or resumed), false when the caller should start it fresh.
    @discardableResult
    func toggleIfCurrent(_ id: String) -> Bool {
        guard trackID == id else { return false }
        // Loading/seeking toward playback counts as playing for
        // the toggle: tapping then must pause, not resume.
        if isPlaying || wantsPlayback { pause() } else { resume() }
        return true
    }

    func stop() {
        generation += 1
        sleepWork?.cancel(); sleepWork = nil
        setRoutePausePending(false)
        wantsPlayback = false
        beginPending = false
        pendingBegin = nil
        seekInFlight = 0
        finishedCurrent = false
        errorMessage = nil
        loadTimeout?.cancel(); loadTimeout = nil
        stallTimeout?.cancel(); stallTimeout = nil
        fadeTimer?.invalidate(); fadeTimer = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        item = nil
        cancellables.removeAll()
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        trackID = nil
        title = ""
        subtitle = ""
        isPlaying = false
        isLoading = false
        currentTime = 0
        duration = 0
        finishHandler = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func seek(to seconds: Double) {
        guard item != nil, seconds.isFinite else { return }
        // Never seek to/past the exact end: AVPlayer then reports
        // finished and the next play tap looks broken.
        let cap = duration > 1 ? duration - 0.5 : seconds
        let target = max(0, duration > 0 ? min(seconds, cap) : seconds)
        if duration <= 0 || target < duration - 1 { finishedCurrent = false }
        currentTime = target
        seekInFlight += 1
        let gen = generation
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600),
                    toleranceBefore: CMTime(seconds: 0.5, preferredTimescale: 600),
                    toleranceAfter: CMTime(seconds: 0.5, preferredTimescale: 600)) { [weak self] finished in
            DispatchQueue.main.async {
                guard let self, self.generation == gen else { return }
                self.seekInFlight = max(0, self.seekInFlight - 1)
                // Superseded by a newer seek: that seek's
                // completion owns the landing behaviour.
                guard finished, self.seekInFlight == 0 else { return }
                if let begin = self.pendingBegin {
                    // Seek during the initial resume: start (or
                    // stay paused, per wantsPlayback inside
                    // begin) at THIS target, not the resume one.
                    begin()
                } else if self.wantsPlayback, !self.isPlaying,
                          self.errorMessage == nil {
                    // Resume pressed while this seek was in
                    // flight was deferred to here (SMALL4).
                    self.player.play()
                    self.player.rate = Float(self.rate)
                    self.isPlaying = true
                    self.updateNowPlaying()
                } else if !self.wantsPlayback {
                    // A pause pressed while the seek was in
                    // flight wins: landing never restarts sound.
                    self.player.pause()
                    self.isPlaying = false
                }
            }
        }
        updateNowPlaying()
    }

    func setRate(_ newRate: Double) {
        rate = newRate
        // Preserve for retry()/begin(): a speed chosen during
        // load used to revert to the play()-time rate.
        lastRequest?.rate = newRate
        // Only while actually playing: assigning player.rate on
        // a paused/loading player starts playback by itself.
        if isPlaying { player.rate = Float(newRate) }
        updateNowPlaying()
    }

    func setVolume(_ volume: Double) {
        targetVolume = Float(min(1, max(0, volume)))
        if fadeTimer == nil { player.volume = targetVolume }
    }

    private func startFade(seconds: Double, generation gen: Int) {
        let started = Date()
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] timer in
            guard let self, self.generation == gen else {
                timer.invalidate(); return
            }
            let f = min(1, Date().timeIntervalSince(started) / max(0.1, seconds))
            self.player.volume = self.targetVolume * Float(f)
            if f >= 1 { timer.invalidate(); self.fadeTimer = nil }
        }
    }

    @objc private func itemDidFinish(_ note: Notification) {
        guard let finished = note.object as? AVPlayerItem, finished === item else { return }
        let gen = generation
        DispatchQueue.main.async { [weak self] in
            guard let self, self.generation == gen, self.item === finished
            else { return }
            self.loadTimeout?.cancel(); self.loadTimeout = nil
            self.stallTimeout?.cancel(); self.stallTimeout = nil
            self.sleepWork?.cancel(); self.sleepWork = nil
            self.finishedCurrent = true
            self.wantsPlayback = false
            self.isPlaying = false
            self.isLoading = false
            self.currentTime = self.duration
            let handler = self.finishHandler
            self.finishHandler = nil
            self.updateNowPlaying()
            handler?()
        }
    }

    @objc private func itemFailed(_ note: Notification) {
        guard let failed = note.object as? AVPlayerItem, failed === item else { return }
        let gen = generation
        DispatchQueue.main.async { [weak self] in
            guard let self, self.generation == gen, self.item === failed
            else { return }
            self.loadTimeout?.cancel(); self.loadTimeout = nil
            self.stallTimeout?.cancel(); self.stallTimeout = nil
            self.isPlaying = false
            self.isLoading = false
            self.errorMessage = L10n.t("audioLoadFailed")
        }
    }

    @objc private func handleInterruption(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            switch type {
            case .began:
                let wasPlaying = self.isPlaying || self.wantsPlayback
                if wasPlaying { self.pause() }
                self.resumeAfterInterruption = wasPlaying
            case .ended:
                let optionsRaw = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsRaw)
                if self.resumeAfterInterruption, options.contains(.shouldResume) {
                    self.resume()
                }
                self.resumeAfterInterruption = false
            @unknown default:
                break
            }
        }
    }

    @objc private func handleRouteChange(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: raw),
              reason == .oldDeviceUnavailable else { return }
        // Unplug during load/seek counts too: wantsPlayback is
        // true while isPlaying is still false, and the pending
        // begin() would otherwise start on the loudspeaker.
        // Pause the player NOW, before the main-queue hop — that
        // hop was the audible speaker blip — and flag it so a
        // begin() landing before the hop stays silent. An
        // explicit play()/resume() clears the flag, and the hop
        // below only pauses while the flag is still set, so a
        // deliberate restart in between is not undone.
        guard isPlaying || wantsPlayback else { return }
        setRoutePausePending(true)
        player.pause()
        DispatchQueue.main.async { [weak self] in
            guard let self, self.takeRoutePausePending() else { return }
            if self.isPlaying || self.wantsPlayback { self.pause() }
        }
    }

    private func setupRemoteCommands() {
        guard !remoteCommandsReady else { return }
        remoteCommandsReady = true
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            self?.resume(); return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.pause(); return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            guard let self else { return .commandFailed }
            // Loading/seeking toward playback counts as playing:
            // the lock-screen button then pauses the pending
            // begin() instead of "resuming" it (same rule as
            // toggleIfCurrent).
            if self.isPlaying || self.wantsPlayback {
                self.pause()
            } else { self.resume() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            self?.seek(to: event.positionTime)
            return .success
        }
    }

    private func updateNowPlaying() {
        guard trackID != nil else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: subtitle,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? rate : 0,
        ]
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

/// Per-track download progress, isolated from AudioDownloads'
/// published state dictionary (build 98, MED9): progress ticks
/// used to republish the whole dictionary, redrawing the entire
/// adhan/recitations page ~100x per download. Fraction now
/// ticks on this leaf object (only views observing it redraw);
/// the shared dictionary only transitions state and carries a
/// coarse 5% fraction for existing row labels. Sections should
/// swap their inline pct/bar for DownloadProgressText/Bar to
/// get the smooth isolated updates.
final class DownloadProgress: ObservableObject {
    @Published private(set) var fraction: Double = 0
    func set(_ value: Double) {
        // didFinish calls this off the main queue; @Published
        // must publish on main.
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.set(value) }
            return
        }
        let clamped = min(1, max(0, value))
        if abs(clamped - fraction) >= 0.005 || clamped == 0
            || clamped == 1 {
            fraction = clamped
        }
    }
}

/// Leaf progress bar observing only one track's progress.
struct DownloadProgressBar: View {
    @ObservedObject var progress: DownloadProgress
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line(scheme))
                Capsule().fill(LinearGradient(
                    colors: [Theme.emerald2, Theme.goldLight],
                    startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * progress.fraction)
            }
        }
        .frame(height: 5)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityValue(
            L10n.percent(Int(progress.fraction * 100)))
    }
}

/// Leaf progress percent observing only one track's progress.
struct DownloadProgressText: View {
    @ObservedObject var progress: DownloadProgress
    var body: some View {
        Text(L10n.percent(Int(progress.fraction * 100)))
            .monospacedDigit()
    }
}

/// Real offline downloads for adhan/recitation recordings. Files live in
/// Application Support; state and progress come from URLSession itself,
/// sizes from the downloaded file — nothing is simulated.
final class AudioDownloads: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static let shared = AudioDownloads()

    enum State: Equatable {
        case none
        case downloading(Double)
        case downloaded(Int64)
        case failed(String)
    }

    @Published private(set) var states: [String: State] = [:]
    /// Leaf progress objects by track id (MED9). Created on
    /// demand, kept for the session (one small object per
    /// track ever downloaded; rows re-observe the same one).
    private var progressByID: [String: DownloadProgress] = [:]
    func progress(for id: String) -> DownloadProgress {
        lock.lock(); defer { lock.unlock() }
        if let existing = progressByID[id] { return existing }
        let created = DownloadProgress()
        progressByID[id] = created
        return created
    }
    private var tasks: [Int: String] = [:]
    private var tasksByID: [String: URLSessionDownloadTask] = [:]
    /// IDs the user deleted/cancelled while a download was in
    /// flight: a late didFinish must not resurrect the file/state
    /// after delete (build 94 audit: download/delete races).
    private var suppressed: Set<String> = []
    /// Existence+validity cache: rows ask state/localURL on every
    /// render, and stat-ing (let alone sniffing) the file each time
    /// made the 114-row recitations list do file I/O per redraw.
    /// Value is the validated size, nil = known absent/invalid.
    private var fileCache: [String: Int64?] = [:]
    private let lock = NSLock()
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        // Bounded waits: a dead network must end in .failed (with the
        // row's retry), not wait for connectivity forever (#11).
        config.waitsForConnectivity = false
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 600
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    private override init() { super.init() }

    private var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                            in: .userDomainMask).first!
        let dir = base.appendingPathComponent("SakinaAudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func fileURL(for id: String) -> URL {
        let safe = id.unicodeScalars.map {
            CharacterSet.alphanumerics.contains($0) ? Character($0) : "-"
        }
        return folder.appendingPathComponent(String(safe) + ".mp3")
    }

    /// A file only counts as downloaded when it is plausibly the MP3
    /// we asked for: non-trivial size and an ID3 tag or MPEG frame
    /// sync at the head. An empty file or an HTML error page saved
    /// by an older build is NOT a download (it used to show ✓ and
    /// then fail to play offline). Shortest real track (Al-Kawthar)
    /// is well over 10 KB, so the floor cannot reject real audio.
    static func validatedSize(at url: URL) -> Int64? {
        guard let size = (try? FileManager.default.attributesOfItem(
                atPath: url.path))?[.size] as? Int64, size >= 10_000,
              let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let head = try? handle.read(upToCount: 3), head.count == 3 else { return nil }
        let b = [UInt8](head)
        let isID3 = b == [0x49, 0x44, 0x33]                       // "ID3"
        let isFrameSync = b[0] == 0xFF && (b[1] & 0xE0) == 0xE0   // MPEG audio
        return (isID3 || isFrameSync) ? size : nil
    }

    private func cachedSize(for id: String) -> Int64? {
        // Stat+cache under the lock (build 98, MED7): the old
        // stat-outside/store-inside let a delete land between
        // and the stale size resurrect the cache (state showed
        // downloaded for a deleted file). Cache misses are
        // once per track; the 3-byte sniff under lock is brief.
        lock.lock(); defer { lock.unlock() }
        if let hit = fileCache[id] { return hit }
        let size = Self.validatedSize(at: fileURL(for: id))
        fileCache[id] = size
        return size
    }
    private func setCache(_ id: String, _ size: Int64?) {
        lock.lock(); fileCache[id] = size; lock.unlock()
    }

    func localURL(for id: String) -> URL? {
        cachedSize(for: id) != nil ? fileURL(for: id) : nil
    }

    func state(for id: String) -> State {
        if let state = states[id] { return state }
        if let size = cachedSize(for: id) { return .downloaded(size) }
        return .none
    }

    func download(id: String, from url: URL) {
        // Claim the slot synchronously under the lock: two rapid
        // taps (or ensureCached + tap) used to both pass the
        // state check and start duplicate downloads of one file.
        lock.lock()
        if tasksByID[id] != nil { lock.unlock(); return }
        suppressed.remove(id)
        let task = session.downloadTask(with: url)
        tasks[task.taskIdentifier] = id
        tasksByID[id] = task
        lock.unlock()
        if localURL(for: id) != nil {
            lock.lock()
            tasks[task.taskIdentifier] = nil
            if tasksByID[id] === task { tasksByID[id] = nil }
            lock.unlock()
            return
        }
        progress(for: id).set(0)
        DispatchQueue.main.async {
            // A delete/cancel may have landed before this ran.
            self.lock.lock(); let alive = self.tasksByID[id] === task
            self.lock.unlock()
            if alive { self.states[id] = .downloading(0) }
        }
        // A delete landing during the localURL check above
        // suppressed this id: never resume its task.
        lock.lock()
        let suppressedNow = suppressed.contains(id)
        if suppressedNow {
            tasks[task.taskIdentifier] = nil
            if tasksByID[id] === task { tasksByID[id] = nil }
        }
        lock.unlock()
        if suppressedNow { task.cancel(); return }
        task.resume()
    }

    /// Cache a chosen recording for offline use (e.g. the muezzin
    /// picked per prayer) without the user hunting the download
    /// button. No-op when already cached or already downloading.
    func ensureCached(id: String, from url: URL) { download(id: id, from: url) }

    /// User-cancelled download: back to .none (not .failed), and any
    /// partial file is discarded by URLSession itself.
    func cancel(id: String) {
        lock.lock()
        let task = tasksByID[id]
        if task != nil { suppressed.insert(id) }
        lock.unlock()
        guard let task else { return }
        task.cancel()
        progress(for: id).set(0)
        DispatchQueue.main.async {
            // Only if no newer download replaced this task: a
            // delete+redownload must not have its fresh
            // .downloading state wiped by the old cancel.
            self.lock.lock()
            let replaced = self.tasksByID[id] != nil
                && self.tasksByID[id] !== task
            self.lock.unlock()
            guard !replaced else { return }
            if case .downloading = self.states[id] ?? .none {
                self.states[id] = State.none
            }
        }
    }

    /// Forget all download state (storage delete / full reset):
    /// cancels tasks and drops the validity cache so rows stop
    /// showing ✓ for files that no longer exist.
    func resetState() {
        lock.lock()
        let active = Array(tasksByID.values)
        let progresses = Array(progressByID.values)
        suppressed.formUnion(tasksByID.keys)
        tasks = [:]; tasksByID = [:]; fileCache = [:]
        lock.unlock()
        progresses.forEach { $0.set(0) }
        active.forEach { $0.cancel() }
        DispatchQueue.main.async { self.states = [:] }
    }

    func delete(id: String) {
        // Atomic against didFinish's move (build 98, MED7):
        // suppression, file removal and cache clear happen
        // under the same lock didFinish holds across its
        // suppression check + moveItem, so a delete landing
        // between that check and the move can no longer leave
        // a resurrected file/cache behind a .none state.
        lock.lock()
        suppressed.insert(id)
        let task = tasksByID[id]
        try? FileManager.default.removeItem(at: fileURL(for: id))
        fileCache[id] = nil
        lock.unlock()
        task?.cancel()
        progress(for: id).set(0)
        if AudioEngine.shared.isCurrent(id), AudioEngine.shared.isLocalFile {
            AudioEngine.shared.stop()
        }
        DispatchQueue.main.async {
            // A redownload started after this delete owns the
            // state now; do not wipe its .downloading.
            self.lock.lock()
            let redownloading = self.tasksByID[id] != nil
                && !self.suppressed.contains(id)
            self.lock.unlock()
            if !redownloading { self.states[id] = State.none }
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        lock.lock(); let id = tasks[downloadTask.taskIdentifier]; lock.unlock()
        guard let id, totalBytesExpectedToWrite > 0 else { return }
        let fraction = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        DispatchQueue.main.async {
            // Deleted/cancelled meanwhile: do not resurrect a
            // downloading state for a task that no longer exists.
            self.lock.lock()
            let alive = self.tasksByID[id] === downloadTask
                && !self.suppressed.contains(id)
            self.lock.unlock()
            guard alive else { return }
            // Smooth ticks go to the leaf progress object only
            // (MED9); the shared dictionary — observed by the
            // whole page — updates at coarse 5% steps so
            // existing row labels still move without redrawing
            // the page on every percent.
            // Leaf progress only (build 99): the shared
            // states dictionary no longer updates at 5%
            // steps, which redrew the whole audio page
            // ~20x per download. State stays .downloading(0)
            // until downloaded/failed/none transitions.
            self.progress(for: id).set(fraction)
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        lock.lock()
        let id = tasks[downloadTask.taskIdentifier]
        // Identity, not just id (MED7): after delete+redownload
        // the id is live again, but THIS task is superseded —
        // its late finish must not land a file/state over the
        // new download (or resurrect the deleted one).
        let isSuppressed = id.map {
            suppressed.contains($0) || tasksByID[$0] !== downloadTask
        } ?? true
        lock.unlock()
        guard let id, !isSuppressed else { return }
        let destination = fileURL(for: id)
        do {
            if let response = downloadTask.response as? HTTPURLResponse {
                guard (200...299).contains(response.statusCode) else {
                    throw NSError(domain: "SakinaAudio", code: response.statusCode)
                }
                // Reject HTML/JSON error pages served with a 200.
                // octet-stream is allowed: some CDNs label MP3s so,
                // and the magic-byte check below still applies.
                if let mime = response.mimeType?.lowercased(),
                   !mime.hasPrefix("audio/"), mime != "application/octet-stream" {
                    throw NSError(domain: "SakinaAudio", code: -2)
                }
            }
            guard let size = Self.validatedSize(at: location) else {
                throw NSError(domain: "SakinaAudio", code: -3)
            }
            // Suppression/identity re-check AND the move are
            // one locked step (MED7): delete() takes the same
            // lock to suppress+remove, so it either runs
            // wholly before (we abort, nothing lands) or
            // wholly after (it removes the landed file).
            // The old check-then-move gap let a delete in
            // between resurrect file+cache behind .none.
            lock.lock()
            guard !suppressed.contains(id),
                  tasksByID[id] === downloadTask else {
                lock.unlock(); return
            }
            try? FileManager.default.removeItem(at: destination)
            do {
                try FileManager.default.moveItem(at: location,
                                                 to: destination)
            } catch {
                lock.unlock(); throw error
            }
            fileCache[id] = size
            lock.unlock()
            progress(for: id).set(1)
            DispatchQueue.main.async {
                // A delete after the move wins over this state;
                // a superseding redownload owns it instead.
                self.lock.lock()
                let gone = self.suppressed.contains(id)
                    || (self.tasksByID[id] != nil
                        && self.tasksByID[id] !== downloadTask)
                self.lock.unlock()
                if !gone, self.localURL(for: id) != nil {
                    self.states[id] = .downloaded(size)
                }
            }
        } catch {
            lock.lock()
            let suppressedNow = suppressed.contains(id)
                || tasksByID[id] !== downloadTask
            lock.unlock()
            guard !suppressedNow else { return }
            setCache(id, nil)
            progress(for: id).set(0)
            DispatchQueue.main.async {
                self.lock.lock()
                let gone = self.suppressed.contains(id)
                    || (self.tasksByID[id] != nil
                        && self.tasksByID[id] !== downloadTask)
                self.lock.unlock()
                // Never overwrite a downloaded/deleted state with
                // a late failure from a superseded task.
                if !gone, self.localURL(for: id) == nil {
                    self.states[id] = .failed(L10n.t("audioLoadFailed"))
                }
            }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    didCompleteWithError error: Error?) {
        lock.lock()
        let id = tasks.removeValue(forKey: task.taskIdentifier)
        // Owns the id only if no newer download replaced this
        // task (MED7): a superseded task completing must not
        // clear the new download's suppression/state.
        var ownsID = false
        if let id {
            if tasksByID[id] === task {
                tasksByID[id] = nil
                ownsID = true
            } else if tasksByID[id] == nil {
                ownsID = true
            }
            if ownsID { suppressed.remove(id) }
        }
        lock.unlock()
        guard let id, ownsID, let error else { return }
        // A deliberate cancel is not a failure.
        if (error as NSError).code == NSURLErrorCancelled {
            DispatchQueue.main.async {
                if case .downloading = self.states[id] ?? .none {
                    self.states[id] = State.none
                }
            }
            return
        }
        progress(for: id).set(0)
        DispatchQueue.main.async {
            if case .downloaded = self.states[id] ?? .none { return }
            self.states[id] = .failed(L10n.t("audioLoadFailed"))
        }
    }
}

/// Real waveform peaks decoded from a downloaded file (build 95
/// audit #11): the seek bars used to be a seeded pattern for every
/// track. Downloaded recordings up to 30 MB now decode once
/// (cached) into per-bar peaks; streams and very long surahs keep
/// the decorative shape, with real progress/seek either way.
enum WaveformPeaks {
    private static var cache: [String: [Double]] = [:]
    private static var cacheOrder: [String] = []
    private static let lock = NSLock()

    static func load(id: String, url: URL, bars: Int) async -> [Double]? {
        let key = "\(id)|\(bars)"
        lock.lock(); let hit = cache[key]; lock.unlock()
        if let hit { return hit }
        // Detached decode WITH cancellation forwarding
        // (build 99): the old unstructured Task never got
        // cancelled on teardown; a direct call would block
        // the main actor. decode() checks Task.isCancelled.
        let work = Task.detached(priority: .utility) {
            decode(url: url, bars: bars)
        }
        let peaks = await withTaskCancellationHandler {
            await work.value
        } onCancel: {
            work.cancel()
        }
        if let peaks, !Task.isCancelled {
            lock.lock()
            if cache[key] == nil { cacheOrder.append(key) }
            cache[key] = peaks
            // Bounded cache (build 99): keep the newest 24.
            while cacheOrder.count > 24 {
                cache.removeValue(forKey: cacheOrder.removeFirst())
            }
            lock.unlock()
        }
        return peaks
    }

    private static func decode(url: URL, bars: Int) -> [Double]? {
        guard bars > 0,
              let size = (try? FileManager.default.attributesOfItem(
                atPath: url.path))?[.size] as? Int64,
              size <= 30_000_000 else { return nil }
        let asset = AVURLAsset(url: url)
        guard let track = asset.tracks(withMediaType: .audio).first,
              let reader = try? AVAssetReader(asset: asset) else { return nil }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVNumberOfChannelsKey: 1,
        ])
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        guard reader.startReading() else { return nil }
        // Peak per ~4096 samples, then bucket down to `bars`.
        var chunks: [Double] = []
        var chunkPeak = 0.0
        var inChunk = 0
        while let sample = output.copyNextSampleBuffer() {
            if Task.isCancelled { reader.cancelReading(); return nil }
            guard let block = CMSampleBufferGetDataBuffer(sample) else { continue }
            var length = 0
            var pointer: UnsafeMutablePointer<Int8>?
            guard CMBlockBufferGetDataPointer(block, atOffset: 0,
                    lengthAtOffsetOut: nil, totalLengthOut: &length,
                    dataPointerOut: &pointer) == noErr,
                  let pointer, length >= 2 else { continue }
            let count = length / 2
            pointer.withMemoryRebound(to: Int16.self, capacity: count) { samples in
                for i in 0..<count {
                    let v = abs(Double(samples[i])) / 32768
                    if v > chunkPeak { chunkPeak = v }
                    inChunk += 1
                    if inChunk >= 4096 {
                        chunks.append(chunkPeak)
                        chunkPeak = 0; inChunk = 0
                    }
                }
            }
        }
        if inChunk > 0 { chunks.append(chunkPeak) }
        guard reader.status == .completed, !chunks.isEmpty else { return nil }
        let peak = max(0.01, chunks.max() ?? 1)
        return (0..<bars).map { bar in
            let lo = bar * chunks.count / bars
            let hi = max(lo + 1, (bar + 1) * chunks.count / bars)
            return min(1, (chunks[lo..<min(hi, chunks.count)].max() ?? 0) / peak)
        }
    }
}

func audioTimeLabel(_ seconds: Double) -> String {
    guard seconds.isFinite, seconds >= 0 else { return "0:00" }
    let total = Int(seconds.rounded())
    if total >= 3600 {
        return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
    return String(format: "%d:%02d", total / 60, total % 60)
}

func audioSizeLabel(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}
