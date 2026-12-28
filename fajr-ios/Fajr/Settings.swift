import SwiftUI
import CoreLocation

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @StateObject private var gps = GPSManager()
    @State private var showAbout = false
    @State private var showAdvancedMotion = false
    @State private var showAdvancedLocation = false

    var body: some View {
        let theme = Theme(scheme: scheme)
        ScreenScroll {
            group("المظهر", theme) {
                row("paintpalette.fill", DS.amber, "الوضع", theme) {
                    Segmented2(options: [("auto", "الجهاز"), ("light", "فاتح"), ("dark", "داكن")],
                               selection: $store.appearance)
                        .frame(width: 220)
                }
                divider(theme)
                VStack(alignment: .leading, spacing: 10) {
                    rowLabel("rectangle.bottomthird.inset.filled", DS.green700,
                             "شريط التنقل", "بار جوجل هو الأساسي، وبار فجر الزجاجي خيار مضاف", theme)
                    Segmented2(options: [("google", "جوجل"), ("fajr", "فجر الزجاجي")],
                               selection: $store.barStyle) {
                        store.showToast(store.barStyle == "google"
                                        ? "بار جوجل هو الأساسي الآن"
                                        : "بار فجر الزجاجي هو الأساسي الآن")
                    }
                }
                .padding(16)
                divider(theme)
                menuRow("textformat", hexColor(0x0B5CAD), "خط الواجهة",
                        value: store.uiFontName == "rounded" ? "مستدير" : "النظام",
                        theme: theme) {
                    Button("خط النظام") { store.uiFontName = "system" }
                    Button("مستدير") { store.uiFontName = "rounded" }
                    Button("كلاسيكي") { store.uiFontName = "serif" }
                }
                divider(theme)
                sliderRow("حجم خط الواجهة", value: $store.fontScale,
                          range: 0.85...1.3, step: 0.05,
                          format: { "\(Int($0 * 100))٪" }, theme: theme)
                divider(theme)
                sliderRow("حجم خط الآيات والأذكار", value: $store.ayahScale,
                          range: 0.85...1.4, step: 0.05,
                          format: { "\(Int($0 * 100))٪" }, theme: theme)
            }.cardMotion(0)

            group("الحركة", theme) {
                toggleRow("wand.and.stars", hexColor(0x5B5EA6),
                          "حركة القوالب والبطاقات",
                          "دخول متدرج وانتقال بين الصفحات وأيقونات بار حية",
                          isOn: $store.motionOn, theme: theme)
                divider(theme)
                sliderRow("قوة الحركة", value: $store.motionPower,
                          range: 0...100, step: 5,
                          format: { "\(Int($0))" }, theme: theme)
                divider(theme)
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
                        showAdvancedMotion.toggle()
                    }
                } label: {
                    rowLabel("slider.horizontal.3", DS.green700, "حركة متقدمة",
                             showAdvancedMotion ? "إخفاء" : "كل حركة بمفتاحها", theme)
                }
                .buttonStyle(.plain)
                if showAdvancedMotion {
                    divider(theme)
                    toggleRow("rectangle.stack.fill", DS.amber, "حركة البطاقات", "",
                              isOn: $store.mCards, theme: theme)
                    divider(theme)
                    toggleRow("arrow.left.arrow.right", DS.green700, "انتقال الصفحات", "",
                              isOn: $store.mPage, theme: theme)
                    divider(theme)
                    toggleRow("hand.tap.fill", hexColor(0x1D5A6E), "حركة الضغط", "",
                              isOn: $store.mPress, theme: theme)
                    divider(theme)
                    toggleRow("number", hexColor(0x5B5EA6), "الأرقام المتدحرجة", "",
                              isOn: $store.mNumbers, theme: theme)
                    divider(theme)
                    toggleRow("rectangle.bottomthird.inset.filled", DS.orange,
                              "حركة البار والأيقونات", "", isOn: $store.mBar, theme: theme)
                    divider(theme)
                    toggleRow("iphone.radiowaves.left.and.right", DS.green600,
                              "الاهتزاز اللمسي", "", isOn: $store.hapticsOn, theme: theme)
                    divider(theme)
                    toggleRow("accessibility", theme.ink2, "احترام تقليل حركة الجهاز", "",
                              isOn: $store.respectReduce, theme: theme)
                }
            }.cardMotion(1)

            group("الموقع والمواقيت", theme) {
                menuRow("location.fill", DS.green700, "المدينة",
                        value: store.cityName, theme: theme) {
                    ForEach(CityPreset.all) { city in
                        Button(city.name) {
                            store.cityName = city.name
                            store.latitude = city.latitude
                            store.longitude = city.longitude
                            store.timeZoneID = city.timeZoneID
                            Notifications.reschedule(store: store)
                            store.syncWidgets()
                        }
                    }
                    Divider()
                    Button("موقعي الحالي (GPS)") { gps.request() }
                }
                if gps.denied {
                    Text("تعذر الوصول إلى موقعك. فعّل إذن الموقع لفجر من إعدادات الجهاز أو اختر مدينة.")
                        .font(store.font(13)).foregroundColor(DS.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16).padding(.bottom, 14)
                }
                divider(theme)
                menuRow("function", hexColor(0x0B5CAD), "طريقة الحساب",
                        value: store.method.name, theme: theme) {
                    ForEach(CalculationMethod.allCases) { method in
                        Button(method.name) {
                            store.methodRaw = method.rawValue
                            Notifications.reschedule(store: store)
                            store.syncWidgets()
                        }
                    }
                }
                divider(theme)
                toggleRow("bell.fill", DS.orange, "منبه الصلاة",
                          store.remindBefore > 0
                            ? "تنبيه قبل الأذان بـ\(store.remindBefore) دقائق وعند دخول الوقت"
                            : "تنبيه عند دخول الوقت",
                          isOn: $store.alarmOn, theme: theme) {
                    if store.alarmOn { Notifications.requestAndReschedule(store: store) }
                    else { Notifications.reschedule(store: store) }
                }
                divider(theme)
                rowLabel("speaker.wave.2.fill", hexColor(0x5B5EA6), "صوت التنبيه",
                         "صوت النظام", theme)
                Text("لا توجد ملفات أذان مضمّنة في هذه النسخة، فالتنبيه بصوت النظام.")
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 14)
                divider(theme)
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
                        showAdvancedLocation.toggle()
                    }
                } label: {
                    rowLabel("slider.horizontal.3", DS.green700, "مواقيت متقدمة",
                             showAdvancedLocation ? "إخفاء" : "مذهب وتعديلات وتنبيهات", theme)
                }
                .buttonStyle(.plain)
                if showAdvancedLocation {
                    divider(theme)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("مذهب العصر").font(store.font(15, .semibold)).foregroundColor(theme.ink)
                        Segmented2(options: AsrMadhab.allCases.map { ($0.rawValue, $0.name) },
                                   selection: $store.madhabRaw) {
                            Notifications.reschedule(store: store)
                        }
                    }
                    .padding(16)
                    divider(theme)
                    toggleRow("clock.fill", DS.amber, "نظام ٢٤ ساعة", "",
                              isOn: $store.hour24, theme: theme) { store.syncWidgets() }
                    divider(theme)
                    toggleRow("sunrise.fill", DS.orange, "إظهار الشروق", "",
                              isOn: $store.showSunrise, theme: theme) { store.syncWidgets() }
                    divider(theme)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("تذكير قبل الصلاة").font(store.font(15, .semibold))
                            .foregroundColor(theme.ink)
                        ChipRow(options: [("0", "بدون"), ("5", "٥ دقائق"), ("10", "١٠ دقائق"),
                                          ("15", "١٥ دقيقة"), ("30", "٣٠ دقيقة")],
                                selection: Binding(
                                    get: { String(store.remindBefore) },
                                    set: { store.remindBefore = Int($0) ?? 10
                                           Notifications.reschedule(store: store) }))
                        Text("تعديل يدوي بالدقائق").font(store.font(15, .semibold))
                            .foregroundColor(theme.ink)
                        ForEach(Prayer.allCases.filter { $0.isPrayer }, id: \.self) { prayer in
                            HStack {
                                Text(store.t(prayer.rawValue)).font(store.font(15))
                                    .foregroundColor(theme.ink)
                                Spacer()
                                Stepper(value: Binding(
                                    get: { store.adjustment(for: prayer) },
                                    set: { store.setAdjustment($0, for: prayer); store.syncWidgets() }
                                ), in: -30...30) {
                                    Text("\(store.adjustment(for: prayer)) د")
                                        .font(store.font(14)).foregroundColor(theme.ink2)
                                }
                                .fixedSize()
                            }
                        }
                    }
                    .padding(16)
                    divider(theme)
                    toggleRow("moon.stars.fill", hexColor(0x1D5A6E), "منبه الاستيقاظ للفجر",
                              "قبل الفجر بـ٣٠ دقيقة", isOn: $store.fajrWake, theme: theme) {
                        Notifications.reschedule(store: store)
                    }
                    divider(theme)
                    toggleRow("sparkles", hexColor(0x5B5EA6), "منبه قيام الليل",
                              "قبل الفجر بساعة ونصف", isOn: $store.qiyamAlarm, theme: theme) {
                        Notifications.reschedule(store: store)
                    }
                }
            }.cardMotion(2)

            group("الصلاة على النبي ﷺ", theme) {
                toggleRow("heart.fill", hexColor(0xC75146), "تذكير الصلاة على النبي ﷺ",
                          store.salawatText, isOn: $store.salawatOn, theme: theme) {
                    if store.salawatOn { Notifications.requestAndReschedule(store: store) }
                    else { Notifications.reschedule(store: store) }
                }
                divider(theme)
                menuRow("timer", DS.amber, "فاصل التذكير",
                        value: salawatRepeatName, theme: theme) {
                    Button("٣٠ دقيقة") { store.salawatRepeat = "30m"
                        Notifications.reschedule(store: store) }
                    Button("ساعة") { store.salawatRepeat = "hourly"
                        Notifications.reschedule(store: store) }
                    Button("ساعتين") { store.salawatRepeat = "2h"
                        Notifications.reschedule(store: store) }
                }
                divider(theme)
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("عدّاد اليوم").font(store.font(16, .semibold)).foregroundColor(theme.ink)
                        Text("\(store.salawatToday()) من \(store.salawatGoal)")
                            .font(store.font(14)).foregroundColor(theme.ink2)
                    }
                    Spacer()
                    FajrButton(title: "صلِّ الآن", icon: "heart.fill") { store.addSalawat() }
                        .frame(width: 150)
                }
                .padding(16)
            }.cardMotion(3)

            group("ويدجتات فجر", theme) {
                widgetPreviews(theme)
                divider(theme)
                toggleRow("rectangle.3.group.fill", DS.green700, "العدّاد في الويدجت", "",
                          isOn: $store.widgetShowCountdown, theme: theme) { store.syncWidgets() }
                divider(theme)
                toggleRow("calendar", DS.amber, "التاريخ الهجري في الويدجت", "",
                          isOn: $store.widgetShowHijri, theme: theme) { store.syncWidgets() }
                divider(theme)
                VStack(alignment: .leading, spacing: 10) {
                    Text("شكل الويدجت").font(store.font(15, .semibold)).foregroundColor(theme.ink)
                    Segmented2(options: [("solid", "مصمت"), ("glass", "زجاجي")],
                               selection: $store.widgetStyle) { store.syncWidgets() }
                }
                .padding(16)
                divider(theme)
                toggleRow("bolt.fill", DS.orange, "النشاط الحي للصلاة القادمة",
                          "Live Activity في الجزيرة الديناميكية وشاشة القفل",
                          isOn: $store.widgetLiveActivity, theme: theme) {
                    if store.widgetLiveActivity { FajrLiveActivity.start(store: store) }
                    else { FajrLiveActivity.stop() }
                }
                Text("لإضافة ويدجت: اضغط مطولًا على الشاشة الرئيسية أو شاشة القفل، اختر «إضافة ويدجت»، ثم ابحث عن «فجر».")
                    .font(store.font(13)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.vertical, 14)
            }.cardMotion(4)

            group("اللغة وحول", theme) {
                menuRow("globe", hexColor(0x1D5A6E), "اللغة",
                        value: languageName, theme: theme) {
                    Button("العربية") { store.lang = "ar" }
                    Button("English") { store.lang = "en" }
                    Button("Türkçe") { store.lang = "tr" }
                    Button("Français") { store.lang = "fr" }
                }
                Text("تتغير أسماء الأقسام والمواقيت فورًا، وتبقى الآيات والأذكار بالعربية.")
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 14)
                divider(theme)
                Button { showAbout = true } label: {
                    rowLabel("info.circle.fill", theme.ink2, "حول فجر",
                             "مصادر التصميم والخصوصية", theme)
                }
                .buttonStyle(.plain)
            }.cardMotion(5)

            VStack(spacing: 4) {
                Text("فجر · الإصدار \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")").font(store.font(14, .semibold))
                    .foregroundColor(theme.ink2)
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                    .font(store.font(12)).foregroundColor(theme.ink3)
            }
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $showAbout) { AboutSheet() }
        .onAppear {
            if let page = store.openSettingsPage {
                if page == "location" || page == "alarm" { showAdvancedLocation = true }
                store.openSettingsPage = nil
            }
        }
        .onChange(of: gps.coordinate.map { "\($0.latitude),\($0.longitude)" }) { _ in
            if let c = gps.coordinate {
                store.cityName = "موقعي الحالي"
                store.latitude = c.latitude
                store.longitude = c.longitude
                store.timeZoneID = TimeZone.current.identifier
                store.showToast("تم تحديث موقعك الحالي")
                Notifications.reschedule(store: store)
                store.syncWidgets()
            }
        }
    }

    private func prayerIcon(_ prayer: Prayer) -> String {
        switch prayer {
        case .fajr: return "sunrise.fill"
        case .sunrise: return "sun.max.fill"
        case .dhuhr: return "sun.max.fill"
        case .asr: return "sun.min.fill"
        case .maghrib: return "sunset.fill"
        case .isha: return "moon.stars.fill"
        }
    }
    private var salawatRepeatName: String {
        ["30m": "٣٠ دقيقة", "hourly": "ساعة", "2h": "ساعتين"][store.salawatRepeat] ?? "ساعة"
    }
    private var languageName: String {
        ["ar": "العربية", "en": "English", "tr": "Türkçe", "fr": "Français"][store.lang] ?? "العربية"
    }

    private func group<Content: View>(_ title: String, _ theme: Theme,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(store.font(14, .bold)).foregroundColor(theme.ink2)
                .padding(.horizontal, 6)
            VStack(spacing: 0) { content() }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .dsCard(theme, radius: 28)
        }
    }
    private func divider(_ theme: Theme) -> some View {
        Divider().background(theme.border).padding(.leading, 68)
    }
    private func rowLabel(_ icon: String, _ color: Color, _ title: String,
                          _ subtitle: String, _ theme: Theme) -> some View {
        HStack(spacing: 14) {
            IconTile(icon: icon, color: color, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(store.font(16)).foregroundColor(theme.ink)
                    .multilineTextAlignment(.leading)
                if !subtitle.isEmpty {
                    Text(subtitle).font(store.font(12)).foregroundColor(theme.ink2)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .contentShape(Rectangle())
    }
    private func row<Content: View>(_ icon: String, _ color: Color, _ title: String,
                                    _ theme: Theme,
                                    @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 14) {
            IconTile(icon: icon, color: color, size: 38)
            Text(title).font(store.font(16)).foregroundColor(theme.ink)
            Spacer()
            content()
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }
    private func toggleRow(_ icon: String, _ color: Color, _ title: String,
                           _ subtitle: String, isOn: Binding<Bool>, theme: Theme,
                           onChange: (() -> Void)? = nil) -> some View {
        HStack(spacing: 14) {
            IconTile(icon: icon, color: color, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(store.font(16)).foregroundColor(theme.ink)
                    .multilineTextAlignment(.leading)
                if !subtitle.isEmpty {
                    Text(subtitle).font(store.font(12)).foregroundColor(theme.ink2)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 0)
            Toggle(title, isOn: isOn)
                .labelsHidden()
                .accessibilityLabel(title)
                .tint(DS.green600)
                .onChange(of: isOn.wrappedValue) { _ in store.haptic(); onChange?() }
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }
    private func menuRow<Content: View>(_ icon: String, _ color: Color, _ title: String,
                                        value: String, theme: Theme,
                                        @ViewBuilder content: () -> Content) -> some View {
        Menu {
            content()
        } label: {
            HStack(spacing: 14) {
                IconTile(icon: icon, color: color, size: 38)
                Text(title).font(store.font(16)).foregroundColor(theme.ink)
                Spacer()
                Text(value).font(store.font(14)).foregroundColor(theme.ink2).lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12)).foregroundColor(theme.ink3)
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .contentShape(Rectangle())
        }
    }
    private func sliderRow(_ title: String, value: Binding<Double>,
                           range: ClosedRange<Double>, step: Double,
                           format: @escaping (Double) -> String, theme: Theme) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(store.font(15, .semibold)).foregroundColor(theme.ink)
                Spacer()
                Text(format(value.wrappedValue)).font(store.font(14)).foregroundColor(theme.ink2)
            }
            Slider(value: value, in: range, step: step).tint(DS.green600)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    private func widgetPreviews(_ theme: Theme) -> some View {
        let next = store.nextPrayer()
        return VStack(spacing: 12) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("الصلاة القادمة").font(store.font(13, .bold))
                        .foregroundColor(DS.amberLight)
                    Text("\(store.t(next.0.rawValue)) · \(store.timeString(next.1))")
                        .font(store.font(22, .bold)).foregroundColor(.white)
                    Text(store.cityName).font(store.font(13)).foregroundColor(.white.opacity(0.85))
                    if store.widgetShowCountdown {
                        Text("العدّاد ظاهر في الويدجت").font(store.font(12))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    if store.widgetShowHijri {
                        Text(hijriString(Date(), timeZone: store.city.timeZone))
                            .font(store.font(12)).foregroundColor(.white.opacity(0.75))
                    }
                }
                Spacer()
                Image(systemName: prayerIcon(next.0))
                    .font(.system(size: 38)).foregroundColor(DS.amberLight)
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: store.widgetStyle == "glass"
                                     ? [DS.green700.opacity(0.55), DS.green950.opacity(0.75)]
                                     : [DS.green950, DS.green700],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)))
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("وِرد اليوم").font(store.font(13, .bold)).foregroundColor(DS.green700)
                    Text("\(Int(store.wardToday() * 100))٪")
                        .font(store.font(26, .bold)).foregroundColor(theme.ink)
                    DSProgress(value: store.wardToday(), color: DS.green600,
                               track: theme.surface2)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(theme.surface2))
                VStack(alignment: .leading, spacing: 6) {
                    Text("السبحة").font(store.font(13, .bold)).foregroundColor(DS.amber)
                    Text("\(store.tasbeehTodayCount())/\(store.tasbeehTarget)")
                        .font(store.font(26, .bold)).foregroundColor(theme.ink)
                    Text(FajrData.tasbeehPhrases[min(max(store.tasbeehPhrase, 0), FajrData.tasbeehPhrases.count - 1)])
                        .font(store.font(12)).foregroundColor(theme.ink2).lineLimit(1)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(theme.surface2))
            }
            HStack(spacing: 10) {
                Text("Live Activity").font(store.font(11, .bold))
                    .foregroundColor(hexColor(0x4A2E05))
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(Capsule().fill(DS.amberLight))
                Text("\(store.t(next.0.rawValue)) \(store.timeString(next.1)) · \(store.cityName)")
                    .font(store.font(14, .semibold)).foregroundColor(.white)
                Spacer()
                Image(systemName: prayerIcon(next.0)).foregroundColor(DS.amberLight)
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .background(Capsule().fill(hexColor(0x101812)))
        }
        .padding(16)
    }
}

