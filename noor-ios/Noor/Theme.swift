import SwiftUI
import UIKit

enum NoorTheme {
    static let gold = Color(red: 0.85, green: 0.68, blue: 0.35)
    static let brightGold = Color(red: 0.98, green: 0.85, blue: 0.52)
    static let deepGold = Color(red: 0.85, green: 0.64, blue: 0.28)
    static let emerald = Color(red: 0.16, green: 0.72, blue: 0.55)

    static var goldGradient: LinearGradient {
        LinearGradient(colors: [brightGold, deepGold, brightGold],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct NoorBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.02, green: 0.02, blue: 0.02),
                         Color(red: 0.10, green: 0.08, blue: 0.04),
                         Color.black],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            GeometryReader { geo in
                ForEach(0..<36, id: \.self) { index in
                    Circle()
                        .fill(Color.white.opacity(0.20 + pseudoRandom(index * 91) * 0.5))
                        .frame(width: index % 5 == 0 ? 3 : 1.6)
                        .position(
                            x: pseudoRandom(index * 37 + 11) * geo.size.width,
                            y: pseudoRandom(index * 53 + 7) * geo.size.height * 0.7
                        )
                }
            }
            .ignoresSafeArea()

            VStack {
                HStack {
                    Spacer()
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 90))
                        .foregroundStyle(NoorTheme.gold.opacity(0.12))
                        .padding(.trailing, 8)
                }
                Spacer()
            }
        }
    }

    private func pseudoRandom(_ seed: Int) -> CGFloat {
        let value = sin(Double(seed) * 12.9898) * 43758.5453
        return CGFloat(value - floor(value))
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var interactive = false

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26, *) {
                if interactive {
                    content.glassEffect(
                        .regular.tint(NoorTheme.gold.opacity(0.22)).interactive(),
                        in: .rect(cornerRadius: cornerRadius)
                    )
                } else {
                    content.glassEffect(
                        .regular.tint(NoorTheme.gold.opacity(0.14)),
                        in: .rect(cornerRadius: cornerRadius)
                    )
                }
            } else {
                content.background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                )
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(NoorTheme.gold.opacity(0.40), lineWidth: 1)
        )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, interactive: Bool = false) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, interactive: interactive))
    }
}

struct PressAnimationStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.32, dampingFraction: 0.55),
                       value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
    }
}

struct ScreenHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }
}
