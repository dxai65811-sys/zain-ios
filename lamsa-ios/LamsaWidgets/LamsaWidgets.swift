import WidgetKit
import SwiftUI
import AppIntents

enum WidgetColorOption: String, AppEnum {
    case charcoal, blackGold, emerald, navy, burgundy, purple, white
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "لون الويدجت"
    static var caseDisplayRepresentations: [WidgetColorOption: DisplayRepresentation] = [
        .charcoal: "فحمي موحد", .blackGold: "أسود وذهبي", .emerald: "زمردي",
        .navy: "كحلي", .burgundy: "عنابي", .purple: "بنفسجي", .white: "أبيض"
    ]
    var colors: [String] {
        switch self {
        case .charcoal: return ["23272F", "0B0D10"]
        case .blackGold: return ["3A2C12", "0D0903"]
        case .emerald: return ["0F3D2E", "04120C"]
        case .navy: return ["1D3557", "050B18"]
        case .burgundy: return ["581C2C", "160409"]
        case .purple: return ["3B1470", "0D0618"]
        case .white: return ["F2F4F7", "C9D1DB"]
        }
    }
}
struct LamsaColorIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "لون الويدجت"
    static var description = IntentDescription("اختر لون الويدجت عند الإضافة أو بالضغط المطول ثم تحرير الويدجت")
    @Parameter(title: "اللون", default: .charcoal)
    var color: WidgetColorOption
}
private struct LamsaWidgetColorKey: EnvironmentKey {
    static let defaultValue: WidgetColorOption = .charcoal
}
extension EnvironmentValues {
    var lamsaWidgetColor: WidgetColorOption {
        get { self[LamsaWidgetColorKey.self] }
        set { self[LamsaWidgetColorKey.self] = newValue }
    }
}
struct LamsaEntry: TimelineEntry {
    let date: Date
    var color: WidgetColorOption = .charcoal
}

/// مزود بفاصل تحديث مناسب لكل ويدجت (لا حرق لميزانية WidgetKit).
struct LamsaProvider: AppIntentTimelineProvider {
    var intervalMinutes: Int = 60
    var entryCount: Int = 6
    func placeholder(in context: Context) -> LamsaEntry { LamsaEntry(date: Date()) }
    func snapshot(for configuration: LamsaColorIntent, in context: Context) async -> LamsaEntry {
        LamsaEntry(date: Date(), color: configuration.color)
    }
    func timeline(for configuration: LamsaColorIntent, in context: Context) async -> Timeline<LamsaEntry> {
        let now = Date()
        // محاذاة لأقرب حد دقيقة حتى تتغير الساعة في وقتها
        let cal = Calendar.current
        var start = now
        if intervalMinutes == 1 {
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: now)
            start = cal.date(byAdding: .minute, value: 1, to: cal.date(from: comps) ?? now) ?? now
        }
        var entries = [LamsaEntry(date: now, color: configuration.color)]
        for i in 0..<entryCount {
            if let d = cal.date(byAdding: .minute, value: i * intervalMinutes, to: start) {
                entries.append(LamsaEntry(date: d, color: configuration.color))
            }
        }
        let next = cal.date(byAdding: .minute, value: entryCount * intervalMinutes, to: start) ?? now
        return Timeline(entries: entries, policy: .after(next))
    }
}

struct NextQuoteIntent: AppIntent {
    static var title: LocalizedStringResource = "الآية التالية"
    func perform() async throws -> some IntentResult {
        let d = SharedStore.defaults
        d.set(d.integer(forKey: LamsaKeys.quoteIndex) + 1, forKey: LamsaKeys.quoteIndex)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaQuote")
        return .result()
    }
}

struct TasbeehIntent: AppIntent {
    static var title: LocalizedStringResource = "سبّح"
    func perform() async throws -> some IntentResult {
        let d = SharedStore.defaults
        var count = d.integer(forKey: LamsaKeys.tasbeehCount) + 1
        if count >= 33 {
            count = 0
            d.set(d.integer(forKey: LamsaKeys.tasbeehDhikr) + 1, forKey: LamsaKeys.tasbeehDhikr)
        }
        d.set(count, forKey: LamsaKeys.tasbeehCount)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaTasbeeh")
        return .result()
    }
}

