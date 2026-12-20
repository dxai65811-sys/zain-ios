import SwiftUI
import UIKit

// MARK: - نموذج الورقة

enum Suit: Int, CaseIterable {
    case spades, hearts, diamonds, clubs

    var symbol: String {
        switch self {
        case .spades: return "♠"
        case .hearts: return "♥"
        case .diamonds: return "♦"
        case .clubs: return "♣"
        }
    }

    var isRed: Bool { self == .hearts || self == .diamonds }
}

struct PlayingCard: Identifiable, Equatable, Hashable {
    let suit: Suit
    let rank: Int // 1...13

    var id: String { "\(suit.rawValue)-\(rank)" }

    var label: String {
        switch rank {
        case 1: return "A"
        case 11: return "J"
        case 12: return "Q"
        case 13: return "K"
        default: return "\(rank)"
        }
    }

    var color: Color {
        suit.isRed ? Color(red: 0.80, green: 0.10, blue: 0.16) : Color(red: 0.10, green: 0.10, blue: 0.14)
    }

    static func fullDeck() -> [PlayingCard] {
        Suit.allCases.flatMap { suit in (1...13).map { PlayingCard(suit: suit, rank: $0) } }
    }
}

func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
    UIImpactFeedbackGenerator(style: style).impactOccurred()
}

func successHaptic() {
    UINotificationFeedbackGenerator().notificationOccurred(.success)
}

// MARK: - شكل الورقة

struct CardView: View {
    let card: PlayingCard
    var faceUp: Bool = true
    var width: CGFloat = 64
    var highlighted: Bool = false

    private var height: CGFloat { width * 1.42 }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: width * 0.13, style: .continuous)
                .fill(faceUp ? AnyShapeStyle(LinearGradient(
                        colors: [Color.white, Color(red: 0.94, green: 0.93, blue: 0.90)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                      : AnyShapeStyle(LinearGradient(
                        colors: [Color(red: 0.10, green: 0.16, blue: 0.42),
                                 Color(red: 0.16, green: 0.10, blue: 0.38)],
                        startPoint: .topLeading, endPoint: .bottomTrailing)))
                .shadow(color: .black.opacity(0.45), radius: 5, x: 0, y: 3)

            RoundedRectangle(cornerRadius: width * 0.13, style: .continuous)
                .stroke(highlighted ? Color(red: 0.95, green: 0.78, blue: 0.35)
                                    : Color.black.opacity(0.18),
                        lineWidth: highlighted ? 3 : 1)

            if faceUp {
                VStack {
                    HStack {
                        VStack(spacing: 0) {
                            Text(card.label)
                                .font(.system(size: width * 0.30, weight: .bold, design: .serif))
                            Text(card.suit.symbol)
                                .font(.system(size: width * 0.24))
                        }
                        .foregroundStyle(card.color)
                        Spacer()
                    }
                    Spacer()
                    Text(card.suit.symbol)
                        .font(.system(size: width * 0.62))
                        .foregroundStyle(card.color.opacity(0.92))
                    Spacer()
                    HStack {
                        Spacer()
                        VStack(spacing: 0) {
                            Text(card.suit.symbol)
                                .font(.system(size: width * 0.24))
                            Text(card.label)
                                .font(.system(size: width * 0.30, weight: .bold, design: .serif))
                        }
                        .foregroundStyle(card.color)
                        .rotationEffect(.degrees(180))
                    }
                }
                .padding(width * 0.09)
            } else {
                RoundedRectangle(cornerRadius: width * 0.09, style: .continuous)
                    .stroke(Color(red: 0.92, green: 0.78, blue: 0.42).opacity(0.85), lineWidth: 2)
                    .padding(width * 0.09)
                Text("♠")
                    .font(.system(size: width * 0.5))
                    .foregroundStyle(Color(red: 0.95, green: 0.82, blue: 0.48))
            }
        }
        .frame(width: width, height: height)
    }
}

// MARK: - الطاولة

struct TableBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.03, green: 0.20, blue: 0.13),
                         Color(red: 0.05, green: 0.34, blue: 0.22),
                         Color(red: 0.02, green: 0.14, blue: 0.10)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            Ellipse()
                .fill(RadialGradient(
                    colors: [Color(red: 0.14, green: 0.55, blue: 0.36).opacity(0.75),
                             Color.clear],
                    center: .center, startRadius: 10, endRadius: 340))
                .ignoresSafeArea()

            RoundedRectangle(cornerRadius: 42, style: .continuous)
                .stroke(LinearGradient(
                    colors: [Color(red: 0.95, green: 0.80, blue: 0.45),
                             Color(red: 0.62, green: 0.46, blue: 0.20),
                             Color(red: 0.95, green: 0.82, blue: 0.50)],
                    startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 4)
                .padding(10)
                .ignoresSafeArea()

            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                .padding(18)
                .ignoresSafeArea()
        }
    }
}

let goldGradient = LinearGradient(
    colors: [Color(red: 0.98, green: 0.86, blue: 0.54),
             Color(red: 0.85, green: 0.64, blue: 0.28),
             Color(red: 0.98, green: 0.88, blue: 0.62)],
    startPoint: .topLeading, endPoint: .bottomTrailing
)

struct GlassPanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
    }
}

struct GoldButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 13)
                .background(goldGradient, in: Capsule())
                .shadow(color: .black.opacity(0.35), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }
}
