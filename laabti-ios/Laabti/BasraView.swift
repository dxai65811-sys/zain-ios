import SwiftUI

struct BasraView: View {
    @AppStorage("laabti.difficulty") private var difficulty = 1
    @AppStorage("laabti.basraWins") private var wins = 0

    @State private var deck: [PlayingCard] = []
    @State private var playerHand: [PlayingCard] = []
    @State private var aiHand: [PlayingCard] = []
    @State private var table: [PlayingCard] = []
    @State private var playerPile: [PlayingCard] = []
    @State private var aiPile: [PlayingCard] = []
    @State private var playerBasras = 0
    @State private var aiBasras = 0
    @State private var lastCapturerIsPlayer: Bool? = nil
    @State private var message = "اضغط ورقة من يدك للعبها"
    @State private var gameOver = false
    @State private var aiThinking = false
    @State private var started = false

    var body: some View {
        ZStack {
            TableBackground()
            VStack(spacing: 14) {
                scoreBar

                // يد الكمبيوتر
                HStack(spacing: -18) {
                    ForEach(aiHand) { card in
                        CardView(card: card, faceUp: false, width: 52)
                    }
                    if aiHand.isEmpty {
                        Text("يد الكمبيوتر فاضية")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                            .frame(height: 74)
                    }
                }

                // الطاولة
                GlassPanel {
                    VStack(spacing: 10) {
                        Text(message)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)

                        if table.isEmpty {
                            Text("الطاولة فاضية — العب أي ورقة")
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.65))
                                .frame(height: 96)
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 8)], spacing: 8) {
                                ForEach(table) { card in
                                    CardView(card: card, width: 56)
                                }
                            }
                            .frame(minHeight: 96)
                        }

                        Text("باقي في الكوتشينة: \(deck.count) ورقة")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                }
                .padding(.horizontal, 16)

                Spacer(minLength: 0)

                if gameOver {
                    GlassPanel {
                        VStack(spacing: 10) {
                            Text(finalTitle)
                                .font(.title2.bold())
                                .foregroundStyle(goldGradient)
                            Text("نقاطك \(score(pile: playerPile, basras: playerBasras, isPlayer: true)) — نقاط الكمبيوتر \(score(pile: aiPile, basras: aiBasras, isPlayer: false))")
                                .foregroundStyle(.white)
                            GoldButton(title: "العب جولة جديدة", icon: "arrow.clockwise") { newGame() }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16)
                }

                // يد اللاعب
                HStack(spacing: 8) {
                    ForEach(playerHand) { card in
                        Button {
                            playPlayer(card)
                        } label: {
                            CardView(card: card, width: 68,
                                     highlighted: capture(for: card, on: table) != nil)
                        }
                        .buttonStyle(.plain)
                        .disabled(gameOver || aiThinking)
                    }
                }
                .padding(.bottom, 26)
            }
            .padding(.top, 8)
        }
        .navigationTitle("بصرة")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !started {
                started = true
                newGame()
            }
        }
    }

    private var scoreBar: some View {
        HStack {
            Label("أنت: \(playerPile.count) ورقة • بصرة \(playerBasras)", systemImage: "person.fill")
            Spacer()
            Label("الكمبيوتر: \(aiPile.count) ورقة • بصرة \(aiBasras)", systemImage: "cpu.fill")
        }
        .font(.caption.weight(.bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 26)
    }

    private var finalTitle: String {
        let mine = score(pile: playerPile, basras: playerBasras, isPlayer: true)
        let theirs = score(pile: aiPile, basras: aiBasras, isPlayer: false)
        if mine > theirs { return "🎉 كسبت البصرة!" }
        if mine < theirs { return "الكمبيوتر كسب الجولة" }
        return "تعادل!"
    }

    // MARK: - منطق اللعبة

    private func newGame() {
        deck = PlayingCard.fullDeck().shuffled()
        playerPile = []
        aiPile = []
        playerBasras = 0
        aiBasras = 0
        lastCapturerIsPlayer = nil
        gameOver = false
        aiThinking = false
        table = Array(deck.prefix(4))
        deck.removeFirst(4)
        dealHands()
        message = "اضغط ورقة من يدك للعبها — الورقة المضيئة تقدر تاكل"
    }

    private func dealHands() {
        playerHand = Array(deck.prefix(4))
        deck.removeFirst(min(4, deck.count))
        aiHand = Array(deck.prefix(4))
        deck.removeFirst(min(4, deck.count))
    }

    /// أفضل أكل ممكن بورقة معينة، أو nil لو مفيش أكل
    private func capture(for card: PlayingCard, on tableCards: [PlayingCard]) -> [PlayingCard]? {
        if tableCards.isEmpty { return nil }
        if card.rank == 11 { return tableCards } // الولد ياكل الكل
        if card.rank >= 12 {
            let matches = tableCards.filter { $0.rank == card.rank }
            return matches.isEmpty ? nil : matches
        }
        // ورقة برقم: تاكل نفس الرقم أو مجموع أوراق يساوي رقمها
        var best: [PlayingCard]? = nil
        let n = tableCards.count
        for mask in 1..<(1 << n) {
            var subset: [PlayingCard] = []
            var sum = 0
            var valid = true
            for i in 0..<n where mask & (1 << i) != 0 {
                let c = tableCards[i]
                if c.rank >= 11 { valid = false; break }
                subset.append(c)
                sum += c.rank
            }
            if valid && sum == card.rank {
                if best == nil || subset.count > (best?.count ?? 0) {
                    best = subset
                }
            }
        }
        return best
    }

    private func playPlayer(_ card: PlayingCard) {
        guard !gameOver, !aiThinking else { return }
        playerHand.removeAll { $0 == card }
        let eaten = applyPlay(card: card, isPlayer: true)
        message = eaten ? "أكلت! 👏 دور الكمبيوتر" : "رميت \(card.label)\(card.suit.symbol) — دور الكمبيوتر"
        afterTurn()
    }

    /// ينفذ اللعب ويرجع هل حصل أكل
    @discardableResult
    private func applyPlay(card: PlayingCard, isPlayer: Bool) -> Bool {
        haptic()
        if let eaten = capture(for: card, on: table) {
            let wasBasra = eaten.count == table.count
            table.removeAll { eaten.contains($0) }
            if isPlayer {
                playerPile.append(contentsOf: eaten + [card])
                if wasBasra { playerBasras += 1 }
            } else {
                aiPile.append(contentsOf: eaten + [card])
                if wasBasra { aiBasras += 1 }
            }
            lastCapturerIsPlayer = isPlayer
            if wasBasra { successHaptic() }
            return true
        }
        table.append(card)
        return false
    }

    private func afterTurn() {
        if playerHand.isEmpty && aiHand.isEmpty {
            if deck.isEmpty {
                finishGame()
                return
            }
            dealHands()
            message = "اتوزع ورق جديد — دورك"
            return
        }
        aiThinking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            aiPlay()
            aiThinking = false
            if playerHand.isEmpty && aiHand.isEmpty {
                if deck.isEmpty {
                    finishGame()
                } else {
                    dealHands()
                    message = "اتوزع ورق جديد — دورك"
                }
            }
        }
    }

    private func aiPlay() {
        guard !aiHand.isEmpty else { return }
        // قيّم كل ورقة: قيمة الأكل وعدد الأوراق
        var scored: [(card: PlayingCard, value: Int)] = aiHand.map { card in
            if let eaten = capture(for: card, on: table) {
                var value = eaten.count * 2
                if eaten.count == table.count { value += 10 } // بصرة
                value += eaten.reduce(0) { $0 + points(of: $1) }
                return (card, value)
            }
            return (card, -points(of: card)) // يرمي أقل ورقة قيمة
        }
        scored.sort { $0.value > $1.value }

        let chosen: PlayingCard
        switch difficulty {
        case 0: // سهل: غالبًا اختيار عشوائي
            chosen = Bool.random() ? (aiHand.randomElement() ?? scored[0].card) : scored[0].card
        case 2: // صعب: دايمًا الأفضل
            chosen = scored[0].card
        default: // متوسط: الأفضل غالبًا
            chosen = Int.random(in: 0..<4) == 0 ? (aiHand.randomElement() ?? scored[0].card) : scored[0].card
        }

        aiHand.removeAll { $0 == chosen }
        let eaten = applyPlay(card: chosen, isPlayer: false)
        message = eaten
            ? "الكمبيوتر أكل بورقة \(chosen.label)\(chosen.suit.symbol) — دورك"
            : "الكمبيوتر رمى \(chosen.label)\(chosen.suit.symbol) — دورك"
    }

    private func points(of card: PlayingCard) -> Int {
        if card.rank == 1 { return 1 }
        if card.rank == 11 { return 1 }
        if card.rank == 2 && card.suit == .clubs { return 2 }
        if card.rank == 10 && card.suit == .diamonds { return 3 }
        return 0
    }

    private func finishGame() {
        if !table.isEmpty {
            if lastCapturerIsPlayer == true {
                playerPile.append(contentsOf: table)
            } else if lastCapturerIsPlayer == false {
                aiPile.append(contentsOf: table)
            }
            table = []
        }
        gameOver = true
        let mine = score(pile: playerPile, basras: playerBasras, isPlayer: true)
        let theirs = score(pile: aiPile, basras: aiBasras, isPlayer: false)
        if mine > theirs {
            wins += 1
            successHaptic()
        }
        message = "خلصت الجولة"
    }

    private func score(pile: [PlayingCard], basras: Int, isPlayer: Bool) -> Int {
        var total = basras * 10
        total += pile.reduce(0) { $0 + points(of: $1) }
        let otherCount = isPlayer ? aiPile.count : playerPile.count
        if pile.count > otherCount { total += 30 }
        return total
    }
}
