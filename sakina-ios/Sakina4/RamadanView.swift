import SwiftUI
import UserNotifications

enum RamadanInfo {
    static var hijri: Calendar { Calendar(identifier: .islamicUmmAlQura) }
    static var nextRamadanStart: Date {
        let now = Date()
        let year = hijri.component(.year, from: now)
        var comps = DateComponents(); comps.year = year; comps.month = 9; comps.day = 1
        if let date = hijri.date(from: comps), date > now { return date }
        comps.year = year + 1
        return hijri.date(from: comps) ?? now
    }
    static var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()),
                                                to: Calendar.current.startOfDay(for: nextRamadanStart)).day ?? 0)
    }
    static var inRamadan: Bool { hijri.component(.month, from: Date()) == 9 }
    static var daysLabel: String {
        inRamadan ? "\(L10n.t("ramadanMubarak")) 🌙" : "\(L10n.num(daysLeft)) \(L10n.t("daysLeftRamadan"))"
    }
}

struct RamadanView: View {
    /// true when pushed inside Settings' NavigationStack: nesting a second
    /// NavigationStack there crashed the app on tap (Dx, build 76), so the
    /// pushed page renders bare content and uses the stack's own back button.
    var embedded = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @AppStorage("khatmaPlan") private var plan = "full"
    @AppStorage("khatmaDone") private var doneRaw = ""
    @State private var showAllImsakia = false
    @AppStorage("ramadanAlerts") private var ramadanAlerts = false
    @EnvironmentObject var toasts: ToastCenter

    var body: some View {
        if embedded {
            content
                .navigationTitle(L10n.t("ramadanWord"))
                .navigationBarTitleDisplayMode(.inline)
        } else {
            NavigationStack {
                content
                    .navigationTitle(L10n.t("ramadanWord"))
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
            }
        }
    }

