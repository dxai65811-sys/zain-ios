import SwiftUI

struct MemoryView: View {
    @AppStorage("laabti.memoryWins") private var wins = 0
    @AppStorage("laabti.memoryBest") private var bestMoves = 0

    @State private var cards: [MemoryCard] = []
    @State private var flipped: [Int] = []
    @State private var matched: Set<String> = []
    @State private var moves = 0
    @State private var seconds = 0
    @State private var timerOn = false
    @State private var started = false

    struct MemoryCard: Identifiable {
        let id = UUID()
        let card: PlayingCard
        var pairKey: String { card.id }
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    var body: some View {
        ZStack {
            TableBackground()
            VStack(spacing: 16) {
                HStack {
                    Label("حركات: \(moves)", systemImage: "hand.tap.fill")
                    Spacer()
                    Label("الوقت: \(seconds) ث", systemImage: "timer")
                    Spacer()
                    Label("أزواج: \(matched.count)/8", systemImage: "checkmark.circle.fill")
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 26)

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { index, item in
                        Button {
                            flip(index)
                        } label: {
                            CardView(card: item.card,
                                     faceUp: flipped.contains(index) || matched.contains(item.pairKey),
                                     width: 74,
                                     highlighted: matched.contains(item.pairKey))
                                .opacity(matched.contains(item.pairKey) ? 0.55 : 1)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 22)

                if matched.count == 8 {
                    GlassPanel {
                        VStack(spacing: 10) {
                            Text("🎉 خلصتها في \(moves) حركة و\(seconds) ثانية!")
                                .font(.headline)
                                .foregroundStyle(goldGradient)
                                .multilineTextAlignment(.center)
                            if bestMoves > 0 {
                                Text("أفضل نتيجة لك: \(bestMoves) حركة")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            GoldButton(title: "العب من جديد", icon: "arrow.clockwise") { newGame() }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16)
                } else {
                    Text("اقلب ورقتين ودوّر على الزوج المتطابق")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.75))
                }

                Spacer(minLength: 0)
            }
            .padding(.top, 10)
        }
        .navigationTitle("ذاكرة الورق")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !started {
                started = true
                newGame()
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            if timerOn && matched.count < 8 {
                seconds += 1
            }
        }
    }

    private func newGame() {
        let picked = Array(PlayingCard.fullDeck().shuffled().prefix(8))
        cards = (picked + picked).map { MemoryCard(card: $0) }.shuffled()
        flipped = []
        matched = []
        moves = 0
        seconds = 0
        timerOn = false
    }

    private func flip(_ index: Int) {
        guard flipped.count < 2,
              !flipped.contains(index),
              !matched.contains(cards[index].pairKey) else { return }
        timerOn = true
        haptic()
        flipped.append(index)

        if flipped.count == 2 {
            moves += 1
            let first = cards[flipped[0]]
            let second = cards[flipped[1]]
            if first.pairKey == second.pairKey {
                matched.insert(first.pairKey)
                flipped = []
                successHaptic()
                if matched.count == 8 {
                    wins += 1
                    timerOn = false
                    if bestMoves == 0 || moves < bestMoves {
                        bestMoves = moves
                    }
                }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                    flipped = []
                }
            }
        }
    }
}
