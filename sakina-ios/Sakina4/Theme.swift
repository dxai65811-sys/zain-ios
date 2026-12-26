import SwiftUI
import UIKit

/// Website palette, complete, light and dark (ألوان الموقع بالكامل):
/// light --app-bg #FAF6EC, --card #FFFFFF, --ink #14231D, --muted #6D7A72,
/// --line #E7E2D4, --soft #EEF4EE; dark --app-bg #071A13, --card #10241C,
/// --ink #F2EFE4, --muted #9DB3A7, --line #1E3A2F, --soft #0D2A20;
/// --emerald #07503C, --emerald2 #0A6B50, --gold #C9972F, --gold2 #E3B34E,
/// --violet #5B4BC4. The modern («البسيط») ground is #F8F7F3 / #0A100D.
enum Theme {
    static func hex(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
    /// Colour theme chosen in «المظهر» applies app-wide (website
    /// system): emerald+gold default, black+gold, calm navy.
    static var accent: String {
        UserDefaults.standard.string(forKey: "accentTheme") ?? "emerald"
    }
    static var emerald: Color {
        switch accent {
        case "blackgold": return hex(0x2c, 0x21, 0x10)
        case "navy": return hex(0x1b, 0x24, 0x40)
        default: return hex(0x07, 0x50, 0x3c)
        }
    }
    static var emerald2: Color {
        switch accent {
        case "blackgold": return hex(0x8a, 0x64, 0x14)
        case "navy": return hex(0x33, 0x50, 0x9e)
        default: return hex(0x0a, 0x6b, 0x50)
        }
    }
    static var emeraldDeep: Color {
        switch accent {
        case "blackgold": return hex(0x14, 0x10, 0x0a)
        case "navy": return hex(0x12, 0x1a, 0x30)
        default: return hex(0x05, 0x44, 0x33)
        }
    }
    static var gold: Color {
        switch accent {
        case "blackgold": return hex(0xdd, 0xb1, 0x5e)
        case "navy": return hex(0x7a, 0x9b, 0xe0)
        default: return hex(0xc9, 0x97, 0x2f)
        }
    }
    static var goldLight: Color {
        switch accent {
        case "blackgold": return hex(0xf0, 0xcd, 0x82)
        case "navy": return hex(0xa9, 0xc2, 0xf2)
        default: return hex(0xe3, 0xb3, 0x4e)
        }
    }
    static let violet = hex(0x5b, 0x4b, 0xc4)
    /// Page ground follows the chosen accent too (was always the
    /// emerald cream/green, so black+gold and navy only recoloured
    /// fills while every page ground stayed emerald-tinted).
    static func bg(_ scheme: ColorScheme, distinctive: Bool = false) -> Color {
        if distinctive {
            return scheme == .dark ? hex(0x0a, 0x10, 0x0d) : hex(0xf8, 0xf7, 0xf3)
        }
        switch accent {
        case "blackgold":
            return scheme == .dark ? hex(0x0d, 0x0b, 0x07) : hex(0xf7, 0xf1, 0xe3)
        case "navy":
            return scheme == .dark ? hex(0x0a, 0x10, 0x1e) : hex(0xf2, 0xf4, 0xfa)
        default:
            return scheme == .dark ? hex(0x07, 0x1a, 0x13) : hex(0xfa, 0xf6, 0xec)
        }
    }
    static func card(_ scheme: ColorScheme) -> Color {
        switch accent {
        case "blackgold":
            return scheme == .dark ? hex(0x1c, 0x17, 0x0e) : Color.white
        case "navy":
            return scheme == .dark ? hex(0x14, 0x1d, 0x33) : Color.white
        default:
            return scheme == .dark ? hex(0x10, 0x24, 0x1c) : Color.white
        }
    }
    static func ink(_ scheme: ColorScheme) -> Color {
        switch accent {
        case "blackgold":
            return scheme == .dark ? hex(0xf5, 0xed, 0xda) : hex(0x24, 0x1c, 0x0e)
        case "navy":
            return scheme == .dark ? hex(0xe8, 0xec, 0xf7) : hex(0x14, 0x1c, 0x30)
        default:
            return scheme == .dark ? hex(0xf2, 0xef, 0xe4) : hex(0x14, 0x23, 0x1d)
        }
    }
    static func muted(_ scheme: ColorScheme) -> Color {
        switch accent {
        case "blackgold":
            return scheme == .dark ? hex(0xb8, 0xa8, 0x8a) : hex(0x7a, 0x6c, 0x52)
        case "navy":
            return scheme == .dark ? hex(0x9d, 0xab, 0xc9) : hex(0x5f, 0x6c, 0x8a)
        default:
            return scheme == .dark ? hex(0x9d, 0xb3, 0xa7) : hex(0x6d, 0x7a, 0x72)
        }
    }
    static func line(_ scheme: ColorScheme) -> Color {
        switch accent {
        case "blackgold":
            return scheme == .dark ? hex(0x38, 0x2e, 0x1a) : hex(0xe9, 0xdd, 0xc4)
        case "navy":
            return scheme == .dark ? hex(0x24, 0x32, 0x52) : hex(0xda, 0xe1, 0xf0)
        default:
            return scheme == .dark ? hex(0x1e, 0x3a, 0x2f) : hex(0xe7, 0xe2, 0xd4)
        }
    }
    static func soft(_ scheme: ColorScheme) -> Color {
        switch accent {
        case "blackgold":
            return scheme == .dark ? hex(0x24, 0x1d, 0x10) : hex(0xf3, 0xea, 0xd6)
        case "navy":
            return scheme == .dark ? hex(0x16, 0x22, 0x3d) : hex(0xe6, 0xeb, 0xf7)
        default:
            return scheme == .dark ? hex(0x0d, 0x2a, 0x20) : hex(0xee, 0xf4, 0xee)
        }
    }
    /// Light tint that reads on top of the accent fill (hero text):
    /// mint on emerald, warm cream on black+gold, pale blue on navy.
    static var onAccentSoft: Color {
        switch accent {
        case "blackgold": return hex(0xf0, 0xdd, 0xb8)
        case "navy": return hex(0xc9, 0xd8, 0xf5)
        default: return hex(0xbf, 0xe3, 0xd2)
        }
    }
    /// Emerald/gold as TEXT on the page ground: the fill colours
    /// (#07503C / #C9972F) fail contrast on the dark ground, so text
    /// uses lightened variants in dark mode. Fills keep emerald/gold.
    static func emeraldText(_ scheme: ColorScheme) -> Color {
        if scheme != .dark { return emerald2 }
        switch accent {
        case "blackgold": return hex(0xe8, 0xc4, 0x7a)
        case "navy": return hex(0xa9, 0xc2, 0xf2)
        default: return hex(0x7f, 0xd6, 0xb4)
        }
    }
    static func goldText(_ scheme: ColorScheme) -> Color {
        if scheme == .dark { return goldLight }
        return accent == "navy" ? hex(0x33, 0x50, 0x9e) : hex(0x8a, 0x64, 0x14)
    }
}

/// Chosen font family, applied app-wide. Semantic fonts (.headline,
/// .caption…) pick the design up from RootView's .fontDesign, but an
/// explicit .font(.system(size:)) does NOT — it pins design .default.
/// Pages therefore use AppFont.ui(size:weight:) for sized text so the
/// chosen design really reaches the whole interface (build 91 #10).
/// Latin families (Georgia/Palatino/Times/Avenir/Helvetica/Courier)
/// contain no Arabic glyphs: setting Arabic text in them silently
/// fell back per-glyph to the system Arabic font, so the preview
/// promised a shape the text never had. They now map to the closest
/// system DESIGN, which iOS renders with its Arabic face consistently;
/// the Latin name only describes the design direction, honestly.
enum AppFont {
    static var family: String {
        UserDefaults.standard.string(forKey: "fontFamily") ?? "default"
    }
    static var design: Font.Design {
        switch family {
        case "rounded": return .rounded
        case "serif", "georgia", "palatino", "times": return .serif
        case "courier": return .monospaced
        default: return .default
        }
    }
    /// Sized interface text in the chosen design. An explicitly passed
    /// design (e.g. .rounded numerals) still wins.
    static func ui(size: CGFloat, weight: Font.Weight = .regular,
                   design: Font.Design? = nil) -> Font {
        .system(size: size, weight: weight, design: design ?? self.design)
    }
    /// Display headings: serif in the default/serif families (the
    /// website look), otherwise the chosen design — never a hard-coded
    /// serif that ignores the user's font choice.
    static func display(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        switch family {
        case "rounded": return .system(size: size, weight: weight, design: .rounded)
        case "courier": return .system(size: size, weight: weight, design: .monospaced)
        case "avenir", "helvetica": return .system(size: size, weight: weight)
        case "heavy": return .system(size: size, weight: .heavy)
        default: return .system(size: size, weight: weight, design: .serif)
        }
    }
    static func quran(size: CGFloat) -> Font {
        switch family {
        case "rounded": return .system(size: size, design: .rounded)
        case "heavy": return .system(size: size, weight: .heavy)
        case "courier": return .system(size: size, design: .monospaced)
        case "avenir", "helvetica": return .system(size: size, design: .default)
        // serif/georgia/palatino/times/default: system serif design,
        // rendered in the system Arabic face (see note above).
        default: return .system(size: size, design: .serif)
        }
    }
}

func haptic(_ on: Bool) {
    let switchOn = UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true
    if on && switchOn {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

struct SectionTitle: View {
    let title: String
    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(Theme.gold).frame(width: 8, height: 8).rotationEffect(.degrees(45))
            Text(title).font(.title3.bold())
            Spacer()
        }
    }
}

/// Website icon language: line symbol in a soft tinted circle (.ic-wrap).
/// Settings rows keep the saturated gradient square Dx approved there.
struct GradientIcon: View {
    let symbol: String
    let colors: [Color]
    var size: CGFloat = 32
    var gradient: Bool = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if gradient {
            RoundedRectangle(cornerRadius: size * 0.28)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: size, height: size)
                .overlay(AnimatedSymbol(symbol: symbol).font(.system(size: size * 0.48, weight: .semibold)).foregroundStyle(.white))
        } else {
            Circle()
                .fill((colors.first ?? Theme.emerald).opacity(scheme == .dark ? 0.22 : 0.13))
                .frame(width: size, height: size)
                .overlay(
                    // One drawing only (was drawn twice in dark,
                    // two animations + heavier glyph).
                    AnimatedSymbol(symbol: symbol)
                        .font(.system(size: size * 0.46, weight: .regular))
                        .foregroundStyle(scheme == .dark
                                         ? Color.white.opacity(0.85)
                                         : (colors.first ?? Theme.emerald))
                )
        }
    }
}

