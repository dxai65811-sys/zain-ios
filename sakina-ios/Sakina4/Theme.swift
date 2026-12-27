import SwiftUI
import UIKit

/// Website palette, complete, light and dark (ألوان الموقع بالكامل):
/// light --app-bg #FAF6EC, --card #FFFFFF, --ink #14231D, --muted #6D7A72,
/// --line #E7E2D4, --soft #EEF4EE; dark --app-bg #071A13, --card #10241C,
/// --ink #F2EFE4, --muted #9DB3A7, --line #1E3A2F, --soft #0D2A20;
/// --emerald #07503C, --emerald2 #0A6B50, --gold #C9972F, --gold2 #E3B34E,
/// --violet #5B4BC4. The modern («البسيط») ground is #F8F7F3 / #0A100D.
/// Cached reads of the two defaults consulted on nearly every
/// render (accent theme per colour, font family per font).
/// Invalidated by UserDefaults.didChangeNotification, which fires
/// for AppStorage writes in-process, so a settings change is
/// reflected on the next render without re-reading defaults
/// hundreds of times per frame (build 94).
enum DefaultsCache {
    private static let lock = NSLock()
    private static var accentValue: String?
    private static var fontValue: String?
    /// City/calculator (build 98 smoothness): Prefs.city was
    /// 4-5 defaults reads plus a preset search, and
    /// Prefs.calculator 3 more, on EVERY PrayerDayCache /
    /// Fmt call — including the per-second countdown leaf
    /// and every prayer row in body. Same invalidation as
    /// accent/font, so a city/method change is seen on the
    /// next render.
    private static var generic: [String: Any] = [:]
    private static var cityValue: CityPreset?
    private static var calculatorValue: PrayerCalculator?
    private static var observer: NSObjectProtocol?
    private static func ensureObserver() {
        guard observer == nil else { return }
        // Build 106 settings repair, before the observer is
        // registered so its defaults writes cannot re-enter
        // this cache. First touch is the intro/RootView
        // render, i.e. before any page reads the repaired
        // switches for real. Idempotent; see below.
        SettingsRepair106.runOnce()
        observer = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil, queue: nil) { _ in
            lock.lock()
            accentValue = nil
            fontValue = nil
            generic.removeAll()
            cityValue = nil
            calculatorValue = nil
            lock.unlock()
        }
    }
    /// Generic cached read for body-path defaults (build 99).
    static func int(_ key: String) -> Int {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let hit = generic[key] as? Int { return hit }
        let value = UserDefaults.standard.integer(forKey: key)
        generic[key] = value
        return value
    }
    /// Build 107: bool/double joins int/string so body-path
    /// reads (bells, done flags, counters) share the one
    /// cache instead of hitting UserDefaults per row.
    static func bool(_ key: String, default fallback: Bool = false) -> Bool {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let hit = generic[key] as? Bool { return hit }
        let value = UserDefaults.standard.object(forKey: key) as? Bool
            ?? fallback
        generic[key] = value
        return value
    }
    static func double(_ key: String) -> Double {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let hit = generic[key] as? Double { return hit }
        let value = UserDefaults.standard.double(forKey: key)
        generic[key] = value
        return value
    }
    static func string(_ key: String) -> String? {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let hit = generic[key] as? String { return hit }
        let value = UserDefaults.standard.string(forKey: key)
        if let value { generic[key] = value }
        return value
    }
    static func city(_ build: () -> CityPreset) -> CityPreset {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let cityValue { return cityValue }
        let value = build()
        cityValue = value
        return value
    }
    static func calculator(
        _ build: () -> PrayerCalculator) -> PrayerCalculator {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let calculatorValue { return calculatorValue }
        let value = build()
        calculatorValue = value
        return value
    }
    static var accent: String {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let accentValue { return accentValue }
        let value = UserDefaults.standard.string(forKey: "accentTheme")
            ?? "emerald"
        accentValue = value
        return value
    }
    static var fontFamily: String {
        lock.lock(); defer { lock.unlock() }
        ensureObserver()
        if let fontValue { return fontValue }
        let value = UserDefaults.standard.string(forKey: "fontFamily")
            ?? "default"
        fontValue = value
        return value
    }
}

