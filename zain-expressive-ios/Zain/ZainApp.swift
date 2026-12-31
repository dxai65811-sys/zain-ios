import SwiftUI
import UIKit

// Zain 4.0 — "mimo" system from the approved preview
// (zyn-m-yn-lnzm-ljdyd): light #f4f4f2 / black dark, lime accent,
// black active-task card, boards, floating black bar, motion system
// (BlurFade stagger, spring bar indicator, press physics) recreated
// natively in SwiftUI with the preview's own values.

func hexColor(_ hex: UInt) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255)
}

struct ZainTheme: Identifiable {
    let id: Int
    let name: String
    let accent: Color
    static let all: [ZainTheme] = [
        ZainTheme(id: 0, name: "ليموني", accent: hexColor(0xCDEA3A)),
        ZainTheme(id: 1, name: "زمردي", accent: hexColor(0x2FD08C)),
        ZainTheme(id: 2, name: "سماوي", accent: hexColor(0x6EC3F5)),
        ZainTheme(id: 3, name: "برتقالي", accent: hexColor(0xFF8A3D)),
        ZainTheme(id: 4, name: "وردي", accent: hexColor(0xFF7BAC)),
        ZainTheme(id: 5, name: "ذهبي", accent: hexColor(0xE9C46A))
    ]
}

final class Store: ObservableObject {
    @AppStorage("zain.theme") var themeID = 0
    @AppStorage("zain.appearance") var appearance = "system"
    @AppStorage("zain.fontScale") var fontScale = 1.0
    @AppStorage("zain.city") var cityName = "القاهرة"
    @AppStorage("zain.lat") var latitude = 30.0444
    @AppStorage("zain.lon") var longitude = 31.2357
    @AppStorage("zain.method") var methodRaw = "egyptian"
    @AppStorage("zain.madhab") var madhabRaw = "standard"
    @AppStorage("zain.notifPrayer") var notifPrayer = true
    @AppStorage("zain.notifAdhkar") var notifAdhkar = true
    @AppStorage("zain.adhanSound") var adhanSound = "system"
    @AppStorage("zain.remindBefore") var remindBefore = 10
    @AppStorage("zain.bellOff") var bellOffRaw = ""
    @AppStorage("zain.motionLevel") var motionLevel = "full" // full/light/off
    @AppStorage("zain.m.haptics") var mHaptics = true
    @AppStorage("zain.tasbeehPhrase") var tasbeehPhrase = 0
    @AppStorage("zain.tasbeehTarget") var tasbeehTarget = 33
    @AppStorage("zain.tasbeehTotal") var tasbeehTotal = 0
    @AppStorage("zain.tasbeehRounds") var tasbeehRounds = 0
    @AppStorage("zain.tasbeehDay") var tasbeehDay = ""
    @AppStorage("zain.donePrayers") var donePrayersRaw = ""
    @AppStorage("zain.doneDay") var doneDay = ""
    @AppStorage("zain.adhkarProgress") var adhkarProgress = 0.0
    @AppStorage("zain.streak") var streak = 0
    @AppStorage("zain.streakDay") var streakDay = ""

    @Published var tab = 0
    @Published var adhkarCat = 0 // 0 morning 1 evening 2 after 3 duas
    @Published var toast: String? = nil

    var theme: ZainTheme { ZainTheme.all[min(max(themeID, 0), 5)] }
    var accent: Color { theme.accent }
    var method: CalculationMethod { CalculationMethod(rawValue: methodRaw) ?? .egyptian }
    var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .standard }
    var city: CityPreset { CityPreset(name: cityName, latitude: latitude, longitude: longitude) }
    var calculator: PrayerCalculator {
        PrayerCalculator(latitude: latitude, longitude: longitude,
                         method: method, madhab: madhab, timeZone: city.timeZone)
    }
    var motionOn: Bool { motionLevel != "off" }
    var motionFull: Bool { motionLevel == "full" }

    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }
    func rolloverIfNeeded() {
        let today = Self.dayKey()
        if doneDay != today {
            // streak: yesterday completed at least one prayer keeps it
            let yesterday = Self.dayKey(Date().addingTimeInterval(-86400))
            if doneDay == yesterday && !donePrayersRaw.isEmpty { streak += 1 }
            else if doneDay != yesterday && !doneDay.isEmpty { streak = 0 }
            doneDay = today; donePrayersRaw = ""; adhkarProgress = 0
        }
        if tasbeehDay != today { tasbeehDay = today; tasbeehTotal = 0; tasbeehRounds = 0 }
    }
    var donePrayers: Set<String> { Set(donePrayersRaw.split(separator: ",").map(String.init)) }
    func toggleDone(_ p: Prayer) {
        var set = donePrayers
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        donePrayersRaw = set.sorted().joined(separator: ",")
        haptic(.medium)
    }
    func bellOn(_ p: Prayer) -> Bool { !bellOffRaw.split(separator: ",").contains(Substring(p.rawValue)) }
    func toggleBell(_ p: Prayer) {
        var set = Set(bellOffRaw.split(separator: ",").map(String.init))
        if set.contains(p.rawValue) { set.remove(p.rawValue) } else { set.insert(p.rawValue) }
        bellOffRaw = set.sorted().joined(separator: ",")
        if notifPrayer { Notifications.reschedule(store: self) }
        haptic()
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
    func go(_ tab: Int) {
        haptic()
        withAnimation(motionOn ? .spring(response: 0.45, dampingFraction: 0.82) : nil) { self.tab = tab }
    }
    func syncShared() {
        SharedStore.saveLocation(latitude: latitude, longitude: longitude, cityName: cityName)
        SharedStore.defaults.set(methodRaw, forKey: SharedStore.Key.method)
        SharedStore.defaults.set(madhabRaw, forKey: SharedStore.Key.madhab)
    }
}

