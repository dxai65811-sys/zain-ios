import SwiftUI

// MARK: - أرقام متدحرجة بأسلوب number-flow (نسخة SwiftUI أصلية)
// كل خانة رقم تتدحرج رأسيًا لما قيمتها تتغير بس، فلا إعادة رسم للصفحة
// ولا تثقيل. لو العدّادات المتدحرجة مقفولة أو تقليل الحركة شغال
// تظهر الأرقام ثابتة كنص عادي.

/// تفضيلات الحركة من قسم «الحركات والمؤثرات» — قراءة مباشرة من التخزين
/// حتى تعمل من أي مكان من غير تمرير حالة.
enum MotionPrefs {
    static var reduceAll: Bool {
        UserDefaults.standard.bool(forKey: "motionReduceAll")
    }
    static var toastsEnabled: Bool {
        // الإشعارات معلومة للمستخدم، فتقليل الحركة يلغي حركتها لا ظهورها.
        UserDefaults.standard.object(forKey: "motionToasts") as? Bool ?? true
    }
    static var rollingEnabled: Bool {
        !reduceAll && (UserDefaults.standard.object(forKey: "motionRolling") as? Bool ?? true)
    }
    static var iconsEnabled: Bool {
        !reduceAll && (UserDefaults.standard.object(forKey: "motionIcons") as? Bool ?? true)
    }
    static var carouselEnabled: Bool {
        !reduceAll && (UserDefaults.standard.object(forKey: "motionCarousel") as? Bool ?? true)
    }
    static var dragEnabled: Bool {
        !reduceAll && (UserDefaults.standard.object(forKey: "motionDrag") as? Bool ?? true)
    }
    static var scrollEnabled: Bool {
        !reduceAll && (UserDefaults.standard.object(forKey: "motionScroll") as? Bool ?? true)
    }
    static var floatingEnabled: Bool {
        !reduceAll && (UserDefaults.standard.object(forKey: "motionFloating") as? Bool ?? true)
    }
}

/// خانة رقم واحدة متدحرجة. القيمة 0...9 بأرقام لغة الواجهة.
struct RollingDigit: View {
    let value: Int
    let size: CGFloat
    let weight: Font.Weight
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionRolling") private var rollingOn = true

    private var still: Bool { reduceAll || systemReduce || !rollingOn }
    private var height: CGFloat { size * 1.18 }

    var body: some View {
        if still {
            Text(localizedNumber(value))
                .font(sakinaAppFont(size, weight))
                .foregroundStyle(color)
        } else {
            VStack(spacing: 0) {
                ForEach(0...9, id: \.self) { digit in
                    Text(localizedNumber(digit))
                        .font(sakinaAppFont(size, weight))
                        .foregroundStyle(color)
                        .frame(height: height)
                }
            }
            .offset(y: -CGFloat(value) * height + height * 4.5)
            .frame(width: size * 0.62, height: height)
            .clipped()
            .animation(.spring(response: 0.42, dampingFraction: 0.86), value: value)
            .accessibilityLabel(localizedNumber(value))
        }
    }
}

/// عدد كامل بأرقام متدحرجة، بأرقام لغة الواجهة.
struct RollingNumber: View {
    let value: Int
    var size: CGFloat = 17
    var weight: Font.Weight = .bold
    var color: Color = .primary

    var body: some View {
        let digits = String(abs(value)).compactMap { $0.wholeNumberValue }
        HStack(spacing: 0) {
            if value < 0 {
                Text("-").font(sakinaAppFont(size, weight)).foregroundStyle(color)
            }
            ForEach(Array(digits.enumerated()), id: \.offset) { _, digit in
                RollingDigit(value: digit, size: size, weight: weight, color: color)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityLabel(localizedNumber(value))
    }
}

/// عدّاد وقت HH : MM : SS بأرقام متدحرجة (أرقام لاتينية كما كان).
struct RollingClock: View {
    let seconds: Int
    var size: CGFloat = 38
    var color: Color = .white

    var body: some View {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        HStack(spacing: 2) {
            clockPart(h)
            separator
            clockPart(m)
            separator
            clockPart(s)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityLabel(String(format: "%02d:%02d:%02d", h, m, s))
    }

    private var separator: some View {
        Text(":").font(sakinaAppFont(size, .light)).foregroundStyle(color)
    }

    @ViewBuilder private func clockPart(_ value: Int) -> some View {
        HStack(spacing: 0) {
            RollingDigit(value: value / 10, size: size, weight: .light, color: color)
            RollingDigit(value: value % 10, size: size, weight: .light, color: color)
        }
    }
}
