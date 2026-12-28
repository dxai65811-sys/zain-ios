import SwiftUI
import CoreLocation

struct SettingsSectionInfo: Identifiable {
    let id: String
    let title: String
    let icon: String
    let color: Color
    let group: String
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var path: [String] = []
    @State private var search = ""

    private var sections: [SettingsSectionInfo] {
        [
            SettingsSectionInfo(id: "appearance", title: "المظهر", icon: "paintpalette.fill",
                                color: hexColor(0xE8842C), group: "التخصيص"),
            SettingsSectionInfo(id: "motion", title: "الحركة", icon: "wand.and.stars",
                                color: hexColor(0x9B5DE5), group: "التخصيص"),
            SettingsSectionInfo(id: "fonts", title: "الخطوط", icon: "textformat",
                                color: hexColor(0x0B5CAD), group: "التخصيص"),
            SettingsSectionInfo(id: "widgets", title: "الويدجت", icon: "square.grid.2x2.fill",
                                color: hexColor(0xF28C3C), group: "التخصيص"),
            SettingsSectionInfo(id: "location", title: "الموقع والمواقيت", icon: "location.fill",
                                color: hexColor(0x0E8A6D), group: "المواقيت والتنبيهات"),
            SettingsSectionInfo(id: "alarm", title: "منبه الصلاة", icon: "bell.fill",
                                color: hexColor(0xC75146), group: "المواقيت والتنبيهات"),
            SettingsSectionInfo(id: "salawat", title: "الصلاة على النبي ﷺ", icon: "heart.fill",
                                color: hexColor(0xE75480), group: "المواقيت والتنبيهات"),
            SettingsSectionInfo(id: "language", title: "اللغة", icon: "globe",
                                color: hexColor(0x22A8B8), group: "عام"),
            SettingsSectionInfo(id: "about", title: "حول", icon: "info.circle.fill",
                                color: hexColor(0x5B6B7C), group: "عام")
        ]
    }
    private func summary(_ id: String) -> String {
        switch id {
        case "appearance":
            return "\(appearanceName) • \(store.palette.name)"
        case "motion":
            return store.motionOn ? "مفعّلة • \(motionStyleName) • \(motionSpeedName)" : "متوقفة"
        case "fonts":
            return "\(uiFontLabel) • \(Int(store.fontScale * 100))٪"
        case "widgets":
            return "١٤ ويدجت • \(store.widgetStyle == "glass" ? "زجاجي" : "مصمت")"
        case "location":
            return store.cityName
        case "alarm":
            return store.alarmOn ? "مفعّل • قبلها \(store.remindBefore) د" : "متوقف"
        case "salawat":
            return store.salawatOn ? "مفعّلة • هدف \(store.salawatGoal)" : "متوقفة"
        case "language":
            return languageName(store.lang)
        default:
            return "فجر 1.1"
        }
    }
    var appearanceName: String {
        store.appearance == "dark" ? "داكن" : (store.appearance == "light" ? "فاتح" : "حسب الجهاز")
    }
    var motionStyleName: String {
        store.motionStyle == "spring" ? "نابضة" : (store.motionStyle == "calm" ? "هادئة" : "ناعمة")
    }
    var motionSpeedName: String {
        store.motionSpeed == "slow" ? "بطيئة" : (store.motionSpeed == "fast" ? "سريعة" : "طبيعية")
    }
    var uiFontLabel: String {
        store.uiFontName == "rounded" ? "مستدير" : (store.uiFontName == "serif" ? "كلاسيكي" : "النظام")
    }
    func languageName(_ code: String) -> String {
        ["ar": "العربية", "en": "English", "tr": "Türkçe", "fr": "Français"][code] ?? code
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(spacing: 18) {
                    appCard.cardMotion(0)
                    searchField.cardMotion(1)
                    ForEach(Array(groups.enumerated()), id: \.element) { groupIndex, group in
                        let items = sections.filter {
                            $0.group == group
                                && (search.isEmpty || $0.title.contains(search)
                                    || summary($0.id).contains(search))
                        }
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(group).font(store.font(14, .bold))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(items.count) أقسام")
                                        .font(store.font(12)).foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 6)
                                VStack(spacing: 0) {
                                    ForEach(Array(items.enumerated()), id: \.element.id) { index, section in
                                        NavigationLink(value: section.id) {
                                            HStack(spacing: 12) {
                                                Image(systemName: section.icon)
                                                    .font(.system(size: 17, weight: .semibold))
                                                    .foregroundColor(.white)
                                                    .frame(width: 38, height: 38)
                                                    .background(RoundedRectangle(cornerRadius: 11)
                                                        .fill(section.color))
                                                Text(section.title)
                                                    .font(store.font(16)).foregroundColor(.primary)
                                                Spacer()
                                                Text(summary(section.id))
                                                    .font(store.font(13)).foregroundColor(.secondary)
                                                    .lineLimit(1)
                                                Image(systemName: "chevron.left")
                                                    .font(.system(size: 13)).foregroundColor(.secondary)
                                            }
                                            .padding(.horizontal, 14).padding(.vertical, 11)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(PressStyle())
                                        if index < items.count - 1 {
                                            Divider().padding(.leading, 64)
                                        }
                                    }
                                }
                                .fajrCard(store)
                            }
                            .cardMotion(groupIndex + 2)
                        }
                    }
                    if !search.isEmpty && sections.allSatisfy({
                        !$0.title.contains(search) && !summary($0.id).contains(search)
                    }) {
                        Text("لا توجد نتائج مطابقة")
                            .font(store.font(15)).foregroundColor(.secondary)
                            .padding(.top, 30)
                    }
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(store.font(12)).foregroundColor(.secondary)
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 104)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(store.t("settings"))
            .navigationDestination(for: String.self) { id in
                SettingsPage(id: id).hideFajrBar()
            }
            .onChange(of: store.openSettingsPage) { page in
                if let page = page {
                    path = [page]
                    store.openSettingsPage = nil
                }
            }
        }
    }
    private var groups: [String] { ["التخصيص", "المواقيت والتنبيهات", "عام"] }

    private var appCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(LinearGradient(colors: [hexColor(0x101840), hexColor(0xF28C3C)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 72, height: 72)
                    Image(systemName: "sunrise.fill")
                        .font(.system(size: 34)).foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("فجر").font(store.font(26, .bold))
                    Text("مواقيت • مصحف • أذكار").font(store.font(14)).foregroundColor(.secondary)
                    Text("الإصدار 1.1").font(store.font(12)).foregroundColor(.secondary)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                statusChip(icon: "paintpalette.fill", text: appearanceName, page: "appearance")
                statusChip(icon: "bell.fill", text: store.alarmOn ? "المنبه مفعّل" : "المنبه متوقف", page: "alarm")
                statusChip(icon: "wand.and.stars", text: store.motionOn ? "الحركة مفعّلة" : "الحركة متوقفة", page: "motion")
                statusChip(icon: "location.fill", text: store.cityName, page: "location")
            }
        }
        .padding(16).fajrCard(store)
    }
    private func statusChip(icon: String, text: String, page: String) -> some View {
        Button { path = [page] } label: {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 12))
                Text(text).font(store.font(12, .semibold)).lineLimit(1)
            }
            .foregroundColor(store.palette.primary)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(Capsule().fill(store.palette.primary.opacity(0.10)))
        }
        .buttonStyle(PressStyle())
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundColor(.secondary)
            TextField("ابحث في الإعدادات…", text: $search)
                .font(store.font(16))
            if !search.isEmpty {
                Button { search = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .fajrCard(store)
    }
}

