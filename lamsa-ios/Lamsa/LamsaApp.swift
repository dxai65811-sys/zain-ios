import SwiftUI
import UIKit
import WidgetKit

@main
struct LamsaApp: App {
    init() { BatterySync.start() }
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

/// مزامنة البطارية الحقيقية: عند الفتح وعند كل تغيّر، بلا أرقام وهمية.
enum BatterySync {
    static func start() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        sync()
        NotificationCenter.default.addObserver(
            forName: UIDevice.batteryLevelDidChangeNotification, object: nil, queue: .main) { _ in sync() }
        NotificationCenter.default.addObserver(
            forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { _ in sync() }
    }
    static func sync() {
        let level = UIDevice.current.batteryLevel
        guard level >= 0 else { return }
        SharedStore.defaults.set(Double(level), forKey: LamsaKeys.batteryLevel)
        let charging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
        SharedStore.defaults.set(charging, forKey: LamsaKeys.batteryCharging)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaBattery")
    }
}

enum AppSection: String, CaseIterable, Identifiable {
    case widgets, themes, wallpapers, maker, photo, favorites, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .widgets: return "ودجت"
        case .themes: return "ثيمات"
        case .wallpapers: return "خلفيات"
        case .maker: return "صانع الويدجت"
        case .photo: return "صور وعدّاد"
        case .favorites: return "المفضلة"
        case .settings: return "الإعدادات"
        }
    }
    var icon: String {
        switch self {
        case .widgets: return "square.grid.2x2.fill"
        case .themes: return "paintbrush.fill"
        case .wallpapers: return "photo.on.rectangle.angled"
        case .maker: return "wand.and.stars"
        case .photo: return "camera.fill"
        case .favorites: return "heart.fill"
        case .settings: return "gearshape.fill"
        }
    }
    var tint: Color {
        switch self {
        case .widgets: return Color(hex: "2E7CF6")
        case .themes: return Color(hex: "B565F5")
        case .wallpapers: return Color(hex: "2EC4B6")
        case .maker: return Color(hex: "F5B544")
        case .photo: return Color(hex: "F56B9A")
        case .favorites: return Color(hex: "F5484D")
        case .settings: return Color(hex: "9AA4B2")
        }
    }
}

/// حالة منشورة فعلًا (@Published + حفظ يدوي) حتى تتحدث الواجهة فورًا.
final class AppState: ObservableObject {
    @Published var section: AppSection = .widgets
    @Published var menuOpen = false
    @Published var favoritesRaw: String { didSet { UserDefaults.standard.set(favoritesRaw, forKey: "lamsa.favorites") } }
    @Published var accentHex: String { didSet { UserDefaults.standard.set(accentHex, forKey: "lamsa.accent") } }
    @Published var themeBG1: String { didSet { UserDefaults.standard.set(themeBG1, forKey: "lamsa.themeBG1") } }
    @Published var themeBG2: String { didSet { UserDefaults.standard.set(themeBG2, forKey: "lamsa.themeBG2") } }
    @Published var language: String { didSet { UserDefaults.standard.set(language, forKey: "lamsa.language") } }
    @Published var fontStyle: String {
        didSet {
            UserDefaults.standard.set(fontStyle, forKey: "lamsa.fontStyle")
            SharedStore.defaults.set(fontStyle, forKey: LamsaKeys.fontStyle)
            WidgetCenter.shared.reloadTimelines(ofKind: "LamsaQuote")
            WidgetCenter.shared.reloadTimelines(ofKind: "LamsaCustom")
        }
    }
    @Published var glassOn: Bool { didSet { UserDefaults.standard.set(glassOn, forKey: "lamsa.glass") } }
    @Published var reduceMotion: Bool { didSet { UserDefaults.standard.set(reduceMotion, forKey: "lamsa.reduceMotion") } }
    @Published var themeName: String { didSet { UserDefaults.standard.set(themeName, forKey: "lamsa.themeName") } }