// MARK: - Palette (preview CSS variables, literal)
struct Palette {
    let bg: Color, ink: Color, muted: Color, card: Color, tile: Color, nav: Color, line: Color, row: Color
    static func of(_ scheme: ColorScheme) -> Palette {
        scheme == .dark
            ? Palette(bg: .black, ink: .white, muted: hexColor(0x8E8E93), card: hexColor(0x1D1D1F),
                      tile: hexColor(0x1D1D1F), nav: hexColor(0x1D1D1F), line: hexColor(0x2A2A2C), row: hexColor(0x1D1D1F))
            : Palette(bg: hexColor(0xF4F4F2), ink: hexColor(0x0D0D0D), muted: hexColor(0x8A8A86),
                      card: hexColor(0x101010), tile: .white, nav: hexColor(0x0D0D0D),
                      line: hexColor(0xE6E6E1), row: .white)
    }
}

extension View {
    func zFont(_ size: Double, _ weight: Font.Weight = .regular, scale: Double = 1) -> some View {
        font(.system(size: size * scale, weight: weight, design: .rounded))
    }
}

// MARK: - Motion: BlurFade stagger, re-armed on every section entry
struct BlurFade: ViewModifier {
    @EnvironmentObject var store: Store
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        let active = store.motionOn
        content
            .opacity(!active || shown ? 1 : 0)
            .blur(radius: !active || shown ? 0 : 8)
            .offset(y: !active || shown ? 0 : 26)
            .scaleEffect(!active || shown ? 1 : 0.97)
            .onAppear {
                guard active else { shown = true; return }
                shown = false
                withAnimation(.spring(response: 0.55, dampingFraction: 0.82)
                    .delay(min(Double(index) * 0.07, 0.42))) { shown = true }
            }
    }
}
extension View {
    func blurFade(_ index: Int = 0) -> some View { modifier(BlurFade(index: index)) }
}

struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

// Mascot blob (preview hero mark) with blinking eyes + float
struct Mascot: View {
    @EnvironmentObject var store: Store
    var color: Color = .white
    var eyeColor: Color = .black
    var size: CGFloat = 74
    @State private var blink = false
    @State private var float = false
    @State private var alive = true
    var body: some View {
        ZStack {
            Circle().fill(color).frame(width: size * 0.72, height: size * 0.72).offset(x: -size * 0.16, y: size * 0.1)
            Circle().fill(color).frame(width: size * 0.62, height: size * 0.62).offset(x: size * 0.18, y: -size * 0.08)
            Circle().fill(color).frame(width: size * 0.8, height: size * 0.66).offset(y: size * 0.14)
            HStack(spacing: size * 0.16) {
                Capsule().fill(eyeColor).frame(width: size * 0.09, height: blink ? size * 0.02 : size * 0.2)
                Capsule().fill(eyeColor).frame(width: size * 0.09, height: blink ? size * 0.02 : size * 0.2)
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
        .offset(y: float && store.motionFull ? -5 : 0)
        .onAppear {
            guard store.motionFull else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { float = true }
            blinkLoop()
        }
        .onDisappear { alive = false }
    }
    func blinkLoop() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            withAnimation(.easeInOut(duration: 0.09)) { blink = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.easeInOut(duration: 0.09)) { blink = false }
                if store.motionFull && alive { blinkLoop() }
            }
        }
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
                .environment(\.layoutDirection, .rightToLeft)
                .onAppear { store.rolloverIfNeeded(); store.syncShared() }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @Namespace private var barNS
    @State private var showIntro = true

