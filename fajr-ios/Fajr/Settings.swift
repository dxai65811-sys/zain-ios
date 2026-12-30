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

            group(store.tr("الواجهات"), "rectangle.3.group.fill", hexColor(0x2A7FFF), hexColor(0x14614A), store.tr("واجهتان"), theme) {
                HStack(alignment: .top, spacing: 12) {
                    interfaceCard(style: "classic", name: "Fajr",
                                  subtitle: store.tr("الواجهة الحالية"), theme: theme)
                    interfaceCard(style: "liquidGlass", name: "Liquid Glass",
                                  subtitle: store.tr("الواجهة الثانية"), theme: theme)
                }
                .padding(16)
                Text(store.tr("اختر واجهة وستتغير فجر كلها فورًا وتبقى بعد إعادة الفتح."))
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 14)
                if store.isLiquidGlass {
                    divider(theme)
                    VStack(alignment: .leading, spacing: 10) {
                        rowLabel("paintpalette.fill", DS.amber,
                                 store.tr("لون Liquid Glass"),
                                 store.tr("لون خلفية الواجهة وزجاجها، فاتحًا وداكنًا"), theme)
                        HStack(spacing: 12) {
                            ForEach(LiquidTint.all, id: \.0) { tint in
                                Button {
                                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                                        store.liquidTint = tint.0
                                    }
                                    store.haptic()
                                } label: {
                                    VStack(spacing: 5) {
                                        Circle()
                                            .fill(LinearGradient(colors: [tint.2.opacity(0.65), tint.2],
                                                                 startPoint: .topLeading,
                                                                 endPoint: .bottomTrailing))
                                            .frame(width: 40, height: 40)
                                            .overlay(Circle().stroke(
                                                store.liquidTint == tint.0
                                                ? DS.green700 : Color.white.opacity(0.6),
                                                lineWidth: store.liquidTint == tint.0 ? 3 : 1))
                                            .overlay {
                                                if store.liquidTint == tint.0 {
                                                    Image(systemName: "checkmark")
                                                        .font(.system(size: 15, weight: .bold))
                                                        .foregroundColor(.white)
                                                }
                                            }
                                        Text(store.tr(tint.1))
                                            .font(store.font(11, .semibold))
                                            .foregroundColor(theme.ink2)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(PressStyle())
                                .accessibilityLabel(store.tr(tint.1))
                                .accessibilityAddTraits(store.liquidTint == tint.0 ? .isSelected : [])
                            }
                        }
                    }
                    .padding(16)
                    divider(theme)
                    VStack(alignment: .leading, spacing: 10) {
                        rowLabel("rectangle.bottomthird.inset.filled", DS.green700,
                                 store.tr("شريط التنقل"),
                                 store.tr("بار جوجل على زجاج، أو بار فجر الزجاجي"), theme)
                        Segmented2(options: [("google", store.tr("جوجل")),
                                             ("fajr", store.tr("فجر الزجاجي"))],
                                   selection: $store.liquidBar)
                    }
                    .padding(16)
                }
            }.cardMotion(0)

            group(store.tr("المظهر"), "paintpalette.fill", hexColor(0x2A9D6E), hexColor(0x0A4A36), store.tr("٥ إعدادات"), theme) {
                row("paintpalette.fill", DS.amber, store.tr("الوضع"), theme) {
                    Segmented2(options: [("auto", store.tr("الجهاز")), ("light", store.tr("فاتح")), ("dark", store.tr("داكن"))],
                               selection: $store.appearance)
                        .frame(width: 220)
                }
                divider(theme)
                if store.isLiquidGlass {
                    rowLabel("rectangle.bottomthird.inset.filled", DS.green700,
                             store.tr("شريط التنقل"),
                             store.tr("يُختار من قسم الواجهات فوق"), theme)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        rowLabel("rectangle.bottomthird.inset.filled", DS.green700,
                                 store.tr("شريط التنقل"), store.tr("بار جوجل هو الأساسي، وبار فجر الزجاجي خيار مضاف"), theme)
                        Segmented2(options: [("google", store.tr("جوجل")), ("fajr", store.tr("فجر الزجاجي"))],
                                   selection: $store.barStyle) {
                            store.showToast(store.barStyle == "google"
                                            ? store.tr("بار جوجل هو الأساسي الآن")
                                            : store.tr("بار فجر الزجاجي هو الأساسي الآن"))
                        }
                    }
                    .padding(16)
                }
                divider(theme)
                menuRow("textformat", hexColor(0x0B5CAD), store.tr("خط الواجهة"),
                        value: store.uiFontName == "rounded" ? store.tr("مستدير") : store.tr("النظام"),
                        theme: theme) {
                    Button(store.tr("خط النظام")) { store.uiFontName = "system" }
                    Button(store.tr("مستدير")) { store.uiFontName = "rounded" }
                    Button(store.tr("كلاسيكي")) { store.uiFontName = "serif" }
                }
                divider(theme)
                sliderRow(store.tr("حجم خط الواجهة"), value: $store.fontScale,
                          range: 0.85...1.3, step: 0.05,
                          format: { store.tr("\(Int($0 * 100))٪") }, theme: theme)
                divider(theme)
                sliderRow(store.tr("حجم خط الآيات والأذكار"), value: $store.ayahScale,
                          range: 0.85...1.4, step: 0.05,
                          format: { store.tr("\(Int($0 * 100))٪") }, theme: theme)
            }.cardMotion(0)

            group(store.tr("الحركة"), "waveform.path", hexColor(0xF0B04A), hexColor(0xC46A12), store.tr("٣ إعدادات"), theme) {
                toggleRow("wand.and.stars", hexColor(0x5B5EA6),
                          store.tr("حركة القوالب والبطاقات"),
                          store.tr("دخول متدرج وانتقال بين الصفحات وأيقونات بار حية"),
                          isOn: $store.motionOn, theme: theme)
                divider(theme)
                sliderRow(store.tr("قوة الحركة"), value: $store.motionPower,
                          range: 0...100, step: 5,
                          format: { "\(Int($0))" }, theme: theme)
                divider(theme)
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
                        showAdvancedMotion.toggle()
                    }
                } label: {
                    rowLabel("slider.horizontal.3", DS.green700, store.tr("حركة متقدمة"),
                             showAdvancedMotion ? store.tr("إخفاء") : store.tr("كل حركة بمفتاحها"), theme)
                }
                .buttonStyle(.plain)
                if showAdvancedMotion {
                    divider(theme)
                    toggleRow("rectangle.stack.fill", DS.amber, store.tr("حركة البطاقات"), "",
                              isOn: $store.mCards, theme: theme)
                    divider(theme)
                    toggleRow("arrow.left.arrow.right", DS.green700, store.tr("انتقال الصفحات"), "",
                              isOn: $store.mPage, theme: theme)
                    divider(theme)
                    toggleRow("hand.tap.fill", hexColor(0x1D5A6E), store.tr("حركة الضغط"), "",
                              isOn: $store.mPress, theme: theme)
                    divider(theme)
                    toggleRow("number", hexColor(0x5B5EA6), store.tr("الأرقام المتدحرجة"), "",
                              isOn: $store.mNumbers, theme: theme)
                    divider(theme)
                    toggleRow("rectangle.bottomthird.inset.filled", DS.orange,
                              store.tr("حركة البار والأيقونات"), "", isOn: $store.mBar, theme: theme)
                    divider(theme)
                    toggleRow("iphone.radiowaves.left.and.right", DS.green600,
                              store.tr("الاهتزاز اللمسي"), "", isOn: $store.hapticsOn, theme: theme)
                    divider(theme)
                    toggleRow("accessibility", theme.ink2, store.tr("احترام تقليل حركة الجهاز"), "",
                              isOn: $store.respectReduce, theme: theme)
                }
            }.cardMotion(1)

            group(store.tr("اللغة"), "globe", hexColor(0x5B8FD6), hexColor(0x2B4F8F), store.tr("٤ لغات"), theme) {
                rowLabel("globe", hexColor(0x1D5A6E), store.tr("لغة التطبيق"),
                         languageName, theme)
                divider(theme)
                ForEach([("ar", "العربية"), ("en", "English"),
                         ("tr", "Türkçe"), ("fr", "Français")], id: \.0) { code, name in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            store.lang = code
                        }
                        store.haptic()
                        Notifications.reschedule(store: store)
                        store.syncWidgets()
                    } label: {
                        HStack(spacing: 14) {
                            IconTile(icon: "globe", color: hexColor(0x1D5A6E), size: 40, pressMotion: true)
                            Text(name).font(store.font(16)).foregroundColor(theme.ink)
                            Spacer()
                            if store.lang == code {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 22)).foregroundColor(DS.green600)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(store.lang == code ? .isSelected : [])
                    divider(theme)
                }
                Text(store.tr("تتغير الواجهة كلها فورًا وتبقى بعد إعادة الفتح، وتبقى الآيات والأذكار بالعربية."))
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 14)
                divider(theme)
                toggleRow("book.fill", DS.green700, store.tr("إظهار اسم السورة مترجمًا"),
                          store.tr("أسماء السور والبحث بلغتك، والنص العربي يبقى الأساس."),
                          isOn: $store.showSurahTransliteration, theme: theme)
                Text(store.tr("النص العربي هو الأساس، وترجمة معاني الآيات غير مضمّنة بعد."))
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 14)
            }.cardMotion(1)


            group(store.tr("الموقع والمواقيت"), "mappin.and.ellipse", hexColor(0x2F9E8F), hexColor(0x0E5A52), store.tr("٥ إعدادات"), theme) {
                menuRow("location.fill", DS.green700, store.tr("المدينة"),
                        value: store.tr(store.cityName), theme: theme) {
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
                    Button(store.tr("موقعي الحالي (GPS)")) { gps.request() }
                }
                if gps.denied {
                    Text(store.tr("تعذر الوصول إلى موقعك. فعّل إذن الموقع لفجر من إعدادات الجهاز أو اختر مدينة."))
                        .font(store.font(13)).foregroundColor(DS.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16).padding(.bottom, 14)
                }
                divider(theme)
                menuRow("function", hexColor(0x0B5CAD), store.tr("طريقة الحساب"),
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
                toggleRow("bell.fill", DS.orange, store.tr("منبه الصلاة"),
                          store.remindBefore > 0
                            ? store.tr("تنبيه قبل الأذان بـ\(store.remindBefore) دقائق وعند دخول الوقت")
                            : store.tr("تنبيه عند دخول الوقت"),
                          isOn: $store.alarmOn, theme: theme) {
                    if store.alarmOn { Notifications.requestAndReschedule(store: store) }
                    else { Notifications.reschedule(store: store) }
                }
                divider(theme)
                rowLabel("speaker.wave.2.fill", hexColor(0x5B5EA6), store.tr("صوت التنبيه"),
                         store.tr("صوت النظام"), theme)
                Text(store.tr("لا توجد ملفات أذان مضمّنة في هذه النسخة، فالتنبيه بصوت النظام."))
                    .font(store.font(12)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 14)
                divider(theme)
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
                        showAdvancedLocation.toggle()
                    }
                } label: {
                    rowLabel("slider.horizontal.3", DS.green700, store.tr("مواقيت متقدمة"),
                             showAdvancedLocation ? store.tr("إخفاء") : store.tr("مذهب وتعديلات وتنبيهات"), theme)
                }
                .buttonStyle(.plain)
                if showAdvancedLocation {
                    divider(theme)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(store.tr("مذهب العصر")).font(store.font(15, .semibold)).foregroundColor(theme.ink)
                        Segmented2(options: AsrMadhab.allCases.map { ($0.rawValue, $0.name) },
                                   selection: $store.madhabRaw) {
                            Notifications.reschedule(store: store)
                        }
                    }
                    .padding(16)
                    divider(theme)
                    toggleRow("clock.fill", DS.amber, store.tr("نظام ٢٤ ساعة"), "",
                              isOn: $store.hour24, theme: theme) { store.syncWidgets() }
                    divider(theme)
                    toggleRow("sunrise.fill", DS.orange, store.tr("إظهار الشروق"), "",
                              isOn: $store.showSunrise, theme: theme) { store.syncWidgets() }
                    divider(theme)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(store.tr("تذكير قبل الصلاة")).font(store.font(15, .semibold))
                            .foregroundColor(theme.ink)
                        ChipRow(options: [("0", store.tr("بدون")), ("5", store.tr("٥ دقائق")), ("10", store.tr("١٠ دقائق")),
                                          ("15", store.tr("١٥ دقيقة")), ("30", store.tr("٣٠ دقيقة"))],
                                selection: Binding(
                                    get: { String(store.remindBefore) },
                                    set: { store.remindBefore = Int($0) ?? 10
                                           Notifications.reschedule(store: store) }))
                        Text(store.tr("تعديل يدوي بالدقائق")).font(store.font(15, .semibold))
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
                                    Text(store.tr("\(store.adjustment(for: prayer)) د"))
                                        .font(store.font(14)).foregroundColor(theme.ink2)
                                }
                                .fixedSize()
                            }
                        }
                    }
                    .padding(16)
                    divider(theme)
                    toggleRow("moon.stars.fill", hexColor(0x1D5A6E), store.tr("منبه الاستيقاظ للفجر"),
                              store.tr("قبل الفجر بـ٣٠ دقيقة"), isOn: $store.fajrWake, theme: theme) {
                        Notifications.reschedule(store: store)
                    }
                    divider(theme)
                    toggleRow("sparkles", hexColor(0x5B5EA6), store.tr("منبه قيام الليل"),
                              store.tr("قبل الفجر بساعة ونصف"), isOn: $store.qiyamAlarm, theme: theme) {
                        Notifications.reschedule(store: store)
                    }
                }
            }.cardMotion(2)

            group(store.tr("الصلاة على النبي ﷺ"), "heart.fill", hexColor(0xE88CA0), hexColor(0xB13A5E), store.tr("٣ إعدادات"), theme) {
                toggleRow("heart.fill", hexColor(0xC75146), store.tr("تذكير الصلاة على النبي ﷺ"),
                          store.salawatText, isOn: $store.salawatOn, theme: theme) {
                    if store.salawatOn { Notifications.requestAndReschedule(store: store) }
                    else { Notifications.reschedule(store: store) }
                }
                divider(theme)
                menuRow("timer", DS.amber, store.tr("فاصل التذكير"),
                        value: salawatRepeatName, theme: theme) {
                    Button(store.tr("٣٠ دقيقة")) { store.salawatRepeat = "30m"
                        Notifications.reschedule(store: store) }
                    Button(store.tr("ساعة")) { store.salawatRepeat = "hourly"
                        Notifications.reschedule(store: store) }
                    Button(store.tr("ساعتين")) { store.salawatRepeat = "2h"
                        Notifications.reschedule(store: store) }
                }
                divider(theme)
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.tr("عدّاد اليوم")).font(store.font(16, .semibold)).foregroundColor(theme.ink)
                        Text(store.tr("\(store.salawatToday()) من \(store.salawatGoal)"))
                            .font(store.font(14)).foregroundColor(theme.ink2)
                    }
                    Spacer()
                    FajrButton(title: store.tr("صلِّ الآن"), icon: "heart.fill") { store.addSalawat() }
                        .frame(width: 150)
                }
                .padding(16)
            }.cardMotion(3)

            group(store.tr("ويدجتات فجر"), "square.grid.2x2.fill", hexColor(0x8B7CC4), hexColor(0x4A3F78), store.tr("٦ إعدادات"), theme) {
                widgetPreviews(theme)
                divider(theme)
                toggleRow("rectangle.3.group.fill", DS.green700, store.tr("العدّاد في الويدجت"), "",
                          isOn: $store.widgetShowCountdown, theme: theme) { store.syncWidgets() }
                divider(theme)
                toggleRow("calendar", DS.amber, store.tr("التاريخ الهجري في الويدجت"), "",
                          isOn: $store.widgetShowHijri, theme: theme) { store.syncWidgets() }
                divider(theme)
                VStack(alignment: .leading, spacing: 10) {
                    Text(store.tr("شكل الويدجت")).font(store.font(15, .semibold)).foregroundColor(theme.ink)
                    Segmented2(options: [("solid", store.tr("مصمت")), ("glass", store.tr("زجاجي"))],
                               selection: $store.widgetStyle) { store.syncWidgets() }
                }
                .padding(16)
                divider(theme)
                toggleRow("bolt.fill", DS.orange, store.tr("النشاط الحي للصلاة القادمة"),
                          store.tr("Live Activity في الجزيرة الديناميكية وشاشة القفل"),
                          isOn: $store.widgetLiveActivity, theme: theme) {
                    if store.widgetLiveActivity { FajrLiveActivity.start(store: store) }
                    else { FajrLiveActivity.stop() }
                }
                Text(store.tr("لإضافة ويدجت: اضغط مطولًا على الشاشة الرئيسية أو شاشة القفل، اختر «إضافة ويدجت»، ثم ابحث عن «فجر»."))
                    .font(store.font(13)).foregroundColor(theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.vertical, 14)
            }.cardMotion(4)

            group(store.tr("حول فجر"), "info.circle.fill", hexColor(0xF0B04A), hexColor(0xC46A12), store.tr("قسمان"), theme) {
                Button { store.replayIntro = true } label: {
                    rowLabel("play.rectangle.fill", DS.amber, store.tr("انترو حروف الفجر"),
                             store.tr("إعادة تشغيل شاشة البداية"), theme)
                }
                .buttonStyle(.plain)
                divider(theme)
                Button { showAbout = true } label: {
                    rowLabel("info.circle.fill", DS.amber, store.tr("حول فجر"),
                             store.tr("مصادر التصميم والخصوصية"), theme)
                }
                .buttonStyle(.plain)
            }.cardMotion(6)

            VStack(spacing: 4) {
                Text(store.tr("فجر · الإصدار") + " " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")).font(store.font(14, .semibold))
                    .foregroundColor(theme.ink2)
                Text(store.tr("الحقوق محفوظة للمبرمج علاء عبد السلام"))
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
                store.showToast(store.tr("تم تحديث موقعك الحالي"))
                Notifications.reschedule(store: store)
                store.syncWidgets()
            }
        }
    }


    private func mountainTimeParts(_ text: String) -> (String, String) {
        let pieces = text.split(separator: " ").map(String.init)
        guard pieces.count > 1 else { return (text, "") }
        return (pieces[0], pieces.dropFirst().joined(separator: " "))
    }

    private func mountainDateText() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.timeZone = store.city.timeZone
        formatter.dateFormat = "d MMMM EEEE"
        return formatter.string(from: Date())
    }

    private func interfaceCard(style: String, name: String, subtitle: String,
                               theme: Theme) -> some View {
        let selected = store.interfaceStyle == style
        let liquid = style == "liquidGlass"
        return Button {
            guard !selected else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                store.interfaceStyle = style
            }
            store.haptic()
            store.showToast(liquid ? "Liquid Glass" : store.tr("الواجهة الحالية"))
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(liquid
                              ? LinearGradient(colors: [hexColor(0xDCEEFF), hexColor(0xEAF6F1), hexColor(0xFFF0D6)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                              : LinearGradient(colors: [hexColor(0xFAF7F0), hexColor(0xEFE6D2)],
                                               startPoint: .top, endPoint: .bottom))
                    if liquid {
                        Circle().fill(DS.amber.opacity(0.55))
                            .frame(width: 72, height: 72).blur(radius: 18)
                            .offset(x: 48, y: -42)
                        Circle().fill(hexColor(0x2A9D8F).opacity(0.45))
                            .frame(width: 84, height: 84).blur(radius: 20)
                            .offset(x: -52, y: 34)
                    }
                    VStack(spacing: 8) {
                        Capsule()
                            .fill(liquid ? Color.white.opacity(0.58) : DS.green800)
                            .frame(height: 24)
                            .overlay(Capsule().stroke(Color.white.opacity(liquid ? 0.8 : 0.15),
                                                      lineWidth: 1))
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(liquid ? Color.white.opacity(0.52) : theme.surface)
                                .frame(height: 48)
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(liquid ? Color.white.opacity(0.42) : DS.green700)
                                .frame(height: 48)
                        }
                        Capsule()
                            .fill(liquid ? Color.white.opacity(0.62) : theme.surface)
                            .frame(height: 26)
                            .overlay(HStack(spacing: 10) {
                                Capsule().fill(liquid ? DS.orange : theme.ink3.opacity(0.55))
                                    .frame(width: liquid ? 34 : 7, height: 9)
                                ForEach(0..<4, id: \.self) { _ in
                                    Circle().fill(theme.ink3.opacity(0.55))
                                        .frame(width: 7, height: 7)
                                }
                            })
                    }
                    .padding(12)
                }
                .frame(height: 118)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                HStack(spacing: 7) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(store.font(15, .bold)).foregroundColor(theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.78)
                        Text(subtitle)
                            .font(store.font(12)).foregroundColor(theme.ink2)
                            .lineLimit(1).minimumScaleFactor(0.78)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 21))
                        .foregroundColor(selected ? DS.green600 : theme.ink3)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(selected ? DS.green600.opacity(theme.dark ? 0.22 : 0.10)
                      : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(selected ? DS.green600 : theme.border,
                        lineWidth: selected ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? .isSelected : [])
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
        ["30m": store.tr("٣٠ دقيقة"), "hourly": store.tr("ساعة"), "2h": store.tr("ساعتين")][store.salawatRepeat] ?? store.tr("ساعة")
    }
    private var languageName: String {
        ["ar": store.tr("العربية"), "en": "English", "tr": "Türkçe", "fr": "Français"][store.lang] ?? store.tr("العربية")
    }

    private func group<Content: View>(_ title: String, _ icon: String,
                                      _ gradientStart: Color, _ gradientEnd: Color,
                                      _ count: String, _ theme: Theme,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [gradientStart, gradientEnd],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.white.opacity(0.35), lineWidth: 1))
                        .shadow(color: gradientEnd.opacity(0.38), radius: 8, y: 4)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                }
                .frame(width: 36, height: 36)
                Text(title).font(store.font(15.5, .bold)).foregroundColor(theme.ink)
                LinearGradient(colors: [theme.border, .clear],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(height: 1)
                Text(count).font(store.font(11.5, .bold)).foregroundColor(theme.ink3)
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(Capsule().fill(theme.surface2)
                        .overlay(Capsule().stroke(theme.border, lineWidth: 1)))
            }
            .padding(.horizontal, 2)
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
            IconTile(icon: icon, color: color, size: 40, pressMotion: true)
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
            IconTile(icon: icon, color: color, size: 40, pressMotion: true)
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
            IconTile(icon: icon, color: color, size: 40, pressMotion: true)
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
                IconTile(icon: icon, color: color, size: 40, pressMotion: true)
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
        let parts = mountainTimeParts(store.timeString(next.1))
        let remaining = max(0, 5 - Prayer.allCases.filter { $0.isPrayer && store.prayed($0) }.count)
        return VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "mountain.2.fill").foregroundColor(DS.green700)
                    Text(store.tr("فجر الجبل")).font(store.font(15, .bold))
                        .foregroundColor(theme.ink)
                    Spacer()
                    Text(store.tr("جديد")).font(store.font(11, .bold))
                        .foregroundColor(hexColor(0x4A2E05))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(DS.amberLight))
                }
                MountainWidgetFace(timeText: parts.0, periodText: parts.1,
                                   dateText: mountainDateText(),
                                   prayerName: store.t(next.0.rawValue),
                                   remainingPrayers: remaining,
                                   dark: theme.dark)
                    .frame(height: 232)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(theme.border, lineWidth: 1))
                    .shadow(color: Color.black.opacity(theme.dark ? 0.35 : 0.12),
                            radius: 14, y: 7)
                Text(store.tr("ويدجت «فجر الجبل»: الصلاة القادمة فوق الجبل وملخص صلوات اليوم."))
                    .font(store.font(12)).foregroundColor(theme.ink2)
            }
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(store.tr("الصلاة القادمة")).font(store.font(13, .bold))
                        .foregroundColor(DS.amberLight)
                    Text("\(store.t(next.0.rawValue)) · \(store.timeString(next.1))")
                        .font(store.font(22, .bold)).foregroundColor(.white)
                    Text(store.tr(store.cityName)).font(store.font(13)).foregroundColor(.white.opacity(0.85))
                    if store.widgetShowCountdown {
                        Text(store.tr("العدّاد ظاهر في الويدجت")).font(store.font(12))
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
                    Text(store.tr("وِرد اليوم")).font(store.font(13, .bold)).foregroundColor(DS.green700)
                    Text(store.tr("\(Int(store.wardToday() * 100))٪"))
                        .font(store.font(26, .bold)).foregroundColor(theme.ink)
                    DSProgress(value: store.wardToday(), color: DS.green600,
                               track: theme.surface2)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(theme.surface2))
                VStack(alignment: .leading, spacing: 6) {
                    Text(store.tr("السبحة")).font(store.font(13, .bold)).foregroundColor(DS.amber)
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

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
    private var sections: [(String, String, String, Color)] {
        [("sunrise.fill", store.tr("الرئيسية"), store.tr("نور يومك"), DS.amber),
         ("clock.fill", store.tr("المواقيت"), store.tr("صلوات اليوم والقبلة"), DS.green700),
         ("book.fill", store.tr("المصحف"), store.tr("بحث وقراءة ووِرد يومي"), hexColor(0x0B5CAD)),
         ("heart.fill", store.tr("الأذكار"), store.tr("حصنك في الصباح والمساء"), hexColor(0xC75146)),
         ("gearshape.fill", store.tr("الإعدادات"), store.tr("المظهر والحركة والمنبهات"), hexColor(0x5B5EA6))]
    }

    var body: some View {
        let theme = Theme(scheme: scheme)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero(theme)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(store.tr("أقسام فجر")).font(store.font(17, .bold))
                            .foregroundColor(theme.ink)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                            GridItem(.flexible(), spacing: 12)],
                                  spacing: 12) {
                            ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                                VStack(alignment: .leading, spacing: 8) {
                                    IconTile(icon: section.0, color: section.3, size: 40)
                                    Text(section.1).font(store.font(16, .bold))
                                        .foregroundColor(theme.ink)
                                    Text(section.2).font(store.font(12))
                                        .foregroundColor(theme.ink2)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .dsCard(theme, radius: 22)
                            }
                        }
                    }
                    infoCard(store.tr("عن فجر"),
                             store.tr("مواقيت محسوبة فلكيًا على جهازك، مصحف كامل ١١٤ سورة و٦٢٣٦ آية، أذكار بعدّادات، قبلة حقيقية، ويدجتات، واستوديو فيديو عمودي."),
                             theme)
                    infoCard(store.tr("من الحزم، لا من فراغ"),
                             store.tr("Material 3 · Apple HIG · Lucide · GSAP · Embla · Emil Kowalski · Impeccable · Magic UI · React Bits · Animate UI · Liquid Glass React · Motion · bezier-easing — أعيد تنفيذ أنماطها أصليًا في SwiftUI. حزم React ‏(cmdk وSonner وNumberFlow وAffectUI وdnd-kit) نُفّذت أنماطها بمكوّنات نظام فجر لا بحزمها الأصلية، وواجهة Liquid Glass تستخدم تأثير Apple الأصلي على iOS 26."),
                             theme)
                    infoCard(store.tr("الخصوصية"),
                             store.tr("كل بياناتك على جهازك: المواقيت تُحسب محليًا، والموقع يُستخدم فقط لحساب المواقيت والقبلة ولا يُرسل لأي خادم."),
                             theme)
                    VStack(spacing: 4) {
                        Text(store.tr("الحقوق محفوظة للمبرمج علاء عبد السلام"))
                            .font(store.font(14, .bold)).foregroundColor(theme.ink)
                        Text(store.tr("صُنع بحب ليكون رفيقك كل يوم"))
                            .font(store.font(12)).foregroundColor(theme.ink2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .padding(20)
            }
            .background(theme.bg)
            .navigationTitle(store.tr("حول فجر"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.tr("تم")) { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, store.lang == "ar" ? .rightToLeft : .leftToRight)
    }

    private func hero(_ theme: Theme) -> some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [DS.green950, DS.green700, DS.amber],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(DS.amberLight.opacity(0.85))
                .frame(width: 92, height: 92).offset(x: 210, y: -58)
            Circle().stroke(Color.white.opacity(0.35), lineWidth: 1.5)
                .frame(width: 150, height: 150).offset(x: 182, y: -86)
            Circle().stroke(Color.white.opacity(0.18), lineWidth: 1.5)
                .frame(width: 220, height: 220).offset(x: 148, y: -120)
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.16))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.white.opacity(0.4), lineWidth: 1))
                        .frame(width: 72, height: 72)
                    Text("ف").font(store.ayahFont(38)).foregroundColor(.white)
                }
                Text(store.tr("فجر")).font(store.font(34, .bold)).foregroundColor(.white)
                Text(store.tr("رفيقك من الفجر إلى العشاء"))
                    .font(store.font(15)).foregroundColor(.white.opacity(0.9))
                Text("\(store.tr("الإصدار")) \(version)")
                    .font(store.font(12, .bold)).foregroundColor(hexColor(0x2A1C05))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(DS.amberLight))
            }
            .padding(22)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: DS.green950.opacity(0.3), radius: 16, y: 9)
    }

    private func infoCard(_ title: String, _ body: String, _ theme: Theme) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(store.font(17, .bold)).foregroundColor(theme.ink)
            Text(body).font(store.font(14)).foregroundColor(theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .dsCard(theme, radius: 24)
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
        guard let location = locations.last,
              CLLocationCoordinate2DIsValid(location.coordinate) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.denied = false
            self?.coordinate = location.coordinate
        }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // A transient unknown-location error is not a permission denial.
        let code = (error as? CLError)?.code
        DispatchQueue.main.async { [weak self] in
            if code == .denied { self?.denied = true }
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                self.denied = false
                manager.requestLocation()
            case .denied, .restricted:
                self.denied = true
            case .notDetermined:
                break
            @unknown default:
                break
            }
        }
    }
}
