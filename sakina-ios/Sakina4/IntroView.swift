import SwiftUI

/// Lighter intro (build 107, preview skyn-m-yn-ntrw-khf
/// approved by Dx, replacing the build-102 glass intro):
/// gold arch draws, crescent + star, «سكينة» on Sakina
/// green, ~1.7s, no blur/particles/video. RootView mounts
/// NOTHING under it, tap anywhere skips, hard cap opens
/// the app even if the animation never completes.
struct IntroView: View {
    let finish: () -> Void
    init(finish: @escaping () -> Void) {
        self.finish = finish
        SettingsRepair106.runOnce()
    }
    @Environment(\.colorScheme) private var scheme
    @State private var drawn = false
    @State private var shown = false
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
        // Build 107 lighter intro (preview
        // skyn-m-yn-ntrw-khf, approved by Dx): a gold arch
        // draws itself, crescent + star appear, «سكينة»
        // under it on Sakina green. ~1.7s, transform/opacity
        // only — no blur, no material, no particles, no
        // video, nothing mounted underneath. Tap anywhere
        // skips instantly; a hard cap guarantees entry
        // even if the animation never completes.
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Theme.hex(0x05, 0x44, 0x33),
                       Theme.hex(0x07, 0x1a, 0x13)]
                    : [Theme.hex(0xe8, 0xf3, 0xec),
                       Theme.hex(0xfa, 0xf6, 0xec)],
                startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                ZStack {
                    // Gold arch, drawn with trim.
                    ArchShape()
                        .trim(from: 0, to: drawn || !anyMotion ? 1 : 0)
                        .stroke(LinearGradient(
                            colors: [Theme.hex(0xd9, 0xa4, 0x41),
                                     Theme.hex(0xf6, 0xe3, 0xae)],
                            startPoint: .bottom, endPoint: .top),
                                style: StrokeStyle(lineWidth: 3,
                                                   lineCap: .round))
                        .frame(width: 190, height: 230)
                    VStack(spacing: 6) {
                        CrescentMoon()
                            .fill(LinearGradient(
                                colors: [Theme.hex(0xf6, 0xe3, 0xae),
                                         Theme.hex(0xd9, 0xa4, 0x41)],
                                startPoint: .top, endPoint: .bottom))
                            .frame(width: 84, height: 84)
                        Image(systemName: "star.fill")
                            .font(AppFont.ui(size: 16, weight: .bold))
                            .foregroundStyle(Theme.hex(0xd9, 0xa4, 0x41))
                    }
                    .scaleEffect(shown || !anyMotion ? 1 : 0.82)
                    .opacity(shown || !anyMotion ? 1 : 0)
                }
                .accessibilityHidden(true)
                Text(L10n.lang == "ar" || L10n.lang == "ur"
                     ? "سكينة" : "Sakina")
                    .font(AppFont.ui(size: 44, weight: .heavy))
                    .foregroundStyle(scheme == .dark
                                     ? .white : Theme.emerald)
                    .opacity(shown || !anyMotion ? 1 : 0)
                    .offset(y: shown || !anyMotion ? 0 : 10)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
        .onTapGesture { finishOnce() }
        .onAppear {
            if anyMotion {
                withAnimation(.timingCurve(0.32, 0.9, 0.3, 1,
                                           duration: 0.9)) {
                    drawn = true
                }
                withAnimation(.timingCurve(0.32, 0.9, 0.3, 1,
                                           duration: 0.7)
                              .delay(0.35)) {
                    shown = true
                }
            } else {
                drawn = true
                shown = true
            }
            // Hard cap, independent of the task below.
            DispatchQueue.main.asyncAfter(
                deadline: .now() + (anyMotion ? 2.0 : 0.9)) {
                finishOnce()
            }
        }
        .task {
            try? await Task.sleep(
                nanoseconds: anyMotion ? 1_700_000_000 : 600_000_000)
            if !Task.isCancelled { finishOnce() }
        }
    }
}

/// Mihrab arch outline for the lighter intro: two legs
/// and a pointed top, one path so trim draws it in one
/// stroke.
struct ArchShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.minX + 6, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + 6, y: rect.minY + h * 0.42))
        p.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY + 4),
            control: CGPoint(x: rect.minX + w * 0.08,
                             y: rect.minY + h * 0.14))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX - 6, y: rect.minY + h * 0.42),
            control: CGPoint(x: rect.maxX - w * 0.08,
                             y: rect.minY + h * 0.14))
        p.addLine(to: CGPoint(x: rect.maxX - 6, y: rect.maxY))
        return p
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
