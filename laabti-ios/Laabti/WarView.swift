import SwiftUI

struct WarView: View {
    @AppStorage("laabti.warWins") private var wins = 0

    @State private var playerDeck: [PlayingCard] = []
    @State private var aiDeck: [PlayingCard] = []
    @State private var playerCard: PlayingCard? = nil
    @State private var aiCard: PlayingCard? = nil
    @State private var pot: [PlayingCard] = []
    @State private var message = "اضغط العب — الورقة الأعلى تاكل"
    @State private var gameOver = false
    @State private var rounds = 0
    @State private var started = false

    var body: some View {
        ZStack {
            TableBackground()
            VStack(spacing: 18) {
                HStack {
                    Label("ورقك: \(playerDeck.count)", systemImage: "person.fill")
                    Spacer()
                    Text("جولة \(rounds)")
                    Spacer()
                    Label("الكمبيوتر: \(aiDeck.count)", systemImage: "cpu.fill")
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 26)

                // ورقة الكمبيوتر
                VStack(spacing: 8) {
                    Text("الكمبيوتر")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.85))
                    if let aiCard {
                        CardView(card: aiCard, width: 92)
                    } else if let back = aiDeck.first {
                        CardView(card: back, faceUp: false, width: 92)
                    }
                }

                GlassPanel {
                    VStack(spacing: 6) {
                        Text(message)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        if !pot.isEmpty {
                            Text("في الحرب: \(pot.count) ورقة على الطاولة")
                                .font(.caption)
                                .foregroundStyle(goldGradient)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)

                // ورقة اللاعب
                VStack(spacing: 8) {
                    if let playerCard {
                        CardView(card: playerCard, width: 92,
                                 highlighted: isWinning(playerCard, against: aiCard))
                    } else if let back = playerDeck.first {
                        CardView(card: back, faceUp: false, width: 92)
                    }
                    Text("أنت")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(goldGradient)
                }

                Spacer(minLength: 0)

                if gameOver {
                    GoldButton(title: "العب من جديد", icon: "arrow.clockwise") { newGame() }
                        .padding(.bottom, 26)
                } else {
                    GoldButton(title: pot.isEmpty ? "العب ورقة" : "كمّل الحرب ⚔️", icon: "suit.spade.fill") { playRound() }
                        .padding(.bottom, 26)
                }
            }
            .padding(.top, 8)
        }
        .navigationTitle("حرب الورق")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !started {
                started = true
                newGame()
            }
        }
    }

    private func isWinning(_ mine: PlayingCard, against theirs: PlayingCard?) -> Bool {
        guard let theirs else { return false }
        return strength(mine) > strength(theirs)
    }

    private func strength(_ card: PlayingCard) -> Int {
        card.rank == 1 ? 14 : card.rank
    }

    private func newGame() {
        let deck = PlayingCard.fullDeck().shuffled()
        playerDeck = Array(deck.prefix(26))
        aiDeck = Array(deck.suffix(26))
        playerCard = nil
        aiCard = nil
        pot = []
        rounds = 0
        gameOver = false
        message = "اضغط العب — الورقة الأعلى تاكل"
    }

    private func playRound() {
        guard !playerDeck.isEmpty, !aiDeck.isEmpty else {
            endGame()
            return
        }
        haptic(.medium)
        rounds += 1
        let mine = playerDeck.removeFirst()
        let theirs = aiDeck.removeFirst()
        playerCard = mine
        aiCard = theirs
        pot.append(contentsOf: [mine, theirs])

        if strength(mine) > strength(theirs) {
            playerDeck.append(contentsOf: pot.shuffled())
            message = "كسبت الجولة وخدت \(pot.count) ورقة 🎉"
            pot = []
            successHaptic()
        } else if strength(mine) < strength(theirs) {
            aiDeck.append(contentsOf: pot.shuffled())
            message = "الكمبيوتر كسب الجولة وخد \(pot.count) ورقة"
            pot = []
        } else {
            // حرب: كل واحد يحط 3 ورقات مقلوبة
            message = "تعادل! حرب ⚔️ كل واحد حط 3 ورقات"
            for _ in 0..<3 {
                if !playerDeck.isEmpty { pot.append(playerDeck.removeFirst()) }
                if !aiDeck.isEmpty { pot.append(aiDeck.removeFirst()) }
            }
        }

        if playerDeck.isEmpty || aiDeck.isEmpty {
            endGame()
        }
    }

    private func endGame() {
        gameOver = true
        if playerDeck.count > aiDeck.count {
            wins += 1
            successHaptic()
            message = "🎉 كسبت الحرب كلها في \(rounds) جولة!"
        } else if aiDeck.count > playerDeck.count {
            message = "الكمبيوتر كسب الحرب — حظ أوفر"
        } else {
            message = "تعادل في الحرب!"
        }
    }
}
