import SwiftUI
import UIKit

// MARK: - Motion system (single owner)
//
// One motion system for the whole app, recreated natively in SwiftUI from
// the saved packages' patterns (Emil Kowalski spring values, GSAP-style
// stagger transferred from the approved website preview, Sonner toast
// entry, NumberFlow numeric transitions). Web packages are not imported.
//
// Rules that keep it light and always visible:
// - Card/template motion is visibility-only: it plays when a card appears
//   and re-arms when it disappears, so scrolling and tab switches replay
//   it, and off-screen cards cost nothing.
// - No timers, no repeatForever on whole screens. The only looping motion
//   is a small symbol pulse on the cover, stopped when it disappears.
// - Every motion reads the same MotionConfig from the environment plus
//   the system Reduce Motion setting; turning the master switch off (or
//   Reduce Motion on) settles everything instantly.

struct MotionConfig: Equatable {
    var master = true        // نظام الحركة الكامل
    var cards = true         // حركة البطاقات والقوالب
    var press = true         // حركة الضغط والهابتك
    var intro = true         // الانترو
    var enabled: Bool { master }
}

private struct MotionConfigKey: EnvironmentKey { static let defaultValue = MotionConfig() }
extension EnvironmentValues {
    var motionConfig: MotionConfig {
        get { self[MotionConfigKey.self] }
        set { self[MotionConfigKey.self] = newValue }
    }
}

enum MotionCurve {
    // Spring values in the Emil Kowalski style used across the saved
    // design package: quick settle, slight overshoot, no bounce fatigue.
    static let card = Animation.spring(response: 0.45, dampingFraction: 0.82)
    static let bar = Animation.spring(response: 0.35, dampingFraction: 0.82)
    static let section = Animation.spring(response: 0.40, dampingFraction: 0.88)
    static let press = Animation.spring(response: 0.22, dampingFraction: 0.70)
    static let toast = Animation.spring(response: 0.38, dampingFraction: 0.80)
    // Stagger only the first screenful; cards scrolled into view later
    // (e.g. deep in the 48-item library) enter quickly instead of
    // waiting out a long delay on every scroll.
    static func stagger(_ index: Int) -> Double { index <= 8 ? Double(index) * 0.06 : 0.05 }
}

// MARK: - Card / template entry (visibility-only, re-arms)

struct CardMotion: ViewModifier {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let index: Int
    @State private var shown = false

    private var active: Bool { config.enabled && config.cards && !reduceMotion }

    func body(content: Content) -> some View {
        content
            .opacity(active && !shown ? 0 : 1)
            .offset(y: active && !shown ? 26 : 0)
            .scaleEffect(active && !shown ? 0.965 : 1)
            .onAppear {
                guard active else { shown = true; return }
                withAnimation(MotionCurve.card.delay(MotionCurve.stagger(index))) { shown = true }
            }
            .onDisappear { shown = false }
    }
}

extension View {
    func cardMotion(index: Int = 0) -> some View { modifier(CardMotion(index: index)) }
}

// MARK: - Header entry

struct HeaderMotion: ViewModifier {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var shown = false

    private var active: Bool { config.enabled && config.cards && !reduceMotion }

    func body(content: Content) -> some View {
        content
            .opacity(active && !shown ? 0 : 1)
            .offset(x: active && !shown ? 22 : 0)
            .onAppear {
                guard active else { shown = true; return }
                withAnimation(MotionCurve.section) { shown = true }
            }
            .onDisappear { shown = false }
    }
}

extension View {
    func headerMotion() -> some View { modifier(HeaderMotion()) }
}

// MARK: - Press motion + haptics on everything tappable

struct PressMotionStyle: ButtonStyle {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let active = config.enabled && config.press && !reduceMotion
        return configuration.label
            .scaleEffect(active && configuration.isPressed ? 0.95 : 1)
            .opacity(active && configuration.isPressed ? 0.82 : 1)
            .animation(active ? MotionCurve.press : nil, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed && config.enabled && config.press {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
    }
}

// MARK: - Animated count (NumberFlow pattern, native)

struct AnimatedCount: View {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let value: Int
    var suffix = ""

    var body: some View {
        Text("\(value)\(suffix)")
            .contentTransition(.numericText())
            .animation(config.enabled && !reduceMotion ? MotionCurve.card : nil, value: value)
    }
}

// MARK: - Hook strength bar (animated fill)

struct HookBar: View {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let percent: Int
    @State private var shown = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.14))
                Capsule()
                    .fill(LinearGradient(colors: [.orange, .green], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * (shown ? CGFloat(min(max(percent, 0), 100)) / 100 : 0))
            }
        }
        .frame(height: 8)
        .onAppear { shown = true }
        .onDisappear { shown = false }
        .animation(config.enabled && config.cards && !reduceMotion ? MotionCurve.card : nil, value: percent)
        .animation(config.enabled && config.cards && !reduceMotion ? MotionCurve.card : nil, value: shown)
    }
}

// MARK: - Cover pulse (the only loop; visibility-gated)

struct CoverPulse: ViewModifier {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var pulsing = false

    private var active: Bool { config.enabled && config.cards && !reduceMotion }

    func body(content: Content) -> some View {
        content
            .scaleEffect(active && pulsing ? 1.08 : 1)
            .animation(active ? .easeInOut(duration: 1.6).repeatForever(autoreverses: true) : nil, value: pulsing)
            .onAppear { if active { pulsing = true } }
            .onDisappear { pulsing = false }
    }
}

extension View {
    func coverPulse() -> some View { modifier(CoverPulse()) }
}

// MARK: - Intro (cinematic, tap to skip, hang-proof)

struct IntroView: View {
    @Environment(\.motionConfig) var config
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.palette) var p
    let finish: () -> Void
    @State private var stage = 0
    @State private var done = false

    private var active: Bool { config.enabled && config.intro && !reduceMotion }

    var body: some View {
        ZStack {
            p.bg.ignoresSafeArea()
            VStack(spacing: 16) {
                Spacer()
                Image(systemName: "clapperboard.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.orange)
                    .scaleEffect(stage >= 1 ? 1 : 0.6)
                    .rotationEffect(.degrees(stage >= 1 ? 0 : -10))
                    .opacity(stage >= 1 ? 1 : 0)
                Text("إدارة المحتوى")
                    .font(.largeTitle.bold())
                    .foregroundStyle(p.text)
                    .opacity(stage >= 2 ? 1 : 0)
                    .offset(y: stage >= 2 ? 0 : 18)
                Text("قصص رعب مصوّرة · حكايات الزمن الجميل")
                    .font(.subheadline)
                    .foregroundStyle(p.sub)
                    .opacity(stage >= 3 ? 1 : 0)
                    .offset(y: stage >= 3 ? 0 : 14)
                Capsule()
                    .fill(Color.orange)
                    .frame(width: stage >= 3 ? 120 : 0, height: 4)
                Spacer()
                Text("اضغط للتخطي")
                    .font(.caption)
                    .foregroundStyle(p.sub)
                    .opacity(stage >= 2 ? 1 : 0)
                    .padding(.bottom, 28)
            }
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
        .onTapGesture { end() }
        .task {
            guard active else { end(); return }
            withAnimation(MotionCurve.card) { stage = 1 }
            try? await Task.sleep(nanoseconds: 350_000_000)
            if done { return }
            withAnimation(MotionCurve.section) { stage = 2 }
            try? await Task.sleep(nanoseconds: 400_000_000)
            if done { return }
            withAnimation(MotionCurve.section) { stage = 3 }
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            end()
        }
    }

    private func end() {
        guard !done else { return }
        done = true
        finish()
    }
}
