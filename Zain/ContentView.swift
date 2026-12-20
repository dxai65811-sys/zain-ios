import SwiftUI

enum AppTab: Hashable {
    case home, adhkar, tasbeeh, qibla, settings
}

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedTab: AppTab = .home
    @State private var adhkarCategory: AdhkarCategory = .morning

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
    }
}
