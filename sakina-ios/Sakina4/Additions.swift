import SwiftUI
import UIKit
import UserNotifications

// MARK: - Build 93 additions (Dx remaining additions, same system)
// 1 emerald-glass home quick icons (HomeView), 2 prayer
// tracking/streak, 3 smart wird, 4 focus mode, 5 qada,
// 6 saved duas. Real persistence in UserDefaults, L10n 7
// languages, motion switches/reduce honoured, no dead options.

enum PrayerStore {
    static let five: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    /// "2026-12-26:fajr,dhuhr;2026-12-25:..." city-day keys.
    static func load() -> [String: Set<String>] {
        var out: [String: Set<String>] = [:]
        for part in (UserDefaults.standard.string(forKey: "prayerTracking") ?? "")
            .split(separator: ";") {
            let kv = part.split(separator: ":", maxSplits: 1)
            guard kv.count == 2 else { continue }
            out[String(kv[0])] = Set(kv[1].split(separator: ",").map(String.init))
        }
        return out
    }
    static func save(_ map: [String: Set<String>]) {
        // Keep the last 400 days only.
        let keys = map.keys.sorted().suffix(400)
        let raw = keys.map { "\($0):\(map[$0]!.sorted().joined(separator: ","))" }
            .joined(separator: ";")
        UserDefaults.standard.set(raw, forKey: "prayerTracking")
    }
    static func todayDone() -> Set<String> { load()[HomeData.todayKey] ?? [] }
    static func toggle(_ prayer: Prayer) {
        var map = load()
        var set = map[HomeData.todayKey] ?? []
        if set.contains(prayer.rawValue) { set.remove(prayer.rawValue) }
        else { set.insert(prayer.rawValue) }
        map[HomeData.todayKey] = set
        save(map)
    }
    /// Consecutive complete (5/5) days ending today, or
    /// yesterday while today is still in progress.
    static func streak() -> Int {
        let map = load()
        let cal = CityDay.gregorian
        var day = Date()
        if (map[CityDay.key(day)] ?? []).count < 5 {
            guard let y = cal.date(byAdding: .day, value: -1, to: day)
            else { return 0 }
            day = y
        }
        var count = 0
        while (map[CityDay.key(day)] ?? []).count >= 5 {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day)
            else { break }
            day = prev
        }
        return count
    }
    static func qada() -> [String: Int] {
        var out: [String: Int] = [:]
        for part in (UserDefaults.standard.string(forKey: "qadaCounts") ?? "")
            .split(separator: ",") {
            let kv = part.split(separator: ":")
            if kv.count == 2, let v = Int(kv[1]) { out[String(kv[0])] = v }
        }
        return out
    }
    static func setQada(_ prayer: Prayer, _ value: Int) {
        var map = qada()
        map[prayer.rawValue] = max(0, value)
        let raw = five.map { "\($0.rawValue):\(map[$0.rawValue] ?? 0)" }
            .joined(separator: ",")
        UserDefaults.standard.set(raw, forKey: "qadaCounts")
    }
}

struct AdditionCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let subtitle: String
    let symbol: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                EmeraldGlassIcon(symbol: symbol, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(AppFont.ui(size: 17, weight: .bold))
                    Text(subtitle).font(AppFont.ui(size: 12.5))
                        .foregroundStyle(SetPal.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            content
        }
        .padding(16)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(SetPal.line(scheme), lineWidth: 1))
    }
}

/// Emerald-glass icon (build 93 addition 1, design1): radial
/// highlight, emerald gradient, gold border, inner top light,
/// shine sweep on the shared clock, glyph idle motion.
struct EmeraldGlassIcon: View {
    let symbol: String
    var size: CGFloat = 52
    var motionIndex: Int? = nil
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.4)
            .fill(LinearGradient(
                colors: [Theme.hex(0x14, 0x7a, 0x5a), Theme.hex(0x06, 0x3d, 0x2b)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(
                RadialGradient(colors: [Color.white.opacity(0.34), .clear],
                               center: UnitPoint(x: 0.28, y: 0.18),
                               startRadius: 2, endRadius: size * 0.75)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.4)))
            .overlay(
                AnimatedSymbol(symbol: symbol, popIndex: motionIndex)
                    .font(AppFont.ui(size: size * 0.46, weight: .regular))
                    .foregroundStyle(Color(red: 242 / 255, green: 213 / 255,
                                           blue: 140 / 255)))
            .modifier(IconShine(index: motionIndex ?? 0,
                                pageActive: motionIndex != nil))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.4))
            .overlay(RoundedRectangle(cornerRadius: size * 0.4)
                .stroke(Color(red: 221 / 255, green: 177 / 255,
                              blue: 94 / 255).opacity(0.55), lineWidth: 1))
            .shadow(color: Theme.hex(0x06, 0x3d, 0x2b).opacity(0.28),
                    radius: 7, y: 4)
            .accessibilityHidden(true)
    }
}

