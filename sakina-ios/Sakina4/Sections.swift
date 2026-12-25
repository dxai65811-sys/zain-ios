import SwiftUI
import AVFoundation
import UIKit
import UserNotifications

// MARK: - Placeholder tone player
/// Honest preview audio: a generated soft tone, NOT an adhan/recitation
/// recording. Structure is ready to swap in real streams later.
final class TonePlayer: ObservableObject {
    @Published var playingID: String? = nil
    @Published var progress: Double = 0
    private var engine: AVAudioEngine?
    private var node: AVAudioPlayerNode?
    private var timer: Timer?
    private var started = Date()
    private(set) var duration: Double = 12
    var volume: Double = 0.8
    var fadeSeconds: Double = 0
    var onFinish: (() -> Void)?

    func toggle(id: String, duration: Double = 12, baseFreq: Double = 392) {
        if playingID == id { stop(); return }
        play(id: id, duration: duration, baseFreq: baseFreq)
    }
    func play(id: String, duration: Double = 12, baseFreq: Double = 392) {
        stop()
        self.duration = duration
        let eng = AVAudioEngine(); let player = AVAudioPlayerNode()
        eng.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        eng.connect(player, to: eng.mainMixerNode, format: format)
        let frames = AVAudioFrameCount(44100 * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let ch = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frames
        let notes = [1.0, 1.25, 1.5, 1.25, 1.0, 0.89, 1.0]
        for i in 0..<Int(frames) {
            let t = Double(i) / 44100
            let seg = min(notes.count - 1, Int(t / duration * Double(notes.count)))
            let f = baseFreq * notes[seg]
            var env = min(1.0, t / max(0.05, fadeSeconds)) * min(1.0, (duration - t) / 1.5)
            env = max(0, env)
            ch[i] = Float(sin(2 * .pi * f * t) * 0.35 * env * volume)
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            try eng.start()
        } catch { return }
        player.scheduleBuffer(buffer)
        player.play()
        engine = eng; node = player; playingID = id; started = Date(); progress = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.progress = min(1, Date().timeIntervalSince(self.started) / self.duration)
            if self.progress >= 1 { let cb = self.onFinish; self.stop(); cb?() }
        }
    }
    func stop() {
        timer?.invalidate(); timer = nil
        node?.stop(); engine?.stop(); node = nil; engine = nil
        playingID = nil; progress = 0
    }
}

struct WaveformBars: View {
    var active: Bool
    var progress: Double = 0
    @State private var phase = false
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<18, id: \.self) { i in
                Capsule()
                    .fill(Double(i) / 18 <= progress ? Theme.gold : Theme.emerald.opacity(0.35))
                    .frame(width: 3, height: active && MotionPrefs.icons
                           ? (phase ? CGFloat(8 + (i * 7) % 18) : CGFloat(6 + (i * 5) % 12))
                           : CGFloat(6 + (i * 5) % 12))
            }
        }
        .frame(height: 28)
        .animation(active && MotionPrefs.icons
                   ? .easeInOut(duration: 0.45).repeatForever(autoreverses: true) : nil, value: phase)
        .onAppear { if active { phase = true } }
        .onChange(of: active) { _, a in phase = a }
    }
}

