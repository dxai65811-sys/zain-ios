import WidgetKit
import SwiftUI
import AppIntents

struct LamsaEntry: TimelineEntry {
    let date: Date
}

struct LamsaProvider: TimelineProvider {
    func placeholder(in context: Context) -> LamsaEntry { LamsaEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (LamsaEntry) -> Void) {
        completion(LamsaEntry(date: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<LamsaEntry>) -> Void) {
        let now = Date()
        var entries: [LamsaEntry] = []
        for minute in 0..<30 {
            if let d = Calendar.current.date(byAdding: .minute, value: minute, to: now) {
                entries.append(LamsaEntry(date: d))
            }
        }
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

struct NextQuoteIntent: AppIntent {
    static var title: LocalizedStringResource = "الآية التالية"
    func perform() async throws -> some IntentResult {
        let d = SharedStore.defaults
        let i = d.integer(forKey: LamsaKeys.quoteIndex)
        d.set(i + 1, forKey: LamsaKeys.quoteIndex)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct TasbeehIntent: AppIntent {
    static var title: LocalizedStringResource = "سبّح"
    func perform() async throws -> some IntentResult {
        let d = SharedStore.defaults
        d.set(d.integer(forKey: LamsaKeys.tasbeehCount) + 1, forKey: LamsaKeys.tasbeehCount)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// MARK: - خلفيات الويدجت
func widgetBG(_ colors: [String]) -> some View {
    ZStack {
        LinearGradient(colors: colors.map { Color(hex: $0) },
                       startPoint: .topLeading, endPoint: .bottomTrailing)
        ForEach(0..<16, id: \.self) { i in
            Circle().fill(.white.opacity(0.45)).frame(width: 1.6)
                .offset(x: CGFloat((i * 47) % 170) - 85, y: CGFloat((i * 59) % 170) - 85)
        }
    }
}

// MARK: - ساعة
struct ClockWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("\(timeText) • \(LamsaContent.hijriString(entry.date))")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(timeText).font(.system(size: 15, weight: .bold, design: .rounded))
                        Text(dayShort).font(.caption2)
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(timeText).font(.title3.bold())
                    Text(LamsaContent.hijriString(entry.date)).font(.caption2)
                }
            default:
                HStack(spacing: 14) {
                    AnalogMini(date: entry.date)
                    if family != .systemSmall {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(timeText).font(.system(size: 38, weight: .bold, design: .rounded))
                                .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                                startPoint: .top, endPoint: .bottom))
                            Text(LamsaContent.hijriString(entry.date))
                                .font(.caption).foregroundColor(Color(hex: "D8B25C"))
                            Text(dayName).font(.caption).foregroundColor(.white.opacity(0.75))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["23272F", "050607"]) }
    }
    private var timeText: String {
        let f = DateFormatter(); f.dateFormat = "h:mm"; return f.string(from: entry.date)
    }
    private var dayShort: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "EEE"
        return f.string(from: entry.date)
    }
    private var dayName: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "EEEE d MMMM"
        return f.string(from: entry.date)
    }
}

struct AnalogMini: View {
    let date: Date
    var body: some View {
        let cal = Calendar.current
        let h = Double(cal.component(.hour, from: date) % 12) + Double(cal.component(.minute, from: date)) / 60
        let m = Double(cal.component(.minute, from: date))
        let s = Double(cal.component(.second, from: date))
        ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: 1)
            ForEach(0..<12, id: \.self) { i in
                Capsule().fill(.white.opacity(i % 3 == 0 ? 0.95 : 0.4))
                    .frame(width: 2.4, height: i % 3 == 0 ? 8 : 5)
                    .offset(y: -42).rotationEffect(.degrees(Double(i) * 30))
            }
            Capsule().fill(.white).frame(width: 4.5, height: 27).offset(y: -11)
                .rotationEffect(.degrees(h * 30))
            Capsule().fill(.white).frame(width: 3, height: 39).offset(y: -16)
                .rotationEffect(.degrees(m * 6))
            Capsule().fill(Color(hex: "F5484D")).frame(width: 1.6, height: 44).offset(y: -15)
                .rotationEffect(.degrees(s * 6))
            Circle().fill(Color(hex: "F5484D")).frame(width: 6, height: 6)
        }.frame(width: 100, height: 100)
    }
}

