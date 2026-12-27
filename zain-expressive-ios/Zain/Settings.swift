import SwiftUI

struct AnimatedIcon: View {
    @EnvironmentObject var store: Store
    let system: String
    let color: Color
    let index: Int
    @State private var animate = false
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 15, style: .continuous).fill(color)
                .frame(width: 46, height: 46)
            Image(systemName: system).font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .rotationEffect(.degrees(animate ? 8 : -8))
                .scaleEffect(animate ? 1.12 : 1)
            if store.mIcons && store.motionOn {
                LinearGradient(colors: [.clear, .white.opacity(0.45), .clear],
                               startPoint: .top, endPoint: .bottom)
                    .frame(width: 18, height: 70)
                    .rotationEffect(.degrees(24))
                    .offset(x: animate ? 34 : -34)
                    .clipped()
            }
        }
        .frame(width: 46, height: 46)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .onAppear {
            guard store.mIcons, store.motionOn else { return }
            withAnimation(.easeInOut(duration: 1.9)
                .repeatForever(autoreverses: true)
                .delay(Double(index % 6) * 0.12)) { animate = true }
        }
        .onDisappear { animate = false }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var showNotifSheet = false
    @StateObject private var location = LocationHelper()

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll(tab: 4) {
            PageHeader(kicker: "على ذوقك", title: store.t("settings"),
                       sub: "كل تعديل هنا بيغيّر التصميم قدامك فورًا.").reveal(0)
            appearanceCard(pal).reveal(1)
            locationCard(pal).reveal(2)
            motionCard(pal).reveal(3)
            languageCard(pal).reveal(4)
            widgetCard(pal).reveal(5)
            VStack(spacing: 4) {
                Text("زين · تصميم ExpressiveUI").zainFont(14, .bold, scale: store.fontScale)
                    .foregroundColor(pal.muted)
                Text(store.t("credit")).zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .reveal(6)
        }
        .sheet(isPresented: $showNotifSheet) { NotificationSheet() }
        .onChange(of: location.coordinate?.latitude) { _, _ in
            guard let c = location.coordinate else { return }
            store.latitude = c.latitude; store.longitude = c.longitude
            store.cityName = "موقعي الحالي"; store.syncShared()
            Notifications.reschedule(store: store)
            store.showToast("تم تحديث موقعك")
        }
    }

    func sectionTitle(_ pal: Palette, _ text: String) -> some View {
        Text(text).zainFont(19, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
    }

    func appearanceCard(_ pal: Palette) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                sectionTitle(pal, store.t("appearance"))
                VStack(alignment: .leading, spacing: 10) {
                    Text("ثيمات Expressive").zainFont(15, .semibold, scale: store.fontScale)
                        .foregroundColor(pal.muted)
                    HStack(spacing: 12) {
                        ForEach(ZainTheme.all) { theme in
                            Button {
                                store.haptic()
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    store.themeID = theme.id
                                }
                                store.showToast("ثيم \(theme.name) اتطبّق على التطبيق كله")
                            } label: {
                                ZStack {
                                    Circle().fill(LinearGradient(
                                        colors: [theme.primary, theme.accent],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 46, height: 46)
                                    if store.themeID == theme.id {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 18, weight: .heavy)).foregroundColor(.white)
                                    }
                                }
                                .overlay(Circle().stroke(store.themeID == theme.id
                                                         ? theme.primary : pal.line,
                                                         lineWidth: store.themeID == theme.id ? 3 : 1)
                                    .padding(-3))
                            }
                            .buttonStyle(Pressable())
                        }
                    }
                }
                Divider().overlay(pal.line)
                HStack(spacing: 12) {
                    AnimatedIcon(system: "moon.fill", color: store.theme.primary, index: 0)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("الوضع الليلي").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text("أو يتبع نظام الجهاز").zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Picker("", selection: $store.appearance) {
                        Text("النظام").tag("system")
                        Text("فاتح").tag("light")
                        Text("داكن").tag("dark")
                    }
                    .pickerStyle(.segmented).frame(width: 190)
                }
                Divider().overlay(pal.line)
                HStack(spacing: 12) {
                    AnimatedIcon(system: "textformat.size", color: store.theme.accent, index: 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("حجم الخط").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text("بيكبر واجهة التطبيق كلها").zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Text(arabicDigits("\(Int(store.fontScale * 100))٪", lang: store.lang))
                        .zainFont(15, .heavy, scale: store.fontScale).foregroundColor(store.theme.primary)
                }
                Slider(value: $store.fontScale, in: 0.85...1.3, step: 0.01).tint(store.theme.primary)
            }
        }
    }

    func row(_ pal: Palette, icon: String, color: Color, index: Int,
             title: String, sub: String) -> some View {
        HStack(spacing: 12) {
            AnimatedIcon(system: icon, color: color, index: index)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                Text(sub).zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
            }
            Spacer()
        }
    }

    func locationCard(_ pal: Palette) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                sectionTitle(pal, "الموقع والمواقيت والتنبيهات")
                HStack(spacing: 12) {
                    AnimatedIcon(system: "mappin.and.ellipse", color: store.theme.primary, index: 2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("الموقع").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text(store.cityName).zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Menu {
                        ForEach(CityPreset.all) { city in
                            Button(city.name) {
                                store.cityName = city.name
                                store.latitude = city.latitude; store.longitude = city.longitude
                                store.syncShared(); Notifications.reschedule(store: store)
                                store.showToast("الموقع: \(city.name)")
                            }
                        }
                        Button("موقعي الحالي (GPS)") { location.requestLocation() }
                    } label: {
                        Text("تغيير").zainFont(14, .bold, scale: store.fontScale)
                            .foregroundColor(store.theme.primary)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Capsule().fill(store.theme.primary.opacity(0.12)))
                    }
                }
                Divider().overlay(pal.line)
                HStack(spacing: 12) {
                    AnimatedIcon(system: "function", color: store.theme.accent, index: 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("طريقة الحساب").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text(store.method.name).zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Menu {
                        ForEach(CalculationMethod.allCases) { method in
                            Button(method.name) {
                                store.methodRaw = method.rawValue; store.syncShared()
                                Notifications.reschedule(store: store)
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.up.chevron.down").foregroundColor(pal.muted)
                    }
                }
                Divider().overlay(pal.line)
                Button { showNotifSheet = true } label: {
                    HStack(spacing: 12) {
                        AnimatedIcon(system: "bell.fill", color: hexColor(0xE9A23B), index: 4)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("تنبيهات الصلاة").zainFont(16, .bold, scale: store.fontScale)
                                .foregroundColor(pal.ink)
                            Text(store.notifPrayer ? "إشعار عند كل أذان" : "مقفولة")
                                .zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.left").foregroundColor(pal.muted)
                    }
                }
                .buttonStyle(Pressable())
                Divider().overlay(pal.line)
                HStack(spacing: 12) {
                    AnimatedIcon(system: "book.fill", color: hexColor(0x22B8CF), index: 5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("تذكير الأذكار").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text("الصباح والمساء كل يوم").zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(get: { store.notifAdhkar }, set: {
                        store.notifAdhkar = $0
                        if $0 { Notifications.requestAndReschedule(store: store) }
                        else { Notifications.reschedule(store: store) }
                    })).labelsHidden().tint(store.theme.primary)
                }
                Divider().overlay(pal.line)
                HStack(spacing: 12) {
                    AnimatedIcon(system: "heart.fill", color: hexColor(0xE75480), index: 6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("الصلاة على النبي ﷺ").zainFont(16, .bold, scale: store.fontScale)
                            .foregroundColor(pal.ink)
                        Text("قسم اختياري في الرئيسية").zainFont(13, scale: store.fontScale)
                            .foregroundColor(pal.muted)
                    }
                    Spacer()
                    Toggle("", isOn: $store.salawatSection).labelsHidden().tint(store.theme.primary)
                }
            }
        }
    }

    func motionRow(_ pal: Palette, icon: String, color: Color, index: Int,
                   title: String, sub: String, isOn: Binding<Bool>, tryAction: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            AnimatedIcon(system: icon, color: color, index: index)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                Text(sub).zainFont(12.5, scale: store.fontScale).foregroundColor(pal.muted)
            }
            Spacer()
            Button("جرّبها") { store.haptic(); tryAction() }
                .zainFont(13, .bold, scale: store.fontScale).foregroundColor(store.theme.primary)
                .padding(.horizontal, 11).padding(.vertical, 7)
                .background(Capsule().fill(store.theme.primary.opacity(0.12)))
                .buttonStyle(Pressable())
            Toggle("", isOn: isOn).labelsHidden().tint(store.theme.primary)
                .disabled(store.mReduce)
                .opacity(store.mReduce ? 0.4 : 1)
        }
    }

    func motionCard(_ pal: Palette) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    sectionTitle(pal, "الحركات والمؤثرات")
                    Spacer()
                    Text("كلها اختيارية").zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                }
                HStack(spacing: 12) {
                    AnimatedIcon(system: "hand.raised.fill", color: hexColor(0xC93A22), index: 7)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("تقليل الحركة").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text("يوقف كل الحركات مرة واحدة — أهدى للعين وأخف على البطارية، واختياراتك تحت محفوظة")
                            .zainFont(12.5, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    Toggle("", isOn: $store.mReduce).labelsHidden().tint(store.theme.accent)
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "arrow.left.arrow.right", color: store.theme.primary, index: 8,
                          title: "حركة التنقّل بين الصفحات",
                          sub: "الصفحة تنزلق باتجاه التبويب",
                          isOn: $store.mPage) {
                    withAnimation(.timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52)) { store.tab = 0 }
                }
                HStack(spacing: 12) {
                    Text("أسلوب حركة التنقّل").zainFont(14, .semibold, scale: store.fontScale)
                        .foregroundColor(pal.muted)
                    Spacer()
                    Picker("", selection: $store.mPageStyle) {
                        Text("انزلاق").tag("slide")
                        Text("تلاشٍ").tag("fade")
                        Text("تكديس").tag("stack")
                    }
                    .pickerStyle(.segmented).frame(width: 210)
                    .disabled(store.mReduce || !store.mPage)
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "arrow.up.arrow.down", color: store.theme.accent, index: 9,
                          title: "حركات التمرير",
                          sub: "البطاقات تدخل وانت نازل، والبار يختفي ويرجع مع الصعود",
                          isOn: $store.mScroll) {
                    withAnimation(.timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52)) { store.tab = 1 }
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "rectangle.stack.fill", color: hexColor(0x22B8CF), index: 10,
                          title: "حركات دخول البطاقات",
                          sub: "عناصر الصفحة تدخل ورا بعض بنعومة كل ما تفتح قسم",
                          isOn: $store.mEntrance) {
                    withAnimation(.timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52)) { store.tab = 0 }
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "sparkles", color: hexColor(0xE9A23B), index: 11,
                          title: "أيقونات الإعدادات المتحركة",
                          sub: "كل أيقونة بتتحرك بحركتها — الجرس يرن والقلب ينبض والموقع يقفز",
                          isOn: $store.mIcons) {
                    store.showToast("شوف الأيقونات بتتحرك حوالينك")
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "cube.transparent", color: hexColor(0x7C4DFF), index: 12,
                          title: "ميلان بطاقة الصلاة",
                          sub: "بطاقة الصلاة تميل مع لمستك وترجع بمرونة",
                          isOn: $store.mTilt) {
                    withAnimation(.timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52)) { store.tab = 0 }
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "number", color: hexColor(0x006C4C), index: 13,
                          title: "العدّادات المتحركة",
                          sub: "أرقام العدّ التنازلي والسبحة تتدحرج بدل ما تقفز",
                          isOn: $store.mCounters) {
                    withAnimation(.timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52)) { store.tab = 2 }
                }
                Divider().overlay(pal.line)
                motionRow(pal, icon: "iphone.radiowaves.left.and.right", color: hexColor(0xE75480), index: 14,
                          title: "الاهتزاز عند اللمس",
                          sub: "نبضة خفيفة مع كل ضغطة وعدّة سبحة",
                          isOn: $store.mHaptics) {
                    store.haptic(.medium)
                }
            }
        }
    }

    func languageCard(_ pal: Palette) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle(pal, store.t("language"))
                HStack(spacing: 8) {
                    ForEach([("ar", "العربية"), ("en", "English"), ("tr", "Türkçe"), ("fr", "Français")],
                            id: \.0) { lang in
                        Button {
                            store.haptic()
                            withAnimation { store.lang = lang.0 }
                        } label: {
                            Text(lang.1).zainFont(14, .bold, scale: store.fontScale)
                                .foregroundColor(store.lang == lang.0 ? .white : pal.ink)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(Capsule().fill(store.lang == lang.0
                                    ? AnyShapeStyle(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                                                   startPoint: .leading, endPoint: .trailing))
                                    : AnyShapeStyle(store.theme.primary.opacity(0.08))))
                        }
                        .buttonStyle(Pressable())
                    }
                }
            }
        }
    }

    func widgetCard(_ pal: Palette) -> some View {
        let next = store.calculator.nextAndPrevious(at: Date()).next
        let today = store.calculator.times(on: Date())
        return Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    sectionTitle(pal, store.t("widget"))
                    Spacer()
                    Text("معاينة حية").zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                }
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.t("nextPrayer")).zainFont(12, .bold, scale: store.fontScale)
                            .foregroundColor(.white.opacity(0.85))
                        Text(store.prayerName(next.0)).zainFont(24, .heavy, scale: store.fontScale)
                            .foregroundColor(.white)
                        Text(widgetTime(next.1)).zainFont(15, .semibold, scale: store.fontScale)
                            .foregroundColor(.white.opacity(0.9))
                        Text(store.cityName).zainFont(12, scale: store.fontScale)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ذكر اليوم").zainFont(12, .bold, scale: store.fontScale).foregroundColor(pal.muted)
                        Text("سبحان الله وبحمده").zainFont(17, .heavy, scale: store.fontScale)
                            .foregroundColor(pal.ink)
                        Text("١٠٠ مرة").zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(store.theme.primary.opacity(0.10)))
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("مواقيت اليوم — \(store.cityName)")
                        .zainFont(14, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                    HStack(spacing: 8) {
                        ForEach(today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                            VStack(spacing: 2) {
                                Text(store.prayerName(item.prayer))
                                    .zainFont(11, .bold, scale: store.fontScale).foregroundColor(pal.muted)
                                Text(widgetTime(item.time))
                                    .zainFont(12, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(store.theme.primary.opacity(0.07)))
                VStack(alignment: .leading, spacing: 4) {
                    Text("طريقة إضافة الودجت").zainFont(15, .bold, scale: store.fontScale)
                        .foregroundColor(pal.ink)
                    Text("اضغط مطولًا على الشاشة الرئيسية ← + ← اختر «زين» ← اختر الحجم ← إضافة.")
                        .zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                }
            }
        }
    }

    func widgetTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: store.lang == "ar" ? "ar_EG" : store.lang)
        f.timeZone = store.city.timeZone
        f.dateFormat = "h:mm"
        return f.string(from: date)
    }
}

