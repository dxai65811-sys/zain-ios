import SwiftUI

struct SurahListView: View {
    @EnvironmentObject private var store: NoorStore
    @State private var searchText = ""

    private var filtered: [Surah] {
        guard !searchText.isEmpty else { return QuranData.surahs }
        return QuranData.surahs.filter {
            $0.name.contains(searchText) || $0.en.lowercased().contains(searchText.lowercased())
                || String($0.n) == searchText
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoorBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ScreenHeader(title: "المصحف",
                                     subtitle: "اضغط على السورة للقراءة، واضغط على الآية لتحديدها كمحفوظة")

                        searchField

                        ForEach(filtered) { surah in
                            NavigationLink {
                                ReaderView(surah: surah)
                            } label: {
                                surahRow(surah)
                            }
                            .buttonStyle(PressAnimationStyle())
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(NoorTheme.gold)
            TextField("ابحث عن سورة…", text: $searchText)
                .foregroundStyle(.white)
                .autocorrectionDisabled()
        }
        .padding(14)
        .glassCard(cornerRadius: 18)
    }

    private func surahRow(_ surah: Surah) -> some View {
        let done = store.memorizedCount(in: surah)
        return HStack(spacing: 14) {
            ZStack {
                Image(systemName: "diamond")
                    .font(.system(size: 42))
                    .foregroundStyle(NoorTheme.gold.opacity(0.8))
                Text("\(surah.n)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
            .frame(width: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(surah.name)
                    .font(.system(size: 21, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text("\(surah.typeArabic) • \(surah.ayahCount) آية • \(surah.en)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                if done > 0 {
                    ProgressView(value: Double(done), total: Double(surah.ayahCount))
                        .tint(NoorTheme.emerald)
                }
            }

            Spacer()

            if done == surah.ayahCount {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(NoorTheme.emerald)
            } else if done > 0 {
                Text("\(done)/\(surah.ayahCount)")
                    .font(.caption.bold())
                    .foregroundStyle(NoorTheme.gold)
            }

            Image(systemName: "chevron.forward")
                .font(.caption.bold())
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .glassCard(cornerRadius: 22)
    }
}