struct AboutSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = Theme(scheme: scheme)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("عن فجر").font(store.font(22, .bold)).foregroundColor(theme.ink)
                    Text("مواقيت محسوبة فلكيًا على جهازك، مصحف كامل ١١٤ سورة و٦٢٣٦ آية، أذكار بعدّادات، قبلة حقيقية، ويدجتات، واستوديو فيديو عمودي.")
                        .font(store.font(15)).foregroundColor(theme.ink2)
                    Text("من الحزم، لا من فراغ").font(store.font(17, .bold))
                        .foregroundColor(theme.ink)
                    Text("Material 3 · Apple HIG · Lucide · GSAP · Embla · Emil Kowalski · Impeccable — أعيد تنفيذ أنماطها أصليًا في SwiftUI. حزم React ‏(cmdk وSonner وNumberFlow وAffectUI) نُفّذت أنماطها بمكوّنات نظام فجر لا بحزمها الأصلية.")
                        .font(store.font(14)).foregroundColor(theme.ink2)
                    Text("الخصوصية").font(store.font(17, .bold)).foregroundColor(theme.ink)
                    Text("كل بياناتك على جهازك: المواقيت تُحسب محليًا، والموقع يُستخدم فقط لحساب المواقيت والقبلة ولا يُرسل لأي خادم.")
                        .font(store.font(14)).foregroundColor(theme.ink2)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(store.font(13, .semibold)).foregroundColor(theme.ink3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
            }
            .background(theme.bg)
            .navigationTitle("حول فجر")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

final class GPSManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D? = nil
    @Published var denied = false
    private let manager = CLLocationManager()
    override init() { super.init(); manager.delegate = self }
    func request() {
        denied = false
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            denied = true
        }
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
        } else if manager.authorizationStatus == .denied
                    || manager.authorizationStatus == .restricted {
            denied = true
        }
    }
}