// MARK: - Settings subpages

struct SettingsPage: View {
    @EnvironmentObject var store: Store
    let id: String
    var body: some View {
        Group {
            switch id {
            case "appearance": AppearancePage()
            case "motion": MotionPage()
            case "fonts": FontsPage()
            case "widgets": WidgetsPage()
            case "location": LocationPage()
            case "alarm": AlarmPage()
            case "salawat": SalawatPage()
            case "language": LanguagePage()
            default: AboutPage()
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }
}

struct PageShell<Content: View>: View {
    @EnvironmentObject var store: Store
    let title: String
    let icon: String
    let color: Color
    let summary: String
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                HStack(spacing: 14) {
                    Image(systemName: icon)
                        .font(.system(size: 26, weight: .semibold)).foregroundColor(.white)
                        .frame(width: 58, height: 58)
                        .background(RoundedRectangle(cornerRadius: 18).fill(color))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(store.font(22, .bold))
                        Text("الحالي: \(summary)").font(store.font(13)).foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(16).fajrCard(store).cardMotion(0)
                content
            }
            .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 104)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ChoiceRow: View {
    @EnvironmentObject var store: Store
    let title: String
    let options: [(String, String)]
    @Binding var selection: String
    var onChange: (() -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(store.font(16, .semibold))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.0) { option in
                        Button {
                            selection = option.0
                            store.haptic()
                            onChange?()
                        } label: {
                            HStack(spacing: 5) {
                                if selection == option.0 {
                                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
                                }
                                Text(option.1).font(store.font(14, .semibold))
                            }
                            .foregroundColor(selection == option.0 ? .white : .primary)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Capsule().fill(selection == option.0
                                                       ? store.palette.primary
                                                       : Color(uiColor: .tertiarySystemGroupedBackground)))
                        }
                        .buttonStyle(PressStyle())
                    }
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).fajrCard(store)
    }
}

struct ToggleRow: View {
    @EnvironmentObject var store: Store
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var onChange: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(store.font(16))
                if !subtitle.isEmpty {
                    Text(subtitle).font(store.font(13)).foregroundColor(.secondary)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(store.palette.accent)
                .onChange(of: isOn) { _ in store.haptic(); onChange?() }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .fajrCard(store)
    }
}

struct SliderRow: View {
    @EnvironmentObject var store: Store
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(store.font(16, .semibold))
                Spacer()
                Text(format(value)).font(store.font(14)).foregroundColor(.secondary)
            }
            Slider(value: $value, in: range, step: step)
                .tint(store.palette.accent)
        }
        .padding(16).fajrCard(store)
    }
}