    init() {
        let d = UserDefaults.standard
        favoritesRaw = d.string(forKey: "lamsa.favorites") ?? ""
        accentHex = d.string(forKey: "lamsa.accent") ?? "2E7CF6"
        themeBG1 = d.string(forKey: "lamsa.themeBG1") ?? "2A2E36"
        themeBG2 = d.string(forKey: "lamsa.themeBG2") ?? "050607"
        language = d.string(forKey: "lamsa.language") ?? "ar"
        fontStyle = d.string(forKey: "lamsa.fontStyle") ?? "naskh"
        glassOn = d.object(forKey: "lamsa.glass") as? Bool ?? true
        reduceMotion = d.bool(forKey: "lamsa.reduceMotion")
        themeName = d.string(forKey: "lamsa.themeName") ?? "أسود وفضي"
    }

    var accent: Color { Color(hex: accentHex) }
    var favorites: Set<String> {
        get { Set(favoritesRaw.split(separator: ",").map(String.init)) }
        set { favoritesRaw = newValue.sorted().joined(separator: ",") }
    }
    func toggleFavorite(_ id: String) {
        var f = favorites
        if f.contains(id) { f.remove(id) } else { f.insert(id) }
        favorites = f
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    /// الثيم يغيّر خلفية التطبيق ولون الويدجت فعليًا (الامتداد يقرأهما من App Group).
    func applyTheme(name: String, accent: String, colors: [String]) {
        themeName = name
        accentHex = accent
        themeBG1 = colors.first ?? "2A2E36"
        themeBG2 = colors.last ?? "050607"
        SharedStore.defaults.set(accent, forKey: LamsaKeys.accentHex)
        SharedStore.defaults.set(themeBG1, forKey: LamsaKeys.themeBG1)
        SharedStore.defaults.set(themeBG2, forKey: LamsaKeys.themeBG2)
        WidgetCenter.shared.reloadAllTimelines()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    var isRTL: Bool { language == "ar" }
    func tr(_ ar: String) -> String { L10n.tr(ar, language) }
    var anim: Animation {
        reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.4, dampingFraction: 0.85)
    }
}

enum L10n {
    static let table: [String: [String: String]] = [
        "ودجت": ["en": "Widgets", "tr": "Widget'lar", "fr": "Widgets"],
        "ثيمات": ["en": "Themes", "tr": "Temalar", "fr": "Thèmes"],
        "خلفيات": ["en": "Wallpapers", "tr": "Duvar Kağıtları", "fr": "Fonds d'écran"],
        "صانع الويدجت": ["en": "Widget Maker", "tr": "Widget Oluşturucu", "fr": "Créateur de widget"],
        "صور وعدّاد": ["en": "Photo & Countdown", "tr": "Fotoğraf ve Sayaç", "fr": "Photo et compte à rebours"],
        "المفضلة": ["en": "Favorites", "tr": "Favoriler", "fr": "Favoris"],
        "الإعدادات": ["en": "Settings", "tr": "Ayarlar", "fr": "Réglages"],
        "لمسة": ["en": "Lamsa", "tr": "Lamsa", "fr": "Lamsa"],
        "بحث": ["en": "Search", "tr": "Ara", "fr": "Rechercher"],
        "الأكثر اختيارًا": ["en": "Most Popular", "tr": "En Popüler", "fr": "Populaires"],
        "الكل": ["en": "All", "tr": "Tümü", "fr": "Tout"],
        "جديد": ["en": "New", "tr": "Yeni", "fr": "Nouveau"],
        "كلاسيك": ["en": "Classic", "tr": "Klasik", "fr": "Classique"],
        "رقمي": ["en": "Digital", "tr": "Dijital", "fr": "Numérique"],
        "تاريخ": ["en": "Date", "tr": "Tarih", "fr": "Date"],
        "تقويم": ["en": "Calendar", "tr": "Takvim", "fr": "Calendrier"],
        "صلاة": ["en": "Prayer", "tr": "Namaz", "fr": "Prière"],
        "اقتباسات": ["en": "Quotes", "tr": "Alıntılar", "fr": "Citations"],
        "صور": ["en": "Photos", "tr": "Fotoğraflar", "fr": "Photos"],
        "مسبحة": ["en": "Tasbeeh", "tr": "Tesbih", "fr": "Tasbih"],
        "النظام": ["en": "System", "tr": "Sistem", "fr": "Système"],
        "تمام": ["en": "Done", "tr": "Tamam", "fr": "OK"],
        "خطوات إضافة الويدجت": ["en": "How to add the widget", "tr": "Widget nasıl eklenir", "fr": "Ajouter le widget"],
        "المظهر والثيم": ["en": "Appearance & Theme", "tr": "Görünüm ve Tema", "fr": "Apparence et thème"],
        "الخطوط العربية": ["en": "Arabic Fonts", "tr": "Arapça Yazı Tipleri", "fr": "Polices arabes"],
        "اللغة": ["en": "Language", "tr": "Dil", "fr": "Langue"],
        "الموقع ومواقيت الصلاة": ["en": "Location & Prayer Times", "tr": "Konum ve Namaz Vakitleri", "fr": "Lieu et horaires de prière"],
        "حول التطبيق": ["en": "About", "tr": "Hakkında", "fr": "À propos"],
        "الزجاج الشفاف": ["en": "Clear Glass", "tr": "Şeffaf Cam", "fr": "Verre transparent"],
        "تقليل الحركة": ["en": "Reduce Motion", "tr": "Hareketi Azalt", "fr": "Réduire les animations"],
        "الثيمات": ["en": "Themes", "tr": "Temalar", "fr": "Thèmes"],
        "ابحث عن خلفية": ["en": "Search wallpapers", "tr": "Duvar kağıdı ara", "fr": "Rechercher un fond"],
        "حفظ في الصور": ["en": "Save to Photos", "tr": "Fotoğraflara Kaydet", "fr": "Enregistrer"],
        "يرجى الانتظار": ["en": "Please wait", "tr": "Lütfen bekleyin", "fr": "Veuillez patienter"],
        "ويدجت وخلفيات وثيمات": ["en": "Widgets, wallpapers & themes", "tr": "Widget, duvar kağıdı ve temalar", "fr": "Widgets, fonds et thèmes"]
    ]
    static func tr(_ ar: String, _ lang: String) -> String {
        if lang == "ar" { return ar }
        return table[ar]?[lang] ?? ar
    }
}

struct PressStyle: ButtonStyle {
    @AppStorage("lamsa.reduceMotion") private var reduceMotion = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.96 : 1))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

