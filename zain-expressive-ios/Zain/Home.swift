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
        ("فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ", "سورة البقرة · ١٥٢")
    ]

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            header(pal).blurFade(0)
            dateLine(pal).blurFade(1)
            SectionTitle(title: "الصلاة القادمة").blurFade(2)
            nextPrayerCard(pal).blurFade(3)
            adhkarTiles(pal).blurFade(4)
            SectionTitle(title: "أقسام زين").blurFade(5)
            boardsRow(pal).blurFade(6)
            verseCard(pal).blurFade(7)
            widgetCard(pal).blurFade(8)
            SectionTitle(title: "مهام اليوم").blurFade(9)
            tasksCard(pal).blurFade(10)
            SectionTitle(title: "مميزات زين").blurFade(11)
            featuresGrid(pal).blurFade(12)
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .zFont(13, .semibold).foregroundColor(pal.muted)
                .frame(maxWidth: .infinity).padding(.top, 6)
                .blurFade(13)
        }
    }

    // MARK: - Header
    func header(_ pal: Palette) -> some View {
        ZStack {
            Text("زين").zFont(24, .heavy).foregroundColor(pal.ink)
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(hexColor(0xFF8A3D)).frame(width: 46, height: 46)
                    Text("ع").zFont(21, .heavy).foregroundColor(.white)
                }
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
                    .accessibilityLabel("التقويم")
                }
                .buttonStyle(Pressable())
                .sheet(isPresented: $showCalendar) {
                    CalendarSheet().environmentObject(store)
                }
                Button {
                    store.haptic()
                    store.notifPrayer.toggle()
                    if store.notifPrayer {
                        Notifications.requestAndReschedule(store: store)
                        store.showToast("تنبيه الأذان شغال")
                    } else {
                        Notifications.reschedule(store: store)
                        store.showToast("تنبيه الأذان مقفول")
                    }
                } label: {
                    Image(systemName: store.notifPrayer ? "bell.fill" : "bell.slash.fill")
                        .font(.system(size: 19, weight: .bold)).foregroundColor(.black)
                        .frame(width: 46, height: 46)
                        .background(Circle().fill(hexColor(0x93C5FD)))
                }
                .buttonStyle(Pressable())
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
        return f.string(from: Date()) + " هـ"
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
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let pair = store.calculator.nextAndPrevious(at: now)
            let next = pair.next
            let prevTime = pair.previous?.1 ?? now.addingTimeInterval(-3600)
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
                        VStack(spacing: 5) {
                            ZStack {
                                Circle()
                                    .fill(prayer == next.0 ? store.accent : Color.white.opacity(0.12))
                                    .frame(width: 46, height: 46)
                                Image(systemName: prayer.systemImage)
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundColor(prayer == next.0 ? .black : .white)
                            }
                            Text(prayer.name).zFont(11, .bold)
                                .foregroundColor(prayer == next.0 ? store.accent : .white.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity)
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
                    Text(countdownText(next.1.timeIntervalSince(now)))
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .environment(\.layoutDirection, .leftToRight)
                    Text("متبقّي على الأذان").zFont(13, .semibold)
                        .foregroundColor(.white.opacity(0.6))
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 3) {
                        ForEach(0..<28, id: \.self) { i in
                            Capsule()
                                .fill(Double(i) / 28 <= passed ? store.accent : Color.white.opacity(0.18))
                                .frame(height: i % 7 == 0 ? 16 : 10)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    Text("عدّى \(Int(passed * 100))٪ من الوقت بين الصلاتين")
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
                        store.adhkarCat = 0
                        store.go(1)
                    } label: {
                        Text("ابدأ أذكار الصباح").zFont(15, .heavy).foregroundColor(store.accent)
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(store.accent, style: StrokeStyle(lineWidth: 1.6, dash: [6, 5])))
                    }
                    .buttonStyle(Pressable())
                }
                .padding(20)
                .frame(width: 296, height: 196, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(LinearGradient(colors: [hexColor(0x0B3D2E), .black],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)))

                // قبلة منقّطة
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Mascot(color: pal.ink, eyeColor: pal.bg, size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("اتجاه القبلة").zFont(13, .heavy).foregroundColor(pal.muted)
                            Text("\(Int(bearing.rounded()))° \(compassDirectionName(bearing))")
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
                .frame(width: 296, height: 196, alignment: .topLeading)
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
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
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
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let next = store.calculator.nextAndPrevious(at: context.date).next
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
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(store.accent)
                        .environment(\.layoutDirection, .leftToRight)
                    Text("متبقّي على الأذان").zFont(11, .semibold)
                        .foregroundColor(.white.opacity(0.55))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
        }
    }

    // MARK: - Today's tasks
    func tasksCard(_ pal: Palette) -> some View {
        let today = store.calculator.times(on: Date())
        let five = today.ordered.filter { $0.prayer.isPrayer }
        let doneCount = five.filter { store.donePrayers.contains($0.prayer.rawValue) }.count
        let streakShown = max(store.streak, doneCount > 0 ? 1 : 0)
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                statTile(pal, icon: "flame.fill", color: hexColor(0xFF8A3D),
                         value: "\(streakShown)", label: "أيام متتالية")
                statTile(pal, icon: "checkmark.circle.fill", color: hexColor(0x2FD08C),
                         value: "\(doneCount)/٥", label: "صلوات مكتملة")
                statTile(pal, icon: "book.fill", color: hexColor(0x93C5FD),
                         value: "\(Int(store.adhkarProgress * 100))٪", label: "أذكار اليوم")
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
            ("circle.dotted", "السبحة", hexColor(0xE9C46A)),
            ("clock.fill", "المواقيت", hexColor(0x6EC3F5)),
            ("location.north.fill", "القبلة", hexColor(0x93C5FD)),
            ("bell.fill", "التنبيه", hexColor(0xFFB03A))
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
                        Text(item.1).zFont(13, .bold).foregroundColor(pal.ink)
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
        case 5, 6:
            store.go(3)
        default:
            store.haptic()
            store.notifPrayer.toggle()
            if store.notifPrayer {
                Notifications.requestAndReschedule(store: store)
                store.showToast("تنبيه الأذان شغال")
            } else {
                Notifications.reschedule(store: store)
                store.showToast("تنبيه الأذان مقفول")
            }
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
    private func text(_ date: Date, _ format: String, hijri: Bool = false) -> String {
        let f = DateFormatter()
        f.calendar = hijri ? hijriCal : cal
        f.locale = Locale(identifier: "ar_EG")
        f.timeZone = store.city.timeZone
        f.dateFormat = format
        return f.string(from: date)
    }

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack {
            pal.bg.ignoresSafeArea()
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
                            .font(.system(size: 16, weight: .heavy)).foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(hexColor(0xFF8A3D)))
                    }.buttonStyle(Pressable())
                    Spacer()
                    VStack(spacing: 1) {
                        Text(text(monthStart, "MMMM yyyy")).zFont(20, .heavy).foregroundColor(pal.ink)
                        Text(text(monthStart, "MMMM yyyy", hijri: true) + " هـ")
                            .zFont(13, .semibold).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Button { moveMonth(1) } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .heavy)).foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(hexColor(0xFF8A3D)))
                    }.buttonStyle(Pressable())
                }
                HStack(spacing: 6) {
                    ForEach(["السبت", "الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة"], id: \.self) { day in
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
                        Circle().fill(hexColor(0xFF8A3D)).frame(width: 52, height: 52)
                        Image(systemName: "calendar")
                            .font(.system(size: 22, weight: .bold)).foregroundColor(.white)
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
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20).padding(.top, 22)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.large])
    }

    func moveMonth(_ value: Int) {
        store.haptic()
        if let next = cal.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = next
        }
    }

    func dayCell(_ date: Date, _ pal: Palette) -> some View {
        let isToday = cal.isDateInToday(date)
        let isSelected = cal.isDate(date, inSameDayAs: selected)
        return Button {
            store.haptic(); selected = date
        } label: {
            VStack(spacing: 1) {
                Text(text(date, "d"))
                    .zFont(16, .heavy)
                    .foregroundColor(isSelected ? .white : pal.ink)
                Text(text(date, "d", hijri: true))
                    .zFont(10, .semibold)
                    .foregroundColor(isSelected ? .white.opacity(0.8) : pal.muted)
            }
            .frame(maxWidth: .infinity).frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? hexColor(0xFF8A3D) : pal.tile))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(isToday && !isSelected ? hexColor(0xFF8A3D) : Color.clear, lineWidth: 2))
        }
        .buttonStyle(Pressable())
    }
}
