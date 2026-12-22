import SwiftUI

enum AppTab: Hashable {
    case home, adhkar, tasbeeh, qibla, settings
}

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: AppTab = .home
    @State private var adhkarCategory: AdhkarCategory = .morning
    /// التبويبات التي فُتحت تبقى حيّة: حالة السبحة ومواضع التمرير لا تضيع،
    /// والتبديل فوري بلا انتقال شفاف يخلّف ظل الصفحة السابقة (ghosting).
    @State private var visitedTabs: Set<AppTab> = [.home]
    @State private var showIntro = true

    var body: some View {
        ZStack(alignment: .bottom) {
            // خلفية واحدة ثابتة لكل التطبيق، تتحدث كل دقيقة لمرحلة اليوم فقط.
            TimelineView(.periodic(from: Date(), by: 60)) { context in
                AppBackground(theme: settings.theme,
                              phase: DayPhase.forTimes(
                                settings.calculator.times(on: context.date),
                                now: context.date))
            }

            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)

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
                    .onTapGesture { dismissIntro() }
            }
        }
        .onAppear {
            applyAutoTheme()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dismissIntro() }
        }
        .onChange(of: colorScheme) { _, _ in applyAutoTheme() }
        .onChange(of: settings.autoTheme) { _, _ in applyAutoTheme() }
        .onChange(of: selectedTab) { _, tab in visitedTabs.insert(tab) }
    }

    private func dismissIntro() {
        guard showIntro else { return }
        withAnimation(.easeInOut(duration: 0.45)) { showIntro = false }
    }

    /// «تلقائي نفس شكل الجهاز»: يبدّل بين مظهر النهار ومظهر الليل مع نظام الجهاز.
    private func applyAutoTheme() {
        guard settings.autoTheme else { return }
        let target = colorScheme == .light ? settings.dayTheme : settings.nightTheme
        if settings.theme != target { settings.theme = target }
    }

    // MARK: - محتوى التبويبات (حيّ بعد أول فتح)

    private var tabContent: some View {
        ZStack {
            tabPage(.home) {
                HomeView(selectedTab: $selectedTab, adhkarCategory: $adhkarCategory)
            }
            tabPage(.adhkar) {
                AdhkarView(category: $adhkarCategory)
            }
            tabPage(.tasbeeh) {
                TasbeehView()
            }
            tabPage(.qibla) {
                QiblaView()
            }
            tabPage(.settings) {
                SettingsView()
            }
        }
    }

    @ViewBuilder
    private func tabPage<Content: View>(_ tab: AppTab,
                                        @ViewBuilder content: () -> Content) -> some View {
        if visitedTabs.contains(tab) {
            content()
                .opacity(selectedTab == tab ? 1 : 0)
                .allowsHitTesting(selectedTab == tab)
                .accessibilityHidden(selectedTab != tab)
                .zIndex(selectedTab == tab ? 1 : 0)
        }
    }

    private func select(_ tab: AppTab) {
        visitedTabs.insert(tab)
        selectedTab = tab
    }

    // MARK: - البار العائم الليكود جلاس (نظام زيـن القديم)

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
        .modifier(LiquidGlassBarModifier(theme: settings.theme))
    }

    private func barItem(_ tab: AppTab, title: String, systemImage: String) -> some View {
        let selected = selectedTab == tab
        return Button {
            select(tab)
        } label: {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 19, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(selected ? .black.opacity(0.82) : .white.opacity(0.88))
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

/// بار ليكود جلاس حقيقي على iOS 26، وخامة زجاجية معتمة نسبيًا على الأقدم
/// حتى لا يظهر المحتوى من تحته أثناء التمرير.
struct LiquidGlassBarModifier: ViewModifier {
    let theme: AppTheme

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26, *) {
                content.glassEffect(
                    .regular.tint(theme.accent.opacity(0.18)).interactive(),
                    in: .rect(cornerRadius: 999)
                )
            } else {
                content
                    .background(.ultraThinMaterial, in: Capsule())
                    .background(Color.black.opacity(0.28), in: Capsule())
            }
        }
        .overlay(
            Capsule().stroke(
                LinearGradient(colors: [.white.opacity(0.65), theme.accent.opacity(0.4), .white.opacity(0.12)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 1.2
            )
        )
        .shadow(color: .black.opacity(0.42), radius: 18, x: 0, y: 10)
    }
}

/// انترو قصير: قوس محراب زجاجي بهلال واسم زيـن، يُتخطى باللمس.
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
                        .shadow(color: theme.gold.opacity(0.4), radius: 24)

                    VStack(spacing: 14) {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 62))
                            .foregroundStyle(
                                LinearGradient(colors: [.white, theme.gold],
                                               startPoint: .top, endPoint: .bottom)
                            )
                        Text("زيـن")
                            .font(.system(size: 46, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                    }
                    .offset(y: 18)
                }
                .scaleEffect(appeared ? 1 : 0.88)
                .opacity(appeared ? 1 : 0)

                VStack(spacing: 10) {
                    Text("Z A I N")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.gold)
                    Text("«أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ»")
                        .font(.system(size: 18, design: .serif))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .opacity(appeared ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.75)) {
                appeared = true
            }
        }
    }
}
