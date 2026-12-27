import SwiftUI
import UIKit
import UserNotifications

// MARK: - Shared audio section pieces
// Real recordings only. Adhan URLs and recitation reader bases are
// copied from the corrected Sakina website source (`lry-ysy-skyn`)
// and were verified live with HTTP range checks (206 audio/mpeg)
// for all six adhan files and every reader at surahs 1/18/36/114.

enum AdhanCatalog {
    struct Muezzin: Identifiable {
        let id, ar, en, short, desc, initials: String
        let url: URL
        let seed: Int
        /// Localised name (muezzin_<id> in all 7 languages);
        /// Arabic catalog name if the key is ever missing
        /// (L10n.t returns the key itself then).
        var displayName: String {
            let key = "muezzin_\(id)"; let value = L10n.t(key)
            return value == key ? ar : value
        }
        var shortName: String {
            let key = "muezzinShort_\(id)"; let value = L10n.t(key)
            return value == key ? short : value
        }
    }
    static let all: [Muezzin] = [
        Muezzin(id: "makkah", ar: "أذان مكة المكرمة", en: "Makkah Adhan",
                short: "مكة", desc: "من الحرم المكي الشريف", initials: "مك",
                url: URL(string: "https://www.islamcan.com/audio/adhan/azan1.mp3")!, seed: 7),
        Muezzin(id: "madinah", ar: "أذان المدينة المنورة", en: "Madinah Adhan",
                short: "المدينة", desc: "من المسجد النبوي الشريف", initials: "مد",
                url: URL(string: "https://www.islamcan.com/audio/adhan/azan2.mp3")!, seed: 13),
        Muezzin(id: "azhar", ar: "أذان الأزهر", en: "Al-Azhar Adhan",
                short: "الأزهر", desc: "بصوت مؤذني الجامع الأزهر", initials: "أز",
                url: URL(string: "https://www.islamcan.com/audio/adhan/azan3.mp3")!, seed: 21),
        Muezzin(id: "mishary", ar: "مشاري راشد العفاسي", en: "Mishary Alafasy",
                short: "مشاري راشد", desc: "تلاوة هادئة بصوته المعروف", initials: "مش",
                url: URL(string: "https://www.islamcan.com/audio/adhan/azan4.mp3")!, seed: 5),
        Muezzin(id: "qahtani", ar: "ناصر القطامي", en: "Nasser Al-Qatami",
                short: "ناصر القطامي", desc: "صوت رخيم من الرياض", initials: "ن",
                url: URL(string: "https://www.islamcan.com/audio/adhan/azan5.mp3")!, seed: 17),
        Muezzin(id: "fajr", ar: "أذان الفجر", en: "Fajr Adhan",
                short: "أذان الفجر", desc: "مع «الصلاة خير من النوم»", initials: "فج",
                url: URL(string: "https://www.islamcan.com/audio/adhan/azan6.mp3")!, seed: 29),
    ]
    static func byID(_ id: String) -> Muezzin { all.first { $0.id == id } ?? all[0] }
    static func trackID(_ id: String) -> String { "adhan-\(id)" }

    /// Per-prayer defaults exactly as «أصوات الأذان» displays them.
    /// This is the ONLY definition: the page, the notification-tap
    /// player and (via the persisted keys) the scheduler must all
    /// agree, so displayed == played. Previously the page showed
    /// these while playback silently fell back to Makkah/the global
    /// choice when nothing had been saved yet.
    static let defaultPerPrayer = ["fajr": "fajr", "dhuhr": "makkah",
                                   "asr": "madinah", "maghrib": "mishary",
                                   "isha": "qahtani"]
    static let prayerKeys = ["fajr", "dhuhr", "asr", "maghrib", "isha"]

    /// The muezzin for a prayer, persisting the displayed default
    /// explicitly on first read so every other reader of
    /// "adhanFor_<prayer>" (scheduler body text included) sees the
    /// same value the page shows.
    @discardableResult
    static func resolvedID(forPrayer prayer: String) -> String {
        let defaults = UserDefaults.standard
        if let saved = defaults.string(forKey: "adhanFor_\(prayer)"),
           all.contains(where: { $0.id == saved }) { return saved }
        let fallback = defaultPerPrayer[prayer]
            ?? defaults.string(forKey: "adhanChoice") ?? "makkah"
        // No defaults write here (build 102): the scheduler
        // calls this per prayer while scheduling, and the
        // writes churned UserDefaults mid-schedule.
        // persistPerPrayerDefaults is the explicit writer.
        return byID(fallback).id
    }

    /// Persist every displayed per-prayer default up front.
    static func persistPerPrayerDefaults() -> [String: String] {
        let map = Dictionary(uniqueKeysWithValues: prayerKeys.map {
            ($0, resolvedID(forPrayer: $0))
        })
        for (prayer, id) in map {
            UserDefaults.standard.set(id, forKey: "adhanFor_\(prayer)")
        }
        return map
    }
}

enum RecitationCatalog {
    struct Reader: Identifiable {
        let id, ar, en, short, style, initials: String
        let base: String
        let colors: [Color]
        /// Localised name (reader_<id> in all 7 languages);
        /// Arabic catalog name if the key is ever missing.
        var displayName: String {
            let key = "reader_\(id)"; let value = L10n.t(key)
            return value == key ? ar : value
        }
        var shortName: String {
            let key = "readerShort_\(id)"; let value = L10n.t(key)
            return value == key ? short : value
        }
    }
    static let all: [Reader] = [
        Reader(id: "mishary", ar: "مشاري راشد العفاسي", en: "Mishary Alafasy",
               short: "مشاري راشد", style: "مرتّل", initials: "مر",
               base: "https://cdn.mp3quran.net/audio/mishary-alafasy/r1/",
               colors: [SetPal.hex(0x12, 0x80, 0x6a), Theme.emeraldDeep]),
        Reader(id: "maher", ar: "ماهر المعيقلي", en: "Maher Al-Muaiqly",
               short: "ماهر المعيقلي", style: "مرتّل · الحرم المكي", initials: "مم",
               base: "https://cdn.mp3quran.net/audio/maher-muaiqly/r1/",
               colors: [SetPal.hex(0x8a, 0x6a, 0x14), SetPal.hex(0xc4, 0x9a, 0x28)]),
        Reader(id: "abdulbasit", ar: "عبد الباسط عبد الصمد", en: "Abdul Basit",
               short: "عبد الباسط", style: "مجوّد", initials: "عب",
               base: "https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r1/",
               colors: [SetPal.hex(0x27, 0x4b, 0x73), SetPal.hex(0x12, 0x28, 0x3f)]),
        Reader(id: "husary", ar: "محمود خليل الحصري", en: "Mahmoud Khalil Al-Husary",
               short: "الحصري", style: "مرتّل · تعليمي", initials: "مح",
               base: "https://cdn.mp3quran.net/audio/mahmoud-husary/r6/",
               colors: [SetPal.hex(0x5b, 0x3a, 0x6e), SetPal.hex(0x33, 0x20, 0x3f)]),
        Reader(id: "minshawi", ar: "محمد صديق المنشاوي", en: "Muhammad Siddiq Al-Minshawi",
               short: "المنشاوي", style: "مجوّد", initials: "من",
               base: "https://cdn.mp3quran.net/audio/muhammad-minshawi/r2/",
               colors: [SetPal.hex(0x7a, 0x3b, 0x2e), SetPal.hex(0x47, 0x21, 0x1a)]),
    ]
    static func byID(_ id: String) -> Reader { all.first { $0.id == id } ?? all[0] }
    static func url(reader: String, surah: Int) -> URL {
        URL(string: byID(reader).base + String(format: "%03d.mp3", surah))!
    }
    static func trackID(reader: String, surah: Int) -> String {
        "recit-\(reader)-\(String(format: "%03d", surah))"
    }
}

/// Seek bar in the website's waveform shape. For downloaded
/// recordings the bar heights are the file's REAL decoded peaks
/// (WaveformPeaks); streams keep a seeded decorative shape, with
/// the gold played portion and tap/drag seek real either way —
/// the accessibility label says "seek bar", never "waveform".
/// One container pulse while playing (was 40 repeatForever).
struct WaveformBars: View {
    var active: Bool
    var progress: Double = 0
    var bars: Int = 40
    var peaks: [Double]? = nil
    var seed: Int = 7
    var height: CGFloat = 30
    var onDark: Bool = false
    var onSeek: ((Double) -> Void)? = nil
    @State private var phase = false
    @State private var visible = false
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    /// Pulse only while really on screen (build 98): rows
    /// below the fold / scrolled off used to keep pulsing.
    private var pulsing: Bool {
        active && visible && MotionPrefs.audio && envActive
    }
    var body: some View {
        // One Canvas draw, not `bars` Capsule views: the adhan page
        // used to build ~284 capsule views at once (hero + 6 rows).
        // Static when not playing — the pulse only animates the
        // whole canvas scale, and only for the playing track.
        GeometryReader { geo in
        Canvas { context, size in
            let spacing: CGFloat = 2
            let barWidth = max(2, (size.width - CGFloat(bars - 1) * spacing)
                               / CGFloat(max(1, bars)))
            for i in 0..<bars {
                let h = barHeight(i)
                let x = CGFloat(i) * (barWidth + spacing)
                let rect = CGRect(x: x, y: (size.height - h) / 2,
                                  width: barWidth, height: h)
                let played = Double(i) / Double(max(1, bars - 1)) <= progress
                let fill: GraphicsContext.Shading = played
                    ? .linearGradient(Gradient(colors: [Theme.goldLight, Theme.gold]),
                                      startPoint: CGPoint(x: x, y: rect.minY),
                                      endPoint: CGPoint(x: x, y: rect.maxY))
                    : .color(onDark ? Color.white.opacity(0.28)
                                    : Theme.emerald.opacity(0.30))
                context.fill(Path(roundedRect: rect, cornerRadius: barWidth / 2),
                             with: fill)
            }
        }
        .frame(width: geo.size.width, height: geo.size.height)
        .scaleEffect(y: pulsing ? (phase ? 1.12 : 0.82) : 1)
        .animation(pulsing
                   ? .easeInOut(duration: 0.8) : nil, value: phase)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onEnded { value in
            guard let onSeek, geo.size.width > 0 else { return }
            onSeek(min(1, max(0, value.location.x / geo.size.width)))
        })
        }
        // Touch target at least 44pt tall even when the bars
        // themselves are drawn shorter (build 95).
        .frame(height: max(height, 44))
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityLabel(peaks == nil
            ? "\(L10n.t("seekBarWord")) — \(biText("شكل موجة تقريبي — بث أو تسجيل طويل", "Approximate waveform shape — streaming or long recording"))"
            : L10n.t("seekBarWord"))
        .accessibilityValue(pctLabel(progress))
        .accessibilityAdjustableAction { direction in
            guard let onSeek else { return }
            switch direction {
            case .increment: onSeek(min(1, progress + 0.05))
            case .decrement: onSeek(max(0, progress - 0.05))
            @unknown default: break
            }
        }
        .viewportVisibilityGate($visible)
        .onDisappear { visible = false }
        .task(id: "\(pulsing)") {
            phase = false
            guard pulsing else { return }
            while !Task.isCancelled {
                await MotionPrefs.waitWhileSheetPresented(
                    ownDepth: sheetDepth)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.8)) { phase = true }
                // Interruptible: a sheet covering mid-pulse
                // snaps to rest instead of finishing unseen.
                guard await MotionPrefs.sleepUnlessCovered(
                    seconds: 0.8, ownDepth: sheetDepth) else { break }
                withAnimation(.easeInOut(duration: 0.8)) { phase = false }
                guard await MotionPrefs.sleepUnlessCovered(
                    seconds: 0.8, ownDepth: sheetDepth) else { break }
            }
            phase = false
        }
    }
    private func barHeight(_ i: Int) -> CGFloat {
        if let peaks, peaks.count == bars, peaks.indices.contains(i) {
            return max(4, height * CGFloat(min(1, max(0.04, peaks[i]))))
        }
        var x = UInt64(seed &* 2654435761 &+ i &* 40503 &+ 1)
        x ^= x << 13; x ^= x >> 7; x ^= x << 17
        let r = Double(x % 1000) / 1000
        let envelope = 0.45 + 0.55 * sin(Double(i) / Double(max(1, bars - 1)) * .pi)
        return max(4, height * CGFloat(0.18 + 0.82 * r * envelope))
    }
}

