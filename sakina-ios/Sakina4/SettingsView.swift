import SwiftUI
import UIKit

struct SettingsView: View {
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("language") private var language = "ar"
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("cityName") private var cityName = CityPreset.cairo.name
    @AppStorage("reminder10") private var reminder10 = false
    @AppStorage("haptics") private var hapticsOn = true
    @EnvironmentObject var toasts: ToastCenter
    @State private var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section(L10n.t("accountCard")) {
                    NavigationLink { AccountPage() } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 12) {
                                GradientIcon(symbol: "person.crop.circle.fill", colors: [.gray, .black], size: 34, gradient: true)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(L10n.t("perksTitle"))
                                    Text(L10n.t("optionalSignIn")).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Label(L10n.t("perkSync"), systemImage: "bookmark.fill").font(.caption)
                            Label(L10n.t("perkStats"), systemImage: "chart.bar.fill").font(.caption)
                            Label(L10n.t("perkEarly"), systemImage: "person.fill").font(.caption)
                        }
                        .padding(.vertical, 4)
                    }
                }
                Section(L10n.t("interface")) {
                    NavigationLink { InterfacePage() } label: {
                        row("rectangle.3.group.fill", [.indigo, .purple], L10n.t("interface"),
                            interface == "distinctive" ? L10n.t("interfaceDistinctive") : L10n.t("interfaceSimple"))
                    }
                    NavigationLink { AppearancePage() } label: {
                        row("circle.lefthalf.filled", [.orange, .yellow], L10n.t("appearance"), appearanceLabel)
                    }
                    NavigationLink { LanguagePage() } label: {
                        row("globe", [.blue, .cyan], L10n.t("language"), languageName)
                    }
                    NavigationLink { FontsPage() } label: {
                        row("textformat", [.pink, .red], L10n.t("fonts"), nil)
                    }
                }
                Section {
                    NavigationLink { LocationPage() } label: {
                        row("location.fill", [Theme.emerald, .teal], L10n.t("locationCity"), cityName)
                    }
                    NavigationLink { RamadanView() } label: {
                        row("moon.stars.fill", [Theme.emeraldDeep, Theme.gold], "رمضان", RamadanInfo.daysLabel)
                    }
                    NavigationLink { WidgetPage() } label: {
                        row("square.grid.2x2.fill", [Theme.emerald, Theme.gold], L10n.t("widgetSection"), L10n.t("widgetSubtitle"))
                    }
                    NavigationLink { MotionsPage() } label: {
                        row("wand.and.stars", [.purple, .pink], L10n.t("motionSection"), L10n.t("motionSubtitle"))
                    }
                }
                Section(L10n.t("reading")) {
                    Toggle(isOn: $reminder10) {
                        row("bell.badge.fill", [.red, .orange], L10n.t("alertBefore"), L10n.t("minBefore"))
                    }
                    .onChange(of: reminder10) { _, on in
                        NotificationHelper.setReminder10(on)
                        toasts.show(on ? L10n.t("reminderOn") : L10n.t("alertOff"), icon: "bell.fill")
                    }
                    Toggle(isOn: $hapticsOn) {
                        row("hand.tap.fill", [.purple, .indigo], L10n.t("haptics"), nil)
                    }
                }
                Section {
                    NavigationLink { StoragePage() } label: {
                        row("internaldrive.fill", [.brown, .orange], L10n.t("storage"), nil)
                    }
                    NavigationLink { AboutPage() } label: {
                        row("info.circle.fill", [Theme.gold, Theme.goldLight], L10n.t("about"), "4.0")
                    }
                }
                Section {
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .navigationTitle(L10n.t("settings"))
            .navigationDestination(for: String.self) { dest in
                switch dest {
                case L10n.t("interface"): InterfacePage()
                case L10n.t("widgetSection"): WidgetPage()
                case L10n.t("about"): AboutPage()
                case L10n.t("motionSection"): MotionsPage()
                case L10n.t("fonts"): FontsPage()
                case L10n.t("language"): LanguagePage()
                case L10n.t("appearance"): AppearancePage()
                case L10n.t("storage"): StoragePage()
                case L10n.t("accountCard"): AccountPage()
                case L10n.t("locationCity"): LocationPage()
                default: EmptyView()
                }
            }
            .onAppear { applyPendingDest() }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
                applyPendingDest()
            }
        }
    }
    func applyPendingDest() {
        guard let dest = UserDefaults.standard.string(forKey: "settingsDest"), !dest.isEmpty else { return }
        UserDefaults.standard.set("", forKey: "settingsDest")
        path = [dest]
    }
    var appearanceLabel: String {
        appearance == "dark" ? L10n.t("dark") : appearance == "light" ? L10n.t("light") : L10n.t("systemMode")
    }
    var languageName: String {
        ["ar": "العربية", "en": "English", "tr": "Türkçe", "fr": "Français",
         "ur": "اردو", "id": "Bahasa Indonesia", "ms": "Bahasa Melayu"][language] ?? language
    }
    func row(_ symbol: String, _ colors: [Color], _ title: String, _ subtitle: String?) -> some View {
        HStack(spacing: 12) {
            GradientIcon(symbol: symbol, colors: colors, size: 34, gradient: true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                if let subtitle { Text(subtitle).font(.caption).foregroundStyle(.secondary) }
            }
        }
        .padding(.vertical, 2)
    }
}

