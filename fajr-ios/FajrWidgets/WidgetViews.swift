import SwiftUI
import WidgetKit
import AppIntents

// Fajr widget faces — dawn identity from the approved preview:
// deep navy + sunrise orange/gold in dark, cream + deep green/gold
// in light (matching the user's two app icons), solid or glass.

enum WTheme {
    static let navy = Color(red: 0.07, green: 0.10, blue: 0.28)
    static let navyDeep = Color(red: 0.04, green: 0.06, blue: 0.20)
    static let orange = Color(red: 0.95, green: 0.55, blue: 0.24)
    static let gold = Color(red: 0.91, green: 0.64, blue: 0.23)
    static let cream = Color(red: 0.98, green: 0.95, blue: 0.89)
    static let green = Color(red: 0.00, green: 0.30, blue: 0.22)
    static let teal = Color(red: 0.05, green: 0.54, blue: 0.43)
    static let violet = Color(red: 0.43, green: 0.29, blue: 0.78)
    static let rose = Color(red: 0.91, green: 0.33, blue: 0.50)

    static func accent(_ kind: FajrWidgetKind) -> Color {
        switch kind {
        case .times, .next, .sun: return orange
        case .noor, .ramadan: return gold
        case .ayah, .ward: return teal
        case .dua, .salawat: return rose
        case .tasbeeh, .adhkar: return violet
        case .qibla, .hijri: return green
        case .tracking: return teal
        case .mountain: return Color(red: 0.08, green: 0.42, blue: 0.45)
        }
    }

