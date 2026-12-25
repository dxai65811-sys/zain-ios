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
                .padding(.bottom, 14)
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

/// The website's tab bar, recreated natively exactly as the approved
/// preview (skyn-m-yn-lry-ysy): floating full capsule (radius 999),
/// card 72% over blur, line 80% border, shadow 0 14 36 rgba(4,30,20,.22),
/// inset 14, bottom 14 + safe area, padding 7. Order المواقيت / المصحف /
/// الرئيسية / الأذكار / الإعدادات. Side buttons flex, min-height 50,
/// icon 21, label 11 semibold, muted; the emerald indicator pill
/// (gradient 150deg #0E5C43 -> #073D2B, dark #0A6B50 -> #054433) slides
/// between them. Centre الرئيسية is a raised 62pt emerald circle
/// (#0E6B4F -> #054433) with a 4pt app-bg border, gold icon 24, label
/// inside, and a 2pt gold ring when selected.
struct WebsiteTabBar: View {
    @Binding var tab: Int
    @Environment(\.colorScheme) private var scheme
    @AppStorage("interface") private var interface = "simple"
    @Namespace private var indicatorNS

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

    var indicatorGradient: LinearGradient {
        LinearGradient(
            colors: scheme == .dark
                ? [Theme.emerald2, Theme.emeraldDeep]
                : [Theme.hex(0x0e, 0x5c, 0x43), Theme.hex(0x07, 0x3d, 0x2b)],
            startPoint: .topTrailing, endPoint: .bottomLeading)
    }

    var body: some View {
        // Container is 84 tall (64 capsule + 20 headroom) so the raised
        // centre circle sits fully inside the bar's own frame: a circle
        // offset outside its parent's bounds can lose taps on the part
        // that sticks out. The capsule itself stays 64, bottom-aligned.
        ZStack(alignment: .bottom) {
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(Theme.card(scheme).opacity(0.72))
            }
            .overlay(Capsule().stroke(Theme.line(scheme).opacity(0.8), lineWidth: 1))
            .shadow(color: Theme.hex(0x04, 0x1e, 0x14).opacity(0.22), radius: 18, y: 14)
            .frame(height: 64)
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(items, id: \.tag) { item in
                    if item.tag == 0 {
                        centreButton(item)
                    } else {
                        sideButton(item)
                    }
                }
            }
            .padding(7)
            .frame(height: 64)
        }
        .frame(height: 84)
        .animation(.spring(response: 0.45, dampingFraction: 0.72), value: tab)
    }

    func sideButton(_ item: Item) -> some View {
        let selected = tab == item.tag
        return Button {
            tab = item.tag
        } label: {
            VStack(spacing: 2) {
                AnimatedSymbol(symbol: item.symbol)
                    .font(.system(size: 21, weight: .regular))
                    .allowsHitTesting(false)
                Text(item.title).font(.system(size: 11, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .allowsHitTesting(false)
            }
            .foregroundStyle(selected ? .white : Theme.muted(scheme))
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 2)
            .background {
                if selected {
                    Capsule()
                        .fill(indicatorGradient)
                        .shadow(color: Theme.hex(0x07, 0x3d, 0x2b).opacity(0.35),
                                radius: 8, y: 6)
                        .matchedGeometryEffect(id: "tabIndicator", in: indicatorNS)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    func centreButton(_ item: Item) -> some View {
        let selected = tab == item.tag
        return Button {
            tab = item.tag
        } label: {
            VStack(spacing: 1) {
                AnimatedSymbol(symbol: "house.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Theme.goldLight)
                    .allowsHitTesting(false)
                Text(item.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .allowsHitTesting(false)
            }
            .frame(width: 62, height: 62)
            .background(
                Circle().fill(LinearGradient(
                    colors: [Theme.hex(0x0e, 0x6b, 0x4f), Theme.emeraldDeep],
                    startPoint: .topTrailing, endPoint: .bottomLeading))
            )
            .overlay(Circle().stroke(
                Theme.bg(scheme, distinctive: interface != "distinctive"),
                lineWidth: 4))
            .overlay(Circle().stroke(Theme.gold, lineWidth: selected ? 2 : 0)
                .padding(-5))
            .shadow(color: Theme.hex(0x07, 0x3d, 0x2b).opacity(0.42),
                    radius: 13, y: 12)
            .offset(y: -12)
            .frame(width: 62, height: 68)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
