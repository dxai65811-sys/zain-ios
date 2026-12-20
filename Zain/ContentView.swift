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
                .tabItem { Label("الرئيسية", systemImage: "house.fill") }
                .tag(AppTab.home)

            AdhkarView(category: $adhkarCategory)
                .tabItem { Label("الأذكار", systemImage: "book.fill") }
                .tag(AppTab.adhkar)

            TasbeehView()
                .tabItem { Label("السبحة", systemImage: "circle.circle.fill") }
                .tag(AppTab.tasbeeh)

            QiblaView()
                .tabItem { Label("القبلة", systemImage: "location.north.circle.fill") }
                .tag(AppTab.qibla)

            SettingsView()
                .tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
        }
        .tint(settings.theme.gold)
    }
}