    @ViewBuilder
    static func background(glass: Bool, scheme: ColorScheme,
                           kind: FajrWidgetKind) -> some View {
        if scheme == .dark {
            LinearGradient(
                colors: glass
                    ? [navy.opacity(0.72), navyDeep.opacity(0.82), accent(kind).opacity(0.35)]
                    : [navy, navyDeep, accent(kind).opacity(0.45)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            LinearGradient(
                colors: glass
                    ? [cream.opacity(0.78), Color.white.opacity(0.72), accent(kind).opacity(0.22)]
                    : [cream, Color.white, accent(kind).opacity(0.20)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

struct FajrWidgetView: View {
    var entry: FajrEntry
    var kind: FajrWidgetKind
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    private var s: FajrSnapshot { entry.snapshot }
    private var accent: Color { WTheme.accent(kind) }
    private var primaryText: Color { scheme == .dark ? .white : WTheme.navyDeep }
    private var secondaryText: Color {
        scheme == .dark ? Color.white.opacity(0.72) : Color.black.opacity(0.55)
    }
    private var isAccessory: Bool {
        family == .accessoryCircular || family == .accessoryRectangular
            || family == .accessoryInline
    }

    var body: some View {
        Group {
            if family == .accessoryInline {
                inlineView
            } else if family == .accessoryCircular {
                circularView
            } else if family == .accessoryRectangular {
                rectangularView
            } else if kind == .mountain {
                mountainView
            } else {
                homeView
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .widgetURL(kind.deepLink)
        .containerBackground(for: .widget) {
            if isAccessory {
                Color.clear
            } else if kind == .mountain {
                scheme == .dark
                    ? Color(red: 0.05, green: 0.08, blue: 0.10) : Color.white
            } else {
                WTheme.background(glass: s.glass, scheme: scheme, kind: kind)
            }
        }
    }

    // MARK: Home screen / StandBy / iPad

    private var homeView: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 9) {
            header
            content
            Spacer(minLength: 0)
            if family != .systemSmall && s.showHijri {
                Text(s.hijriString)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(family == .systemSmall ? 13 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: headerIcon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(accent)
            Text(kind.displayName)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(primaryText)
                .lineLimit(1)
            Spacer()
            if kind == .times || kind == .next || kind == .qibla || kind == .sun {
                Text(s.cityName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(secondaryText)
                    .lineLimit(1)
            }
        }
    }

    private var headerIcon: String {
        switch kind {
        case .times: return "clock.fill"
        case .next: return "sunrise.fill"
        case .noor: return "sparkles"
        case .ayah: return "book.fill"
        case .dua: return "hands.sparkles.fill"
        case .tasbeeh: return "circle.dotted"
        case .qibla: return "location.north.line.fill"
        case .adhkar: return "sun.max.fill"
        case .ward: return "bookmark.fill"
        case .hijri: return "moon.stars.fill"
        case .salawat: return "heart.fill"
        case .tracking: return "checkmark.circle.fill"
        case .sun: return "sun.max.fill"
        case .ramadan: return "moon.fill"
        case .mountain: return "mountain.2.fill"
        }
    }

    private var content: some View {
        switch kind {
        case .times: AnyView(timesContent)
        case .next: AnyView(nextContent)
        case .noor: AnyView(noorContent)
        case .ayah: AnyView(ayahContent)
        case .dua: AnyView(duaContent)
        case .tasbeeh: AnyView(tasbeehContent)
        case .qibla: AnyView(qiblaContent)
        case .adhkar: AnyView(adhkarContent)
        case .ward: AnyView(wardContent)
        case .hijri: AnyView(hijriContent)
        case .salawat: AnyView(salawatContent)
        case .tracking: AnyView(trackingContent)
        case .sun: AnyView(sunContent)
        case .ramadan: AnyView(ramadanContent)
        case .mountain: AnyView(mountainView)
        }
    }

    private var prayerRows: [(Prayer, Date)] {
        s.times.ordered.filter { $0.prayer.isPrayer || $0.prayer == .sunrise }
    }

    private func prayerRow(_ prayer: Prayer, _ time: Date) -> some View {
        let isNext = prayer == s.nextPrayer
        let small = family == .systemSmall
        return HStack(spacing: 8) {
            Image(systemName: prayer.systemImage)
                .font(.system(size: 12))
                .foregroundColor(isNext ? accent : secondaryText)
                .frame(width: 18)
            Text(prayer.name)
                .font(.system(size: small ? 13 : 15, weight: isNext ? .bold : .medium))
                .foregroundColor(primaryText)
            Spacer()
            Text(s.timeString(time))
                .font(.system(size: small ? 13 : 15, weight: .semibold, design: .rounded))
                .foregroundColor(isNext ? accent : primaryText)
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 9)
            .fill(isNext ? accent.opacity(scheme == .dark ? 0.28 : 0.16) : Color.clear))
    }

    private var timesContent: some View {
        VStack(spacing: family == .systemSmall ? 4 : 6) {
            ForEach(0..<min(prayerRows.count, family == .systemSmall ? 3 : 6),
                    id: \.self) { i in
                prayerRow(prayerRows[i].0, prayerRows[i].1)
            }
            if family == .systemLarge || family == .systemExtraLarge {
                countdownLine
            }
        }
    }

    private var countdownLine: some View {
        HStack(spacing: 6) {
            Image(systemName: "timer").foregroundColor(accent)
            if s.showCountdown {
                Text("باقي على \(s.nextPrayer.name)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(secondaryText)
                Text(timerInterval: entry.date...max(s.nextTime, entry.date),
                     countsDown: true)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(primaryText)
            } else {
                Text("\(s.nextPrayer.name) \(s.timeString(s.nextTime))")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(primaryText)
            }
        }
    }

    private var nextContent: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle().stroke(accent.opacity(0.25), lineWidth: 7)
                    Circle().trim(from: 0, to: s.nextProgress)
                        .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: s.nextPrayer.systemImage)
                        .font(.system(size: 20)).foregroundColor(accent)
                }
                .frame(width: family == .systemSmall ? 62 : 78,
                       height: family == .systemSmall ? 62 : 78)
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.nextPrayer.name)
                        .font(.system(size: family == .systemSmall ? 24 : 30, weight: .bold))
                        .foregroundColor(primaryText)
                    Text(s.timeString(s.nextTime))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(accent)
                }
            }
            countdownLine
            if family == .systemLarge || family == .systemExtraLarge {
                timesContent
            }
        }
    }

    private var noorContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                miniStat(icon: "sunrise.fill", title: s.nextPrayer.name,
                         value: s.timeString(s.nextTime))
                miniStat(icon: "heart.fill", title: "الصلاة على النبي ﷺ",
                         value: "\(s.salawatCount)/\(s.salawatGoal)")
            }
            if family != .systemSmall {
                HStack(spacing: 10) {
                    miniStat(icon: "sun.max.fill", title: "الأذكار",
                             value: "\(s.adhkarDone)/\(s.adhkarTotal)")
                    miniStat(icon: "checkmark.circle.fill", title: "صلوات اليوم",
                             value: "\(s.prayedSet.count)/5")
                }
                Text(s.ayahOfDay.0)
                    .font(.system(size: 14, design: .serif))
                    .foregroundColor(primaryText)
                    .lineLimit(family == .systemLarge || family == .systemExtraLarge ? 4 : 2)
            }
        }
    }

