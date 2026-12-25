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
                .toolbar(.hidden, for: .tabBar).tag(0)
            PrayerView().pageEnterMotion(trigger: tab, ownTab: 1)
                .toolbar(.hidden, for: .tabBar).tag(1)
            MushafView().pageEnterMotion(trigger: tab, ownTab: 2)
                .toolbar(.hidden, for: .tabBar).tag(2)
            AdhkarView().pageEnterMotion(trigger: tab, ownTab: 3)
                .toolbar(.hidden, for: .tabBar).tag(3)
            SettingsView().pageEnterMotion(trigger: tab, ownTab: 4)
                .toolbar(.hidden, for: .tabBar).tag(4)
        }
        .tint(Theme.emerald)
        .environmentObject(toasts)
        // Website bar: floating glass capsule, centre الرئيسية raised.
        .overlay(alignment: .bottom) {
            WebsiteTabBar(tab: $tab)
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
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

/// The website's tab bar, recreated natively: floating glass capsule with a
/// sliding emerald indicator, order المواقيت / المصحف / الرئيسية / الأذكار /
/// الإعدادات, and الرئيسية as a raised emerald circle in the centre.
struct WebsiteTabBar: View {
    @Binding var tab: Int
    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true

    struct Item {
        let tag: Int
        let title: String
        let symbol: String
    }
    var items: [Item] {
        [Item(tag: 1, title: L10n.t("prayerTimes"), symbol: "clock"),
         Item(tag: 2, title: L10n.t("mushaf"), symbol: "book"),
         Item(tag: 0, title: L10n.t("homeTab"), symbol: "house"),
         Item(tag: 3, title: L10n.t("adhkar"), symbol: "moon"),
         Item(tag: 4, title: L10n.t("settings"), symbol: "gearshape")]
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.tag) { item in
                if item.tag == 0 {
                    centreButton(item)
                } else {
                    sideButton(item)
                }
            }
        }
        .padding(6)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 28).fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 28)
                    .fill(Theme.card(scheme).opacity(scheme == .dark ? 0.72 : 0.82))
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Theme.line(scheme), lineWidth: 1))
        .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.22), radius: 17, y: 7)
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: tab)
    }

    func sideButton(_ item: Item) -> some View {
        let selected = tab == item.tag
        return Button {
            tab = item.tag
            haptic(hapticsOn)
        } label: {
            VStack(spacing: 2) {
                AnimatedSymbol(symbol: item.symbol)
                    .font(.system(size: 21, weight: .regular))
                Text(item.title).font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(selected ? .white : Theme.muted(scheme))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 21)
                    .fill(selected
                          ? (scheme == .dark ? Theme.emerald2 : Theme.emerald)
                          : .clear)
                    .shadow(color: selected ? Theme.emerald.opacity(0.35) : .clear,
                            radius: 10, y: 4)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    func centreButton(_ item: Item) -> some View {
        let selected = tab == item.tag
        return Button {
            tab = item.tag
            haptic(hapticsOn)
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [Theme.emerald2, Theme.emeraldDeep],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 54, height: 54)
                        .overlay(Circle().stroke(
                            LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: selected ? 2.5 : 1.5))
                        .shadow(color: Theme.emerald.opacity(selected ? 0.55 : 0.35),
                                radius: selected ? 14 : 9, y: 5)
                    AnimatedSymbol(symbol: "house.fill")
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .offset(y: -16)
                .padding(.bottom, -14)
                Text(item.title)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(selected ? Theme.emerald2 : Theme.muted(scheme))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