struct InterfacePage: View {
    @AppStorage("interface") private var interface = "simple"
    @EnvironmentObject var toasts: ToastCenter
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(L10n.t("interfaceChoose")).font(.subheadline).foregroundStyle(.secondary)
                previewCard(id: "simple", title: L10n.t("interfaceSimple"),
                            desc: L10n.t("interfaceSimpleDesc"), dark: false)
                previewCard(id: "distinctive", title: L10n.t("interfaceDistinctive"),
                            desc: L10n.t("interfaceDistinctiveDesc"), dark: true)
            }
            .padding(16)
        }
        .navigationTitle(L10n.t("interface"))
    }
    func previewCard(id: String, title: String, desc: String, dark: Bool) -> some View {
        Button {
            interface = id
            toasts.show("\(L10n.t("switchedTo")) \(title)", icon: "rectangle.3.group.fill")
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(dark ? Color(red: 0.03, green: 0.05, blue: 0.04)
                                   : Color(red: 0.97, green: 0.98, blue: 0.97))
                        .frame(height: 170)
                    if dark {
                        // «المميز»: greeting + emerald hero + adhkar grid, as on Home.
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(HomeData.greeting).font(.subheadline.bold()).foregroundStyle(.white)
                                    Text(Prefs.city.name).font(.caption2).foregroundStyle(.white.opacity(0.7))
                                }
                                Spacer()
                                Image(systemName: "calendar").foregroundStyle(Theme.gold)
                                Image(systemName: "magnifyingglass").foregroundStyle(Theme.gold)
                            }
                            RoundedRectangle(cornerRadius: 14)
                                .fill(LinearGradient(colors: [Theme.emerald, Theme.emeraldDeep],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(height: 52)
                                .overlay(HStack {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(L10n.t("nextPrayer")).font(.caption2).foregroundStyle(.white.opacity(0.85))
                                        Text(Prefs.calculator.nextAndPrevious(at: Date()).next.0.name)
                                            .font(.headline.bold()).foregroundStyle(.white)
                                    }
                                    Spacer(); TripleCrescent().scaleEffect(0.55)
                                }.padding(.horizontal, 12))
                            HStack(spacing: 8) {
                                ForEach(["sunrise.fill", "moon.fill", "location.north.fill", "building.columns.fill"], id: \.self) {
                                    GradientIcon(symbol: $0, colors: [Theme.emerald, Theme.gold], size: 32)
                                }
                            }
                        }
                        .padding(14)
                    } else {
                        // «البسيط»: large title + search capsule + segments + white hero.
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(L10n.t("homeTab")).font(.title3.bold()).foregroundStyle(Theme.emerald)
                                Spacer()
                                Text("س").font(.caption.bold()).foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .clipShape(Circle())
                            }
                            Capsule().fill(Color.white).frame(height: 30)
                                .overlay(HStack {
                                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.emerald)
                                    Text(L10n.t("quickSearchSub")).font(.caption2).foregroundStyle(.secondary)
                                    Spacer()
                                }.padding(.horizontal, 12))
                                .overlay(Capsule().stroke(Theme.gold.opacity(0.3), lineWidth: 1))
                            HStack(spacing: 6) {
                                ForEach([L10n.t("todayWord"), L10n.t("prayerTimes"), L10n.t("adhkar")], id: \.self) { label in
                                    Text(label).font(.caption2.bold())
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(label == L10n.t("todayWord") ? Theme.emerald : Color.white)
                                        .foregroundStyle(label == L10n.t("todayWord") ? .white : .primary)
                                        .clipShape(Capsule())
                                }
                            }
                            RoundedRectangle(cornerRadius: 14).fill(Color.white).frame(height: 46)
                                .overlay(HStack {
                                    Text(Prefs.calculator.nextAndPrevious(at: Date()).next.0.name)
                                        .font(.headline.bold()).foregroundStyle(Theme.emerald)
                                    Spacer()
                                    Text(Fmt.time(Prefs.calculator.nextAndPrevious(at: Date()).next.1))
                                        .font(.subheadline.bold().monospacedDigit())
                                }.padding(.horizontal, 12))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.gold.opacity(0.3), lineWidth: 1))
                        }
                        .padding(14)
                    }
                }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline).foregroundStyle(.primary)
                        Text(desc).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if interface == id {
                        Label(L10n.t("usedNow"), systemImage: "checkmark.circle.fill")
                            .font(.caption.bold()).foregroundStyle(Theme.emerald)
                    }
                }
            }
            .padding(12)
            .background(Color.secondary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(interface == id ? Theme.gold : Color.clear, lineWidth: 2))
        }
    }
}