/// بطاقة زجاجية تحترم مفتاح «الزجاج الشفاف» فعليًا.
struct GlassCard: ViewModifier {
    var radius: CGFloat = 26
    @AppStorage("lamsa.glass") private var glassOn = true
    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(glassOn ? Color.white.opacity(0.07) : Color(hex: "171B21"))
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(LinearGradient(
                        colors: glassOn ? [.white.opacity(0.35), .white.opacity(0.05)]
                                        : [.white.opacity(0.10), .white.opacity(0.10)],
                        startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        )
    }
}

extension View {
    func glassCard(radius: CGFloat = 26) -> some View {
        modifier(GlassCard(radius: radius))
    }
}

struct RootView: View {
    @StateObject private var state = AppState()
    @State private var showIntro = true

    var body: some View {
        ZStack {
            // خلفية الثيم المختار فعليًا
            LinearGradient(colors: [Color(hex: state.themeBG2), .black],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            RadialGradient(colors: [Color(hex: state.themeBG1).opacity(0.55), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 460)
                .ignoresSafeArea()
            RadialGradient(colors: [state.accent.opacity(0.16), .clear],
                           center: .bottomLeading, startRadius: 10, endRadius: 400)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Group {
                    switch state.section {
                    case .widgets: WidgetsGalleryView()
                    case .themes: ThemesView()
                    case .wallpapers: WallpapersView()
                    case .maker: MakerView()
                    case .photo: PhotoCountdownView()
                    case .favorites: FavoritesView()
                    case .settings: SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            VStack {
                Spacer()
                FloatingBar().padding(.bottom, 14)
            }

            if state.menuOpen { sideMenu }
            if showIntro {
                IntroView(reduceMotion: state.reduceMotion) {
                    withAnimation(.easeOut(duration: 0.35)) { showIntro = false }
                }
            }
        }
        .environmentObject(state)
        .environment(\.layoutDirection, state.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .onAppear { BatterySync.sync() }
    }

    private var header: some View {
        HStack {
            Button {
                withAnimation(state.anim) { state.menuOpen = true }
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 42, height: 42).glassCard(radius: 14)
            }.buttonStyle(PressStyle())
                .accessibilityLabel("القائمة")
            Spacer()
            Text(state.tr("لمسة"))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                startPoint: .top, endPoint: .bottom))
            Spacer()
            Button {
                withAnimation(state.anim) { state.section = .widgets }
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: "2A2E36"), .black],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(.white.opacity(0.25), lineWidth: 1))
                    Text("ل").font(.system(size: 22, weight: .bold)).foregroundColor(.white)
                    Circle().fill(Color(hex: "F5484D")).frame(width: 6, height: 6)
                        .offset(x: -12, y: -12)
                }.frame(width: 42, height: 42)
            }.buttonStyle(PressStyle())
                .accessibilityLabel("لمسة")
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 10)
    }

    /// القائمة تنفتح من الجهة المعاكسة (طلب Dx) وتحت الهيدر حتى لا تتداخل معه.
    private var sideMenu: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { withAnimation(state.anim) { state.menuOpen = false } }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text("ل").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.white.opacity(0.08)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("لمسة | Lamsa").font(.headline).foregroundColor(.white)
                        Text(state.tr("ويدجت وخلفيات وثيمات")).font(.caption).foregroundColor(.gray)
                    }
                    Spacer()
                    Button {
                        withAnimation(state.anim) { state.menuOpen = false }
                    } label: {
                        Image(systemName: "xmark").font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Color.white.opacity(0.10)))
                    }.buttonStyle(PressStyle())
                        .accessibilityLabel("إغلاق")
                }.padding(.bottom, 14)
                ForEach(AppSection.allCases) { s in
                    Button {
                        state.section = s
                        withAnimation(state.anim) { state.menuOpen = false }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: s.icon).foregroundColor(.white)
                                .frame(width: 34, height: 34)
                                .background(RoundedRectangle(cornerRadius: 10).fill(s.tint.opacity(0.85)))
                            Text(state.tr(s.title)).foregroundColor(.white).font(.body.weight(.medium))
                            Spacer()
                            if state.section == s {
                                Circle().fill(state.accent).frame(width: 8, height: 8)
                            }
                        }
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 14)
                            .fill(state.section == s ? Color.white.opacity(0.09) : .clear))
                    }.buttonStyle(PressStyle())
                }
                Spacer()
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                    .font(.caption2).foregroundColor(Color(hex: "D8B25C"))
            }
            .padding(18)
            .frame(width: 282)
            .frame(maxHeight: .infinity)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.60))
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.14), lineWidth: 1))
            .padding(.top, 66)
            .padding(.bottom, 86)
            .padding(.leading, 10)
            .transition(.move(edge: .leading).combined(with: .opacity))
        }
    }
}