struct TasbeehResetIntent: AppIntent {
    static var title: LocalizedStringResource = "تصفير المسبحة"
    func perform() async throws -> some IntentResult {
        let d = SharedStore.defaults
        d.set(0, forKey: LamsaKeys.tasbeehCount)
        d.set(0, forKey: LamsaKeys.tasbeehDhikr)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaTasbeeh")
        return .result()
    }
}

struct TasbeehNextDhikrIntent: AppIntent {
    static var title: LocalizedStringResource = "الذكر التالي"
    func perform() async throws -> some IntentResult {
        let d = SharedStore.defaults
        d.set(0, forKey: LamsaKeys.tasbeehCount)
        d.set(d.integer(forKey: LamsaKeys.tasbeehDhikr) + 1, forKey: LamsaKeys.tasbeehDhikr)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaTasbeeh")
        return .result()
    }
}

// MARK: - خلفية موحدة لكل الويدجت، لونها من إعدادات الإضافة
struct UnifiedWidgetBG: View {
    @Environment(\.lamsaWidgetColor) var color
    var body: some View {
        LinearGradient(colors: color.colors.map { Color(hex: $0) },
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
func themedBG() -> some View { UnifiedWidgetBG() }
func widgetBG(_ colors: [String]) -> some View { UnifiedWidgetBG() }

private func remainingText(from: Date, to date: Date) -> String {
    let s = max(0, Int(date.timeIntervalSince(from)))
    return "\(s / 3600):\(String(format: "%02d", (s % 3600) / 60))"
}

// MARK: - ساعة تناظرية (بلا عقرب ثوانٍ: الويدجت يتحدث كل دقيقة)
struct AnalogMini: View {
    let date: Date
    var gold: Bool = false
    var body: some View {
        let cal = Calendar.current
        let h = Double(cal.component(.hour, from: date) % 12) + Double(cal.component(.minute, from: date)) / 60
        let m = Double(cal.component(.minute, from: date))
        let hand = gold ? Color(hex: "F3D27A") : Color.white
        ZStack {
            Circle().stroke(hand.opacity(0.25), lineWidth: 1)
            ForEach(0..<12, id: \.self) { i in
                Capsule().fill(hand.opacity(i % 3 == 0 ? 0.95 : 0.4))
                    .frame(width: 2.4, height: i % 3 == 0 ? 8 : 5)
                    .offset(y: -42).rotationEffect(.degrees(Double(i) * 30))
            }
            Capsule().fill(hand).frame(width: 4.5, height: 27).offset(y: -11)
                .rotationEffect(.degrees(h * 30))
            Capsule().fill(hand).frame(width: 3, height: 39).offset(y: -16)
                .rotationEffect(.degrees(m * 6))
            Circle().fill(Color(hex: "F5484D")).frame(width: 6, height: 6)
        }.frame(width: 100, height: 100)
    }
}

struct ClockWidgetView: View {
    var entry: LamsaEntry
    var gold: Bool = false
    @Environment(\.widgetFamily) var family
    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("\(LamsaFmt.clock.string(from: entry.date)) • \(LamsaContent.hijriString(entry.date))")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(LamsaFmt.clock.string(from: entry.date))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        Text(LamsaFmt.dayShort.string(from: entry.date)).font(.caption2)
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(LamsaFmt.clock.string(from: entry.date)).font(.title3.bold())
                    Text(LamsaContent.hijriString(entry.date)).font(.caption2)
                }
            default:
                HStack(spacing: 14) {
                    AnalogMini(date: entry.date, gold: gold)
                    if family != .systemSmall {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(LamsaFmt.clock.string(from: entry.date))
                                .font(.system(size: 38, weight: .bold, design: .rounded))
                                .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                                startPoint: .top, endPoint: .bottom))
                            Text(LamsaContent.hijriString(entry.date))
                                .font(.caption).foregroundColor(Color(hex: "D8B25C"))
                            Text(LamsaFmt.fullDate.string(from: entry.date))
                                .font(.caption).foregroundColor(.white.opacity(0.75))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) {
            if gold { widgetBG(["3A2C12", "0D0903"]) } else { themedBG() }
        }
    }
}

