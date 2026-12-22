import SwiftUI
import UIKit

enum AppTheme: String, CaseIterable, Identifiable {
    case emerald    // زمردي
    case midnight   // ليلي
    case sand       // رملي
    case burgundy   // عنابي
    case blackGold  // أسود وذهبي
    case royalPurple // بنفسجي ملكي
    case ocean      // محيطي
    case rose       // وردي
    case sunset     // غروب
    case forest     // غابة
    case graphite   // جرافيت
    case crimson    // قرمزي
    case lavender   // لافندر
    case coffee     // قهوة
    case turquoise  // فيروزي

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
        case .emerald: return Color(red: 0.16, green: 0.72, blue: 0.55)
        case .midnight: return Color(red: 0.45, green: 0.55, blue: 1.0)
        case .sand: return Color(red: 0.85, green: 0.64, blue: 0.35)
        case .burgundy: return Color(red: 0.85, green: 0.40, blue: 0.50)
        case .blackGold: return Color(red: 0.92, green: 0.74, blue: 0.36)
        case .royalPurple: return Color(red: 0.62, green: 0.48, blue: 1.0)
        case .ocean: return Color(red: 0.2, green: 0.65, blue: 1.0)
        case .rose: return Color(red: 1.0, green: 0.45, blue: 0.65)
        case .sunset: return Color(red: 1.0, green: 0.55, blue: 0.25)
        case .forest: return Color(red: 0.35, green: 0.85, blue: 0.45)
        case .graphite: return Color(red: 0.75, green: 0.78, blue: 0.85)
        case .crimson: return Color(red: 1.0, green: 0.3, blue: 0.35)
        case .lavender: return Color(red: 0.8, green: 0.65, blue: 1.0)
        case .coffee: return Color(red: 0.85, green: 0.6, blue: 0.35)
        case .turquoise: return Color(red: 0.2, green: 0.9, blue: 0.85)
        }
    }

    /// لون التمييز الرئيسي للواجهة، يختلف بكل ثيم.
    var gold: Color {
        switch self {
        case .emerald, .sand, .blackGold, .coffee:
            return Color(red: 0.85, green: 0.68, blue: 0.35)
        default:
            return accent
        }
    }

    var style: ThemeStyle {
        switch self {
        case .emerald: return ThemeStyle(cornerScale: 1.0, borderWidth: 1, ornament: .stars, cardTint: 0.18)
        case .midnight: return ThemeStyle(cornerScale: 0.7, borderWidth: 1, ornament: .stars, cardTint: 0.25)
        case .sand: return ThemeStyle(cornerScale: 1.3, borderWidth: 1.5, ornament: .pattern, cardTint: 0.15)
        case .burgundy: return ThemeStyle(cornerScale: 0.5, borderWidth: 2, ornament: .pattern, cardTint: 0.20)
        case .blackGold: return ThemeStyle(cornerScale: 0.6, borderWidth: 2, ornament: .minimal, cardTint: 0.10)
        case .royalPurple: return ThemeStyle(cornerScale: 1.4, borderWidth: 1.5, ornament: .glow, cardTint: 0.30)
        case .ocean: return ThemeStyle(cornerScale: 1.6, borderWidth: 1, ornament: .waves, cardTint: 0.22)
        case .rose: return ThemeStyle(cornerScale: 1.8, borderWidth: 1, ornament: .glow, cardTint: 0.25)
        case .sunset: return ThemeStyle(cornerScale: 1.2, borderWidth: 1.5, ornament: .waves, cardTint: 0.28)
        case .forest: return ThemeStyle(cornerScale: 0.9, borderWidth: 1, ornament: .pattern, cardTint: 0.18)
        case .graphite: return ThemeStyle(cornerScale: 0.4, borderWidth: 1, ornament: .minimal, cardTint: 0.12)
        case .crimson: return ThemeStyle(cornerScale: 0.5, borderWidth: 2.5, ornament: .glow, cardTint: 0.30)
        case .lavender: return ThemeStyle(cornerScale: 1.9, borderWidth: 1, ornament: .stars, cardTint: 0.25)
        case .coffee: return ThemeStyle(cornerScale: 1.1, borderWidth: 1.5, ornament: .pattern, cardTint: 0.16)
        case .turquoise: return ThemeStyle(cornerScale: 1.5, borderWidth: 1, ornament: .waves, cardTint: 0.24)
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .emerald:
            return [Color(red: 0.02, green: 0.14, blue: 0.12),
                    Color(red: 0.03, green: 0.25, blue: 0.20),
                    Color(red: 0.01, green: 0.08, blue: 0.10)]
        case .midnight:
            return [Color(red: 0.03, green: 0.05, blue: 0.16),
                    Color(red: 0.10, green: 0.10, blue: 0.32),
                    Color(red: 0.02, green: 0.02, blue: 0.08)]
        case .sand:
            return [Color(red: 0.16, green: 0.10, blue: 0.05),
                    Color(red: 0.32, green: 0.20, blue: 0.09),
                    Color(red: 0.08, green: 0.05, blue: 0.03)]
        case .burgundy:
            return [Color(red: 0.16, green: 0.03, blue: 0.08),
                    Color(red: 0.34, green: 0.07, blue: 0.16),
                    Color(red: 0.07, green: 0.01, blue: 0.05)]
        case .royalPurple:
            return [Color(red: 0.1, green: 0.04, blue: 0.22),
                    Color(red: 0.28, green: 0.12, blue: 0.48),
                    Color(red: 0.04, green: 0.02, blue: 0.1)]
        case .ocean:
            return [Color(red: 0.01, green: 0.1, blue: 0.22),
                    Color(red: 0.02, green: 0.28, blue: 0.48),
                    Color(red: 0.0, green: 0.04, blue: 0.12)]
        case .rose:
            return [Color(red: 0.22, green: 0.04, blue: 0.12),
                    Color(red: 0.45, green: 0.1, blue: 0.25),
                    Color(red: 0.1, green: 0.01, blue: 0.06)]
        case .sunset:
            return [Color(red: 0.25, green: 0.08, blue: 0.02),
                    Color(red: 0.55, green: 0.22, blue: 0.05),
                    Color(red: 0.12, green: 0.03, blue: 0.01)]
        case .forest:
            return [Color(red: 0.02, green: 0.14, blue: 0.05),
                    Color(red: 0.05, green: 0.32, blue: 0.12),
                    Color(red: 0.01, green: 0.06, blue: 0.02)]
        case .graphite:
            return [Color(red: 0.08, green: 0.08, blue: 0.1),
                    Color(red: 0.2, green: 0.2, blue: 0.24),
                    Color(red: 0.03, green: 0.03, blue: 0.04)]
        case .crimson:
            return [Color(red: 0.22, green: 0.02, blue: 0.04),
                    Color(red: 0.48, green: 0.05, blue: 0.1),
                    Color(red: 0.1, green: 0.0, blue: 0.02)]
        case .lavender:
            return [Color(red: 0.14, green: 0.08, blue: 0.28),
                    Color(red: 0.32, green: 0.2, blue: 0.55),
                    Color(red: 0.06, green: 0.03, blue: 0.14)]
        case .coffee:
            return [Color(red: 0.14, green: 0.07, blue: 0.03),
                    Color(red: 0.32, green: 0.18, blue: 0.08),
                    Color(red: 0.06, green: 0.03, blue: 0.01)]
        case .turquoise:
            return [Color(red: 0.01, green: 0.16, blue: 0.16),
                    Color(red: 0.02, green: 0.38, blue: 0.36),
                    Color(red: 0.0, green: 0.07, blue: 0.08)]
        case .blackGold:
            return [Color(red: 0.02, green: 0.02, blue: 0.02),
                    Color(red: 0.10, green: 0.08, blue: 0.04),
                    Color(red: 0.00, green: 0.00, blue: 0.00)]
        }
    }
}