struct NotificationSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var scheme
    var body: some View {
        let pal = Palette.of(scheme)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("اختر صوت الأذان ووقت التذكير قبل الصلاة. التنبيه بيوصلك حتى لو التطبيق مقفول.")
                        .zainFont(15, scale: store.fontScale).foregroundColor(pal.muted)
                    Toggle(isOn: Binding(get: { store.notifPrayer }, set: {
                        store.notifPrayer = $0
                        if $0 { Notifications.requestAndReschedule(store: store) }
                        else { Notifications.reschedule(store: store) }
                    })) {
                        Text("تنبيهات الصلاة").zainFont(17, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                    }
                    .tint(store.theme.primary)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("صوت الأذان").zainFont(16, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                        ForEach([("makkah", "أذان الحرم"), ("egypt", "أذان مصري"),
                                 ("soft", "تنبيه هادئ"), ("none", "بدون صوت")], id: \.0) { opt in
                            Button {
                                store.haptic(); store.adhanSound = opt.0
                                Notifications.reschedule(store: store)
                            } label: {
                                HStack {
                                    Text(opt.1).zainFont(16, .semibold, scale: store.fontScale)
                                        .foregroundColor(pal.ink)
                                    Spacer()
                                    if store.adhanSound == opt.0 {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(store.theme.primary).font(.system(size: 22))
                                    }
                                }
                                .padding(16)
                                .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(store.adhanSound == opt.0
                                          ? store.theme.primary.opacity(0.12) : pal.card))
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(pal.line, lineWidth: 1))
                            }
                            .buttonStyle(Pressable())
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("تذكير قبل:").zainFont(16, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                            Text(arabicDigits("\(store.remindBefore) د", lang: store.lang))
                                .zainFont(16, .heavy, scale: store.fontScale).foregroundColor(store.theme.primary)
                        }
                        Slider(value: Binding(get: { Double(store.remindBefore) },
                                              set: { store.remindBefore = Int($0) }),
                               in: 0...60, step: 5,
                               onEditingChanged: { if !$0 { Notifications.reschedule(store: store) } })
                            .tint(store.theme.primary)
                    }
                    Button {
                        Notifications.requestAndReschedule(store: store)
                        store.showToast("اتحفظت تنبيهات الصلاة")
                        dismiss()
                    } label: {
                        Text("حفظ").zainFont(17, .heavy, scale: store.fontScale).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(Capsule().fill(LinearGradient(
                                colors: [store.theme.primary, store.theme.accent],
                                startPoint: .leading, endPoint: .trailing)))
                    }
                    .buttonStyle(Pressable())
                }
                .padding(22)
            }
            .background(pal.bg)
            .navigationTitle("تنبيهات الصلاة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
