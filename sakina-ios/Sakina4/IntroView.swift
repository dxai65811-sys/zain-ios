import SwiftUI

/// «هلال الفجر» intro — trial-website shape and proportions:
/// glowing disc 33.8% of width (132pt at 390pt, capped at
/// 168pt on wider phones), moon glyph box 88/132 of the
/// disc, name 10.3% of width (capped 48pt),
/// tagline, «هلال الفجر» pill, skip pill. Motion: fajrRise
/// 1.6s cubic(.32,.9,.3,1) from y46 scale .82 opacity 0; name
/// fajrFade 1.1s delay .35 y12; tagline delay .55; finished
/// frame forced at 1.65s, held, close at 2.05s with the .45s
/// exit fade in RootView — or promptly (0.7s) under Reduce
/// Motion / both intro switches off, instead of holding a
/// static frame for the full duration.
/// Stars at the website's five positions. Dark in both
/// themes, like the website. No app icon in the disc.
/// Build 95 (Dx: «الانترو مش كامل» — screenshot showed the
/// intro frozen mid-animation, name/tagline faded, crescent
/// small and off-centre in its glow): the glow gradient is
/// centred on the disc (was 0.38/0.30, making the centred
/// crescent look low-right), the crescent is larger, badge/
/// skip fade in with the tagline instead of sitting at full
/// opacity over a half-faded name, and ONE timeline task
/// guarantees the final frame — all states forced to their
/// finished values at 1.65s and held before closing at
/// 2.05s — so a main-thread hitch can no longer leave the
/// intro half-drawn. Heavy launch work (notification
/// reschedule) is deferred until after the intro in RootView.
struct IntroView: View {
    let finish: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @State private var discIn = false
    @State private var nameIn = false
    @State private var tagIn = false
    @State private var finished = false
    /// Entrance animations start only while the scene is
    /// active (build 98, MED2): launching straight into the
    /// background used to run the whole intro unseen, finish
    /// it there, and consume the home entrance behind it.
    @State private var started = false
    private func finishOnce() {
        guard !finished else { return }
        finished = true
        finish()
    }
    /// Switch mapping: disc rise follows the crescent switch,
    /// name/tagline the entrance switch (decoupled: either
    /// one off still shows its part finished, the other
    /// animates); Reduce Motion (or both off) shows the
    /// finished frame and closes at 0.7s. Otherwise the
    /// finished frame is forced at 1.65s, held .4s, and the
    /// intro closes at 2.05s; tap anywhere or the skip pill
    /// closes early.
    private var discMotion: Bool { MotionPrefs.crescent }
    private var textMotion: Bool { MotionPrefs.entrance }
    private var anyMotion: Bool { discMotion || textMotion }

    private func startIfActive() {
        guard !started, scenePhase == .active else { return }
        started = true
        if discMotion {
            withAnimation(.timingCurve(0.32, 0.9, 0.3, 1,
                                       duration: 1.6)) {
                discIn = true
            }
        } else { discIn = true }
        if textMotion {
            withAnimation(.easeOut(duration: 1.1).delay(0.35)) {
                nameIn = true
            }
            withAnimation(.easeOut(duration: 1.1).delay(0.55)) {
                tagIn = true
            }
        } else { nameIn = true; tagIn = true }
    }

