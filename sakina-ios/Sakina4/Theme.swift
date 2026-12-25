import SwiftUI
import UIKit

enum Theme {
    static let emerald = Color(red: 0.05, green: 0.42, blue: 0.32)
    static let emeraldDeep = Color(red: 0.02, green: 0.26, blue: 0.20)
    static let gold = Color(red: 0.78, green: 0.60, blue: 0.22)
    static let goldLight = Color(red: 0.95, green: 0.80, blue: 0.42)
    static func bg(_ scheme: ColorScheme, distinctive: Bool) -> Color {
        if distinctive { return scheme == .dark ? Color(red: 0.03, green: 0.05, blue: 0.04) : Color(red: 0.96, green: 0.94, blue: 0.89) }
        return scheme == .dark ? Color(red: 0.05, green: 0.07, blue: 0.06) : Color(red: 0.97, green: 0.98, blue: 0.97)
    }
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.07) : Color.white
    }
}

/// Chosen font family, applied for real to Qur'an/verse/dhikr text.
enum AppFont {
    static func quran(size: CGFloat) -> Font {
        switch UserDefaults.standard.string(forKey: "fontFamily") ?? "default" {
        case "rounded": return .system(size: size, design: .rounded)
        case "serif": return .system(size: size, design: .serif)
        default: return .system(size: size, design: .serif)
        }
    }
}

func haptic(_ on: Bool) {
    if on { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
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
                .overlay(AnimatedSymbol(symbol: symbol)
                    .font(.system(size: size * 0.46, weight: .regular))
                    .foregroundStyle(colors.first ?? Theme.emerald))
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
        .rotationEffect(.degrees(MotionPrefs.crescent ? (tilt ? 5 : -5) : 0))
        .animation(MotionPrefs.crescent
                   ? .easeInOut(duration: 2.6).repeatForever(autoreverses: true) : nil, value: tilt)
        .onAppear { if MotionPrefs.crescent { tilt = true } }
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
            .animation(MotionPrefs.rolling ? .spring(response: 0.4, dampingFraction: 0.8) : nil, value: value)
    }
}

final class ToastCenter: ObservableObject {
    struct Toast: Identifiable { let id = UUID(); let text: String; let icon: String; let undo: (() -> Void)? }
    @Published var current: Toast?
    func show(_ text: String, icon: String = "checkmark.circle.fill", undo: (() -> Void)? = nil) {
        current = Toast(text: text, icon: icon, undo: undo)
        let id = current?.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { [weak self] in
            if self?.current?.id == id { self?.current = nil }
        }
    }
}

struct ToastOverlay: View {
    @ObservedObject var toasts: ToastCenter
    @AppStorage("motionToasts") private var motionOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    var body: some View {
        if let toast = toasts.current {
            HStack(spacing: 10) {
                Image(systemName: toast.icon).foregroundStyle(Theme.goldLight)
                Text(toast.text).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                if let undo = toast.undo {
                    Button(L10n.t("undo")) { undo(); toasts.current = nil }
                        .font(.subheadline.bold()).foregroundStyle(Theme.goldLight)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(Color.black.opacity(0.85)).clipShape(Capsule())
            .padding(.bottom, 84)
            .transition((motionOn && !reduceAll) ? .move(edge: .bottom).combined(with: .opacity) : .opacity)
        }
    }
}

enum Fmt {
    static func time(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang); f.timeStyle = .short; f.dateStyle = .none
        return f.string(from: date)
    }
    static func countdown(_ seconds: TimeInterval) -> String {
        let safe = seconds.isFinite ? seconds : 0
        let s = max(0, min(Int(safe), 7 * 24 * 3600))
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
    static func hijri(_ date: Date) -> String {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: L10n.lang); f.dateStyle = .long
        return f.string(from: date)
    }
    static func gregorian(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang); f.dateStyle = .long
        return f.string(from: date)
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
            return CityPreset(name: name, latitude: lat, longitude: lng)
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
                                minuteAdjustment: adjust)
    }
}
