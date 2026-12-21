import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: NoorStore
    @State private var showResetConfirm = false

    var body: some View {
        ZStack {
            NoorBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "الإعدادات")

                    fontCard
                    goalCard
                    resetCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
        .alert("تصفير التقدم؟", isPresented: $showResetConfirm) {
            Button("إلغاء", role: .cancel) {}
            Button("تصفير", role: .destructive) {
                store.resetProgress()
            }
        } message: {
            Text("سيتم حذف كل الآيات المحفوظة وسلسلة الأيام. لا يمكن التراجع عن هذا الإجراء.")
        }
    }

    private var fontCard: some View {
        card(title: "حجم خط الآيات", systemImage: "textformat.size") {
            HStack {
                Text("الحجم").foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text("\(Int(store.fontSize))")
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.75))
            }
            Slider(value: $store.fontSize, in: 18...40, step: 1)
                .tint(NoorTheme.gold)
            Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                .font(.system(size: store.fontSize, design: .serif))
                .foregroundStyle(.white)
        }
    }

    private var goalCard: some View {
        card(title: "هدف الحفظ اليومي", systemImage: "target") {
            HStack(spacing: 10) {
                ForEach([5, 10, 15, 20], id: \.self) { goal in
                    Button {
                        withAnimation(.snappy) { store.dailyGoal = goal }
                    } label: {
                        Text("\(goal) آيات")
                            .font(.subheadline.bold())
                            .foregroundStyle(store.dailyGoal == goal ? .black : .white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                store.dailyGoal == goal
                                    ? AnyShapeStyle(NoorTheme.goldGradient)
                                    : AnyShapeStyle(Color.white.opacity(0.10)),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(PressAnimationStyle())
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var resetCard: some View {
        card(title: "التقدم", systemImage: "arrow.counterclockwise") {
            HStack {
                Text("الآيات المحفوظة")
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text("\(store.memorizedCount)")
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
            }
            Button(role: .destructive) {
                showResetConfirm = true
            } label: {
                Label("تصفير كل التقدم", systemImage: "trash.fill")
                    .font(.headline)
                    .foregroundStyle(.red)
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private var aboutCard: some View {
        card(title: "عن نور", systemImage: "moon.stars.fill") {
            Text("نور | Noor — رفيقك لحفظ القرآن الكريم وتسميعه: مصحف كامل، خطة حفظ يومية، تسميع تفاعلي، وإحصائيات لتقدمك. كل بياناتك محفوظة على جهازك فقط.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.8))
                .lineSpacing(6)

            HStack {
                Text("الإصدار").foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text("1.0").foregroundStyle(.white)
            }

            Divider().overlay(NoorTheme.gold.opacity(0.35))

            VStack(spacing: 6) {
                Image(systemName: "moon.stars.fill")
                    .font(.title3)
                    .foregroundStyle(NoorTheme.gold)

                Text("الحقوق محفوظة للمبرمج")
                    .font(.system(size: 15, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.85))

                Text("علاء عبد السلام")
                    .font(.system(size: 27, weight: .bold, design: .serif))
                    .foregroundStyle(NoorTheme.goldGradient)
                    .shadow(color: NoorTheme.gold.opacity(0.45), radius: 8, x: 0, y: 2)

                Text("© 2026")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }

    private func card<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundStyle(NoorTheme.gold)
            content()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }
}