/// Arabic-insensitive search normalisation: ة/ه, ى/ي, hamza forms and
/// diacritics all match, so «الفاتحه» finds الفاتحة.
enum ArabicSearch {
    static func norm(_ s: String) -> String {
        var out = ""
        for ch in s.lowercased() {
            switch ch {
            case "ة": out.append("ه")
            case "ى", "ئ": out.append("ي")
            case "إ", "أ", "آ", "ٱ": out.append("ا")
            case "ؤ": out.append("و")
            case "\u{064B}"..."\u{0652}", "\u{0670}", "\u{0640}": break
            default: out.append(ch)
            }
        }
        return out
    }
    static func matches(_ haystack: String, _ query: String) -> Bool {
        norm(haystack).contains(norm(query))
    }
}

/// Triple gold crescent, static (no infinite animation).
struct TripleCrescent: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.pageIsActive) private var envActive
    @State private var tilt = false
    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: "moon.fill")
                    .font(.system(size: 44 - CGFloat(i) * 9))
                    .foregroundStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold], startPoint: .top, endPoint: .bottom))
                    .offset(x: CGFloat(i) * 16 - 14, y: CGFloat(i) * 4)
                    .opacity(1 - Double(i) * 0.22)
            }
        }
        .frame(width: 84, height: 56)
        .rotationEffect(.degrees(MotionPrefs.crescent ? (tilt ? 4 : -4) : 0))
        .task(id: "\(MotionPrefs.crescent)-\(systemReduce)-\(envActive)") {
            tilt = false
            guard MotionPrefs.crescent, envActive else { return }
            while !Task.isCancelled {
                await MotionPrefs.waitWhileSheetPresented()
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 2.6)) { tilt = true }
                try? await Task.sleep(nanoseconds: 2_600_000_000)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 2.6)) { tilt = false }
                try? await Task.sleep(nanoseconds: 2_600_000_000)
            }
            tilt = false
        }
        .background(Circle().fill(Theme.gold.opacity(0.35)).blur(radius: 18).frame(width: 64, height: 64))
        .shadow(color: Theme.gold.opacity(0.55), radius: 10)
        .accessibilityHidden(true)
    }
}