struct AppearancePage: View {
    @AppStorage("appearance") private var appearance = "system"
    var body: some View {
        List {
            ForEach([("system", L10n.t("systemMode")), ("light", L10n.t("light")), ("dark", L10n.t("dark"))], id: \.0) { key, label in
                Button { appearance = key } label: {
                    HStack {
                        Text(label).foregroundStyle(.primary)
                        Spacer()
                        if appearance == key { Image(systemName: "checkmark").foregroundStyle(Theme.emerald) }
                    }
                }
            }
        }
        .navigationTitle(L10n.t("appearance"))
    }
}

struct LanguagePage: View {
    @AppStorage("language") private var language = "ar"
    var body: some View {
        List {
            ForEach([("ar", "العربية"), ("en", "English"), ("tr", "Türkçe"), ("fr", "Français"),
                     ("ur", "اردو"), ("id", "Bahasa Indonesia"), ("ms", "Bahasa Melayu")], id: \.0) { key, label in
                Button { language = key } label: {
                    HStack {
                        Text(label).foregroundStyle(.primary)
                        Spacer()
                        if language == key { Image(systemName: "checkmark").foregroundStyle(Theme.emerald) }
                    }
                }
            }
            Text(L10n.t("langNote")).font(.caption).foregroundStyle(.secondary)
        }
        .navigationTitle(L10n.t("language"))
    }
}

struct FontsPage: View {
    @AppStorage("quranFontSize") private var fontSize = 24.0
    @AppStorage("fontFamily") private var fontFamily = "default"
    var body: some View {
        List {
            Section(L10n.t("fontSize")) {
                Slider(value: $fontSize, in: 16...40, step: 1)
                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                    .font(.system(size: fontSize)).frame(maxWidth: .infinity, alignment: .center)
            }
            Section(L10n.t("fonts")) {
                ForEach([("default", L10n.t("classicNaskh")), ("rounded", L10n.t("roundedFont")),
                         ("serif", "Serif")], id: \.0) { key, label in
                    Button { fontFamily = key } label: {
                        HStack {
                            Text(label).foregroundStyle(.primary)
                                .font(key == "rounded" ? .system(.body, design: .rounded)
                                      : key == "serif" ? .system(.body, design: .serif) : .body)
                            Spacer()
                            if fontFamily == key { Image(systemName: "checkmark").foregroundStyle(Theme.emerald) }
                        }
                    }
                }
            }
            Text(L10n.t("fontNote")).font(.caption).foregroundStyle(.secondary)
        }
        .navigationTitle(L10n.t("fonts"))
    }
}