enum Theme {
    static func hex(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
    /// Colour theme chosen in «المظهر» applies app-wide (website
    /// system): emerald+gold default, black+gold, calm navy.
    static var accent: String { DefaultsCache.accent }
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
    /// Chosen interface (build 106): «البسيط» is the default
    /// and its identity now applies APP-WIDE — every tab page,
    /// sheet and settings page shares the same ground/card/
    /// line/soft, not Home alone. Before 106 only Home (and
    /// the RootView ground behind it) used the simple ground
    /// while Prayer/Mushaf/Adhkar/Settings stayed on the
    /// distinctive cream, so «البسيط» read as a Home-only skin.
    static var isSimpleInterface: Bool {
        (DefaultsCache.string("interface") ?? "simple") != "distinctive"
    }
    /// One corner radius for page cards across the app
    /// (build 106 unification; rows/tiles keep their own).
    static let cardRadius: CGFloat = 20
    /// Page ground for an interface, named honestly:
    /// simple = modern #F8F7F3 / #0A100D; distinctive =
    /// website cream/green, following the accent theme.
    static func pageGround(_ scheme: ColorScheme, simple: Bool) -> Color {
        if simple {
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
    /// Legacy entry point kept for call sites outside this
    /// file. WARNING, inverted name: the `distinctive:` flag
    /// historically meant the SIMPLE (modern) ground — Home
    /// passed `distinctive: !distinctive` and Ramadan passed
    /// `true` for a simple-looking page. The flag is now
    /// ignored: the ground always follows the interface the
    /// user actually chose, on every page. New code should
    /// call pageGround(_:simple:) or bg(_:) with no flag.
    static func bg(_ scheme: ColorScheme, distinctive: Bool = false) -> Color {
        pageGround(scheme, simple: isSimpleInterface)
    }
    static func card(_ scheme: ColorScheme) -> Color {
        if isSimpleInterface {
            return scheme == .dark ? hex(0x15, 0x1d, 0x18) : Color.white
        }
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
        if isSimpleInterface {
            return scheme == .dark ? hex(0x22, 0x30, 0x2a) : hex(0xe6, 0xe4, 0xda)
        }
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
        if isSimpleInterface {
            return scheme == .dark ? hex(0x12, 0x20, 0x19) : hex(0xef, 0xf3, 0xee)
        }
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
    static var family: String { DefaultsCache.fontFamily }
    /// Mirror font table (build 92): each family is a
    /// (design, weight, width) triple so families actually differ
    /// from each other instead of collapsing to three designs.
    /// Width rides in the UIFont descriptor (UIFont.Width, iOS 16+)
    /// because AppFont returns a Font — the .fontWidth view
    /// modifier would need every call site changed; `width` below
    /// exposes the same value for callers that want the modifier.
    private struct Spec {
        let design: Font.Design
        let weight: Font.Weight
        var width: UIFont.Width = .standard
        var quranDelta: CGFloat = 0
        /// Qur'an/display designs when they differ from the
        /// interface design (build 106 default below).
        var quranDesign: Font.Design? = nil
        var displayDesign: Font.Design? = nil
    }
    private static var spec: Spec {
        switch family {
        case "serif": return Spec(design: .serif, weight: .semibold)
        case "rounded": return Spec(design: .rounded, weight: .regular)
        case "georgia": return Spec(design: .serif, weight: .light, quranDelta: 2)
        case "palatino": return Spec(design: .serif, weight: .medium)
        case "avenir": return Spec(design: .default, weight: .medium, width: .expanded)
        case "helvetica": return Spec(design: .default, weight: .light)
        case "times": return Spec(design: .serif, weight: .regular, width: .condensed)
        case "courier": return Spec(design: .monospaced, weight: .regular)
        case "heavy": return Spec(design: .default, weight: .heavy)
        // Default (build 106): website-like — clean system
        // sans for the interface (the site's Arabic is a
        // geometric sans; no font is embedded, so this is
        // the honest on-device equivalent), rounded for
        // display headings/numerals, serif ONLY for Qur'an
        // text. Before 106 the default was system serif
        // everywhere, which matched neither the website
        // nor its own Fonts-page description.
        default: return Spec(design: .default, weight: .regular,
                             quranDesign: .serif,
                             displayDesign: .rounded)
        }
    }
    static var design: Font.Design { spec.design }
    static var width: Font.Width {
        switch family {
        case "avenir": return .expanded
        case "times": return .condensed
        default: return .standard
        }
    }
    private static func rank(_ weight: Font.Weight) -> Int {
        switch weight {
        case .ultraLight: return 0
        case .thin: return 1
        case .light: return 2
        case .medium: return 4
        case .semibold: return 5
        case .bold: return 6
        case .heavy: return 7
        case .black: return 8
        default: return 3
        }
    }
    /// Family weight is a floor: ui/display text is bumped up to
    /// at least the table weight, never lightened below what the
    /// caller asked for (a bold heading stays bold in Georgia).
    private static func bumped(_ caller: Font.Weight) -> Font.Weight {
        rank(spec.weight) > rank(caller) ? spec.weight : caller
    }
    /// Sized interface text in the chosen design. An explicitly passed
    /// design (e.g. .rounded numerals) still wins.
    /// Build 92 (BIG15): sizes scale with Dynamic Type instead of
    /// being fixed points — .system(size:) ignores the user's text
    /// size entirely. Scaling is capped by tier so display sizes
    /// and fixed tiles don't explode at accessibility sizes.
    /// Build 95 raised the caps (1.6/1.4/1.2 was barely above the
    /// default and ignored accessibility sizes): ≤17pt caps at
    /// 2.0×, ≤28pt at 1.7×, larger at 1.4×. Build 98 (SMALL5)
    /// raised again — 2.0× still clipped body text well below
    /// the largest accessibility sizes: ≤17pt 2.8×, ≤28pt
    /// 2.3×, larger 1.8×. Caps remain only so display sizes
    /// and fixed tiles do not explode; text containers in the
    /// pages wrap (lineLimit raised) instead of truncating.
    /// RootView re-renders on dynamicTypeSize change so these
    /// UIFont-backed fonts refresh live.
    static func ui(size: CGFloat, weight: Font.Weight = .regular,
                   design: Font.Design? = nil) -> Font {
        // Explicit design (rounded numerals) keeps standard width;
        // family design carries the table width + weight floor.
        scaled(size: size, weight: bumped(weight),
               design: design ?? spec.design,
               width: design == nil ? spec.width : .standard)
    }
    // Build 98 (MED8): cache built fonts — scaled() ran
    // UIFont+descriptor+UIFontMetrics on every render.
    private static var fontCache: [String: Font] = [:]
    private static let fontCacheLock = NSLock()
    static func scaled(size: CGFloat, weight: Font.Weight,
                       design: Font.Design,
                       width: UIFont.Width = .standard) -> Font {
        let cacheKey = "\(size)|\(weight)|\(design)|\(width)|\(UIApplication.shared.preferredContentSizeCategory.rawValue)"
        fontCacheLock.lock()
        if let hit = fontCache[cacheKey] {
            fontCacheLock.unlock()
            return hit
        }
        fontCacheLock.unlock()
        let built = buildScaled(size: size, weight: weight,
                                design: design, width: width)
        fontCacheLock.lock()
        if fontCache.count > 512 { fontCache.removeAll() }
        fontCache[cacheKey] = built
        fontCacheLock.unlock()
        return built
    }
    private static func buildScaled(size: CGFloat, weight: Font.Weight,
                       design: Font.Design,
                       width: UIFont.Width = .standard) -> Font {
        let uiWeight: UIFont.Weight
        switch weight {
        case .ultraLight: uiWeight = .ultraLight
        case .thin: uiWeight = .thin
        case .light: uiWeight = .light
        case .medium: uiWeight = .medium
        case .semibold: uiWeight = .semibold
        case .bold: uiWeight = .bold
        case .heavy: uiWeight = .heavy
        case .black: uiWeight = .black
        default: uiWeight = .regular
        }
        var font = UIFont.systemFont(ofSize: size, weight: uiWeight, width: width)
        let uiDesign: UIFontDescriptor.SystemDesign?
        switch design {
        case .rounded: uiDesign = .rounded
        case .serif: uiDesign = .serif
        case .monospaced: uiDesign = .monospaced
        default: uiDesign = nil
        }
        if let uiDesign,
           let descriptor = font.fontDescriptor.withDesign(uiDesign) {
            font = UIFont(descriptor: descriptor, size: size)
        }
        let cap: CGFloat = size <= 17 ? 2.8 : size <= 28 ? 2.3 : 1.8
        let style: UIFont.TextStyle = size <= 12 ? .caption1
            : size <= 15 ? .subheadline
            : size <= 20 ? .body
            : size <= 28 ? .title3 : .largeTitle
        return Font(UIFontMetrics(forTextStyle: style)
            .scaledFont(for: font, maximumPointSize: size * cap))
    }
    /// Display headings: table design/width, weight bumped to at
    /// least the table weight (caller bold is preserved).
    static func display(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        scaled(size: size, weight: bumped(weight),
               design: spec.displayDesign ?? spec.design, width: spec.width)
    }
    /// Qur'an text: exact table weight/design/width, Georgia +2pt.
    static func quran(size: CGFloat) -> Font {
        scaled(size: size + spec.quranDelta, weight: spec.weight,
               design: spec.quranDesign ?? spec.design, width: spec.width)
    }
    /// Mushaf reader text at the user's chosen size EXACTLY: the
    /// reader's own 16-40pt control is its accessibility size, so
    /// Dynamic Type scaling on top double-scaled it (build 95
    /// audit, small #10) — 24pt chosen rendered ~34pt at large
    /// system sizes and the slider stopped meaning what it said.
    static func quranExact(size: CGFloat) -> Font {
        // Same cache as scaled(): reader chunks call this
        // per chunk/ayah row in body (build 98 smoothness).
        let cacheKey = "exact|\(family)|\(size)"
        fontCacheLock.lock()
        if let hit = fontCache[cacheKey] {
            fontCacheLock.unlock()
            return hit
        }
        fontCacheLock.unlock()
        let built = buildQuranExact(size: size)
        fontCacheLock.lock()
        if fontCache.count > 512 { fontCache.removeAll() }
        fontCache[cacheKey] = built
        fontCacheLock.unlock()
        return built
    }
    private static func buildQuranExact(size: CGFloat) -> Font {
        let uiWeight: UIFont.Weight
        switch spec.weight {
        case .light: uiWeight = .light
        case .medium: uiWeight = .medium
        case .semibold: uiWeight = .semibold
        case .bold: uiWeight = .bold
        case .heavy: uiWeight = .heavy
        default: uiWeight = .regular
        }
        var font = UIFont.systemFont(ofSize: size + spec.quranDelta,
                                     weight: uiWeight, width: spec.width)
        let uiDesign: UIFontDescriptor.SystemDesign?
        switch spec.quranDesign ?? spec.design {
        case .rounded: uiDesign = .rounded
        case .serif: uiDesign = .serif
        case .monospaced: uiDesign = .monospaced
        default: uiDesign = nil
        }
        if let uiDesign,
           let descriptor = font.fontDescriptor.withDesign(uiDesign) {
            font = UIFont(descriptor: descriptor,
                          size: size + spec.quranDelta)
        }
        return Font(font)
    }
}

/// Haptics gate (build 92, SMALL-motion6 decision): Reduce Motion
/// — system or the app's reduce-all — also silences haptics, not
/// just motion. A user who asked the system for less sensory
/// motion should not get a buzz on every press/counter tap; the
/// haptics switch alone re-enables them only when Reduce Motion
/// is off. Centralised here so every call site inherits it.
func haptic(_ on: Bool) {
    if on && MotionPrefs.hapticsOn && !MotionPrefs.reduceAll {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

struct SectionTitle: View {
    let title: String
    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(Theme.gold).frame(width: 8, height: 8).rotationEffect(.degrees(45))
                .accessibilityHidden(true)
            Text(title).font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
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
    /// Tile grows with Dynamic Type (capped 1.35×) so the glyph
    /// never overflows a fixed tile at accessibility sizes.
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1
    private var tile: CGFloat { size * min(scale, 1.35) }
    var body: some View {
        Group {
            if gradient {
                RoundedRectangle(cornerRadius: tile * 0.28)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: tile, height: tile)
                    .overlay(AnimatedSymbol(symbol: symbol).font(.system(size: tile * 0.48, weight: .semibold)).foregroundStyle(.white))
            } else {
                Circle()
                    .fill((colors.first ?? Theme.emerald).opacity(scheme == .dark ? 0.22 : 0.13))
                    .frame(width: tile, height: tile)
                    .overlay(
                        AnimatedSymbol(symbol: symbol)
                            .font(.system(size: tile * 0.46, weight: .regular))
                            .foregroundStyle(scheme == .dark
                                             ? Color.white.opacity(0.85)
                                             : (colors.first ?? Theme.emerald))
                    )
            }
        }
        .accessibilityHidden(true)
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

/// Triple gold crescent with a gentle tilt sway (crescent
/// switch). Build 92: the blurred glow circle rotating with the
/// crescent forced an offscreen blur pass every frame
/// (MED-motion5) — replaced by a static radial gradient; shadow
/// radius 10→6. The sway pauses IMMEDIATELY under a sheet and
/// snaps to rest (BIG2): sleeps are interruptible and the task
/// restarts on cover, instead of finishing a ~5.2s cycle unseen.
/// Sheet content (sheetDepth ≥ depth) keeps swaying.
struct TripleCrescent: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var sheets = SheetMonitor.shared
    @AppStorage("motionCrescent") private var crescentOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @State private var angle: Double = 0
    @State private var retained = false
    @State private var onScreen = false
    private var covered: Bool { sheets.depth > sheetDepth }
    /// Everything except sheet coverage: while false this view
    /// does not retain the sheet monitor at all (no poll for a
    /// crescent that cannot move).
    private var baseEnabled: Bool {
        crescentOn && !reduceAll && !systemReduce && envActive
            && scenePhase == .active && onScreen
    }
    private var active: Bool { baseEnabled && !covered }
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
        .rotationEffect(.degrees(angle))
        .background(
            Circle()
                .fill(RadialGradient(colors: [Theme.gold.opacity(0.35), .clear],
                                     center: .center, startRadius: 4, endRadius: 34))
                .frame(width: 68, height: 68)
        )
        .shadow(color: Theme.gold.opacity(0.45), radius: 6)
        .accessibilityHidden(true)
        .viewportVisibilityGate($onScreen)
        .onDisappear {
            onScreen = false
            if retained { retained = false; sheets.release() }
        }
        .task(id: "\(active)-\(baseEnabled)") {
            if baseEnabled && !retained {
                retained = true; sheets.retain()
            } else if !baseEnabled && retained {
                retained = false; sheets.release()
            }
            angle = 0
            guard active else { return }
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 2.2)) { angle = 4 }
                guard await MotionPrefs.sleepUnlessCovered(seconds: 2.2,
                                                           ownDepth: sheetDepth)
                else { break }
                withAnimation(.easeInOut(duration: 2.2)) { angle = -4 }
                guard await MotionPrefs.sleepUnlessCovered(seconds: 2.2,
                                                           ownDepth: sheetDepth)
                else { break }
            }
            angle = 0
        }
    }
}

/// Rolling counter number. Build 92 (MED-motion10): .32s roll
/// (was .55s, so rapid taps stacked rolls), monospaced digits so
/// the width never jitters layout, Dynamic Type via AppFont.
struct RollingNumber: View {
    let value: Int
    var size: CGFloat = 24
    var body: some View {
        Text(L10n.num(value))
            .font(AppFont.ui(size: size, weight: .bold, design: .rounded))
            .monospacedDigit()
            .contentTransition(MotionPrefs.rolling ? .numericText() : .identity)
            .animation(MotionPrefs.rolling
                       ? .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.32) : nil,
                       value: value)
    }
}

/// Per-second countdown LEAF (build 92, BIG3): only this text
/// re-renders each second — not the whole card — and the
/// TimelineView is removed entirely while the page is inactive
/// (intro up / other tab), a sheet covers it, or the app is not
/// active, so no per-second work runs unseen. Static text is
/// shown in that state and refreshes on return. Call sites with
/// a whole-card TimelineView should swap their countdown text
/// for this leaf (see report).
struct CountdownText: View {
    let target: Date
    var size: CGFloat = 24
    var weight: Font.Weight = .bold
    @Environment(\.pageIsActive) private var pageIsActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var retained = false
    private var live: Bool {
        pageIsActive && scenePhase == .active && sheets.depth <= sheetDepth
    }
    var body: some View {
        Group {
            if live {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    label(Fmt.countdown(target.timeIntervalSince(context.date)))
                }
            } else {
                label(Fmt.countdown(target.timeIntervalSinceNow))
            }
        }
        // Retain the sheet monitor only while this leaf could
        // be live; an inactive page's countdown starts no poll.
        .task(id: "\(pageIsActive)-\(scenePhase == .active)") {
            let needed = pageIsActive && scenePhase == .active
            if needed && !retained {
                retained = true; sheets.retain()
            } else if !needed && retained {
                retained = false; sheets.release()
            }
        }
        .onDisappear {
            if retained { retained = false; sheets.release() }
        }
    }
    private func label(_ text: String) -> some View {
        Text(text)
            .font(AppFont.ui(size: size, weight: weight, design: .rounded))
            .monospacedDigit()
    }
}

