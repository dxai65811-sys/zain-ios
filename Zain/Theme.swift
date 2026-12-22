import SwiftUI
import UIKit

// MARK: - زيـن 2.0
// فكرة واحدة: سماء هادئة تتغيّر مع وقت الصلاة، وكل المحتوى زجاج سائل شفاف فوقها.
// لا خلفيات متحركة، لا طبقات بلور مكدّسة، لا زخارف خيالية — شكل iOS طبيعي فاخر.

enum AppTheme: String, CaseIterable, Identifiable {
    case emerald, midnight, sand, burgundy, blackGold, royalPurple, ocean, rose
    case sunset, forest, graphite, crimson, lavender, coffee, turquoise

    var id: String { rawValue }

    var name: String {
        switch self {
        case .emerald: return "زمردي"
        case .midnight: return "ليلي"
        case .sand: return "رملي"
        case .burgundy: return "عنابي"
        case .blackGold: return "أسود وذهبي"
        case .royalPurple: return "بنفسجي ملكي"
        case .ocean: return "محيطي"
        case .rose: return "وردي"
        case .sunset: return "غروب"
        case .forest: return "غابة"
        case .graphite: return "جرافيت"
        case .crimson: return "قرمزي"
        case .lavender: return "لافندر"
        case .coffee: return "قهوة"
        case .turquoise: return "فيروزي"
        }
    }

    var accent: Color {
        switch self {
        case .emerald: return Color(red: 0.13, green: 0.68, blue: 0.50)
        case .midnight: return Color(red: 0.42, green: 0.53, blue: 1.00)
        case .sand: return Color(red: 0.82, green: 0.61, blue: 0.32)
        case .burgundy: return Color(red: 0.82, green: 0.36, blue: 0.46)
        case .blackGold: return Color(red: 0.90, green: 0.71, blue: 0.33)
        case .royalPurple: return Color(red: 0.60, green: 0.45, blue: 1.00)
        case .ocean: return Color(red: 0.16, green: 0.62, blue: 1.00)
        case .rose: return Color(red: 0.98, green: 0.42, blue: 0.62)
        case .sunset: return Color(red: 0.98, green: 0.52, blue: 0.22)
        case .forest: return Color(red: 0.30, green: 0.80, blue: 0.42)
        case .graphite: return Color(red: 0.68, green: 0.72, blue: 0.80)
        case .crimson: return Color(red: 0.98, green: 0.28, blue: 0.33)
        case .lavender: return Color(red: 0.76, green: 0.60, blue: 1.00)
        case .coffee: return Color(red: 0.82, green: 0.56, blue: 0.32)
        case .turquoise: return Color(red: 0.15, green: 0.86, blue: 0.80)
        }
    }

    var gold: Color {
        switch self {
        case .emerald, .sand, .blackGold, .coffee:
            return Color(red: 0.84, green: 0.66, blue: 0.33)
        default:
            return accent
        }
    }