// MARK: - صلاة
struct PrayerWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let next = LamsaContent.nextPrayer(at: entry.date)
        Group {
            switch family {
            case .accessoryInline:
                Text("\(next.name) \(LamsaContent.timeString(next.date))")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: "moon.stars.fill").font(.caption)
                        Text(LamsaContent.timeString(next.date)).font(.caption.bold())
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(next.name) \(LamsaContent.timeString(next.date))").font(.headline)
                    Text("بعد \(remaining(to: next.date)) • \(next.city)").font(.caption2)
                }
            case .systemMedium, .systemLarge:
                VStack(spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(next.name).font(.title3.bold()).foregroundColor(.white)
                            Text("بعد \(remaining(to: next.date)) • \(next.city)")
                                .font(.caption).foregroundColor(Color(hex: "7EE2B8"))
                        }
                        Spacer()
                        Text(LamsaContent.timeString(next.date))
                            .font(.system(size: 32, weight: .bold, design: .rounded)).foregroundColor(.white)
                    }
                    Divider().overlay(.white.opacity(0.2))
                    HStack {
                        ForEach(LamsaContent.todayPrayers(at: entry.date), id: \.0) { p in
                            VStack(spacing: 2) {
                                Text(p.0).font(.caption2.bold())
                                    .foregroundColor(p.0 == next.name ? Color(hex: "D8B25C") : .white.opacity(0.75))
                                Text(LamsaContent.timeString(p.1)).font(.caption2).foregroundColor(.white)
                            }.frame(maxWidth: .infinity)
                        }
                    }
                }.padding(4)
            default:
                VStack(spacing: 3) {
                    Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                    Text(next.name).font(.headline).foregroundColor(.white)
                    Text(LamsaContent.timeString(next.date))
                        .font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text("بعد \(remaining(to: next.date))").font(.caption)
                        .foregroundColor(Color(hex: "7EE2B8"))
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["0F3D2E", "04120C"]) }
    }
    private func remaining(to date: Date) -> String {
        let s = max(0, Int(date.timeIntervalSince(entry.date)))
        return "\(s / 3600):\(String(format: "%02d", (s % 3600) / 60))"
    }
}

// MARK: - آية تفاعلية + مسبحة
struct QuoteWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let idx = SharedStore.defaults.integer(forKey: LamsaKeys.quoteIndex)
        let q = LamsaContent.quote(at: idx)
        Group {
            if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 1) {
                    Text(q.0).font(.caption.bold()).lineLimit(2)
                    Text(q.1).font(.caption2)
                }
            } else if family == .accessoryInline {
                Text(q.0)
            } else {
                VStack(spacing: 7) {
                    Text(q.0).font(.system(size: family == .systemSmall ? 15 : 19,
                                           weight: .semibold, design: .serif))
                        .foregroundColor(.white).multilineTextAlignment(.center).lineLimit(4)
                    Text(q.1).font(.caption2).foregroundColor(Color(hex: "D8B25C"))
                    Button(intent: NextQuoteIntent()) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("المس للتبديل")
                        }.font(.caption2.bold()).foregroundColor(.white)
                            .padding(.horizontal, 11).padding(.vertical, 6)
                            .background(Capsule().fill(.white.opacity(0.14)))
                    }.buttonStyle(.plain)
                }.padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["3B2F12", "100B02"]) }
    }
}

struct TasbeehWidgetView: View {
    var entry: LamsaEntry
    var body: some View {
        let count = SharedStore.defaults.integer(forKey: LamsaKeys.tasbeehCount)
        VStack(spacing: 7) {
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { _ in
                    Circle().fill(LinearGradient(colors: [Color(hex: "F3D27A"), Color(hex: "B8860B")],
                                                 startPoint: .top, endPoint: .bottom))
                        .frame(width: 12, height: 12)
                }
            }
            Text("سبحان الله").font(.headline).foregroundColor(.white)
            Text("\(count)").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(.white)
            Button(intent: TasbeehIntent()) {
                Text("سبّح").font(.caption.bold()).foregroundColor(.black)
                    .padding(.horizontal, 18).padding(.vertical, 7)
                    .background(Capsule().fill(Color(hex: "F3D27A")))
            }.buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { widgetBG(["3A2C12", "0D0903"]) }
    }
}

// MARK: - شحن + تقويم + هجري
struct BatteryWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let level = SharedStore.defaults.object(forKey: LamsaKeys.batteryLevel) as? Double ?? 0.82
        Group {
            if family == .accessoryCircular {
                Gauge(value: level) { Image(systemName: "bolt.fill") }
                    .gaugeStyle(.accessoryCircular)
            } else if family == .accessoryInline {
                Text("الشحن \(Int(level * 100))٪")
            } else {
                ZStack {
                    Circle().stroke(.white.opacity(0.14), lineWidth: 11)
                    Circle().trim(from: 0, to: level)
                        .stroke(Color(hex: "34D399"), style: StrokeStyle(lineWidth: 11, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 1) {
                        Image(systemName: "bolt.fill").foregroundColor(Color(hex: "34D399"))
                        Text("\(Int(level * 100))٪")
                            .font(.system(size: 26, weight: .bold, design: .rounded)).foregroundColor(.white)
                        Text("الشحن").font(.caption2).foregroundColor(.white.opacity(0.7))
                    }
                }.frame(width: 112, height: 112)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["23272F", "050607"]) }
    }
}

