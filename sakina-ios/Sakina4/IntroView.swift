import SwiftUI

/// «نور الفجر» intro: the app icon inside a glowing gold sun disc with a
/// drawing ring, light/dark aware, skippable, shown once per version.
/// Deterministic: the seen-flag is stored before it plays, so it can never
/// appear on some launches and not others.
struct IntroView: View {
    @Environment(\.colorScheme) private var scheme
    let finish: () -> Void
    @State private var ring: CGFloat = 0
    @State private var risen = false

    var body: some View {
        ZStack {
            LinearGradient(colors: scheme == .dark
                           ? [Color(red: 0.02, green: 0.09, blue: 0.07), Color(red: 0.01, green: 0.05, blue: 0.04)]
                           : [Color(red: 0.98, green: 0.95, blue: 0.87), Color(red: 0.93, green: 0.97, blue: 0.93)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Theme.goldLight.opacity(0.55), Theme.gold.opacity(0.12), .clear],
                                             center: .center, startRadius: 10, endRadius: 130))
                        .frame(width: 260, height: 260)
                    Circle()
                        .trim(from: 0, to: ring)
                        .stroke(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 168, height: 168)
                        .rotationEffect(.degrees(-90))
                    Image("SakinaIcon")
                        .resizable().scaledToFill()
                        .frame(width: 132, height: 132)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.gold.opacity(0.6), lineWidth: 1.5))
                        .offset(y: risen ? 0 : 26)
                        .opacity(risen ? 1 : 0)
                }
                Text(L10n.lang == "ar" || L10n.lang == "ur" ? "سكينة" : "Sakina").font(.system(size: 44, weight: .bold))
                    .foregroundStyle(scheme == .dark ? .white : Theme.emeraldDeep)
                    .opacity(risen ? 1 : 0)
                Text(L10n.t("calmTagline")).font(.headline).foregroundStyle(Theme.gold)
                    .opacity(risen ? 1 : 0)
                Spacer()
                Button(L10n.t("skip")) { finish() }
                    .font(.subheadline.bold()).foregroundStyle(.secondary)
                    .frame(minWidth: 120, minHeight: 48)
                    .padding(.bottom, 30)
            }
        }
        .onAppear {
            if MotionPrefs.reduceAll { ring = 1; risen = true }
            else { withAnimation(.easeOut(duration: 1.1)) { ring = 1; risen = true } }
        }
        .task {
            try? await Task.sleep(nanoseconds: MotionPrefs.reduceAll ? 900_000_000 : 2_600_000_000)
            if !Task.isCancelled { finish() }
        }
        .onTapGesture { finish() }
    }
}
