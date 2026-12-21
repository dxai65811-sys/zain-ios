import SwiftUI

struct MemorizeView: View {
    @EnvironmentObject private var store: NoorStore

    private var todayProgress: Double {
        guard store.dailyGoal > 0 else { return 0 }
        return min(Double(store.todayDoneCount) / Double(store.dailyGoal), 1)
    }

    var body: some View {
        ZStack {
            NoorBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "الحفظ",
                                 subtitle: "خطة اليوم: الآيات التالية في ترتيب المصحف")

                    goalCard
                    progressCard
                    planCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("هدف اليوم", systemImage: "target")
                .font(.headline)
                .foregroundStyle(NoorTheme.gold)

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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private var progressCard: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: todayProgress)
                    .stroke(NoorTheme.goldGradient,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(store.todayDoneCount)/\(store.dailyGoal)")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Text("اليوم")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .frame(width: 110, height: 110)
            .animation(.easeInOut(duration: 0.5), value: todayProgress)

            VStack(alignment: .leading, spacing: 8) {
                if store.todayDoneCount >= store.dailyGoal {
                    Text("أنجزت هدف اليوم، بارك الله فيك 🌿")
                        .font(.headline)
                        .foregroundStyle(NoorTheme.emerald)
                } else {
                    Text("باقي \(store.dailyGoal - store.todayDoneCount) آيات على هدف اليوم")
                        .font(.headline)
                        .foregroundStyle(.white)
                }
                Text("سلسلة الحفظ: \(store.streakDays) يوم")
                    .foregroundStyle(.white.opacity(0.75))
                Text("إجمالي المحفوظ: \(store.memorizedCount) آية")
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
        }
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("آيات اليوم", systemImage: "list.bullet")
                .font(.headline)
                .foregroundStyle(NoorTheme.gold)

            if store.todayPlan.isEmpty {
                Text("ما شاء الله، أتممت حفظ المصحف كاملًا 🎉")
                    .font(.headline)
                    .foregroundStyle(NoorTheme.emerald)
            } else {
                ForEach(store.todayPlan) { ref in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(ref.surahName) • آية \(ref.ayah)")
                                .font(.caption.bold())
                                .foregroundStyle(NoorTheme.gold)
                            Text(ref.text)
                                .font(.system(size: store.fontSize - 2, design: .serif))
                                .foregroundStyle(.white)
                                .lineSpacing(8)
                        }
                        Spacer()
                        Button {
                            withAnimation(.snappy) {
                                store.markMemorized(surah: ref.surah, ayah: ref.ayah)
                            }
                        } label: {
                            Label("حفظتها", systemImage: "checkmark")
                                .font(.caption.bold())
                                .foregroundStyle(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(NoorTheme.goldGradient, in: Capsule())
                        }
                        .buttonStyle(PressAnimationStyle())
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }
}