/// Waveform + times as a leaf observing only the playback clock, so
/// the 4x/sec tick redraws this row, not the whole audio page.
struct AudioSeekRow: View {
    let trackID: String
    var active: Bool
    var bars: Int = 40
    var seed: Int = 7
    var height: CGFloat = 30
    var onDark: Bool = false
    var timeColor: Color
    var timeSize: CGFloat = 12
    let onTap: (Double) -> Void
    @ObservedObject private var engine = AudioEngine.shared
    @State private var peaks: [Double]? = nil
    /// Visible honesty label (build 95): decorative bars for a
    /// stream or a long recording whose peaks were not decoded
    /// must say so, not pass as a real waveform.
    @State private var shapeNote: String? = nil
    var body: some View {
        // Only the current track's row observes the 4x/sec clock;
        // every other row is static and does not redraw on ticks.
        VStack(spacing: 2) {
        Group {
            if engine.trackID == trackID {
                LiveAudioSeekRow(active: active, bars: bars, seed: seed,
                                 height: height, onDark: onDark,
                                 timeColor: timeColor, timeSize: timeSize,
                                 peaks: peaks, onTap: onTap)
            } else {
                seekRow(progress: 0, current: "0:00", total: "--:--",
                        loading: false)
            }
        }
        if let shapeNote {
            Text(shapeNote)
                .font(AppFont.ui(size: 10.5))
                .foregroundStyle(timeColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        }
        .task(id: trackID) {
            // Real peaks only from a downloaded file on disk.
            peaks = nil
            shapeNote = nil
            guard let url = AudioDownloads.shared.localURL(for: trackID)
            else {
                shapeNote = biText("شكل موجة تقريبي — بث أو تسجيل طويل",
                                   "Approximate waveform shape — streaming or long recording")
                return
            }
            let loaded = await WaveformPeaks.load(id: trackID, url: url,
                                                  bars: bars)
            if !Task.isCancelled {
                peaks = loaded
                // Downloaded but too long to decode peaks for:
                // the seeded shape is still approximate.
                shapeNote = loaded == nil
                    ? biText("شكل موجة تقريبي — بث أو تسجيل طويل",
                             "Approximate waveform shape — streaming or long recording")
                    : nil
            }
        }
    }
    fileprivate func seekRow(progress: Double, current: String,
                             total: String, loading: Bool) -> some View {
        VStack(spacing: 2) {
            WaveformBars(active: active, progress: progress,
                         bars: bars, peaks: peaks, seed: seed,
                         height: height, onDark: onDark, onSeek: onTap)
            HStack {
                Text(current)
                Spacer()
                if loading { Text(L10n.t("audioLoading")) }
                Spacer()
                Text(total)
            }
            .font(AppFont.ui(size: timeSize).monospacedDigit())
            .foregroundStyle(timeColor)
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

private struct LiveAudioSeekRow: View {
    var active: Bool
    var bars: Int
    var seed: Int
    var height: CGFloat
    var onDark: Bool
    var timeColor: Color
    var timeSize: CGFloat
    var peaks: [Double]? = nil
    let onTap: (Double) -> Void
    @ObservedObject private var engine = AudioEngine.shared
    @ObservedObject private var clock = AudioEngine.shared.clock
    var body: some View {
        VStack(spacing: 2) {
            WaveformBars(active: active, progress: engine.progress,
                         bars: bars, peaks: peaks, seed: seed,
                         height: height, onDark: onDark, onSeek: onTap)
            HStack {
                Text(audioTimeLabel(clock.currentTime))
                Spacer()
                if engine.isLoading { Text(L10n.t("audioLoading")) }
                Spacer()
                Text(clock.duration > 0
                     ? audioTimeLabel(clock.duration) : "--:--")
            }
            .font(AppFont.ui(size: timeSize).monospacedDigit())
            .foregroundStyle(timeColor)
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

/// One percent format everywhere (counters were mixing L10n.num,
/// raw Latin digits and ٪/% between rows of the same page).
func pctLabel(_ fraction: Double) -> String {
    L10n.percent(Int(min(1, max(0, fraction)) * 100))
}

/// Section header pattern from the standalone previews:
/// gold diamond bullet + 17pt semibold title + muted hint.
struct AudioSectionHead: View {
    let title: String
    var hint: String = ""
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        HStack(spacing: 10) {
            Rectangle().fill(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                            startPoint: .top, endPoint: .bottom))
                .frame(width: 8, height: 8).rotationEffect(.degrees(45))
                .shadow(color: Theme.gold.opacity(0.45), radius: 3)
            Text(title).font(AppFont.ui(size: 17, weight: .semibold))
            Spacer()
            if !hint.isEmpty {
                Text(hint).font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
            }
        }
        .padding(.horizontal, 2)
    }
}

struct AudioErrorBanner: View {
    @Environment(\.colorScheme) private var scheme
    let message: String
    let retry: () -> Void
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark").foregroundStyle(.red)
            Text(message).font(.caption).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button(setText("حاول تاني", "tryAgainWord"), action: retry)
                .font(.caption.bold()).foregroundStyle(Theme.emeraldText(scheme))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15))
        }
        .padding(12)
        .background(Color.red.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - أصوات الأذان (separate section, website shape, real recordings)
struct AdhanPage: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @ObservedObject private var engine = AudioEngine.shared
    @ObservedObject private var downloads = AudioDownloads.shared
    @AppStorage("adhanChoice") private var choice = "makkah"
    @AppStorage("adhanVolume") private var volume = 0.8
    @AppStorage("adhanFade") private var fade = 10.0
    @AppStorage("adhanFadeOn") private var fadeOn = true
    @AppStorage("adhanVibrate") private var vibrate = true
    @AppStorage("adhanFajrSpecial") private var fajrSpecial = true
    @AppStorage("appearance") private var appearance = "light"
    @AppStorage("motionAudio") private var motionOn = true
    @State private var perPrayer: [String: String] = [:]
    @State private var navSection = "muezzins"
    @State private var navHidden = false
    @State private var lastScrollY: CGFloat = 0
    @State private var previewInFlight = false
    /// Slider writes coalesced: @AppStorage wrote to defaults on
    /// every slider tick. Draft drives UI/engine live; the stored
    /// value is written once, debounced / on release.
    @State private var volumeDraftState: Double? = nil
    private var volumeDraft: Double { volumeDraftState ?? volume }
    @State private var volumeWrite: DispatchWorkItem? = nil

    private let prayers = ["fajr", "dhuhr", "asr", "maghrib", "isha"]
    private let prayerIcons = ["fajr": "sunrise.fill", "dhuhr": "sun.max.fill",
                               "asr": "sun.min.fill", "maghrib": "sunset.fill",
                               "isha": "moon.fill"]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    header.scrollReveal(0, key: "adhan-header")
                    streamNote.scrollReveal(1, key: "adhan-note").padding(.top, 16)
                    if let error = engine.errorMessage,
                       engine.trackID?.hasPrefix("adhan-") == true {
                        AudioErrorBanner(message: error) { engine.retry() }
                            .padding(.top, 12)
                    }
                    hero.scrollReveal(2, key: "adhan-hero").padding(.top, 16)
                    AudioSectionHead(title: setText("المؤذنون", "muezzinsWord"),
                                     hint: setText("٦ أصوات", "sixSounds"))
                        .padding(.top, 26).padding(.bottom, 12)
                        .id("muezzins")
                        .scrollReveal(3, key: "adhan-muezzins-head")
                    muezzinCard.scrollReveal(4, key: "adhan-muezzins")
                    AudioSectionHead(title: L10n.t("soundPerPrayer"),
                                     hint: setText("اختيار مستقل", "independentChoice"))
                        .padding(.top, 26).padding(.bottom, 12)
                        .id("prayers")
                        .scrollReveal(5, key: "adhan-perprayer-head")
                    perPrayerCard.scrollReveal(6, key: "adhan-perprayer")
                    Text(setText("الصوت المختار لكل صلاة بيشتغل كاملًا داخل التطبيق لما تضغط على إشعار الصلاة. صوت الإشعار نفسه هو صوت نظام iOS الافتراضي، لأن iOS لا يسمح ببث أذان كامل كصوت إشعار مجدول.",
                                 "notifSoundLimitLong"))
                        .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 10)
                    applyAllButton.padding(.top, 12)
                        .scrollReveal(7, key: "adhan-apply-all")
                    AudioSectionHead(title: setText("إعدادات التشغيل", "playbackSettings"))
                        .padding(.top, 26).padding(.bottom, 12)
                        .id("settings")
                        .scrollReveal(8, key: "adhan-controls-head")
                    controlsCard.scrollReveal(9, key: "adhan-controls")
                    AudioSectionHead(title: setText("التحميل للاستخدام دون إنترنت", "downloadOfflineTitle"))
                        .padding(.top, 26).padding(.bottom, 12)
                        .scrollReveal(10, key: "adhan-offline-head")
                    offlineCard.scrollReveal(11, key: "adhan-offline")
                    notificationSection.id("notify").padding(.top, 26)
                        .scrollReveal(12, key: "adhan-notify")
                    Text(setText("سكينة ◆ أصوات الأذان — تسجيلات حقيقية", "adhanRealRecordings"))
                        .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                        .frame(maxWidth: .infinity).padding(.top, 30)
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 190)
                .scrollReporter17()
            }
            .background(Theme.bg(scheme))
            .overlay(alignment: .top) { ScrollProgressOverlay() }
            .scrollProgressTracking()
            .overlay(alignment: .bottom) { floatingNav(proxy) }
            .navigationTitle(L10n.t("adhanSounds")).navigationBarTitleDisplayMode(.inline)
            .subpageBarReset()
            .onAppear {
                // Displayed == played: persist the shown defaults
                // explicitly so scheduler/delegate read the same.
                perPrayer = AdhanCatalog.persistPerPrayerDefaults()
                // Toggle state derives from the real Fajr choice,
                // never the other way round after a restore.
                fajrSpecial = perPrayer["fajr"] == "fajr"
            }
        }
    }

    private var chosen: AdhanCatalog.Muezzin { AdhanCatalog.byID(choice) }
    private func nameOf(_ m: AdhanCatalog.Muezzin) -> String {
        m.displayName
    }
    private func track(_ m: AdhanCatalog.Muezzin) -> String { AdhanCatalog.trackID(m.id) }
    private func isPlaying(_ m: AdhanCatalog.Muezzin) -> Bool { engine.isPlayingTrack(track(m)) }
    private func isCurrent(_ m: AdhanCatalog.Muezzin) -> Bool { engine.isCurrent(track(m)) }

    private func play(_ m: AdhanCatalog.Muezzin, restart: Bool = false) {
        if !restart, engine.toggleIfCurrent(track(m)) { return }
        let url = downloads.localURL(for: track(m)) ?? m.url
        engine.play(id: track(m), url: url, title: nameOf(m),
                    subtitle: L10n.t("adhanSounds"),
                    volume: volume, fadeSeconds: fadeOn ? fade : 0) {
            toastCenterOpt?.show(setText("انتهى الأذان", "adhanEnded"), icon: "moon.fill")
        }
    }
    private func select(_ m: AdhanCatalog.Muezzin) {
        choice = m.id
        if vibrate { haptic(true) }
        // No silent auto-download: choosing a muezzin must not
        // spend the user's data/storage. Offline copies are the
        // explicit download buttons; without one the tap streams.
        toastCenterOpt?.show(setTextFmt("تم اختيار «\(m.shortName)» كصوت رئيسي — صوت كل صلاة من قسم «الصوت لكل صلاة»", "adhanChosenNotifTap", "\(m.shortName)"),
                    icon: "speaker.wave.2.fill")
        NotificationScheduler.rescheduleAll()
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 12) {
                    Rectangle().fill(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                    startPoint: .top, endPoint: .bottom))
                        .frame(width: 11, height: 11).rotationEffect(.degrees(45))
                        .shadow(color: Theme.gold.opacity(0.5), radius: 4)
                    Text(L10n.t("adhanSounds")).font(AppFont.display(size: 32))
                }
                Text(setText("اختر صوت المؤذن، وخصّص صوتًا لكل صلاة", "chooseMuezzinVoice"))
                    .font(AppFont.ui(size: 13.5)).foregroundStyle(Theme.muted(scheme))
            }
            Spacer()
            Button {
                appearance = scheme == .dark ? "light" : "dark"
            } label: {
                Image(systemName: scheme == .dark ? "sun.max.fill" : "moon.fill")
                    .font(AppFont.ui(size: 18)).foregroundStyle(Theme.emeraldText(scheme))
                    .frame(width: 44, height: 44)
                    .background(Theme.card(scheme)).clipShape(Circle())
                    .contentShape(Circle())
                    .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
            }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
        .padding(.top, 6)
    }

    private var streamNote: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.goldText(scheme))
            Text(L10n.t("audioStreamNote")).font(AppFont.ui(size: 13))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Theme.gold.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(Theme.gold.opacity(0.35), lineWidth: 1))
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.10))
                    Circle().stroke(Theme.goldLight.opacity(0.45), lineWidth: 1)
                    Image(systemName: "moon.fill").font(AppFont.ui(size: 26))
                        .foregroundStyle(Theme.goldLight)
                }
                .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(setText("الصوت المختار حاليًا", "currentlySelectedSound"))
                        .font(AppFont.ui(size: 12)).foregroundStyle(Theme.onAccentSoft)
                    Text(nameOf(chosen)).font(AppFont.display(size: 26))
                        .foregroundStyle(.white).lineLimit(2)
                        .id(chosen.id)
                        .transition(.opacity.combined(with: .offset(y: 10)))
                    Text(chosen.desc).font(AppFont.ui(size: 12.5))
                        .foregroundStyle(Theme.onAccentSoft)
                }
                Spacer(minLength: 0)
            }
            AudioSeekRow(trackID: track(chosen), active: isPlaying(chosen),
                         bars: 44, seed: chosen.seed, height: 44, onDark: true,
                         timeColor: Theme.onAccentSoft) { fraction in
                if isCurrent(chosen), engine.duration > 0 {
                    engine.seek(to: fraction * engine.duration)
                } else { play(chosen) }
            }
            .padding(.top, 14)
            HStack(spacing: 12) {
                Button { play(chosen) } label: {
                    Group {
                        if isCurrent(chosen), engine.isLoading {
                            ProgressView().tint(Theme.emeraldDeep)
                        } else {
                            Image(systemName: isPlaying(chosen) ? "pause.fill" : "play.fill")
                                .font(AppFont.ui(size: 24, weight: .bold))
                                .foregroundStyle(Theme.emeraldDeep)
                        }
                    }
                    .frame(width: 58, height: 58)
                    .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Circle())
                    .shadow(color: Theme.gold.opacity(0.45), radius: 10, y: 5)
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .accessibilityLabel("\(isPlaying(chosen) ? biText("إيقاف مؤقت", "Pause") : biText("تشغيل", "Play")) — \(nameOf(chosen))")
                Text(setText("اضغط تشغيل لسماع الأذان الحقيقي، واضغط على أي مؤذن بالأسفل لاختياره.",
                             "adhanPlayNote"))
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.onAccentSoft)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.top, 12)
        }
        .padding(20)
        .background(
            ZStack(alignment: .topTrailing) {
                LinearGradient(colors: [Theme.emerald, Theme.emeraldDeep],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Rectangle().stroke(Theme.goldLight.opacity(0.28), lineWidth: 1)
                    .frame(width: 150, height: 150).rotationEffect(.degrees(45))
                    .offset(x: 70, y: -80)
                Rectangle().stroke(Theme.goldLight.opacity(0.16), lineWidth: 1)
                    .frame(width: 90, height: 90).rotationEffect(.degrees(45))
                    .offset(x: 30, y: -50)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .shadow(color: Theme.emeraldDeep.opacity(0.35), radius: 19, y: 18)
        .animation(MotionPrefs.anim("motionEntrance", MotionPrefs.revealCurve), value: chosen.id)
    }

    private var muezzinCard: some View {
        SetCard {
            ForEach(Array(AdhanCatalog.all.enumerated()), id: \.element.id) { idx, m in
                if idx > 0 { SetDivider() }
                muezzinRow(m).scrollReveal(idx + 10, side: true, key: "muezzin-\(m.id)")
            }
        }
    }

    private func muezzinRow(_ m: AdhanCatalog.Muezzin) -> some View {
        let selected = choice == m.id
        let state = downloads.state(for: track(m))
        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(m.initials).font(AppFont.display(size: 17))
                    .foregroundStyle(selected ? .white : SetPal.emerald2)
                    .frame(width: 48, height: 48)
                    .background(selected
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [Theme.emerald, Theme.emeraldDeep],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(SetPal.emerald2.opacity(0.12)))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(Theme.line(scheme), lineWidth: selected ? 0 : 1))
                Button { select(m) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(nameOf(m)).font(AppFont.ui(size: 15.5, weight: .semibold))
                                .foregroundStyle(.primary).lineLimit(2)
                            if selected {
                                Text(setText("المختار حاليًا", "currentlySelected"))
                                    .font(AppFont.ui(size: 10.5, weight: .bold))
                                    .foregroundStyle(Theme.emeraldDeep)
                                    .padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                               startPoint: .leading, endPoint: .trailing))
                                    .clipShape(Capsule())
                            }
                        }
                        Text(L10n.t("muezzinDesc_\(m.id)")).font(AppFont.ui(size: 12.5))
                            .foregroundStyle(Theme.muted(scheme)).lineLimit(2)
                        HStack(spacing: 10) {
                            if isCurrent(m), engine.duration > 0 {
                                Text(audioTimeLabel(engine.duration))
                                    .font(AppFont.ui(size: 11.5).monospacedDigit())
                            }
                            switch state {
                            case .downloaded(let size):
                                Text("\(L10n.t("downloadedWord")) · \(audioSizeLabel(size))")
                            case .downloading:
                                HStack(spacing: 4) { Text(L10n.t("downloadingWord")); DownloadProgressText(progress: downloads.progress(for: track(m))) }
                            case .failed:
                                Text(L10n.t("audioLoadFailed")).foregroundStyle(.red)
                            case .none:
                                EmptyView()
                            }
                        }
                        .font(AppFont.ui(size: 11.5)).foregroundStyle(Theme.muted(scheme))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }.buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
                Button { select(m) } label: {
                    ZStack {
                        Circle().fill(selected
                                      ? AnyShapeStyle(LinearGradient(
                                            colors: [Theme.goldLight, Theme.gold],
                                            startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(Color.clear))
                        Circle().stroke(selected ? Color.clear : Theme.muted(scheme).opacity(0.5),
                                        lineWidth: 2)
                        if selected {
                            Image(systemName: "checkmark").font(AppFont.ui(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 26, height: 26)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
                    .scaleEffect(selected ? 1 : 0.9)
                    .animation(MotionPrefs.anim("motionPress", MotionPrefs.pressCurve), value: selected)
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            HStack(spacing: 10) {
                Button { play(m) } label: {
                    Group {
                        if isCurrent(m), engine.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: isPlaying(m) ? "pause.fill" : "play.fill")
                                .font(AppFont.ui(size: 18, weight: .bold)).foregroundStyle(.white)
                        }
                    }
                    .frame(width: 44, height: 44)
                    .background(SetPal.emerald2).clipShape(Circle())
                    .shadow(color: SetPal.emerald2.opacity(0.35), radius: 6, y: 3)
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .accessibilityLabel("\(isPlaying(m) ? biText("إيقاف مؤقت", "Pause") : biText("تشغيل", "Play")) — \(nameOf(m))")
                AudioSeekRow(trackID: track(m), active: isPlaying(m),
                             bars: 40, seed: m.seed, height: 30,
                             timeColor: Theme.muted(scheme), timeSize: 11) { fraction in
                    if isCurrent(m), engine.duration > 0 {
                        engine.seek(to: fraction * engine.duration)
                    } else { play(m) }
                }
                downloadButton(m, state: state)
            }
            .padding(.top, 12)
            if case .downloading = state {
                DownloadProgressBar(progress: downloads.progress(for: track(m)))
                    .padding(.top, 10)
            }
        }
        .padding(.horizontal, 14).padding(.top, 14).padding(.bottom, 12)
        .background(selected
                    ? LinearGradient(colors: [SetPal.emerald2.opacity(0.13), .clear],
                                     startPoint: .leading, endPoint: .trailing)
                    : LinearGradient(colors: [.clear, .clear],
                                     startPoint: .leading, endPoint: .trailing))
        .overlay(alignment: .leading) {
            if selected {
                Capsule().fill(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                              startPoint: .top, endPoint: .bottom))
                    .frame(width: 4).padding(.vertical, 14)
            }
        }
    }

    private func downloadButton(_ m: AdhanCatalog.Muezzin,
                                state: AudioDownloads.State) -> some View {
        Button {
            switch state {
            case .downloaded:
                downloads.delete(id: track(m))
                toastCenterOpt?.show(setTextFmt("تم حذف تحميل «\(m.shortName)»", "downloadDeletedNamed", "\(m.shortName)"),
                            icon: "trash.fill")
            case .downloading:
                downloads.cancel(id: track(m))
                toastCenterOpt?.show(setTextFmt("أُلغي تحميل «\(m.shortName)»", "downloadCancelledNamed", "\(m.shortName)"),
                            icon: "xmark.circle.fill")
            case .none, .failed:
                downloads.download(id: track(m), from: m.url)
                toastCenterOpt?.show(setTextFmt("جارٍ تحميل «\(m.shortName)»", "downloadingNamed", "\(m.shortName)"),
                            icon: "arrow.down.circle.fill")
            }
        } label: {
            Group {
                switch state {
                case .downloaded:
                    Image(systemName: "checkmark").foregroundStyle(Theme.emeraldText(scheme))
                case .downloading:
                    VStack(spacing: 0) {
                        DownloadProgressText(progress: downloads.progress(for: track(m))).font(AppFont.ui(size: 10, weight: .bold))
                        Image(systemName: "xmark").font(AppFont.ui(size: 9, weight: .bold))
                    }
                    .foregroundStyle(Theme.emeraldText(scheme))
                case .none, .failed:
                    Image(systemName: "arrow.down.to.line").foregroundStyle(Theme.emeraldText(scheme))
                }
            }
            .font(AppFont.ui(size: 17, weight: .semibold))
            .frame(width: 44, height: 44)
            .background(Theme.card(scheme)).clipShape(Circle())
            .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .accessibilityLabel(L10n.t("downloadWord"))
    }

    private var perPrayerCard: some View {
        let times = PrayerDayCache.times(on: Date())
        return SetCard {
            ForEach(Array(prayers.enumerated()), id: \.element) { idx, key in
                if idx > 0 { SetDivider() }
                HStack(spacing: 12) {
                    Image(systemName: prayerIcons[key] ?? "moon.fill")
                        .font(AppFont.ui(size: 19)).foregroundStyle(Theme.goldText(scheme))
                        .frame(width: 40, height: 40)
                        .background(Theme.gold.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Prayer(rawValue: key)?.localizedName ?? key)
                            .font(AppFont.ui(size: 15, weight: .semibold))
                        if let item = times.ordered.first(where: { $0.prayer.rawValue == key }) {
                            Text(Fmt.time(item.time)).font(AppFont.ui(size: 11.5))
                                .foregroundStyle(Theme.muted(scheme))
                        }
                    }
                    Spacer()
                    Menu {
                        ForEach(AdhanCatalog.all) { m in
                            Button {
                                perPrayer[key] = m.id
                                UserDefaults.standard.set(m.id, forKey: "adhanFor_\(key)")
                                if key == "fajr" { fajrSpecial = m.id == "fajr" }
                                toastCenterOpt?.show(setTextFmt("عند الضغط على إشعار \(Prayer(rawValue: key)?.localizedName ?? key) هيشتغل الأذان داخل التطبيق بصوت «\(m.shortName)»", "adhanOnNotifTap", "\(Prayer(rawValue: key)?.localizedName ?? key)", "\(m.shortName)"), icon: "speaker.wave.2.fill")
                                NotificationScheduler.rescheduleAll()
                            } label: {
                                if (perPrayer[key]
                                    ?? AdhanCatalog.defaultPerPrayer[key]) == m.id {
                                    Label(m.shortName, systemImage: "checkmark")
                                } else { Text(m.shortName) }
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(AdhanCatalog.byID(perPrayer[key]
                                ?? AdhanCatalog.defaultPerPrayer[key] ?? choice).shortName)
                                .font(AppFont.ui(size: 13.5)).lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(AppFont.ui(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 10).padding(.vertical, 9)
                        .frame(minHeight: 44)
                        .background(Theme.line(scheme).opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.line(scheme), lineWidth: 1))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .scrollReveal(idx + 30, side: true, key: "perPrayer-\(idx)")
            }
        }
    }

    private var applyAllButton: some View {
        Button {
            for p in prayers {
                perPrayer[p] = choice
                UserDefaults.standard.set(choice, forKey: "adhanFor_\(p)")
            }
            fajrSpecial = choice == "fajr"
            toastCenterOpt?.show(setTextFmt("تم تطبيق «\(chosen.shortName)» على كل الصلوات", "adhanAppliedAll", "\(chosen.shortName)"),
                        icon: "checkmark.circle.fill")
            NotificationScheduler.rescheduleAll()
        } label: {
            Text(setText("تطبيق الصوت المختار على كل الصلوات", "applySoundAllPrayers"))
                .font(AppFont.ui(size: 14, weight: .semibold)).foregroundStyle(Theme.emeraldText(scheme))
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(SetPal.emerald2.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(Theme.line(scheme), lineWidth: 1))
        }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    private func commitVolume() {
        volumeWrite?.cancel(); volumeWrite = nil
        if let v = volumeDraftState, v != volume { volume = v }
    }

    private func settingRow(icon: String, title: String, desc: String,
                            toggle: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(AppFont.ui(size: 18)).foregroundStyle(Theme.goldText(scheme))
                .frame(width: 40, height: 40)
                .background(Theme.gold.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(AppFont.ui(size: 14.5, weight: .semibold))
                Text(desc).font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Toggle("", isOn: toggle).labelsHidden().tint(SetPal.emerald2)
                .accessibilityLabel(title)
                .accessibilityHint(desc)
        }
        .padding(14)
    }

    private var controlsCard: some View {
        SetCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "speaker.wave.2.fill").font(AppFont.ui(size: 18))
                        .foregroundStyle(Theme.goldText(scheme))
                        .frame(width: 40, height: 40)
                        .background(Theme.gold.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(setText("مستوى الصوت", "volumeLevel"))
                            .font(AppFont.ui(size: 14.5, weight: .semibold))
                        Text(setText("يُطبَّق على تشغيل الأذان داخل التطبيق — المعاينة والضغط على الإشعار (مش صوت الإشعار نفسه)", "adhanPreviewOnly"))
                            .fixedSize(horizontal: false, vertical: true)
                            .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                    }
                    Spacer()
                    Text(pctLabel(volumeDraft))
                        .font(AppFont.ui(size: 15, weight: .bold).monospacedDigit())
                        .foregroundStyle(Theme.goldText(scheme))
                }
                Slider(value: Binding(get: { volumeDraft },
                                      set: { volumeDraftState = $0 }),
                       in: 0...1, onEditingChanged: { editing in
                    if !editing { commitVolume() }
                }).tint(SetPal.emerald2)
                    .onChange(of: volumeDraftState) { _, v in
                        guard let v else { return }
                        // Adhan volume must not change a recitation
                        // that happens to be playing.
                        if engine.trackID?.hasPrefix("adhan-") == true {
                            engine.setVolume(v)
                        }
                        volumeWrite?.cancel()
                        let work = DispatchWorkItem { commitVolume() }
                        volumeWrite = work
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6,
                                                      execute: work)
                    }
            }
            .padding(14)
            SetDivider()
            settingRow(icon: "chart.line.uptrend.xyaxis", title: L10n.t("fadeIn"),
                       desc: setText("يرتفع الصوت بهدوء في أول الأذان", "fadeInDesc2"),
                       toggle: $fadeOn)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(setText("مدة البدء التدريجي", "fadeInDuration"))
                        .font(AppFont.ui(size: 14.5, weight: .semibold))
                    Text(setText("الوقت حتى يصل الصوت لمستواه الكامل", "fadeInFullLevel"))
                        .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                }
                Spacer()
                HStack(spacing: 3) {
                    ForEach([5.0, 10, 15], id: \.self) { s in
                        Button("\(L10n.num(Int(s))) \(setText("ث", "secondShort"))") { fade = s }
                            .font(AppFont.ui(size: 12.5, weight: fade == s ? .bold : .regular))
                            .foregroundStyle(fade == s ? .white : Theme.muted(scheme))
                            .padding(.horizontal, 12).frame(minHeight: 44)
                            .background(fade == s ? SetPal.emerald2 : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15))
                    }
                }
                .padding(3).background(Theme.line(scheme).opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .opacity(fadeOn ? 1 : 0.45)
                .disabled(!fadeOn)
                .animation(MotionPrefs.anim("motionPress", MotionPrefs.pressCurve), value: fade)
            }
            .padding(.horizontal, 14).padding(.bottom, 14)
            SetDivider()
            settingRow(icon: "iphone.radiowaves.left.and.right", title: L10n.t("vibration"),
                       desc: setText("يهتز الهاتف عند الضغط على إشعار الأذان، وتجربته، واختيار الصوت", "adhanVibrateDesc"),
                       toggle: $vibrate)
                .onChange(of: vibrate) { _, on in if on { haptic(true) } }
            SetDivider()
            settingRow(icon: "sunrise.fill", title: L10n.t("fajrSpecialSound"),
                       desc: setText("عند الضغط على إشعار الفجر بيشتغل «أذان الفجر» داخل التطبيق", "fajrNotifTap"),
                       toggle: $fajrSpecial)
                .onChange(of: fajrSpecial) { _, on in
                    // The toggle must change the actual recording
                    // both ways (was: off did nothing, so Fajr kept
                    // playing the special adhan while showing off).
                    if on {
                        perPrayer["fajr"] = "fajr"
                        UserDefaults.standard.set("fajr", forKey: "adhanFor_fajr")
                    } else if perPrayer["fajr"] == "fajr"
                                || UserDefaults.standard.string(forKey: "adhanFor_fajr") == "fajr" {
                        let fallback = choice == "fajr" ? "makkah" : choice
                        perPrayer["fajr"] = fallback
                        UserDefaults.standard.set(fallback, forKey: "adhanFor_fajr")
                        toastCenterOpt?.show(setTextFmt("أذان الفجر بقى بصوت «\(AdhanCatalog.byID(fallback).shortName)»", "adhanChosenNotifTap", "\(AdhanCatalog.byID(fallback).shortName)"),
                                    icon: "sunrise.fill")
                    }
                    NotificationScheduler.rescheduleAll()
                }
            SetDivider()
            settingRow(icon: "waveform", title: setText("الحركات والمؤثرات", "motionSection"),
                       desc: setText("دخول البطاقات، حركة الموجة، والانتقالات الناعمة", "motionCardsDesc"),
                       toggle: $motionOn)
        }
    }

    private var downloadedCount: Int {
        AdhanCatalog.all.filter {
            if case .downloaded = downloads.state(for: track($0)) { return true }
            return false
        }.count
    }
    private var downloadedBytes: Int64 {
        AdhanCatalog.all.reduce(0) { sum, m in
            if case .downloaded(let size) = downloads.state(for: track(m)) { return sum + size }
            return sum
        }
    }
    private var offlineCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "arrow.down.to.line").font(AppFont.ui(size: 20))
                    .foregroundStyle(Theme.goldText(scheme))
                    .frame(width: 46, height: 46)
                    .background(Theme.gold.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 2) {
                    Text(setText("كل الأصوات الستة", "allSixSounds"))
                        .font(AppFont.ui(size: 15, weight: .semibold))
                    Text(downloadedCount == 6
                         ? setText("كل الأصوات محمّلة وتعمل دون اتصال", "allSoundsOffline")
                         : setTextFmt("محمّل \(L10n.num(downloadedCount)) من ٦", "downloadedCountOf6", "\(L10n.num(downloadedCount))"))
                        .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(audioSizeLabel(downloadedBytes))
                        .font(AppFont.ui(size: 16, weight: .bold).monospacedDigit())
                        .foregroundStyle(Theme.goldText(scheme))
                    Text(setText("على الجهاز", "onDeviceWord"))
                        .font(AppFont.ui(size: 11)).foregroundStyle(Theme.muted(scheme))
                }
            }
            Button {
                for m in AdhanCatalog.all
                where downloads.localURL(for: track(m)) == nil {
                    downloads.download(id: track(m), from: m.url)
                }
                toastCenterOpt?.show(setText("جارٍ تحميل الأصوات الستة", "downloadingSix"),
                            icon: "arrow.down.circle.fill")
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: downloadedCount == 6 ? "checkmark" : "arrow.down.to.line")
                    Text(downloadedCount == 6
                         ? setText("تم تحميل الكل", "allDownloaded")
                         : setText("تحميل الكل", "downloadAll"))
                }
                .font(AppFont.ui(size: 14.5, weight: .bold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                           startPoint: .leading, endPoint: .trailing))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .opacity(downloadedCount == 6 ? 0.75 : 1)
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            .disabled(downloadedCount == 6)
        }
        .padding(16)
        .background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line(scheme), lineWidth: 1))
    }

    private var notificationSection: some View {
        VStack(spacing: 0) {
            Button { previewNotification() } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bell.fill").font(AppFont.ui(size: 19))
                    Text(setText("جرّب إشعار الأذان", "tryAdhanNotification"))
                }
                .font(AppFont.ui(size: 15, weight: .bold))
                .foregroundStyle(Theme.emeraldDeep)
                .frame(maxWidth: .infinity).padding(.vertical, 15)
                .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                           startPoint: .leading, endPoint: .trailing))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .shadow(color: Theme.gold.opacity(0.4), radius: 10, y: 6)
            }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            Text(setText("هيظهر إشعار تجريبي بصوت نظام iOS الافتراضي، واضغط عليه لتشغيل أذان الصلاة القادمة كاملًا داخل التطبيق بصوت المؤذن المختار، مع اهتزاز لو مفعّل.",
                         "adhanNotifPreviewDesc2"))
                .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                .multilineTextAlignment(.center).padding(.top, 9)
            Text(L10n.t("notifSoundLimit"))
                .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                .multilineTextAlignment(.center).padding(.top, 6)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func previewNotification() {
        // One preview at a time; rapid taps used to stack banners
        // and notifications for the same preview.
        guard !previewInFlight else { return }
        previewInFlight = true
        let next = PrayerDayCache.nextAndPrevious(at: Date()).next
        let key = next.0.rawValue
        // Same resolved muezzin the real prayer tap would play.
        let m = AdhanCatalog.byID(AdhanCatalog.resolvedID(forPrayer: key))
        perPrayer[key] = m.id
        if vibrate {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        let center = UNUserNotificationCenter.current()
        // Reset/restore during the permission prompt must not let
        // this preview land afterwards (epoch guard, audit #5).
        let epoch = NotificationScheduler.epoch
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            Task { @MainActor in
                guard epoch == NotificationScheduler.epoch else {
                    previewInFlight = false
                    return
                }
                guard granted else {
                    previewInFlight = false
                    play(m)
                    toastCenterOpt?.show(setText("الإشعارات مقفولة من إعدادات iOS — شغّلنا الأذان داخل التطبيق للتجربة", "notifDeniedPreviewPlays"),
                                     icon: "bell.slash.fill")
                    return
                }
                // Banner or sound off in iOS Settings (build 99):
                // the preview notification would arrive silent/
                // invisible — play in-app and say why instead.
                let settings = await center.notificationSettings()
                guard epoch == NotificationScheduler.epoch else {
                    previewInFlight = false
                    return
                }
                if settings.alertSetting == .disabled
                    || settings.alertStyle == .none
                    || settings.soundSetting == .disabled {
                    previewInFlight = false
                    play(m)
                    toastCenterOpt?.show(biText("بانر أو صوت الإشعارات مقفول من إعدادات iOS — شغّلنا الأذان داخل التطبيق للتجربة", "Notification banner or sound is off in iOS Settings — playing the adhan in-app instead"),
                                         icon: "bell.slash.fill")
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = setTextFmt("حان وقت صلاة \(next.0.localizedName)", "prayerTimeForFmt", "\(next.0.localizedName)")
                content.body = setTextFmt("اضغط لتشغيل الأذان كاملًا داخل التطبيق بصوت \(nameOf(m)) — صوت الإشعار نفسه افتراضي النظام", "tapPlayFullAdhanNote", "\(nameOf(m))")
                content.sound = .default
                content.userInfo = ["kind": "prayer", "prayer": key, "muezzin": m.id]
                let previewFire = Date().addingTimeInterval(3)
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
                // Budget: the preview takes the spare slot; if the
                // pending list is already at the iOS cap, drop the
                // farthest scheduled prayer alert (renewed on next
                // open/reschedule) instead of letting iOS drop the
                // preview or a nearer alert silently.
                center.getPendingNotificationRequests { pending in
                    guard epoch == NotificationScheduler.epoch else {
                        DispatchQueue.main.async { previewInFlight = false }
                        return
                    }
                    let others = pending.filter { $0.identifier != "adhan-preview" }
                    if others.count >= 64 {
                        // Drop enough farthest prayer alerts to fit
                        // under the cap. Farthest by numeric day
                        // offset — string sort ranked prayer-9
                        // after prayer-11 and dropped the wrong one.
                        func dayOffset(_ id: String) -> Int {
                            Int(id.split(separator: "-").dropFirst().first ?? "") ?? 0
                        }
                        let farthest = others
                            .filter { $0.identifier.hasPrefix("prayer-") }
                            .sorted { dayOffset($0.identifier) > dayOffset($1.identifier) }
                            .prefix(others.count - 63)
                        if !farthest.isEmpty {
                            center.removePendingNotificationRequests(
                                withIdentifiers: farthest.map(\.identifier))
                        }
                    }
                    center.add(UNNotificationRequest(identifier: "adhan-preview",
                                                     content: content, trigger: trigger)) { _ in
                        // In-flight add landing after a reset:
                        // remove it again (epoch moved on) — but
                        // only if the pending preview is still
                        // THIS one (fire date match); a newer
                        // post-reset preview reuses the identifier
                        // and must survive (build 98 SMALL3).
                        if epoch != NotificationScheduler.epoch {
                            center.getPendingNotificationRequests { pending in
                                let mine = pending.first {
                                    $0.identifier == "adhan-preview"
                                }
                                if let fire = (mine?.trigger as?
                                    UNTimeIntervalNotificationTrigger)?
                                    .nextTriggerDate(),
                                   abs(fire.timeIntervalSince(previewFire)) < 1.5 {
                                    center.removePendingNotificationRequests(
                                        withIdentifiers: ["adhan-preview"])
                                }
                            }
                        }
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                        previewInFlight = false
                    }
                }
            }
        }
    }

    private func floatingNav(_ proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 0) {
            ForEach([("muezzins", setText("المؤذنون", "muezzinsWord")),
                     ("prayers", setText("الصلوات", "prayersWord")),
                     ("settings", setText("الإعدادات", "settings")),
                     ("notify", setText("الإشعار", "notificationWord"))], id: \.0) { item in
                Button {
                    navSection = item.0
                    MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.5)) {
                        proxy.scrollTo(item.0, anchor: .top)
                    }
                } label: {
                    Text(item.1).font(AppFont.ui(size: 13, weight: .semibold))
                        .foregroundStyle(navSection == item.0 ? .white : Theme.muted(scheme))
                        .padding(.horizontal, 15).frame(minHeight: 44)
                        .background(navSection == item.0
                                    ? AnyShapeStyle(LinearGradient(
                                        colors: [SetPal.emerald2, SetPal.emerald],
                                        startPoint: .leading, endPoint: .trailing))
                                    : AnyShapeStyle(Color.clear))
                        .clipShape(Capsule())
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
        .padding(.horizontal, 12).padding(.bottom, 96)
        .animation(MotionPrefs.anim("motionPage", MotionPrefs.indicatorCurve), value: navSection)
    }
}

