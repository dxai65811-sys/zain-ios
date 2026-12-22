import SwiftUI
import UIKit
import WidgetKit

@main
struct LamsaApp: App {
    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        if level >= 0 {
            SharedStore.defaults.set(Double(level), forKey: LamsaKeys.batteryLevel)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
    var body: some Scene {
        WindowGroup { RootView() }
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

final class AppState: ObservableObject {
    @Published var section: AppSection = .widgets
    @Published var menuOpen = false
    @AppStorage("lamsa.favorites") var favoritesRaw: String = ""
    @AppStorage("lamsa.accent") var accentHex: String = "2E7CF6"
    @AppStorage("lamsa.language") var language: String = "ar"
    @AppStorage("lamsa.fontStyle") var fontStyle: String = "naskh"
    @AppStorage("lamsa.glass") var glassOn: Bool = true
    @AppStorage("lamsa.reduceMotion") var reduceMotion: Bool = false
    @AppStorage("lamsa.themeName") var themeName: String = "أسود وفضي"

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
    func applyTheme(name: String, accent: String) {
        themeName = name
        accentHex = accent
        SharedStore.defaults.set(accent, forKey: LamsaKeys.accentHex)
        WidgetCenter.shared.reloadAllTimelines()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    var isRTL: Bool { language == "ar" }
    func tr(_ ar: String) -> String { L10n.tr(ar, language) }
}

enum L10n {
    static let table: [String: [String: String]] = [
        "ودجت": ["en": "Widgets", "tr": "Widget'lar", "fr": "Widgets"],
        "ثيمات": ["en": "Themes", "tr": "Temalar", "fr": "Thèmes"],
        "خلفيات": ["en": "Wallpapers", "tr": "Duvar Kağıtları", "fr": "Fonds d'écran"],
        "صانع الويدجت": ["en": "Widget Maker", "tr": "Widget Oluşturucu", "fr": "Créateur"],
        "صور وعدّاد": ["en": "Photo & Countdown", "tr": "Fotoğraf ve Sayaç", "fr": "Photo et compte à rebours"],
        "المفضلة": ["en": "Favorites", "tr": "Favoriler", "fr": "Favoris"],
        "الإعدادات": ["en": "Settings", "tr": "Ayarlar", "fr": "Réglages"],
        "لمسة": ["en": "Lamsa", "tr": "Lamsa", "fr": "Lamsa"],
        "بحث": ["en": "Search", "tr": "Ara", "fr": "Rechercher"]
    ]
    static func tr(_ ar: String, _ lang: String) -> String {
        if lang == "ar" { return ar }
        return table[ar]?[lang] ?? ar
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

extension View {
    func glassCard(radius: CGFloat = 26) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color.white.opacity(0.07))
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(LinearGradient(colors: [.white.opacity(0.35), .white.opacity(0.05)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        )
    }
    func hapticTap() -> some View {
        self.simultaneousGesture(TapGesture().onEnded {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        })
    }
}

struct RootView: View {
    @StateObject private var state = AppState()
    @State private var showIntro = true

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            // توهجات خلفية خفيفة
            RadialGradient(colors: [state.accent.opacity(0.20), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 420)
                .ignoresSafeArea()
            RadialGradient(colors: [Color(hex: "F5484D").opacity(0.10), .clear],
                           center: .bottomLeading, startRadius: 10, endRadius: 380)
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
                FloatingBar()
                    .padding(.bottom, 14)
            }

            if state.menuOpen { sideMenu }
            if showIntro { IntroView { withAnimation(.easeOut(duration: 0.35)) { showIntro = false } } }
        }
        .environmentObject(state)
        .environment(\.layoutDirection, state.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { state.menuOpen = true } } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 42, height: 42).glassCard(radius: 14)
            }.buttonStyle(PressStyle())
            Spacer()
            Text(state.tr("لمسة"))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                startPoint: .top, endPoint: .bottom))
            Spacer()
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
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 10)
    }

    private var sideMenu: some View {
        ZStack(alignment: .trailing) {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { withAnimation { state.menuOpen = false } }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text("ل").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.white.opacity(0.08)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("لمسة | Lamsa").font(.headline).foregroundColor(.white)
                        Text("ويدجت وخلفيات وثيمات").font(.caption).foregroundColor(.gray)
                    }
                }.padding(.bottom, 14)
                ForEach(AppSection.allCases) { s in
                    Button {
                        state.section = s
                        withAnimation { state.menuOpen = false }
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
            .frame(width: 278)
            .frame(maxHeight: .infinity)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.55))
            .ignoresSafeArea()
            .transition(.move(edge: .trailing))
        }
    }
}

/// البار العائم: كبسولة زجاجية، عدسة داكنة تنزلق، المختار بالأزرق.
struct FloatingBar: View {
    @EnvironmentObject var state: AppState
    @Namespace private var lens

    var body: some View {
        HStack(spacing: 4) {
            barItem(.widgets, title: "ودجت", icon: "square.grid.2x2.fill")
            barItem(.themes, title: "ثيمات", icon: "paintbrush.fill")
        }
        .padding(5)
        .background(
            Capsule().fill(.ultraThinMaterial)
                .overlay(Capsule().stroke(LinearGradient(
                    colors: [.white.opacity(0.45), .white.opacity(0.08)],
                    startPoint: .top, endPoint: .bottom), lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        )
    }

    private func barItem(_ section: AppSection, title: String, icon: String) -> some View {
        let selected = (section == .themes && state.section == .themes)
            || (section == .widgets && state.section != .themes)
        return Button {
            withAnimation(state.reduceMotion ? .easeOut(duration: 0.15)
                          : .spring(response: 0.42, dampingFraction: 0.82)) {
                state.section = section
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 15, weight: .semibold))
                Text(state.tr(title)).font(.system(size: 15, weight: .bold))
            }
            .foregroundColor(selected ? Color(hex: "4DA3FF") : Color(hex: "C9D1DB"))
            .padding(.horizontal, 26).padding(.vertical, 11)
            .background {
                if selected {
                    Capsule().fill(Color.black.opacity(0.72))
                        .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                        .matchedGeometryEffect(id: "lens", in: lens)
                }
            }
        }.buttonStyle(PressStyle())
    }
}

struct IntroView: View {
    var done: () -> Void
    @State private var appear = false
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Text("ل")
                .font(.system(size: 460, weight: .ultraLight))
                .foregroundColor(.clear)
                .overlay(
                    Text("ل").font(.system(size: 460, weight: .ultraLight))
                        .foregroundStyle(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08)],
                                                        startPoint: .top, endPoint: .bottom))
                        .mask(Text("ل").font(.system(size: 460, weight: .ultraLight)))
                        .opacity(0.5)
                )
                .scaleEffect(appear ? 1 : 1.12)
                .opacity(appear ? 0.85 : 0)
            VStack(spacing: 16) {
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
                .scaleEffect(appear ? 1 : 0.8).opacity(appear ? 1 : 0)
                Text("لمسة").font(.system(size: 34, weight: .bold)).foregroundColor(.white)
                Text("يرجى الانتظار").font(.subheadline).foregroundColor(.gray)
                Spacer()
            }
        }
        .onTapGesture { done() }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) { appear = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { done() }
        }
    }
}
