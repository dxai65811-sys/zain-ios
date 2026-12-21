import SwiftUI

@main
struct QuwetApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

enum Theme {
    static let bg = Color(red: 0.05, green: 0.01, blue: 0.03)
    static let burgundy = Color(red: 0.38, green: 0.03, blue: 0.14)
    static let wine = Color(red: 0.55, green: 0.07, blue: 0.22)
    static let rose = Color(red: 0.90, green: 0.30, blue: 0.47)
    static let gold = Color(red: 0.95, green: 0.80, blue: 0.47)
    static let roseGold = Color(red: 0.96, green: 0.71, blue: 0.59)
    static let card = Color.white.opacity(0.07)
    static let accentGradient = LinearGradient(colors: [gold, roseGold, rose],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct PressAnimationStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed && (UserDefaults.standard.object(forKey: "hapticsOn") as? Bool ?? true) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
    }
}

extension View {
    func glassCard(corner: CGFloat = 18) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Theme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .stroke(Theme.gold.opacity(0.35), lineWidth: 1)
                )
        )
    }

    /// Real Liquid Glass on iOS 26, frosted material fallback below.
    @ViewBuilder
    func liquidGlass(corner: CGFloat = 28) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(Theme.burgundy.opacity(0.35)).interactive(),
                             in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        } else {
            self.background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .stroke(LinearGradient(colors: [Theme.gold.opacity(0.55), Theme.rose.opacity(0.35)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
            )
        }
    }
}
