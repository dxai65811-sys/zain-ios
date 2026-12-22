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
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { dismissIntro() }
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
            .background {
                if selected {
                    // كبسولة مختارة زجاجية ذهبية شفافة بلمعة علوية
                    ZStack {
                        Capsule().fill(
                            LinearGradient(colors: [settings.theme.gold.opacity(0.88),
                                                    settings.theme.accent.opacity(0.62)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        Capsule().fill(
                            LinearGradient(colors: [.white.opacity(0.45), .clear],
                                           startPoint: .top, endPoint: .center)
                        )
                        Capsule().stroke(.white.opacity(0.65), lineWidth: 1)
                    }
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressAnimationStyle())
        .accessibilityLabel(title)
    }
}

/// بار ليكود جلاس واضح على كل الإصدارات:
/// iOS 26 زجاج حقيقي شفاف، والأقدم خامة مصنفرة شفافة بلمعة علوية.
/// (1.2.1: أُزيلت الطبقة السوداء التي كانت تخفي الزجاج فيبدو البار مصمتًا.)
struct LiquidGlassBarModifier: ViewModifier {
    let theme: AppTheme

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26, *) {
                content.glassEffect(
                    .clear.tint(theme.accent.opacity(0.10)).interactive(),
                    in: .rect(cornerRadius: 999)
                )
            } else {
                content.background {
                    ZStack {
                        Capsule().fill(.ultraThinMaterial)
                        // لمعة زجاجية: ضوء من الأعلى يخفت للأسفل
                        Capsule().fill(
                            LinearGradient(
                                colors: [.white.opacity(0.28),
                                         theme.accent.opacity(0.14),
                                         .white.opacity(0.05)],
                                startPoint: .top, endPoint: .bottom)
                        )
                    }
                }
            }
        }
        // حافة مضيئة علوية كحافة الزجاج الحقيقي
        .overlay(
            Capsule().stroke(
                LinearGradient(colors: [.white.opacity(0.95),
                                        theme.accent.opacity(0.45),
                                        .white.opacity(0.18)],
                               startPoint: .top, endPoint: .bottom),
                lineWidth: 1.4
            )
        )
        // خط لمعة داخلي أعلى البار
        .overlay(alignment: .top) {
            Capsule()
                .fill(LinearGradient(colors: [.white.opacity(0.55), .clear],
                                     startPoint: .top, endPoint: .bottom))
                .frame(height: 14)
                .padding(.horizontal, 26)
                .padding(.top, 3)
                .blur(radius: 3)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.35), radius: 16, x: 0, y: 8)
    }
}

/// انترو جديد (1.2.1): طبيعي فاخر — هلال داخل حلقة زجاجية ذهبية،
/// اسم زيـن، خط ذهبي يتمدد، والآية. قصير ويُتخطى باللمس.
struct IntroView: View {
    let theme: AppTheme
    @State private var appeared = false
    @State private var ringTrim: CGFloat = 0

    var body: some View {
        ZStack {
            AppBackground(theme: theme, phase: .night)

            VStack(spacing: 30) {
                ZStack {
                    // قرص زجاجي
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay(
                            Circle().fill(
                                LinearGradient(colors: [.white.opacity(0.22), .clear],
                                               startPoint: .top, endPoint: .bottom)
                            )
                        )
                        .frame(width: 168, height: 168)

                    // حلقة ذهبية تُرسم حول القرص
                    Circle()
                        .trim(from: 0, to: ringTrim)
                        .stroke(
                            LinearGradient(colors: [theme.gold, theme.accent, .white.opacity(0.7)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                        )
                        .frame(width: 184, height: 184)
                        .rotationEffect(.degrees(-90))

                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(
                            LinearGradient(colors: [.white, theme.gold],
                                           startPoint: .top, endPoint: .bottom)
                        )
                }
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)

                VStack(spacing: 12) {
                    Text("زيـن")
                        .font(.system(size: 54, weight: .bold, design: .serif))
                        .foregroundStyle(.white)

                    // خط ذهبي يتمدد
                    Capsule()
                        .fill(LinearGradient(colors: [.clear, theme.gold, .clear],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: appeared ? 150 : 0, height: 2)

                    Text("Z A I N")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.gold)

                    Text("«أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ»")
                        .font(.system(size: 18, design: .serif))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.top, 6)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.82)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 1.0)) {
                ringTrim = 1
            }
        }
    }
}
