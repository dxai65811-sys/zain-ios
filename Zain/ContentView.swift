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
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab, adhkarCategory: $adhkarCategory)
                .tabItem { Label(settings.language.t("الرئيسية", "Home", "Ana Sayfa", "Accueil"), systemImage: "house.fill") }
                .tag(AppTab.home)

            AdhkarView(category: $adhkarCategory)
                .tabItem { Label(settings.language.t("الأذكار", "Adhkar", "Zikirler", "Invocations"), systemImage: "book.fill") }
                .tag(AppTab.adhkar)

            TasbeehView()
                .tabItem { Label(settings.language.t("السبحة", "Tasbeeh", "Tesbih", "Chapelet"), systemImage: "circle.circle.fill") }
                .tag(AppTab.tasbeeh)

            QiblaView()
                .tabItem { Label(settings.language.t("القبلة", "Qibla", "Kıble", "Qibla"), systemImage: "location.north.circle.fill") }
                .tag(AppTab.qibla)

            SettingsView()
                .tabItem { Label(settings.language.t("الإعدادات", "Settings", "Ayarlar", "Réglages"), systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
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
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation(.easeInOut(duration: 0.7)) { showIntro = false }
            }
        }
    }
}


struct IntroView: View {
    let theme: AppTheme
    @State private var appeared = false
    @State private var ringTrim: CGFloat = 0

    var body: some View {
        ZStack {
            AppBackground(theme: theme)

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .trim(from: 0, to: ringTrim)
                        .stroke(
                            LinearGradient(colors: [theme.gold, theme.accent],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 150, height: 150)
                        .rotationEffect(.degrees(-90))

                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(
                            LinearGradient(colors: [theme.gold, theme.accent],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .scaleEffect(appeared ? 1 : 0.4)
                        .opacity(appeared ? 1 : 0)
                }

                VStack(spacing: 8) {
                    Text("زيـن")
                        .font(.system(size: 54, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                    Text("ZAIN")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .tracking(10)
                        .foregroundStyle(theme.gold)
                    Text("«أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ»")
                        .font(.system(size: 17, design: .serif))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.top, 10)
                }
                .offset(y: appeared ? 0 : 26)
                .opacity(appeared ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.65)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 1.6)) {
                ringTrim = 1
            }
        }
    }
}
