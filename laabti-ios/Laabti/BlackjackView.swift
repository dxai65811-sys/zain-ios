import SwiftUI

struct BlackjackView: View {
    @AppStorage("laabti.chips") private var chips = 1000
    @AppStorage("laabti.blackjackWins") private var wins = 0

    @State private var deck: [PlayingCard] = []
    @State private var player: [PlayingCard] = []
    @State private var dealer: [PlayingCard] = []
    @State private var bet = 50
    @State private var phase: Phase = .betting
    @State private var message = "اختر رهانك ووزّع الورق"

    enum Phase { case betting, playing, finished }

    var body: some View {
        ZStack {
            TableBackground()
            VStack(spacing: 16) {
                HStack {
                    Label("فيشاتك: \(chips)", systemImage: "circle.hexagongrid.fill")
                        .font(.headline)
                        .foregroundStyle(goldGradient)
                    Spacer()
                    if chips < 10 && phase == .betting {
                        Button("اشحن 1000 فيشة") { chips = 1000 }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal, 26)

                // الديلر
                VStack(spacing: 8) {
                    Text(phase == .playing ? "الديلر" : "الديلر: \(value(of: dealer))")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.85))
                    HStack(spacing: -16) {
                        ForEach(Array(dealer.enumerated()), id: \.element.id) { index, card in
                            CardView(card: card, faceUp: !(phase == .playing && index == 1), width: 62)
                        }
                        if dealer.isEmpty {
                            Text("لسه مفيش ورق")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(height: 88)
                        }
                    }
                }

                GlassPanel {
                    Text(message)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)

                // اللاعب
                VStack(spacing: 8) {
                    HStack(spacing: -16) {
                        ForEach(player) { card in
                            CardView(card: card, width: 68)
                        }
                        if player.isEmpty {
                            Text("ورقك هيظهر هنا")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(height: 97)
                        }
                    }
                    if !player.isEmpty {
                        Text("مجموعك: \(value(of: player))")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(goldGradient)
                    }
                }

                Spacer(minLength: 0)

                controls
                    .padding(.bottom, 26)
            }
            .padding(.top, 8)
        }
        .navigationTitle("بلاك جاك")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var controls: some View {
        switch phase {
        case .betting:
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    ForEach([10, 25, 50, 100, 250], id: \.self) { amount in
                        Button {
                            bet = amount
                            haptic()
                        } label: {
                            Text("\(amount)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(bet == amount ? .black : .white)
                                .frame(width: 54, height: 54)
                                .background(bet == amount ? AnyShapeStyle(goldGradient)
                                                           : AnyShapeStyle(Color.white.opacity(0.14)),
                                            in: Circle())
                                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                GoldButton(title: "وزّع الورق — رهان \(bet)", icon: "suit.spade.fill") { deal() }
                    .disabled(bet > chips)
                    .opacity(bet > chips ? 0.45 : 1)
            }
        case .playing:
            HStack(spacing: 12) {
                GoldButton(title: "اسحب", icon: "plus.circle.fill") { hit() }
                Button {
                    stand()
                } label: {
                    Label("اقف", systemImage: "hand.raised.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 13)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)

                if player.count == 2 && chips >= bet {
                    Button {
                        chips -= bet
                        bet *= 2
                        player.append(draw())
                        if value(of: player) > 21 {
                            finish()
                        } else {
                            stand()
                        }
                    } label: {
                        Label("ضاعف", systemImage: "xmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 13)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        case .finished:
            GoldButton(title: "جولة جديدة", icon: "arrow.clockwise") {
                phase = .betting
                player = []
                dealer = []
                message = "اختر رهانك ووزّع الورق"
            }
        }
    }

    // MARK: - المنطق

    private func draw() -> PlayingCard {
        if deck.isEmpty { deck = PlayingCard.fullDeck().shuffled() }
        return deck.removeLast()
    }

    private func deal() {
        guard bet <= chips else { return }
        chips -= bet
        deck = PlayingCard.fullDeck().shuffled()
        player = [draw(), draw()]
        dealer = [draw(), draw()]
        phase = .playing
        haptic(.medium)
        if value(of: player) == 21 {
            finish()
        } else {
            message = "مجموعك \(value(of: player)) — اسحب ولا تقف؟"
        }
    }

    private func hit() {
        player.append(draw())
        haptic()
        if value(of: player) > 21 {
            finish()
        } else if value(of: player) == 21 {
            stand()
        } else {
            message = "مجموعك \(value(of: player)) — اسحب ولا تقف؟"
        }
    }

    private func stand() {
        while value(of: dealer) < 17 {
            dealer.append(draw())
        }
        finish()
    }

    private func finish() {
        phase = .finished
        let mine = value(of: player)
        let theirs = value(of: dealer)
        if mine > 21 {
            message = "عدّيت 21 (\(mine)) — خسرت \(bet) فيشة"
        } else if mine == 21 && player.count == 2 && theirs != 21 {
            let prize = bet + bet * 3 / 2
            chips += prize
            wins += 1
            successHaptic()
            message = "🎉 بلاك جاك! كسبت \(prize - bet) فيشة"
        } else if theirs > 21 {
            chips += bet * 2
            wins += 1
            successHaptic()
            message = "الديلر عدّى 21 (\(theirs)) — كسبت \(bet) فيشة 🎉"
        } else if mine > theirs {
            chips += bet * 2
            wins += 1
            successHaptic()
            message = "\(mine) ضد \(theirs) — كسبت \(bet) فيشة 🎉"
        } else if mine == theirs {
            chips += bet
            message = "تعادل \(mine) — رجع لك رهانك"
        } else {
            message = "\(mine) ضد \(theirs) — خسرت \(bet) فيشة"
        }
    }

    private func value(of hand: [PlayingCard]) -> Int {
        var total = 0
        var aces = 0
        for card in hand {
            if card.rank == 1 {
                aces += 1
                total += 11
            } else {
                total += min(card.rank, 10)
            }
        }
        while total > 21 && aces > 0 {
            total -= 10
            aces -= 1
        }
        return total
    }
}