// MARK: - التلاوات (separate section, website shape, real streams)
struct RecitationsPage: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @ObservedObject private var engine = AudioEngine.shared
    @ObservedObject private var downloads = AudioDownloads.shared
    @State private var surahs: [Surah] = []
    @State private var query = ""
    @State private var debouncedQuery = ""
    @State private var filter = "all"
    @State private var current: Int? = nil
    @AppStorage("recitSpeed") private var speed = 1.0
    @AppStorage("recitRepeatMode") private var repeatMode = 0 // 0 off, 1 all, 2 one
    @ObservedObject private var sleepTimer = SleepTimerStore.shared
    private var sleepEnds: Date? { sleepTimer.ends }
    @State private var miniVisible = false
    /// Press feedback for the tap-gesture rows (surah row, mini
    /// player), which cannot take a ButtonStyle because they
    /// contain their own buttons.
    @State private var pressedSurahRow: Int? = nil
    @State private var pressedMiniPlayer = false
    @AppStorage("recitFavourites") private var favRaw = ""
    @AppStorage("recitLastSurah") private var lastSurah = 0  // 0 = never listened
    @AppStorage("recitLastReader") private var lastReader = "mishary"
    @AppStorage("recitLastPosition") private var lastPosition = 0.0
    @AppStorage("recitLastDuration") private var lastDuration = 0.0
    @AppStorage("appearance") private var appearance = "light"
    @AppStorage("motionAudio") private var motionOn = true
    /// Precomputed once when the mushaf loads: normalised
    /// name+transliteration per surah. `filtered` used to re-run
    /// Arabic normalisation over all 114 names (and re-parse the
    /// favourites string, and stat files) on every render.
    @State private var searchIndex: [Int: String] = [:]
    @State private var favSet: Set<Int> = []
    /// Downloaded surah numbers for the current reader, refreshed
    /// when download state changes — not file-checked per row.
    @State private var downloadedSet: Set<Int> = []

    private var reader: String { lastReader }
    private var favs: Set<Int> { favSet }
    private func refreshDownloaded() {
        downloadedSet = Set(surahs.map(\.n).filter {
            downloads.localURL(for: track($0)) != nil
        })
    }
    private var filtered: [Surah] {
        let q = debouncedQuery.trimmingCharacters(in: .whitespaces)
        let normQ = q.isEmpty ? "" : ArabicSearch.norm(q)
        let lowerQ = q.lowercased()
        return surahs.filter { s in
            let filterOK: Bool = {
                switch filter {
                case "fav": return favSet.contains(s.n)
                case "downloaded": return downloadedSet.contains(s.n)
                default: return true
                }
            }()
            guard filterOK else { return false }
            if q.isEmpty { return true }
            if let hay = searchIndex[s.n] { return hay.contains(normQ) }
            return ArabicSearch.matches(s.name, q)
                || s.en.lowercased().contains(lowerQ)
                || "\(s.n)" == q || L10n.num(s.n) == q
        }
    }
    private var currentSurah: Surah? { surahs.first { $0.n == (current ?? (lastSurah > 0 ? lastSurah : 18)) } }
    private func track(_ n: Int, reader: String? = nil) -> String {
        RecitationCatalog.trackID(reader: reader ?? self.reader, surah: n)
    }
    private func isCurrent(_ n: Int) -> Bool { engine.isCurrent(track(n)) }
    private func isPlaying(_ n: Int) -> Bool { engine.isPlayingTrack(track(n)) }
    private var anyPlaying: Bool {
        engine.trackID?.hasPrefix("recit-") == true && engine.isPlaying
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    header.scrollReveal(100, key: "recit-header")
                    continueCard.scrollReveal(101, key: "recit-continue").padding(.top, 18)
                    if let error = engine.errorMessage,
                       engine.trackID?.hasPrefix("recit-") == true {
                        AudioErrorBanner(message: error) {
                            engine.retry()
                        }.padding(.top, 12)
                    }
                    AudioSectionHead(title: setText("القرّاء", "readersWord"),
                                     hint: setText("٥ قرّاء", "fiveReaders"))
                        .padding(.top, 24).padding(.bottom, 12)
                        .scrollReveal(103, key: "recit-readers-head")
                    readersGrid.scrollReveal(102, key: "recit-readers")
                    Text(biText("التبديل بين القرّاء بيكمل من نفس الآية تقريبًا",
                                "Switching reciter keeps the same ayah approximately"))
                        .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                        .padding(.top, 8)
                    AudioSectionHead(
                        title: setText("السور", "searchSurahs"),
                        hint: "\(L10n.num(filtered.count)) \(setText("سورة", "surah")) · \(RecitationCatalog.byID(reader).shortName)")
                        .padding(.top, 24).padding(.bottom, 12)
                        .scrollReveal(104, key: "recit-surahs-head")
                    searchBar.scrollReveal(105, key: "recit-search")
                    filterChips.padding(.top, 12).padding(.bottom, 4)
                        .scrollReveal(106, key: "recit-filters")
                    // Rows are direct children of the outer
                    // LazyVStack: a nested LazyVStack is one lazy
                    // item, so all 114 rows built at once.
                    if surahs.isEmpty || filtered.isEmpty {
                        surahList.padding(.top, 8)
                    } else {
                        ForEach(filtered) { s in
                            surahRow(s).padding(.top, 9)
                        }
                    }
                    playerCard.id("player").padding(.top, 22)
                        .scrollReveal(107, key: "recit-player")
                    ayahCard.padding(.top, 18)
                        .scrollReveal(108, key: "recit-ayah")
                    Text(setText("◆ سكينة — التلاوات", "sakinaRecitations"))
                        .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                        .frame(maxWidth: .infinity).padding(.top, 26)
                }
                .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 210)
                .scrollReporter17()
            }
            .background(Theme.bg(scheme))
            .overlay(alignment: .top) { ScrollProgressOverlay() }
            .scrollProgressTracking()
            .overlay(alignment: .bottom) { miniPlayer(proxy) }
            .navigationTitle(L10n.t("recitations")).navigationBarTitleDisplayMode(.inline)
            .subpageBarReset()
            .task {
                if surahs.isEmpty {
                    let loaded = await Task.detached { QuranStore.load() }.value
                    surahs = loaded
                    searchIndex = await Task.detached {
                        Dictionary(uniqueKeysWithValues: loaded.map {
                            ($0.n, ArabicSearch.norm($0.name) + " "
                                + ArabicSearch.norm($0.en) + " \($0.n) "
                                + L10n.num($0.n))
                        })
                    }.value
                    refreshDownloaded()
                }
            }
            .onAppear {
                favSet = Set(favRaw.split(separator: ",").compactMap { Int($0) })
                refreshDownloaded()
                // Re-entering the page shows (and can cancel) a
                // sleep timer armed before leaving it.
                sleepTimer.restore(toasts: toastCenterOpt)
            }
            .onChange(of: downloads.states) { _, _ in refreshDownloaded() }
            .onChange(of: lastReader) { _, _ in refreshDownloaded() }
            .task(id: query) {
                try? await Task.sleep(nanoseconds: 250_000_000)
                if !Task.isCancelled { debouncedQuery = query }
            }
            .onReceive(engine.clock.$currentTime) { t in
                // Remember each reciter's duration per surah so a
                // reciter switch can land on the same ayah
                // (fraction of the new recording), not the same
                // second of a differently-paced recording.
                if lastSurah > 0, engine.trackID == track(lastSurah),
                   engine.duration > 0 {
                    let key = "recitDur-\(lastReader)-\(lastSurah)"
                    if abs(UserDefaults.standard.double(forKey: key)
                           - engine.duration) > 1 {
                        UserDefaults.standard.set(engine.duration, forKey: key)
                    }
                }
                // Save at most once per 5s bucket, only for the
                // exact saved track (reader included): after a
                // rapid surah/reader switch a late tick from the
                // old track must not write its position onto the
                // new surah.
                guard lastSurah > 0, engine.trackID == track(lastSurah),
                      t > 0, engine.duration <= 0 || t <= engine.duration,
                      Int(t) / 5 != Int(lastPosition) / 5 else { return }
                lastPosition = t
                if engine.duration > 0 { lastDuration = engine.duration }
            }
            .onDisappear {
                if lastSurah > 0, engine.trackID == track(lastSurah),
                   engine.duration <= 0 || engine.currentTime < engine.duration {
                    lastPosition = engine.currentTime
                    if engine.duration > 0 { lastDuration = engine.duration }
                }
            }
        }
    }

    /// Surah the ENGINE is actually on, parsed from its track id
    /// (recit-<reader>-NNN) — never the view's stale `current`.
    private var engineSurah: Int? {
        guard let id = engine.trackID, id.hasPrefix("recit-"),
              let tail = id.split(separator: "-").last else { return nil }
        return Int(tail)
    }
    private func play(_ n: Int, reader newReader: String? = nil,
                      startAt: Double = 0, restart: Bool = false,
                      autoplay: Bool = true) {
        guard (1...114).contains(n) else { return }
        let r = newReader ?? reader
        if !restart, r == reader, engine.toggleIfCurrent(track(n, reader: r)) {
            // Toggling the loaded track IS choosing it: without
            // this, lastSurah stayed on the previously saved surah
            // (18) while surah 5 played, and repeat-all advanced
            // from 18 to 19 instead of 5 to 6 (build 95 audit #2).
            current = n; lastSurah = n; lastReader = r
            miniVisible = true; return
        }
        // Switching surah/reader: persist the outgoing position
        // first, then reset for the new track unless resuming it.
        // (Position used to carry onto the wrong surah.)
        if lastSurah > 0, engine.trackID == track(lastSurah),
           !(n == lastSurah && r == lastReader) {
            if engine.duration <= 0 || engine.currentTime < engine.duration {
                lastPosition = engine.currentTime
                if engine.duration > 0 { lastDuration = engine.duration }
            }
        }
        let resumingSame = n == lastSurah && r == lastReader && startAt > 0
        // A different reciter has a different duration/position
        // scale: never carry the old reciter's duration over.
        if r != lastReader { lastDuration = 0 }
        current = n
        lastSurah = n
        lastReader = r
        if !resumingSame {
            lastPosition = max(0, startAt)
            if startAt == 0 { lastDuration = 0 }
        }
        miniVisible = true
        let id = track(n, reader: r)
        let url = downloads.localURL(for: id) ?? RecitationCatalog.url(reader: r, surah: n)
        let surahName = surahs.first { $0.n == n }?.name ?? "\(n)"
        engine.play(id: id, url: url,
                    title: "\(L10n.t("surah")) \(surahName)",
                    subtitle: RecitationCatalog.byID(r).displayName,
                    startAt: startAt, rate: speed, volume: 1,
                    autoplay: autoplay) {
            // The finished surah/reader are captured HERE, at
            // play() time — repeat must advance from the track
            // that actually finished, not from whatever
            // lastSurah/current happen to hold later.
            advance(finished: n, reader: r)
        }
    }
    private func step(_ d: Int) {
        let base = engineSurah ?? current ?? (lastSurah > 0 ? lastSurah : 1)
        var n = base + d
        if n > 114 { n = 1 }
        if n < 1 { n = 114 }
        play(n, restart: true)
    }
    private func advance(finished c: Int, reader r: String) {
        // Repeat mode is read fresh (it may change while playing);
        // the surah/reader come from the finished track itself.
        switch UserDefaults.standard.integer(forKey: "recitRepeatMode") {
        case 2: play(c, reader: r, restart: true)
        case 1: play(c == 114 ? 1 : c + 1, reader: r, restart: true)
        default:
            // Only clear the saved place if it is still this
            // surah — a newer choice must not be wiped.
            if UserDefaults.standard.integer(forKey: "recitLastSurah") == c {
                lastPosition = 0
                lastDuration = 0
            }
            toastCenterOpt?.show(setTextFmt("انتهت سورة \(surahs.first { $0.n == c }?.name ?? "")", "surahEnded", "\(surahs.first { $0.n == c }?.name ?? "")"),
                        icon: "book.fill")
        }
    }
    private func toggleFav(_ n: Int) {
        var set = favs
        if set.contains(n) {
            set.remove(n)
            toastCenterOpt?.show(setTextFmt("أُزيلت سورة \(surahs.first { $0.n == n }?.name ?? "") من المفضلة", "surahRemovedFav", "\(surahs.first { $0.n == n }?.name ?? "")"), icon: "heart")
        } else {
            set.insert(n)
            toastCenterOpt?.show(setTextFmt("أُضيفت سورة \(surahs.first { $0.n == n }?.name ?? "") إلى المفضلة", "surahAddedFav", "\(surahs.first { $0.n == n }?.name ?? "")"), icon: "heart.fill")
        }
        favSet = set
        favRaw = set.sorted().map(String.init).joined(separator: ",")
    }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(LinearGradient(colors: [SetPal.emerald, SetPal.emerald2],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44).rotationEffect(.degrees(45))
                Text("◆").font(AppFont.ui(size: 19, weight: .bold)).foregroundStyle(Theme.goldLight)
            }
            .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.t("recitations")).font(AppFont.ui(size: 34, weight: .heavy))
                Text(setText("استمع وتابع الآية آيةً آية", "listenFollowAyah"))
                    .font(AppFont.ui(size: 14.5)).foregroundStyle(Theme.muted(scheme))
            }
            Spacer()
            Button { motionOn.toggle() } label: {
                Image(systemName: "waveform").font(AppFont.ui(size: 18))
                    .foregroundStyle(Theme.emeraldText(scheme))
                    .opacity(motionOn ? 1 : 0.55)
                    .frame(width: 44, height: 44)
                    .background(Theme.card(scheme)).clipShape(Circle())
                    .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
            }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            .accessibilityLabel(L10n.t("motionSection"))
            Button { appearance = scheme == .dark ? "light" : "dark" } label: {
                Image(systemName: scheme == .dark ? "sun.max.fill" : "moon.fill")
                    .font(AppFont.ui(size: 18)).foregroundStyle(Theme.emeraldText(scheme))
                    .frame(width: 44, height: 44)
                    .background(Theme.card(scheme)).clipShape(Circle())
                    .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
            }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
    }

    private var continueCard: some View {
        let s = lastSurah > 0 ? surahs.first { $0.n == lastSurah } : surahs.first { $0.n == 18 }
        // A finished surah resumes from the start, not the end.
        let finished = lastDuration > 0 && lastPosition >= lastDuration - 1
        let effectivePosition = finished ? 0.0 : lastPosition
        let progress = lastDuration > 0 && !finished
            ? min(1, lastPosition / lastDuration) : 0
        let ayah = s.map {
            min($0.ayahs.count, max(1, Int(progress * Double($0.ayahs.count)) + 1))
        } ?? 1
        return VStack(alignment: .leading, spacing: 0) {
            Text(lastSurah > 0 ? setText("◆ أكمل الاستماع", "continueListeningDiamond")
                               : setText("◆ ابدأ الاستماع", "startListeningDiamond"))
                .font(AppFont.ui(size: 13, weight: .bold)).foregroundStyle(Theme.goldLight)
            Text(s.map { "\(L10n.t("surah")) \($0.name)" } ?? L10n.t("continueListening"))
                .font(AppFont.ui(size: 27, weight: .heavy)).foregroundStyle(.white)
                .padding(.top, 6)
                    Text(effectivePosition > 0
                         ? "\(RecitationCatalog.byID(lastReader).displayName) · \(setText("تقريبًا عند الآية", "approxAyahShort")) \(L10n.num(ayah))"
                         : RecitationCatalog.byID(lastReader).displayName)
                .font(AppFont.ui(size: 14)).foregroundStyle(Theme.onAccentSoft)
                .padding(.top, 3)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.22))
                    Capsule().fill(LinearGradient(colors: [Theme.gold, Theme.goldLight],
                                                  startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 7).padding(.top, 14)
            HStack {
                Text(lastDuration > effectivePosition && effectivePosition > 0
                     ? setTextFmt("تبقّى \(L10n.num(max(1, Int((lastDuration - effectivePosition) / 60)))) دقيقة", "minutesRemainingFmt", "\(L10n.num(max(1, Int((lastDuration - effectivePosition) / 60))))")
                     : setText("ابدأ من الأول", "startFromBeginning"))
                Spacer()
                Text(pctLabel(progress))
            }
            .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.onAccentSoft)
            .padding(.top, 7)
            Button {
                play(lastSurah > 0 ? lastSurah : 18, reader: lastReader,
                     startAt: effectivePosition, restart: true)
                toastCenterOpt?.show(setTextFmt("استئناف سورة \(s?.name ?? "")", "resumeSurah", "\(s?.name ?? "")"),
                            icon: "play.fill")
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text(setText("استئناف", "resumeWord"))
                }
                .font(AppFont.ui(size: 15, weight: .heavy))
                .foregroundStyle(SetPal.hex(0x23, 0x1a, 0x02))
                .padding(.horizontal, 22).padding(.vertical, 11)
                .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(Capsule())
                .shadow(color: Theme.gold.opacity(0.45), radius: 8, y: 4)
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18)).padding(.top, 14)
        }
        .padding(20)
        .background(
            ZStack(alignment: .topTrailing) {
                LinearGradient(colors: [Theme.emeraldDeep,
                                        Theme.emerald2,
                                        SetPal.hex(0x12, 0x80, 0x6a)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Rectangle().stroke(Theme.goldLight.opacity(0.28), lineWidth: 1)
                    .frame(width: 190, height: 190).rotationEffect(.degrees(45))
                    .offset(x: 90, y: -110)
                Rectangle().stroke(Theme.goldLight.opacity(0.20), lineWidth: 1)
                    .frame(width: 120, height: 120).rotationEffect(.degrees(45))
                    .offset(x: 40, y: -70)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(Theme.gold.opacity(0.35), lineWidth: 1))
    }

    private var readersGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(RecitationCatalog.all) { r in
                Button {
                    let wasPlaying = anyPlaying || engine.wantsPlayback
                    let resumeAt = engine.currentTime
                    let loadedSurah = engineSurah
                    toastCenterOpt?.show(setTextFmt("القارئ: \(r.displayName)", "readerColon", "\(r.displayName)"), icon: "person.fill")
                    if let c = loadedSurah, engine.trackID != track(c, reader: r.id) {
                        // Same surah, new reader — playing OR paused:
                        // reload under the new reciter at the same
                        // AYAH (build 95): the elapsed fraction of
                        // the old recording applied to the new
                        // reciter's known duration for this surah.
                        // Without a known duration it falls back to
                        // the same second — approximate either way,
                        // and the note under the readers grid says so.
                        let fraction = engine.duration > 0
                            ? min(1, max(0, resumeAt / engine.duration)) : 0
                        let knownDuration = UserDefaults.standard
                            .double(forKey: "recitDur-\(r.id)-\(c)")
                        let startAt = knownDuration > 0 && fraction > 0
                            ? fraction * knownDuration : resumeAt
                        play(c, reader: r.id, startAt: startAt,
                             restart: true, autoplay: wasPlaying)
                    } else if r.id != lastReader {
                        // No loaded track: a saved position belongs
                        // to the old reciter's recording, so it does
                        // not carry under the new name.
                        lastReader = r.id
                        lastPosition = 0
                        lastDuration = 0
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            Text(r.initials).font(AppFont.ui(size: 19, weight: .heavy))
                                .foregroundStyle(.white)
                                .frame(width: 52, height: 52)
                                .background(LinearGradient(colors: r.colors,
                                                           startPoint: .topLeading,
                                                           endPoint: .bottomTrailing))
                                .clipShape(Circle())
                                .overlay(Circle().stroke(
                                    reader == r.id ? Theme.gold : Color.clear,
                                    style: StrokeStyle(lineWidth: 2, dash: [4, 3])))
                                .padding(3)
                            Spacer()
                            if reader == r.id {
                                Image(systemName: "checkmark").font(AppFont.ui(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 22, height: 22)
                                    .background(SetPal.emerald2).clipShape(Circle())
                            }
                        }
                        Text(r.displayName)
                            .font(AppFont.ui(size: 15.5, weight: .bold)).foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(r.style == "مجوّد" ? setText("مجوّد", "mujawwadWord")
                             : r.style == "مرتّل · الحرم المكي" ? setText("مرتّل · الحرم المكي", "murattalHaram")
                             : r.style == "مرتّل · تعليمي" ? setText("مرتّل · تعليمي", "murattalEducational")
                             : setText("مرتّل", "murattalWord")).font(AppFont.ui(size: 12.5))
                            .foregroundStyle(Theme.muted(scheme))
                    }
                    .padding(.horizontal, 14).padding(.vertical, 15)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(reader == r.id
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [Theme.gold.opacity(0.16), Theme.card(scheme)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(Theme.card(scheme)))
                    .clipShape(RoundedRectangle(cornerRadius: 19))
                    .overlay(RoundedRectangle(cornerRadius: 19)
                        .stroke(reader == r.id ? Theme.gold : Theme.line(scheme),
                                lineWidth: reader == r.id ? 2 : 1.5))
                    .contentShape(Rectangle())
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted(scheme))
            TextField(setText("ابحث عن سورة…", "searchSurahEllipsis"), text: $query)
                .font(AppFont.ui(size: 15.5))
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.muted(scheme))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                .accessibilityLabel(biText("مسح البحث", "Clear search"))
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 13)
        .background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line(scheme), lineWidth: 1))
    }

    private var filterChips: some View {
        HStack(spacing: 8) {
            ForEach([("all", L10n.t("allWord")), ("fav", L10n.t("favouritesWord")),
                     ("downloaded", setText("المحمّلة", "downloadedFem"))], id: \.0) { item in
                Button { filter = item.0 } label: {
                    Text(item.1).font(AppFont.ui(size: 13.5, weight: .bold))
                        .foregroundStyle(filter == item.0 ? .white : Theme.muted(scheme))
                        .padding(.horizontal, 17).frame(minHeight: 44)
                        .background(filter == item.0 ? SetPal.emerald2 : Theme.card(scheme))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(
                            filter == item.0 ? SetPal.emerald2 : Theme.line(scheme), lineWidth: 1))
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            Spacer()
        }
        .animation(MotionPrefs.anim("motionPage", .easeInOut(duration: 0.2)), value: filter)
    }

    @ViewBuilder private var surahList: some View {
        if surahs.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text(L10n.t("loadingQuran")).foregroundStyle(Theme.muted(scheme))
            }.frame(maxWidth: .infinity).padding(.vertical, 40)
        } else if filtered.isEmpty {
            VStack(spacing: 10) {
                Text("◆").font(AppFont.ui(size: 30)).foregroundStyle(Theme.goldText(scheme))
                Text(filter == "fav"
                     ? setText("لا توجد سور في المفضلة بعد", "noFavSurahs")
                     : filter == "downloaded"
                        ? setText("لا توجد سور محمّلة بعد", "noDownloadedSurahs")
                        : setText("لا توجد سورة بهذا الاسم", "noSurahThatName"))
                    .foregroundStyle(Theme.muted(scheme))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 34).padding(.horizontal, 18)
            .background(Theme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line(scheme), lineWidth: 1))
        } else {
            EmptyView() // rows render in the outer LazyVStack
        }
    }

    private func surahRow(_ s: Surah) -> some View {
        let isCur = isCurrent(s.n)
        let state = downloads.state(for: track(s.n))
        return HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 9)
                    .fill(Theme.gold.opacity(0.14))
                    .overlay(RoundedRectangle(cornerRadius: 9)
                        .stroke(Theme.gold, lineWidth: 1.6))
                    .frame(width: 34, height: 34).rotationEffect(.degrees(45))
                Text(L10n.num(s.n)).font(AppFont.ui(size: 14, weight: .heavy))
                    .foregroundStyle(Theme.emeraldText(scheme))
            }
            .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(L10n.t("surah")) \(s.name)")
                    .font(AppFont.ui(size: 16.5, weight: .bold)).lineLimit(1)
                Text("\(L10n.num(s.ayahs.count)) \(L10n.t("ayahs"))"
                     + (isCurrent(s.n) && engine.duration > 0
                        ? " · \(audioTimeLabel(engine.duration))" : "")
                     + downloadSuffix(state))
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            if isCur {
                EqualiserBars(active: isPlaying(s.n))
            }
            Button { toggleFav(s.n) } label: {
                Image(systemName: favs.contains(s.n) ? "heart.fill" : "heart")
                    .foregroundStyle(favs.contains(s.n)
                                     ? SetPal.hex(0xd6, 0x45, 0x5a) : Theme.muted(scheme))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            .accessibilityLabel("\(L10n.t("favouritesWord")) — \(L10n.t("surah")) \(s.name)")
            Button { downloadTap(s, state: state) } label: {
                Group {
                    switch state {
                    case .downloaded:
                        Image(systemName: "checkmark").foregroundStyle(Theme.emeraldText(scheme))
                    case .downloading:
                        VStack(spacing: 0) {
                            DownloadProgressText(progress: downloads.progress(for: track(s.n))).font(AppFont.ui(size: 9, weight: .bold))
                            Image(systemName: "xmark").font(AppFont.ui(size: 8, weight: .bold))
                        }
                        .foregroundStyle(Theme.emeraldText(scheme))
                    case .none, .failed:
                        Image(systemName: "arrow.down.to.line")
                            .foregroundStyle(Theme.muted(scheme))
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            .accessibilityLabel("\(L10n.t("downloadWord")) — \(L10n.t("surah")) \(s.name)")
        }
        .padding(.horizontal, 15).padding(.vertical, 13)
        .background(isCur
                    ? AnyShapeStyle(LinearGradient(
                        colors: [Theme.gold.opacity(0.16), Theme.card(scheme)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    : AnyShapeStyle(Theme.card(scheme)))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(isCur ? Theme.gold : Theme.line(scheme), lineWidth: isCur ? 2 : 1.5))
        .contentShape(Rectangle())
        .scaleEffect(pressedSurahRow == s.n && MotionPrefs.press ? 0.98 : 1)
        .animation(MotionPrefs.press ? MotionPrefs.pressCurve : nil,
                   value: pressedSurahRow)
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in pressedSurahRow = s.n }
            .onEnded { _ in pressedSurahRow = nil })
        .onTapGesture {
            play(s.n)
            toastCenterOpt?.show("\(L10n.t("surah")) \(s.name) · \(RecitationCatalog.byID(reader).shortName)",
                        icon: "play.fill")
        }
        // VoiceOver: the tap-to-play row is reachable as an action
        // (the row itself contains fav/download buttons).
        .accessibilityAction(named: "\(isPlaying(s.n) ? biText("إيقاف مؤقت", "Pause") : biText("تشغيل", "Play")) — \(L10n.t("surah")) \(s.name)") {
            play(s.n)
        }
    }
    private func downloadSuffix(_ state: AudioDownloads.State) -> String {
        switch state {
        case .downloaded(let size): return " · \(audioSizeLabel(size))"
        case .downloading: return " · \(L10n.t("downloadingWord"))"
        case .failed: return " · \(L10n.t("audioLoadFailed"))"
        case .none: return ""
        }
    }
    private func downloadTap(_ s: Surah, state: AudioDownloads.State) {
        switch state {
        case .downloaded:
            downloads.delete(id: track(s.n))
            toastCenterOpt?.show(setTextFmt("تم حذف تحميل سورة \(s.name)", "surahDownloadDeleted", "\(s.name)"),
                        icon: "trash.fill")
        case .downloading:
            downloads.cancel(id: track(s.n))
            toastCenterOpt?.show(setTextFmt("أُلغي تحميل سورة \(s.name)", "surahDownloadCancelled", "\(s.name)"),
                        icon: "xmark.circle.fill")
        case .none, .failed:
            downloads.download(id: track(s.n),
                               from: RecitationCatalog.url(reader: reader, surah: s.n))
            toastCenterOpt?.show(setTextFmt("جارٍ تحميل سورة \(s.name)…", "downloadingSurah", "\(s.name)"),
                        icon: "arrow.down.circle.fill")
        }
    }

    private var playerCard: some View {
        let s = currentSurah
        let n = s?.n ?? (lastSurah > 0 ? lastSurah : 18)
        return VStack(alignment: .leading, spacing: 0) {
            Text(isCurrent(n) ? setText("◆ يُشغَّل الآن", "nowPlayingDiamond")
                 : biText("◆ السورة المختارة", "◆ Selected surah"))
                .font(AppFont.ui(size: 12.5, weight: .heavy)).foregroundStyle(Theme.goldText(scheme))
            Text(s.map { "\(L10n.t("surah")) \($0.name)" } ?? "")
                .font(AppFont.ui(size: 30, weight: .heavy)).padding(.top, 4)
            Text(RecitationCatalog.byID(reader).displayName)
                .font(AppFont.ui(size: 15)).foregroundStyle(Theme.muted(scheme)).padding(.top, 2)
            Text(L10n.t("audioStreamNote"))
                .font(AppFont.ui(size: 12, weight: .bold)).foregroundStyle(Theme.goldText(scheme))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Theme.gold.opacity(0.14)).clipShape(Capsule())
                .overlay(Capsule().stroke(Theme.gold.opacity(0.5),
                                         style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                .padding(.top, 12)
            AudioSeekRow(trackID: track(n), active: isPlaying(n),
                         bars: 46, seed: n * 37, height: 64,
                         timeColor: Theme.muted(scheme), timeSize: 12.5) { fraction in
                if isCurrent(n), engine.duration > 0 {
                    engine.seek(to: fraction * engine.duration)
                } else if n == lastSurah, lastDuration > 0 {
                    play(n, startAt: fraction * lastDuration, restart: true)
                } else {
                    play(n, startAt: 0, restart: true)
                }
            }
            .padding(.top, 16)
            HStack(spacing: 10) {
                Spacer()
                transportButton(icon: "forward.end.fill", size: 52) { step(1) }
                Button { play(n) } label: {
                    Group {
                        if isCurrent(n), engine.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: isPlaying(n) ? "pause.fill" : "play.fill")
                                .font(AppFont.ui(size: 30, weight: .bold)).foregroundStyle(.white)
                        }
                    }
                    .frame(width: 74, height: 74)
                    .background(LinearGradient(colors: [SetPal.emerald, SetPal.emerald2],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Theme.goldLight.opacity(0.55), lineWidth: 2))
                    .shadow(color: SetPal.emerald.opacity(0.45), radius: 12, y: 6)
                }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .accessibilityLabel("\(isPlaying(n) ? biText("إيقاف مؤقت", "Pause") : biText("تشغيل", "Play")) — \(s.map { "\(L10n.t("surah")) \($0.name)" } ?? "")")
                transportButton(icon: "backward.end.fill", size: 52) { step(-1) }
                Spacer()
            }
            .padding(.top, 14)
            Divider().padding(.vertical, 14)
            HStack(spacing: 0) {
                toolButton(icon: "gauge.with.needle",
                           label: speedLabel, active: speed != 1) {
                    let speeds = [0.75, 1, 1.25, 1.5, 2]
                    let idx = speeds.firstIndex(of: speed) ?? 1
                    speed = speeds[(idx + 1) % speeds.count]
                    if engine.trackID?.hasPrefix("recit-") == true {
                        engine.setRate(speed)
                    }
                    toastCenterOpt?.show(speedLabel, icon: "gauge.with.needle")
                }
                toolButton(icon: repeatMode == 2 ? "repeat.1" : "repeat",
                           label: repeatMode == 0 ? setText("بدون تكرار", "noRepeat")
                               : repeatMode == 1 ? L10n.t("repeatAll") : L10n.t("repeatOne"),
                           active: repeatMode != 0) {
                    repeatMode = (repeatMode + 1) % 3
                }
                toolButton(icon: "moon.zzz.fill",
                           active: sleepEnds != nil,
                           action: { cycleSleep() }) {
                    SleepTimerLabel(ends: sleepEnds)
                }
                toolButton(icon: downloadIcon(n),
                           label: downloadLabel(n),
                           active: downloadedSet.contains(n)) {
                    if let s { downloadTap(s, state: downloads.state(for: track(n))) }
                }
                toolButton(icon: favs.contains(n) ? "heart.fill" : "heart",
                           label: L10n.t("favouritesWord"),
                           active: favs.contains(n),
                           activeColor: SetPal.hex(0xd6, 0x45, 0x5a)) { toggleFav(n) }
            }
        }
        .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 18)
        .background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line(scheme), lineWidth: 1))
    }
    private var speedLabel: String { L10n.speedLabel(speed) }
    private func cycleSleep() {
        let options = [0, 5, 10, 15, 30]
        let currentMin = sleepEnds.map { max(0, Int(ceil($0.timeIntervalSinceNow / 60))) } ?? 0
        let next = options.first { $0 > currentMin } ?? 0
        if next == 0 {
            sleepTimer.cancel()
            toastCenterOpt?.show(setText("أُلغي مؤقّت النوم", "sleepTimerCancelled"), icon: "moon.zzz.fill")
        } else {
            // Shared store (build 95): the timer survives leaving
            // this page, can be cancelled on re-entry, and stops
            // whatever is playing when it fires — including
            // playback started after it was armed.
            sleepTimer.arm(minutes: next, toasts: toastCenterOpt)
            toastCenterOpt?.show(setTextFmt("النوم بعد \(L10n.num(next)) دقيقة", "sleepAfterMinutes", "\(L10n.num(next))"),
                        icon: "moon.zzz.fill")
        }
    }
    private func downloadIcon(_ n: Int) -> String {
        if case .downloading = downloads.state(for: track(n)) { return "xmark" }
        return downloadedSet.contains(n) ? "checkmark" : "arrow.down.to.line"
    }
    private func downloadLabel(_ n: Int) -> String {
        switch downloads.state(for: track(n)) {
        case .downloaded: return setText("محمّلة", "downloadedFem2")
        case .downloading: return L10n.t("downloadingWord")
        case .none, .failed: return setText("تحميل", "downloadWord2")
        }
    }
    private func transportButton(icon: String, size: CGFloat,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(AppFont.ui(size: 20, weight: .semibold))
                .foregroundStyle(Theme.emeraldText(scheme))
                .frame(width: size, height: size)
                .background(Theme.line(scheme).opacity(0.35)).clipShape(Circle())
                .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
        }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .accessibilityLabel(icon == "forward.end.fill" ? L10n.t("nextSurah")
                            : icon == "backward.end.fill" ? L10n.t("prevSurah") : icon)
    }
    private func toolButton(icon: String, label: String, active: Bool,
                            activeColor: Color? = nil,
                            action: @escaping () -> Void) -> some View {
        toolButton(icon: icon, active: active, activeColor: activeColor,
                   action: action) { Text(label) }
    }
    private func toolButton<Label: View>(icon: String, active: Bool,
                            activeColor: Color? = nil,
                            action: @escaping () -> Void,
                            @ViewBuilder label: () -> Label) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(AppFont.ui(size: 21))
                label().font(AppFont.ui(size: 11.5, weight: .bold)).lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(active ? (activeColor ?? Theme.gold) : Theme.muted(scheme))
            .frame(maxWidth: .infinity).padding(.vertical, 9)
            .background(active ? Theme.gold.opacity(0.14) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    private var ayahCard: some View {
        AyahFollowCard(s: currentSurah, trackID: track(currentSurah?.n ?? lastSurah))
    }

    @ViewBuilder private func miniPlayer(_ proxy: ScrollViewProxy) -> some View {
        if miniVisible, let s = currentSurah,
           engine.trackID == track(s.n) {
            VStack(spacing: 0) {
                MiniProgressBar(trackID: track(s.n))
                    .frame(height: 3).padding(.horizontal, 18)
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(L10n.t("surah")) \(s.name)")
                            .font(AppFont.ui(size: 15, weight: .bold)).lineLimit(1)
                        Text(RecitationCatalog.byID(reader).displayName)
                            .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
                            .lineLimit(1)
                    }
                    Spacer()
                    Button { play(s.n) } label: {
                        Group {
                            if isCurrent(s.n), engine.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: isPlaying(s.n) ? "pause.fill" : "play.fill")
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: 48, height: 48)
                        .background(LinearGradient(colors: [SetPal.emerald, SetPal.emerald2],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Circle())
                    }.buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    .accessibilityLabel("\(isPlaying(s.n) ? biText("إيقاف مؤقت", "Pause") : biText("تشغيل", "Play")) — \(L10n.t("surah")) \(s.name)")
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
            }
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line(scheme), lineWidth: 1))
            .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            .padding(.horizontal, 12).padding(.bottom, 96)
            .contentShape(Rectangle())
            .scaleEffect(pressedMiniPlayer && MotionPrefs.press ? 0.98 : 1)
            .animation(MotionPrefs.press ? MotionPrefs.pressCurve : nil,
                       value: pressedMiniPlayer)
            .simultaneousGesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in pressedMiniPlayer = true }
                .onEnded { _ in pressedMiniPlayer = false })
            .onTapGesture {
                MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.5)) {
                    proxy.scrollTo("player", anchor: .center)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("\(L10n.t("surah")) \(s.name) — \(RecitationCatalog.byID(reader).displayName)")
            .accessibilityAction(named: biText("فتح المشغّل", "Open player")) {
                MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.5)) {
                    proxy.scrollTo("player", anchor: .center)
                }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .animation(MotionPrefs.anim("motionEntrance", MotionPrefs.revealCurve), value: miniVisible)
        }
    }
}