struct CalendarWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        Group {
            if family == .accessoryRectangular || family == .accessoryInline {
                Text(LamsaContent.hijriString(entry.date))
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                    Text(LamsaContent.hijriString(entry.date))
                        .font(.system(size: family == .systemSmall ? 16 : 21, weight: .bold, design: .serif))
                        .foregroundColor(.white).multilineTextAlignment(.center)
                    Text(gregorian).font(.caption).foregroundColor(.white.opacity(0.75))
                    if family == .systemLarge || family == .systemMedium {
                        monthGrid
                    }
                }.padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["123B2A", "04120C"]) }
    }
    private var gregorian: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "EEEE d MMMM yyyy"
        return f.string(from: entry.date)
    }
    private var monthGrid: some View {
        let cal = Calendar.current
        let days = cal.range(of: .day, in: .month, for: entry.date)?.count ?? 30
        let today = cal.component(.day, from: entry.date)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
            ForEach(1...days, id: \.self) { d in
                Text("\(d)").font(.system(size: 9, weight: d == today ? .bold : .regular))
                    .foregroundColor(d == today ? .white : .white.opacity(0.6))
                    .frame(width: 17, height: 17)
                    .background(Circle().fill(d == today ? Color(hex: "2E7CF6") : .clear))
            }
        }
    }
}

// MARK: - صورة وعدّاد ومخصص
struct PhotoCountdownWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let title = SharedStore.defaults.string(forKey: LamsaKeys.countdownTitle) ?? "رمضان"
        let date = SharedStore.defaults.object(forKey: LamsaKeys.countdownDate) as? Date
            ?? Calendar.current.date(byAdding: .day, value: 60, to: entry.date)!
        let days = max(0, Calendar.current.dateComponents([.day], from: entry.date, to: date).day ?? 0)
        Group {
            if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(days) يوم").font(.headline)
                    Text("على \(title)").font(.caption2)
                }
            } else if family == .accessoryInline {
                Text("\(days) يوم على \(title)")
            } else {
                ZStack {
                    if let data = SharedStore.defaults.data(forKey: LamsaKeys.photoData),
                       let ui = UIImage(data: data) {
                        Image(uiImage: ui).resizable().scaledToFill()
                        Color.black.opacity(0.35)
                    }
                    VStack(spacing: 2) {
                        Text("\(days)").font(.system(size: 46, weight: .bold, design: .rounded))
                            .foregroundColor(.white).shadow(radius: 6)
                        Text("يوم على \(title)").font(.caption.bold())
                            .foregroundColor(Color(hex: "7EE2B8")).shadow(radius: 4)
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["0F766E", "04211E"]) }
    }
}

struct CustomWidgetView: View {
    var entry: LamsaEntry
    var body: some View {
        let text = SharedStore.defaults.string(forKey: LamsaKeys.customText) ?? "﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾"
        let color = SharedStore.defaults.string(forKey: LamsaKeys.customColor) ?? "FFFFFF"
        let bg = SharedStore.defaults.string(forKey: LamsaKeys.customBG) ?? "1D4ED8"
        VStack(spacing: 6) {
            Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
            Text(text).font(.system(size: 18, weight: .semibold, design: .serif))
                .foregroundColor(Color(hex: color)).multilineTextAlignment(.center).lineLimit(4)
        }
        .padding(8).frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { widgetBG([bg, "05070F"]) }
    }
}

// MARK: - تعريفات الويدجت
struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaClock", provider: LamsaProvider()) { ClockWidgetView(entry: $0) }
            .configurationDisplayName("ساعة لمسة")
            .description("ساعة تناظرية ورقمية مع التاريخ الهجري")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct PrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaPrayer", provider: LamsaProvider()) { PrayerWidgetView(entry: $0) }
            .configurationDisplayName("صلاة لمسة")
            .description("الصلاة القادمة ومواقيت اليوم")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct QuoteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaQuote", provider: LamsaProvider()) { QuoteWidgetView(entry: $0) }
            .configurationDisplayName("آية اليوم")
            .description("آيات وأحاديث وأذكار، المس للتبديل")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular])
    }
}
struct BatteryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaBattery", provider: LamsaProvider()) { BatteryWidgetView(entry: $0) }
            .configurationDisplayName("شحن لمسة")
            .description("نسبة شحن البطارية (تتحدث عند فتح التطبيق)")
            .supportedFamilies([.systemSmall, .accessoryInline, .accessoryCircular])
    }
}
struct CalendarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaCalendar", provider: LamsaProvider()) { CalendarWidgetView(entry: $0) }
            .configurationDisplayName("هجري لمسة")
            .description("التاريخ الهجري والتقويم")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryRectangular])
    }
}
struct TasbeehWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaTasbeeh", provider: LamsaProvider()) { TasbeehWidgetView(entry: $0) }
            .configurationDisplayName("مسبحة لمسة")
            .description("مسبحة تفاعلية باللمس")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
struct PhotoCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaPhotoCountdown", provider: LamsaProvider()) { PhotoCountdownWidgetView(entry: $0) }
            .configurationDisplayName("عدّاد لمسة")
            .description("صورتك وعدّاد تنازلي لمناسبتك")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryRectangular])
    }
}
struct CustomWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LamsaCustom", provider: LamsaProvider()) { CustomWidgetView(entry: $0) }
            .configurationDisplayName("ويدجتي المخصص")
            .description("النص الذي صممته في صانع الويدجت")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct LamsaWidgetBundle: WidgetBundle {
    var body: some Widget {
        ClockWidget()
        PrayerWidget()
        QuoteWidget()
        BatteryWidget()
        CalendarWidget()
        TasbeehWidget()
        PhotoCountdownWidget()
        CustomWidget()
    }
}
