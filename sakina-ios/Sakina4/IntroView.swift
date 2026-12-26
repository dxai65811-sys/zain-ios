import SwiftUI

/// «هلال الفجر» intro (design 1, chosen by Dx 2026-12-26): a golden
/// crescent draws itself around the app icon, dawn light rises from
/// below, and «سكينة» appears gradually. ~2s, tap to skip,
/// light/dark aware with the matching icon variant.
struct IntroView: View {
    @Environment(\.colorScheme) private var scheme
    let finish: () -> Void
    @State private var crescent: CGFloat = 0
    @State private var dawn = false
    @State private var iconIn = false
    @State private var nameIn = false
    @State private var tagIn = false

    var body: some View {
        ZStack {
            LinearGradient(colors: scheme == .dark
                           ? [Color(red: 0.02, green: 0.09, blue: 0.07),
                              Color(red: 0.01, green: 0.05, blue: 0.04)]
                           : [Color(red: 0.98, green: 0.95, blue: 0.87),
                              Color(red: 0.93, green: 0.97, blue: 0.93)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            // Dawn light rising from the horizon.
            VStack {
                Spacer()
                Ellipse()
                    .fill(RadialGradient(
                        colors: [Theme.goldLight.opacity(scheme == .dark ? 0.50 : 0.65),
                                 Theme.gold.opacity(0.22), .clear],
                        center: .center, startRadius: 10, endRadius: 240))
                    .frame(width: 560, height: 320)
                    .offset(y: dawn ? 110 : 300)
                    .opacity(dawn ? 1 : 0)
            }
            .ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(RadialGradient(
                            colors: [Theme.goldLight.opacity(0.45),
                                     Theme.gold.opacity(0.10), .clear],
                            center: .center, startRadius: 10, endRadius: 130))
                        .frame(width: 260, height: 260)
                        .opacity(iconIn ? 1 : 0)
                    Image("SakinaIcon")
                        .resizable().scaledToFill()
                        .frame(width: 132, height: 132)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.gold.opacity(0.6), lineWidth: 1.5))
                        .scaleEffect(iconIn ? 1 : 0.82)
                        .opacity(iconIn ? 1 : 0)
                    // Golden crescent drawing around the icon: a thick
                    // arc with round caps, opening toward the upper
                    // leading side, star sparkle at its tip.
                    Circle()
                        .trim(from: 0, to: crescent * 0.80)
                        .stroke(LinearGradient(
                            colors: [Theme.goldLight, Theme.gold, Theme.goldLight],
                            startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 11, lineCap: .round))
                        .frame(width: 186, height: 186)
                        .rotationEffect(.degrees(38))
                        .shadow(color: Theme.gold.opacity(0.55), radius: 8)
                    Image(systemName: "sparkles")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.gold)
                        .offset(x: 74, y: -74)
                        .scaleEffect(crescent > 0.92 ? 1 : 0.2)
                        .opacity(crescent > 0.92 ? 1 : 0)
                }
                VStack(spacing: 8) {
                    Text(L10n.lang == "ar" || L10n.lang == "ur" ? "سكينة" : "Sakina")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(scheme == .dark ? .white : Theme.emeraldDeep)
                        .opacity(nameIn ? 1 : 0)
                        .offset(y: nameIn ? 0 : 14)
                        .blur(radius: nameIn ? 0 : 6)
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.gold, Theme.goldLight],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: nameIn ? 72 : 0, height: 4)
                    Text(L10n.t("calmTagline")).font(.headline)
                        .foregroundStyle(Theme.gold)
                        .opacity(tagIn ? 1 : 0)
                        .offset(y: tagIn ? 0 : 8)
                }
                Spacer()
                Button(L10n.t("skip")) { finish() }
                    .font(.subheadline.bold()).foregroundStyle(.secondary)
                    .frame(minWidth: 120, minHeight: 48)
                    .padding(.bottom, 30)
            }
        }
        .onAppear {
            if MotionPrefs.reduceAll {
                crescent = 1; dawn = true; iconIn = true; nameIn = true; tagIn = true
            } else {
                withAnimation(.easeOut(duration: 0.9)) { iconIn = true; dawn = true }
                withAnimation(.easeInOut(duration: 1.25).delay(0.15)) { crescent = 1 }
                withAnimation(.easeOut(duration: 0.8).delay(0.75)) { nameIn = true }
                withAnimation(.easeOut(duration: 0.6).delay(1.25)) { tagIn = true }
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: MotionPrefs.reduceAll ? 900_000_000 : 2_100_000_000)
            if !Task.isCancelled { finish() }
        }
        .onTapGesture { finish() }
    }
}