struct LocationPage: View {
    @AppStorage("cityName") private var cityName = CityPreset.cairo.name
    @AppStorage("method") private var method = CalculationMethod.egyptian.rawValue
    @AppStorage("madhab") private var madhab = AsrMadhab.standard.rawValue
    @AppStorage("minuteAdjust") private var minuteAdjust = 0
    @EnvironmentObject var toasts: ToastCenter
    var body: some View {
        List {
            Section(L10n.t("city")) {
                ForEach(CityPreset.all) { city in
                    Button {
                        cityName = city.name
                        WidgetSync.sync()
                        toasts.show("\(L10n.t("cityChanged")) \(city.name)", icon: "location.fill")
                    } label: {
                        HStack {
                            Text(city.name).foregroundStyle(.primary)
                            Spacer()
                            if cityName == city.name { Image(systemName: "checkmark").foregroundStyle(Theme.emerald) }
                        }
                    }
                }
            }
            Section(L10n.t("method")) {
                Picker(L10n.t("method"), selection: $method) {
                    ForEach(CalculationMethod.allCases) { m in Text(m.name).tag(m.rawValue) }
                }
                Picker(L10n.t("madhab"), selection: $madhab) {
                    ForEach(AsrMadhab.allCases) { m in Text(m.name).tag(m.rawValue) }
                }
                Stepper("\(L10n.t("manualAdjust")): \(minuteAdjust)", value: $minuteAdjust, in: -30...30)
            }
        }
        .navigationTitle(L10n.t("locationCity"))
        .onChange(of: method) { _ in WidgetSync.sync() }
        .onChange(of: madhab) { _ in WidgetSync.sync() }
        .onChange(of: minuteAdjust) { _ in WidgetSync.sync() }
    }
}

struct MotionsPage: View {
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionToasts") private var toastsOn = true
    @AppStorage("motionRolling") private var rollingOn = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionCarousel") private var carouselOn = true
    @AppStorage("motionDrag") private var dragOn = true
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionFloating") private var floatingOn = true
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionCrescent") private var crescentOn = true
    @AppStorage("motionPageStyle") private var pageStyle = "slide"
    @EnvironmentObject var toasts: ToastCenter
    @State private var demo = ""
    @State private var demoTick = 0
    var body: some View {
        List {
            if !demo.isEmpty {
                Section(L10n.t("tryIt")) { demoView }
            }
            Section {
                Toggle(L10n.t("reduceMotion"), isOn: $reduceAll)
                Text(L10n.t("motionOptionalNote")).font(.caption).foregroundStyle(.secondary)
            }
            Section(L10n.t("motionList")) {
                motionRow(L10n.t("motionToasts"), L10n.t("motionToastsDesc"), $toastsOn) {
                    toasts.show(L10n.t("toastTry"), icon: "wand.and.stars")
                }
                motionRow(L10n.t("motionRolling"), L10n.t("motionRollingDesc"), $rollingOn) { demo = "rolling"; demoTick += 33 }
                motionRow(L10n.t("motionIcons"), L10n.t("motionIconsDesc"), $iconsOn) { demo = "icons"; demoTick += 1 }
                motionRow(L10n.t("motionCarousel"), L10n.t("motionCarouselDesc"), $carouselOn) { demo = "carousel"; demoTick += 1 }
                motionRow(L10n.t("motionDrag"), L10n.t("motionDragDesc"), $dragOn) { demo = "drag"; demoTick += 1 }
                motionRow(L10n.t("motionScroll"), L10n.t("motionScrollDesc"), $scrollOn) { demo = "scroll"; demoTick += 1 }
                motionRow(L10n.t("motionFloating"), L10n.t("motionFloatingDesc"), $floatingOn) { demo = "floating" }
                motionRow(L10n.t("motionPage"), L10n.t("motionPageDesc"), $pageOn) { demo = "page"; demoTick += 1 }
                Picker(L10n.t("motionPage"), selection: $pageStyle) {
                    Text(L10n.t("motionPageSlide")).tag("slide")
                    Text(L10n.t("motionPageCube")).tag("cube")
                    Text(L10n.t("motionPageZoom")).tag("zoom")
                }
                motionRow("الهلال والميلان", "الهلال الثلاثي يميل بهدوء في بطاقة الصلاة", $crescentOn) {
                    demo = "crescent"; demoTick += 1
                }
            }
            .disabled(reduceAll)
        }
        .navigationTitle(L10n.t("motionSection"))
    }

