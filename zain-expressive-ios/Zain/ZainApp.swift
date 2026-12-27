import SwiftUI
import UIKit

// Zain — ExpressiveUI design (Material 3 Expressive spirit, recreated
// natively in SwiftUI) with the Sakina motion system, exactly as the
// approved trial website zyn-tsmym-expressiveui-kml.

func hexColor(_ hex: UInt) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255)
}

struct ZainTheme: Identifiable {
    let id: Int
    let name: String
    let primary: Color
    let accent: Color
    static let all: [ZainTheme] = [
        ZainTheme(id: 0, name: "بنفسجي مرجاني", primary: hexColor(0x5B3DF0), accent: hexColor(0xFF6B4A)),
        ZainTheme(id: 1, name: "زمردي ذهبي", primary: hexColor(0x006C4C), accent: hexColor(0xE9A23B)),
        ZainTheme(id: 2, name: "أزرق سماوي", primary: hexColor(0x0B5CAD), accent: hexColor(0x22B8CF)),
        ZainTheme(id: 3, name: "مرجاني وردي", primary: hexColor(0xC93A22), accent: hexColor(0xE75480)),
        ZainTheme(id: 4, name: "ذهبي ليلي", primary: hexColor(0x8A5A00), accent: hexColor(0xC9930A)),
        ZainTheme(id: 5, name: "وردي بنفسجي", primary: hexColor(0xB02A5E), accent: hexColor(0x7C4DFF))
    ]
}

final class Store: ObservableObject {
    @AppStorage("zain.theme") var themeID = 0
    @AppStorage("zain.appearance") var appearance = "system" // system/light/dark
    @AppStorage("zain.fontScale") var fontScale = 1.0
    @AppStorage("zain.lang") var lang = "ar"
    @AppStorage("zain.city") var cityName = "القاهرة"
    @AppStorage("zain.lat") var latitude = 30.0444
    @AppStorage("zain.lon") var longitude = 31.2357
    @AppStorage("zain.method") var methodRaw = "egyptian"
    @AppStorage("zain.madhab") var madhabRaw = "standard"
    @AppStorage("zain.notifPrayer") var notifPrayer = true
    @AppStorage("zain.notifAdhkar") var notifAdhkar = true
    @AppStorage("zain.adhanSound") var adhanSound = "makkah"
    @AppStorage("zain.remindBefore") var remindBefore = 10
    @AppStorage("zain.salawatSection") var salawatSection = true
    @AppStorage("zain.salawatCount") var salawatCount = 0
    @AppStorage("zain.salawatDay") var salawatDay = ""
    @AppStorage("zain.bellOff") var bellOffRaw = ""
    // Motion (Sakina system)
    @AppStorage("zain.m.reduce") var mReduce = false
    @AppStorage("zain.m.page") var mPage = true
    @AppStorage("zain.m.pageStyle") var mPageStyle = "slide" // slide/fade/stack
    @AppStorage("zain.m.scroll") var mScroll = true
    @AppStorage("zain.m.entrance") var mEntrance = true
    @AppStorage("zain.m.icons") var mIcons = true
    @AppStorage("zain.m.tilt") var mTilt = true
    @AppStorage("zain.m.counters") var mCounters = true
    @AppStorage("zain.m.haptics") var mHaptics = true
    @AppStorage("zain.tasbeehPhrase") var tasbeehPhrase = 0
    @AppStorage("zain.tasbeehTarget") var tasbeehTarget = 33
    @AppStorage("zain.tasbeehVib") var tasbeehVib = true
    @AppStorage("zain.tasbeehTotal") var tasbeehTotal = 0
    @AppStorage("zain.tasbeehRounds") var tasbeehRounds = 0
    @AppStorage("zain.tasbeehDay") var tasbeehDay = ""

    @Published var tab = 0
    @Published var barHidden = false
    @Published var scrollProgress: Double = 0
    @Published var toast: String? = nil
    private var lastY: Double = 0
    private var lastTabForScroll = -1