/// Next-prayer countdown leaf: the prayer calculation itself is
/// inside the leaf, so per-second ticks never rebuild the card
/// or rerun card-level prayer maths (BIG3). Same pause rules as
/// CountdownText.
struct PrayerCountdownText: View {
    var size: CGFloat = 24
    var weight: Font.Weight = .bold
    @Environment(\.pageIsActive) private var pageIsActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var sheets = SheetMonitor.shared
    @State private var retained = false
    private var live: Bool {
        pageIsActive && scenePhase == .active && sheets.depth <= sheetDepth
    }
    var body: some View {
        Group {
            if live {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    label(at: context.date)
                }
            } else {
                label(at: Date())
            }
        }
        // Retain the sheet monitor only while this leaf could
        // be live; an inactive page's countdown starts no poll.
        .task(id: "\(pageIsActive)-\(scenePhase == .active)") {
            let needed = pageIsActive && scenePhase == .active
            if needed && !retained {
                retained = true; sheets.retain()
            } else if !needed && retained {
                retained = false; sheets.release()
            }
        }
        .onDisappear {
            if retained { retained = false; sheets.release() }
        }
    }
    private func label(at date: Date) -> some View {
        let next = PrayerDayCache.nextAndPrevious(at: date).next
        return Text(Fmt.countdown(next.1.timeIntervalSince(date)))
            .font(AppFont.ui(size: size, weight: weight, design: .rounded))
            .monospacedDigit()
    }
}

