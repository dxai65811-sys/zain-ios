import SwiftUI

@main
struct QuwetApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.dark)
        }
    }
}

enum Theme {
    static let bg = Color(red: 0.07, green: 0.015, blue: 0.04)
    static let burgundy = Color(red: 0.35, green: 0.03, blue: 0.13)
    static let rose = Color(red: 0.85, green: 0.25, blue: 0.42)
    static let gold = Color(red: 0.93, green: 0.78, blue: 0.45)
    static let roseGold = Color(red: 0.95, green: 0.70, blue: 0.58)
    static let card = Color.white.opacity(0.07)
}

struct PressAnimationStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed {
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
}
