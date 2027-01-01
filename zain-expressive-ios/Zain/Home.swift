import SwiftUI
import UIKit

// Zain 4.0 — Home (approved preview system: light #f4f4f2 / black dark,
// lime accent, black next-prayer card, boards, floating black bar in ZainApp).

/// اسم الاتجاه بالعربية من درجة البوصلة (0 = الشمال).
func compassDirectionName(_ degrees: Double) -> String {
    let names = ["الشمال", "الشمال الشرقي", "الشرق", "الجنوب الشرقي",
                 "الجنوب", "الجنوب الغربي", "الغرب", "الشمال الغربي"]
    var d = degrees.truncatingRemainder(dividingBy: 360)
    if d < 0 { d += 360 }
    return names[Int((d + 22.5) / 45) % 8]
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var showCalendar = false

    private let verses: [(String, String)] = [
        ("إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا", "سورة النساء · ١٠٣"),
        ("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ", "سورة الرعد · ٢٨"),
        ("فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا", "سورة الشرح · ٥-٦"),
        ("وَقُل رَّبِّ زِدْنِي عِلْمًا", "سورة طه · ١١٤"),
        ("إِنَّ اللَّهَ مَعَ الصَّابِرِينَ", "سورة البقرة · ١٥٣"),
        ("وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا", "سورة الطلاق · ٢"),
        ("فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ", "سورة البقرة · ١٥٢"),
        ("وَقُل رَّبِّ اشْرَحْ لِي صَدْرِي ۝ وَيَسِّرْ لِي أَمْرِي", "سورة طه · ٢٥-٢٦"),
        ("إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ", "سورة الأحزاب · ٥٦"),
        ("إِنَّ اللَّهَ يُحِبُّ الْمُتَوَكِّلِينَ", "سورة آل عمران · ١٥٩"),
        ("رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", "سورة البقرة · ٢٠١"),
        ("لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا", "سورة البقرة · ٢٨٦"),
        ("إِنَّمَا الْمُؤْمِنُونَ إِخْوَةٌ فَأَصْلِحُوا بَيْنَ أَخَوَيْكُمْ", "سورة الحجرات · ١٠"),
        ("وَقُلِ اعْمَلُوا فَسَيَرَى اللَّهُ عَمَلَكُمْ وَرَسُولُهُ وَالْمُؤْمِنُونَ", "سورة التوبة · ١٠٥"),
        ("أَلَمْ يَأْنِ لِلَّذِينَ آمَنُوا أَن تَخْشَعَ قُلُوبُهُمْ لِذِكْرِ اللَّهِ", "سورة الحديد · ١٦"),
        ("وَاصْبِرْ فَإِنَّ اللَّهَ لَا يُضِيعُ أَجْرَ الْمُحْسِنِينَ", "سورة هود · ١١٥"),
        ("وَالضُّحَىٰ ۝ وَاللَّيْلِ إِذَا سَجَىٰ ۝ مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ", "سورة الضحى · ١-٣"),
        ("إِنَّ رَبَّكَ لَبِالْمِرْصَادِ", "سورة الفجر · ١٤"),
        ("وَوَجَدَكَ ضَالًّا فَهَدَىٰ", "سورة الضحى · ٧"),
        ("وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰ", "سورة الضحى · ٥"),
        ("قُلْ يَا عِبَادِيَ الَّذِينَ أَسْرَفُوا عَلَىٰ أَنفُسِهِمْ لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ", "سورة الزمر · ٥٣"),
        ("إِنَّ اللَّهَ يُحِبُّ الْمُحْسِنِينَ", "سورة البقرة · ١٩٥"),
        ("وَمَا تَوْفِيقِي إِلَّا بِاللَّهِ ۚ عَلَيْهِ تَوَكَّلْتُ وَإِلَيْهِ أُنِيبُ", "سورة هود · ٨٨"),
        ("رَبِّ هَبْ لِي حُكْمًا وَأَلْحِقْنِي بِالصَّالِحِينَ", "سورة الشعراء · ٨٣"),
        ("إِنَّ اللَّهَ مَعَ الَّذِينَ اتَّقَوا وَّالَّذِينَ هُم مُّحْسِنُونَ", "سورة النحل · ١٢٨"),
        ("وَقُل رَّبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا", "سورة الإسراء · ٢٤"),
        ("أَلَا إِنَّ أَوْلِيَاءَ اللَّهِ لَا خَوْفٌ عَلَيْهِمْ وَلَا هُمْ يَحْزَنُونَ", "سورة يونس · ٦٢"),
        ("وَنَحْنُ أَقْرَبُ إِلَيْهِ مِنْ حَبْلِ الْوَرِيدِ", "سورة ق · ١٦")
    ]

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            header(pal).blurFade(0)
            dateLine(pal).blurFade(1)
            UpdateHomeBanner(pal: pal).blurFade(2)
            SectionTitle(title: "الصلاة القادمة").blurFade(3)
            nextPrayerCard(pal).blurFade(4)
            adhkarTiles(pal).blurFade(5)
            SectionTitle(title: "أقسام زين").blurFade(6)
            boardsRow(pal).blurFade(7)
            verseCard(pal).blurFade(8)
            widgetCard(pal).blurFade(9)
            SectionTitle(title: "مهام اليوم").blurFade(10)
            tasksCard(pal).blurFade(11)
            SectionTitle(title: "مميزات زين").blurFade(12)
            featuresGrid(pal).blurFade(13)
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .zFont(13, .semibold).foregroundColor(pal.muted)
                .frame(maxWidth: .infinity).padding(.top, 6)
                .blurFade(14)
        }
    }

    // MARK: - Header
    func header(_ pal: Palette) -> some View {
        ZStack {
            Text("زين").zFont(24, .heavy).foregroundColor(pal.ink)
            HStack(spacing: 10) {
                Button { store.go(4) } label: {
                    ZStack {
                        Circle().fill(store.accent).frame(width: 46, height: 46)
                        Text(store.profileInitial)
                            .zFont(21, .heavy).foregroundColor(.black)
                    }
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("الملف والإعدادات")
                Spacer()
                Button { store.haptic(); showCalendar = true } label: {
                    ZStack {
                        Circle().fill(hexColor(0xFF8A3D)).frame(width: 46, height: 46)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(.white).frame(width: 25, height: 21)
                        VStack(spacing: 2.5) {
                            ForEach(0..<2, id: \.self) { _ in
                                HStack(spacing: 2.5) {
                                    ForEach(0..<4, id: \.self) { _ in
                                        Circle().fill(hexColor(0xFF8A3D)).frame(width: 3, height: 3)
                                    }
                                }
                            }
                        }
                    }
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("التقويم")
                .sheet(isPresented: $showCalendar) {
                    CalendarSheet().environmentObject(store)
                }
                Button { togglePrayerNotifications() } label: {
                    Image(systemName: bellIcon)
                        .font(.system(size: 19, weight: .bold)).foregroundColor(.black)
                        .frame(width: 46, height: 46)
                        .background(Circle().fill(store.accent))
                        .opacity(store.notifPrayer && store.notifAuthorized != false ? 1 : 0.55)
                }
                .buttonStyle(Pressable())
                .accessibilityLabel(store.notifPrayer ? "تنبيه الأذان شغال" : "تنبيه الأذان مقفول")
            }
        }
    }

    var bellIcon: String {
        store.notifPrayer && store.notifAuthorized != false ? "bell.fill" : "bell.slash.fill"
    }

    func togglePrayerNotifications() {
        store.haptic()
        if store.notifAuthorized == false {
            // Denied at system level: explain/open settings instead of
            // silently switching the in-app toggle off.
            store.showToast("إذن الإشعارات مقفول من إعدادات الجهاز")
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            return
        }
        if store.notifPrayer {
            store.notifPrayer = false
            Notifications.reschedule(store: store)
            store.showToast("تنبيه الأذان مقفول")
        } else {
            Notifications.requestAndReschedule(store: store) { granted in
                if granted {
                    store.notifPrayer = true
                    Notifications.reschedule(store: store)
                    store.showToast("تنبيه الأذان شغال")
                } else {
                    store.notifPrayer = false
                    store.showToast("إذن الإشعارات مقفول — فعّله من إعدادات الجهاز")
                }
            }
        }
    }

    func dateLine(_ pal: Palette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(hijriText).zFont(17, .heavy).foregroundColor(pal.ink)
            Text(gregorianText).zFont(13, .semibold).foregroundColor(pal.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var hijriText: String {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = store.city.timeZone
        let f = DateFormatter()
        f.calendar = cal
        f.locale = Locale(identifier: "ar_EG")
        f.timeZone = store.city.timeZone
        f.dateFormat = "EEEE d MMMM yyyy"
        let adjusted = cal.date(byAdding: .day, value: store.hijriAdjustment,
                                to: Date()) ?? Date()
        return f.string(from: adjusted) + " هـ"
    }

    var gregorianText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_EG")
        f.timeZone = store.city.timeZone
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: Date()) + " م · " + store.cityName
    }

    // MARK: - Next prayer black card
    func nextPrayerCard(_ pal: Palette) -> some View {
        // Minute ticks plus the exact prayer boundary, so the card
        // flips to the following prayer the moment it passes.
        return TimelineView(.periodic(from: .now, by: store.tab == 0 ? 5 : 3600)) { context in
            let now = context.date
            let pair = store.calculator.nextAndPrevious(at: now)
            let next = pair.next
            let prevTime = pair.previous?.1 ?? now
            let total = max(next.1.timeIntervalSince(prevTime), 1)
            let passed = min(max(now.timeIntervalSince(prevTime) / total, 0), 1)
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 14) {
                    Mascot(color: store.accent, eyeColor: .black, size: 72)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("صلاة \(next.0.name)").zFont(27, .heavy).foregroundColor(.white)
                        Text("\(store.cityName) · \(timeText(next.1, tz: store.city.timeZone))")
                            .zFont(14, .semibold).foregroundColor(.white.opacity(0.65))
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 8) {
                    ForEach(Prayer.allCases.filter { $0.isPrayer }) { prayer in
                        // After Isha the next Fajr is tomorrow's: it
                        // must not inherit today's checkmark.
                        let tomorrowFajr = prayer == .fajr && next.0 == .fajr
                            && store.dayKeyInCity(next.1) != store.dayKeyInCity(now)
                        let done = !tomorrowFajr
                            && store.donePrayers.contains(prayer.rawValue)
                        Button {
                            let time = store.prayerTimes(on: now).time(for: prayer)
                            if time > now && !done {
                                store.showToast("لسه وقت \(prayer.name) مجاش")
                            } else {
                                store.toggleDone(prayer)
                            }
                        } label: {
                            VStack(spacing: 5) {
                                ZStack {
                                    Circle()
                                        .fill(prayer == next.0 ? store.accent
                                              : done ? Color.white.opacity(0.28)
                                              : Color.white.opacity(0.12))
                                        .frame(width: 46, height: 46)
                                    Image(systemName: done ? "checkmark" : prayer.systemImage)
                                        .font(.system(size: 19, weight: .bold))
                                        .foregroundColor(prayer == next.0 ? .black : .white)
                                }
                                Text(prayer.name).zFont(11, .bold)
                                    .foregroundColor(prayer == next.0 ? store.accent : .white.opacity(0.6))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(Pressable())
                        .accessibilityLabel(done ? "\(prayer.name) مكتملة" : "تعليم \(prayer.name) مكتملة")
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.16))
                        Capsule().fill(store.accent)
                            .frame(width: geo.size.width * passed)
                    }
                }
                .frame(height: 9)
                VStack(alignment: .leading, spacing: 2) {
                    TimelineView(.periodic(from: .now, by: store.tab == 0 ? 1 : 3600)) { tick in
                        Text(countdownText(next.1.timeIntervalSince(tick.date)))
                            .font(.system(size: 44, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    Text("متبقّي على الأذان").zFont(13, .semibold)
                        .foregroundColor(.white.opacity(0.6))
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 3) {
                        ForEach(0..<28, id: \.self) { i in
                            Capsule()
                                .fill(Double(i + 1) / 28 <= passed ? store.accent : Color.white.opacity(0.18))
                                .frame(height: i % 7 == 0 ? 16 : 10)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    Text("عدّى \(arNum(Int((passed * 100).rounded())))٪ من الوقت بين الصلاتين")
                        .zFont(12, .semibold).foregroundColor(.white.opacity(0.55))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
        }
    }

    // MARK: - Adhkar tiles
    func adhkarTiles(_ pal: Palette) -> some View {
        let tiles: [(Int, String, String)] = [
            (0, "sun.max.fill", "أذكار الصباح"),
            (1, "moon.fill", "أذكار المساء"),
            (2, "sparkles", "بعد الصلاة")
        ]
        return HStack(spacing: 12) {
            ForEach(tiles, id: \.0) { tile in
                let selected = store.adhkarCat == tile.0
                Button {
                    store.adhkarCat = tile.0
                    store.go(1)
                } label: {
                    VStack(alignment: .leading, spacing: 26) {
                        Image(systemName: tile.1)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(selected ? .black : pal.ink)
                        Text(tile.2).zFont(15, .heavy)
                            .foregroundColor(selected ? .black : pal.ink)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(selected ? store.accent : pal.tile))
                }
                .buttonStyle(Pressable())
            }
        }
    }

    // MARK: - Boards (horizontal cards)
    func boardsRow(_ pal: Palette) -> some View {
        let bearing = store.calculator.qiblaBearing
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                // وردك اليومي
                VStack(alignment: .leading, spacing: 12) {
                    Text("وردك اليومي").zFont(13, .heavy).foregroundColor(store.accent)
                    Text("اجعل لقلبك نصيبًا من النور")
                        .zFont(23, .heavy).foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button {
                        store.go(2)
                    } label: {
                        Text("أكمل من المصحف").zFont(15, .heavy).foregroundColor(store.accent)
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(store.accent, style: StrokeStyle(lineWidth: 1.6, dash: [6, 5])))
                    }
                    .buttonStyle(Pressable())
                }
                .padding(20)
                .frame(width: 296, alignment: .topLeading)
                .frame(minHeight: 196, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(LinearGradient(colors: [hexColor(0x0B3D2E), .black],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)))

                // قبلة منقّطة
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Mascot(color: pal.ink, eyeColor: pal.bg, size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("اتجاه القبلة").zFont(13, .heavy).foregroundColor(pal.muted)
                            Text("\(Int(bearing.rounded()) % 360)° \(compassDirectionName(bearing))")
                                .zFont(20, .heavy).foregroundColor(pal.ink)
                        }
                    }
                    Text("من \(store.cityName) — افتح البوصلة ولفّ لحد ما السهم يثبت على الكعبة.")
                        .zFont(13, .semibold).foregroundColor(pal.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button { store.go(3) } label: {
                        Text("افتح القبلة").zFont(15, .heavy).foregroundColor(pal.bg)
                            .padding(.horizontal, 20).padding(.vertical, 12)
                            .background(Capsule().fill(pal.ink))
                    }
                    .buttonStyle(Pressable())
                }
                .padding(20)
                .frame(width: 296, alignment: .topLeading)
                .frame(minHeight: 196, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.tile))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(pal.muted.opacity(0.55),
                            style: StrokeStyle(lineWidth: 1.6, dash: [2, 6])))
            }
            .padding(.vertical, 2)
        }
    }

    // MARK: - Verse of the day
    func verseCard(_ pal: Palette) -> some View {
        var cityCal = Calendar(identifier: .gregorian)
        cityCal.timeZone = store.city.timeZone
        let day = cityCal.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let verse = verses[(day - 1) % verses.count]
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("آية اليوم").zFont(13, .heavy).foregroundColor(pal.muted)
                Spacer()
                Button {
                    UIPasteboard.general.string = "﴿ \(verse.0) ﴾ — \(verse.1)"
                    store.haptic()
                    store.showToast("اتنسخت الآية")
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 15, weight: .bold)).foregroundColor(pal.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(pal.bg))
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("نسخ آية اليوم")
            }
            Text("﴿ \(verse.0) ﴾")
                .font(.system(size: 21 * store.fontScale, weight: .semibold, design: .serif))
                .foregroundColor(pal.ink).lineSpacing(7)
                .fixedSize(horizontal: false, vertical: true)
            Text(verse.1).zFont(13, .bold).foregroundColor(pal.muted)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.tile))
    }

    // MARK: - Widget card
    func widgetCard(_ pal: Palette) -> some View {
        return TimelineView(.periodic(from: .now, by: store.tab == 0 ? 60 : 3600)) { context in
            let next = store.calculator.nextAndPrevious(at: context.date).next
            Button { store.go(4) } label: {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ويدجت زين").zFont(12, .heavy).foregroundColor(store.accent)
                    Text("صلاة \(next.0.name)").zFont(21, .heavy).foregroundColor(.white)
                    Text("\(store.cityName) · \(timeText(next.1, tz: store.city.timeZone))")
                        .zFont(13, .semibold).foregroundColor(.white.opacity(0.6))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(countdownText(next.1.timeIntervalSince(context.date)))
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(store.accent)
                        .environment(\.layoutDirection, .leftToRight)
                    Text("متبقّي على الأذان").zFont(11, .semibold)
                        .foregroundColor(.white.opacity(0.55))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
            .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(pal.line, lineWidth: 1))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("ويدجت زين — طريقة الإضافة في الإعدادات")
        }
    }

    // MARK: - Today's tasks
    func tasksCard(_ pal: Palette) -> some View {
        let today = store.prayerTimes(on: Date())
        let five = today.ordered.filter { $0.prayer.isPrayer }
        let doneCount = five.filter { store.donePrayers.contains($0.prayer.rawValue) }.count
        let streakShown = store.currentStreak
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                statTile(pal, icon: "flame.fill", color: hexColor(0xFF8A3D),
                         value: arNum(streakShown), label: "أيام مكتملة")
                statTile(pal, icon: "checkmark.circle.fill", color: hexColor(0x2FD08C),
                         value: "\(arNum(doneCount))/٥", label: "صلوات مكتملة")
                statTile(pal, icon: "book.fill", color: hexColor(0x93C5FD),
                         value: "\(arNum(Int((store.dailyAdhkarProgress * 100).rounded())))٪", label: "أذكار اليوم")
            }
            VStack(spacing: 0) {
                ForEach(Array(five.enumerated()), id: \.element.prayer) { idx, item in
                    let done = store.donePrayers.contains(item.prayer.rawValue)
                    HStack(spacing: 12) {
                        Button {
                            if item.time > Date() && !done {
                                store.haptic()
                                store.showToast("لسه وقتها مجاش")
                            } else {
                                store.toggleDone(item.prayer)
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(done ? store.accent : Color.clear)
                                    .frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(done ? store.accent : pal.line,
                                                             lineWidth: 2))
                                if done {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .heavy))
                                        .foregroundColor(.black)
                                }
                            }
                        }
                        .buttonStyle(Pressable())
                        Image(systemName: item.prayer.systemImage)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(done ? pal.muted : pal.ink)
                            .frame(width: 26)
                        Text(item.prayer.name)
                            .zFont(16, done ? .semibold : .bold)
                            .foregroundColor(done ? pal.muted : pal.ink)
                            .strikethrough(done)
                        Spacer()
                        Text(timeText(item.time, tz: store.city.timeZone))
                            .zFont(14, .semibold).foregroundColor(pal.muted)
                    }
                    .padding(.vertical, 9)
                    if idx < five.count - 1 {
                        Divider().overlay(pal.line).padding(.leading, 46)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.tile))
    }

    func statTile(_ pal: Palette, icon: String, color: Color,
                  value: String, label: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 19, weight: .bold)).foregroundColor(color)
            Text(value).zFont(20, .heavy).foregroundColor(pal.ink)
            Text(label).zFont(11, .bold).foregroundColor(pal.muted)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(pal.bg))
    }

    // MARK: - Features grid
    func featuresGrid(_ pal: Palette) -> some View {
        let items: [(String, String, Color)] = [
            ("sun.max.fill", "الصباح", hexColor(0xFF8A3D)),
            ("moon.fill", "المساء", hexColor(0x7C6CF0)),
            ("sparkles", "بعد الصلاة", hexColor(0x2FD08C)),
            ("heart.fill", "الأدعية", hexColor(0xFF7BAC)),
            ("book.pages.fill", "المصحف", hexColor(0x2FD08C)),
            ("circle.dotted", "السبحة", hexColor(0xE9C46A)),
            ("clock.fill", "المواقيت", hexColor(0x6EC3F5)),
            (bellIcon, store.notifPrayer && store.notifAuthorized != false ? "التنبيه شغال" : "التنبيه مقفول", hexColor(0xFFB03A))
        ]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4),
                         spacing: 12) {
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                Button { featureTap(idx) } label: {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle().fill(item.2.opacity(0.18)).frame(width: 52, height: 52)
                            Image(systemName: item.0)
                                .font(.system(size: 21, weight: .bold)).foregroundColor(item.2)
                        }
                        Text(item.1).zFont(13, .bold).foregroundColor(pal.ink).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(pal.tile))
                }
                .buttonStyle(Pressable())
            }
        }
    }

    func featureTap(_ idx: Int) {
        switch idx {
        case 0, 1, 2, 3:
            store.adhkarCat = idx
            store.go(1)
        case 4:
            store.go(2)
        case 5:
            store.haptic()
            store.showTasbeeh = true
        case 6:
            store.go(3)
        default:
            togglePrayerNotifications()
        }
    }
}


