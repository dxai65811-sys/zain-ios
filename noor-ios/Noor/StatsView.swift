import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: NoorStore

    var body: some View {
        ZStack {
            NoorBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "إحصائياتي",
                                 subtitle: "رحلتك مع حفظ كتاب الله")

                    summaryCard
                    perSurahCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private var summaryCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: CGFloat(store.progressPercent / 100))
                    .stroke(NoorTheme.goldGradient,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 3) {
                    Text(String(format: "%.1f٪", store.progressPercent))
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("من المصحف")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .frame(width: 150, height: 150)

            HStack(spacing: 0) {
                statItem(value: "\(store.memorizedCount)", label: "آية محفوظة")
                statItem(value: "\(QuranData.totalAyahs)", label: "إجمالي الآيات")
                statItem(value: "\(store.streakDays)", label: "يوم متتالٍ")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .glassCard(cornerRadius: 26)
    }

    private func statItem(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(NoorTheme.gold)
            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
    }

    private var perSurahCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("تقدمك في السور", systemImage: "chart.bar.fill")
                .font(.headline)
                .foregroundStyle(NoorTheme.gold)

            ForEach(QuranData.surahs) { surah in
                let done = store.memorizedCount(in: surah)
                if done > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(surah.name)
                                .font(.system(size: 17, weight: .semibold, design: .serif))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(done)/\(surah.ayahCount)")
                                .font(.caption.bold())
                                .foregroundStyle(
                                    done == surah.ayahCount ? NoorTheme.emerald : NoorTheme.gold
                                )
                        }
                        ProgressView(value: Double(done), total: Double(surah.ayahCount))
                            .tint(done == surah.ayahCount ? NoorTheme.emerald : NoorTheme.gold)
                    }
                }
            }

            if store.memorizedCount == 0 {
                Text("لسه ما بدأتش الحفظ — ابدأ من تبويب «الحفظ» وخطة اليوم جاهزة لك.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
                    .lineSpacing(5)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }
}