enum ThemeOrnament { case stars, pattern, waves, glow, minimal }

struct ThemeStyle {
    let cornerScale: CGFloat
    let borderWidth: CGFloat
    let ornament: ThemeOrnament
    let cardTint: Double
}

/// مرحلة اليوم: تغيّر ألوان الخلفية والشمس/الهلال حسب وقت الصلاة.
enum DayPhase {
    case dawn, day, sunset, night

    static func current(date: Date = Date()) -> DayPhase {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 4..<7: return .dawn
        case 7..<16: return .day
        case 16..<19: return .sunset
        default: return .night
        }
    }

    var skyColors: [Color] {
        switch self {
        case .dawn:
            return [Color(red: 0.10, green: 0.12, blue: 0.32),
                    Color(red: 0.55, green: 0.30, blue: 0.38),
                    Color(red: 0.98, green: 0.62, blue: 0.35)]
        case .day:
            return [Color(red: 0.05, green: 0.30, blue: 0.48),
                    Color(red: 0.10, green: 0.52, blue: 0.62),
                    Color(red: 0.55, green: 0.78, blue: 0.72)]
        case .sunset:
            return [Color(red: 0.16, green: 0.08, blue: 0.30),
                    Color(red: 0.62, green: 0.22, blue: 0.30),
                    Color(red: 1.0, green: 0.55, blue: 0.22)]
        case .night:
            return [Color(red: 0.01, green: 0.02, blue: 0.10),
                    Color(red: 0.04, green: 0.08, blue: 0.24),
                    Color(red: 0.01, green: 0.03, blue: 0.10)]
        }
    }

    var starOpacity: Double {
        switch self {
        case .night: return 1
        case .dawn, .sunset: return 0.45
        case .day: return 0.08
        }
    }

    var isSun: Bool { self == .day || self == .dawn || self == .sunset }
}

