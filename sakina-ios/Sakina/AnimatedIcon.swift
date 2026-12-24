import SwiftUI

// MARK: - أيقونات إعدادات متحركة بأسلوب Lottie (نسخة SwiftUI أصلية)
// كل أيقونة بحركتها الخاصة، تشتغل مرة واحدة عند الظهور وعند تغيّر
// «المشغّل» (الضغط/زر جرّبها)، مش باستمرار فلا تثقّل التطبيق.
// تقف تمامًا مع تقليل الحركة أو قفلها من قسم «الحركات والمؤثرات».

struct AnimatedSettingsIcon: View {
    /// اسم SF Symbol أو نص قصير مثل "Aa" و"i".
    let icon: String
    let colors: [Color]
    var trigger: Int = 0
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionIcons") private var iconsOn = true
    @State private var playing = false

    private var still: Bool { reduceAll || systemReduce || !iconsOn }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 46, height: 46)
                .shadow(color: colors.last?.opacity(0.35) ?? .clear, radius: 4, y: 2)
            glyph
                .rotationEffect(.degrees(rotation))
                .rotation3DEffect(.degrees(flip), axis: (x: 0, y: 1, z: 0))
                .scaleEffect(x: stretchX, y: scaleY)
                .offset(y: bounceY)
        }
        .onAppear { play() }
        .onChange(of: trigger) { _, _ in play() }
    }

    @ViewBuilder private var glyph: some View {
        if icon == "Aa" || icon == "i" {
            Text(icon).font(sakinaAppFont(icon == "Aa" ? 19 : 22, .bold)).foregroundStyle(.white)
        } else {
            Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
        }
    }

    /// تشغيل مرة واحدة: نرفع الحالة ثم نرجعها، فتتحرك الأيقونة وترجع لمكانها.
    private func play() {
        guard !still, !playing else { return }
        withAnimation(.easeInOut(duration: 0.28)) { playing = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { playing = false }
        }
    }

    // حركة كل أيقونة حسب معناها.
    private var rotation: Double {
        guard playing else { return 0 }
        switch icon {
        case "moon", "moon.fill": return -18          // هلال يتمايل
        case "bell", "bell.fill", "music.note": return 16  // جرس يرن
        case "globe", "rectangle.portrait": return 24  // كرة أرضية/لغة تلف
        case "gearshape.fill", "gearshape": return 90  // ترس يدور
        case "clock", "clock.fill": return 30          // عقرب ساعة
        case "sparkles", "sparkle": return 14
        default: return 0
        }
    }
    private var flip: Double {
        // «حول» يتقلب، وقلب المفضلة ينبض بالمقياس تحت.
        playing && icon == "i" ? 180 : 0
    }
    private var stretchX: CGFloat {
        playing && icon.hasPrefix("square.grid") ? 1.22 : 1   // تخزين يتمدد
    }
    private var scaleY: CGFloat {
        guard playing else { return 1 }
        switch icon {
        case "heart", "heart.fill": return 1.28        // قلب ينبض
        case "Aa": return 1.18                          // خط يقفز
        case "sparkles", "sparkle": return 1.22
        default: return 1
        }
    }
    private var bounceY: CGFloat {
        guard playing else { return 0 }
        switch icon {
        case "target", "location.fill", "mappin": return -7   // دبوس ينط
        case "Aa": return -5
        case "circle.lefthalf.filled": return -3
        default: return 0
        }
    }
}