// MARK: 2 — Prayer tracking + streak (المواقيت + home)

struct PrayerTrackingCard: View {
    @Environment(\.colorScheme) private var scheme
    @State private var refresh = 0
    var body: some View {
        let done = PrayerStore.todayDone()
        AdditionCard(title: L10n.t("prayerTracking"),
                     subtitle: "\(L10n.t("streakDays")): \(L10n.num(PrayerStore.streak())) \(L10n.t("dayWord")) • \(L10n.num(done.count))/\(L10n.num(5))",
                     symbol: "checkmark.seal.fill") {
            HStack(spacing: 8) {
                ForEach(PrayerStore.five, id: \.rawValue) { prayer in
                    let on = done.contains(prayer.rawValue)
                    Button {
                        PrayerStore.toggle(prayer)
                        refresh += 1
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(AppFont.ui(size: 22))
                                .foregroundStyle(on ? Theme.emerald2
                                                 : SetPal.muted(scheme))
                            Text(prayer.localizedName)
                                .font(AppFont.ui(size: 12, weight: .semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(on ? SetPal.emerald.opacity(0.10)
                                       : SetPal.line(scheme).opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.16))
                    .accessibilityLabel("\(prayer.localizedName) — \(L10n.t("markPrayed"))")
                    .accessibilityValue(on ? "1" : "0")
                }
            }
            .id(refresh)
        }
    }
}

struct PrayerTrackingHomeRow: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let done = PrayerStore.todayDone()
        Button(action: action) {
            HStack(spacing: 14) {
                EmeraldGlassIcon(symbol: "checkmark.seal.fill", size: 50,
                                 motionIndex: 0)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("prayerTracking"))
                        .font(AppFont.ui(size: 17.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("\(L10n.num(done.count))/\(L10n.num(5)) • \(L10n.t("streakDays")) \(L10n.num(PrayerStore.streak()))")
                        .font(AppFont.ui(size: 13.5))
                        .foregroundStyle(SetPal.muted(scheme))
                }
                Spacer()
                HStack(spacing: 4) {
                    ForEach(PrayerStore.five, id: \.rawValue) { prayer in
                        Circle()
                            .fill(done.contains(prayer.rawValue)
                                  ? Theme.emerald2 : SetPal.line(scheme))
                            .frame(width: 9, height: 9)
                    }
                }
            }
            .padding(16)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(SetPal.line(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: 3 — Smart wird (المصحف + home)

struct SmartWirdCard: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let lastSurah = UserDefaults.standard.integer(forKey: "lastSurah")
        let lastAyah = max(1, UserDefaults.standard.integer(forKey: "lastAyah"))
        let percent = lastSurah > 0
            ? ReadingProgress.percent(surah: lastSurah, ayah: lastAyah) : 0
        Button(action: action) {
            HStack(spacing: 14) {
                EmeraldGlassIcon(symbol: "book.fill", size: 50, motionIndex: 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("continueWhereStopped"))
                        .font(AppFont.ui(size: 17.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(lastSurah > 0
                         ? "\(L10n.t("surah")) \(L10n.num(lastSurah)) — \(L10n.t("ayah")) \(L10n.num(lastAyah)) • \(L10n.t("wirdGoalToday")) \(L10n.num(HomeData.wirdPages))/\(L10n.num(HomeData.wirdGoal))"
                         : "\(L10n.t("wirdGoalToday")) \(L10n.num(HomeData.wirdPages))/\(L10n.num(HomeData.wirdGoal)) \(L10n.t("pagesWord"))")
                        .font(AppFont.ui(size: 13.5))
                        .foregroundStyle(SetPal.muted(scheme))
                        .lineLimit(2)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(SetPal.line(scheme).opacity(0.6))
                            Capsule().fill(LinearGradient(
                                colors: [Theme.emerald2, Theme.gold],
                                startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width
                                       * CGFloat(min(100, max(0, percent))) / 100)
                        }
                    }
                    .frame(height: 5).padding(.top, 4)
                }
                Spacer()
                Text(L10n.percent(percent))
                    .font(AppFont.ui(size: 12, weight: .bold))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(SetPal.line(scheme).opacity(0.45))
                    .foregroundStyle(SetPal.muted(scheme))
                    .clipShape(Capsule())
            }
            .padding(16)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(SetPal.line(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: 4 — Focus mode (المواقيت)

struct FocusModeCard: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @AppStorage("focusMinutes") private var minutes = 15
    @AppStorage("focusEndAt") private var endAt = 0.0
    @AppStorage("focusCount") private var count = 0
    @State private var refresh = 0
    private var active: Bool { endAt > Date().timeIntervalSince1970 }
    var body: some View {
        AdditionCard(title: L10n.t("focusTitle"),
                     subtitle: L10n.t("focusSub"),
                     symbol: "moon.stars.fill") {
            if active {
                ActiveTicker(interval: 1) { now in
                    let left = max(0, Int(endAt - now.timeIntervalSince1970))
                    Text("\(L10n.num(left / 60)):\(String(format: "%02d", left % 60))")
                        .font(AppFont.ui(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .frame(maxWidth: .infinity)
                }
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(AppFont.quran(size: 22))
                    .frame(maxWidth: .infinity)
                HStack(spacing: 10) {
                    Button {
                        count += 1
                        haptic(true)
                    } label: {
                        Text("\(L10n.t("focusCount")) \(L10n.num(count))")
                            .font(AppFont.ui(size: 15, weight: .bold))
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Theme.emerald2).foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.96, duration: 0.1))
                    Button { stop() } label: {
                        Text(L10n.t("focusStop"))
                            .font(AppFont.ui(size: 15, weight: .bold))
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .background(SetPal.line(scheme).opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressStyle())
                }
            } else {
                HStack(spacing: 8) {
                    ForEach([10, 15, 30], id: \.self) { m in
                        Button { minutes = m } label: {
                            Text("\(L10n.num(m)) \(L10n.t("minuteShort"))")
                                .font(AppFont.ui(size: 14, weight: .bold))
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(minutes == m ? Theme.emerald2
                                            : SetPal.line(scheme).opacity(0.4))
                                .foregroundStyle(minutes == m ? .white : .primary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityValue(minutes == m ? "1" : "0")
                    }
                }
                Button { start() } label: {
                    Text(L10n.t("focusStart"))
                        .font(AppFont.ui(size: 16, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(LinearGradient(
                            colors: [Theme.emerald2, Theme.emerald],
                            startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
            }
        }
        .id(refresh)
        .onAppear {
            if endAt > 0 && !active { endAt = 0 }
        }
    }
    private func start() {
        count = 0
        endAt = Date().addingTimeInterval(Double(minutes) * 60)
            .timeIntervalSince1970
        refresh += 1
        // Silent reminders (no sound): one after 5 minutes of
        // adhkar, one at session end. Real local notifications.
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .badge]) { granted, _ in
            guard granted else { return }
            for (id, delay, body) in [
                ("sakinaFocus5", 300.0, L10n.t("focusSilentReminder")),
                ("sakinaFocusEnd", Double(minutes) * 60, L10n.t("focusDone"))] {
                let content = UNMutableNotificationContent()
                content.title = L10n.t("focusTitle")
                content.body = body
                content.sound = nil
                let trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: delay, repeats: false)
                center.add(UNNotificationRequest(
                    identifier: id, content: content, trigger: trigger))
            }
        }
        toasts.show(L10n.t("focusStart"), icon: "moon.stars.fill")
    }
    private func stop() {
        endAt = 0
        refresh += 1
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["sakinaFocus5", "sakinaFocusEnd"])
    }
}

// MARK: 5 — Qada missed prayers (المواقيت)

struct QadaCard: View {
    @Environment(\.colorScheme) private var scheme
    @State private var refresh = 0
    var body: some View {
        let counts = PrayerStore.qada()
        let total = PrayerStore.five.reduce(0) { $0 + (counts[$1.rawValue] ?? 0) }
        AdditionCard(title: L10n.t("qadaTitle"),
                     subtitle: "\(L10n.t("qadaSub")) • \(L10n.t("qadaTotal")): \(L10n.num(total))",
                     symbol: "arrow.uturn.backward.circle.fill") {
            VStack(spacing: 0) {
                ForEach(Array(PrayerStore.five.enumerated()), id: \.element.rawValue) { idx, prayer in
                    if idx > 0 { SetDivider() }
                    HStack(spacing: 12) {
                        Text(prayer.localizedName)
                            .font(AppFont.ui(size: 15.5, weight: .semibold))
                        Spacer()
                        stepper(prayer: prayer, value: counts[prayer.rawValue] ?? 0)
                    }
                    .padding(.vertical, 8)
                }
            }
            .id(refresh)
        }
    }
    private func stepper(prayer: Prayer, value: Int) -> some View {
        HStack(spacing: 12) {
            Button {
                PrayerStore.setQada(prayer, value - 1)
                refresh += 1
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(AppFont.ui(size: 26))
                    .foregroundStyle(value > 0 ? Theme.emerald2
                                     : SetPal.muted(scheme))
            }
            .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
            .disabled(value == 0)
            .accessibilityLabel("\(prayer.localizedName) −")
            Text(L10n.num(value))
                .font(AppFont.ui(size: 17, weight: .bold))
                .monospacedDigit().frame(minWidth: 36)
            Button {
                PrayerStore.setQada(prayer, value + 1)
                refresh += 1
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(AppFont.ui(size: 26))
                    .foregroundStyle(Theme.goldText(scheme))
            }
            .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
            .accessibilityLabel("\(prayer.localizedName) +")
        }
    }
}

// MARK: 6 — Saved duas (الأذكار)

struct SavedDua: Identifiable, Codable {
    var id: String
    var text: String
    var createdAt: Double
}

enum SavedDuasStore {
    static func load() -> [SavedDua] {
        guard let data = UserDefaults.standard.data(forKey: "savedDuas"),
              let list = try? JSONDecoder().decode([SavedDua].self, from: data)
        else { return [] }
        return list
    }
    static func save(_ list: [SavedDua]) {
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: "savedDuas")
        }
    }
}

struct SavedDuasCard: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var duas: [SavedDua] = SavedDuasStore.load()
    @State private var draft = ""
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    var body: some View {
        AdditionCard(title: L10n.t("savedDuas"),
                     subtitle: L10n.t("savedDuasSub"),
                     symbol: "hands.sparkles.fill") {
            HStack(spacing: 8) {
                TextField(L10n.t("duaPlaceholder"), text: $draft, axis: .vertical)
                    .font(AppFont.ui(size: 15))
                    .lineLimit(1...3)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(SetPal.line(scheme).opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Button { add() } label: {
                    Text(L10n.t("saveWord"))
                        .font(AppFont.ui(size: 14, weight: .bold))
                        .padding(.horizontal, 16).padding(.vertical, 11)
                        .background(Theme.emerald2).foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(PressStyle())
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if duas.isEmpty {
                Text(L10n.t("noSavedDuas"))
                    .font(AppFont.ui(size: 13.5))
                    .foregroundStyle(SetPal.muted(scheme))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(duas.enumerated()), id: \.element.id) { idx, dua in
                        if idx > 0 { SetDivider() }
                        HStack(alignment: .top, spacing: 10) {
                            Text(dua.text)
                                .font(AppFont.ui(size: 15))
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            iconButton("doc.on.doc", L10n.t("copyWord")) {
                                UIPasteboard.general.string = dua.text
                                toasts.show(L10n.t("duaCopied"), icon: "doc.on.doc.fill")
                            }
                            iconButton("square.and.arrow.up", L10n.t("shareWord")) {
                                shareItems = [dua.text]
                                showShare = true
                            }
                            iconButton("trash", L10n.t("deleteWord")) {
                                delete(dua)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        .onAppear { duas = SavedDuasStore.load() }
    }
    private func iconButton(_ symbol: String, _ label: String,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(AppFont.ui(size: 15, weight: .semibold))
                .foregroundStyle(Theme.emeraldText(scheme))
                .frame(width: 34, height: 34)
                .background(SetPal.line(scheme).opacity(0.4))
                .clipShape(Circle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.16))
        .accessibilityLabel(label)
    }
    private func add() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let dua = SavedDua(id: UUID().uuidString, text: text,
                           createdAt: Date().timeIntervalSince1970)
        duas.insert(dua, at: 0)
        SavedDuasStore.save(duas)
        draft = ""
        toasts.show(L10n.t("duaSaved"), icon: "hands.sparkles.fill")
    }
    private func delete(_ dua: SavedDua) {
        guard let idx = duas.firstIndex(where: { $0.id == dua.id }) else { return }
        duas.remove(at: idx)
        SavedDuasStore.save(duas)
        toasts.show(L10n.t("duaDeleted"), icon: "trash.fill") {
            duas.insert(dua, at: min(idx, duas.count))
            SavedDuasStore.save(duas)
        }
    }
}