// MARK: - أصوات الأذان
struct AdhanPage: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @StateObject private var player = TonePlayer()
    @AppStorage("adhanChoice") private var choice = "makkah"
    @AppStorage("adhanFajrChoice") private var fajrChoice = "fajr"
    @AppStorage("adhanVolume") private var volume = 0.8
    @AppStorage("adhanFade") private var fade = 5.0
    @AppStorage("adhanVibrate") private var vibrate = true
    @AppStorage("adhanFajrSpecial") private var fajrSpecial = true
    @State private var perPrayer: [String: String] = [:]

    struct Muezzin: Identifiable { let id, ar, en: String; let freq: Double; let mins: String }
    let muezzins = [
        Muezzin(id: "makkah", ar: "أذان مكة المكرمة", en: "Makkah", freq: 392, mins: "3:42"),
        Muezzin(id: "madinah", ar: "أذان المدينة المنورة", en: "Madinah", freq: 349, mins: "3:18"),
        Muezzin(id: "azhar", ar: "أذان الأزهر", en: "Al-Azhar", freq: 330, mins: "4:05"),
        Muezzin(id: "mishary", ar: "مشاري راشد العفاسي", en: "Mishary Alafasy", freq: 440, mins: "3:55"),
        Muezzin(id: "qahtani", ar: "ناصر القطامي", en: "Nasser Al-Qatami", freq: 370, mins: "3:31"),
        Muezzin(id: "fajr", ar: "أذان الفجر — الصلاة خير من النوم", en: "Fajr Adhan", freq: 311, mins: "4:12"),
    ]
    let prayers = ["fajr", "dhuhr", "asr", "maghrib", "isha"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header.staggeredEntry(0)
                selectedCard.staggeredEntry(1)
                listCard.staggeredEntry(2)
                perPrayerCard.staggeredEntry(3)
                controlsCard.staggeredEntry(4)
                Text(L10n.t("adhanPlaceholderNote"))
                    .font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            .padding(.horizontal, 16).padding(.bottom, 110)
        }
        .background(SetPal.bg(scheme))
        .overlay(alignment: .top) { ScrollProgressOverlay() }
        .scrollProgressTracking()
        .navigationTitle(L10n.t("adhanSounds")).navigationBarTitleDisplayMode(.inline)
        .onAppear {
            player.volume = volume; player.fadeSeconds = fade
            for p in prayers {
                perPrayer[p] = UserDefaults.standard.string(forKey: "adhanFor_\(p)") ?? choice
            }
        }
        .onDisappear { player.stop() }
    }
    private var header: some View {
        HStack(spacing: 8) {
            Text(L10n.t("adhanSounds")).font(.system(size: 27, weight: .bold))
            Rectangle().fill(SetPal.gold).frame(width: 9, height: 9).rotationEffect(.degrees(45))
            Spacer()
        }.padding(.top, 10)
    }
    private var chosen: Muezzin { muezzins.first { $0.id == choice } ?? muezzins[0] }
    private var selectedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("selectedSound")).font(.caption.bold()).foregroundStyle(.white.opacity(0.8))
            HStack(spacing: 12) {
                Button { player.toggle(id: chosen.id, baseFreq: chosen.freq) } label: {
                    Image(systemName: player.playingID == chosen.id ? "pause.fill" : "play.fill")
                        .font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.emeraldDeep)
                        .frame(width: 52, height: 52).background(.white).clipShape(Circle())
                }.buttonStyle(PressStyle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.lang == "ar" || L10n.lang == "ur" ? chosen.ar : chosen.en)
                        .font(.headline).foregroundStyle(.white)
                    WaveformBars(active: player.playingID == chosen.id,
                                 progress: player.playingID == chosen.id ? player.progress : 0)
                }
                Spacer()
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.goldLight)
            }
        }
        .padding(18)
        .background(LinearGradient(colors: [SetPal.hex(0x0a, 0x6b, 0x50), SetPal.hex(0x04, 0x3d, 0x2c)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
    private var listCard: some View {
        SetCard {
            ForEach(Array(muezzins.enumerated()), id: \.element.id) { idx, m in
                if idx > 0 { SetDivider() }
                HStack(spacing: 12) {
                    Button { player.toggle(id: m.id, baseFreq: m.freq) } label: {
                        Image(systemName: player.playingID == m.id ? "pause.fill" : "play.fill")
                            .foregroundStyle(.white).frame(width: 42, height: 42)
                            .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                            .clipShape(Circle())
                    }.buttonStyle(PressStyle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.lang == "ar" || L10n.lang == "ur" ? m.ar : m.en)
                            .font(.system(size: 15.5, weight: .semibold))
                        WaveformBars(active: player.playingID == m.id,
                                     progress: player.playingID == m.id ? player.progress : 0)
                    }
                    Spacer()
                    Text(m.mins).font(.caption).foregroundStyle(SetPal.muted(scheme))
                    Button {
                        choice = m.id
                        if vibrate { haptic(true) }
                        toasts.show(L10n.t("adhanSelected"), icon: "speaker.wave.2.fill")
                        NotificationScheduler.rescheduleAll()
                    } label: {
                        Image(systemName: choice == m.id ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 24))
                            .foregroundStyle(choice == m.id ? Theme.gold : SetPal.muted(scheme))
                    }.buttonStyle(PressStyle())
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
        }
    }
    private var perPrayerCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            SetSectionHead(title: L10n.t("soundPerPrayer"), side: "")
            SetCard {
                ForEach(Array(prayers.enumerated()), id: \.element) { idx, p in
                    if idx > 0 { SetDivider() }
                    HStack {
                        Text(Prayer(rawValue: p)?.localizedName ?? p)
                            .font(.system(size: 15.5, weight: .semibold))
                        Spacer()
                        Menu {
                            ForEach(muezzins) { m in
                                Button(L10n.lang == "ar" || L10n.lang == "ur" ? m.ar : m.en) {
                                    perPrayer[p] = m.id
                                    UserDefaults.standard.set(m.id, forKey: "adhanFor_\(p)")
                                    NotificationScheduler.rescheduleAll()
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(nameOf(perPrayer[p] ?? choice)).font(.subheadline)
                                Image(systemName: "chevron.up.chevron.down").font(.caption2)
                            }.foregroundStyle(Theme.emerald)
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                }
            }
        }
    }
    private func nameOf(_ id: String) -> String {
        guard let m = muezzins.first(where: { $0.id == id }) else { return id }
        return L10n.lang == "ar" || L10n.lang == "ur" ? m.ar : m.en
    }
    private var controlsCard: some View {
        SetCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.emerald)
                    Slider(value: $volume, in: 0...1).tint(Theme.gold)
                        .onChange(of: volume) { _, v in player.volume = v }
                    Text("\(L10n.num(Int(volume * 100)))٪").font(.caption.bold())
                }
                HStack {
                    Text(L10n.t("fadeIn")).font(.subheadline)
                    Spacer()
                    ForEach([0.0, 5, 10, 15], id: \.self) { s in
                        Button(s == 0 ? L10n.t("offWord") : "\(L10n.num(Int(s)))s") {
                            fade = s; player.fadeSeconds = s
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(fade == s ? Theme.emerald : SetPal.line(scheme).opacity(0.5))
                        .foregroundStyle(fade == s ? .white : .primary)
                        .clipShape(Capsule())
                    }
                }
                Toggle(L10n.t("vibration"), isOn: $vibrate).tint(Theme.emerald)
                Toggle(L10n.t("fajrSpecialSound"), isOn: $fajrSpecial).tint(Theme.emerald)
                Button {
                    toasts.show(L10n.t("adhanPreviewNotif"), icon: "bell.fill")
                    if vibrate { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                    let center = UNUserNotificationCenter.current()
                    center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                        guard granted else { return }
                        let content = UNMutableNotificationContent()
                        content.title = L10n.t("adhanSounds")
                        content.body = nameOf(choice)
                        content.sound = UNNotificationSound(
                            named: UNNotificationSoundName("adhan-tone.wav"))
                        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
                        center.add(UNNotificationRequest(identifier: "adhan-preview",
                                                         content: content, trigger: trigger))
                    }
                } label: {
                    Text(L10n.t("previewNotification")).font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                                   startPoint: .leading, endPoint: .trailing))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }.buttonStyle(PressStyle())
            }
            .padding(16)
        }
    }
}

