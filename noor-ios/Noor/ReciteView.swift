import SwiftUI

struct ReciteView: View {
    @EnvironmentObject private var store: NoorStore
    @State private var surahNumber = 1
    @State private var ayahIndex = 0
    @State private var revealed = false
    @State private var correctCount = 0
    @State private var answeredCount = 0

    private var surah: Surah {
        QuranData.surah(surahNumber) ?? QuranData.surahs[0]
    }

    private var currentText: String {
        guard surah.ayahs.indices.contains(ayahIndex) else { return "" }
        return surah.ayahs[ayahIndex]
    }

    private var firstWord: String {
        currentText.split(separator: " ").first.map(String.init) ?? ""
    }

    var body: some View {
        ZStack {
            NoorBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "التسميع",
                                 subtitle: "سمّع الآية من حفظك، ثم اكشفها وتحقق")

                    pickerCard
                    ayahCard
                    answerButtons
                    scoreCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private var pickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("اختر السورة", systemImage: "book.fill")
                .font(.headline)
                .foregroundStyle(NoorTheme.gold)

            Picker("السورة", selection: $surahNumber) {
                ForEach(QuranData.surahs) { item in
                    Text("\(item.n). \(item.name)").tag(item.n)
                }
            }
            .pickerStyle(.menu)
            .tint(NoorTheme.gold)
            .onChange(of: surahNumber) { _, _ in
                ayahIndex = 0
                revealed = false
            }

            Text("الآية \(ayahIndex + 1) من \(surah.ayahCount)")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private var ayahCard: some View {
        Button {
            withAnimation(.snappy) { revealed = true }
        } label: {
            VStack(spacing: 14) {
                if revealed {
                    Text(currentText)
                        .font(.system(size: store.fontSize + 2, design: .serif))
                        .foregroundStyle(.white)
                        .lineSpacing(12)
                        .multilineTextAlignment(.center)
                } else {
                    Text("\(firstWord) …")
                        .font(.system(size: store.fontSize + 2, design: .serif))
                        .foregroundStyle(.white)
                    Text(currentText)
                        .font(.system(size: store.fontSize, design: .serif))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineSpacing(12)
                        .multilineTextAlignment(.center)
                        .blur(radius: 14)
                    Label("اضغط لكشف الآية", systemImage: "eye.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(NoorTheme.gold)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 190)
            .padding(20)
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .glassCard(cornerRadius: 26, interactive: true)
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var answerButtons: some View {
        HStack(spacing: 14) {
            Button {
                answer(correct: true)
            } label: {
                Label("حفظتها", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(NoorTheme.goldGradient, in: Capsule())
            }
            .buttonStyle(PressAnimationStyle())

            Button {
                answer(correct: false)
            } label: {
                Label("لسه", systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white.opacity(0.12), in: Capsule())
                    .overlay(Capsule().stroke(NoorTheme.gold.opacity(0.5), lineWidth: 1))
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private var scoreCard: some View {
        HStack(spacing: 24) {
            VStack(spacing: 4) {
                Text("\(correctCount)")
                    .font(.title2.bold())
                    .foregroundStyle(NoorTheme.emerald)
                Text("صحيحة")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            VStack(spacing: 4) {
                Text("\(answeredCount)")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("إجمالي الجلسة")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
            if answeredCount > 0 {
                Text("\(Int(Double(correctCount) / Double(answeredCount) * 100))٪")
                    .font(.title.bold())
                    .foregroundStyle(NoorTheme.gold)
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private func answer(correct: Bool) {
        answeredCount += 1
        if correct {
            correctCount += 1
            store.markMemorized(surah: surah.n, ayah: ayahIndex + 1)
        } else {
            store.unmark(surah: surah.n, ayah: ayahIndex + 1)
        }
        withAnimation(.snappy) {
            revealed = false
            if ayahIndex + 1 < surah.ayahCount {
                ayahIndex += 1
            } else if surahNumber < 114 {
                surahNumber += 1
                ayahIndex = 0
            } else {
                ayahIndex = 0
            }
        }
    }
}
