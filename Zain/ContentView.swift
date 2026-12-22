import SwiftUI

enum AppTab: Hashable {
    case home, adhkar, tasbeeh, qibla, settings
}

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedTab: AppTab = .home
    @State private var adhkarCategory: AdhkarCategory = .morning
    @State private var showIntro = true

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView(selectedTab: $selectedTab, adhkarCategory: $adhkarCategory)
                case .adhkar:
                    AdhkarView(category: $adhkarCategory)
                case .tasbeeh:
                    TasbeehView()
                case .qibla:
                    QiblaView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)

            floatingBar
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
        }
        .tint(settings.theme.gold)
        .environment(\.locale, Locale(identifier: settings.language.rawValue))
        .environment(\.layoutDirection, settings.language.isRTL ? .rightToLeft : .leftToRight)
        .fontDesign(settings.fontChoice.design)
        .buttonStyle(PressAnimationStyle())
        .overlay {
            if showIntro {
                IntroView(theme: settings.theme)
                    .transition(.opacity)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation(.easeInOut(duration: 0.7)) { showIntro = false }
            }
        }
    }

    // MARK: - البار الزجاجي العائم الجديد

    private var floatingBar: some View {
        HStack(spacing: 4) {
            barItem(.home, title: settings.language.t("الرئيسية", "Home", "Ana Sayfa", "Accueil"),
                    systemImage: "house.fill")
            barItem(.adhkar, title: settings.language.t("الأذكار", "Adhkar", "Zikirler", "Invocations"),
                    systemImage: "book.fill")
            barItem(.tasbeeh, title: settings.language.t("السبحة", "Tasbeeh", "Tesbih", "Chapelet"),
                    systemImage: "circle.circle.fill")
            barItem(.qibla, title: settings.language.t("القبلة", "Qibla", "Kıble", "Qibla"),
                    systemImage: "location.north.circle.fill")
            barItem(.settings, title: settings.language.t("الإعدادات", "Settings", "Ayarlar", "Réglages"),
                    systemImage: "gearshape.fill")
        }
        .padding(8)
        .glassCard(theme: settings.theme, cornerRadius: 999, interactive: true)
    }

    private func barItem(_ tab: AppTab, title: String, systemImage: String) -> some View {
        let selected = selectedTab == tab
        return Button {
            withAnimation(.snappy) { selectedTab = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 19, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(selected ? .black.opacity(0.82) : .white.opacity(0.85))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                selected
                    ? AnyShapeStyle(LinearGradient(colors: [settings.theme.gold, settings.theme.accent],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                    : AnyShapeStyle(Color.clear),
                in: Capsule()
            )
            .contentShape(Capsule())
        }
        .buttonStyle(PressAnimationStyle())
        .accessibilityLabel(title)
    }
}

/// انترو جديد: قوس محراب زجاجي بهلال ونجوم واسم زيـن.
struct IntroView: View {
    let theme: AppTheme
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppBackground(theme: theme, phase: .night)

            VStack(spacing: 26) {
                ZStack {
                    ArchShape()
                        .fill(.ultraThinMaterial)
                        .overlay(
                            ArchShape().stroke(
                                LinearGradient(colors: [theme.gold, theme.accent, .white.opacity(0.4)],
                                               startPoint: .top, endPoint: .bottom),
                                lineWidth: 2.5
                            )
                        )
                        .frame(width: 190, height: 260)
                        .shadow(color: theme.gold.opacity(0.45), radius: 30)

                    VStack(spacing: 14) {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 62))
                            .foregroundStyle(
                                LinearGradient(colors: [.white, theme.gold],
                                               startPoint: .top, endPoint: .bottom)
                            )
                            .shadow(color: theme.gold.opacity(0.8), radius: 18)
                        Text("زيـن")
                            .font(.system(size: 46, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                    }
                    .offset(y: 18)
                }
                .scaleEffect(appeared ? 1 : 0.82)
                .opacity(appeared ? 1 : 0)

                VStack(spacing: 10) {
                    Text("Z A I N")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.gold)
                    Text("«أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ»")
                        .font(.system(size: 18, design: .serif))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .offset(y: appeared ? 0 : 24)
                .opacity(appeared ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.95, dampingFraction: 0.68)) {
                appeared = true
            }
        }
    }
}