struct RollingNumber: View {
    let value: Int
    var size: CGFloat = 24
    var body: some View {
        Text("\(value)").font(.system(size: size, weight: .bold, design: .rounded))
            .contentTransition(MotionPrefs.rolling ? .numericText() : .identity)
            .animation(MotionPrefs.rolling ? .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.55) : nil, value: value)
    }
}

final class ToastCenter: ObservableObject {
    struct Toast: Identifiable { let id = UUID(); let text: String; let icon: String; let undo: (() -> Void)? }
    @Published var stack: [Toast] = []
    var current: Toast? { stack.last }
    func show(_ text: String, icon: String = "checkmark.circle.fill", undo: (() -> Void)? = nil) {
        let toast = Toast(text: text, icon: icon, undo: undo)
        let animate = MotionPrefs.on("motionToasts")
        if animate {
            withAnimation(MotionPrefs.toastCurve) {
                stack.append(toast)
                if stack.count > 4 { stack.removeFirst(stack.count - 4) }
            }
        } else {
            stack.append(toast)
            if stack.count > 4 { stack.removeFirst(stack.count - 4) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            self?.dismiss(toast.id)
        }
    }
    func dismiss(_ id: UUID) {
        if MotionPrefs.on("motionToasts") {
            withAnimation(.timingCurve(0.32, 0.9, 0.3, 1, duration: 0.28)) {
                stack.removeAll { $0.id == id }
            }
        } else {
            stack.removeAll { $0.id == id }
        }
    }
}

/// Sonner-style stack: newest at the bottom, older items scaled
/// .96/step and offset -5pt/step behind it, rise 16px in .34s.
struct ToastOverlay: View {
    @ObservedObject var toasts: ToastCenter
    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(toasts.stack.enumerated()), id: \.element.id) { idx, toast in
                let depth = toasts.stack.count - 1 - idx
                HStack(spacing: 10) {
                    Image(systemName: toast.icon).foregroundStyle(Theme.goldLight)
                    Text(toast.text).font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white).lineLimit(3)
                    if let undo = toast.undo {
                        Button(L10n.t("undo")) { undo(); toasts.dismiss(toast.id) }
                            .font(.subheadline.bold()).foregroundStyle(Theme.goldLight)
                    }
                    Button { toasts.dismiss(toast.id) } label: {
                        Image(systemName: "xmark").font(.caption.bold())
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(Color.black.opacity(0.85)).clipShape(RoundedRectangle(cornerRadius: 18))
                .scaleEffect(1 - CGFloat(depth) * 0.04)
                .opacity(depth == 0 ? 1 : 0.88)
                .transition(MotionPrefs.on("motionToasts")
                            ? .offset(y: 16).combined(with: .opacity) : .identity)
            }
        }
        .padding(.horizontal, 14).padding(.bottom, 96)
        .allowsHitTesting(!toasts.stack.isEmpty)
    }
}