/// قوس المحراب: عنصر الهوية البصرية الجديد.
struct ArchShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.38))
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                      control1: CGPoint(x: rect.minX, y: rect.minY + h * 0.10),
                      control2: CGPoint(x: rect.minX + w * 0.22, y: rect.minY + h * 0.02))
        path.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.38),
                      control1: CGPoint(x: rect.maxX - w * 0.22, y: rect.minY + h * 0.02),
                      control2: CGPoint(x: rect.maxX, y: rect.minY + h * 0.10))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// خلفية سينمائية: سماء تتغير مع مرحلة اليوم، شمس/هلال متحرك،
/// نجوم، وظل مسجد بقباب ومآذن أسفل الشاشة، ممزوجة بألوان الثيم.
struct AppBackground: View {
    let theme: AppTheme
    var phase: DayPhase = .current()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                LinearGradient(colors: phase.skyColors,
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                LinearGradient(colors: theme.gradientColors.map { $0.opacity(0.55) },
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                // توهّج متحرك ببطء
                Circle()
                    .fill(theme.accent.opacity(0.30))
                    .frame(width: 340, height: 340)
                    .blur(radius: 100)
                    .offset(x: CGFloat(sin(t / 9) * 60) - 120,
                            y: CGFloat(cos(t / 11) * 40) - 280)

                // الشمس أو الهلال
                GeometryReader { geo in
                    let progress = phase == .day ? 0.5 : (phase == .night ? 0.72 : 0.22)
                    let x = geo.size.width * progress
                    let y = geo.size.height * (phase == .day ? 0.16 : 0.24)
                        + CGFloat(sin(t / 6) * 5)
                    Group {
                        if phase.isSun {
                            Circle()
                                .fill(RadialGradient(colors: [.white, Color(red: 1, green: 0.82, blue: 0.45), .orange.opacity(0.0)],
                                                     center: .center, startRadius: 4, endRadius: 85))
                                .frame(width: 170, height: 170)
                        } else {
                            Image(systemName: "moon.fill")
                                .font(.system(size: 74))
                                .foregroundStyle(LinearGradient(colors: [.white, theme.gold],
                                                                startPoint: .top, endPoint: .bottom))
                                .shadow(color: theme.gold.opacity(0.8), radius: 26)
                        }
                    }
                    .position(x: x, y: y)
                }
                .ignoresSafeArea()

                // نجوم تلمع
                GeometryReader { geo in
                    ForEach(0..<55, id: \.self) { index in
                        let twinkle = 0.35 + 0.65 * abs(sin(t / 2.2 + Double(index)))
                        Circle()
                            .fill(Color.white.opacity(phase.starOpacity * twinkle))
                            .frame(width: index % 6 == 0 ? 3 : 1.7)
                            .position(x: pseudoRandom(index * 37 + 11) * geo.size.width,
                                      y: pseudoRandom(index * 53 + 7) * geo.size.height * 0.62)
                    }
                }
                .ignoresSafeArea()

                ornamentView

                // ظل المسجد
                VStack {
                    Spacer()
                    MosqueSilhouette()
                        .fill(Color.black.opacity(0.42))
                        .frame(height: 150)
                        .offset(y: 26)
                }
                .ignoresSafeArea()

                LinearGradient(colors: [.clear, .black.opacity(0.45)],
                               startPoint: .center, endPoint: .bottom)
                    .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private var ornamentView: some View {
        switch theme.style.ornament {
        case .stars, .minimal:
            EmptyView()
        case .pattern:
            GeometryReader { geo in
                ForEach(0..<20, id: \.self) { index in
                    Image(systemName: "diamond")
                        .font(.system(size: 24))
                        .foregroundStyle(theme.accent.opacity(0.10))
                        .position(x: pseudoRandom(index * 41 + 3) * geo.size.width,
                                  y: pseudoRandom(index * 67 + 5) * geo.size.height * 0.8)
                }
            }
            .ignoresSafeArea()
        case .waves:
            VStack {
                Spacer()
                ForEach(0..<3, id: \.self) { index in
                    Ellipse()
                        .stroke(theme.accent.opacity(0.14), lineWidth: 1.5)
                        .frame(height: 80)
                        .offset(y: CGFloat(index) * -22 - 90)
                }
            }
            .ignoresSafeArea()
        case .glow:
            Circle().fill(theme.gold.opacity(0.25))
                .frame(width: 260, height: 260).blur(radius: 90)
                .offset(x: 140, y: 300)
        }
    }

    private func pseudoRandom(_ seed: Int) -> CGFloat {
        let value = sin(Double(seed) * 12.9898) * 43758.5453
        return CGFloat(value - floor(value))
    }
}

/// ظل مسجد: قباب ومئذنتان مرسومة بالمسارات.
struct MosqueSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height, base = rect.maxY
        // جسم المسجد
        p.addRect(CGRect(x: w * 0.18, y: base - h * 0.42, width: w * 0.64, height: h * 0.42))
        // القبة الوسطى
        p.move(to: CGPoint(x: w * 0.34, y: base - h * 0.42))
        p.addCurve(to: CGPoint(x: w * 0.50, y: base - h * 0.92),
                   control1: CGPoint(x: w * 0.36, y: base - h * 0.72),
                   control2: CGPoint(x: w * 0.44, y: base - h * 0.84))
        p.addCurve(to: CGPoint(x: w * 0.66, y: base - h * 0.42),
                   control1: CGPoint(x: w * 0.56, y: base - h * 0.84),
                   control2: CGPoint(x: w * 0.64, y: base - h * 0.72))
        p.closeSubpath()
        // هلال القبة
        p.addRect(CGRect(x: w * 0.497, y: base - h * 1.0, width: 2.5, height: h * 0.10))
        // قبتان جانبيتان
        for cx in [0.27, 0.73] {
            p.move(to: CGPoint(x: w * (cx - 0.09), y: base - h * 0.42))
            p.addCurve(to: CGPoint(x: w * cx, y: base - h * 0.68),
                       control1: CGPoint(x: w * (cx - 0.07), y: base - h * 0.60),
                       control2: CGPoint(x: w * (cx - 0.03), y: base - h * 0.64))
            p.addCurve(to: CGPoint(x: w * (cx + 0.09), y: base - h * 0.42),
                       control1: CGPoint(x: w * (cx + 0.03), y: base - h * 0.64),
                       control2: CGPoint(x: w * (cx + 0.07), y: base - h * 0.60))
            p.closeSubpath()
        }
        // مئذنتان
        for cx in [0.10, 0.90] {
            p.addRect(CGRect(x: w * cx - 5, y: base - h * 0.86, width: 10, height: h * 0.86))
            p.move(to: CGPoint(x: w * cx - 11, y: base - h * 0.86))
            p.addLine(to: CGPoint(x: w * cx, y: base - h * 1.08))
            p.addLine(to: CGPoint(x: w * cx + 11, y: base - h * 0.86))
            p.closeSubpath()
            p.addRect(CGRect(x: w * cx - 12, y: base - h * 0.62, width: 24, height: 6))
        }
        return p
    }
}