    var theme: ZainTheme { ZainTheme.all[min(max(themeID, 0), 5)] }
    var method: CalculationMethod { CalculationMethod(rawValue: methodRaw) ?? .egyptian }
    var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .standard }
    var city: CityPreset { CityPreset(name: cityName, latitude: latitude, longitude: longitude) }
    var calculator: PrayerCalculator {
        PrayerCalculator(latitude: latitude, longitude: longitude,
                         method: method, madhab: madhab, timeZone: city.timeZone)
    }
    var motionOn: Bool { !mReduce }
    func bellOn(_ p: Prayer) -> Bool { !bellOffRaw.split(separator: ",").contains(Substring(p.rawValue)) }
    func toggleBell(_ p: Prayer) {
        var set = Set(bellOffRaw.split(separator: ",").map(String.init))
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        bellOffRaw = set.sorted().joined(separator: ",")
        Notifications.reschedule(store: self)
    }
    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard mHaptics else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    func showToast(_ text: String) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation { if self.toast == text { self.toast = nil } }
        }
    }
    func onScroll(tab: Int, y: Double) {
        if tab != lastTabForScroll { lastTabForScroll = tab; lastY = y; barHidden = false; scrollProgress = 0; return }
        let dy = y - lastY
        if y > -70 {
            if barHidden { withAnimation(.easeOut(duration: 0.35)) { barHidden = false } }
        } else if dy < -14 {
            if !barHidden && mScroll && motionOn { withAnimation(.easeOut(duration: 0.45)) { barHidden = true } }
        } else if dy > 8 {
            if barHidden { withAnimation(.easeOut(duration: 0.35)) { barHidden = false } }
        }
        lastY = y
        scrollProgress = min(1, max(0, -y / 1400))
    }
    func syncShared() {
        SharedStore.saveLocation(latitude: latitude, longitude: longitude, cityName: cityName)
        SharedStore.defaults.set(methodRaw, forKey: SharedStore.Key.method)
        SharedStore.defaults.set(madhabRaw, forKey: SharedStore.Key.madhab)
    }
    func t(_ key: String) -> String { L10n.t(key, lang) }
    func prayerName(_ p: Prayer) -> String { L10n.t(p.rawValue, lang) }
}

enum L10n {
    static let table: [String: [String: String]] = [
        "home": ["ar": "الرئيسية", "en": "Home", "tr": "Ana Sayfa", "fr": "Accueil"],
        "adhkar": ["ar": "الأذكار", "en": "Adhkar", "tr": "Zikirler", "fr": "Adhkar"],
        "tasbeeh": ["ar": "السبحة", "en": "Tasbeeh", "tr": "Tesbih", "fr": "Tasbeeh"],
        "qibla": ["ar": "القبلة", "en": "Qibla", "tr": "Kıble", "fr": "Qibla"],
        "settings": ["ar": "الإعدادات", "en": "Settings", "tr": "Ayarlar", "fr": "Réglages"],
        "fajr": ["ar": "الفجر", "en": "Fajr", "tr": "İmsak", "fr": "Fajr"],
        "sunrise": ["ar": "الشروق", "en": "Sunrise", "tr": "Güneş", "fr": "Lever du soleil"],
        "dhuhr": ["ar": "الظهر", "en": "Dhuhr", "tr": "Öğle", "fr": "Dhuhr"],
        "asr": ["ar": "العصر", "en": "Asr", "tr": "İkindi", "fr": "Asr"],
        "maghrib": ["ar": "المغرب", "en": "Maghrib", "tr": "Akşam", "fr": "Maghrib"],
        "isha": ["ar": "العشاء", "en": "Isha", "tr": "Yatsı", "fr": "Isha"],
        "nextPrayer": ["ar": "الصلاة القادمة", "en": "Next prayer", "tr": "Sonraki namaz", "fr": "Prochaine prière"],
        "remaining": ["ar": "المتبقي على الأذان", "en": "Until adhan", "tr": "Ezana kalan", "fr": "Avant l'adhan"],
        "passed": ["ar": "من الوقت مرّ", "en": "of the time passed", "tr": "süre geçti", "fr": "du temps écoulé"],
        "todayTimes": ["ar": "مواقيت اليوم", "en": "Today's times", "tr": "Bugünün vakitleri", "fr": "Horaires du jour"],
        "salam": ["ar": "السلام عليكم", "en": "Assalamu alaikum", "tr": "Selamün aleyküm", "fr": "Assalamu alaikum"],
        "salamSub": ["ar": "صلاتك على وقتها، وذكرك حاضر طول اليوم.", "en": "Your prayer on time, your dhikr all day.", "tr": "Namazın vaktinde, zikrin gün boyu.", "fr": "Ta prière à l'heure, ton dhikr toute la journée."],
        "newDay": ["ar": "يوم جديد، بداية جديدة", "en": "A new day, a new beginning", "tr": "Yeni gün, yeni başlangıç", "fr": "Un nouveau jour, un nouveau départ"],
        "appearance": ["ar": "المظهر", "en": "Appearance", "tr": "Görünüm", "fr": "Apparence"],
        "language": ["ar": "اللغة", "en": "Language", "tr": "Dil", "fr": "Langue"],
        "widget": ["ar": "الودجت", "en": "Widget", "tr": "Widget", "fr": "Widget"],
        "credit": ["ar": "الحقوق محفوظة للمبرمج علاء عبد السلام", "en": "All rights reserved to developer Alaa Abdel Salam", "tr": "Tüm hakları geliştirici Alaa Abdel Salam'a aittir", "fr": "Tous droits réservés au développeur Alaa Abdel Salam"]
    ]
    static func t(_ key: String, _ lang: String) -> String {
        table[key]?[lang] ?? table[key]?["ar"] ?? key
    }
}