enum Fmt {
    // DateFormatter creation is expensive and these run every second in
    // countdowns; cache one per kind, rebuilt on language/city change.
    // Times and dates are shown in the SELECTED CITY's time zone, not
    // the device's: choosing London on a Cairo phone must read London
    // wall time (build 91 #12). Prefs.city is defined below.
    private static var cache: [String: DateFormatter] = [:]
    private static func formatter(_ kind: String, _ build: (DateFormatter) -> Void) -> DateFormatter {
        let tz = Prefs.city.timeZone
        let key = kind + "|" + L10n.lang + "|" + tz.identifier
        if let f = cache[key] { return f }
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang)
        f.timeZone = tz
        build(f)
        cache[key] = f
        return f
    }
    static func time(_ date: Date) -> String {
        formatter("time") { $0.timeStyle = .short; $0.dateStyle = .none }.string(from: date)
    }
    static func countdown(_ seconds: TimeInterval) -> String {
        let safe = seconds.isFinite ? seconds : 0
        let s = max(0, min(Int(safe), 7 * 24 * 3600))
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
    static func hijri(_ date: Date) -> String {
        formatter("hijri") { $0.calendar = Calendar(identifier: .islamicUmmAlQura); $0.dateStyle = .long }
            .string(from: date)
    }
    static func gregorian(_ date: Date) -> String {
        formatter("gregorian") { $0.dateStyle = .long }.string(from: date)
    }
}