struct DigitalWidgetView: View {
    var entry: LamsaEntry
    var silver: Bool = false
    @Environment(\.widgetFamily) var family
    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("\(LamsaFmt.clock.string(from: entry.date)) • \(LamsaContent.hijriString(entry.date))")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    Text(LamsaFmt.clock.string(from: entry.date))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(LamsaFmt.clock.string(from: entry.date)).font(.title2.bold())
                    Text(LamsaFmt.fullDate.string(from: entry.date)).font(.caption2)
                }
            default:
                if SharedStore.defaults.integer(forKey: "lamsa.style.رقمي") % 3 == 2, family == .systemSmall {
                    // ستايل رقمي عمودي مفعّل من المعرض
                    let parts = LamsaFmt.clock.string(from: entry.date).split(separator: ":")
                    VStack(spacing: -8) {
                        Text(parts.first.map(String.init) ?? "")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "8A94A3")],
                                                            startPoint: .top, endPoint: .bottom))
                        Text(parts.last.map(String.init) ?? "")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "8A94A3")],
                                                            startPoint: .top, endPoint: .bottom))
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                VStack(spacing: 2) {
                    Text(LamsaFmt.clock.string(from: entry.date))
                        .font(.system(size: family == .systemSmall ? 42 : 58, weight: .bold, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                        startPoint: .top, endPoint: .bottom))
                        .lineLimit(1).minimumScaleFactor(0.55)
                    Text(LamsaContent.hijriString(entry.date))
                        .font(.caption).foregroundColor(.white.opacity(0.85))
                    Text(LamsaFmt.dayName.string(from: entry.date))
                        .font(.caption2).foregroundColor(.white.opacity(0.65))
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .containerBackground(for: .widget) { themedBG() }
    }
}

struct DateWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(LamsaFmt.fullDate.string(from: entry.date))
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text("\(Calendar.current.component(.day, from: entry.date))")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                        Text(LamsaFmt.dayShort.string(from: entry.date)).font(.caption2)
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(LamsaFmt.fullDate.string(from: entry.date)).font(.headline)
                    Text(LamsaContent.hijriString(entry.date)).font(.caption2)
                }
            default:
                VStack(spacing: 1) {
                    Text(LamsaFmt.dayName.string(from: entry.date))
                        .font(.subheadline.bold()).foregroundColor(.white.opacity(0.85))
                    Text("\(Calendar.current.component(.day, from: entry.date))")
                        .font(.system(size: family == .systemSmall ? 52 : 64, weight: .bold, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "8A94A3")],
                                                        startPoint: .top, endPoint: .bottom))
                    Text(LamsaFmt.monthName.string(from: entry.date))
                        .font(.headline).foregroundColor(.white)
                    if family != .systemSmall {
                        Text(LamsaContent.hijriString(entry.date))
                            .font(.caption).foregroundColor(Color(hex: "D8B25C"))
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { themedBG() }
    }
}

