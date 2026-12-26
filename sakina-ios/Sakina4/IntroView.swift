import SwiftUI

/// «هلال الفجر» intro (design 1, chosen by Dx 2026-12-26), matched
/// to preview `skyn-3-tsmymt-ntrw`: stroked two-arc crescent sliver
/// (outer r72 / inner r88 in a 168 box, tips east, no tilt) behind a
/// rounded-square icon, amber dawn wash + horizon, 10 star dots,
/// system-font wordmark. Sizes scaled by % of preview frame width
/// (ring 56%, icon 34.7%, wordmark 15.3%) — copying preview px as
/// points made build 83 look ~24% smaller than the preview.
struct IntroView: View {
    @Environment(\.colorScheme) private var scheme
    let finish: () -> Void
    @State private var crescent: CGFloat = 0
    @State private var dawn = false
    @State private var iconIn = false
    @State private var nameIn = false
    @State private var tagIn = false
    @State private var progress: CGFloat = 0
    @State private var finished = false
    private func finishOnce() {
        guard !finished else { return }
        finished = true
        finish()
    }
    /// Individual motion switches (build 92, BIG5): crescent draw
    /// follows the crescent switch, dawn/stars the reveal switch,
    /// icon pop the icons switch, name/tagline the entrance
    /// switch. An element whose switch is off appears in its
    /// final state instantly; Reduce Motion (or all four off)
    /// shows the finished frame for .4s. Timings/sizes otherwise
    /// unchanged — stars still complete (.45s delay + .5s fade)
    /// well before the 1.55s close.
    private var allMotionOff: Bool {
        MotionPrefs.reduceAll
            || (!MotionPrefs.crescent && !MotionPrefs.reveal
                && !MotionPrefs.icons && !MotionPrefs.entrance)
    }

