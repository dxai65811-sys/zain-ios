import SwiftUI

/// «الزجاجي» intro (build 102, chosen by Dx from the preview):
/// light Liquid-Glass card over a dawn ground, correct
/// single-arc crescent (one path, two arcs — never two
/// even-odd circles, which read as an eclipse), Arabic by
/// default, tap anywhere or «تخطي» to close. Lightweight by
/// design: RootView mounts NOTHING under it (no home, bar,
/// toast, quran or notifications until it closes), so no
/// launch work can block its close timer.
struct IntroView: View {
    let finish: () -> Void
    init(finish: @escaping () -> Void) {
        self.finish = finish
        // Build 106 repair before the first frame decides
        // motion/appearance (also hooked into DefaultsCache;
        // idempotent, flag check only after the first run).
        SettingsRepair106.runOnce()
    }
    @Environment(\.colorScheme) private var scheme
    @State private var in_ = false
    @State private var finished = false
    private func finishOnce() {
        guard !finished else { return }
        finished = true
        finish()
    }
    private var anyMotion: Bool {
        MotionPrefs.crescent || MotionPrefs.entrance
    }
    var body: some View {
        ZStack {
            // Sakina green dawn (build 106): the dark ground
            // was navy #071A2E at the top, which read as a
            // different app. Deep emerald -> dark green ->
            // warm gold, same glass card/tap-to-skip design.
            LinearGradient(
                colors: scheme == .dark
                    ? [Theme.hex(0x05, 0x44, 0x33),
                       Theme.hex(0x07, 0x1a, 0x13),
                       Theme.hex(0x7a, 0x4d, 0x16)]
                    : [Theme.hex(0xe8, 0xf3, 0xec),
                       Theme.hex(0xfa, 0xf6, 0xec),
                       Theme.hex(0xf3, 0xd9, 0xa8)],
                startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay(Circle().stroke(
                            Color.white.opacity(0.55), lineWidth: 1))
                        .frame(width: 168, height: 168)
                        .shadow(color: Theme.emerald.opacity(0.25),
                                radius: 30, y: 12)
                    CrescentMoon()
                        .fill(LinearGradient(
                            colors: [Theme.hex(0xf6, 0xe3, 0xae),
                                     Theme.hex(0xd9, 0xa4, 0x41)],
                            startPoint: .top, endPoint: .bottom))
                        .frame(width: 104, height: 104)
                }
                .scaleEffect(in_ || !anyMotion ? 1 : 0.86)
                .offset(y: in_ || !anyMotion ? 0 : 34)
                .opacity(in_ || !anyMotion ? 1 : 0)
                .accessibilityHidden(true)
                Text(L10n.lang == "ar" || L10n.lang == "ur"
                     ? "سكينة" : "Sakina")
                    .font(AppFont.ui(size: 46, weight: .heavy))
                    .foregroundStyle(scheme == .dark
                                     ? .white : Theme.emerald)
                    .opacity(in_ || !anyMotion ? 1 : 0)
                    .offset(y: in_ || !anyMotion ? 0 : 12)
                    .accessibilityAddTraits(.isHeader)
                Text(L10n.t("calmTagline"))
                    .font(AppFont.ui(size: 15, weight: .semibold))
                    .foregroundStyle(scheme == .dark
                                     ? Theme.hex(0xcf, 0xe3, 0xd6)
                                     : Theme.hex(0x3d, 0x5c, 0x4d))
                    .opacity(in_ || !anyMotion ? 1 : 0)
                Text(L10n.t("fajrCrescentName"))
                    .font(AppFont.ui(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.hex(0xb8, 0x86, 0x2e))
                    .padding(.horizontal, 16).padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(
                        Color.white.opacity(0.5), lineWidth: 1))
                    .opacity(in_ || !anyMotion ? 1 : 0)
                Button(L10n.t("skip")) { finishOnce() }
                    .font(AppFont.ui(size: 15, weight: .bold))
                    .foregroundStyle(scheme == .dark
                                     ? .white : Theme.emerald)
                    .padding(.horizontal, 30).padding(.vertical, 10)
                    .frame(minHeight: 44)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(
                        Color.white.opacity(0.5), lineWidth: 1))
                    .padding(.top, 22)
                    .accessibilityLabel(L10n.t("skip"))
                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
        .onTapGesture { finishOnce() }
        .onAppear {
            if anyMotion {
                withAnimation(.timingCurve(0.32, 0.9, 0.3, 1,
                                           duration: 1.1)) { in_ = true }
            } else { in_ = true }
        }
        .task {
            // One plain timer, nothing mounted underneath to
            // starve it. No scenePhase handling: a transient
            // interruption must not freeze the intro (build
            // 101 medium) — the sleep simply completes.
            try? await Task.sleep(
                nanoseconds: anyMotion ? 1_900_000_000 : 700_000_000)
            if !Task.isCancelled { finishOnce() }
        }
    }
}

/// True crescent as ONE path: outer arc + inner arc back,
/// tips north-east, belly south-west. The old even-odd
/// two-circle fill protruded past the outer circle and
/// rendered as an eclipse (Dx screenshot, build 101).
struct CrescentMoon: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let c = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        p.addArc(center: c, radius: s * 0.42,
                 startAngle: .degrees(-58), endAngle: .degrees(238),
                 clockwise: false)
        p.addArc(center: CGPoint(x: c.x + s * 0.16, y: c.y - s * 0.13),
                 radius: s * 0.36,
                 startAngle: .degrees(238), endAngle: .degrees(-58),
                 clockwise: true)
        p.closeSubpath()
        return p
    }
}