// MARK: - Palette (website CSS variables)
struct Palette {
    let bg: Color, card: Color, ink: Color, muted: Color, line: Color
    static func of(_ scheme: ColorScheme) -> Palette {
        scheme == .dark
            ? Palette(bg: hexColor(0x100D22), card: hexColor(0x1C1838), ink: hexColor(0xF2EFFF),
                      muted: hexColor(0xAAA4C9), line: hexColor(0x2F2963))
            : Palette(bg: hexColor(0xF4F2FF), card: .white, ink: hexColor(0x17132E),
                      muted: hexColor(0x6E6A85), line: hexColor(0xE5E0F6))
    }
}

extension View {
    func zainFont(_ size: Double, _ weight: Font.Weight = .regular, scale: Double) -> some View {
        font(.system(size: size * scale, weight: weight, design: .rounded))
    }
}

// MARK: - Sakina motion: entrance + scroll reveal
struct Reveal: ViewModifier {
    @EnvironmentObject var store: Store
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let active = store.motionOn && (store.mEntrance || store.mScroll)
        content
            .opacity(!active || shown ? 1 : 0)
            .offset(y: !active || shown ? 0 : 26)
            .scaleEffect(!active || shown ? 1 : 0.985)
            .onAppear {
                guard active, !shown else { shown = true; return }
                withAnimation(.timingCurve(0.32, 0.9, 0.3, 1, duration: 0.65)
                    .delay(min(Double(index) * 0.055, 0.275))) { shown = true }
            }
    }
}
extension View {
    func reveal(_ index: Int = 0) -> some View { modifier(Reveal(index: index)) }
}

// Scroll tracking sentinel (bar hide/show + progress strip)
struct ScrollSentinel: View {
    @EnvironmentObject var store: Store
    let tab: Int
    var body: some View {
        GeometryReader { geo in
            Color.clear.preference(key: ScrollYKey.self,
                                   value: geo.frame(in: .named("zainScroll")).minY)
        }
        .frame(height: 1)
        .onPreferenceChange(ScrollYKey.self) { store.onScroll(tab: tab, y: $0) }
    }
}
struct ScrollYKey: PreferenceKey {
    static var defaultValue: Double = 0
    static func reduce(value: inout Double, nextValue: () -> Double) { value = nextValue() }
}

struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