/// البار العائم: Liquid Glass حقيقي على iOS 26، وخامة شفافة مقنعة قبلها.
struct FloatingBar: View {
    @EnvironmentObject var state: AppState
    @Namespace private var lens

    var body: some View {
        let bar = HStack(spacing: 4) {
            barItem(.widgets, title: "ودجت", icon: "square.grid.2x2.fill")
            barItem(.wallpapers, title: "خلفيات", icon: "photo.on.rectangle.angled")
            barItem(.themes, title: "ثيمات", icon: "paintbrush.fill")
        }
        .padding(5)

        if #available(iOS 26.0, *), state.glassOn {
            bar.glassEffect(.clear.interactive(), in: Capsule())
                .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
        } else {
            bar.background(
                Capsule().fill(state.glassOn ? AnyShapeStyle(.ultraThinMaterial)
                                             : AnyShapeStyle(Color(hex: "171B21")))
                    .overlay(Capsule().stroke(LinearGradient(
                        colors: [.white.opacity(0.45), .white.opacity(0.08)],
                        startPoint: .top, endPoint: .bottom), lineWidth: 1))
                    .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
            )
        }
    }

    private func barItem(_ section: AppSection, title: String, icon: String) -> some View {
        let selected = state.section == section
        return Button {
            withAnimation(state.anim) { state.section = section }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 19, weight: .semibold))
                Text(state.tr(title)).font(.system(size: 13, weight: .bold))
            }
            .foregroundColor(selected ? Color(hex: "4DA3FF") : Color(hex: "E8EDF3"))
            .scaleEffect(selected ? 1.06 : 1.0)
            .frame(width: 104, height: 56)
            .background {
                if selected {
                    // عدسة زجاجية شفافة بانكسار وحافة لونية، تنزلق بين الاختيارات
                    lensView
                        .matchedGeometryEffect(id: "lens", in: lens)
                }
            }
        }.buttonStyle(PressStyle())
            .accessibilityLabel(state.tr(title))
    }

    @ViewBuilder private var lensView: some View {
        let rim = Capsule().stroke(
            AngularGradient(colors: [
                Color.cyan.opacity(0.85), .white.opacity(0.95),
                Color.magenta.opacity(0.55), Color.yellow.opacity(0.45),
                Color.cyan.opacity(0.85)
            ], center: .center), lineWidth: 1.6)
        let highlight = Capsule()
            .fill(LinearGradient(colors: [.white.opacity(0.38), .white.opacity(0.05), .clear],
                                 startPoint: .top, endPoint: .center))
            .padding(2)
        if #available(iOS 26.0, *), state.glassOn {
            Color.clear
                .glassEffect(.clear.interactive(), in: Capsule())
                .overlay(highlight)
                .overlay(rim)
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        } else {
            Capsule().fill(state.glassOn ? AnyShapeStyle(.ultraThinMaterial)
                                         : AnyShapeStyle(Color.white.opacity(0.10)))
                .overlay(highlight)
                .overlay(rim)
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        }
    }
}