final class ToastCenter: ObservableObject {
    struct Toast: Identifiable { let id = UUID(); let text: String; let icon: String; let undo: (() -> Void)? }
    @Published var stack: [Toast] = []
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
            withAnimation(.timingCurve(0.32, 0.9, 0.3, 1, duration: 0.27)) {
                stack.removeAll { $0.id == id }
            }
        } else {
            stack.removeAll { $0.id == id }
        }
    }
}

/// Sonner-style stack: newest at the bottom, older items scaled
/// .96/step behind it, rise 16pt in .34s (toastCurve, website
/// enter), exit .27s — asymmetric transition so the exit keeps
/// .27 even when a toast is trimmed by a newer one arriving
/// under the .34 enter animation.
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
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                            .buttonStyle(PressMotionStyle())
                    }
                    Button { toasts.dismiss(toast.id) } label: {
                        Image(systemName: "xmark").font(.caption.bold())
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressMotionStyle())
                    .accessibilityLabel(biText("إغلاق", "Close"))
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(Color.black.opacity(0.85)).clipShape(RoundedRectangle(cornerRadius: 18))
                .scaleEffect(1 - CGFloat(depth) * 0.04)
                .opacity(depth == 0 ? 1 : 0.88)
                .transition(MotionPrefs.on("motionToasts")
                            ? .asymmetric(
                                insertion: .offset(y: 16)
                                    .combined(with: .opacity)
                                    .animation(MotionPrefs.toastCurve),
                                removal: .offset(y: 16)
                                    .combined(with: .opacity)
                                    .animation(.timingCurve(
                                        0.32, 0.9, 0.3, 1, duration: 0.27)))
                            : .identity)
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
    private static let cacheLock = NSLock()
    private static func formatter(_ kind: String, _ build: (DateFormatter) -> Void) -> DateFormatter {
        let tz = Prefs.city.timeZone
        let key = kind + "|" + L10n.lang + "|" + tz.identifier
        cacheLock.lock()
        defer { cacheLock.unlock() }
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
        DefaultsCache.city {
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
    }
    static var calculator: PrayerCalculator {
        // City resolved BEFORE the calculator cache lock:
        // DefaultsCache.city takes the same lock.
        let city = self.city
        return DefaultsCache.calculator {
            let method = CalculationMethod(rawValue: UserDefaults.standard.string(forKey: "method") ?? "") ?? .egyptian
            let madhab = AsrMadhab(rawValue: UserDefaults.standard.string(forKey: "madhab") ?? "") ?? .standard
            let adjust = max(-30, min(30, UserDefaults.standard.integer(forKey: "minuteAdjust")))
            return PrayerCalculator(latitude: city.latitude, longitude: city.longitude,
                                    method: method, madhab: madhab,
                                    timeZone: city.timeZone,
                                    minuteAdjustment: adjust)
        }
    }
}