    var deepSky: [Color] {
        switch self {
        case .emerald: return [c(0.02, 0.13, 0.11), c(0.03, 0.24, 0.19), c(0.01, 0.07, 0.09)]
        case .midnight: return [c(0.03, 0.05, 0.15), c(0.09, 0.10, 0.30), c(0.02, 0.02, 0.07)]
        case .sand: return [c(0.15, 0.09, 0.04), c(0.30, 0.19, 0.08), c(0.07, 0.04, 0.02)]
        case .burgundy: return [c(0.15, 0.03, 0.07), c(0.32, 0.06, 0.15), c(0.06, 0.01, 0.04)]
        case .blackGold: return [c(0.03, 0.03, 0.03), c(0.10, 0.08, 0.04), c(0.00, 0.00, 0.00)]
        case .royalPurple: return [c(0.09, 0.04, 0.20), c(0.26, 0.11, 0.45), c(0.04, 0.02, 0.09)]
        case .ocean: return [c(0.01, 0.09, 0.20), c(0.02, 0.26, 0.45), c(0.00, 0.04, 0.11)]
        case .rose: return [c(0.20, 0.04, 0.11), c(0.42, 0.09, 0.23), c(0.09, 0.01, 0.05)]
        case .sunset: return [c(0.23, 0.07, 0.02), c(0.50, 0.20, 0.04), c(0.11, 0.03, 0.01)]
        case .forest: return [c(0.02, 0.13, 0.05), c(0.04, 0.30, 0.11), c(0.01, 0.06, 0.02)]
        case .graphite: return [c(0.07, 0.07, 0.09), c(0.18, 0.18, 0.22), c(0.03, 0.03, 0.04)]
        case .crimson: return [c(0.20, 0.02, 0.04), c(0.44, 0.05, 0.09), c(0.09, 0.00, 0.02)]
        case .lavender: return [c(0.13, 0.07, 0.26), c(0.30, 0.18, 0.51), c(0.05, 0.03, 0.13)]
        case .coffee: return [c(0.13, 0.06, 0.03), c(0.30, 0.16, 0.07), c(0.05, 0.02, 0.01)]
        case .turquoise: return [c(0.01, 0.15, 0.15), c(0.02, 0.35, 0.33), c(0.00, 0.06, 0.07)]
        }
    }

    var lightSky: [Color] {
        switch self {
        case .emerald: return [c(0.86, 0.95, 0.91), c(0.72, 0.90, 0.84), c(0.94, 0.97, 0.94)]
        case .midnight: return [c(0.88, 0.90, 0.98), c(0.74, 0.79, 0.96), c(0.95, 0.96, 1.00)]
        case .sand: return [c(0.98, 0.94, 0.87), c(0.95, 0.87, 0.73), c(0.99, 0.97, 0.93)]
        case .burgundy: return [c(0.98, 0.90, 0.92), c(0.94, 0.79, 0.84), c(0.99, 0.95, 0.96)]
        case .blackGold: return [c(0.96, 0.94, 0.90), c(0.90, 0.85, 0.74), c(0.98, 0.97, 0.94)]
        case .royalPurple: return [c(0.93, 0.90, 0.99), c(0.84, 0.78, 0.97), c(0.97, 0.95, 1.00)]
        case .ocean: return [c(0.87, 0.93, 0.99), c(0.72, 0.85, 0.97), c(0.94, 0.97, 1.00)]
        case .rose: return [c(0.99, 0.91, 0.94), c(0.97, 0.81, 0.88), c(1.00, 0.96, 0.97)]
        case .sunset: return [c(0.99, 0.93, 0.87), c(0.97, 0.83, 0.70), c(1.00, 0.97, 0.93)]
        case .forest: return [c(0.89, 0.96, 0.89), c(0.76, 0.91, 0.78), c(0.95, 0.98, 0.95)]
        case .graphite: return [c(0.93, 0.94, 0.96), c(0.84, 0.86, 0.90), c(0.97, 0.97, 0.98)]
        case .crimson: return [c(0.99, 0.90, 0.91), c(0.96, 0.78, 0.80), c(1.00, 0.95, 0.95)]
        case .lavender: return [c(0.94, 0.91, 0.99), c(0.86, 0.80, 0.97), c(0.98, 0.96, 1.00)]
        case .coffee: return [c(0.97, 0.93, 0.88), c(0.92, 0.84, 0.74), c(0.99, 0.96, 0.93)]
        case .turquoise: return [c(0.87, 0.96, 0.95), c(0.72, 0.92, 0.90), c(0.94, 0.98, 0.97)]
        }
    }

    private func c(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r, green: g, blue: b)
    }
}

extension AppSettings {
    func effectiveTheme(dark: Bool) -> AppTheme {
        autoTheme ? (dark ? nightTheme : dayTheme) : theme
    }
}