// MARK: - تاريخ خط عربي عريض
struct DateCalligraphyWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let style = SharedStore.defaults.integer(forKey: "lamsa.style.تاريخ") % 3
        Group {
            switch family {
            case .accessoryInline:
                Text("\(LamsaFmt.dayName.string(from: entry.date)) • \(LamsaContent.hijriString(entry.date))")
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(LamsaFmt.dayName.string(from: entry.date)).font(.headline)
                    Text(LamsaFmt.fullDate.string(from: entry.date)).font(.caption2)
                }
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    Text("\(Calendar.current.component(.day, from: entry.date))")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                }
            default:
                if style == 1 {
                    VStack(spacing: 0) {
                        Text("\(Calendar.current.component(.day, from: entry.date))")
                            .font(.system(size: 46, weight: .medium, design: .serif)).foregroundColor(.white)
                        Text(monthEn.uppercased())
                            .font(.system(size: 22, weight: .medium, design: .serif))
                            .foregroundColor(.white).kerning(6).lineLimit(1).minimumScaleFactor(0.6)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if style == 2 {
                    VStack(spacing: 0) {
                        Text(arabicDigits(Calendar.current.component(.day, from: entry.date)))
                            .font(.system(size: 44, weight: .bold, design: .serif)).foregroundColor(.white)
                        Text(LamsaFmt.monthName.string(from: entry.date))
                            .font(.system(size: 36, weight: .bold, design: .serif))
                            .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "C7CEDA")],
                                                            startPoint: .top, endPoint: .bottom))
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .scaleEffect(x: 1.25, y: 1)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 2) {
                        Text(LamsaFmt.dayName.string(from: entry.date))
                            .font(.system(size: family == .systemMedium ? 58 : 46, weight: .bold, design: .serif))
                            .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "C7CEDA")],
                                                            startPoint: .top, endPoint: .bottom))
                            .lineLimit(1).minimumScaleFactor(0.45)
                            .scaleEffect(x: 1.35, y: 1)
                        Text(LamsaContent.hijriString(entry.date))
                            .font(.caption).foregroundColor(.white.opacity(0.75))
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .containerBackground(for: .widget) { themedBG() }
    }
    private var monthEn: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US"); f.dateFormat = "MMMM"
        return f.string(from: entry.date)
    }
    private func arabicDigits(_ n: Int) -> String {
        let digits = ["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"]
        return String(n).map { digits[Int(String($0)) ?? 0] }.joined()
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
                    Text("بعد \(remainingText(from: entry.date, to: next.date)) • \(next.city)").font(.caption2)
                }
            case .systemMedium, .systemLarge:
                VStack(spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(next.name).font(.title3.bold()).foregroundColor(.white)
                            Text("بعد \(remainingText(from: entry.date, to: next.date)) • \(next.city)")
                                .font(.caption).foregroundColor(Color(hex: "7EE2B8"))
                        }
                        Spacer()
                        Text(LamsaContent.timeString(next.date))
                            .font(.system(size: 32, weight: .bold, design: .rounded)).foregroundColor(.white)
                    }
                    Divider().overlay(.white.opacity(0.2))
                    prayerRow(nextName: next.name)
                }.padding(4)
            default:
                VStack(spacing: 3) {
                    Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                    Text(next.name).font(.headline).foregroundColor(.white)
                    Text(LamsaContent.timeString(next.date))
                        .font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text("بعد \(remainingText(from: entry.date, to: next.date))").font(.caption)
                        .foregroundColor(Color(hex: "7EE2B8"))
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["0F3D2E", "04120C"]) }
    }
    private func prayerRow(nextName: String) -> some View {
        HStack {
            ForEach(LamsaContent.todayPrayers(at: entry.date), id: \.0) { p in
                VStack(spacing: 2) {
                    Text(p.0).font(.caption2.bold())
                        .foregroundColor(p.0 == nextName ? Color(hex: "D8B25C") : .white.opacity(0.75))
                    Text(LamsaContent.timeString(p.1)).font(.caption2).foregroundColor(.white)
                }.frame(maxWidth: .infinity)
            }
        }
    }
}

struct PrayerListWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let next = LamsaContent.nextPrayer(at: entry.date)
        VStack(spacing: family == .systemLarge ? 10 : 6) {
            HStack {
                Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                Text("مواقيت اليوم • \(next.city)").font(.subheadline.bold()).foregroundColor(.white)
                Spacer()
            }
            ForEach(LamsaContent.todayPrayers(at: entry.date), id: \.0) { p in
                HStack {
                    Text(p.0).font(.subheadline.weight(p.0 == next.name ? .bold : .regular))
                        .foregroundColor(p.0 == next.name ? Color(hex: "D8B25C") : .white)
                    Spacer()
                    Text(LamsaContent.timeString(p.1)).font(.subheadline).foregroundColor(.white.opacity(0.9))
                }
                .padding(.horizontal, 10).padding(.vertical, family == .systemLarge ? 7 : 4)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(p.0 == next.name ? Color.white.opacity(0.12) : .clear))
            }
        }
        .padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { themedBG() }
    }
}

// MARK: - آية وذكر ومسبحة
struct QuoteWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let idx = SharedStore.defaults.integer(forKey: LamsaKeys.quoteIndex)
        let q = LamsaContent.quote(at: idx)
        let style = SharedStore.defaults.string(forKey: LamsaKeys.fontStyle) ?? "naskh"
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
                    Text(q.0)
                        .font(.system(size: family == .systemSmall ? 15 : 19, weight: .semibold,
                                      design: LamsaContent.fontDesign(style)))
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

struct DhikrWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: entry.date) ?? 0
        let dhikr = LamsaContent.adhkar[day % LamsaContent.adhkar.count]
        Group {
            switch family {
            case .accessoryInline:
                Text(dhikr)
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    Image(systemName: "sparkles").font(.title3)
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(dhikr).font(.headline).lineLimit(1)
                    Text("ذكر اليوم").font(.caption2)
                }
            default:
                VStack(spacing: 7) {
                    Image(systemName: "sparkles").foregroundColor(Color(hex: "7EE2B8"))
                    Text(dhikr)
                        .font(.system(size: family == .systemSmall ? 18 : 24, weight: .semibold, design: .serif))
                        .foregroundColor(.white).multilineTextAlignment(.center).lineLimit(3)
                    Text("ذكر اليوم").font(.caption2).foregroundColor(Color(hex: "7EE2B8"))
                }.padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["123B2A", "04120C"]) }
    }
}