extension Prayer {
    /// Prayer name in the chosen app language (Arabic name stays in Arabic).
    var localizedName: String {
        let v = L10n.t(rawValue)
        return v == rawValue ? name : v
    }
}

/// City/country display names follow the app language (Arabic names
/// stay in Arabic/Urdu; localised otherwise, build 94 — previously
/// every non-Arabic language got the English transliteration and
/// preset cities beyond the first few leaked Arabic). Stored names
/// stay Arabic. Unknown custom names pass through unchanged.
enum CityNames {
    /// ar -> [en, tr, fr, id, ms]
    static let table: [String: [String]] = [
        "القاهرة": ["Cairo", "Kahire", "Le Caire", "Kairo", "Kaherah"],
        "الجيزة": ["Giza", "Gize", "Gizeh", "Giza", "Giza"],
        "الإسكندرية": ["Alexandria", "İskenderiye", "Alexandrie", "Iskandariyah", "Iskandariah"],
        "المنصورة": ["Mansoura", "Mansura", "Mansourah", "Mansoura", "Mansoura"],
        "طنطا": ["Tanta", "Tanta", "Tanta", "Tanta", "Tanta"],
        "أسيوط": ["Asyut", "Asyut", "Assiout", "Asyut", "Asyut"],
        "الأقصر": ["Luxor", "Luksor", "Louxor", "Luxor", "Luxor"],
        "أسوان": ["Aswan", "Asvan", "Assouan", "Aswan", "Aswan"],
        "مكة المكرمة": ["Makkah", "Mekke", "La Mecque", "Mekkah", "Makkah"],
        "المدينة المنورة": ["Madinah", "Medine", "Médine", "Madinah", "Madinah"],
        "الرياض": ["Riyadh", "Riyad", "Riyad", "Riyadh", "Riyadh"],
        "جدة": ["Jeddah", "Cidde", "Djeddah", "Jeddah", "Jeddah"],
        "دبي": ["Dubai", "Dubai", "Dubaï", "Dubai", "Dubai"],
        "أبوظبي": ["Abu Dhabi", "Abu Dabi", "Abou Dabi", "Abu Dhabi", "Abu Dhabi"],
        "الكويت": ["Kuwait City", "Kuveyt", "Koweït", "Kota Kuwait", "Bandar Kuwait"],
        "الدوحة": ["Doha", "Doha", "Doha", "Doha", "Doha"],
        "عمّان": ["Amman", "Amman", "Amman", "Amman", "Amman"],
        "القدس": ["Jerusalem", "Kudüs", "Jérusalem", "Yerusalem", "Baitulmaqdis"],
        "موقعي الحالي": ["My location", "Konumum", "Ma position", "Lokasi saya", "Lokasi saya"],
        "إسطنبول": ["Istanbul", "İstanbul", "Istanbul", "Istanbul", "Istanbul"],
        "لندن": ["London", "Londra", "Londres", "London", "London"],
        "مصر": ["Egypt", "Mısır", "Égypte", "Mesir", "Mesir"],
        "السعودية": ["Saudi Arabia", "Suudi Arabistan", "Arabie saoudite", "Arab Saudi", "Arab Saudi"],
        "الإمارات": ["UAE", "BAE", "Émirats arabes unis", "UEA", "UAE"],
        "قطر": ["Qatar", "Katar", "Qatar", "Qatar", "Qatar"],
        "الأردن": ["Jordan", "Ürdün", "Jordanie", "Yordania", "Jordan"],
        "فلسطين": ["Palestine", "Filistin", "Palestine", "Palestina", "Palestin"],
        "تركيا": ["Türkiye", "Türkiye", "Turquie", "Turki", "Turkiye"],
        "بريطانيا": ["United Kingdom", "Birleşik Krallık", "Royaume-Uni", "Britania Raya", "United Kingdom"],
    ]
    static func display(_ ar: String) -> String {
        if L10n.lang == "ar" || L10n.lang == "ur" { return ar }
        guard let names = table[ar] else { return ar }
        switch L10n.lang {
        case "tr": return names[1]
        case "fr": return names[2]
        case "id": return names[3]
        case "ms": return names[4]
        default: return names[0]
        }
    }
}
extension CalculationMethod {
    var localizedName: String {
        let v = L10n.t("method_\(rawValue)")
        return v.hasPrefix("method_") ? name : v
    }
}