struct IntroView: View {
    var reduceMotion: Bool = false
    var done: () -> Void
    @State private var appear = false
    @State private var finished = false
    @State private var dot = 0
    private let dotTimer = Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Text("ل")
                .font(.system(size: 430, weight: .ultraLight))
                .foregroundStyle(LinearGradient(colors: [.white.opacity(0.30), .white.opacity(0.04)],
                                                startPoint: .top, endPoint: .bottom))
                .scaleEffect(appear || reduceMotion ? 1 : 1.12)
                .opacity(appear ? 0.9 : 0)
            VStack(spacing: 14) {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: "262B34"), .black],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .stroke(LinearGradient(colors: [.white.opacity(0.6), .white.opacity(0.1)],
                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
                        .shadow(color: .white.opacity(0.12), radius: 24)
                    Text("ل").font(.system(size: 64, weight: .bold)).foregroundColor(.white)
                    Circle().fill(Color(hex: "F5484D")).frame(width: 10, height: 10)
                        .offset(x: -34, y: -34)
                }
                .frame(width: 118, height: 118)
                .scaleEffect(appear || reduceMotion ? 1 : 0.8).opacity(appear ? 1 : 0)
                Text("لمسة").font(.system(size: 34, weight: .bold)).foregroundColor(.white)
                Text("L A M S A").font(.caption.bold()).foregroundColor(.gray).kerning(2)
                HStack(spacing: 7) {
                    Text("يرجى الانتظار").font(.subheadline).foregroundColor(.gray)
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { i in
                            Circle()
                                .fill(i == dot ? Color(hex: "F5484D") : Color.white.opacity(0.35))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
                Spacer()
            }
        }
        .onTapGesture { finish() }
        .onReceive(dotTimer) { _ in if !reduceMotion { dot = (dot + 1) % 3 } }
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.7)) { appear = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.9 : 1.7)) { finish() }
        }
    }
    private func finish() {
        guard !finished else { return }
        finished = true
        done()
    }
}