struct TasbeehWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let count = SharedStore.defaults.integer(forKey: LamsaKeys.tasbeehCount)
        let dhikrIndex = SharedStore.defaults.integer(forKey: LamsaKeys.tasbeehDhikr)
        let dhikr = LamsaContent.adhkar[((dhikrIndex % LamsaContent.adhkar.count) + LamsaContent.adhkar.count) % LamsaContent.adhkar.count]
        VStack(spacing: 7) {
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    Circle().fill(LinearGradient(
                        colors: i < (count * 7 / 33 + (count > 0 ? 1 : 0))
                            ? [Color(hex: "F3D27A"), Color(hex: "B8860B")]
                            : [Color.white.opacity(0.25), Color.white.opacity(0.1)],
                        startPoint: .top, endPoint: .bottom))
                        .frame(width: 12, height: 12)
                }
            }
            Text(dhikr).font(.headline).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
            Text("\(count) / ٣٣").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(.white)
            HStack(spacing: 8) {
                Button(intent: TasbeehIntent()) {
                    Text("سبّح").font(.caption.bold()).foregroundColor(.black)
                        .padding(.horizontal, 18).padding(.vertical, 7)
                        .background(Capsule().fill(Color(hex: "F3D27A")))
                }.buttonStyle(.plain)
                if family != .systemSmall {
                    Button(intent: TasbeehNextDhikrIntent()) {
                        Text("الذكر التالي").font(.caption.bold()).foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Capsule().fill(.white.opacity(0.14)))
                    }.buttonStyle(.plain)
                    Button(intent: TasbeehResetIntent()) {
                        Image(systemName: "arrow.counterclockwise").font(.caption.bold()).foregroundColor(.white)
                            .padding(8).background(Circle().fill(.white.opacity(0.14)))
                    }.buttonStyle(.plain)
                }
            }
        }
        .padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { widgetBG(["3A2C12", "0D0903"]) }
    }
}

// MARK: - شحن وتقويم وهجري وقمر وتقدم وتخزين
struct BatteryWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let level = SharedStore.defaults.object(forKey: LamsaKeys.batteryLevel) as? Double
        let charging = SharedStore.defaults.bool(forKey: LamsaKeys.batteryCharging)
        Group {
            if family == .accessoryCircular {
                Gauge(value: level ?? 0) { Image(systemName: "bolt.fill") }
                    .gaugeStyle(.accessoryCircular)
            } else if family == .accessoryInline {
                Text(level.map { "الشحن \(Int($0 * 100))٪" } ?? "الشحن: افتح لمسة")
            } else if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.map { "الشحن \(Int($0 * 100))٪" } ?? "الشحن").font(.headline)
                    if let level { ProgressView(value: level) }
                }
            } else {
                ZStack {
                    Circle().stroke(.white.opacity(0.14), lineWidth: 11)
                    if let level {
                        Circle().trim(from: 0, to: level)
                            .stroke(Color(hex: "34D399"), style: StrokeStyle(lineWidth: 11, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    VStack(spacing: 1) {
                        Image(systemName: charging ? "bolt.fill" : "battery.75")
                            .foregroundColor(Color(hex: "34D399"))
                        Text(level.map { "\(Int($0 * 100))٪" } ?? "—")
                            .font(.system(size: 26, weight: .bold, design: .rounded)).foregroundColor(.white)
                        Text(level == nil ? "افتح لمسة للتحديث" : (charging ? "بيشحن" : "الشحن"))
                            .font(.caption2).foregroundColor(.white.opacity(0.7))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                }.frame(width: 112, height: 112)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { themedBG() }
    }
}

struct HijriWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        Group {
            if family == .accessoryRectangular || family == .accessoryInline {
                Text(LamsaContent.hijriString(entry.date))
            } else if family == .accessoryCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: "moon.stars.fill").font(.caption)
                        Text(LamsaFmt.dayShort.string(from: entry.date)).font(.caption2)
                    }
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                    Text(LamsaContent.hijriString(entry.date))
                        .font(.system(size: family == .systemSmall ? 16 : 21, weight: .bold, design: .serif))
                        .foregroundColor(.white).multilineTextAlignment(.center)
                    Text(LamsaFmt.fullDate.string(from: entry.date))
                        .font(.caption).foregroundColor(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                    if family == .systemLarge { monthGrid }
                }.padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["123B2A", "04120C"]) }
    }
    private var monthGrid: some View {
        MonthGridView(date: entry.date)
    }
}

