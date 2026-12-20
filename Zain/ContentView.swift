import SwiftUI

enum AppTab: Hashable, CaseIterable {
    case home, adhkar, tasbeeh, qibla, settings

    var title: String {
        switch self {
        case .home: return "الرئيسية"
        case .adhkar: return "الأذكار"
        case .tasbeeh: return "السبحة"
        case .qibla: return "القبلة"
        case .settings: return "الإعدادات"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .adhkar: return "book"
        case .tasbeeh: return "circle.circle"
        case .qibla: return "location.north.circle"
        case .settings: return "gearshape"
        }
    }

    var filledIcon: String {
        switch self {
        case .home: return "house.fill"
        case .adhkar: return "book.fill"
        case .tasbeeh: return "circle.circle.fill"
        case .qibla: return "location.north.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }

    var color: Color {
        switch self {
        case .home: return Color(red: 0.62, green: 0.48, blue: 1.0)
        case .adhkar: return Color(red: 0.20, green: 0.75, blue: 0.95)
        case .tasbeeh: return Color(red: 1.0, green: 0.42, blue: 0.50)
        case .qibla: return Color(red: 1.0, green: 0.72, blue: 0.20)
        case .settings: return Color(red: 0.25, green: 0.90, blue: 0.65)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedTab: AppTab = .home
    @State private var adhkarCategory: AdhkarCategory = .morning

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView(selectedTab: $selectedTab, adhkarCategory: $adhkarCategory)
                    .tag(AppTab.home)
                    .toolbar(.hidden, for: .tabBar)

                AdhkarView(category: $adhkarCategory)
                    .tag(AppTab.adhkar)
                    .toolbar(.hidden, for: .tabBar)

                TasbeehView()
                    .tag(AppTab.tasbeeh)
                    .toolbar(.hidden, for: .tabBar)

                QiblaView()
                    .tag(AppTab.qibla)
                    .toolbar(.hidden, for: .tabBar)

                SettingsView()
                    .tag(AppTab.settings)
                    .toolbar(.hidden, for: .tabBar)
            }
            .tint(settings.theme.gold)

            AnimatedTabBar(selectedTab: $selectedTab)
                .padding(.horizontal, 18)
                .padding(.bottom, 10)
        }
    }
}

struct AnimatedTabBar: View {
    @Binding var selectedTab: AppTab
    @State private var splashTab: AppTab?
    @State private var splashPhase: CGFloat = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .modifier(TabBarGlassModifier())
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selectedTab == tab
        return Button {
            guard selectedTab != tab else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                selectedTab = tab
            }
            splashTab = tab
            splashPhase = 0
            withAnimation(.easeOut(duration: 0.55)) {
                splashPhase = 1
            }
        } label: {
            ZStack {
                if selected {
                    DotGrid(color: tab.color)
                        .frame(width: 74, height: 54)
                        .transition(.opacity)
                }

                if splashTab == tab {
                    SplashDroplet(color: tab.color, phase: splashPhase)
                }

                Image(systemName: selected ? tab.filledIcon : tab.icon)
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(selected ? tab.color : Color.primary.opacity(0.75))
                    .scaleEffect(selected ? 1.12 : 1.0)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
    }
}

struct DotGrid: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 9
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            var y: CGFloat = spacing / 2
            while y < size.height {
                var x: CGFloat = spacing / 2
                while x < size.width {
                    let dx = (x - center.x) / (size.width / 2)
                    let dy = (y - center.y) / (size.height / 2)
                    let dist = sqrt(dx * dx + dy * dy)
                    if dist < 1 {
                        let alpha = (1 - dist) * 0.85
                        let radius: CGFloat = 1.8
                        let rect = CGRect(x: x - radius, y: y - radius,
                                          width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: rect),
                                     with: .color(color.opacity(alpha)))
                    }
                    x += spacing
                }
                y += spacing
            }
        }
    }
}

struct SplashDroplet: View {
    let color: Color
    let phase: CGFloat

    var body: some View {
        ZStack {
            // قطرة نازلة على الأيقونة
            Circle()
                .fill(color)
                .frame(width: 13, height: 18)
                .scaleEffect(x: 0.8, y: 1.25)
                .offset(y: -46 + 34 * min(phase * 1.6, 1))
                .opacity(phase < 0.62 ? 1 : 0)

            // رذاذ حوالين الأيقونة
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * .pi
                Circle()
                    .fill(color)
                    .frame(width: 5, height: 5)
                    .offset(
                        x: cos(angle) * 30 * max(phase - 0.45, 0) / 0.55,
                        y: sin(angle) * 22 * max(phase - 0.45, 0) / 0.55 - 6
                    )
                    .opacity(phase > 0.45 ? Double(1 - phase) * 1.6 : 0)
            }
        }
    }
}

struct TabBarGlassModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            content
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
                .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
        }
    }
}
