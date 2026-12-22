import SwiftUI

enum AppTab: Hashable {
    case home, adhkar, tasbeeh, qibla, settings
}

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    @State private var tab: AppTab = .home
    @State private var showIntro = true
    @State private var phase: DayPhase = .current()

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }

    var body: some View {
        ZStack {
            AppBackground(theme: theme, phase: phase)

            TabView(selection: $tab) {
                HomeView(tab: $tab, phase: $phase)
                    .tag(AppTab.home)
                    .toolbar(.hidden, for: .tabBar)
                AdhkarView()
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
            .tabViewStyle(.automatic)

            VStack {
                Spacer()
                GlassTabBar(tab: $tab, theme: theme, language: settings.language)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
            }

            if showIntro {
                IntroView(theme: theme) {
                    withAnimation(.easeOut(duration: 0.35)) { showIntro = false }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .environment(\.layoutDirection,
                     settings.language.isRTL ? .rightToLeft : .leftToRight)
        .task {
            try? await Task.sleep(nanoseconds: 1_700_000_000)
            if showIntro {
                withAnimation(.easeOut(duration: 0.35)) { showIntro = false }
            }
        }
    }
}

/// بار زجاجي سائل عائم: المحتوى يمرّ مموّهًا تحته، كبسولة للمختار.
struct GlassTabBar: View {
    @Binding var tab: AppTab
    let theme: AppTheme
    let language: AppLanguage
    @Namespace private var capsuleSpace

    private let items: [(AppTab, String, String)] = [
        (.home, "house.fill", "الرئيسية"),
        (.adhkar, "book.fill", "الأذكار"),
        (.tasbeeh, "circle.grid.3x3.fill", "السبحة"),
        (.qibla, "location.north.fill", "القبلة"),
        (.settings, "gearshape.fill", "الإعدادات")
    ]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.0) { item in
                Button {
                    if tab != item.0 {
                        haptic(.light)
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                            tab = item.0
                        }
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.1)
                            .font(.system(size: 19, weight: .semibold))
                        Text(language.tr(item.2))
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(tab == item.0 ? theme.gold : Color.primary.opacity(0.62))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if tab == item.0 {
                            // عدسة زجاجية منزلقة: تنساب بين التبويبات بانكسار ضوئي
                            Capsule()
                                .fill(.ultraThinMaterial)
                                .overlay {
                                    Capsule().fill(LinearGradient(
                                        colors: [.white.opacity(0.38), theme.gold.opacity(0.14),
                                                 .white.opacity(0.04)],
                                        startPoint: .top, endPoint: .bottom))
                                }
                                .overlay {
                                    Capsule().stroke(LinearGradient(
                                        colors: [.white.opacity(0.85), theme.gold.opacity(0.45),
                                                 .white.opacity(0.15)],
                                        startPoint: .top, endPoint: .bottom), lineWidth: 1.2)
                                }
                                .shadow(color: theme.gold.opacity(0.30), radius: 10, y: 3)
                                .matchedGeometryEffect(id: "tabCapsule", in: capsuleSpace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressAnimationStyle())
            }
        }
        .padding(6)
        .glassSurface(radius: 34, interactive: true, clear: true)
    }
}

/// انترو 2.0: قرص زجاجي فيه هلال، حلقة ذهبية تُرسم، ثم الاسم والآية. يُتخطى باللمس.
struct IntroView: View {
    let theme: AppTheme
    let onFinish: () -> Void
    @State private var ring: CGFloat = 0
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppBackground(theme: theme, phase: .current())
            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .trim(from: 0, to: ring)
                        .stroke(LinearGradient(colors: [theme.gold, theme.accent],
                                               startPoint: .top, endPoint: .bottom),
                                style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 132, height: 132)
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(LinearGradient(colors: [theme.gold, theme.accent],
                                                        startPoint: .top, endPoint: .bottom))
                        .frame(width: 112, height: 112)
                        .glassSurface(radius: 56)
                }
                .scaleEffect(appeared ? 1 : 0.88)
                .opacity(appeared ? 1 : 0)

                VStack(spacing: 8) {
                    Text("زيـن")
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text("Z A I N")
                        .font(.system(size: 13, weight: .semibold))
                        .tracking(6)
                        .foregroundStyle(theme.gold)
                    Text("«أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ»")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.top, 6)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
            }
            .padding(32)
        }
        .contentShape(Rectangle())
        .onTapGesture { onFinish() }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 1.25)) {
                ring = 1
            }
        }
    }
}