    private func miniStat(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: icon).font(.system(size: 14)).foregroundColor(accent)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(primaryText).lineLimit(1)
            Text(title)
                .font(.system(size: 11)).foregroundColor(secondaryText).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 13)
            .fill((scheme == .dark ? Color.white : Color.black).opacity(0.08)))
    }

    private var ayahContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(s.ayahOfDay.0)
                .font(.system(size: family == .systemSmall ? 16 : 20, design: .serif))
                .foregroundColor(primaryText)
                .lineSpacing(5)
                .lineLimit(family == .systemSmall ? 4 : 7)
            Text(s.ayahOfDay.1)
                .font(.system(size: 12, weight: .semibold)).foregroundColor(accent)
        }
    }

    private var duaContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(s.duaOfDay.0)
                .font(.system(size: 14, weight: .bold)).foregroundColor(accent)
            Text(s.duaOfDay.1)
                .font(.system(size: family == .systemSmall ? 15 : 18, design: .serif))
                .foregroundColor(primaryText)
                .lineSpacing(5)
                .lineLimit(family == .systemSmall ? 4 : 7)
        }
    }

    private var tasbeehContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(s.tasbeehPhrase)
                .font(.system(size: family == .systemSmall ? 17 : 21,
                              weight: .bold, design: .serif))
                .foregroundColor(primaryText).lineLimit(1)
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle().stroke(accent.opacity(0.25), lineWidth: 7)
                    Circle().trim(from: 0,
                                  to: Double(s.tasbeehWidgetCount) / Double(max(s.tasbeehTarget, 1)))
                        .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(s.tasbeehWidgetCount)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(primaryText)
                }
                .frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 6) {
                    Text("من \(s.tasbeehTarget) • المجموع \(s.tasbeehTotal)")
                        .font(.system(size: 12)).foregroundColor(secondaryText)
                    Button(intent: FajrTasbeehIntent()) {
                        Label("سبّح", systemImage: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(Capsule().fill(accent))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var qiblaContent: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().stroke(secondaryText.opacity(0.35), lineWidth: 2)
                Text("ش").font(.system(size: 11, weight: .bold))
                    .foregroundColor(secondaryText)
                    .offset(y: -30)
                Image(systemName: "location.north.fill")
                    .font(.system(size: 30)).foregroundColor(accent)
                    .rotationEffect(.degrees(s.qiblaBearing))
            }
            .frame(width: 76, height: 76)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(Int(s.qiblaBearing.rounded()))°")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(primaryText)
                Text("من الشمال الحقيقي")
                    .font(.system(size: 12)).foregroundColor(secondaryText)
                Text(s.cityName)
                    .font(.system(size: 13, weight: .semibold)).foregroundColor(accent)
            }
        }
    }

    private var adhkarContent: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().stroke(accent.opacity(0.25), lineWidth: 7)
                    Circle().trim(from: 0,
                                  to: Double(s.adhkarDone) / Double(max(s.adhkarTotal, 1)))
                        .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(s.adhkarDone)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(primaryText)
                }
                .frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 5) {
                    Text("أنجزت \(s.adhkarDone) من \(s.adhkarTotal)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(primaryText)
                    Button(intent: FajrAdhkarIntent()) {
                        Label("أتممت ذِكرًا", systemImage: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 13).padding(.vertical, 7)
                            .background(Capsule().fill(accent))
                    }
                    .buttonStyle(.plain)
                }
            }
            if family != .systemSmall {
                ProgressView(value: Double(s.adhkarDone),
                             total: Double(max(s.adhkarTotal, 1)))
                    .tint(accent)
            }
        }
    }

    private var wardContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "book.fill")
                    .font(.system(size: 26)).foregroundColor(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("أكمل القراءة")
                        .font(.system(size: 16, weight: .bold)).foregroundColor(primaryText)
                    Text("سورة \(s.bookmarkSurah) • الآية \(s.bookmarkAyah)")
                        .font(.system(size: 13)).foregroundColor(secondaryText)
                }
            }
            if family != .systemSmall {
                Text("ورد اليوم: \(s.wardDone)")
                    .font(.system(size: 14, weight: .semibold)).foregroundColor(primaryText)
                Text(s.ayahOfDay.0)
                    .font(.system(size: 14, design: .serif))
                    .foregroundColor(primaryText).lineLimit(3)
            }
        }
    }

    private var hijriContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(s.hijriDay)")
                .font(.system(size: family == .systemSmall ? 44 : 56,
                              weight: .bold, design: .rounded))
                .foregroundColor(accent)
            Text(s.hijriString)
                .font(.system(size: 15, weight: .semibold)).foregroundColor(primaryText)
            if family != .systemSmall {
                Text(s.isRamadan ? "رمضان مبارك 🌙"
                     : "باقي على رمضان \(s.daysToRamadan) يوم")
                    .font(.system(size: 13)).foregroundColor(secondaryText)
            }
        }
    }

    private var salawatContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(s.salawatText)
                .font(.system(size: family == .systemSmall ? 15 : 18,
                              weight: .semibold, design: .serif))
                .foregroundColor(primaryText).lineLimit(2)
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(s.salawatCount)")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(primaryText)
                    Text("من هدف \(s.salawatGoal) اليوم")
                        .font(.system(size: 12)).foregroundColor(secondaryText)
                }
                Spacer()
                Button(intent: FajrSalawatIntent()) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 18)).foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(accent))
                }
                .buttonStyle(.plain)
            }
            ProgressView(value: Double(min(s.salawatCount, s.salawatGoal)),
                         total: Double(max(s.salawatGoal, 1)))
                .tint(accent)
        }
    }

    private var trackingContent: some View {
        VStack(spacing: 6) {
            ForEach(Array([Prayer.fajr, .dhuhr, .asr, .maghrib, .isha].enumerated()),
                    id: \.offset) { _, prayer in
                let done = s.prayedSet.contains(prayer.rawValue)
                HStack(spacing: 8) {
                    Text(prayer.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(primaryText)
                    Text(s.timeString(s.times.time(for: prayer)))
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(secondaryText)
                    Spacer()
                    Button(intent: FajrPrayerToggleIntent(
                        prayer: FajrPrayerChoice(rawValue: prayer.rawValue) ?? .fajr)) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22))
                            .foregroundColor(done ? accent : secondaryText)
                    }
                    .buttonStyle(.plain)
                }
            }
            if family == .systemLarge || family == .systemExtraLarge {
                Text("صليت \(s.prayedSet.count) من ٥ اليوم")
                    .font(.system(size: 13, weight: .semibold)).foregroundColor(accent)
            }
        }
    }

    private var sunContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: geo.size.height))
                        path.addQuadCurve(
                            to: CGPoint(x: geo.size.width, y: geo.size.height),
                            control: CGPoint(x: geo.size.width / 2, y: -geo.size.height * 0.4))
                    }
                    .stroke(accent.opacity(0.35),
                            style: StrokeStyle(lineWidth: 3, dash: [5, 5]))
                    let x = geo.size.width * CGFloat(s.sunFraction)
                    let y = geo.size.height
                        * (1 - CGFloat(4 * s.sunFraction * (1 - s.sunFraction)) * 0.85)
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 24)).foregroundColor(accent)
                        .position(x: min(max(x, 14), geo.size.width - 14),
                                  y: min(max(y, 14), geo.size.height - 6))
                }
            }
            .frame(height: family == .systemSmall ? 54 : 74)
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("الشروق").font(.system(size: 11)).foregroundColor(secondaryText)
                    Text(s.timeString(s.times.time(for: .sunrise)))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(primaryText)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("المغرب").font(.system(size: 11)).foregroundColor(secondaryText)
                    Text(s.timeString(s.times.time(for: .maghrib)))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(primaryText)
                }
            }
        }
    }

    private var ramadanContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            if s.isRamadan {
                Text("رمضان مبارك 🌙")
                    .font(.system(size: 22, weight: .bold)).foregroundColor(primaryText)
                Text("اليوم \(s.hijriDay) رمضان")
                    .font(.system(size: 14, weight: .semibold)).foregroundColor(accent)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(s.daysToRamadan)")
                        .font(.system(size: family == .systemSmall ? 40 : 52,
                                      weight: .bold, design: .rounded))
                        .foregroundColor(accent)
                    Text("يوم على رمضان")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(primaryText)
                }
            }
            if family != .systemSmall {
                HStack(spacing: 10) {
                    miniStat(icon: "sunrise.fill", title: "الإمساك (الفجر)",
                             value: s.timeString(s.times.time(for: .fajr)))
                    miniStat(icon: "sunset.fill", title: "الإفطار (المغرب)",
                             value: s.timeString(s.times.time(for: .maghrib)))
                }
            }
        }
    }


    private var mountainView: some View {
        let parts = mountainTimeParts(s.timeString(s.nextTime))
        return MountainWidgetFace(
            timeText: parts.0, periodText: parts.1,
            dateText: mountainDateText,
            prayerName: s.nextPrayer.name,
            remainingPrayers: max(0, 5 - s.prayedSet.count),
            dark: scheme == .dark)
    }

    private func mountainTimeParts(_ text: String) -> (String, String) {
        let pieces = text.split(separator: " ").map(String.init)
        guard pieces.count > 1 else { return (text, "") }
        return (pieces[0], pieces.dropFirst().joined(separator: " "))
    }

    private var mountainDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.timeZone = s.timeZone
        formatter.dateFormat = "d MMMM EEEE"
        return formatter.string(from: entry.date)
    }

    // MARK: Lock screen

    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Image(systemName: headerIcon).font(.system(size: 15))
                Text(circularValue)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(circularLabel)
                    .font(.system(size: 9)).lineLimit(1)
            }
        }
    }
    private var circularValue: String {
        switch kind {
        case .next: return s.timeString(s.nextTime)
        case .tasbeeh: return "\(s.tasbeehWidgetCount)"
        case .salawat: return "\(s.salawatCount)"
        case .adhkar: return "\(s.adhkarDone)/\(s.adhkarTotal)"
        case .qibla: return "\(Int(s.qiblaBearing.rounded()))°"
        case .hijri: return "\(s.hijriDay)"
        case .ramadan: return s.isRamadan ? "\(s.hijriDay)" : "\(s.daysToRamadan)"
        case .sun: return s.timeString(s.times.time(for: .maghrib))
        case .ward: return "\(s.bookmarkSurah)"
        case .mountain: return s.timeString(s.nextTime)
        default: return s.timeString(s.nextTime)
        }
    }
    private var circularLabel: String {
        switch kind {
        case .next: return s.nextPrayer.name
        case .tasbeeh: return "سبحة"
        case .salawat: return "صلاة"
        case .adhkar: return "أذكار"
        case .qibla: return "قبلة"
        case .hijri: return "هجري"
        case .ramadan: return "رمضان"
        case .sun: return "مغرب"
        case .ward: return "سورة"
        case .mountain: return s.nextPrayer.name
        default: return s.nextPrayer.name
        }
    }

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: headerIcon).font(.system(size: 12, weight: .bold))
                Text(kind.displayName).font(.system(size: 13, weight: .bold))
            }
            Text(rectangularLine)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(2)
            if kind == .next || kind == .times || kind == .noor {
                if s.showCountdown {
                    Text(timerInterval: entry.date...max(s.nextTime, entry.date),
                         countsDown: true)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    private var rectangularLine: String {
        switch kind {
        case .times, .next, .noor:
            return "\(s.nextPrayer.name) \(s.timeString(s.nextTime)) • \(s.cityName)"
        case .ayah: return s.ayahOfDay.0
        case .dua: return s.duaOfDay.1
        case .tasbeeh: return "\(s.tasbeehPhrase) \(s.tasbeehWidgetCount)/\(s.tasbeehTarget)"
        case .qibla: return "القبلة \(Int(s.qiblaBearing.rounded()))° من الشمال"
        case .adhkar: return "أنجزت \(s.adhkarDone) من \(s.adhkarTotal) أذكار"
        case .ward: return "سورة \(s.bookmarkSurah) • الآية \(s.bookmarkAyah)"
        case .hijri: return s.hijriString
        case .salawat: return "\(s.salawatCount) من \(s.salawatGoal) اليوم"
        case .tracking: return "صليت \(s.prayedSet.count) من ٥ اليوم"
        case .sun:
            return "شروق \(s.timeString(s.times.time(for: .sunrise))) • مغرب \(s.timeString(s.times.time(for: .maghrib)))"
        case .ramadan:
            return s.isRamadan ? "اليوم \(s.hijriDay) رمضان"
                : "باقي \(s.daysToRamadan) يوم على رمضان"
        case .mountain:
            return "\(s.nextPrayer.name) \(s.timeString(s.nextTime)) • \(s.cityName)"
        }
    }

    private var inlineView: some View {
        Label(rectangularLine, systemImage: headerIcon)
    }
}
