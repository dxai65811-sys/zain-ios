import SwiftUI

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

    var gold: Color { Color(red: 0.85, green: 0.68, blue: 0.35) }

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

/// خلفية التطبيق: تدرّج لوني مع هلال ونجوم خفيفة.
struct AppBackground: View {
    let theme: AppTheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: theme.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // نجوم ثابتة المواضع
            GeometryReader { geo in
                ForEach(0..<40, id: \.self) { index in
                    let x = pseudoRandom(index * 37 + 11) * geo.size.width
                    let y = pseudoRandom(index * 53 + 7) * geo.size.height * 0.7
                    Circle()
                        .fill(Color.white.opacity(0.25 + pseudoRandom(index * 91) * 0.5))
                        .frame(width: index % 5 == 0 ? 3 : 1.6)
                        .position(x: x, y: y)
                }
            }
            .ignoresSafeArea()

            VStack {
                HStack {
                    Spacer()
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 90))
                        .foregroundStyle(theme.gold.opacity(0.14))
                        .padding(.trailing, 8)
                }
                Spacer()
            }
        }
    }

    private func pseudoRandom(_ seed: Int) -> CGFloat {
        let value = sin(Double(seed) * 12.9898) * 43758.5453
        return CGFloat(value - floor(value))
    }
}

/// بطاقة زجاجية: Liquid Glass على iOS 26+، وخامة زجاجية بديلة على الإصدارات الأقدم.
struct GlassCardModifier: ViewModifier {
    let theme: AppTheme
    var cornerRadius: CGFloat = 24
    var interactive = false

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            if interactive {
                content.glassEffect(
                    .regular.tint(theme.accent.opacity(0.25)).interactive(),
                    in: .rect(cornerRadius: cornerRadius)
                )
            } else {
                content.glassEffect(
                    .regular.tint(theme.accent.opacity(0.18)),
                    in: .rect(cornerRadius: cornerRadius)
                )
            }
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
        }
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
        .buttonStyle(.plain)
        .glassCard(theme: theme, cornerRadius: 999, interactive: true)
    }
}

extension Date {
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
