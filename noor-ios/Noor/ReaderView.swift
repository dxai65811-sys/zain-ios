import SwiftUI

struct ReaderView: View {
    @EnvironmentObject private var store: NoorStore
    let surah: Surah

    var body: some View {
        ZStack {
            NoorBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    header
                    fontControls

                    ForEach(Array(surah.ayahs.enumerated()), id: \.offset) { index, text in
                        ayahRow(number: index + 1, text: text)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 18)
            }
        }
        .navigationTitle(surah.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text(surah.name)
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(NoorTheme.goldGradient)
            Text("\(surah.typeArabic) • \(surah.ayahCount) آية • محفوظ \(store.memorizedCount(in: surah))")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
            if surah.n != 1 && surah.n != 9 {
                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                    .font(.system(size: store.fontSize, design: .serif))
                    .foregroundStyle(.white)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .glassCard(cornerRadius: 26)
    }

    private var fontControls: some View {
        HStack(spacing: 16) {
            Text("حجم الخط")
                .foregroundStyle(.white.opacity(0.75))
            Slider(value: $store.fontSize, in: 18...40, step: 1)
                .tint(NoorTheme.gold)
            Text("\(Int(store.fontSize))")
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.75))
        }
        .padding(16)
        .glassCard(cornerRadius: 20)
    }

    private func ayahRow(number: Int, text: String) -> some View {
        let memorized = store.isMemorized(surah: surah.n, ayah: number)
        return Button {
            withAnimation(.snappy) {
                store.toggle(surah: surah.n, ayah: number)
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 6) {
                    ZStack {
                        Image(systemName: "diamond")
                            .font(.system(size: 34))
                            .foregroundStyle(memorized ? NoorTheme.emerald : NoorTheme.gold.opacity(0.8))
                        Text("\(number)")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                    }
                    Image(systemName: memorized ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(memorized ? NoorTheme.emerald : .white.opacity(0.4))
                }

                Text(text)
                    .font(.system(size: store.fontSize, design: .serif))
                    .foregroundStyle(.white)
                    .lineSpacing(10)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .glassCard(cornerRadius: 22, interactive: true)
        }
        .buttonStyle(PressAnimationStyle())
    }
}