/// بطاقة زجاجية: Liquid Glass على iOS 26+، وخامة زجاجية بديلة على الإصدارات الأقدم.
struct GlassCardModifier: ViewModifier {
    let theme: AppTheme
    var cornerRadius: CGFloat = 24
    var interactive = false

    private var radius: CGFloat {
        cornerRadius >= 999 ? 999 : cornerRadius * theme.style.cornerScale
    }

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26, *) {
                if interactive {
                    content.glassEffect(
                        .regular.tint(theme.accent.opacity(theme.style.cardTint + 0.07)).interactive(),
                        in: .rect(cornerRadius: radius)
                    )
                } else {
                    content.glassEffect(
                        .regular.tint(theme.accent.opacity(theme.style.cardTint)),
                        in: .rect(cornerRadius: radius)
                    )
                }
            } else {
                content
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(
                    LinearGradient(colors: [.white.opacity(0.55), theme.accent.opacity(0.35), .white.opacity(0.08)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: max(1, theme.style.borderWidth)
                )
        )
        .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
    }
}

extension View {
    func glassCard(theme: AppTheme, cornerRadius: CGFloat = 24, interactive: Bool = false) -> some View {
        modifier(GlassCardModifier(theme: theme, cornerRadius: cornerRadius, interactive: interactive))
    }
}

