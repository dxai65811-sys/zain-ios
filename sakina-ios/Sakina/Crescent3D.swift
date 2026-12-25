import SwiftUI

// MARK: - الهلال الذهبي ثلاثي الأبعاد
// مرسوم بالكود بتدرجات ذهبية وإضاءة وظل، بيدور ببطء حوالين محوره
// زي بطاقة الصلاة القادمة في الموقع. خفيف (شكل واحد صغير) وبيهدى
// تمامًا مع «تقليل الحركة».

struct CrescentShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addEllipse(in: rect)
        let cut = rect.offsetBy(dx: rect.width * 0.34, dy: -rect.height * 0.10)
            .insetBy(dx: rect.width * 0.06, dy: rect.height * 0.06)
        p.addEllipse(in: cut)
        return p
    }
}

struct GoldCrescent3D: View {
    var size: CGFloat = 74
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @State private var swing = false

    private var still: Bool { reduceAll || systemReduce }

    var body: some View {
        ZStack {
            // توهج خلفي
            Circle()
                .fill(RadialGradient(colors: [SakinaTheme.gold.opacity(0.35), .clear],
                                     center: .center, startRadius: 4, endRadius: size * 0.72))
                .frame(width: size * 1.45, height: size * 1.45)
            // جسم الهلال بتدرج ذهبي وإضاءة علوية
            CrescentShape()
                .fill(LinearGradient(
                    colors: [Color(red: 1.0, green: 0.92, blue: 0.62),
                             Color(red: 0.96, green: 0.76, blue: 0.34),
                             Color(red: 0.78, green: 0.55, blue: 0.14),
                             Color(red: 0.95, green: 0.78, blue: 0.40)],
                    startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: FillStyle(eoFill: true))
                .frame(width: size, height: size)
                .overlay(
                    CrescentShape()
                        .fill(LinearGradient(colors: [.white.opacity(0.55), .clear],
                                             startPoint: .top, endPoint: .center),
                              style: FillStyle(eoFill: true))
                        .frame(width: size, height: size)
                        .blendMode(.screen)
                )
                .shadow(color: SakinaTheme.gold.opacity(0.55), radius: 10, y: 4)
            // نجمة صغيرة جنب الهلال
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.24, weight: .bold))
                .foregroundStyle(LinearGradient(
                    colors: [Color(red: 1.0, green: 0.92, blue: 0.62),
                             Color(red: 0.85, green: 0.62, blue: 0.18)],
                    startPoint: .top, endPoint: .bottom))
                .offset(x: size * 0.42, y: -size * 0.30)
                .shadow(color: SakinaTheme.gold.opacity(0.6), radius: 6)
        }
        .frame(width: size * 1.2, height: size * 1.2)
        .rotation3DEffect(.degrees(still ? 0 : (swing ? 24 : -24)),
                          axis: (x: 0.15, y: 1, z: 0), perspective: 0.6)
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                swing = true
            }
        }
        .accessibilityHidden(true)
    }
}
