import SwiftUI

@main
struct SakinaApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @AppStorage("language") private var language = "ar"
    @AppStorage("appearance") private var appearance = "system"
    @StateObject private var toasts = ToastCenter()
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView(tab: $tab)
                .tabItem { Label(L10n.t("homeTab"), systemImage: "house.fill") }.tag(0)
            PrayerView()
                .tabItem { Label(L10n.t("prayerTimes"), systemImage: "clock.fill") }.tag(1)
            MushafView()
                .tabItem { Label(L10n.t("mushaf"), systemImage: "book.fill") }.tag(2)
            AdhkarView()
                .tabItem { Label(L10n.t("adhkar"), systemImage: "sparkles") }.tag(3)
            SettingsView()
                .tabItem { Label(L10n.t("settings"), systemImage: "gearshape.fill") }.tag(4)
        }
        .tint(Theme.emerald)
        .environmentObject(toasts)
        // ToastOverlay receives the center explicitly: overlay content is not a
        // descendant of the environmentObject modifier above, and reading a
        // missing @EnvironmentObject is a fatal error at launch.
        .overlay(alignment: .bottom) { ToastOverlay(toasts: toasts) }
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        .id(language)
    }
}
