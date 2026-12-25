import SwiftUI

// MARK: - حركة التنقل بين الصفحات
// زي موقع سكينة التجريبي: الصفحة الجديدة تدخل بحركة واضحة محسوسة
// عند التنقل بين التبويبات، بثلاثة أنماط يختارها المستخدم
// (انزلاق / ثلاثي الأبعاد / تكبير). اختيارية من «الحركات والمؤثرات»
// وتقف تمامًا مع «تقليل الحركة» الرئيسي أو إعدادات الجهاز.

struct PageTransitionModifier: ViewModifier {
    /// رقم التبويب المختار حاليًا؛ تغيّره يشغّل الحركة.
    let selectedTab: Int
    /// رقم تبويب هذه الصفحة.
    let tabIndex: Int
    /// اتجاه التنقل: 1 للأمام و-1 للرجوع (حسب ترتيب التبويبات).
    let direction: Int

    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionPageStyle") private var style = "slide"
    @State private var progress: Double = 1

    private var still: Bool { reduceAll || systemReduce || !pageOn }
    private var isActive: Bool { selectedTab == tabIndex }
    private var remaining: Double { still ? 0 : 1 - progress }

    func body(content: Content) -> some View {
        content
            .opacity(still ? 1 : 0.15 + 0.85 * progress)
            .scaleEffect(style == "zoom" ? 1 - 0.16 * remaining : 1 - 0.03 * remaining)
            .offset(x: offsetX, y: style == "zoom" ? 34 * remaining : 0)
            .rotation3DEffect(
                .degrees(style == "cube" ? Double(direction) * -42 * remaining : 0),
                axis: (x: 0, y: 1, z: 0),
                anchor: direction > 0 ? .trailing : .leading,
                perspective: 0.55
            )
            .onAppear { if isActive { runEntry() } }
            .onChange(of: selectedTab) { _, new in
                if new == tabIndex {
                    runEntry()
                } else {
                    // تجهيز الصفحة المغادرة للدخول التالي من غير حركة ظاهرة.
                    var t = Transaction(); t.disablesAnimations = true
                    withTransaction(t) { progress = 0 }
                }
            }
    }

    private var offsetX: CGFloat {
        switch style {
        case "cube": return CGFloat(direction) * 70 * remaining
        case "zoom": return 0
        default: return CGFloat(direction) * 130 * remaining
        }
    }

    private func runEntry() {
        guard !still else { progress = 1; return }
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { progress = 0 }
        // إطار واحد حتى تُرسم البداية، ثم الحركة كاملة وواضحة.
        DispatchQueue.main.async {
            withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
                progress = 1
            }
        }
    }
}

extension View {
    func pageTransition(selectedTab: Int, tabIndex: Int, direction: Int) -> some View {
        modifier(PageTransitionModifier(selectedTab: selectedTab,
                                        tabIndex: tabIndex,
                                        direction: direction))
    }
}
