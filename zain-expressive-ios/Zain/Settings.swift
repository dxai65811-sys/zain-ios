import SwiftUI
import UIKit

// Zain 4.0 — Settings (white pal.row boards, coloured icons, same system).

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @StateObject private var location = LocationHelper()
    @State private var showCities = false
    @State private var citySearch = ""

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("على ذوقك").zFont(13, .heavy).foregroundColor(pal.muted)
                Text("الإعدادات").zFont(32, .heavy).foregroundColor(pal.ink)
                Text("كل تعديل هنا بيطبّق فورًا وبيتحفظ على جهازك.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blurFade(0)

            SectionTitle(title: "ملفك").blurFade(1)
            profileCard(pal).blurFade(2)
            SectionTitle(title: "المظهر").blurFade(3)
            appearanceCard(pal).blurFade(2)

            SectionTitle(title: "التنبيهات").blurFade(3)
            notificationsCard(pal).blurFade(4)

            SectionTitle(title: "نظام الحركة").blurFade(5)
            motionCard(pal).blurFade(6)

            SectionTitle(title: "المدينة والحساب").blurFade(7)
            locationCard(pal).blurFade(8)

            SectionTitle(title: "ثيمات زين").blurFade(9)
            themesCard(pal).blurFade(10)

            SectionTitle(title: "الخط والاهتزاز").blurFade(11)
            fontCard(pal).blurFade(12)

            SectionTitle(title: "الويدجت").blurFade(13)
            widgetCard(pal).blurFade(14)

            SectionTitle(title: "عن زين").blurFade(15)
            aboutCard(pal).blurFade(16)
        }
    }

    // MARK: - Row helpers
    func iconBadge(_ system: String, _ color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(color)
                .frame(width: 44, height: 44)
            Image(systemName: system).font(.system(size: 19, weight: .bold))
                .foregroundColor(.white)
        }
    }

    func row<Content: View>(_ pal: Palette, icon: String, color: Color,
                            title: String, sub: String,
                            @ViewBuilder trailing: () -> Content) -> some View {
        HStack(spacing: 12) {
            iconBadge(icon, color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).zFont(16, .bold).foregroundColor(pal.ink)
                Text(sub).zFont(12.5, .semibold).foregroundColor(pal.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.vertical, 6)
    }

    func card<Content: View>(_ pal: Palette,
                             @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(pal.row))
    }

    func segmented(_ pal: Palette, options: [(String, String)],
                   selection: String, onPick: @escaping (String) -> Void) -> some View {
        HStack(spacing: 6) {
            ForEach(options, id: \.0) { opt in
                let selected = selection == opt.0
                Button {
                    store.haptic()
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        onPick(opt.0)
                    }
                } label: {
                    Text(opt.1).zFont(15, .heavy)
                        .foregroundColor(selected ? .black : pal.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Capsule().fill(selected ? store.accent : pal.bg))
                }
                .buttonStyle(Pressable())
            }
        }
    }

    func menuLabel(_ pal: Palette, _ value: String) -> some View {
        HStack(spacing: 5) {
            Text(value).zFont(14, .heavy).foregroundColor(pal.ink)
                .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 12, weight: .bold)).foregroundColor(pal.muted)
        }
        .padding(.horizontal, 13).padding(.vertical, 9)
        .background(Capsule().fill(pal.bg))
    }

    func profileCard(_ pal: Palette) -> some View {
        card(pal) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(store.accent).frame(width: 52, height: 52)
                    Text(String(store.profileName.prefix(1)))
                        .zFont(24, .heavy).foregroundColor(.black)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("اسمك في زين").zFont(13, .bold).foregroundColor(pal.muted)
                    TextField("الاسم", text: $store.profileName)
                        .zFont(18, .heavy).foregroundColor(pal.ink)
                        .submitLabel(.done)
                }
            }
        }
    }

    // MARK: - Appearance
    func appearanceCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "circle.lefthalf.filled", color: hexColor(0x7C6CF0),
                title: "مظهر التطبيق", sub: "يتبع الجهاز أو يثبت على وضع واحد") {
                EmptyView()
            }
            segmented(pal,
                      options: [("system", "النظام"), ("light", "فاتح"), ("dark", "غامق")],
                      selection: store.appearance) { store.appearance = $0 }
        }
    }

    // MARK: - Notifications
    func notificationsCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "bell.fill", color: hexColor(0x93C5FD),
                title: "تنبيه الأذان", sub: "إشعار عند كل صلاة وتذكير قبلها") {
                Toggle("", isOn: Binding(
                    get: { store.notifPrayer && store.notifAuthorized != false },
                    set: { on in
                        if on {
                            Notifications.requestAndReschedule(store: store) { granted in
                                store.notifPrayer = granted
                                if granted {
                                    Notifications.reschedule(store: store)
                                } else {
                                    store.showToast("إذن الإشعارات مقفول — فعّله من إعدادات الجهاز")
                                }
                            }
                        } else {
                            store.notifPrayer = false
                            Notifications.reschedule(store: store)
                        }
                    }))
                    .labelsHidden().tint(store.accent)
            }
            Divider().overlay(pal.line)
            row(pal, icon: "book.fill", color: hexColor(0x2FD08C),
                title: "تذكير الأذكار", sub: "بعد الفجر والمغرب بعشرين دقيقة") {
                Toggle("", isOn: Binding(
                    get: { store.notifAdhkar && store.notifAuthorized != false },
                    set: { on in
                        if on {
                            Notifications.requestAndReschedule(store: store) { granted in
                                store.notifAdhkar = granted
                                if granted {
                                    Notifications.reschedule(store: store)
                                } else {
                                    store.showToast("إذن الإشعارات مقفول — فعّله من إعدادات الجهاز")
                                }
                            }
                        } else {
                            store.notifAdhkar = false
                            Notifications.reschedule(store: store)
                        }
                    }))
                    .labelsHidden().tint(store.accent)
            }
            if store.notifAuthorized == false {
                Text("إذن الإشعارات مقفول من إعدادات الجهاز، فالتنبيهات مش هتوصل لحد ما تفعّله.")
                    .zFont(13, .semibold).foregroundColor(hexColor(0xFF8A3D))
                    .fixedSize(horizontal: false, vertical: true)
                Button("فتح إعدادات الجهاز") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .zFont(14, .heavy).foregroundColor(.black)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Capsule().fill(store.accent))
                .buttonStyle(Pressable())
            }
            Divider().overlay(pal.line)
            row(pal, icon: "clock.badge.exclamationmark", color: hexColor(0x6EC3F5),
                title: "التذكير قبل الصلاة", sub: "قبل الأذان بكام دقيقة") {
                Menu {
                    ForEach([0, 5, 10, 15, 30], id: \.self) { minutes in
                        Button(minutes == 0 ? "بدون تذكير" : "\(minutes) دقيقة") {
                            store.remindBefore = minutes
                            Notifications.refreshAndSchedule(store: store)
                        }
                    }
                } label: {
                    menuLabel(pal, store.remindBefore == 0 ? "بدون" : "\(store.remindBefore) دقيقة")
                }
            }
            Divider().overlay(pal.line)
            row(pal, icon: "speaker.wave.2.fill", color: hexColor(0xFF8A3D),
                title: "صوت التنبيه", sub: "صوت النظام أو بدون صوت — مش أذان مسجل") {
                Menu {
                    Button("صوت النظام") {
                        store.adhanSound = "system"
                        Notifications.refreshAndSchedule(store: store)
                    }
                    Button("بدون صوت") {
                        store.adhanSound = "none"
                        Notifications.refreshAndSchedule(store: store)
                    }
                } label: {
                    menuLabel(pal, store.adhanSound == "none" ? "بدون صوت" : "صوت النظام")
                }
            }
        }
        .onAppear { Notifications.refreshAndSchedule(store: store) }
    }

    // MARK: - Motion
    func motionCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "sparkles", color: hexColor(0x7C6CF0),
                title: "حركة الواجهة", sub: motionExplanation) {
                EmptyView()
            }
            segmented(pal,
                      options: [("full", "كاملة"), ("light", "خفيفة"), ("off", "إيقاف")],
                      selection: store.motionLevel) { store.motionLevel = $0 }
        }
    }

    var motionExplanation: String {
        switch store.motionLevel {
        case "light":
            return "دخول خفيف للبطاقات من غير Blur أو حركات مستمرة."
        case "off":
            return "من غير حركة دخول أو ضغط — ثابت تمامًا."
        default:
            return "دخول البطاقات، حركة الماسكوت، وانفجار نقاط السبحة — التجربة الكاملة."
        }
    }

    // MARK: - City & calculation
    func locationCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "mappin.and.ellipse", color: hexColor(0xFF7BAC),
                title: "المدينة", sub: store.useCurrentLocation
                    ? "موقعك الحالي للمواقيت والقبلة"
                    : "مواقيت الصلاة والقبلة بتتحسب منها") {
                Button { showCities = true } label: {
                    menuLabel(pal, store.cityName)
                }
                .buttonStyle(Pressable())
            }
            Divider().overlay(pal.line)
            row(pal, icon: "function", color: hexColor(0x6EC3F5),
                title: "طريقة الحساب", sub: store.method.name) {
                Menu {
                    ForEach(CalculationMethod.allCases) { method in
                        Button(method.name) {
                            store.methodRaw = method.rawValue
                            store.applySettingsChange()
                        }
                    }
                } label: {
                    menuLabel(pal, "تغيير")
                }
            }
            Text("بعض الطرق فيها تعديل دقائق موثق (تركيا والمغرب ودبي). جدول مسجدك أو جهتك المحلية هو المرجع عند أي اختلاف.")
                .zFont(12.5, .semibold).foregroundColor(pal.muted)
                .fixedSize(horizontal: false, vertical: true)
            Divider().overlay(pal.line)
            row(pal, icon: "sun.min.fill", color: hexColor(0xE9C46A),
                title: "حساب العصر", sub: store.madhab.name) {
                Menu {
                    ForEach(AsrMadhab.allCases) { madhab in
                        Button(madhab.name) {
                            store.madhabRaw = madhab.rawValue
                            store.applySettingsChange()
                        }
                    }
                } label: {
                    menuLabel(pal, "تغيير")
                }
            }
            Divider().overlay(pal.line)
            row(pal, icon: "plusminus.circle.fill", color: hexColor(0x2FD08C),
                title: "تعديل يدوي", sub: "زود أو نقص دقائق من كل الصلوات") {
                Menu {
                    ForEach(Array(-5...5), id: \.self) { minutes in
                        Button(minutes == 0 ? "بدون تعديل" : "\(minutes) دقيقة") {
                            store.minuteAdjustment = minutes
                            store.applySettingsChange()
                        }
                    }
                } label: {
                    menuLabel(pal, store.minuteAdjustment == 0
                              ? "بدون" : "\(store.minuteAdjustment) دقيقة")
                }
            }
        }
        .sheet(isPresented: $showCities) { citySheet(pal) }
        .onChange(of: location.coordinate?.latitude) { _, _ in applyCurrentLocation() }
        .onChange(of: location.coordinate?.longitude) { _, _ in applyCurrentLocation() }
    }

    func applyCurrentLocation() {
        guard store.useCurrentLocation, let coordinate = location.coordinate else { return }
        store.latitude = coordinate.latitude
        store.longitude = coordinate.longitude
        store.cityName = "موقعي الحالي"
        store.applySettingsChange()
    }

    func citySheet(_ pal: Palette) -> some View {
        NavigationStack {
            List {
                Button {
                    store.useCurrentLocation = true
                    location.requestPermission()
                    applyCurrentLocation()
                    showCities = false
                    store.showToast(location.denied
                        ? "إذن الموقع مقفول — فعّله من إعدادات الجهاز"
                        : "موقعك الحالي")
                } label: {
                    Label("موقعي الحالي", systemImage: "location.fill")
                        .zFont(16, .heavy)
                }
                ForEach(CityPreset.all.filter {
                    citySearch.isEmpty || $0.name.localizedStandardContains(citySearch)
                }) { city in
                    Button {
                        store.useCurrentLocation = false
                        store.cityName = city.name
                        store.latitude = city.latitude
                        store.longitude = city.longitude
                        store.applySettingsChange()
                        showCities = false
                        store.showToast("المدينة: \(city.name)")
                    } label: {
                        HStack {
                            Text(city.name).zFont(16, .bold)
                            Spacer()
                            if !store.useCurrentLocation && store.cityName == city.name {
                                Image(systemName: "checkmark").foregroundColor(store.accent)
                            }
                        }
                    }
                    .foregroundColor(pal.ink)
                }
            }
            .searchable(text: $citySearch, prompt: "ابحث عن مدينة")
            .navigationTitle("اختر المدينة")
            .toolbar {
                Button("إغلاق") { showCities = false }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Themes
    func themesCard(_ pal: Palette) -> some View {
        card(pal) {
            HStack(spacing: 10) {
                ForEach(ZainTheme.all) { theme in
                    let selected = store.themeID == theme.id
                    Button {
                        store.haptic()
                        withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.7) : nil) {
                            store.themeID = theme.id
                        }
                        store.syncShared()
                        store.showToast("ثيم \(theme.name) اتطبّق")
                    } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle().fill(theme.accent).frame(width: 46, height: 46)
                                if selected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 18, weight: .heavy))
                                        .foregroundColor(.black)
                                }
                            }
                            .overlay(Circle()
                                .stroke(selected ? pal.ink : pal.line,
                                        lineWidth: selected ? 2.5 : 1)
                                .padding(-3))
                            Text(theme.name).zFont(11, .bold)
                                .foregroundColor(selected ? pal.ink : pal.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(Pressable())
                }
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Font & haptics
    func fontCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "textformat.size", color: hexColor(0x7C6CF0),
                title: "حجم خط الأذكار", sub: "بيكبّر نصوص الأذكار والسبحة") {
                Text("\(Int(store.fontScale * 100))٪")
                    .zFont(16, .heavy).foregroundColor(pal.ink)
            }
            Slider(value: Binding(get: { store.fontScale },
                                  set: { store.fontScale = $0 }),
                   in: 0.85...1.3, step: 0.01)
                .tint(store.accent)
            Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                .font(.system(size: 19 * store.fontScale, weight: .semibold, design: .serif))
                .foregroundColor(pal.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(pal.bg))
            Divider().overlay(pal.line)
            row(pal, icon: "iphone.radiowaves.left.and.right", color: hexColor(0xFF8A3D),
                title: "اهتزاز الضغط", sub: "نبضة خفيفة مع كل ضغطة وعدّة") {
                Toggle("", isOn: Binding(get: { store.mHaptics },
                                          set: { store.mHaptics = $0 }))
                    .labelsHidden().tint(store.accent)
            }
        }
    }

    // MARK: - Widget
    func widgetCard(_ pal: Palette) -> some View {
        let next = store.calculator.nextAndPrevious(at: Date()).next
        return card(pal) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("الصلاة القادمة").zFont(11, .heavy).foregroundColor(store.accent)
                    Text("صلاة \(next.0.name)").zFont(20, .heavy).foregroundColor(.white)
                    Text("\(store.cityName) · \(timeText(next.1, tz: store.city.timeZone))")
                        .zFont(12, .semibold).foregroundColor(.white.opacity(0.6))
                }
                Spacer()
                Mascot(color: store.accent, eyeColor: .black, size: 52)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(pal.card))
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ذكر اليوم").zFont(11, .heavy).foregroundColor(store.accent)
                    Text("سبحان الله وبحمده").zFont(14, .heavy).foregroundColor(pal.ink)
                    Text("بيتبدل كل يوم").zFont(11, .semibold).foregroundColor(pal.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(RoundedRectangle(cornerRadius: 20).fill(pal.bg))
                VStack(alignment: .leading, spacing: 3) {
                    Text("مواقيت اليوم").zFont(11, .heavy).foregroundColor(store.accent)
                    Text(store.cityName).zFont(14, .heavy).foregroundColor(pal.ink)
                    Text("الخمس صلوات").zFont(11, .semibold).foregroundColor(pal.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(RoundedRectangle(cornerRadius: 20).fill(pal.bg))
            }
            Text("اضغط مطولًا على الشاشة الرئيسية ← + ← اختر «زين» ← اختر الحجم ← إضافة. فيه ويدجت صلاة قادمة وذكر يوم ومواقيت، وكمان لشاشة القفل. لو التوقيع شال مجموعة التطبيق، الويدجت هيرجع لمواقيت القاهرة الافتراضية.")
                .zFont(13, .semibold).foregroundColor(pal.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - About
    func aboutCard(_ pal: Palette) -> some View {
        card(pal) {
            HStack(spacing: 14) {
                Mascot(color: store.accent, eyeColor: .black, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text("زين").zFont(20, .heavy).foregroundColor(pal.ink)
                    Text("الإصدار " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")).zFont(13, .semibold).foregroundColor(pal.muted)
                }
                Spacer()
            }
            Divider().overlay(pal.line)
            Text("مواقيت صلاة وأذكار وسبحة وقبلة وتنبيهات — بتتحسب على جهازك من غير إنترنت.")
                .zFont(13, .semibold).foregroundColor(pal.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .zFont(14, .heavy).foregroundColor(pal.ink)
                .frame(maxWidth: .infinity).padding(.top, 4)
        }
    }
}