    var body: some View {
        let pal = Palette.of(scheme)
        ZStack(alignment: .bottom) {
            pal.bg.ignoresSafeArea()
            if !showIntro {
                page.id(store.tab)
                    .transition(store.motionOn
                        ? .asymmetric(insertion: .opacity.combined(with: .offset(y: 18)),
                                      removal: .opacity)
                        : .identity)
                tabBar(pal)
            }
            if let toast = store.toast {
                VStack {
                    Spacer()
                    Text(toast).zFont(14, .bold)
                        .foregroundColor(.black)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Capsule().fill(store.accent))
                        .shadow(radius: 12, y: 6)
                        .padding(.bottom, 104)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if showIntro {
                IntroView(pal: pal) {
                    withAnimation(store.motionOn ? .easeInOut(duration: 0.45) : nil) { showIntro = false }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(store.motionOn ? .spring(response: 0.45, dampingFraction: 0.85) : nil, value: store.tab)
    }

    @ViewBuilder var page: some View {
        switch store.tab {
        case 1: AdhkarView()
        case 2: TasbeehView()
        case 3: TimesView()
        case 4: SettingsView()
        default: HomeView()
        }
    }

    func tabBar(_ pal: Palette) -> some View {
        let icons = ["house.fill", "book.fill", "circle.dotted", "clock.fill", "person.fill"]
        return HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { i in
                Button { store.go(i) } label: {
                    ZStack {
                        if store.tab == i {
                            Capsule().fill(store.accent)
                                .matchedGeometryEffect(id: "barInd", in: barNS)
                        }
                        Image(systemName: icons[i])
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(store.tab == i ? .black : .white.opacity(0.55))
                            .scaleEffect(store.tab == i && store.motionFull ? 1.12 : 1)
                    }
                    .frame(maxWidth: .infinity).frame(height: 48)
                }
                .buttonStyle(Pressable())
            }
        }
        .padding(7)
        .background(Capsule().fill(pal.nav).shadow(color: .black.opacity(0.28), radius: 22, y: 10))
        .padding(.horizontal, 34).padding(.bottom, 12)
    }
}

struct PageScroll<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                content
                Color.clear.frame(height: 104)
            }
            .padding(.horizontal, 20).padding(.top, 12)
        }
    }
}

struct SectionTitle: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    let title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(title).zFont(19, .heavy).foregroundColor(Palette.of(scheme).ink)
            Spacer()
            if let action {
                Button(action) { onAction?() }
                    .zFont(13, .semibold).foregroundColor(Palette.of(scheme).muted)
            }
        }
    }
}

func timeText(_ date: Date, tz: TimeZone) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "ar_EG"); f.timeZone = tz; f.dateFormat = "h:mm a"
    return f.string(from: date)
}
func countdownText(_ seconds: TimeInterval) -> String {
    let s = max(0, Int(seconds))
    return String(format: "%02d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
}

// MARK: - Intro = the app icon itself: exact icon art (light/dark
// asset variants) pops in with BlurFade spring, slogan rises under it,
// and the icon's own progress bar fills below — ~2.0s, tap to skip,
// hard cap 2.6s so entry can never hang.
struct IntroView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    let pal: Palette
    var onDone: () -> Void
    @State private var iconIn = false
    @State private var sloganIn = false
    @State private var progress: CGFloat = 0
    @State private var finished = false

    // Icon lime, sampled from the icon art itself.
    private var lime: Color { hexColor(0xCDEA3A) }

    var body: some View {
        ZStack {
            pal.bg.ignoresSafeArea()
            VStack(spacing: 30) {
                Spacer()
                Image("IntroIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 196, height: 196)
                    .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
                    .shadow(color: .black.opacity(scheme == .dark ? 0.55 : 0.20),
                            radius: 34, y: 20)
                    .scaleEffect(iconIn ? 1 : 0.74)
                    .blur(radius: iconIn ? 0 : 12)
                    .opacity(iconIn ? 1 : 0)
                VStack(spacing: 18) {
                    Text("أذكارك ومواقيتك، رفيقك كل يوم")
                        .zFont(16, .bold)
                        .foregroundColor(pal.ink)
                        .opacity(sloganIn ? 1 : 0)
                        .blur(radius: sloganIn ? 0 : 6)
                        .offset(y: sloganIn ? 0 : 14)
                    // The icon's progress bar, filling.
                    ZStack(alignment: .leading) {
                        Capsule().fill(pal.line)
                            .frame(width: 168, height: 9)
                        Capsule().fill(scheme == .dark ? lime : hexColor(0x0D0D0D))
                            .frame(width: max(9, 168 * progress), height: 9)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .opacity(sloganIn ? 1 : 0)
                }
                Spacer()
                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onAppear { play() }
    }

    func play() {
        guard store.motionOn else {
            iconIn = true; sloganIn = true; progress = 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { finish() }
            return
        }
        withAnimation(.spring(response: 0.62, dampingFraction: 0.72)) { iconIn = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) { sloganIn = true }
            withAnimation(.easeInOut(duration: 1.25)) { progress = 1 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { finish() }
        // Hard cap: intro can never gate entry.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { finish() }
    }

    func finish() {
        guard !finished else { return }
        finished = true
        store.haptic()
        onDone()
    }
}
