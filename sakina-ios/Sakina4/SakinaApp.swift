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
    @AppStorage("introSeenFor") private var introSeenFor = ""
    @State private var showIntro = false

    var body: some View {
        TabView(selection: $tab) {
            HomeView(tab: $tab).pageEnterMotion(trigger: tab, ownTab: 0)
                .tabItem { Label(L10n.t("homeTab"), systemImage: "house.fill") }.tag(0)
            PrayerView().pageEnterMotion(trigger: tab, ownTab: 1)
                .tabItem { Label(L10n.t("prayerTimes"), systemImage: "clock.fill") }.tag(1)
            MushafView().pageEnterMotion(trigger: tab, ownTab: 2)
                .tabItem { Label(L10n.t("mushaf"), systemImage: "book.fill") }.tag(2)
            AdhkarView().pageEnterMotion(trigger: tab, ownTab: 3)
                .tabItem { Label(L10n.t("adhkar"), systemImage: "sparkles") }.tag(3)
            SettingsView().pageEnterMotion(trigger: tab, ownTab: 4)
                .tabItem { Label(L10n.t("settings"), systemImage: "gearshape.fill") }.tag(4)
        }
        .tint(Theme.emerald)
        .environmentObject(toasts)
        // ToastOverlay receives the center explicitly: overlay content is not a
        // descendant of the environmentObject modifier above, and reading a
        // missing @EnvironmentObject is a fatal error at launch.
        .overlay(alignment: .bottom) { ToastOverlay(toasts: toasts) }
        .overlay { if showIntro { IntroView { showIntro = false } } }
        .onAppear {
            if introSeenFor != "4.0" {
                introSeenFor = "4.0"
                showIntro = true
            }
        }
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        .id(language)
    }
}