struct MonthGridView: View {
    let date: Date
    var body: some View {
        let cal = Calendar.current
        let days = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        let today = cal.component(.day, from: date)
        let firstWeekday = cal.component(.weekday,
            from: cal.date(from: cal.dateComponents([.year, .month], from: date)) ?? date)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
            ForEach(0..<(firstWeekday - 1), id: \.self) { _ in Color.clear.frame(height: 17) }
            ForEach(1...days, id: \.self) { d in
                Text("\(d)").font(.system(size: 10, weight: d == today ? .bold : .regular))
                    .foregroundColor(d == today ? .white : .white.opacity(0.6))
                    .frame(width: 19, height: 17)
                    .background(Circle().fill(d == today ? Color(hex: "2E7CF6") : .clear))
            }
        }
    }
}

struct CalendarWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(LamsaFmt.monthYear.string(from: entry.date))
                    .font(.headline).foregroundColor(.white)
                Spacer()
                Text(LamsaContent.hijriString(entry.date))
                    .font(.caption2).foregroundColor(Color(hex: "D8B25C"))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            MonthGridView(date: entry.date)
            if family == .systemLarge {
                Text(LamsaFmt.fullDate.string(from: entry.date))
                    .font(.caption).foregroundColor(.white.opacity(0.75))
            }
        }
        .padding(8).frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { themedBG() }
    }
}

struct MoonWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let phase = LamsaContent.moonPhase(at: entry.date)
        Group {
            switch family {
            case .accessoryInline:
                Text("\(phase.name) • إضاءة \(Int(phase.illumination * 100))٪")
            case .accessoryCircular:
                Gauge(value: phase.illumination) { Image(systemName: "moon.fill") }
                    .gaugeStyle(.accessoryCircular)
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(phase.name).font(.headline)
                    Text("إضاءة \(Int(phase.illumination * 100))٪ • \(LamsaContent.hijriString(entry.date))")
                        .font(.caption2).lineLimit(1)
                }
            default:
                VStack(spacing: 5) {
                    Image(systemName: "moon.fill")
                        .font(.system(size: family == .systemSmall ? 34 : 44))
                        .foregroundColor(Color(hex: "E7E5FF"))
                    Text(phase.name).font(.headline).foregroundColor(.white)
                    Text("إضاءة \(Int(phase.illumination * 100))٪")
                        .font(.caption).foregroundColor(.white.opacity(0.85))
                    Text(LamsaContent.hijriString(entry.date))
                        .font(.caption2).foregroundColor(.white.opacity(0.7))
                        .lineLimit(1).minimumScaleFactor(0.7)
                }.padding(6).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["312E81", "0B0920"]) }
    }
}

struct ProgressWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let cal = Calendar.current
        let day = cal.ordinality(of: .day, in: .year, for: entry.date) ?? 1
        let total = cal.range(of: .day, in: .year, for: entry.date)?.count ?? 365
        let fraction = Double(day) / Double(total)
        Group {
            switch family {
            case .accessoryInline:
                Text("السنة \(Int(fraction * 100))٪")
            case .accessoryCircular:
                Gauge(value: fraction) { Image(systemName: "calendar") }
                    .gaugeStyle(.accessoryCircular)
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("تقدم السنة \(Int(fraction * 100))٪").font(.headline)
                    ProgressView(value: fraction)
                }
            default:
                VStack(alignment: .leading, spacing: 9) {
                    Text("تقدم السنة").font(.headline).foregroundColor(.white)
                    Text("\(Int(fraction * 100))٪")
                        .font(.system(size: family == .systemSmall ? 34 : 42, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    ProgressView(value: fraction).tint(Color(hex: "2EC4B6"))
                    Text("يوم \(day) من \(total)").font(.caption).foregroundColor(.white.opacity(0.8))
                }.padding(8).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["134E4A", "04211E"]) }
    }
}

