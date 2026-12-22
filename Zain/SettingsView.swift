import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground(theme: settings.theme)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        header

                        groupHeader(settings.language.t("إعدادات", "Settings", "Ayarlar", "Réglages"))
                        groupCard {
                            menuRow(title: settings.language.t("الموقع والمواقيت والتنبيهات", "Location, Times & Alerts", "Konum, Vakitler ve Bildirimler", "Lieu, horaires et alertes"),
                                    subtitle: settings.language.tr(settings.effectiveCityName),
                                    systemImage: "location.fill",
                                    iconColor: Color(red: 0.98, green: 0.55, blue: 0.18)) { locationPage }
                            rowDivider
                            menuRow(title: settings.language.t("الصلاة على النبي ﷺ", "Salawat upon the Prophet ﷺ", "Peygamber'e salavat ﷺ", "Prière sur le Prophète ﷺ"),
                                    subtitle: settings.salawatEnabled
                                        ? settings.language.t("مفعّل · كل \(settings.salawatIntervalMinutes) دقيقة", "On · every \(settings.salawatIntervalMinutes) min", "Açık · \(settings.salawatIntervalMinutes) dk", "Activé · \(settings.salawatIntervalMinutes) min")
                                        : settings.language.t("غير مفعّل · اختياري", "Off · optional", "Kapalı · isteğe bağlı", "Désactivé · facultatif"),
                                    systemImage: "heart.fill",
                                    iconColor: Color(red: 0.92, green: 0.30, blue: 0.45),
                                    badge: settings.language.t("جديد", "New", "Yeni", "Nouveau")) { salawatPage }
                        }

                        groupHeader(settings.language.t("الشكل", "Appearance", "Görünüm", "Apparence"))
                        groupCard {
                            menuRow(title: settings.language.t("المظهر", "Appearance", "Görünüm", "Apparence"),
                                    subtitle: settings.language.tr(settings.theme.name),
                                    systemImage: "paintpalette.fill",
                                    iconColor: Color(red: 0.62, green: 0.42, blue: 0.95)) { appearancePage }
                            rowDivider
                            menuRow(title: settings.language.t("الخطوط", "Fonts", "Yazı Tipleri", "Polices"),
                                    subtitle: settings.language.tr(settings.fontChoice.name),
                                    systemImage: "textformat",
                                    iconColor: Color(red: 0.20, green: 0.70, blue: 0.55)) { fontsPage }
                        }

                        groupHeader(settings.language.t("عام", "General", "Genel", "Général"))
                        groupCard {
                            menuRow(title: settings.language.t("اللغة", "Language", "Dil", "Langue"),
                                    subtitle: settings.language.name,
                                    systemImage: "globe",
                                    iconColor: Color(red: 0.18, green: 0.52, blue: 0.98)) { languagePage }
                            rowDivider
                            menuRow(title: settings.language.t("الويدجت", "Widgets", "Widget'lar", "Widgets"),
                                    subtitle: settings.language.t("مواقيت، أذكار، تاريخ هجري، ساعة وشحن", "Prayer, adhkar, Hijri, clock & battery", "Vakit, zikir, Hicri, saat ve pil", "Prière, invocations, date, horloge et batterie"),
                                    systemImage: "rectangle.3.group.fill",
                                    iconColor: Color(red: 0.10, green: 0.72, blue: 0.72),
                                    badge: settings.language.t("جديد", "New", "Yeni", "Nouveau")) { widgetsPage }
                        }

                        aboutCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 120)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func groupHeader(_ title: String) -> some View {
        Text(title)
            .font(.title3.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .padding(.bottom, -10)
    }

    private func groupCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .glassCard(theme: settings.theme, cornerRadius: 28)
    }

    private var rowDivider: some View {
        Divider()
            .overlay(Color.white.opacity(0.12))
            .padding(.leading, 74)
            .padding(.trailing, 18)
    }

    private func menuRow<Destination: View>(
        title: String, subtitle: String, systemImage: String,
        iconColor: Color, badge: String? = nil,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink {
            ZStack {
                AppBackground(theme: settings.theme)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) { destination() }
                        .padding(.horizontal, 18)
                        .padding(.top, 18)
                        .padding(.bottom, 120)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(
                        LinearGradient(colors: [iconColor, iconColor.opacity(0.65)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(.white.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: iconColor.opacity(0.5), radius: 8, y: 3)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.black.opacity(0.8))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(settings.theme.gold, in: Capsule())
                        }
                    }
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.60))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.45))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressAnimationStyle())
    }

    // MARK: - قسم الصلاة على النبي (اختياري)

    private var salawatPage: some View {
        VStack(spacing: 18) {
            card(title: settings.language.t("الصلاة على النبي ﷺ", "Salawat upon the Prophet ﷺ", "Peygamber'e salavat ﷺ", "Prière sur le Prophète ﷺ"),
                 systemImage: "heart.fill") {
                Text("اللهم صلِّ وسلِّم على نبينا محمد ﷺ")
                    .font(.system(size: 21, weight: .semibold, design: .serif))
                    .foregroundStyle(settings.theme.gold)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 6)

                Toggle(isOn: $settings.salawatEnabled) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(settings.language.t("تذكير بالصلاة على النبي", "Salawat reminders", "Salavat hatırlatması", "Rappels de prière sur le Prophète"))
                            .fontWeight(.semibold)
                        Text(settings.language.t("اختياري تمامًا، لن تصلك أي تنبيهات إلا إذا فعّلته بنفسك.", "Fully optional — no notifications unless you turn it on.", "Tamamen isteğe bağlıdır.", "Entièrement facultatif."))
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                }
                .tint(settings.theme.gold)

                if settings.salawatEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(settings.language.t("التذكير كل", "Remind every", "Hatırlatma aralığı", "Rappeler toutes les"))
                            .foregroundStyle(.white.opacity(0.75))
                        Picker("", selection: $settings.salawatIntervalMinutes) {
                            Text(settings.language.t("15 دقيقة", "15 min", "15 dk", "15 min")).tag(15)
                            Text(settings.language.t("30 دقيقة", "30 min", "30 dk", "30 min")).tag(30)
                            Text(settings.language.t("ساعة", "1 hour", "1 saat", "1 heure")).tag(60)
                            Text(settings.language.t("ساعتين", "2 hours", "2 saat", "2 heures")).tag(120)
                        }
                        .pickerStyle(.segmented)
                    }

                    Toggle(settings.language.t("ساعات هدوء ليلًا (11م – 6ص)", "Quiet hours at night (11pm–6am)", "Gece sessiz saatler", "Heures silencieuses la nuit"),
                           isOn: $settings.salawatQuietHours)
                        .tint(settings.theme.gold)
                }
            }

            card(title: settings.language.t("عدّاد اليوم", "Today's counter", "Bugünün sayacı", "Compteur du jour"),
                 systemImage: "hand.tap.fill") {
                Button {
                    settings.incrementSalawat()
                } label: {
                    VStack(spacing: 8) {
                        Text("\(settings.salawatTodayCount)")
                            .font(.system(size: 52, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                        Text(settings.language.t("اضغط مع كل صلاة على النبي ﷺ", "Tap with each salawat ﷺ", "Her salavatta dokun ﷺ", "Touchez à chaque prière ﷺ"))
                            .font(.subheadline)
                            .foregroundStyle(settings.theme.gold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(PressAnimationStyle())
                .glassCard(theme: settings.theme, cornerRadius: 24, interactive: true)
            }
        }
    }

    @State private var dayMode = false

    private var appearancePage: some View {
        VStack(spacing: 18) {
            card(title: settings.language.tr("المظهر"), systemImage: "paintpalette.fill") {
                Toggle(isOn: $settings.autoTheme) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(settings.language.tr("تلقائي نفس شكل الجهاز")).fontWeight(.semibold)
                        Text(settings.language.tr("إذا رغبت بالتغيير التلقائي للوضع الليلي حسب إعدادات الجهاز فعّل هذا الخيار."))
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                }
                .tint(settings.theme.gold)

                Toggle(isOn: $settings.singleSectionColor) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(settings.language.tr("لون واحد للأقسام")).fontWeight(.semibold)
                        Text(settings.language.tr("استخدم لونًا واحدًا لأسماء الأقسام في الصفحة الرئيسية، أبيض أو أسود حسب لون الخلفية."))
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                }
                .tint(settings.theme.gold)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(settings.language.tr("اختر خلفية التطبيق"))
                    .font(.title3.bold()).foregroundStyle(.white)
                Text(settings.language.tr("اختر مظهرًا للنهار وآخر لليل، وسيتحوّل التطبيق بينهما تلقائيًا حسب إعدادات جهازك."))
                    .font(.subheadline).foregroundStyle(.white.opacity(0.7))

                Picker("", selection: $dayMode) {
                    Text(settings.language.tr("مظهر النهار")).tag(true)
                    Text(settings.language.tr("مظهر الليل")).tag(false)
                }
                .pickerStyle(.segmented)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 20) {
                ForEach(AppTheme.allCases) { theme in
                    ThemePreview(theme: theme, selected: settings.theme == theme, dayMode: dayMode) {
                        withAnimation(.snappy) { settings.theme = theme }
                    }
                }
            }

            appearanceFontCard
        }
    }

    private var appearanceFontCard: some View {
        card(title: settings.language.tr("حجم خط الأذكار"), systemImage: "textformat.size") {
            HStack {
                Text(settings.language.tr("الحجم")).foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text("\(Int(settings.adhkarFontSize))").monospacedDigit().foregroundStyle(.white.opacity(0.75))
            }
            Slider(value: $settings.adhkarFontSize, in: 17...30, step: 1)
                .tint(settings.theme.gold)
            Text(settings.language.tr("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"))
                .font(.system(size: settings.adhkarFontSize, design: .serif))
                .foregroundStyle(.white)
        }
    }

    private var locationPage: some View {
        VStack(spacing: 18) {
            locationCard
            calculationCard
            notificationsCard
        }
    }

    private var widgetsPage: some View {
        VStack(spacing: 18) {
            card(title: settings.language.tr("ويدجت زيـن"), systemImage: "rectangle.3.group.fill") {
                Text(settings.language.tr("أربعة ويدجت مميزة لشاشتك الرئيسية وشاشة القفل، بتتحدث لوحدها من غير ما تفتح التطبيق."))
                    .font(.subheadline).foregroundStyle(.white.opacity(0.8)).lineSpacing(5)
            }

            widgetPreview(title: settings.language.tr("مواقيت الصلاة"), subtitle: settings.language.tr("الصلاة القادمة والعدّاد + مواقيت اليوم كاملة"),
                          systemImage: "moon.stars.fill",
                          colors: [Color(red: 0.02, green: 0.14, blue: 0.12), Color(red: 0.03, green: 0.25, blue: 0.20)],
                          lines: [settings.language.tr("الصلاة القادمة"), settings.language.tr("المغرب"), settings.language.tr("متبقي ٠١:٢٣:٤٥")])
            widgetPreview(title: settings.language.tr("ذكر اليوم"), subtitle: settings.language.tr("ذكر متجدد كل ساعة من أذكار الصباح والمساء"),
                          systemImage: "book.fill",
                          colors: [Color(red: 0.10, green: 0.04, blue: 0.22), Color(red: 0.28, green: 0.12, blue: 0.48)],
                          lines: [settings.language.tr("أذكار المساء"), settings.language.tr("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")])
            widgetPreview(title: settings.language.tr("التاريخ الهجري"), subtitle: settings.language.tr("التاريخ الهجري والميلادي بتصميم أسود وذهبي"),
                          systemImage: "calendar",
                          colors: [Color.black, Color(red: 0.10, green: 0.08, blue: 0.04)],
                          lines: [settings.language.tr("التاريخ الهجري"), settings.language.tr("١ رجب ١٤٤٨ هـ")])

            widgetPreview(title: settings.language.t("الساعة والشحن", "Clock & Battery", "Saat ve Pil", "Horloge et batterie"),
                          subtitle: settings.language.t("ساعة أنيقة مع نسبة شحن البطارية والصلاة القادمة", "Elegant clock with battery percentage and next prayer", "Pil yüzdesi ve sonraki namaz ile zarif saat", "Horloge élégante avec batterie et prochaine prière"),
                          systemImage: "clock.fill",
                          colors: [Color(red: 0.03, green: 0.05, blue: 0.16), Color(red: 0.10, green: 0.10, blue: 0.32)],
                          lines: [settings.language.t("الساعة والشحن", "Clock & Battery", "Saat ve Pil", "Horloge et batterie"), "10:24", settings.language.t("الشحن ٨٥٪", "Battery 85%", "Pil %85", "Batterie 85 %")])

            card(title: settings.language.tr("إزاي تضيف الويدجت؟"), systemImage: "plus.circle.fill") {
                ForEach(Array([
                    settings.language.tr("اضغط مطولًا على مكان فاضي في الشاشة الرئيسية."),
                    settings.language.tr("اضغط علامة + فوق الشاشة."),
                    settings.language.tr("ابحث عن «زيـن» واختر الويدجت والحجم اللي يعجبك."),
                    settings.language.tr("اضغط «إضافة الويدجت» وحركه للمكان المناسب.")
                ].enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.caption.bold()).foregroundStyle(.black)
                            .frame(width: 24, height: 24)
                            .background(settings.theme.gold, in: Circle())
                        Text(step).foregroundStyle(.white.opacity(0.9))
                        Spacer()
                    }
                }
                Text(settings.language.tr("لشاشة القفل: اضغط مطولًا على شاشة القفل ← تخصيص ← إضافة ويدجت ← زيـن."))
                    .font(.caption).foregroundStyle(.white.opacity(0.65))
            }
        }
    }

    private func widgetPreview(title: String, subtitle: String, systemImage: String,
                               colors: [Color], lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.title3).foregroundStyle(settings.theme.gold)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundStyle(.white)
                    Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.65))
                }
                Spacer()
            }
            VStack(alignment: .leading, spacing: 7) {
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.system(size: line == lines.last ? 22 : 15,
                                      weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 26, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(settings.theme.gold.opacity(0.4), lineWidth: 1)
            )
        }
        .padding(18)
        .glassCard(theme: settings.theme, cornerRadius: 24)
    }

    private var languagePage: some View {
        card(title: settings.language.t("اللغة", "Language", "Dil", "Langue"), systemImage: "globe") {
            ForEach(AppLanguage.allCases) { lang in
                Button {
                    withAnimation(.snappy) { settings.language = lang }
                } label: {
                    HStack {
                        Text(lang.name).foregroundStyle(.white)
                        Spacer()
                        if settings.language == lang {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(settings.theme.gold)
                        }
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressAnimationStyle())
            }
        }
    }

    private var fontsPage: some View {
        card(title: settings.language.t("الخطوط", "Fonts", "Yazı Tipleri", "Polices"), systemImage: "textformat") {
            ForEach(AppFont.allCases) { font in
                Button {
                    withAnimation(.snappy) { settings.fontChoice = font }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(settings.language.tr(font.name))
                                .font(.system(size: 17, weight: .semibold, design: font.design))
                                .foregroundStyle(.white)
                            Text(settings.language.tr("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ · Zain 123"))
                                .font(.system(size: 15, design: font.design))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        Spacer()
                        if settings.fontChoice == font {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(settings.theme.gold)
                        }
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressAnimationStyle())
            }
        }
    }

    private var header: some View {
        ZStack {
            Text(settings.language.t("الإعدادات", "Settings", "Ayarlar", "Réglages"))
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            HStack {
                Image(systemName: "moon.stars.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(settings.theme.gold)
                    .frame(width: 44, height: 44)
                    .glassCard(theme: settings.theme, cornerRadius: 999, interactive: true)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
        }
        .padding(.top, 10)
    }

    // MARK: - الموقع

    private var locationCard: some View {
        card(title: settings.language.tr("الموقع"), systemImage: "location.fill") {
            Toggle(settings.language.tr("استخدام موقعي الحالي"), isOn: $settings.useDeviceLocation)
                .tint(settings.theme.gold)
                .onChange(of: settings.useDeviceLocation) { _, enabled in
                    if enabled { locationManager.requestLocation() }
                }

            if settings.useDeviceLocation {
                HStack {
                    Text(settings.language.tr("المدينة الحالية"))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text(settings.language.tr(settings.effectiveCityName))
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                }
                if !locationManager.isAuthorized {
                    Button(settings.language.tr("السماح بالوصول للموقع")) {
                        locationManager.requestLocation()
                    }
                    .foregroundStyle(settings.theme.gold)
                    .font(.subheadline.weight(.semibold))
                }
            } else {
                HStack {
                    Text(settings.language.tr("المدينة"))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Picker(settings.language.tr("المدينة"), selection: $settings.manualCity) {
                        ForEach(CityPreset.all) { city in
                            Text(settings.language.tr(city.name)).tag(city)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(settings.theme.gold)
                }
            }
        }
    }

    // MARK: - طريقة الحساب

    private var calculationCard: some View {
        card(title: settings.language.tr("حساب المواقيت"), systemImage: "function") {
            VStack(alignment: .leading, spacing: 8) {
                Text(settings.language.tr("طريقة الحساب"))
                    .foregroundStyle(.white.opacity(0.75))
                Picker(settings.language.tr("طريقة الحساب"), selection: $settings.method) {
                    ForEach(CalculationMethod.allCases) { method in
                        Text(settings.language.tr(method.name)).tag(method)
                    }
                }
                .pickerStyle(.menu)
                .tint(settings.theme.gold)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(settings.language.tr("مذهب العصر"))
                    .foregroundStyle(.white.opacity(0.75))
                Picker(settings.language.tr("مذهب العصر"), selection: $settings.madhab) {
                    ForEach(AsrMadhab.allCases) { madhab in
                        Text(settings.language.tr(madhab.name)).tag(madhab)
                    }
                }
                .pickerStyle(.menu)
                .tint(settings.theme.gold)
            }
        }
    }

    // MARK: - التنبيهات

    private var notificationsCard: some View {
        card(title: settings.language.tr("التنبيهات"), systemImage: "bell.fill") {
            Toggle(settings.language.tr("تنبيهات الصلوات"), isOn: $settings.notificationsEnabled)
                .tint(settings.theme.gold)

            if settings.notificationsEnabled {
                VStack(alignment: .leading, spacing: 8) {
                    Text(settings.language.tr("التنبيه قبل الأذان"))
                        .foregroundStyle(.white.opacity(0.75))
                    Picker(settings.language.tr("قبل الأذان"), selection: $settings.notifyMinutesBefore) {
                        Text(settings.language.tr("عند الأذان")).tag(0)
                        Text(settings.language.tr("قبل 5 دقائق")).tag(5)
                        Text(settings.language.tr("قبل 10 دقائق")).tag(10)
                        Text(settings.language.tr("قبل 15 دقيقة")).tag(15)
                    }
                    .pickerStyle(.menu)
                    .tint(settings.theme.gold)
                }

                ForEach(Prayer.allCases.filter(\.isPrayer)) { prayer in
                    Toggle(settings.language.tr("تنبيه") + " " + settings.language.tr(prayer.name), isOn: Binding(
                        get: { settings.alertEnabled(for: prayer) },
                        set: { settings.setAlert($0, for: prayer) }
                    ))
                    .tint(settings.theme.gold)
                }
            }

            Toggle(settings.language.tr("تذكير أذكار الصباح والمساء"), isOn: $settings.adhkarRemindersEnabled)
                .tint(settings.theme.gold)
        }
    }

    // MARK: - المظهر

    private var appearanceCard: some View {
        card(title: settings.language.tr("المظهر"), systemImage: "paintpalette.fill") {
            Text(settings.language.tr("لون التطبيق"))
                .foregroundStyle(.white.opacity(0.75))

            HStack(spacing: 10) {
                ForEach(AppTheme.allCases) { theme in
                    Button {
                        withAnimation(.snappy) { settings.theme = theme }
                    } label: {
                        VStack(spacing: 7) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: theme.gradientColors + [theme.accent],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 46, height: 46)
                                if settings.theme == theme {
                                    Image(systemName: "checkmark")
                                        .font(.headline.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .overlay(
                                Circle().stroke(
                                    settings.theme == theme ? settings.theme.gold : Color.white.opacity(0.25),
                                    lineWidth: settings.theme == theme ? 3 : 1
                                )
                            )
                            Text(settings.language.tr(theme.name))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(PressAnimationStyle())
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(settings.language.tr("حجم خط الأذكار"))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text("\(Int(settings.adhkarFontSize))")
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.75))
                }
                Slider(value: $settings.adhkarFontSize, in: 17...30, step: 1)
                    .tint(settings.theme.gold)
                Text(settings.language.tr("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"))
                    .font(.system(size: settings.adhkarFontSize, design: .serif))
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - عن التطبيق

    private var aboutCard: some View {
        card(title: settings.language.tr("عن زيـن"), systemImage: "moon.stars.fill") {
            Text(settings.language.tr("زيـن | Zain — رفيقك اليومي للصلاة والذكر. المواقيت تُحسب فلكيًا على جهازك دون الحاجة للإنترنت، ولا يجمع التطبيق أي بيانات عنك."))
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.8))
                .lineSpacing(6)

            HStack {
                Text(settings.language.tr("الإصدار"))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text("1.1")
                    .foregroundStyle(.white)
            }

            Text(settings.language.tr("الأذكار مختارات من «حصن المسلم». يُرجى التحقق من مواقيت مسجدك المحلي عند الاختلاف."))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))

            Divider()
                .overlay(settings.theme.gold.opacity(0.35))

            VStack(spacing: 6) {
                Image(systemName: "moon.stars.fill")
                    .font(.title3)
                    .foregroundStyle(settings.theme.gold)

                Text(settings.language.tr("الحقوق محفوظة للمبرمج"))
                    .font(.system(size: 15, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.85))

                Text(settings.language.tr("علاء عبد السلام"))
                    .font(.system(size: 27, weight: .bold, design: .serif))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.98, green: 0.85, blue: 0.52),
                                Color(red: 0.85, green: 0.64, blue: 0.28),
                                Color(red: 0.98, green: 0.88, blue: 0.60)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: settings.theme.gold.opacity(0.45), radius: 8, x: 0, y: 2)

                Text("© 2026")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }

    private func card<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundStyle(settings.theme.gold)
            content()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(theme: settings.theme, cornerRadius: 24)
    }
}


struct ThemePreview: View {
    @EnvironmentObject private var settings: AppSettings
    let theme: AppTheme
    let selected: Bool
    let dayMode: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(LinearGradient(
                            colors: dayMode
                                ? theme.gradientColors.map { $0.opacity(0.55) } + [Color.white.opacity(0.85)]
                                : theme.gradientColors,
                            startPoint: .topLeading, endPoint: .bottomTrailing))

                    VStack(spacing: 10) {
                        Capsule().fill(.white.opacity(0.85)).frame(width: 34, height: 5)
                        VStack(spacing: 6) {
                            Capsule().fill(.white.opacity(0.9)).frame(height: 7)
                            Capsule().fill(.white.opacity(0.55)).frame(height: 7).padding(.horizontal, 18)
                            Capsule().fill(theme.accent).frame(width: 44, height: 6)
                        }
                        ForEach(0..<2, id: \.self) { _ in
                            HStack(spacing: 8) {
                                VStack(spacing: 5) {
                                    Capsule().fill(.white.opacity(0.8)).frame(height: 6)
                                    Capsule().fill(.white.opacity(0.45)).frame(height: 6)
                                }
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(theme.accent)
                                    .frame(width: 24, height: 24)
                            }
                            .padding(10)
                            .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                        }
                        Spacer(minLength: 0)
                        HStack(spacing: 16) {
                            ForEach(0..<4, id: \.self) { _ in
                                Circle().fill(.white.opacity(0.7)).frame(width: 6, height: 6)
                            }
                        }
                    }
                    .padding(16)

                    if selected {
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.black)
                            .frame(width: 26, height: 26)
                            .background(theme.gold, in: Circle())
                            .padding(10)
                    }
                }
                .frame(height: 240)
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(selected ? Color.green : Color.white.opacity(0.18),
                                lineWidth: selected ? 3 : 1)
                )

                Text(settings.language.tr(theme.name))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(PressAnimationStyle())
    }
}