enum DayPhase: Equatable {
    case dawn, day, sunset, night

    static func forTimes(_ times: DayPrayerTimes, now: Date) -> DayPhase {
        if now < times.time(for: .fajr) { return .night }
        if now < times.time(for: .sunrise) { return .dawn }
        if now < times.time(for: .maghrib) { return .day }
        if now < times.time(for: .isha) { return .sunset }
        return .night
    }

    static func current(date: Date = Date()) -> DayPhase {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<7: return .dawn
        case 7..<16: return .day
        case 16..<19: return .sunset
        default: return .night
        }
    }

    var tint: Color {
        switch self {
        case .dawn: return Color(red: 0.98, green: 0.62, blue: 0.42)
        case .day: return Color(red: 0.45, green: 0.75, blue: 0.95)
        case .sunset: return Color(red: 1.00, green: 0.52, blue: 0.26)
        case .night: return Color(red: 0.30, green: 0.42, blue: 0.85)
        }
    }

    var symbol: String {
        switch self {
        case .dawn: return "sunrise.fill"
        case .day: return "sun.max.fill"
        case .sunset: return "sunset.fill"
        case .night: return "moon.stars.fill"
        }
    }
}

struct AppBackground: View {
    let theme: AppTheme
    var phase: DayPhase = .current()
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            LinearGradient(colors: dark ? theme.deepSky : theme.lightSky,
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [phase.tint.opacity(dark ? 0.34 : 0.30), .clear],
                           center: UnitPoint(x: 0.82, y: 0.02),
                           startRadius: 10, endRadius: 420)
            RadialGradient(colors: [theme.accent.opacity(dark ? 0.20 : 0.16), .clear],
                           center: UnitPoint(x: 0.08, y: 0.92),
                           startRadius: 10, endRadius: 460)
            if dark && (phase == .night || phase == .dawn) {
                StarsCanvas()
                    .opacity(phase == .night ? 0.85 : 0.4)
            }
        }
        .ignoresSafeArea()
    }
}

private struct StarsCanvas: View {
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func next() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double(seed >> 33) / Double(UInt32.max)
            }
            for _ in 0..<70 {
                let x = next() * size.width
                let y = next() * size.height * 0.55
                let r = 0.7 + next() * 1.3
                let rect = CGRect(x: x, y: y, width: r, height: r)
                context.fill(Path(ellipseIn: rect),
                             with: .color(.white.opacity(0.35 + next() * 0.55)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// سطح زجاجي واحد لكل التطبيق: glassEffect حقيقي على iOS 26،
/// وزجاج مصنفر شفاف على الأقدم — طبقة بلور واحدة فقط.
struct GlassSurface: ViewModifier {
    var radius: CGFloat = 26
    var tint: Color? = nil
    var interactive: Bool = false
    /// زجاج شفاف صِرف (للبار): المحتوى يظهر مموّهًا خلفه بوضوح.
    var clear: Bool = false
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(iOS 26.0, *) {
            content
                .background {
                    shape.fill((tint ?? Color.clear).opacity(tint == nil ? 0 : 0.14))
                }
                .glassEffect(clear
                         ? (interactive ? .clear.interactive() : .clear)
                         : (interactive ? .regular.interactive() : .regular), in: shape)
        } else {
            content
                .background {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(LinearGradient(
                            colors: [.white.opacity(scheme == .dark ? (clear ? 0.08 : 0.14) : (clear ? 0.22 : 0.35)),
                                     .white.opacity(0.02)],
                            startPoint: .top, endPoint: .bottom))
                        if let tint {
                            shape.fill(tint.opacity(0.10))
                        }
                    }
                }
                .overlay {
                    shape.stroke(LinearGradient(
                        colors: [.white.opacity(scheme == .dark ? 0.45 : 0.85),
                                 .white.opacity(0.08)],
                        startPoint: .top, endPoint: .bottom), lineWidth: 1)
                }
                .shadow(color: .black.opacity(scheme == .dark ? 0.28 : 0.10),
                        radius: 14, y: 6)
        }
    }
}

extension View {
    func glassSurface(radius: CGFloat = 26, tint: Color? = nil,
                      interactive: Bool = false, clear: Bool = false) -> some View {
        modifier(GlassSurface(radius: radius, tint: tint,
                              interactive: interactive, clear: clear))
    }

    func lightGlass(radius: CGFloat = 22) -> some View {
        modifier(LightGlass(radius: radius))
    }
}

private struct LightGlass: ViewModifier {
    var radius: CGFloat
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                shape.fill(.white.opacity(scheme == .dark ? 0.07 : 0.45))
            }
            .overlay {
                shape.stroke(.white.opacity(scheme == .dark ? 0.16 : 0.65), lineWidth: 1)
            }
    }
}