struct StorageWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let info = LamsaContent.storageInfo()
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: "internaldrive.fill").foregroundColor(Color(hex: "4DA3FF"))
                Text("التخزين").font(.headline).foregroundColor(.white)
            }
            if let info {
                Text("\(Int(info.usedGB.rounded())) / \(Int(info.totalGB.rounded())) جيجا")
                    .font(.system(size: family == .systemSmall ? 20 : 26, weight: .bold, design: .rounded))
                    .foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
                ProgressView(value: info.usedGB, total: max(info.totalGB, 1)).tint(Color(hex: "4DA3FF"))
                Text("متاح \(Int((info.totalGB - info.usedGB).rounded())) جيجا")
                    .font(.caption).foregroundColor(.white.opacity(0.8))
            } else {
                Text("غير متاح").font(.subheadline).foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(8).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { themedBG() }
    }
}

// MARK: - صورة وعدّاد ومخصص
struct PhotoWidgetView: View {
    var entry: LamsaEntry
    var body: some View {
        Group {
            if let data = SharedStore.defaults.data(forKey: LamsaKeys.photoData),
               let ui = UIImage(data: data) {
                Color.clear.overlay(Image(uiImage: ui).resizable().scaledToFill()).clipped()
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "photo.fill").font(.system(size: 36)).foregroundColor(.white)
                    Text("ذكرياتي").font(.headline).foregroundColor(.white)
                    Text("اختر صورة من لمسة").font(.caption2).foregroundColor(.white.opacity(0.8))
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["F59E0B", "7C2D12"]) }
    }
}

struct PhotoCountdownWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let title = SharedStore.defaults.string(forKey: LamsaKeys.countdownTitle) ?? "رمضان"
        let date = SharedStore.defaults.object(forKey: LamsaKeys.countdownDate) as? Date
        let days = date.map { Calendar.current.dateComponents([.day], from: entry.date, to: $0).day ?? 0 }
        Group {
            if family == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 1) {
                    Text(days.map { $0 > 0 ? "\($0) يوم" : "حان الموعد" } ?? "عدّادك").font(.headline)
                    Text("على \(title)").font(.caption2)
                }
            } else if family == .accessoryInline {
                Text(days.map { $0 > 0 ? "\($0) يوم على \(title)" : "حان موعد \(title)" } ?? "عدّاد \(title)")
            } else {
                ZStack {
                    if let data = SharedStore.defaults.data(forKey: LamsaKeys.photoData),
                       let ui = UIImage(data: data) {
                        Color.clear.overlay(Image(uiImage: ui).resizable().scaledToFill()).clipped()
                        Color.black.opacity(0.35)
                    }
                    VStack(spacing: 2) {
                        if let days, days > 0 {
                            Text("\(days)").font(.system(size: 46, weight: .bold, design: .rounded))
                                .foregroundColor(.white).shadow(radius: 6)
                            Text("يوم على \(title)").font(.caption.bold())
                                .foregroundColor(Color(hex: "7EE2B8")).shadow(radius: 4)
                        } else if days != nil {
                            Text("حان الموعد").font(.title2.bold()).foregroundColor(.white).shadow(radius: 6)
                            Text(title).font(.caption.bold()).foregroundColor(Color(hex: "7EE2B8"))
                        } else {
                            Text("عدّادك").font(.title2.bold()).foregroundColor(.white)
                            Text("اضبطه من لمسة").font(.caption).foregroundColor(.white.opacity(0.85))
                        }
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { widgetBG(["0F766E", "04211E"]) }
    }
}

struct CustomWidgetView: View {
    var entry: LamsaEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        let text = SharedStore.defaults.string(forKey: LamsaKeys.customText) ?? "﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾"
        let color = SharedStore.defaults.string(forKey: LamsaKeys.customColor) ?? "FFFFFF"
        let bg = SharedStore.defaults.string(forKey: LamsaKeys.customBG) ?? "1D4ED8"
        let font = SharedStore.defaults.string(forKey: LamsaKeys.customFont) ?? "serif"
        let size = SharedStore.defaults.object(forKey: LamsaKeys.customSize) as? Double ?? 18
        VStack(spacing: 6) {
            Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
            Text(text)
                .font(.system(size: family == .systemSmall ? min(size, 18) : size,
                              weight: .semibold, design: LamsaContent.fontDesign(font)))
                .foregroundColor(Color(hex: color)).multilineTextAlignment(.center).lineLimit(5)
        }
        .padding(8).frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { widgetBG([bg, "05070F"]) }
    }
}