struct Prefs {
    static var city: CityPreset {
        // Settings location sheet stores the chosen city's coordinates so
        // website cities beyond the presets (and "my location") are real.
        if let name = UserDefaults.standard.string(forKey: "customCityName"),
           let lat = UserDefaults.standard.object(forKey: "customCityLat") as? Double,
           let lng = UserDefaults.standard.object(forKey: "customCityLng") as? Double,
           lat != 0 || lng != 0 {
            // Stored zone wins (set when the city was picked); older
            // installs derive it from the city name, and "my location"
            // derives to the device zone.
            let stored = UserDefaults.standard.string(forKey: "customCityTimeZoneID")
            let tzID = stored.flatMap { TimeZone(identifier: $0) != nil ? $0 : nil }
                ?? CityPreset.timeZoneID(forCityName: name)
            return CityPreset(name: name, latitude: lat, longitude: lng, timeZoneID: tzID)
        }
        let name = UserDefaults.standard.string(forKey: "cityName") ?? CityPreset.cairo.name
        return CityPreset.all.first(where: { $0.name == name }) ?? .cairo
    }
    static var calculator: PrayerCalculator {
        let method = CalculationMethod(rawValue: UserDefaults.standard.string(forKey: "method") ?? "") ?? .egyptian
        let madhab = AsrMadhab(rawValue: UserDefaults.standard.string(forKey: "madhab") ?? "") ?? .standard
        let adjust = max(-30, min(30, UserDefaults.standard.integer(forKey: "minuteAdjust")))
        return PrayerCalculator(latitude: city.latitude, longitude: city.longitude,
                                method: method, madhab: madhab,
                                timeZone: city.timeZone,
                                minuteAdjustment: adjust)
    }
}

extension Prayer {
    /// Prayer name in the chosen app language (Arabic name stays in Arabic).
    var localizedName: String {
        let v = L10n.t(rawValue)
        return v == rawValue ? name : v
    }
}

/// City/country display names follow the app language (Arabic names stay
/// in Arabic/Urdu; transliterated otherwise). Stored names stay Arabic.
enum CityNames {
    static let map: [String: String] = [
        "القاهرة": "Cairo", "الإسكندرية": "Alexandria", "مكة المكرمة": "Makkah",
        "المدينة المنورة": "Madinah", "الرياض": "Riyadh", "دبي": "Dubai",
        "أبوظبي": "Abu Dhabi", "الكويت": "Kuwait City", "الدوحة": "Doha",
        "عمّان": "Amman", "القدس": "Jerusalem", "موقعي الحالي": "My location", "إسطنبول": "Istanbul",
        "لندن": "London", "مصر": "Egypt", "السعودية": "Saudi Arabia",
        "الإمارات": "UAE", "قطر": "Qatar", "الأردن": "Jordan",
        "فلسطين": "Palestine", "تركيا": "Türkiye", "بريطانيا": "United Kingdom"
    ]
    static func display(_ ar: String) -> String {
        (L10n.lang == "ar" || L10n.lang == "ur") ? ar : (map[ar] ?? ar)
    }
}
extension CalculationMethod {
    var localizedName: String {
        let v = L10n.t("method_\(rawValue)")
        return v.hasPrefix("method_") ? name : v
    }
}