// MARK: - التلاوات
struct RecitationsPage: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @StateObject private var player = TonePlayer()
    @State private var surahs: [Surah] = []
    @State private var query = ""
    @State private var reader = "mishary"
    @State private var current: Int? = nil
    @State private var speed = 1.0
    @State private var repeatMode = 0 // 0 off 1 one 2 all
    @State private var sleepMin = 0
    @State private var sleepWork: DispatchWorkItem? = nil
    @AppStorage("recitFavourites") private var favRaw = ""
    @AppStorage("recitLastSurah") private var lastSurah = 18
    @AppStorage("recitLastReader") private var lastReader = "mishary"
    @State private var favOnly = false

    struct Reader: Identifiable { let id, ar, en, initial: String; let freq: Double }
    let readers = [
        Reader(id: "mishary", ar: "مشاري راشد العفاسي", en: "Mishary Alafasy", initial: "م", freq: 440),
        Reader(id: "maher", ar: "ماهر المعيقلي", en: "Maher Al-Muaiqly", initial: "م", freq: 415),
        Reader(id: "abdulbasit", ar: "عبد الباسط عبد الصمد", en: "Abdul Basit", initial: "ع", freq: 392),
        Reader(id: "husary", ar: "محمود خليل الحصري", en: "Al-Husary", initial: "ح", freq: 349),
        Reader(id: "minshawi", ar: "محمد صديق المنشاوي", en: "Al-Minshawi", initial: "م", freq: 370),
    ]
    var favs: Set<Int> { Set(favRaw.split(separator: ",").compactMap { Int($0) }) }
    var filtered: [Surah] {
        surahs.filter { s in
            (!favOnly || favs.contains(s.n)) &&
            (query.isEmpty || ArabicSearch.matches(s.name, query)
             || s.en.lowercased().contains(query.lowercased()) || "\(s.n)" == query)
        }
    }
    var currentSurah: Surah? { surahs.first { $0.n == (current ?? lastSurah) } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header.staggeredEntry(0)
                continueCard.staggeredEntry(1)
                readersRow.staggeredEntry(2)
                searchBar.staggeredEntry(3)
                surahList.staggeredEntry(4)
                Text(L10n.t("adhanPlaceholderNote"))
                    .font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            .padding(.horizontal, 16).padding(.bottom, 190)
        }
        .background(SetPal.bg(scheme))
        .overlay(alignment: .top) { ScrollProgressOverlay() }
        .scrollProgressTracking()
        .overlay(alignment: .bottom) { playerBar }
        .navigationTitle(L10n.t("recitations")).navigationBarTitleDisplayMode(.inline)
        .task { if surahs.isEmpty { surahs = await Task.detached { QuranStore.load() }.value } }
        .onAppear {
            reader = lastReader
            player.onFinish = { advance() }
        }
        .onDisappear { player.stop() }
    }
    private var header: some View {
        HStack(spacing: 8) {
            Text(L10n.t("recitations")).font(.system(size: 27, weight: .bold))
            Rectangle().fill(SetPal.gold).frame(width: 9, height: 9).rotationEffect(.degrees(45))
            Spacer()
            Button { favOnly.toggle() } label: {
                Image(systemName: favOnly ? "heart.fill" : "heart")
                    .foregroundStyle(favOnly ? .red : SetPal.muted(scheme))
                    .frame(width: 40, height: 40).background(SetPal.card(scheme)).clipShape(Circle())
            }.buttonStyle(PressStyle())
        }.padding(.top, 10)
    }
    private var continueCard: some View {
        Button { play(lastSurah) } label: {
            HStack(spacing: 12) {
                Image(systemName: "play.fill").foregroundStyle(Theme.emeraldDeep)
                    .frame(width: 52, height: 52).background(.white).clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("continueListening")).font(.caption.bold()).foregroundStyle(.white.opacity(0.8))
                    Text(currentSurah.map { "\(L10n.t("surah")) \($0.name)" } ?? "")
                        .font(.headline).foregroundStyle(.white)
                    Text(readerName(lastReader)).font(.caption).foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
            }
            .padding(18)
            .background(LinearGradient(colors: [SetPal.hex(0x0a, 0x6b, 0x50), SetPal.hex(0x04, 0x3d, 0x2c)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .contentShape(Rectangle())
        }.buttonStyle(PressStyle())
    }
    private var readersRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(readers) { r in
                    Button {
                        reader = r.id; lastReader = r.id
                        if let c = current { play(c) }
                    } label: {
                        VStack(spacing: 6) {
                            Text(r.initial).font(.title3.bold()).foregroundStyle(.white)
                                .frame(width: 58, height: 58)
                                .background(LinearGradient(colors: reader == r.id
                                                           ? [Theme.gold, Theme.emerald]
                                                           : [Theme.emerald.opacity(0.6), Theme.emeraldDeep.opacity(0.6)],
                                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Theme.gold, lineWidth: reader == r.id ? 3 : 0))
                            Text(L10n.lang == "ar" || L10n.lang == "ur" ? r.ar : r.en)
                                .font(.caption2).lineLimit(2).frame(width: 76)
                                .foregroundStyle(.primary)
                        }
                    }.buttonStyle(PressStyle())
                }
            }.padding(.vertical, 4)
        }
    }
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(SetPal.muted(scheme))
            TextField(L10n.t("searchSurah"), text: $query)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(SetPal.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
    }
    private var surahList: some View {
        SetCard {
            ForEach(Array(filtered.enumerated()), id: \.element.id) { idx, s in
                if idx > 0 { SetDivider() }
                HStack(spacing: 12) {
                    Text(L10n.num(s.n)).font(.caption.bold()).foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(L10n.t("surah")) \(s.name)").font(.system(size: 15.5, weight: .semibold))
                        Text("\(L10n.num(s.ayahs.count)) \(L10n.t("ayahs"))")
                            .font(.caption).foregroundStyle(SetPal.muted(scheme))
                    }
                    Spacer()
                    if current == s.n && player.playingID != nil {
                        WaveformBars(active: true, progress: player.progress).frame(width: 60)
                    }
                    Button { toggleFav(s.n) } label: {
                        Image(systemName: favs.contains(s.n) ? "heart.fill" : "heart")
                            .foregroundStyle(favs.contains(s.n) ? .red : SetPal.muted(scheme))
                    }.buttonStyle(PressStyle())
                    Button { play(s.n) } label: {
                        Image(systemName: current == s.n && player.playingID != nil ? "pause.fill" : "play.fill")
                            .foregroundStyle(Theme.emerald)
                    }.buttonStyle(PressStyle())
                }
                .padding(.horizontal, 16).padding(.vertical, 11)
                .contentShape(Rectangle())
                .onTapGesture { play(s.n) }
            }
        }
    }
    private var playerBar: some View {
        VStack(spacing: 8) {
            if let s = currentSurah {
                HStack(spacing: 6) {
                    ForEach(0..<5, id: \.self) { i in
                        Text("\(L10n.t("ayah")) \(L10n.num(i + 1))")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(player.playingID != nil && Int(player.progress * 5) == i
                                        ? Theme.gold : SetPal.line(scheme).opacity(0.5))
                            .foregroundStyle(player.playingID != nil && Int(player.progress * 5) == i
                                             ? .white : .primary)
                            .clipShape(Capsule())
                    }
                }
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(L10n.t("surah")) \(s.name)").font(.subheadline.bold()).lineLimit(1)
                        Text(readerName(reader)).font(.caption).foregroundStyle(SetPal.muted(scheme))
                    }
                    Spacer()
                    Button { step(-1) } label: { Image(systemName: "backward.fill") }
                    Button {
                        if player.playingID != nil { player.stop() } else { play(s.n) }
                    } label: {
                        Image(systemName: player.playingID != nil ? "pause.fill" : "play.fill")
                            .foregroundStyle(.white).frame(width: 48, height: 48)
                            .background(Theme.emerald).clipShape(Circle())
                    }
                    Button { step(1) } label: { Image(systemName: "forward.fill") }
                }
                HStack(spacing: 16) {
                    Button(String(format: "%.2g×", speed)) {
                        speed = speed >= 2 ? 0.75 : speed + 0.25
                        toasts.show(String(format: "%.2g×", speed), icon: "gauge")
                        if player.playingID != nil, let c = current { current = nil; play(c) }
                    }.font(.caption.bold())
                    Button {
                        repeatMode = (repeatMode + 1) % 3
                        toasts.show(L10n.t(repeatMode == 1 ? "repeatOne" : repeatMode == 2 ? "repeatAll" : "offWord"),
                                    icon: "repeat")
                    } label: {
                        Image(systemName: repeatMode == 1 ? "repeat.1" : "repeat")
                            .foregroundStyle(repeatMode == 0 ? SetPal.muted(scheme) : Theme.gold)
                    }
                    Menu {
                        ForEach([0, 5, 15, 30, 60], id: \.self) { m in
                            Button(m == 0 ? L10n.t("offWord") : "\(L10n.num(m)) \(L10n.t("minutesWord"))") {
                                sleepMin = m
                                sleepWork?.cancel(); sleepWork = nil
                                if m > 0 {
                                    let work = DispatchWorkItem { player.stop() }
                                    sleepWork = work
                                    DispatchQueue.main.asyncAfter(
                                        deadline: .now() + Double(m) * 60, execute: work)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "moon.zzz.fill")
                            .foregroundStyle(sleepMin == 0 ? SetPal.muted(scheme) : Theme.gold)
                    }
                    Spacer()
                    WaveformBars(active: player.playingID != nil, progress: player.progress)
                        .frame(width: 70)
                }
                .font(.subheadline)
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.gold.opacity(0.35), lineWidth: 1))
        .padding(.horizontal, 14).padding(.bottom, 96)
        .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
    }
    private func readerName(_ id: String) -> String {
        guard let r = readers.first(where: { $0.id == id }) else { return id }
        return L10n.lang == "ar" || L10n.lang == "ur" ? r.ar : r.en
    }
    private func play(_ n: Int) {
        if current == n && player.playingID != nil { player.stop(); return }
        current = n; lastSurah = n; lastReader = reader
        let freq = readers.first { $0.id == reader }?.freq ?? 392
        player.play(id: "surah-\(n)-\(reader)", duration: 30 / speed, baseFreq: freq)
    }
    private func step(_ d: Int) {
        let n = min(114, max(1, (current ?? lastSurah) + d))
        current = nil; play(n)
    }
    private func advance() {
        if repeatMode == 1, let c = current { current = nil; play(c) }
        else if repeatMode == 2 { step(1) }
    }
    private func toggleFav(_ n: Int) {
        var set = favs
        if set.contains(n) { set.remove(n) } else { set.insert(n) }
        favRaw = set.sorted().map(String.init).joined(separator: ",")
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
                ForEach(["شمال", "شرق", "جنوب", "غرب"], id: \.self) { name in
                    Text(name).font(.caption.bold())
                        .foregroundStyle(name == "شمال" ? Theme.gold : .secondary)
                        .offset(y: -92)
                        .rotationEffect(.degrees(Double(["شمال", "شرق", "جنوب", "غرب"]
                            .firstIndex(of: name) ?? 0) * 90 - heading))
                }
                Image(systemName: "location.north.fill")
                    .font(.system(size: 84))
                    .foregroundStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                    startPoint: .top, endPoint: .bottom))
                    .shadow(color: Theme.gold.opacity(aligned ? 0.9 : 0.35), radius: aligned ? 16 : 6)
                    .rotationEffect(.degrees(bearing - heading))
                    .animation(.easeOut(duration: 0.25), value: heading)
                VStack(spacing: 2) {
                    Image(systemName: "building.columns.fill").foregroundStyle(Theme.gold)
                    Text("الكعبة").font(.caption2.bold())
                }
                .offset(y: -58)
                .rotationEffect(.degrees(bearing - heading))
                Circle().fill(Theme.emerald).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
            }
            .frame(width: 260, height: 260)
            HStack(spacing: 10) {
                Label("\(Int(bearing.rounded()))°", systemImage: "location.north.fill")
                Label("\(L10n.num(Int(distanceKm.rounded()))) \(L10n.t("km"))",
                      systemImage: "ruler.fill")
                if aligned {
                    Label(L10n.t("qiblaWord"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.emerald)
                }
            }
            .font(.subheadline.bold())
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.ultraThinMaterial).clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.gold.opacity(0.45), lineWidth: 1))
        }
    }
}