@main
struct ZainApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(store.appearance == "dark" ? .dark :
                                      store.appearance == "light" ? .light : nil)
                .environment(\.layoutDirection, store.lang == "ar" ? .rightToLeft : .leftToRight)
                .onAppear { store.syncShared() }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var direction = 1

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack(alignment: .bottom) {
            pal.bg.ignoresSafeArea()
            page
                .id(store.tab)
                .transition(pageTransition)
            if store.mScroll && store.motionOn {
                VStack { progressStrip; Spacer() }
            }
            tabBar(pal)
                .offset(y: store.barHidden ? 120 : 0)
                .opacity(store.barHidden ? 0 : 1)
            if let toast = store.toast {
                VStack {
                    Spacer()
                    Text(toast).zainFont(14, .semibold, scale: store.fontScale)
                        .foregroundColor(.white)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Capsule().fill(store.theme.primary))
                        .shadow(radius: 12, y: 6)
                        .padding(.bottom, 110)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(store.motionOn && store.mPage ? .timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52) : nil,
                   value: store.tab)
    }

    var pageTransition: AnyTransition {
        guard store.motionOn, store.mPage else { return .identity }
        switch store.mPageStyle {
        case "fade": return .opacity
        case "stack":
            return .asymmetric(insertion: .scale(scale: 0.92).combined(with: .opacity),
                               removal: .scale(scale: 1.04).combined(with: .opacity))
        default:
            let rtl = store.lang == "ar"
            let enter: Edge = (direction > 0) != rtl ? .trailing : .leading
            let exit: Edge = enter == .trailing ? .leading : .trailing
            return .asymmetric(insertion: .move(edge: enter).combined(with: .opacity),
                               removal: .move(edge: exit).combined(with: .opacity))
        }
    }

    @ViewBuilder var page: some View {
        switch store.tab {
        case 1: AdhkarView()
        case 2: TasbeehView()
        case 3: QiblaView()
        case 4: SettingsView()
        default: HomeView()
        }
    }

    var progressStrip: some View {
        GeometryReader { geo in
            LinearGradient(colors: [store.theme.primary, store.theme.accent],
                           startPoint: .leading, endPoint: .trailing)
                .frame(width: geo.size.width * store.scrollProgress, height: 3)
        }
        .frame(height: 3)
        .animation(.linear(duration: 0.1), value: store.scrollProgress)
    }

    func tabBar(_ pal: Palette) -> some View {
        let items: [(String, String)] = [
            ("house.fill", store.t("home")), ("book.fill", store.t("adhkar")),
            ("circle.grid.cross.fill", store.t("tasbeeh")),
            ("location.north.fill", store.t("qibla")), ("gearshape.fill", store.t("settings"))
        ]
        return HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { i in
                Button {
                    direction = i > store.tab ? 1 : -1
                    store.haptic()
                    withAnimation(store.motionOn && store.mPage
                                  ? .timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52) : nil) {
                        store.tab = i
                        store.barHidden = false
                    }
                } label: {
                    if i == 2 {
                        VStack(spacing: 2) {
                            ZStack {
                                Circle().fill(LinearGradient(
                                    colors: [store.theme.primary, store.theme.accent],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 56, height: 56)
                                    .shadow(color: store.theme.primary.opacity(0.45), radius: 12, y: 6)
                                Image(systemName: "circle.dotted").font(.system(size: 26, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .offset(y: -16)
                            Text(items[i].1).zainFont(11, .bold, scale: store.fontScale)
                                .foregroundColor(store.tab == i ? store.theme.primary : pal.muted)
                                .offset(y: -14)
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        VStack(spacing: 3) {
                            Image(systemName: items[i].0).font(.system(size: 21, weight: .semibold))
                            Text(items[i].1).zainFont(11, .bold, scale: store.fontScale)
                        }
                        .foregroundColor(store.tab == i ? .white : pal.muted)
                        .padding(.vertical, 8).padding(.horizontal, 10)
                        .background {
                            if store.tab == i {
                                Capsule().fill(LinearGradient(
                                    colors: [store.theme.primary, store.theme.accent],
                                    startPoint: .leading, endPoint: .trailing))
                                    .matchedGeometryEffect(id: "barInd", in: barNS)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(Pressable())
            }
        }
        .padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 6)
        .background {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(pal.card.opacity(0.88))
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(.ultraThinMaterial))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(pal.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.14), radius: 24, y: 10)
        }
        .padding(.horizontal, 14).padding(.bottom, 10)
    }
    @Namespace private var barNS
}

// Shared page scaffold
struct PageScroll<Content: View>: View {
    @EnvironmentObject var store: Store
    let tab: Int
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ScrollSentinel(tab: tab)
                content
                Color.clear.frame(height: 120)
            }
            .padding(.horizontal, 20).padding(.top, 10)
        }
        .coordinateSpace(name: "zainScroll")
    }
}

struct PageHeader: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    let kicker: String, title: String, sub: String
    var body: some View {
        let pal = Palette.of(scheme)
        VStack(alignment: .leading, spacing: 4) {
            Text(kicker).zainFont(13, .bold, scale: store.fontScale)
                .foregroundColor(store.theme.accent)
            Text(title).zainFont(34, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
            Text(sub).zainFont(15, scale: store.fontScale).foregroundColor(pal.muted)
        }
    }
}

struct Card<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    @ViewBuilder var content: Content
    var body: some View {
        let pal = Palette.of(scheme)
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.card))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(pal.line, lineWidth: 1))
            .shadow(color: .black.opacity(scheme == .dark ? 0.35 : 0.06), radius: 16, y: 8)
    }
}

struct RingView: View {
    @EnvironmentObject var store: Store
    var progress: Double
    var size: CGFloat = 150
    var lineWidth: CGFloat = 13
    var body: some View {
        ZStack {
            Circle().stroke(store.theme.primary.opacity(0.14), lineWidth: lineWidth)
            Circle().trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.timingCurve(0.32, 0.9, 0.3, 1, duration: 0.6), value: progress)
        }
        .frame(width: size, height: size)
    }
}

func arabicDigits(_ s: String, lang: String) -> String {
    guard lang == "ar" else { return s }
    let map: [Character: Character] = ["0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤",
                                       "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"]
    return String(s.map { map[$0] ?? $0 })
}