// MARK: - Calendar (orange header button): Gregorian month with Hijri day
struct CalendarSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @Environment(\.dismiss) var dismiss
    @State private var displayedMonth = Date()
    @State private var selected = Date()

    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "ar_EG")
        c.timeZone = store.city.timeZone
        c.firstWeekday = 7 // Saturday
        return c
    }
    private var hijriCal: Calendar {
        var c = Calendar(identifier: .islamicUmmAlQura)
        c.locale = Locale(identifier: "ar_EG")
        c.timeZone = store.city.timeZone
        return c
    }
    private var monthStart: Date {
        cal.date(from: cal.dateComponents([.year, .month], from: displayedMonth)) ?? displayedMonth
    }
    private var days: [Date?] {
        let start = monthStart
        let count = cal.range(of: .day, in: .month, for: start)?.count ?? 30
        let weekday = cal.component(.weekday, from: start)
        let leading = (weekday - cal.firstWeekday + 7) % 7
        var result: [Date?] = Array(repeating: nil, count: leading)
        for d in 0..<count {
            result.append(cal.date(byAdding: .day, value: d, to: start))
        }
        while result.count % 7 != 0 { result.append(nil) }
        return result
    }
    private static var formatters: [String: DateFormatter] = [:]
    private func text(_ rawDate: Date, _ format: String, hijri: Bool = false) -> String {
        let date = hijri
            ? (hijriCal.date(byAdding: .day, value: store.hijriAdjustment,
                             to: rawDate) ?? rawDate)
            : rawDate
        let key = "\(hijri)|\(format)|\(store.city.timeZone.identifier)"
        if let f = Self.formatters[key] { return f.string(from: date) }
        let f = DateFormatter()
        f.calendar = hijri ? hijriCal : cal
        f.locale = Locale(identifier: "ar_EG")
        f.timeZone = store.city.timeZone
        f.dateFormat = format
        Self.formatters[key] = f
        return f.string(from: date)
    }
    private var hijriRangeText: String {
        let end = cal.date(byAdding: .month, value: 1, to: monthStart)
            .flatMap { cal.date(byAdding: .day, value: -1, to: $0) } ?? monthStart
        let first = text(monthStart, "MMMM yyyy", hijri: true)
        let last = text(end, "MMMM yyyy", hijri: true)
        return (first == last ? first : "\(first) – \(last)") + " هـ"
    }

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack {
            pal.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("التقويم").zFont(28, .heavy).foregroundColor(pal.ink)
                        Text(text(selected, "EEEE d MMMM yyyy", hijri: true) + " هـ")
                            .zFont(14, .semibold).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .heavy)).foregroundColor(pal.ink)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(pal.tile))
                    }.buttonStyle(Pressable())
                }
                HStack {
                    Button { moveMonth(-1) } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 16, weight: .heavy)).foregroundColor(.black)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(store.accent))
                    }.buttonStyle(Pressable())
                    Spacer()
                    VStack(spacing: 1) {
                        Text(text(monthStart, "MMMM yyyy")).zFont(20, .heavy).foregroundColor(pal.ink)
                        Text(hijriRangeText)
                            .zFont(13, .semibold).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Button { moveMonth(1) } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .heavy)).foregroundColor(.black)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(store.accent))
                    }.buttonStyle(Pressable())
                }
                HStack(spacing: 6) {
                    ForEach(["سبت", "أحد", "اثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة"], id: \.self) { day in
                        Text(day).zFont(11, .heavy).foregroundColor(pal.muted)
                            .frame(maxWidth: .infinity)
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayCell(date, pal)
                        } else {
                            Color.clear.frame(height: 52)
                        }
                    }
                }
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(store.accent).frame(width: 52, height: 52)
                        Image(systemName: "calendar")
                            .font(.system(size: 22, weight: .bold)).foregroundColor(.black)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(text(selected, "EEEE d MMMM yyyy"))
                            .zFont(16, .heavy).foregroundColor(pal.ink)
                        Text(text(selected, "d MMMM yyyy", hijri: true) + " هـ")
                            .zFont(13, .semibold).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Button("اليوم") {
                        store.haptic()
                        displayedMonth = Date(); selected = Date()
                    }
                    .zFont(14, .heavy).foregroundColor(.black)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(store.accent))
                    .buttonStyle(Pressable())
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 22).fill(pal.tile))
                selectedTimes(pal)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 24)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.large])
    }

    func selectedTimes(_ pal: Palette) -> some View {
        let times = store.prayerTimes(on: selected)
        return VStack(alignment: .leading, spacing: 10) {
            Text("مواقيت اليوم المختار — \(store.cityName)")
                .zFont(14, .heavy).foregroundColor(pal.ink)
            HStack(spacing: 6) {
                ForEach(times.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                    VStack(spacing: 3) {
                        Image(systemName: item.prayer.systemImage)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(store.accentText(scheme))
                        Text(item.prayer.name).zFont(11, .heavy).foregroundColor(pal.ink)
                        Text(timeText(item.time, tz: store.city.timeZone))
                            .zFont(10.5, .semibold).foregroundColor(pal.muted)
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 16).fill(pal.tile))
                }
            }
        }
    }

    func moveMonth(_ value: Int) {
        store.haptic()
        if let next = cal.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = next
            // Keep the selection inside the month on screen (same day
            // number, clamped to the month's length).
            let start = cal.date(from: cal.dateComponents([.year, .month], from: next)) ?? next
            let daysInMonth = cal.range(of: .day, in: .month, for: start)?.count ?? 30
            let wanted = min(cal.component(.day, from: selected), daysInMonth)
            selected = cal.date(byAdding: .day, value: wanted - 1, to: start) ?? start
        }
    }

    func dayCell(_ date: Date, _ pal: Palette) -> some View {
        let isToday = cal.isDateInToday(date)
        let isSelected = cal.isDate(date, inSameDayAs: selected)
        return Button {
            store.haptic(); selected = date
        } label: {
            VStack(spacing: 1) {
                Text(arNum(cal.component(.day, from: date)))
                    .zFont(16, .heavy)
                    .foregroundColor(isSelected ? .black : pal.ink)
                Text(text(date, "d", hijri: true))
                    .zFont(10, .semibold)
                    .foregroundColor(isSelected ? .black.opacity(0.65) : pal.muted)
            }
            .frame(maxWidth: .infinity).frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? store.accent : pal.tile))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(isToday && !isSelected ? store.accent : Color.clear, lineWidth: 2))
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(text(date, "EEEE d MMMM yyyy")
                            + "، هجري " + text(date, "d MMMM", hijri: true))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