    @ViewBuilder var demoView: some View {
        switch demo {
        case "rolling":
            HStack { Text(L10n.t("motionRolling")); Spacer(); RollingNumber(value: demoTick, size: 28) }
        case "icons":
            HStack(spacing: 14) {
                ForEach(["sunrise.fill", "moon.fill", "book.fill", "heart.fill"], id: \.self) { s in
                    GradientIcon(symbol: s, colors: [Theme.emerald, Theme.gold], size: 44)
                }
            }.id(demoTick)
        case "carousel":
            TabView {
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 16)
                        .fill(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(Text("\(i + 1)").font(.title.bold()).foregroundStyle(.white))
                        .padding(.horizontal, 4)
                }
            }
            .tabViewStyle(.page).frame(height: 90)
        case "drag":
            VStack(spacing: 8) {
                ForEach(demoTick % 2 == 0 ? ["A", "B", "C"] : ["B", "A", "C"], id: \.self) { c in
                    HStack { Image(systemName: "line.3.horizontal"); Text(c); Spacer() }
                        .padding(10).background(Theme.emerald.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: demoTick)
        case "scroll":
            VStack(spacing: 10) {
                ScrollProgressBar(offset: CGFloat((demoTick % 5) * 350))
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 14).fill(Theme.emerald.opacity(0.15))
                        .frame(height: 44).staggeredEntry(i)
                }
            }.id(demoTick)
        case "floating":
            HStack { Spacer(); FloatingQuickMenu(actions: [
                ("calendar", L10n.t("calendar"), {}),
                ("magnifyingglass", L10n.t("quickSearch"), {})
            ]) }
        case "crescent":
            HStack { Spacer(); TripleCrescent(); Spacer() }.id(demoTick)
        default:
            RoundedRectangle(cornerRadius: 16).fill(Theme.emerald.opacity(0.15))
                .frame(height: 80)
                .overlay(Text(L10n.t("motionPage")).font(.headline))
                .pageEnterMotion(trigger: demoTick, ownTab: demoTick)
                .id(demoTick)
        }
    }

    func motionRow(_ title: String, _ desc: String, _ binding: Binding<Bool>, _ tryAction: (() -> Void)?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(title, isOn: binding)
            Text(desc).font(.caption).foregroundStyle(.secondary)
            if let tryAction {
                Button(L10n.t("tryIt")) { tryAction() }.font(.caption.bold()).foregroundStyle(Theme.emerald)
            }
        }
    }
}

