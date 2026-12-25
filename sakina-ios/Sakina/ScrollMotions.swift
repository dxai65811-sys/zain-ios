import SwiftUI

// MARK: - حركات التمرير
// شريط تقدم ذهبي فوق، وبطاقات تدخل مع النزول، والبار السفلي الأصلي
// يختفي مع النزول ويرجع مع الطلوع أو عند أول الصفحة.
// كلها اختيارية من قسم «الحركات والمؤثرات» وتقف مع تقليل الحركة.

struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// يقيس موضع التمرير من أعلى المحتوى داخل مساحة إحداثيات مسماة.
struct ScrollOffsetReader: View {
    let space: String
    var body: some View {
        GeometryReader { geo in
            Color.clear.preference(key: ScrollOffsetKey.self,
                                   value: geo.frame(in: .named(space)).minY)
        }
        .frame(height: 0)
    }
}

/// شريط تقدم التمرير الذهبي.
struct ScrollProgressBar: View {
    let progress: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.18)).frame(height: 3)
                Capsule()
                    .fill(LinearGradient(colors: [SakinaTheme.gold, SakinaTheme.emerald],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * min(1, max(0, progress)), height: 3)
            }
        }
        .frame(height: 3)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// دخول البطاقة مع التمرير: تظهر وتنزلق مرة واحدة عند وصولها للشاشة.
struct RevealOnScroll: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionScroll") private var scrollOn = true
    @State private var shown = false

    private var still: Bool { reduceAll || systemReduce || !scrollOn }

    func body(content: Content) -> some View {
        content
            .opacity(still || shown ? 1 : 0)
            .offset(y: still || shown ? 0 : 46)
            .scaleEffect(still || shown ? 1 : 0.95)
            .onAppear {
                guard !shown else { return }
                if still {
                    shown = true
                } else {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) { shown = true }
                }
            }
    }
}

extension View {
    func revealOnScroll() -> some View { modifier(RevealOnScroll()) }
}