/// زر زجاجي دائري/كبسولة يعمل على كل الإصدارات.
struct GlassChip: View {
    let theme: AppTheme
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
        }
        .buttonStyle(PressAnimationStyle())
        .glassCard(theme: theme, cornerRadius: 999, interactive: true)
    }
}

extension Date {
    func timeText(language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language.rawValue)
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: self)
    }

    func hijriText(language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.locale = Locale(identifier: language.rawValue)
        formatter.dateFormat = "EEEE, d MMMM yyyy"
        return formatter.string(from: self) + (language == .arabic ? " هـ" : " AH")
    }

    func gregorianText(language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language.rawValue)
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: self)
    }

    var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_EG")
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: self)
    }

    var hijriText: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.dateFormat = "EEEE، d MMMM yyyy"
        return formatter.string(from: self) + " هـ"
    }

    var gregorianText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_EG")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: self)
    }
}

func countdownText(until date: Date, from now: Date) -> String {
    let remaining = max(0, Int(date.timeIntervalSince(now)))
    let hours = remaining / 3600
    let minutes = (remaining % 3600) / 60
    let seconds = remaining % 60
    if hours > 0 {
        return String(format: "%d:%02d:%02d", hours, minutes, seconds)
    }
    return String(format: "%02d:%02d", minutes, seconds)
}

/// أنيميشن ضغط عصري: تصغير ناعم مع ارتداد ولمعة.
struct PressAnimationStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.32, dampingFraction: 0.55), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
    }
}