/// Sleep timer as a shared store (build 95): page-local @State
/// meant leaving the recitations page lost the ability to see
/// or cancel it, and the armed-track guard meant later playback
/// was never stopped. The store persists the end time, survives
/// page dismissal (and relaunch, via restore), and pauses
/// whatever is playing when it fires.
final class SleepTimerStore: ObservableObject {
    static let shared = SleepTimerStore()
    @Published private(set) var ends: Date? = nil
    private var work: DispatchWorkItem? = nil
    private weak var toasts: ToastCenter? = nil
    private init() {
        let stored = UserDefaults.standard.double(forKey: "recitSleepEnds")
        if stored > Date().timeIntervalSince1970 {
            ends = Date(timeIntervalSince1970: stored)
            schedule()
        } else if stored > 0 {
            UserDefaults.standard.removeObject(forKey: "recitSleepEnds")
        }
    }
    func restore(toasts: ToastCenter?) {
        if let toasts { self.toasts = toasts }
        if let ends, ends <= Date() { cancel(); return }
        if ends != nil, work == nil { schedule() }
    }
    func arm(minutes: Int, toasts: ToastCenter?) {
        if let toasts { self.toasts = toasts }
        ends = Date().addingTimeInterval(Double(minutes) * 60)
        UserDefaults.standard.set(ends!.timeIntervalSince1970,
                                  forKey: "recitSleepEnds")
        schedule()
    }
    func cancel() {
        work?.cancel(); work = nil
        ends = nil
        UserDefaults.standard.removeObject(forKey: "recitSleepEnds")
    }
    private func schedule() {
        work?.cancel()
        guard let ends else { return }
        let delay = max(0, ends.timeIntervalSinceNow)
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.work = nil
            self.ends = nil
            UserDefaults.standard.removeObject(forKey: "recitSleepEnds")
            // Applies to later playback too: pause whatever the
            // engine is playing now, not only the armed track.
            if AudioEngine.shared.isPlaying
                || AudioEngine.shared.isLoading {
                AudioEngine.shared.pause()
                self.toasts?.show(setText("انتهى مؤقّت النوم — توقّف التشغيل", "sleepTimerEnded"),
                                  icon: "moon.zzz.fill")
            }
        }
        work = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }
}