    private var content: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                header
                hero
                iftarSuhoor
                alertsCard
                imsakia
                duas
                khatma
            }
            .padding(16)
            .padding(.bottom, embedded ? 110 : 0)
        }
        .background(Theme.bg(scheme, distinctive: true))
    }


    var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(setText("قرب رمضان", "ramadanNearWord"))
                .font(.caption.bold()).foregroundStyle(Theme.emeraldText(scheme))
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Theme.gold.opacity(0.18)).clipShape(Capsule())
            HStack(spacing: 8) {
                Text(L10n.t("ramadanWord")).font(AppFont.ui(size: 30, weight: .bold))
                Rectangle().fill(Theme.gold).frame(width: 9, height: 9).rotationEffect(.degrees(45))
            }
            Text(setText("قسم موسمي", "seasonalSection")).font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    var hero: some View {
        VStack(spacing: 8) {
            TripleCrescent()
            Text(RamadanInfo.inRamadan ? L10n.t("ramadanMubarak") : L10n.t("ramadanNear")).font(.title.bold()).foregroundStyle(.white)
            if !RamadanInfo.inRamadan {
                RollingNumber(value: RamadanInfo.daysLeft, size: 44).foregroundStyle(Theme.goldLight)
                Text("\(L10n.num(RamadanInfo.daysLeft)) \(L10n.t("daysWord")) • \(Fmt.gregorian(RamadanInfo.nextRamadanStart))")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, RamadanInfo.nextRamadanStart.timeIntervalSince(context.date))
                    HStack(spacing: 8) {
                        countdownBox(Int(left) / 86400, setText("يوم", "dayWord"))
                        countdownBox((Int(left) % 86400) / 3600, setText("ساعة", "hourWord"))
                        countdownBox((Int(left) % 3600) / 60, setText("دقيقة", "minutesWord"))
                        countdownBox(Int(left) % 60, setText("ثانية", "secondWord"))
                    }
                }
            } else {
                Text(Fmt.hijri(Date())).foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(20).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [Color.black, Theme.emeraldDeep], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.gold.opacity(0.6), lineWidth: 1.5))
    }

    func countdownBox(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(L10n.num(value)).font(.title3.bold().monospacedDigit()).foregroundStyle(Theme.goldLight)
            Text(label).font(.caption2).foregroundStyle(.white.opacity(0.85))
        }.frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(.white.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 12))
    }
    var iftarSuhoor: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let today = Prefs.calculator.times(on: context.date)
            let maghrib = today.time(for: .maghrib)
            let fajr = today.time(for: .fajr)
            HStack(spacing: 12) {
                timeCard(L10n.t("iftarWord"), "sunset.fill", maghrib, context.date)
                timeCard(L10n.t("imsakWord"), "moon.fill", fajr.addingTimeInterval(-600), context.date)
            }
        }
    }

    func timeCard(_ title: String, _ symbol: String, _ time: Date, _ now: Date) -> some View {
        VStack(spacing: 6) {
            GradientIcon(symbol: symbol, colors: [Theme.emerald, Theme.gold], size: 40)
            Text(title).font(.headline)
            Text(Fmt.time(time)).font(.title3.bold().monospacedDigit()).foregroundStyle(Theme.emeraldText(scheme))
            if time > now {
                Text("\(L10n.t("remainingWord")) \(Fmt.countdown(time.timeIntervalSince(now)))")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
        .padding(14).frame(maxWidth: .infinity)
        .background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var alertsCard: some View {
        Toggle(isOn: $ramadanAlerts) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("ramadanAlerts")).font(.headline)
                Text(L10n.t("ramadanAlertsSub")).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
        .onChange(of: ramadanAlerts) { _, on in
            RamadanAlerts.setEnabled(on)
            toasts.show(on ? L10n.t("reminderOn") : L10n.t("alertOff"), icon: "bell.fill")
        }
    }

    /// The real Ramadan month: starts 1 Ramadan, length 29 or 30 as the
    /// Hijri calendar says, numbered by the actual Hijri day.
    var ramadanStart: Date {
        let cal = RamadanInfo.hijri
        if RamadanInfo.inRamadan {
            var comps = cal.dateComponents([.year], from: Date())
            comps.month = 9; comps.day = 1
            return cal.date(from: comps) ?? Date()
        }
        return RamadanInfo.nextRamadanStart
    }
    var ramadanLength: Int {
        // Never 0: ForEach(1...0) and ProgressView(total: 0) would trap.
        max(1, RamadanInfo.hijri.range(of: .day, in: .month, for: ramadanStart)?.count ?? 30)
    }
    var imsakiaDays: [Date] {
        let all = (0..<ramadanLength).compactMap {
            Calendar.current.date(byAdding: .day, value: $0, to: ramadanStart)
        }
        if showAllImsakia || all.isEmpty { return all }
        let todayIdx = min(all.firstIndex { Calendar.current.isDateInToday($0) } ?? 0, all.count - 1)
        return Array(all[todayIdx..<min(todayIdx + 7, all.count)])
    }

    var imsakia: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: L10n.t("imsakiaWord"))
            Text("\(CityNames.display(Prefs.city.name)) • \(Prefs.calculator.method.localizedName)")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(Array(imsakiaDays.enumerated()), id: \.offset) { idx, day in
                let times = Prefs.calculator.times(on: day)
                HStack {
                    Text("\(L10n.num(RamadanInfo.hijri.component(.day, from: day))) \(L10n.t("ramadanWord"))").font(.subheadline.bold())
                    Spacer()
                    Text("\(L10n.t("imsakWord")) \(Fmt.time(times.time(for: .fajr).addingTimeInterval(-600)))").font(.caption.monospacedDigit())
                    Text("\(L10n.t("iftarWord")) \(Fmt.time(times.time(for: .maghrib)))").font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.emeraldText(scheme))
                }
                .padding(.vertical, 4)
                if idx < imsakiaDays.count - 1 { Divider() }
            }
            Button(showAllImsakia ? L10n.t("showLess") : "\(L10n.t("showFullMonth")) (\(L10n.num(ramadanLength)) \(L10n.t("daysWord")))") { showAllImsakia.toggle() }
                .font(.subheadline.bold()).foregroundStyle(Theme.emeraldText(scheme))
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var duas: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: L10n.t("ramadanDuas"))
            ForEach([
                (L10n.t("iftarDua"), "ذَهَبَ الظَّمَأُ، وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ"),
                (L10n.t("qadrDua"), "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي"),
                (L10n.t("fastingIstighfar"), "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيَّ الْقَيُّومَ وَأَتُوبُ إِلَيْهِ"),
                (L10n.t("fastingDua"), "اللَّهُمَّ لَكَ صُمْتُ، وَبِكَ آمَنْتُ، وَعَلَى رِزْقِكَ أَفْطَرْتُ")
            ], id: \.0) { title, text in
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.bold()).foregroundStyle(Theme.emeraldText(scheme))
                    Text(text).font(.body).lineSpacing(5)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.gold.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var juzPerDay: Double { plan == "half" ? 0.5 : plan == "double" ? 2 : 1 }

    var khatma: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: L10n.t("ramadanKhatma"))
            Picker(L10n.t("planWord"), selection: $plan) {
                Text(L10n.t("halfKhatma")).tag("half")
                Text(L10n.t("fullKhatma")).tag("full")
                Text(L10n.t("doubleKhatma")).tag("double")
            }
            .pickerStyle(.segmented)
            Text("\(L10n.t("dailyWird")): \(juzPerDay == 0.5 ? L10n.t("halfJuz") : juzPerDay == 2 ? L10n.t("twoJuz") : L10n.t("oneJuz"))")
                .font(.subheadline).foregroundStyle(.secondary)
            let done = Set(doneRaw.split(separator: ",").map(String.init))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                ForEach(1...ramadanLength, id: \.self) { day in
                    Button {
                        var set = done
                        if set.contains("\(day)") { set.remove("\(day)") } else { set.insert("\(day)") }
                        let before = doneRaw
                        doneRaw = set.sorted().joined(separator: ",")
                        toasts.show("\(L10n.t("dayWird")) \(L10n.num(day))", icon: "book.fill") { doneRaw = before }
                    } label: {
                        Text(L10n.num(day)).font(.subheadline.bold())
                            .frame(width: 42, height: 42)
                            .background(done.contains("\(day)") ? Theme.emerald : Theme.gold.opacity(0.15))
                            .foregroundStyle(done.contains("\(day)") ? .white : .primary)
                            .clipShape(Circle())
                    }
                }
            }
            ProgressView(value: Double(done.count), total: Double(ramadanLength)).tint(Theme.gold)
            Text("\(L10n.t("achievedOf")) \(L10n.num(done.count)) \(L10n.t("of")) \(L10n.num(ramadanLength)) \(L10n.t("daysWord")) • \(L10n.t("remainingWord")) \(L10n.num(max(0, ramadanLength - done.count)))")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

enum RamadanAlerts {
    static func setEnabled(_ on: Bool) { NotificationScheduler.rescheduleAll() }
}
