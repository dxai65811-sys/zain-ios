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

// MARK: - Intro, transferred from the approved preview
// (zyn-m-yn-lntrw) value by value: the icon square (base art with the
// letter dots and bar fill removed) enters 680ms BlurFade spring,
// the four letter dots pop one by one (zay, ya, ya, noon) at
// 380/540/660/800ms, the bar inside the square, the 28-tick ruler and
// the Arabic percent rise together 0 -> 62 only (the icon's own fill)
// from the right between 450 and 1700ms, the slogan BlurFades in at
// 1720ms, hard end 2200ms, tap to skip, static final frame when
// motion is off. Light: #f4f4f2 screen, lime square, black word,
// off-white dots/fill. Dark: #060706 screen, black square, white
// word, lime dots/fill.
struct IntroView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    let pal: Palette
    var onDone: () -> Void
    @State private var squareIn = false
    @State private var dotsIn = [false, false, false, false]
    @State private var counterIn = false
    @State private var sloganIn = false
    @State private var hintIn = false
    @State private var value: Double = 0
    @State private var finished = false

    private var dark: Bool { scheme == .dark }
    private var lime: Color { hexColor(0xCDEA3A) }
    private var dotColor: Color { dark ? lime : hexColor(0xFAFAF7) }
    private var ink: Color { dark ? hexColor(0xFAFAF7) : hexColor(0x0A0A0B) }
    private var screenBg: Color { dark ? hexColor(0x060706) : hexColor(0xF4F4F2) }
    private var rulerLit: Color { dark ? lime : hexColor(0x0A0A0B) }
    private var rulerOff: Color { ink.opacity(0.16) }

    // Letter dots on the icon's 1024 grid, in pop order:
    // zay, ya (right), ya (left), noon.
    private let dots: [(x: Double, y: Double, r: Double)] = [
        (723.6, 306.9, 30), (609.4, 579.6, 26.5),
        (545.0, 579.6, 26.5), (347.8, 319.5, 29.5)
    ]

    var body: some View {
        GeometryReader { geo in
            let side = min(238, max(0, geo.size.width - 48) * 0.68)
            ZStack {
                screenBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    square(side)
                    IntroCounter(value: value, lit: rulerLit, off: rulerOff, ink: ink)
                        .frame(width: side)
                        .padding(.top, 26)
                        .opacity(counterIn ? 1 : 0)
                        .offset(y: counterIn ? 0 : 14)
                    Text("أذكارك ومواقيتك، رفيقك كل يوم")
                        .zFont(19, .semibold)
                        .foregroundColor(ink)
                        .multilineTextAlignment(.center)
                        .padding(.top, 22)
                        .opacity(sloganIn ? 1 : 0)
                        .blur(radius: sloganIn ? 0 : 10)
                        .offset(y: sloganIn ? 0 : 16)
                    Text("اضغط على الشاشة للتخطي")
                        .zFont(12.5, .medium)
                        .foregroundColor(ink.opacity(0.5))
                        .padding(.top, 10)
                        .opacity(hintIn ? 1 : 0)
                        .offset(y: hintIn ? 0 : 14)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 24)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onAppear { play() }
    }

    func square(_ side: CGFloat) -> some View {
        let k = side / 1024
        return ZStack(alignment: .topLeading) {
            Image("IntroIcon")
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
            // Bar fill inside the square, anchored right, 0 -> 62%.
            IntroFill(value: value, color: dotColor, k: k)
            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .fill(dotColor)
                    .frame(width: dots[i].r * 2 * k, height: dots[i].r * 2 * k)
                    .scaleEffect(dotsIn[i] ? 1 : 0)
                    .opacity(dotsIn[i] ? 1 : 0)
                    .position(x: dots[i].x * k, y: dots[i].y * k)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side * 0.23, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: side * 0.23, style: .continuous)
                .stroke(dark ? Color.white.opacity(0.09) : Color.black.opacity(0.06),
                        lineWidth: 1)
        )
        .shadow(color: dark ? .black.opacity(0.7)
                             : Color(red: 120 / 255, green: 150 / 255, blue: 10 / 255).opacity(0.55),
                radius: 34, y: 20)
        .scaleEffect(squareIn ? 1 : 0.9)
        .blur(radius: squareIn ? 0 : 16)
        .opacity(squareIn ? 1 : 0)
        .offset(y: squareIn ? 0 : 30)
    }

    func play() {
        guard store.motionOn else {
            squareIn = true; dotsIn = [true, true, true, true]
            counterIn = true; sloganIn = true; value = 62
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { finish() }
            return
        }
        withAnimation(.spring(response: 0.68, dampingFraction: 0.72)) { squareIn = true }
        let delays = [0.38, 0.54, 0.66, 0.80]
        for i in 0..<4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delays[i]) {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) { dotsIn[i] = true }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.55)) { counterIn = true }
        }
        withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: 1.25).delay(0.45)) { value = 62 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.72) {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.6)) { sloganIn = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.95) {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.5)) { hintIn = true }
        }
        // Hard end at 2.2s, as in the preview: entry can never hang.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { finish() }
    }

    func finish() {
        guard !finished else { return }
        finished = true
        store.haptic()
        onDone()
    }
}

// The icon bar's fill: track x262 y760 w500 h52 on the 1024 grid,
// anchored at the right edge (x762) and growing leftwards.
struct IntroFill: View, Animatable {
    var value: Double
    let color: Color
    let k: CGFloat
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    var body: some View {
        let w = max(0, 500 * value / 100) * k
        Capsule()
            .fill(color)
            .frame(width: w, height: 52 * k)
            .position(x: (762 - 500 * value / 200) * k, y: 786 * k)
            .opacity(value > 0.5 ? 1 : 0)
    }
}

// Percent (Arabic-Indic digits) on the right, 28-tick ruler filling
// right to left, head tick taller — one value drives all three.
struct IntroCounter: View, Animatable {
    var value: Double
    let lit: Color
    let off: Color
    let ink: Color
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    var body: some View {
        let litCount = Int((28 * value / 100).rounded())
        HStack(spacing: 12) {
            Text(arabicPercent(Int(value.rounded())))
                .zFont(15, .bold)
                .foregroundColor(ink)
                .frame(minWidth: 44, alignment: .trailing)
            HStack(spacing: 3) {
                ForEach(0..<28, id: \.self) { i in
                    // RTL row: i = 0 is the rightmost tick; lit ticks
                    // fill right to left, head is the leftmost lit one.
                    let isLit = i < litCount
                    let isHead = litCount > 0 && i == litCount - 1
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isLit ? lit : off)
                        .frame(maxWidth: .infinity)
                        .frame(height: isHead ? 22 : 14)
                }
            }
            .frame(height: 22, alignment: .center)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

func arabicPercent(_ n: Int) -> String {
    let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
    return String(String(n).map { ch in
        ch.isNumber ? digits[Int(String(ch)) ?? 0] : ch
    }) + "٪"
}
