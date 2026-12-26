import SwiftUI
import UserNotifications

enum RamadanInfo {
    /// Hijri calendar in the SELECTED CITY's zone (BIG13): Ramadan
    /// starts/ends at the city's midnight, not the device's.
    static var hijri: Calendar { CityDay.hijri }
    static var nextRamadanStart: Date {
        let now = Date()
        let year = hijri.component(.year, from: now)
        var comps = DateComponents()
        comps.year = year; comps.month = 9; comps.day = 1
        comps.timeZone = CityDay.timeZone
        if let date = hijri.date(from: comps), date > CityDay.startOfDay(now) {
            return CityDay.startOfDay(date)
        }
        comps.year = year + 1
        return hijri.date(from: comps).map { CityDay.startOfDay($0) } ?? now
    }
    static var daysLeft: Int {
        max(0, CityDay.gregorian.dateComponents(
            [.day], from: CityDay.startOfDay(),
            to: CityDay.startOfDay(nextRamadanStart)).day ?? 0)
    }
    /// Hijri year of the Ramadan currently shown (this year's if in
    /// Ramadan, otherwise the upcoming one) — khatma key (MED-app24).
    static var ramadanYear: Int {
        hijri.component(.year, from: inRamadan ? Date() : nextRamadanStart)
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
    @State private var suppressAlertToast = false
    @AppStorage("ramadanAlerts") private var ramadanAlerts = false
    @EnvironmentObject var toasts: ToastCenter

    var body: some View {
        if embedded {
            content
                .navigationTitle(L10n.t("ramadanWord"))
                .navigationBarTitleDisplayMode(.inline)
                .subpageBarReset()
        } else {
            NavigationStack {
                content
                    .navigationTitle(L10n.t("ramadanWord"))
                            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }.buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15)) } }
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
                DynText(text: L10n.t("ramadanWord"), size: 30, weight: .bold)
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
                Text(L10n.num(RamadanInfo.daysLeft))
                    .font(AppFont.ui(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.goldLight)
                Text("\(L10n.num(RamadanInfo.daysLeft)) \(L10n.t("daysWord")) • \(Fmt.gregorian(RamadanInfo.nextRamadanStart))")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                ActiveTicker(interval: 1) { now in
                    let left = max(0, RamadanInfo.nextRamadanStart.timeIntervalSince(now))
                    HStack(spacing: 8) {
                        countdownBox(Int(left) / 86400, setText("يوم", "dayWord"))
                        countdownBox((Int(left) % 86400) / 3600, setText("ساعة", "hourWord"))
                        countdownBox((Int(left) % 3600) / 60, setText("دقيقة", "minutesWord"))
                        countdownBox(Int(left) % 60, setText("ثانية", "secondWord"))
                    }
                }
            } else {
                Text(Fmt.hijri(Date())).foregroundStyle(.white.opacity(0.85))
                let day = RamadanInfo.hijri.component(.day, from: Date())
                Text(biText("اليوم \(L10n.num(day)) من \(L10n.num(ramadanLength)) — باقي \(L10n.num(max(0, ramadanLength - day))) يوم",
                            "Day \(day) of \(ramadanLength) — \(max(0, ramadanLength - day)) days left"))
                    .font(.subheadline.bold()).foregroundStyle(Theme.goldLight)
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
        let today = PrayerDayCache.times(on: Date())
        // Suhoor (last meal, ~20 min before Fajr, matching the
        // alert) and imsak (stop eating, 10 min before Fajr) are
        // different moments and are labelled as such.
        return HStack(spacing: 12) {
            timeCard(L10n.t("iftarWord"), "sunset.fill", today.time(for: .maghrib))
            timeCard(L10n.t("suhoorWord"), "moon.fill",
                     today.time(for: .fajr).addingTimeInterval(-1200))
            timeCard(L10n.t("imsakWord"), "moon.stars.fill",
                     today.time(for: .fajr).addingTimeInterval(-600))
        }
    }

    func timeCard(_ title: String, _ symbol: String, _ time: Date) -> some View {
        VStack(spacing: 6) {
            GradientIcon(symbol: symbol, colors: [Theme.emerald, Theme.gold], size: 40)
            Text(title).font(.headline)
            Text(Fmt.time(time)).font(.title3.bold().monospacedDigit()).foregroundStyle(Theme.emeraldText(scheme))
            // Seconds shown, so seconds tick — in this leaf only.
            ActiveTicker(interval: 1) { now in
                if time > now {
                    Text("\(L10n.t("remainingWord")) \(localCountdown(time.timeIntervalSince(now)))")
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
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
            if suppressAlertToast { suppressAlertToast = false; return }
            guard on else {
                RamadanAlerts.setEnabled(false)
                toasts.show(L10n.t("alertOff"), icon: "bell.fill")
                return
            }
            // Switching off while the request is in flight wins:
            // no late enable/toast after it.
            let epoch = NotificationScheduler.epoch
            NotifPermission.request { granted in
                guard epoch == NotificationScheduler.epoch,
                      ramadanAlerts else { return }
                if granted {
                    RamadanAlerts.setEnabled(true)
                    toasts.show(L10n.t("reminderOn"), icon: "bell.fill")
                } else {
                    suppressAlertToast = true
                    ramadanAlerts = false
                    toasts.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                icon: "bell.slash.fill")
                }
            }
        }
    }

    /// The real Ramadan month: starts 1 Ramadan, length 29 or 30 as the
    /// Hijri calendar says, numbered by the actual Hijri day.
    var ramadanStart: Date {
        let cal = RamadanInfo.hijri
        if RamadanInfo.inRamadan {
            var comps = cal.dateComponents([.year], from: Date())
            comps.month = 9; comps.day = 1
            comps.timeZone = CityDay.timeZone
            return cal.date(from: comps).map { CityDay.startOfDay($0) } ?? Date()
        }
        return RamadanInfo.nextRamadanStart
    }
    var ramadanLength: Int {
        // Never 0: ForEach(1...0) and ProgressView(total: 0) would trap.
        max(1, RamadanInfo.hijri.range(of: .day, in: .month, for: ramadanStart)?.count ?? 30)
    }
    var imsakiaDays: [Date] {
        let all = (0..<ramadanLength).map {
            CityDay.addingDays($0, to: ramadanStart)
        }
        if showAllImsakia || all.isEmpty { return all }
        let todayIdx = min(all.firstIndex {
            CityDay.gregorian.isDate($0, inSameDayAs: Date())
        } ?? 0, all.count - 1)
        return Array(all[todayIdx..<min(todayIdx + 7, all.count)])
    }

    var imsakia: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: L10n.t("imsakiaWord"))
            Text("\(CityNames.display(Prefs.city.name)) • \(Prefs.calculator.method.localizedName)")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(Array(imsakiaDays.enumerated()), id: \.offset) { idx, day in
                let times = PrayerDayCache.times(on: day)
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
                .frame(minHeight: 44)
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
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

    /// Khatma days for THIS Ramadan's Hijri year only. Entries are
    /// stored "year:day"; legacy bare "day" entries count only while
    /// actually in Ramadan (they were last year's otherwise, and
    /// showed the upcoming Ramadan as already done — MED-app24).
    var khatmaDoneDays: Set<Int> {
        let year = RamadanInfo.ramadanYear
        var days = Set<Int>()
        for part in doneRaw.split(separator: ",") {
            let bits = part.split(separator: ":")
            if bits.count == 2, let y = Int(bits[0]), let d = Int(bits[1]) {
                if y == year { days.insert(d) }
            } else if bits.count == 1, let d = Int(bits[0]),
                      RamadanInfo.inRamadan {
                days.insert(d)
            }
        }
        return days
    }
    func khatmaRaw(days: Set<Int>) -> String {
        // Keep other years' entries, replace this year's.
        let year = RamadanInfo.ramadanYear
        var kept: [String] = []
        for part in doneRaw.split(separator: ",") {
            let bits = part.split(separator: ":")
            if bits.count == 2, let y = Int(bits[0]), y != year {
                kept.append(String(part))
            }
        }
        return (kept + days.sorted().map { "\(year):\($0)" })
            .joined(separator: ",")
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
            let done = khatmaDoneDays
            let todayRamadanDay = RamadanInfo.inRamadan
                ? RamadanInfo.hijri.component(.day, from: Date()) : 0
            if !RamadanInfo.inRamadan {
                Text(biText("أيام الختمة تتفعّل مع بداية رمضان — مفيش يوم مستقبلي يتعلم كمُنجز",
                            "Khatma days unlock when Ramadan starts — future days cannot be marked done"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                ForEach(1...ramadanLength, id: \.self) { day in
                    Button {
                        var set = done
                        if set.contains(day) { set.remove(day) } else { set.insert(day) }
                        let before = doneRaw
                        doneRaw = khatmaRaw(days: set)
                        toasts.show("\(L10n.t("dayWird")) \(L10n.num(day))", icon: "book.fill") { doneRaw = before }
                    } label: {
                        Text(L10n.num(day)).font(.subheadline.bold())
                            .frame(width: 44, height: 44)
                            .background(done.contains(day) ? Theme.emerald : Theme.gold.opacity(0.15))
                            .foregroundStyle(done.contains(day) ? .white : .primary)
                            .opacity(day > todayRamadanDay && !done.contains(day) ? 0.4 : 1)
                            .clipShape(Circle())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                    .disabled(day > todayRamadanDay && !done.contains(day))
                    .accessibilityLabel(
                        "\(L10n.t("dayWird")) \(L10n.num(day))"
                        + (done.contains(day)
                           ? " — \(L10n.t("doneBadge"))" : ""))
                }
            }
            ProgressView(value: Double(done.count), total: Double(ramadanLength)).tint(Theme.gold)
            Text("\(L10n.t("achievedOf")) \(L10n.num(done.count)) \(L10n.t("of")) \(L10n.num(ramadanLength)) \(L10n.t("daysWord")) • \(L10n.t("remainingWord")) \(L10n.num(max(0, ramadanLength - done.count)))")
                .font(.caption).foregroundStyle(.secondary)
            Text(biText("أنجزت تقريبًا \(L10n.num(Int((Double(done.count) * juzPerDay).rounded()))) جزء من \(L10n.num(Int((Double(ramadanLength) * juzPerDay).rounded()))) حسب خطتك",
                        "About \(Int((Double(done.count) * juzPerDay).rounded())) of \(Int((Double(ramadanLength) * juzPerDay).rounded())) juz done on this plan"))
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

enum RamadanAlerts {
    static func setEnabled(_ on: Bool) { NotificationScheduler.rescheduleAll() }
}