    private var goldGrad: LinearGradient {
        LinearGradient(colors: [Color(red: 0.96, green: 0.83, blue: 0.53),
                                Color(red: 0.85, green: 0.64, blue: 0.25),
                                Color(red: 0.65, green: 0.45, blue: 0.12)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    private let stars: [(CGFloat, CGFloat, CGFloat)] = [
        (0.12, 0.14, 3), (0.84, 0.10, 2), (0.70, 0.22, 3), (0.22, 0.30, 2),
        (0.90, 0.34, 3), (0.08, 0.44, 2), (0.60, 0.08, 2), (0.36, 0.12, 3),
        (0.78, 0.46, 2), (0.16, 0.58, 2)]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                LinearGradient(colors: scheme == .dark
                               ? [Color(red: 0.016, green: 0.07, blue: 0.05),
                                  Color(red: 0.027, green: 0.14, blue: 0.10),
                                  Color(red: 0.04, green: 0.21, blue: 0.15)]
                               : [Color(red: 0.99, green: 0.97, blue: 0.93),
                                  Color(red: 0.97, green: 0.93, blue: 0.82),
                                  Color(red: 0.95, green: 0.87, blue: 0.68)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                // Dawn wash + horizon (same both themes in preview).
                VStack {
                    Spacer()
                    Ellipse()
                        .fill(RadialGradient(
                            colors: [Color(red: 1, green: 0.75, blue: 0.35).opacity(0.5),
                                     .clear],
                            center: .center, startRadius: 10, endRadius: w * 0.6))
                        .frame(width: w * 1.2, height: 118)
                        // No .blur: a 1.2-width shape blurred
                        // while fading re-renders offscreen every
                        // frame; the radial gradient is already soft.
                        .opacity(dawn ? 1 : 0)
                        .offset(y: -geo.size.height * 0.10)
                }
                .ignoresSafeArea()
                VStack {
                    Spacer()
                    Circle()
                        .fill(RadialGradient(
                            colors: [Color(red: 1, green: 0.80, blue: 0.43).opacity(0.95),
                                     Color(red: 0.94, green: 0.67, blue: 0.24).opacity(0.55),
                                     .clear],
                            center: .center, startRadius: 10, endRadius: w * 0.75))
                        .frame(width: w * 1.5, height: w * 1.5)
                        .offset(y: dawn ? w * 0.62 : w * 1.05)
                        .opacity(dawn ? 1 : 0.25)
                }
                .ignoresSafeArea()
                // 10 twinkling star dots at preview positions.
                ForEach(Array(stars.enumerated()), id: \.offset) { i, s in
                    Circle()
                        .fill(scheme == .dark
                              ? Color(red: 1, green: 0.91, blue: 0.72)
                              : Color(red: 0.79, green: 0.59, blue: 0.23))
                        .frame(width: s.2 + 1, height: s.2 + 1)
                        .position(x: geo.size.width * s.0,
                                  y: geo.size.height * s.1)
                        .opacity(dawn ? 0.85 : 0)
                        .animation(MotionPrefs.reveal
                                   ? .easeInOut(duration: 0.5)
                                       .delay(Double(i) * 0.05)
                                   : nil, value: dawn)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .center, spacing: 14) {
                    Spacer()
                    ZStack {
                        // Filled sliver (preview) fading in as the
                        // outline draws, not outline only.
                        CrescentSliver()
                            .fill(goldGrad)
                            .opacity(Double(crescent) * 0.9)
                            .frame(width: geo.size.width * 0.56,
                                   height: geo.size.width * 0.56)
                        CrescentSliver()
                            .trim(from: 0, to: crescent)
                            .stroke(goldGrad, style: StrokeStyle(
                                lineWidth: geo.size.width * 0.021,
                                lineCap: .round))
                            .frame(width: geo.size.width * 0.56,
                                   height: geo.size.width * 0.56)
                            .shadow(color: Color(red: 0.93, green: 0.76, blue: 0.42)
                                        .opacity(0.6), radius: 4)
                        Image("SakinaIcon")
                            .resizable().scaledToFit()
                            .frame(width: geo.size.width * 0.347, height: geo.size.width * 0.347)
                            .clipShape(RoundedRectangle(cornerRadius: geo.size.width * 0.347 * 0.24))
                            .overlay(RoundedRectangle(cornerRadius: geo.size.width * 0.347 * 0.24)
                                .stroke(Color(red: 0.93, green: 0.76, blue: 0.42)
                                            .opacity(0.35), lineWidth: 1))
                            .shadow(color: .black.opacity(0.45), radius: 8, y: 6)
                            .scaleEffect(iconIn ? 1 : 0.55)
                            .offset(y: iconIn ? 0 : 14)
                            .opacity(iconIn ? 1 : 0)
                    }
                    VStack(alignment: .center, spacing: 8) {
                        Text(L10n.lang == "ar" || L10n.lang == "ur" ? "سكينة" : "Sakina")
                            .font(AppFont.ui(size: geo.size.width * 0.153, weight: .heavy))
                            .foregroundStyle(scheme == .dark
                                             ? Color(red: 0.96, green: 0.94, blue: 0.87)
                                             : Color(red: 0.17, green: 0.14, blue: 0.07))
                            .opacity(nameIn ? 1 : 0)
                            .offset(y: nameIn ? 0 : 8)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityAddTraits(.isHeader)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, alignment: .center)
                        Text(L10n.t("calmTagline"))
                            .font(AppFont.ui(size: 15, weight: .semibold))
                            .foregroundStyle(scheme == .dark
                                             ? Color(red: 0.96, green: 0.94, blue: 0.87)
                                             : Color(red: 0.17, green: 0.14, blue: 0.07))
                            .opacity(tagIn ? 0.75 : 0)
                    }
                    Spacer()
                    ZStack {
                        Capsule().fill(Color.white.opacity(0.25))
                        Capsule().fill(goldGrad)
                            .scaleEffect(x: max(0.0001, progress), y: 1,
                                         anchor: UnitPoint(x: L10n.isRTL ? 1 : 0,
                                                           y: 0.5))
                    }
                    .frame(width: geo.size.width * 0.44, height: 3)
                    .padding(.bottom, 44)
                    .accessibilityHidden(true)
                }
                .frame(width: geo.size.width, height: geo.size.height,
                       alignment: .center)
                VStack {
                    Button(L10n.t("skip")) { finishOnce() }
                        .buttonStyle(PressMotionStyle())
                        .accessibilityLabel(L10n.t("skip"))
                        .font(AppFont.ui(size: 13, weight: .bold))
                        .foregroundStyle(scheme == .dark ? .white : Color(red: 0.17, green: 0.14, blue: 0.07))
                        .padding(.horizontal, 18).padding(.vertical, 8)
                        .frame(minHeight: 36)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(goldGrad, lineWidth: 1))
                    Spacer()
                }
                .frame(width: geo.size.width, height: geo.size.height,
                       alignment: .top)
                .padding(.top, geo.safeAreaInsets.top + 12)
            }
        }
        .onAppear {
            if allMotionOff {
                crescent = 1; dawn = true; iconIn = true; nameIn = true; tagIn = true
                progress = 1
            } else {
                // Progress runs the intro's real length: whole
                // intro 1.55s, home settled underneath. Each
                // element animates only if its own switch is on,
                // otherwise it is set to its final state now.
                withAnimation(.linear(duration: 1.35).delay(0.05)) { progress = 1 }
                if MotionPrefs.reveal {
                    withAnimation(.timingCurve(0.22, 0.8, 0.3, 1, duration: 1.4)) {
                        dawn = true
                    }
                } else { dawn = true }
                if MotionPrefs.crescent {
                    withAnimation(.timingCurve(0.6, 0.05, 0.3, 1, duration: 0.9).delay(0.1)) {
                        crescent = 1
                    }
                } else { crescent = 1 }
                if MotionPrefs.icons {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.7).delay(0.3)) {
                        iconIn = true
                    }
                } else { iconIn = true }
                if MotionPrefs.entrance {
                    withAnimation(.easeOut(duration: 0.45).delay(0.55)) { nameIn = true }
                    withAnimation(.easeOut(duration: 0.4).delay(0.75)) { tagIn = true }
                } else { nameIn = true; tagIn = true }
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: allMotionOff
                                  ? 400_000_000 : 1_550_000_000)
            if !Task.isCancelled { finishOnce() }
        }
        .onTapGesture { finishOnce() }
    }
}