// MARK: - تعريفات الويدجت
struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaClock", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 1, entryCount: 30)) { entry in
            ClockWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("ساعة لمسة")
        .description("ساعة تناظرية ورقمية مع التاريخ الهجري")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct GoldClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaClockGold", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 1, entryCount: 30)) { entry in
            ClockWidgetView(entry: entry, gold: true).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("ساعة ذهبية")
        .description("ساعة تناظرية بعقارب ذهبية")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct DigitalWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaDigital", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 1, entryCount: 30)) { entry in
            DigitalWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("رقمية زجاجية")
        .description("ساعة رقمية زجاجية مع الهجري")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct DigitalSilverWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaDigitalSilver", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 1, entryCount: 30)) { entry in
            DigitalWidgetView(entry: entry, silver: true).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("رقمية فضية")
        .description("ساعة رقمية فضية على ثيمك")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct DateWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaDate", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 60, entryCount: 6)) { entry in
            DateWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("تاريخ لمسة")
        .description("اليوم والتاريخ بشكل مختصر كبير")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct DateCalligraphyWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaDateCalligraphy", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 180, entryCount: 4)) { entry in
            DateCalligraphyWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("تاريخ خط عربي")
        .description("تاريخ عريض بخط عربي: أيام وشهور، فعّل التصميم من لمسة")
        .supportedFamilies([.systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct PrayerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaPrayer", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 5, entryCount: 24)) { entry in
            PrayerWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("صلاة لمسة")
        .description("الصلاة القادمة ومواقيت اليوم")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct PrayerListWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaPrayerList", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 30, entryCount: 6)) { entry in
            PrayerListWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("مواقيت لمسة")
        .description("مواقيت الصلوات الخمس لليوم")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
struct QuoteWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaQuote", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 180, entryCount: 4)) { entry in
            QuoteWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("آية اليوم")
        .description("آيات وأحاديث وأذكار، المس للتبديل")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryRectangular])
    }
}
struct DhikrWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaDhikr", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            DhikrWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("ذكر لمسة")
        .description("ذكر يتجدد كل يوم")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct BatteryWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaBattery", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 30, entryCount: 6)) { entry in
            BatteryWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("شحن لمسة")
        .description("نسبة الشحن الحقيقية، تتحدث عند فتح لمسة وعند تغير البطارية")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct HijriWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaCalendar", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 180, entryCount: 4)) { entry in
            HijriWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("هجري لمسة")
        .description("التاريخ الهجري بخط عربي")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct MonthCalendarWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaMonthCalendar", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 180, entryCount: 4)) { entry in
            CalendarWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("تقويم لمسة")
        .description("تقويم الشهر مع تمييز اليوم")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
struct MoonWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaMoon", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            MoonWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("قمر لمسة")
        .description("طور القمر ونسبة إضاءته الحقيقية")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct ProgressWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaProgress", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            ProgressWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("تقدم لمسة")
        .description("تقدم السنة بالأيام والنسبة")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
struct StorageWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaStorage", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            StorageWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("تخزين لمسة")
        .description("مساحة تخزين جهازك الحقيقية")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct TasbeehWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaTasbeeh", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            TasbeehWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("مسبحة لمسة")
        .description("مسبحة تفاعلية: سبّح، بدّل الذكر، صفّر")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct PhotoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaPhoto", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            PhotoWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("صورة لمسة")
        .description("صورتك المختارة من لمسة")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct PhotoCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaPhotoCountdown", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 180, entryCount: 4)) { entry in
            PhotoCountdownWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("عدّاد لمسة")
        .description("صورتك وعدّاد تنازلي لمناسبتك")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryRectangular])
    }
}
struct CustomWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "LamsaCustom", intent: LamsaColorIntent.self, provider: LamsaProvider(intervalMinutes: 360, entryCount: 3)) { entry in
            CustomWidgetView(entry: entry).environment(\.lamsaWidgetColor, entry.color)
        }
        .configurationDisplayName("ويدجتي المخصص")
        .description("النص والخط والحجم الذي صممته في صانع الويدجت")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct LamsaWidgetBundle: WidgetBundle {
    var body: some Widget {
        ClockWidget()
        GoldClockWidget()
        DigitalWidget()
        DigitalSilverWidget()
        DateWidget()
        DateCalligraphyWidget()
        PrayerWidget()
        PrayerListWidget()
        QuoteWidget()
        DhikrWidget()
        BatteryWidget()
        HijriWidget()
        MonthCalendarWidget()
        MoonWidget()
        ProgressWidget()
        StorageWidget()
        TasbeehWidget()
        PhotoWidget()
        PhotoCountdownWidget()
        CustomWidget()
    }
}