/// Live sleep-timer countdown, isolated so its 1-second tick
/// redraws only this label, not the player card / page. The old
/// label was computed once per page render and never ticked.
struct SleepTimerLabel: View {
    let ends: Date?
    var body: some View {
        if let ends {
            // ActiveTicker pauses off-page/under a sheet/in the
            // background; a raw TimelineView ticked every second
            // even while covered (build 95 audit, small #5).
            ActiveTicker(interval: 1) { now in
                let remain = max(0, Int(ends.timeIntervalSince(now)))
                Text(setTextFmt("النوم \(L10n.num(remain / 60)):\(String(format: "%02d", remain % 60))",
                                "sleepTimerClock",
                                "\(L10n.num(remain / 60))",
                                "\(String(format: "%02d", remain % 60))"))
                    .monospacedDigit()
            }
        } else {
            Text(setText("مؤقّت النوم", "sleepTimer"))
        }
    }
}

struct MiniProgressBar: View {
    let trackID: String
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var clock = AudioEngine.shared.clock
    var body: some View {
        let _ = clock.currentTime
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line(scheme))
                Capsule().fill(Theme.gold)
                    .frame(width: geo.size.width
                           * (AudioEngine.shared.trackID == trackID
                              ? AudioEngine.shared.progress : 0))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct AyahFollowCard: View {
/// Cumulative ayah-length fractions per surah, computed once.
private static var fractionCache: [Int: [Double]] = [:]
let s: Surah?
let trackID: String
@Environment(\.colorScheme) private var scheme
@ObservedObject private var clock = AudioEngine.shared.clock
@ObservedObject private var engine = AudioEngine.shared
var body: some View {
    let _ = clock.currentTime  // tick redraws this card only
    let count = s?.ayahs.count ?? 0
    // Weighted by ayah text length, not one equal slice per
    // ayah: a long ayah takes proportionally longer to recite,
    // so the estimate tracks far closer (still labelled
    // approximate above — no per-ayah timings exist in the
    // recordings to sync against).
    let active = count > 0 && engine.trackID == trackID && s != nil
        ? Self.ayahIndex(surah: s!, progress: engine.progress) : 0
    let window: [Int] = {
        guard count > 0 else { return [] }
        if count <= 30 { return Array(0..<count) }
        let lo = max(0, active - 2), hi = min(count - 1, active + 4)
        return Array(lo...hi)
    }()
    return VStack(alignment: .leading, spacing: 0) {
        HStack {
            Text(setText("◆ متابعة الآيات", "followAyahsDiamond"))
                .font(AppFont.ui(size: 16, weight: .heavy))
            Spacer()
            Text(s.map { "\(L10n.t("surah")) \($0.name) · \(L10n.num(count)) \(L10n.t("ayahs"))" } ?? "")
                .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
        }
        Text(L10n.t("approxAyahTiming"))
            .font(AppFont.ui(size: 12)).foregroundStyle(Theme.muted(scheme))
            .padding(.top, 6)
        LazyVStack(spacing: 8) {
            ForEach(window, id: \.self) { i in
                if let s {
                    Text("\(s.displayAyah(at: i)) ﴿\(L10n.num(i + 1))﴾")
                        .font(AppFont.quran(size: 19))
                        .lineSpacing(10)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(i == active ? .primary
                                         : i < active ? .primary.opacity(0.75)
                                         : Theme.muted(scheme))
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 15).padding(.vertical, 13)
                        .background(i == active
                                    ? AnyShapeStyle(LinearGradient(
                                        colors: [Theme.gold.opacity(0.18),
                                                 SetPal.emerald2.opacity(0.14)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                                    : AnyShapeStyle(Color.clear))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .overlay(RoundedRectangle(cornerRadius: 15)
                            .stroke(i == active ? Theme.gold : Color.clear, lineWidth: 1.5))
                        .scaleEffect(i == active ? 1.015 : 1)
                        .animation(MotionPrefs.anim("motionAyahFollow",
                            .timingCurve(0.22, 1, 0.36, 1, duration: 0.45)),
                                   value: active)
                }
            }
            if count > 30 {
                Text(setText("… وتستمر المتابعة مع بقية آيات السورة", "followContinues"))
                    .font(AppFont.ui(size: 13)).foregroundStyle(Theme.muted(scheme))
                    .frame(maxWidth: .infinity).padding(.top, 4)
            }
        }
        .padding(.top, 14)
    }
    .padding(20)
    .background(Theme.card(scheme))
    .clipShape(RoundedRectangle(cornerRadius: 22))
    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line(scheme), lineWidth: 1))
    }
}

extension AyahFollowCard {
    static func ayahIndex(surah: Surah, progress: Double) -> Int {
        let fractions: [Double]
        if let cached = fractionCache[surah.n] {
            fractions = cached
        } else {
            // displayAyah strips the basmala prefix from ayah 1
            // (build 95: follow card repeated it inside ayah 1);
            // the spoken basmala still takes time, so it counts
            // as pre-roll weight before ayah 1 for every surah
            // except Al-Fatiha (it IS ayah 1) and At-Tawba.
            let weights = surah.ayahs.indices.map {
                Double(max(1, surah.displayAyah(at: $0).count))
            }
            let basmalaWeight = (surah.n != 1 && surah.n != 9) ? 38.0 : 0.0
            let total = max(1, basmalaWeight + weights.reduce(0, +))
            var running = basmalaWeight
            fractions = weights.map { running += $0; return running / total }
            fractionCache[surah.n] = fractions
        }
        let p = min(1, max(0, progress))
        return fractions.firstIndex { p < $0 } ?? max(0, fractions.count - 1)
    }
}

/// Current-surah equaliser: 4 gold bars, .7s alternate while playing.
struct EqualiserBars: View {
    var active: Bool
    @State private var phase = false
    @State private var visible = false
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    private var pulsing: Bool {
        active && visible && MotionPrefs.audio && envActive
    }
    var body: some View {
        HStack(alignment: .center, spacing: 2.5) {
            ForEach(0..<4, id: \.self) { i in
                Capsule().fill(Theme.gold)
                    .frame(width: 3.5, height: 18)
                    .scaleEffect(y: pulsing ? (phase ? 1 : 0.25) : 0.4)
                    .animation(pulsing
                               ? .easeInOut(duration: 0.7)
                                    .delay([0, 0.18, 0.36, 0.1][i])
                               : nil, value: phase)
            }
        }
        .frame(height: 18)
        .viewportVisibilityGate($visible)
        .onDisappear { visible = false }
        .task(id: "\(pulsing)") {
            phase = false
            guard pulsing else { return }
            while !Task.isCancelled {
                await MotionPrefs.waitWhileSheetPresented(
                    ownDepth: sheetDepth)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.7)) { phase = true }
                guard await MotionPrefs.sleepUnlessCovered(
                    seconds: 0.7, ownDepth: sheetDepth) else { break }
                withAnimation(.easeInOut(duration: 0.7)) { phase = false }
                guard await MotionPrefs.sleepUnlessCovered(
                    seconds: 0.7, ownDepth: sheetDepth) else { break }
            }
            phase = false
        }
    }
}
// MARK: - Glass qibla compass (recommended design)
struct GlassQiblaCompass: View {
    let bearing: Double
    let heading: Double
    let distanceKm: Double
    @Environment(\.colorScheme) private var scheme
    var aligned: Bool {
        var d = abs((bearing - heading).truncatingRemainder(dividingBy: 360))
        if d > 180 { d = 360 - d }
        return d < 5
    }
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(.ultraThinMaterial).frame(width: 250, height: 250)
                Circle().stroke(LinearGradient(colors: [Theme.goldLight, Theme.emerald],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 2.5).frame(width: 250, height: 250)
                ForEach(0..<36, id: \.self) { i in
                    Capsule().fill(Theme.gold.opacity(i % 9 == 0 ? 0.9 : 0.35))
                        .frame(width: 2, height: i % 9 == 0 ? 14 : 8)
                        .offset(y: -112)
                        .rotationEffect(.degrees(Double(i) * 10 - heading))
                }
                ForEach(Array([L10n.t("northWord"), L10n.t("eastWord"),
                               L10n.t("southWord"), L10n.t("westWord")].enumerated()),
                        id: \.offset) { idx, name in
                    Text(name).font(.caption.bold())
                        .foregroundStyle(idx == 0 ? Theme.goldText(scheme) : .secondary)
                        .offset(y: -92)
                        .rotationEffect(.degrees(Double(idx) * 90 - heading))
                }
                Image(systemName: "location.north.fill")
                    .font(AppFont.ui(size: 84))
                    .foregroundStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                    startPoint: .top, endPoint: .bottom))
                    .shadow(color: Theme.gold.opacity(aligned ? 0.9 : 0.35), radius: aligned ? 16 : 6)
                    .rotationEffect(.degrees(bearing - heading))
                VStack(spacing: 2) {
                    Image(systemName: "building.columns.fill").foregroundStyle(Theme.goldText(scheme))
                    Text(L10n.t("kaabaWord")).font(.caption2.bold())
                }
                .offset(y: -58)
                .rotationEffect(.degrees(bearing - heading))
                Circle().fill(Theme.emerald).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
            }
            .frame(width: 260, height: 260)
            HStack(spacing: 10) {
                Label("\(L10n.num(Int(bearing.rounded())))°", systemImage: "location.north.fill")
                Label("\(L10n.num(Int(distanceKm.rounded()))) \(L10n.t("km"))",
                      systemImage: "ruler.fill")
                if aligned {
                    Label(L10n.t("qiblaWord"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.emeraldText(scheme))
                }
            }
            .font(.subheadline.bold())
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.ultraThinMaterial).clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.gold.opacity(0.45), lineWidth: 1))
        }
    }
}