struct PageHeader: View {
    let title: String
    var subtitle: String? = nil
    let theme: AppTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SectionTitle: View {
    let text: String
    let theme: AppTheme
    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(theme.gold).frame(width: 4, height: 16)
            Text(text)
                .font(.headline.weight(.bold))
                .foregroundStyle(.primary)
            Spacer()
        }
    }
}

struct PressAnimationStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
    UIImpactFeedbackGenerator(style: style).impactOccurred()
}

enum DateFormatters {
    private static var cache: [String: DateFormatter] = [:]
    private static let lock = NSLock()

    static func string(from date: Date, format: String, locale: String,
                       calendar: Calendar.Identifier = .gregorian) -> String {
        let key = "\(format)|\(locale)|\(calendar.rawValue)"
        lock.lock()
        defer { lock.unlock() }
        if let cached = cache[key] {
            return cached.string(from: date)
        }
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: locale)
        formatter.calendar = Calendar(identifier: calendar)
        cache[key] = formatter
        return formatter.string(from: date)
    }
}

extension Date {
    func timeText(language: AppLanguage) -> String {
        let locale = language == .arabic ? "ar_EG" : language.rawValue
        return DateFormatters.string(from: self, format: "h:mm a", locale: locale)
    }

    func hijriText(language: AppLanguage) -> String {
        let locale = language == .arabic ? "ar_SA" : language.rawValue
        return DateFormatters.string(from: self, format: "d MMMM yyyy",
                                     locale: locale, calendar: .islamicUmmAlQura)
    }

    func gregorianText(language: AppLanguage) -> String {
        let locale = language == .arabic ? "ar_EG" : language.rawValue
        return DateFormatters.string(from: self, format: "EEEE d MMMM yyyy", locale: locale)
    }
}

func countdownText(until date: Date, from now: Date) -> String {
    let total = max(0, Int(date.timeIntervalSince(now)))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 {
        return String(format: "%d:%02d:%02d", h, m, s)
    }
    return String(format: "%02d:%02d", m, s)
}

enum BatteryStore {
    @discardableResult
    static func refreshAndStore() -> Float {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        guard level >= 0 else { return level }
        let defaults = SharedStore.defaults
        let saved = defaults.object(forKey: "zain.batteryLevel") as? Double
        let savedAt = defaults.object(forKey: "zain.batteryUpdatedAt") as? Double ?? 0
        let stale = Date().timeIntervalSince1970 - savedAt > 15 * 60
        if saved == nil || abs((saved ?? 0) - Double(level)) >= 0.01 || stale {
            defaults.set(Double(level), forKey: "zain.batteryLevel")
            defaults.set(Date().timeIntervalSince1970, forKey: "zain.batteryUpdatedAt")
        }
        return level
    }

    static func symbolName(level: Float) -> String {
        switch level {
        case ..<0: return "battery.0percent"
        case ..<0.15: return "battery.25percent"
        case ..<0.45: return "battery.50percent"
        case ..<0.8: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}