struct AppearancePage: View {
    @EnvironmentObject var store: Store
    var body: some View {
        PageShell(title: "المظهر", icon: "paintpalette.fill", color: hexColor(0xE8842C),
                  summary: "\(store.appearance == "dark" ? "داكن" : store.appearance == "light" ? "فاتح" : "حسب الجهاز") • \(store.palette.name)") {
            ChoiceRow(title: "شكل البار",
                      options: [("fajr", "فجر الزجاجي"), ("google", "جوجل")],
                      selection: $store.barStyle).cardMotion(1)
            ChoiceRow(title: "وضع المظهر",
                      options: [("system", "حسب الجهاز"), ("light", "فاتح"), ("dark", "داكن")],
                      selection: $store.appearance).cardMotion(1)
            VStack(alignment: .leading, spacing: 12) {
                Text("لون التطبيق").font(store.font(16, .semibold))
                ForEach(FajrPalette.all) { palette in
                    Button { store.paletteID = palette.id; store.haptic() } label: {
                        HStack(spacing: 12) {
                            Circle().fill(LinearGradient(colors: [palette.primary, palette.accent],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 36, height: 36)
                            Text(palette.name).font(store.font(16)).foregroundColor(.primary)
                            Spacer()
                            if store.paletteID == palette.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(store.palette.accent)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    if palette.id < FajrPalette.all.count - 1 { Divider().padding(.leading, 48) }
                }
            }
            .padding(16).fajrCard(store).cardMotion(2)
            SliderRow(title: "استدارة البطاقات", value: $store.cardRadius,
                      range: 8...32, step: 2) { "\(Int($0))" }.cardMotion(3)
            VStack(alignment: .leading, spacing: 10) {
                Text("معاينة حيّة").font(store.font(16, .semibold))
                HStack(spacing: 12) {
                    Image(systemName: "sunrise.fill").foregroundColor(.white)
                        .frame(width: 46, height: 46)
                        .background(RoundedRectangle(cornerRadius: 14).fill(store.palette.accent))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("صلاة الفجر").font(store.font(17, .bold))
                        Text(store.cityName).font(store.font(13)).foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(store.timeString(store.times().time(for: .fajr)))
                        .font(store.font(17, .bold))
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                    .fill(Color(uiColor: .tertiarySystemGroupedBackground)))
            }
            .padding(16).fajrCard(store).cardMotion(4)
        }
    }
}

struct MotionPage: View {
    @EnvironmentObject var store: Store
    @State private var demoKey = 0
    var body: some View {
        PageShell(title: "الحركة", icon: "wand.and.stars", color: hexColor(0x9B5DE5),
                  summary: store.motionOn ? "مفعّلة" : "متوقفة") {
            VStack(alignment: .leading, spacing: 12) {
                Text("معاينة الحركة").font(store.font(16, .semibold))
                HStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { i in
                        VStack(spacing: 6) {
                            Image(systemName: ["sunrise.fill", "book.fill", "heart.fill"][i])
                                .foregroundColor(.white)
                                .frame(width: 46, height: 46)
                                .background(RoundedRectangle(cornerRadius: 14)
                                    .fill([hexColor(0xE8842C), hexColor(0x0E8A6D), hexColor(0xE75480)][i]))
                            Text(["الفجر", "المصحف", "الصلاة"][i]).font(store.font(12, .semibold))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 16)
                            .fill(Color(uiColor: .tertiarySystemGroupedBackground)))
                        .cardMotion(i)
                    }
                }
                .id(demoKey)
                Button("تجربة الحركة الآن") { demoKey += 1; store.haptic() }
                    .font(store.font(15, .bold)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Capsule().fill(store.palette.primary))
                    .buttonStyle(PressStyle())
            }
            .padding(16).fajrCard(store).cardMotion(1)
            ToggleRow(title: "الحركة", subtitle: "المفتاح الرئيسي لكل الحركات",
                      isOn: $store.motionOn).cardMotion(2)
            ChoiceRow(title: "نمط الحركة",
                      options: [("soft", "ناعمة"), ("spring", "نابضة"), ("calm", "هادئة")],
                      selection: $store.motionStyle).cardMotion(3)
            ChoiceRow(title: "سرعة الحركة",
                      options: [("slow", "بطيئة"), ("normal", "طبيعية"), ("fast", "سريعة")],
                      selection: $store.motionSpeed).cardMotion(4)
            ChoiceRow(title: "قوة الحركة",
                      options: [("light", "خفيفة"), ("medium", "متوسطة"), ("strong", "قوية")],
                      selection: $store.motionStrength).cardMotion(5)
            ToggleRow(title: "حركة البطاقات والكروت", subtitle: "دخول متتابع عند الفتح والتمرير",
                      isOn: $store.mCards).cardMotion(6)
            ChoiceRow(title: "أسلوب دخول البطاقات",
                      options: [("rise", "صعود"), ("zoom", "تكبير"), ("flip", "قلب خفيف"), ("fade", "تلاشي")],
                      selection: $store.cardStyle).cardMotion(7)
            ToggleRow(title: "الظهور عند التمرير", subtitle: "البطاقات تظهر كلما وصلت إليها",
                      isOn: $store.mScrollReveal).cardMotion(8)
            ToggleRow(title: "حركة الانتقال بين الصفحات", subtitle: "تبديل الأقسام من الشريط السفلي",
                      isOn: $store.mPage).cardMotion(9)
            ToggleRow(title: "حركة الضغط", subtitle: "تصغير خفيف عند لمس البطاقات والأزرار",
                      isOn: $store.mPress).cardMotion(10)
            ToggleRow(title: "الأرقام المتدحرجة", subtitle: "العدّادات تتحرك عند تغيرها",
                      isOn: $store.mNumbers).cardMotion(11)
            ToggleRow(title: "حركة الشريط والأيقونات", subtitle: "اهتزاز لمسي عند تبديل القسم",
                      isOn: $store.mBar).cardMotion(12)
            ToggleRow(title: "حركة اللوحات والإشعارات", subtitle: "ظهور التنبيهات داخل التطبيق",
                      isOn: $store.mPanels).cardMotion(13)
            ToggleRow(title: "الاهتزاز اللمسي", subtitle: "عند الضغط والعدّ والإتمام",
                      isOn: $store.hapticsOn).cardMotion(14)
            ChoiceRow(title: "قوة الاهتزاز",
                      options: [("light", "خفيفة"), ("medium", "متوسطة"), ("strong", "قوية")],
                      selection: $store.hapticStrength).cardMotion(15)
            ToggleRow(title: "احترام تقليل الحركة في الجهاز",
                      subtitle: "إيقاف الحركة إذا فعّلته من إعدادات آيفون",
                      isOn: $store.respectReduce).cardMotion(16)
        }
    }
}

struct FontsPage: View {
    @EnvironmentObject var store: Store
    var body: some View {
        PageShell(title: "الخطوط", icon: "textformat", color: hexColor(0x0B5CAD),
                  summary: "\(Int(store.fontScale * 100))٪") {
            ChoiceRow(title: "خط الواجهة",
                      options: [("system", "خط النظام"), ("rounded", "مستدير"), ("serif", "كلاسيكي")],
                      selection: $store.uiFontName).cardMotion(1)
            ChoiceRow(title: "خط الآيات والأذكار",
                      options: [("serif", "مصحفي"), ("system", "النظام"), ("rounded", "مستدير")],
                      selection: $store.ayahFontName).cardMotion(2)
            SliderRow(title: "حجم خط الواجهة", value: $store.fontScale,
                      range: 0.85...1.3, step: 0.05) { "\(Int($0 * 100))٪" }.cardMotion(3)
            SliderRow(title: "حجم خط الآيات", value: $store.ayahScale,
                      range: 0.85...1.4, step: 0.05) { "\(Int($0 * 100))٪" }.cardMotion(4)
            SliderRow(title: "تباعد الأسطر", value: $store.lineSpacing,
                      range: 2...18, step: 1) { "\(Int($0))" }.cardMotion(5)
            VStack(alignment: .leading, spacing: 10) {
                Text("معاينة حيّة").font(store.font(16, .semibold))
                Text("﴿وَقُرْآنَ الْفَجْرِ ۖ إِنَّ قُرْآنَ الْفَجْرِ كَانَ مَشْهُودًا﴾")
                    .font(store.ayahFont(24)).lineSpacing(CGFloat(store.lineSpacing))
                Text("هذا نص تجريبي لخط الواجهة في تطبيق فجر")
                    .font(store.font(16)).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(6)
        }
    }
}

final class GPSManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D? = nil
    @Published var denied = false
    private let manager = CLLocationManager()
    override init() { super.init(); manager.delegate = self }
    func request() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        manager.requestLocation()
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        coordinate = locations.first?.coordinate
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        denied = true
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else if manager.authorizationStatus == .denied {
            denied = true
        }
    }
}