struct AccountPage: View {
    @AppStorage("accountName") private var name = ""
    @AppStorage("accountVerified") private var verified = false
    @State private var code = ""
    @State private var entered = ""
    @EnvironmentObject var toasts: ToastCenter
    var body: some View {
        List {
            Section(L10n.t("perksTitle")) {
                if verified {
                    NavigationLink { PerksPage(name: name) } label: {
                        Label(L10n.t("perkUnlocked"), systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.emerald)
                    }
                }
                Label(L10n.t("perkSync"), systemImage: "bookmark.fill")
                Label(L10n.t("perkStats"), systemImage: "chart.bar.fill")
                Label(L10n.t("perkEarly"), systemImage: "person.fill")
                Text(verified ? L10n.t("perkUnlocked") : L10n.t("perkLocked"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(L10n.t("accountCard")) {
                TextField(L10n.t("yourName"), text: $name)
                Text(L10n.t("optionalSignIn")).font(.caption).foregroundStyle(.secondary)
                if verified {
                    Label(L10n.t("otpVerified"), systemImage: "checkmark.seal.fill").foregroundStyle(Theme.emerald)
                    Button(L10n.t("signOut"), role: .destructive) { verified = false; code = ""; entered = "" }
                } else {
                    Text(L10n.t("otpNote")).font(.caption).foregroundStyle(.secondary)
                    Button(L10n.t("otpGenerate")) {
                        code = String(format: "%04d", Int.random(in: 0...9999))
                    }
                    if !code.isEmpty {
                        Text("\(L10n.t("otpCodeShown")) \(code)").font(.headline.monospacedDigit())
                        HStack(spacing: 8) {
                            ForEach(0..<4, id: \.self) { i in
                                Text(entered.count > i ? String(Array(entered)[i]) : "•")
                                    .font(.title2.bold().monospacedDigit())
                                    .frame(width: 44, height: 52)
                                    .background(Color.secondary.opacity(0.10))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        TextField(L10n.t("otpEnter"), text: $entered)
                            .keyboardType(.numberPad)
                            .onChange(of: entered) { _, v in
                                entered = String(v.filter(\.isNumber).prefix(4))
                            }
                        Button(L10n.t("otpConfirm")) {
                            if entered == code {
                                verified = true
                                toasts.show(L10n.t("otpSuccess"), icon: "checkmark.seal.fill")
                            } else {
                                toasts.show(L10n.t("otpWrong"), icon: "xmark.circle.fill")
                            }
                        }
                        .disabled(entered.count != 4)
                    }
                }
            }
        }
        .navigationTitle(L10n.t("accountCard"))
    }
}

struct StoragePage: View {
    @EnvironmentObject var toasts: ToastCenter
    @State private var confirmReset = false
    @State private var backupText = ""
    @State private var showShare = false
    var body: some View {
        List {
            Section {
                LabeledContent(L10n.t("internalData"), value: "quran.json")
                Button(L10n.t("clearCache")) {
                    URLCache.shared.removeAllCachedResponses()
                    toasts.show(L10n.t("cacheCleared"), icon: "trash.fill")
                }
            }
            Section(L10n.t("backup")) {
                Button(L10n.t("backup")) {
                    let keys = ["interface", "language", "appearance", "cityName", "method", "madhab",
                                "minuteAdjust", "quranFontSize", "fontFamily", "bookmarks", "homeOrder",
                                "accountName", "ayahBookmarks", "tasbeehTotal", "haptics", "notifOn",
                                "reminder10", "salawatOn", "interface"]
                    var dict: [String: Any] = [:]
                    for k in keys {
                        if let v = UserDefaults.standard.object(forKey: k) { dict[k] = v }
                    }
                    if let data = try? JSONSerialization.data(withJSONObject: dict),
                       let text = String(data: data, encoding: .utf8) {
                        backupText = text
                        UIPasteboard.general.string = text
                        toasts.show(L10n.t("backup"), icon: "doc.on.doc.fill")
                    }
                }
                TextField(L10n.t("pasteBackup"), text: $backupText, axis: .vertical)
                Button(L10n.t("restoreBackup")) {
                    let stringKeys: Set<String> = ["interface", "language", "appearance", "cityName",
                        "method", "madhab", "fontFamily", "bookmarks", "homeOrder", "accountName",
                        "ayahBookmarks"]
                    let intKeys: Set<String> = ["minuteAdjust", "tasbeehTotal"]
                    let doubleKeys: Set<String> = ["quranFontSize"]
                    let boolKeys: Set<String> = ["haptics", "notifOn", "reminder10", "salawatOn"]
                    if let data = backupText.data(using: .utf8),
                       let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       !dict.isEmpty {
                        for (k, v) in dict {
                            if stringKeys.contains(k), let s = v as? String, !s.isEmpty {
                                UserDefaults.standard.set(s, forKey: k)
                            } else if intKeys.contains(k), let n = v as? NSNumber {
                                UserDefaults.standard.set(n.intValue, forKey: k)
                            } else if doubleKeys.contains(k), let n = v as? NSNumber {
                                UserDefaults.standard.set(n.doubleValue, forKey: k)
                            } else if boolKeys.contains(k), let b = v as? Bool {
                                UserDefaults.standard.set(b, forKey: k)
                            }
                        }
                        NotificationScheduler.rescheduleAll()
                        WidgetSync.sync()
                        toasts.show(L10n.t("restored"), icon: "checkmark.seal.fill")
                    } else {
                        toasts.show(L10n.t("invalidBackup"), icon: "xmark.circle.fill")
                    }
                }
                Text(L10n.t("backupPlainNote")).font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Button(L10n.t("resetAppData"), role: .destructive) { confirmReset = true }
            }
        }
        .navigationTitle(L10n.t("storage"))
        .confirmationDialog(L10n.t("resetAppData"), isPresented: $confirmReset) {
            Button(L10n.t("reset"), role: .destructive) {
                if let domain = Bundle.main.bundleIdentifier {
                    UserDefaults.standard.removePersistentDomain(forName: domain)
                }
                toasts.show(L10n.t("doneWord"), icon: "arrow.counterclockwise")
            }
            Button(L10n.t("cancel"), role: .cancel) {}
        }
    }
}

struct AboutPage: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image("SakinaIcon").resizable().scaledToFit()
                    .frame(width: 110, height: 110).clipShape(RoundedRectangle(cornerRadius: 26))
                Text("سكينة").font(.largeTitle.bold())
                Text(L10n.t("aboutTagline")).foregroundStyle(.secondary)
                Text("\(L10n.t("version")) 4.0").font(.subheadline.bold())
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Theme.gold.opacity(0.18)).clipShape(Capsule())
                Text(L10n.t("aboutDesc")).multilineTextAlignment(.center).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach([(L10n.t("surahs114"), "book.fill"), (L10n.t("prayerTimesTitle"), "clock.fill"),
                             (L10n.t("adhkar"), "sparkles"), (L10n.t("tasbeeh"), "circle.grid.cross.fill"),
                             (L10n.t("qiblaWord"), "location.north.fill"), ("رمضان", "moon.stars.fill"),
                             (L10n.t("calendar"), "calendar"), (L10n.t("whiteDays"), "moon.stars.fill"),
                             (L10n.t("nearbyMosques"), "building.columns.fill"),
                             (L10n.t("widgetSection"), "square.grid.2x2.fill"),
                             (L10n.t("interface"), "rectangle.3.group.fill"),
                             (L10n.t("motionSection"), "wand.and.stars"),
                             (L10n.t("quickSearch"), "magnifyingglass")], id: \.0) { title, symbol in
                        HStack(spacing: 12) {
                            GradientIcon(symbol: symbol, colors: [Theme.emerald, Theme.gold], size: 34)
                            Text(title)
                            Spacer()
                        }
                    }
                }
                .padding(16).background(Color.secondary.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                    .font(.headline).foregroundStyle(Theme.gold)
                    .padding(16).frame(maxWidth: .infinity)
                    .background(Color.black.opacity(0.85)).clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .padding(20)
        }
        .navigationTitle(L10n.t("aboutSakina"))
    }
}

/// Unlocked perks, all real on-device data: statistics, bookmarks with
/// last reading, and the user's name used across the app.
struct PerksPage: View {
    let name: String
    var body: some View {
        List {
            if !name.isEmpty {
                Section {
                    Label("\(L10n.t("hello")) \(name)", systemImage: "person.fill")
                        .font(.headline).foregroundStyle(Theme.emerald)
                }
            }
            Section(L10n.t("perkStats")) {
                let adhkar = HomeData.adhkarProgress()
                LabeledContent(L10n.t("statsAdhkar"), value: "\(adhkar.done) / \(adhkar.total)")
                LabeledContent(L10n.t("statsTasbeeh"),
                               value: "\(UserDefaults.standard.integer(forKey: "tasbeehTotal"))")
                LabeledContent(L10n.t("dailyWird"), value: "\(HomeData.wirdPages) / 4")
                LabeledContent(L10n.t("prayersWord"), value: "\(HomeData.prayersPassed()) / 5")
            }
            Section(L10n.t("perkSync")) {
                let marks = (UserDefaults.standard.string(forKey: "bookmarks") ?? "")
                    .split(separator: ",").map(String.init).filter { !$0.isEmpty }
                let ayahMarks = (UserDefaults.standard.string(forKey: "ayahBookmarks") ?? "")
                    .split(separator: ",").map(String.init).filter { !$0.isEmpty }
                LabeledContent(L10n.t("statsBookmarks"), value: "\(marks.count + ayahMarks.count)")
                let last = UserDefaults.standard.integer(forKey: "lastSurah")
                if last > 0 {
                    LabeledContent(L10n.t("continueReading"),
                                   value: "\(L10n.t("surah")) \(last)")
                }
                NavigationLink { StoragePage() } label: {
                    Label(L10n.t("backup"), systemImage: "doc.on.doc.fill")
                }
            }
        }
        .navigationTitle(L10n.t("perksTitle"))
    }
}