    private let stars: [(CGFloat, CGFloat, CGFloat)] = [
        (0.18, 0.16, 2), (0.78, 0.12, 1.6), (0.64, 0.28, 1.8),
        (0.30, 0.34, 1.4), (0.88, 0.36, 1.6)]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let disc = min(w * 0.338, 168)
            ZStack {
                // Website ground: gold dawn radial at 50% 108%
                // over the 175deg emerald-to-brown linear.
                LinearGradient(
                    stops: [
                        .init(color: Theme.hex(0x07, 0x1a, 0x2e), location: 0),
                        .init(color: Theme.hex(0x0b, 0x3d, 0x2e), location: 0.52),
                        .init(color: Theme.hex(0x0e, 0x5c, 0x43), location: 0.78),
                        .init(color: Theme.hex(0x7a, 0x4d, 0x16), location: 1)],
                    startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                RadialGradient(
                    colors: [Color(red: 232 / 255, green: 165 / 255,
                                   blue: 75 / 255).opacity(0.85),
                             Color(red: 232 / 255, green: 165 / 255,
                                   blue: 75 / 255).opacity(0)],
                    center: UnitPoint(x: 0.5, y: 1.08),
                    startRadius: 10, endRadius: geo.size.height * 0.55)
                    .ignoresSafeArea()
                ForEach(Array(stars.enumerated()), id: \.offset) { _, s in
                    Circle()
                        .fill(Color.white)
                        .frame(width: s.2 * 2, height: s.2 * 2)
                        .position(x: geo.size.width * s.0,
                                  y: geo.size.height * s.1)
                        .opacity(discIn || !discMotion ? 0.8 : 0)
                        .accessibilityHidden(true)
                }
                VStack(spacing: 10) {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(RadialGradient(
                                stops: [
                                    .init(color: Color(red: 1, green: 233 / 255,
                                                       blue: 176 / 255)
                                        .opacity(0.95), location: 0),
                                    .init(color: Color(red: 221 / 255,
                                                       green: 177 / 255,
                                                       blue: 94 / 255)
                                        .opacity(0.28), location: 0.58),
                                    .init(color: Color(red: 221 / 255,
                                                       green: 177 / 255,
                                                       blue: 94 / 255)
                                        .opacity(0), location: 0.72)],
                                center: UnitPoint(x: 0.5, y: 0.5),
                                startRadius: 4, endRadius: disc * 0.55))
                            .frame(width: disc, height: disc)
                            .shadow(color: Color(red: 232 / 255,
                                                 green: 165 / 255,
                                                 blue: 75 / 255)
                                        .opacity(0.55),
                                    radius: 35)
                        CrescentMoon()
                            .fill(Color(red: 246 / 255, green: 227 / 255,
                                        blue: 174 / 255),
                                  style: FillStyle(eoFill: true))
                            .frame(width: disc * 88 / 132,
                                   height: disc * 88 / 132)
                            .shadow(color: .black.opacity(0.4),
                                    radius: 9, y: 6)
                    }
                    .scaleEffect(discIn || !discMotion ? 1 : 0.82)
                    .offset(y: discIn || !discMotion ? 0 : 46)
                    .opacity(discIn || !discMotion ? 1 : 0)
                    .accessibilityHidden(true)
                    Text(L10n.lang == "ar" || L10n.lang == "ur"
                         ? "سكينة" : "Sakina")
                        .font(AppFont.ui(size: min(w * 0.103, 48),
                                         weight: .heavy))
                        .foregroundStyle(.white)
                        .opacity(nameIn || !textMotion ? 1 : 0)
                        .offset(y: nameIn || !textMotion ? 0 : 12)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHidden(!(nameIn || !textMotion))
                    Text(L10n.t("calmTagline"))
                        .font(AppFont.ui(size: 15, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(Theme.hex(0xcf, 0xe3, 0xd6))
                        .opacity(tagIn || !textMotion ? 1 : 0)
                        .offset(y: tagIn || !textMotion ? 0 : 12)
                        .accessibilityHidden(!(tagIn || !textMotion))
                    Text(L10n.t("fajrCrescentName"))
                        .font(AppFont.ui(size: 13, weight: .semibold))
                        .foregroundStyle(Color(red: 1, green: 233 / 255,
                                               blue: 176 / 255))
                        .padding(.horizontal, 16).padding(.vertical, 5)
                        .overlay(Capsule().stroke(
                            Color(red: 1, green: 233 / 255, blue: 176 / 255)
                                .opacity(0.45), lineWidth: 1))
                        .padding(.top, 4)
                        .opacity(tagIn || !textMotion ? 1 : 0)
                        .offset(y: tagIn || !textMotion ? 0 : 12)
                        .accessibilityHidden(!(tagIn || !textMotion))
                    Button(L10n.t("skip")) { finishOnce() }
                        .buttonStyle(PressMotionStyle())
                        .accessibilityLabel(L10n.t("skip"))
                        .font(AppFont.ui(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 28).padding(.vertical, 10)
                        .frame(minHeight: 44)
                        .overlay(Capsule().stroke(
                            Color.white.opacity(0.4), lineWidth: 1))
                        .padding(.top, 26)
                        .opacity(tagIn || !textMotion ? 1 : 0)
                        // Invisible skip must not be tappable or
                        // VoiceOver-reachable before it fades in.
                        .allowsHitTesting(tagIn || !textMotion)
                        .accessibilityHidden(!(tagIn || !textMotion))
                    Spacer()
                }
                .padding(.horizontal, 24)
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .onAppear { startIfActive() }
        .task {
            // Timeline counts ACTIVE time only (build 98,
            // MED2): backgrounding mid-intro pauses the clock
            // instead of completing unseen and releasing the
            // home entrance (pageIsActive = !showIntro) into
            // the background. On return the remaining intro
            // time plays out in front of the user.
            let total = anyMotion ? 2.05 : 0.7
            var elapsed = 0.0
            var forced = !anyMotion
            if forced {
                discIn = true; nameIn = true; tagIn = true
            }
            while elapsed < total {
                if Task.isCancelled || finished { return }
                if scenePhase == .active {
                    try? await Task.sleep(nanoseconds: 50_000_000)
                    elapsed += 0.05
                    if !forced, elapsed >= 1.65 {
                        // Disc ends 1.6s, tagline .55+1.1=1.65s:
                        // force the finished frame (no animation)
                        // and hold it so it is seen complete.
                        forced = true
                        var t = Transaction()
                        t.disablesAnimations = true
                        withTransaction(t) {
                            discIn = true; nameIn = true; tagIn = true
                        }
                    }
                } else {
                    try? await Task.sleep(nanoseconds: 200_000_000)
                }
            }
            // Backgrounded during the final tick: wait for the
            // foreground instead of dropping the finish (the
            // intro would stick until tapped) or finishing
            // unseen in the background.
            while scenePhase != .active, !Task.isCancelled, !finished {
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
            if !Task.isCancelled { finishOnce() }
        }
        .onChange(of: scenePhase) { _, phase in
            // Returning to the foreground starts a not-yet-
            // started entrance; a started one simply resumes
            // its paused timeline above. No forced finished
            // frame on backgrounding any more: that consumed
            // the intro (and then the home entrance) unseen.
            if phase == .active { startIfActive() }
        }
        .onTapGesture { finishOnce() }
    }
}

/// Website moon (#i-moon, 24 box): outer circle centre (12,12)
/// r8.5 cut by an offset inner circle, tips toward the
/// north-east, belly south-west. Even-odd fill of the two
/// circles gives a true crescent fully inside its box.
struct CrescentMoon: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 24
        let ox = rect.minX + (rect.width - 24 * s) / 2
        let oy = rect.minY + (rect.height - 24 * s) / 2
        func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: ox + (cx - r) * s,
                                   y: oy + (cy - r) * s,
                                   width: 2 * r * s, height: 2 * r * s))
        }
        var path = circle(12, 12, 8.5)
        path.addPath(circle(15.2, 8.8, 7.4))
        return path
    }
}