struct LocationPage: View {
    @EnvironmentObject var store: Store
    @StateObject private var gps = GPSManager()
    var body: some View {
        PageShell(title: "الموقع والمواقيت", icon: "location.fill", color: hexColor(0x0E8A6D),
                  summary: store.cityName) {
            VStack(alignment: .leading, spacing: 10) {
                Text("المدينة").font(store.font(16, .semibold))
                ForEach(CityPreset.all) { city in
                    Button {
                        store.cityName = city.name
                        store.latitude = city.latitude
                        store.longitude = city.longitude
                        store.haptic()
                        Notifications.reschedule(store: store)
                    } label: {
                        HStack {
                            Text(city.name).font(store.font(16)).foregroundColor(.primary)
                            Spacer()
                            if store.cityName == city.name {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(store.palette.accent)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    if city.id != CityPreset.all.last?.id { Divider() }
                }
                Button {
                    gps.request()
                } label: {
                    Label("استخدام موقعي الحالي (GPS)", systemImage: "location.fill")
                        .font(store.font(15, .bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Capsule().fill(store.palette.primary))
                }
                .buttonStyle(PressStyle())
                if gps.denied {
                    Text("لم نتمكن من الحصول على الموقع، تأكد من السماح لفجر بالموقع")
                        .font(store.font(13)).foregroundColor(.orange)
                }
            }
            .padding(16).fajrCard(store).cardMotion(1)
            .onChange(of: gps.coordinate?.latitude) { _ in
                if let c = gps.coordinate {
                    store.cityName = "موقعي الحالي"
                    store.latitude = c.latitude
                    store.longitude = c.longitude
                    store.showToast("تم تحديث موقعك الحالي")
                    Notifications.reschedule(store: store)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("طريقة الحساب").font(store.font(16, .semibold))
                ForEach(CalculationMethod.allCases) { method in
                    Button {
                        store.methodRaw = method.rawValue
                        store.haptic()
                        Notifications.reschedule(store: store)
                    } label: {
                        HStack {
                            Text(method.name).font(store.font(15)).foregroundColor(.primary)
                            Spacer()
                            if store.methodRaw == method.rawValue {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(store.palette.accent)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    if method.id != CalculationMethod.allCases.last?.id { Divider() }
                }
            }
            .padding(16).fajrCard(store).cardMotion(2)
            ChoiceRow(title: "مذهب العصر",
                      options: AsrMadhab.allCases.map { ($0.rawValue, $0.name) },
                      selection: $store.madhabRaw,
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(3)
            ToggleRow(title: "نظام ٢٤ ساعة", subtitle: "بدل صباحًا ومساءً",
                      isOn: $store.hour24).cardMotion(4)
            ToggleRow(title: "إظهار الشروق", subtitle: "في قائمة مواقيت اليوم",
                      isOn: $store.showSunrise).cardMotion(5)
            VStack(alignment: .leading, spacing: 12) {
                Text("تعديل يدوي بالدقائق").font(store.font(16, .semibold))
                ForEach(Prayer.allCases.filter { $0.isPrayer }, id: \.self) { prayer in
                    HStack {
                        Text(store.t(prayer.rawValue)).font(store.font(15))
                        Spacer()
                        Stepper(value: Binding(
                            get: { store.adjustment(for: prayer) },
                            set: { store.setAdjustment($0, for: prayer) }
                        ), in: -30...30) {
                            Text("\(store.adjustment(for: prayer)) د")
                                .font(store.font(14)).foregroundColor(.secondary)
                        }
                        .fixedSize()
                    }
                }
            }
            .padding(16).fajrCard(store).cardMotion(6)
            VStack(alignment: .leading, spacing: 8) {
                Label("القبلة من \(store.cityName): \(Int(store.calculator.qiblaBearing.rounded()))°",
                      systemImage: "location.north.fill")
                    .font(store.font(15, .semibold))
                Text("تتحدث القبلة والمواقيت فورًا عند تغيير المدينة")
                    .font(store.font(13)).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(7)
        }
    }
}

struct AlarmPage: View {
    @EnvironmentObject var store: Store
    var body: some View {
        PageShell(title: "منبه الصلاة", icon: "bell.fill", color: hexColor(0xC75146),
                  summary: store.alarmOn ? "مفعّل" : "متوقف") {
            ToggleRow(title: "تنبيهات الصلاة", subtitle: "تنبيه عند دخول كل صلاة",
                      isOn: $store.alarmOn,
                      onChange: { Notifications.requestAndReschedule(store: store) }).cardMotion(1)
            ChoiceRow(title: "صوت الأذان",
                      options: [("makkah", "مكة"), ("madinah", "المدينة"),
                                ("egypt", "مصر"), ("default", "صوت النظام")],
                      selection: $store.adhanSound).cardMotion(2)
            Text("ملحوظة: التنبيه يعمل بصوت النظام حاليًا حتى تُضمّن ملفات أذان حقيقية في نسخة قادمة، واختيارك محفوظ.")
                .font(store.font(13)).foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardMotion(3)
            Button {
                Notifications.requestAndReschedule(store: store)
                Notifications.test()
                store.showToast("سيصلك تنبيه تجريبي بعد ٣ ثوانٍ")
            } label: {
                Label("تجربة التنبيه الآن", systemImage: "bell.badge.fill")
                    .font(store.font(15, .bold)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Capsule().fill(store.palette.primary))
            }
            .buttonStyle(PressStyle()).cardMotion(4)
            ChoiceRow(title: "تذكير قبل الصلاة",
                      options: [("0", "بدون"), ("5", "٥ دقائق"), ("10", "١٠ دقائق"),
                                ("15", "١٥ دقيقة"), ("30", "٣٠ دقيقة")],
                      selection: Binding(get: { String(store.remindBefore) },
                                         set: { store.remindBefore = Int($0) ?? 10 }),
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(5)
            ToggleRow(title: "تنبيه الإقامة", subtitle: "بعد دخول الوقت بمدة تختارها",
                      isOn: $store.iqamaOn,
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(6)
            ChoiceRow(title: "الإقامة بعد",
                      options: [("10", "١٠ دقائق"), ("15", "١٥ دقيقة"),
                                ("20", "٢٠ دقيقة"), ("30", "٣٠ دقيقة")],
                      selection: Binding(get: { String(store.iqamaMinutes) },
                                         set: { store.iqamaMinutes = Int($0) ?? 15 }),
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(7)
            ToggleRow(title: "منبه الاستيقاظ للفجر", subtitle: "قبل الفجر بـ٣٠ دقيقة",
                      isOn: $store.fajrWake,
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(8)
            ToggleRow(title: "منبه قيام الليل", subtitle: "قبل الفجر بساعة ونصف",
                      isOn: $store.qiyamAlarm,
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(9)
            VStack(alignment: .leading, spacing: 10) {
                Text("تنبيه كل صلاة").font(store.font(16, .semibold))
                ForEach(Prayer.allCases.filter { $0.isPrayer }, id: \.self) { prayer in
                    HStack {
                        Image(systemName: prayer.systemImage)
                            .foregroundColor(store.palette.accent)
                            .frame(width: 30)
                        Text(store.t(prayer.rawValue)).font(store.font(15))
                        Spacer()
                        Toggle("", isOn: Binding(get: { store.bellOn(prayer) },
                                                 set: { _ in store.toggleBell(prayer) }))
                            .labelsHidden().tint(store.palette.accent)
                    }
                }
            }
            .padding(16).fajrCard(store).cardMotion(10)
        }
    }
}

struct SalawatPage: View {
    @EnvironmentObject var store: Store
    var body: some View {
        PageShell(title: "الصلاة على النبي ﷺ", icon: "heart.fill", color: hexColor(0xE75480),
                  summary: "\(store.salawatToday()) من \(store.salawatGoal)") {
            ToggleRow(title: "تذكير الصلاة على النبي ﷺ", subtitle: "تنبيهات دورية بالنص الذي تختاره",
                      isOn: $store.salawatOn,
                      onChange: { Notifications.requestAndReschedule(store: store) }).cardMotion(1)
            VStack(alignment: .leading, spacing: 10) {
                Text("نص التذكير").font(store.font(16, .semibold))
                TextField("نص الصلاة على النبي ﷺ", text: $store.salawatText, axis: .vertical)
                    .font(store.ayahFont(18))
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14)
                        .fill(Color(uiColor: .tertiarySystemGroupedBackground)))
                    .onSubmit { Notifications.reschedule(store: store) }
            }
            .padding(16).fajrCard(store).cardMotion(2)
            ChoiceRow(title: "تكرار التذكير",
                      options: [("30m", "كل ٣٠ دقيقة"), ("hourly", "كل ساعة"), ("3h", "كل ٣ ساعات")],
                      selection: $store.salawatRepeat,
                      onChange: { Notifications.reschedule(store: store) }).cardMotion(3)
            ChoiceRow(title: "الهدف اليومي",
                      options: [("100", "١٠٠"), ("500", "٥٠٠"), ("1000", "١٠٠٠")],
                      selection: Binding(get: { String(store.salawatGoal) },
                                         set: { store.salawatGoal = Int($0) ?? 100 })).cardMotion(4)
            Button { store.addSalawat() } label: {
                VStack(spacing: 8) {
                    Text(store.salawatText).font(store.ayahFont(20)).foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    Text("\(store.salawatToday()) من \(store.salawatGoal)")
                        .font(store.font(30, .bold)).foregroundColor(.white)
                        .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
                    ProgressView(value: Double(min(store.salawatToday(), store.salawatGoal)),
                                 total: Double(max(store.salawatGoal, 1)))
                        .tint(.white)
                    Text("اضغط للعدّ").font(store.font(13)).foregroundColor(.white.opacity(0.9))
                }
                .padding(20).frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                    .fill(LinearGradient(colors: [hexColor(0x8E2450), hexColor(0xE75480)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)))
            }
            .buttonStyle(PressStyle()).cardMotion(5)
        }
    }
}

struct LanguagePage: View {
    @EnvironmentObject var store: Store
    var body: some View {
        PageShell(title: "اللغة", icon: "globe", color: hexColor(0x22A8B8),
                  summary: ["ar": "العربية", "en": "English", "tr": "Türkçe",
                            "fr": "Français"][store.lang] ?? store.lang) {
            ChoiceRow(title: "لغة التطبيق",
                      options: [("ar", "العربية"), ("en", "English"),
                                ("tr", "Türkçe"), ("fr", "Français")],
                      selection: $store.lang).cardMotion(1)
            Text("تتغير أسماء الأقسام والمواقيت فورًا، وتبقى الآيات والأذكار بالعربية كما هي. بقية النصوص تُترجم تدريجيًا في التحديثات.")
                .font(store.font(13)).foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading).cardMotion(2)
            ToggleRow(title: "الأرقام العربية ١٢٣", subtitle: "في المواقيت والعدّادات",
                      isOn: $store.arabicNumerals).cardMotion(3)
            ChoiceRow(title: "صيغة التاريخ",
                      options: [("hijriGregorian", "هجري وميلادي"),
                                ("hijri", "هجري"), ("gregorian", "ميلادي")],
                      selection: $store.dateFormat).cardMotion(4)
            ChoiceRow(title: "لغة التنبيهات",
                      options: [("ar", "العربية"), ("en", "English"),
                                ("tr", "Türkçe"), ("fr", "Français")],
                      selection: $store.notifLang).cardMotion(5)
            VStack(alignment: .leading, spacing: 8) {
                Text("معاينة").font(store.font(16, .semibold))
                Text("\(store.t("nextPrayer")): \(store.t("fajr")) • \(store.timeString(store.times().time(for: .fajr)))")
                    .font(store.font(16))
                Text(hijriString(Date(), timeZone: store.city.timeZone))
                    .font(store.font(14)).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(6)
        }
    }
}

struct AboutPage: View {
    @EnvironmentObject var store: Store
    @State private var showReset = false
    var body: some View {
        PageShell(title: "حول", icon: "info.circle.fill", color: hexColor(0x5B6B7C),
                  summary: "فجر 1.1") {
            VStack(alignment: .leading, spacing: 12) {
                Text("عن فجر").font(store.font(18, .bold))
                Text("تطبيق مواقيت ومصحف وأذكار بهوية شروق هادئة: مواقيت محسوبة فلكيًا على جهازك، مصحف كامل ١١٤ سورة، أذكار بعدّادات، قبلة حقيقية، ومنبهات صلاة.")
                    .font(store.font(15)).foregroundColor(.secondary)
                Divider()
                infoRow("الإصدار", "1.1 (2)")
                infoRow("المدينة الحالية", store.cityName)
                infoRow("طريقة الحساب", store.method.name)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(1)
            VStack(alignment: .leading, spacing: 10) {
                Text("بُني بأنماط").font(store.font(16, .semibold))
                Text("Apple HIG • shadcn/ui • Material 3 Expressive • Lucide • GSAP motion patterns — مُعاد تنفيذها أصليًا في SwiftUI")
                    .font(store.font(13)).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(2)
            Button {
                withAnimation { store.showIntro = true }
            } label: {
                Label("إعادة تشغيل الانترو", systemImage: "sunrise.fill")
                    .font(store.font(15, .bold)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Capsule().fill(store.palette.primary))
            }
            .buttonStyle(PressStyle()).cardMotion(3)
            VStack(alignment: .leading, spacing: 10) {
                Text("الخصوصية").font(store.font(16, .semibold))
                Text("كل بياناتك على جهازك: المواقيت تُحسب محليًا، والموقع يُستخدم فقط لحساب المواقيت والقبلة ولا يُرسل لأي خادم.")
                    .font(store.font(14)).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(4)
            Button(role: .destructive) { showReset = true } label: {
                Label("إعادة تعيين الإعدادات", systemImage: "arrow.counterclockwise")
                    .font(store.font(15, .bold))
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Capsule().fill(Color.red.opacity(0.12)))
            }
            .buttonStyle(PressStyle()).cardMotion(5)
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .font(store.font(13, .semibold)).foregroundColor(.secondary)
                .frame(maxWidth: .infinity)
                .cardMotion(6)
        }
        .confirmationDialog("إعادة تعيين كل الإعدادات؟", isPresented: $showReset,
                            titleVisibility: .visible) {
            Button("إعادة تعيين", role: .destructive) { resetSettings() }
            Button("إلغاء", role: .cancel) {}
        }
    }
    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(store.font(15)).foregroundColor(.secondary)
            Spacer()
            Text(value).font(store.font(15, .semibold))
        }
    }
    private func resetSettings() {
        store.appearance = "system"; store.paletteID = 0; store.cardRadius = 20
        store.uiFontName = "system"; store.ayahFontName = "serif"
        store.fontScale = 1; store.ayahScale = 1; store.lineSpacing = 8
        store.motionOn = true; store.motionStyle = "soft"; store.motionSpeed = "normal"
        store.motionStrength = "medium"; store.mPage = true; store.mCards = true
        store.cardStyle = "rise"; store.mScrollReveal = true; store.mPress = true
        store.mNumbers = true; store.mBar = true; store.mPanels = true
        store.hapticsOn = true; store.hapticStrength = "medium"; store.respectReduce = true
        store.cityName = "القاهرة"; store.latitude = 30.0444; store.longitude = 31.2357
        store.methodRaw = "egyptian"; store.madhabRaw = "standard"
        store.hour24 = false; store.showSunrise = true; store.adjustmentsRaw = ""
        store.alarmOn = true; store.adhanSound = "makkah"; store.remindBefore = 10
        store.iqamaOn = false; store.iqamaMinutes = 15
        store.fajrWake = false; store.qiyamAlarm = false; store.bellOffRaw = ""
        store.salawatOn = true; store.salawatGoal = 100; store.salawatRepeat = "hourly"
        store.widgetShowCountdown = true; store.widgetShowHijri = true
        store.widgetStyle = "solid"; store.widgetLiveActivity = false
        FajrLiveActivity.stop()
        store.lang = "ar"; store.arabicNumerals = false
        store.dateFormat = "hijriGregorian"; store.notifLang = "ar"
        Notifications.reschedule(store: store)
        store.showToast("أُعيد تعيين الإعدادات")
    }
}


struct WidgetsPage: View {
    @EnvironmentObject var store: Store
    private let catalog: [(String, String, String)] = [
        ("مواقيت اليوم", "clock.fill", "صغير • متوسط • كبير • قفل"),
        ("الصلاة القادمة", "sunrise.fill", "عدّاد حي • دائري • جزيرة ديناميكية"),
        ("نور اليوم", "sparkles", "ملخص صلاة وذكر وورد"),
        ("آية اليوم", "book.fill", "آية تتجدد كل يوم"),
        ("دعاء اليوم", "hands.sparkles.fill", "دعاء يتجدد كل يوم"),
        ("السبحة", "circle.dotted", "سبّح من الشاشة الرئيسية"),
        ("القبلة", "location.north.line.fill", "اتجاه القبلة بالدرجات"),
        ("الأذكار", "sun.max.fill", "تقدم أذكارك اليوم"),
        ("الورد", "bookmark.fill", "أكمل القراءة من موضعك"),
        ("التاريخ الهجري", "moon.stars.fill", "هجري اليوم وعدّاد رمضان"),
        ("الصلاة على النبي ﷺ", "heart.fill", "عدّاد وهدف يومي تفاعلي"),
        ("متابعة الصلوات", "checkmark.circle.fill", "سجّل صلواتك الخمس"),
        ("مسار الشمس", "sun.max.fill", "بين الشروق والمغرب"),
        ("رمضان", "moon.fill", "عدّاد وإمساك وإفطار")
    ]
    var body: some View {
        PageShell(title: "الويدجت", icon: "square.grid.2x2.fill",
                  color: hexColor(0xF28C3C),
                  summary: "١٤ ويدجت • \(store.cityName)") {
            VStack(alignment: .leading, spacing: 10) {
                Text("معاينة الويدجتات").font(store.font(16, .semibold))
                Text("معاينات خفيفة للشكل فقط؛ الويدجت الحقيقي يظهر في معرض ويدجت الجهاز بعد التثبيت والتوقيع.")
                    .font(store.font(13)).foregroundColor(.secondary)
                LazyVStack(spacing: 10) {
                    ForEach(Array(catalog.enumerated()), id: \.offset) { _, item in
                        HStack(spacing: 12) {
                            Image(systemName: item.1)
                                .font(.system(size: 18)).foregroundColor(.white)
                                .frame(width: 46, height: 46)
                                .background(RoundedRectangle(cornerRadius: 14)
                                    .fill(LinearGradient(
                                        colors: [hexColor(0x101840), hexColor(0xF28C3C)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.0).font(store.font(15, .semibold))
                                Text(item.2).font(store.font(12)).foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 16)
                            .fill(Color(uiColor: .tertiarySystemGroupedBackground)))
                    }
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(1)
            ChoiceRow(title: "مظهر الويدجت",
                      options: [("solid", "مصمت"), ("glass", "زجاجي")],
                      selection: $store.widgetStyle,
                      onChange: { store.syncWidgets() }).cardMotion(2)
            ToggleRow(title: "إظهار العدّاد", subtitle: "الوقت الباقي على الصلاة القادمة",
                      isOn: $store.widgetShowCountdown,
                      onChange: { store.syncWidgets() }).cardMotion(3)
            ToggleRow(title: "إظهار التاريخ الهجري", subtitle: "أسفل الويدجتات الكبيرة",
                      isOn: $store.widgetShowHijri,
                      onChange: { store.syncWidgets() }).cardMotion(4)
            ToggleRow(title: "النشاط المباشر", subtitle: "الصلاة القادمة على شاشة القفل والجزيرة الديناميكية",
                      isOn: $store.widgetLiveActivity,
                      onChange: {
                          store.syncWidgets()
                          if store.widgetLiveActivity { FajrLiveActivity.start(store: store) }
                          else { FajrLiveActivity.stop() }
                      }).cardMotion(5)
            VStack(alignment: .leading, spacing: 8) {
                Text("طريقة الإضافة").font(store.font(16, .semibold))
                Text("١. اضغط مطولًا على الشاشة الرئيسية أو شاشة القفل.\n٢. اختر «تعديل» ثم «إضافة ويدجت».\n٣. ابحث عن «فجر» واختر الويدجت والمقاس.\n٤. اضغط مطولًا على الويدجت بعد إضافته لتخصيص المدينة والعدّاد والهجري والمظهر.\n٥. مركز التحكم: عدّل عناصره وأضف «الصلاة على النبي ﷺ» من فجر (iOS 18+).")
                    .font(store.font(14)).foregroundColor(.secondary)
                Text("المدينة الحالية للويدجت: \(store.cityName) — تتغير من «الموقع والمواقيت» أو من تخصيص كل ويدجت.")
                    .font(store.font(13)).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .fajrCard(store).cardMotion(6)
            Button {
                store.syncWidgets()
                store.showToast("تم تحديث بيانات الويدجت")
            } label: {
                Label("تحديث الويدجتات الآن", systemImage: "arrow.clockwise")
                    .font(store.font(15, .bold)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Capsule().fill(store.palette.primary))
            }
            .buttonStyle(PressStyle()).cardMotion(7)
            Text("حدود صريحة: iOS يحدد مواعيد تحديث الويدجت بنفسه، فلا يتجدد كل ثانية إلا العدّاد الحي. ومشاركة بيانات التطبيق مع الويدجت تعتمد على بقاء مجموعة التطبيق (App Group) بعد التوقيع؛ إن أسقطها التوقيع المجاني يعمل الويدجت بمدينة القاهرة وعدّاداته الخاصة بدل أن ينهار.")
                .font(store.font(13)).foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading).cardMotion(8)
        }
    }
}
