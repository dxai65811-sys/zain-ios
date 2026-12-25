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

    var body: some View {
        NavigationStack {
            List {
                Section(L10n.t("accountCard")) {
                    NavigationLink { AccountPage() } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 12) {
                                GradientIcon(symbol: "person.crop.circle.fill", colors: [.gray, .black], size: 34)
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
        }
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
            GradientIcon(symbol: symbol, colors: colors, size: 34)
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
                        .fill(dark ? Color.black : Color(red: 0.97, green: 0.98, blue: 0.97))
                        .frame(height: 150)
                    VStack(spacing: 8) {
                        HStack {
                            Text("سكينة").font(.headline).foregroundStyle(dark ? Theme.gold : .primary)
                            Spacer()
                            Image(systemName: "calendar").foregroundStyle(dark ? Theme.gold : Theme.emerald)
                            Image(systemName: "magnifyingglass").foregroundStyle(dark ? Theme.gold : Theme.emerald)
                        }
                        RoundedRectangle(cornerRadius: 14)
                            .fill(LinearGradient(colors: dark ? [Color.black, Theme.emeraldDeep] : [Theme.emerald, Theme.emeraldDeep],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(height: 56)
                            .overlay(HStack { Text(L10n.t("nextPrayer")).foregroundStyle(.white).font(.subheadline.bold()); Spacer(); TripleCrescent().scaleEffect(0.6) }.padding(.horizontal, 12))
                        HStack(spacing: 8) {
                            ForEach(["book.fill", "sparkles", "clock.fill", "moon.stars.fill"], id: \.self) {
                                GradientIcon(symbol: $0, colors: [Theme.emerald, Theme.gold], size: 34)
                            }
                        }
                    }
                    .padding(14)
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
    @EnvironmentObject var toasts: ToastCenter
    var body: some View {
        List {
            Section {
                Toggle(L10n.t("reduceMotion"), isOn: $reduceAll)
                Text(L10n.t("motionOptionalNote")).font(.caption).foregroundStyle(.secondary)
            }
            Section(L10n.t("motionList")) {
                motionRow(L10n.t("motionToasts"), L10n.t("motionToastsDesc"), $toastsOn) {
                    toasts.show(L10n.t("toastTry"), icon: "wand.and.stars")
                }
                motionRow(L10n.t("motionRolling"), L10n.t("motionRollingDesc"), $rollingOn) { toasts.show(L10n.t("tryIt"), icon: "number") }
                motionRow(L10n.t("motionIcons"), L10n.t("motionIconsDesc"), $iconsOn) { toasts.show(L10n.t("tryIt"), icon: "wand.and.stars") }
                motionRow(L10n.t("motionCarousel"), L10n.t("motionCarouselDesc"), $carouselOn) { toasts.show(L10n.t("todayCards"), icon: "rectangle.stack.fill") }
                motionRow(L10n.t("motionDrag"), L10n.t("motionDragDesc"), $dragOn) { toasts.show(L10n.t("customizeHome"), icon: "arrow.up.arrow.down") }
                motionRow(L10n.t("motionScroll"), L10n.t("motionScrollDesc"), $scrollOn) { toasts.show(L10n.t("tryIt"), icon: "arrow.down.circle.fill") }
                motionRow(L10n.t("motionFloating"), L10n.t("motionFloatingDesc"), $floatingOn) { toasts.show(L10n.t("tryIt"), icon: "bubble.left.fill") }
                motionRow(L10n.t("motionPage"), L10n.t("motionPageDesc"), $pageOn) { toasts.show(L10n.t("tryIt"), icon: "rectangle.portrait.on.rectangle.portrait.fill") }
            }
            .disabled(reduceAll)
        }
        .navigationTitle(L10n.t("motionSection"))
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
                                "minuteAdjust", "quranFontSize", "fontFamily", "bookmarks", "homeOrder"]
                    var dict: [String: String] = [:]
                    for k in keys { dict[k] = "\(UserDefaults.standard.object(forKey: k) ?? "")" }
                    if let data = try? JSONSerialization.data(withJSONObject: dict),
                       let text = String(data: data, encoding: .utf8) {
                        backupText = text
                        UIPasteboard.general.string = text
                        toasts.show(L10n.t("backup"), icon: "doc.on.doc.fill")
                    }
                }
                TextField(L10n.t("pasteBackup"), text: $backupText, axis: .vertical)
                Button(L10n.t("restoreBackup")) {
                    if let data = backupText.data(using: .utf8),
                       let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
                        for (k, v) in dict where !v.isEmpty { UserDefaults.standard.set(v, forKey: k) }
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
                             (L10n.t("adhkar"), "sparkles"), ("رمضان", "moon.stars.fill"),
                             (L10n.t("calendar"), "calendar"), (L10n.t("interface"), "rectangle.3.group.fill"),
                             (L10n.t("motionSection"), "wand.and.stars")], id: \.0) { title, symbol in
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