/// Settings repair migration (build 106), run exactly once
/// on update. Dx's phone reached 105 with motion switches
/// stored OFF (older builds / the v94 fill-missing-only
/// migration never repaired stored-off values) and a dark/
/// system appearance, while the website defaults are
/// motion ON and light. This forces, once: every motion
/// switch ON, reduce-all OFF, haptics ON, appearance
/// light, and a valid interface value (a deliberate
/// «المميز» choice is NOT reset — only missing/invalid
/// values become «البسيط», the default). After this run
/// every switch is the user's again. System Reduce Motion
/// is still respected everywhere regardless.
///
/// Done-marker: defaults flag + marker files in Application
/// Support and Documents (same pattern as the v95 repair),
/// so a full data reset — which wipes defaults but neither
/// directory — cannot re-arm the force-on. SettingsPages
/// reset/restore also preserve the flag. Marker files are
/// written off the launch path; the flag is set first, so
/// even a kill before the file write cannot re-run the
/// repair in this install (only a reset in that window
/// could, and reset preserves the flag).
enum SettingsRepair106 {
    static let flagKey = "settingsRepairV106"
    private static var markerURLs: [URL] {
        [.applicationSupportDirectory, .documentDirectory].compactMap {
            FileManager.default.urls(for: $0, in: .userDomainMask).first?
                .appendingPathComponent("settingsRepairV106.done")
        }
    }
    private static var done: Bool {
        if UserDefaults.standard.bool(forKey: flagKey) { return true }
        return markerURLs.contains {
            FileManager.default.fileExists(atPath: $0.path)
        }
    }
    static func runOnce() {
        let defaults = UserDefaults.standard
        guard !done else {
            // Marker survived a reset that wiped the flag:
            // restore the flag copy WITHOUT touching switches.
            if !defaults.bool(forKey: flagKey) {
                defaults.set(true, forKey: flagKey)
            }
            return
        }
        defaults.set(true, forKey: flagKey)
        for key in ["motionPage", "motionScroll", "motionEntrance",
                    "motionIcons", "motionCrescent", "motionRolling",
                    "motionCarousel", "motionDrag", "motionFloating",
                    "motionPress", "motionToasts", "motionAudio",
                    "motionReveal", "motionBarHide", "motionCompass",
                    "motionAyahFollow", "haptics"] {
            defaults.set(true, forKey: key)
        }
        defaults.set(false, forKey: "motionReduceAll")
        // Website default appearance is light; repair the
        // old dark/system default once (re-pickable anytime
        // in Settings > Appearance / Interface).
        if defaults.string(forKey: "appearance") != "light" {
            defaults.set("light", forKey: "appearance")
        }
        let interface = defaults.string(forKey: "interface")
        if interface != "simple" && interface != "distinctive" {
            defaults.set("simple", forKey: "interface")
        }
        let urls = markerURLs
        DispatchQueue.global(qos: .utility).async {
            for url in urls {
                try? FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(),
                    withIntermediateDirectories: true)
                try? Data("done".utf8).write(to: url, options: .atomic)
            }
        }
    }
}
