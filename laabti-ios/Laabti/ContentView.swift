import SwiftUI

struct ContentView: View {
    @AppStorage("laabti.difficulty") private var difficulty = 1
    @AppStorage("laabti.basraWins") private var basraWins = 0
    @AppStorage("laabti.blackjackWins") private var blackjackWins = 0
    @AppStorage("laabti.warWins") private var warWins = 0
    @AppStorage("laabti.memoryWins") private var memoryWins = 0
    @AppStorage("laabti.chips") private var chips = 1000

    var body: some View {
        NavigationStack {
            ZStack {
                TableBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header
                        gamesGrid
                        difficultyPanel
                        creditPanel
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 34)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: -14) {
                CardView(card: PlayingCard(suit: .spades, rank: 1), width: 58)
                    .rotationEffect(.degrees(-14))
                CardView(card: PlayingCard(suit: .hearts, rank: 13), width: 64)
                    .zIndex(1)
                CardView(card: PlayingCard(suit: .diamonds, rank: 12), width: 58)
                    .rotationEffect(.degrees(14))
            }
            .padding(.top, 18)

            Text("لعبتي")
                .font(.system(size: 52, weight: .bold, design: .serif))
                .foregroundStyle(goldGradient)
                .shadow(color: .black.opacity(0.4), radius: 8, x: 0, y: 3)

            Text("كوتشينة عصرية أنيقة — اختر لعبتك والعب")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
        }
    }

    private var gamesGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
            NavigationLink {
                BasraView()
            } label: {
                gameCard(title: "بصرة", subtitle: "اللعبة المصرية الأصيلة ضد الكمبيوتر",
                         icon: "suit.club.fill", wins: basraWins)
            }
            .buttonStyle(.plain)

            NavigationLink {
                BlackjackView()
            } label: {
                gameCard(title: "بلاك جاك", subtitle: "قرّب من 21 من غير ما تعدّيها • فيشاتك \(chips)",
                         icon: "suit.spade.fill", wins: blackjackWins)
            }
            .buttonStyle(.plain)

            NavigationLink {
                WarView()
            } label: {
                gameCard(title: "حرب الورق", subtitle: "الورقة الأعلى تاكل — والحرب عند التعادل",
                         icon: "suit.heart.fill", wins: warWins)
            }
            .buttonStyle(.plain)

            NavigationLink {
                MemoryView()
            } label: {
                gameCard(title: "ذاكرة الورق", subtitle: "اقلب ودوّر على الأزواج المتطابقة",
                         icon: "suit.diamond.fill", wins: memoryWins)
            }
            .buttonStyle(.plain)
        }
    }

    private func gameCard(title: String, subtitle: String, icon: String, wins: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundStyle(goldGradient)
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Label("انتصاراتك: \(wins)", systemImage: "trophy.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(goldGradient)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
    }

    private var difficultyPanel: some View {
        GlassPanel {
            VStack(alignment: .leading, spacing: 10) {
                Label("مستوى الكمبيوتر", systemImage: "cpu.fill")
                    .font(.headline)
                    .foregroundStyle(goldGradient)
                Picker("مستوى الكمبيوتر", selection: $difficulty) {
                    Text("سهل").tag(0)
                    Text("متوسط").tag(1)
                    Text("صعب").tag(2)
                }
                .pickerStyle(.segmented)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var creditPanel: some View {
        GlassPanel {
            VStack(spacing: 5) {
                Text("الحقوق محفوظة للمبرمج")
                    .font(.system(size: 15, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.85))
                Text("علاء عبد السلام")
                    .font(.system(size: 27, weight: .bold, design: .serif))
                    .foregroundStyle(goldGradient)
                Text("© 2026")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
        }
    }
}