/// Preview crescent: closed sliver between outer arc r72 (centre
/// 89.4,84) and inner arc r88 (centre 63.5,84) in a 168 box, tips
/// at (126,22)/(126,146) east, belly west, no rotation.
struct CrescentSliver: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 168
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * s, y: rect.minY + y * s)
        }
        var path = Path()
        path.move(to: pt(126, 22))
        // Outer arc: long way through west to bottom tip.
        let c1 = (89.4, 84.0), r1 = 72.0
        let a1 = atan2(22 - c1.1, 126 - c1.0)
        for i in 1...64 {
            let a = a1 - (Double.pi * 2 - 2 * abs(a1)) * Double(i) / 64
            path.addLine(to: pt(CGFloat(c1.0 + r1 * cos(a)),
                                CGFloat(c1.1 + r1 * sin(a))))
        }
        // Inner arc back: long way through west to top tip.
        let c2 = (63.5, 84.0), r2 = 88.0
        let a2 = atan2(146 - c2.1, 126 - c2.0)
        for i in 1...64 {
            let a = a2 + (Double.pi * 2 - 2 * a2) * Double(i) / 64
            path.addLine(to: pt(CGFloat(c2.0 + r2 * cos(a)),
                                CGFloat(c2.1 + r2 * sin(a))))
        }
        path.closeSubpath()
        return path
    }
}
