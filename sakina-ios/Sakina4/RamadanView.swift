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
        inRamadan ? "رمضان مبارك 🌙" : "متبقي \(daysLeft) يوم على رمضان"
    }
}

struct RamadanView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @AppStorage("khatmaPlan") private var plan = "full"
    @AppStorage("khatmaDone") private var doneRaw = ""
    @State private var showAllImsakia = false
    @AppStorage("ramadanAlerts") private var ramadanAlerts = false
    @EnvironmentObject var toasts: ToastCenter

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    hero
                    iftarSuhoor
                    alertsCard
                    imsakia
                    duas
                    khatma
                }
                .padding(16)
            }
            .background(Theme.bg(scheme, distinctive: true))
            .navigationTitle("رمضان")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
        }
    }

    var hero: some View {
        VStack(spacing: 8) {
            TripleCrescent()
            Text(RamadanInfo.inRamadan ? "رمضان مبارك" : "رمضان يقترب").font(.title.bold()).foregroundStyle(.white)
            if !RamadanInfo.inRamadan {
                RollingNumber(value: RamadanInfo.daysLeft, size: 44).foregroundStyle(Theme.goldLight)
                Text("يوم متبقي • \(Fmt.gregorian(RamadanInfo.nextRamadanStart))")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
            } else {
                Text(Fmt.hijri(Date())).foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(20).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [Color.black, Theme.emeraldDeep], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.gold.opacity(0.6), lineWidth: 1.5))
    }

    var iftarSuhoor: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let today = Prefs.calculator.times(on: context.date)
            let maghrib = today.time(for: .maghrib)
            let fajr = today.time(for: .fajr)
            HStack(spacing: 12) {
                timeCard("الإفطار", "sunset.fill", maghrib, context.date)
                timeCard("الإمساك", "moon.fill", fajr.addingTimeInterval(-600), context.date)
            }
        }
    }

    func timeCard(_ title: String, _ symbol: String, _ time: Date, _ now: Date) -> some View {
        VStack(spacing: 6) {
            GradientIcon(symbol: symbol, colors: [Theme.emerald, Theme.gold], size: 40)
            Text(title).font(.headline)
            Text(Fmt.time(time)).font(.title3.bold().monospacedDigit()).foregroundStyle(Theme.emerald)
            if time > now {
                Text("متبقي \(Fmt.countdown(time.timeIntervalSince(now)))")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
        .padding(14).frame(maxWidth: .infinity)
        .background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var alertsCard: some View {
        Toggle(isOn: $ramadanAlerts) {
            VStack(alignment: .leading, spacing: 2) {
                Text("تنبيهات الإفطار والسحور").font(.headline)
                Text("تنبيه عند الإفطار وقبل الإمساك بعشر دقائق").font(.caption).foregroundStyle(.secondary)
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
        RamadanInfo.hijri.range(of: .day, in: .month, for: ramadanStart)?.count ?? 30
    }
    var imsakiaDays: [Date] {
        let all = (0..<ramadanLength).compactMap {
            Calendar.current.date(byAdding: .day, value: $0, to: ramadanStart)
        }
        if showAllImsakia { return all }
        let todayIdx = all.firstIndex { Calendar.current.isDateInToday($0) } ?? 0
        return Array(all[todayIdx..<min(todayIdx + 7, all.count)])
    }

    var imsakia: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "الإمساكية")
            Text("\(Prefs.city.name) • \(Prefs.calculator.method.name)")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(Array(imsakiaDays.enumerated()), id: \.offset) { idx, day in
                let times = Prefs.calculator.times(on: day)
                HStack {
                    Text("\(RamadanInfo.hijri.component(.day, from: day)) رمضان").font(.subheadline.bold())
                    Spacer()
                    Text("إمساك \(Fmt.time(times.time(for: .fajr).addingTimeInterval(-600)))").font(.caption.monospacedDigit())
                    Text("إفطار \(Fmt.time(times.time(for: .maghrib)))").font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.emerald)
                }
                .padding(.vertical, 4)
                if idx < imsakiaDays.count - 1 { Divider() }
            }
            Button(showAllImsakia ? "عرض أقل" : "عرض الشهر كاملًا (\(ramadanLength) يومًا)") { showAllImsakia.toggle() }
                .font(.subheadline.bold()).foregroundStyle(Theme.emerald)
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var duas: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "أدعية رمضان")
            ForEach([
                ("دعاء الإفطار", "ذَهَبَ الظَّمَأُ، وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ"),
                ("دعاء ليلة القدر", "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي"),
                ("استغفار الصائم", "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيَّ الْقَيُّومَ وَأَتُوبُ إِلَيْهِ"),
                ("دعاء الصائم", "اللَّهُمَّ لَكَ صُمْتُ، وَبِكَ آمَنْتُ، وَعَلَى رِزْقِكَ أَفْطَرْتُ")
            ], id: \.0) { title, text in
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.bold()).foregroundStyle(Theme.emerald)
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
            SectionTitle(title: "ختمة رمضان")
            Picker("الخطة", selection: $plan) {
                Text("نصف ختمة").tag("half")
                Text("ختمة كاملة").tag("full")
                Text("ختمتان").tag("double")
            }
            .pickerStyle(.segmented)
            Text("وردك اليومي: \(juzPerDay == 0.5 ? "نصف جزء" : juzPerDay == 2 ? "جزآن" : "جزء واحد")")
                .font(.subheadline).foregroundStyle(.secondary)
            let done = Set(doneRaw.split(separator: ",").map(String.init))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                ForEach(1...ramadanLength, id: \.self) { day in
                    Button {
                        var set = done
                        if set.contains("\(day)") { set.remove("\(day)") } else { set.insert("\(day)") }
                        let before = doneRaw
                        doneRaw = set.sorted().joined(separator: ",")
                        toasts.show("ورد اليوم \(day)", icon: "book.fill") { doneRaw = before }
                    } label: {
                        Text("\(day)").font(.subheadline.bold())
                            .frame(width: 42, height: 42)
                            .background(done.contains("\(day)") ? Theme.emerald : Theme.gold.opacity(0.15))
                            .foregroundStyle(done.contains("\(day)") ? .white : .primary)
                            .clipShape(Circle())
                    }
                }
            }
            ProgressView(value: Double(done.count), total: Double(ramadanLength)).tint(Theme.gold)
            Text("أنجزت \(done.count) من \(ramadanLength) يومًا • متبقي \(max(0, ramadanLength - done.count))")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

enum RamadanAlerts {
    static func setEnabled(_ on: Bool) { NotificationScheduler.rescheduleAll() }
}
