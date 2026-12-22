import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    PageHeader(title: lang.tr("الإعدادات"), theme: theme)
                        .padding(.top, 12)

                    group(title: lang.t("العبادة", "Worship", "İbadet", "Culte")) {
                        navRow(icon: "location.fill", color: .orange,
                               title: lang.tr("الموقع والمواقيت والتنبيهات"),
                               subtitle: lang.tr(settings.effectiveCityName) + " • " + lang.tr(settings.method.name)) {
                            LocationSettingsPage()
                        }
                        divider
                        navRow(icon: "heart.fill", color: Color(red: 0.92, green: 0.38, blue: 0.50),
                               title: lang.t("الصلاة على النبي ﷺ", "Salawat upon the Prophet ﷺ",
                                             "Peygamber'e Salavat ﷺ", "Salawat sur le Prophète ﷺ"),
                               subtitle: settings.salawatEnabled
                                   ? lang.t("مفعّلة — كل \(settings.salawatIntervalMinutes) دقيقة",
                                            "On — every \(settings.salawatIntervalMinutes) min",
                                            "Açık — her \(settings.salawatIntervalMinutes) dk",
                                            "Activé — toutes les \(settings.salawatIntervalMinutes) min")
                                   : lang.t("اختياري — غير مفعّل", "Optional — off",
                                            "İsteğe bağlı — kapalı", "Optionnel — désactivé")) {
                            SalawatSettingsPage()
                        }
                    }

                    group(title: lang.t("الشكل", "Appearance", "Görünüm", "Apparence")) {
                        navRow(icon: "paintpalette.fill", color: theme.accent,
                               title: lang.tr("المظهر"),
                               subtitle: lang.tr(theme.name)) {
                            AppearanceSettingsPage()
                        }
                        divider
                        navRow(icon: "textformat", color: .purple,
                               title: lang.tr("الخطوط"),
                               subtitle: lang.tr(settings.fontChoice.name)) {
                            FontSettingsPage()
                        }
                        divider
                        navRow(icon: "square.grid.2x2.fill", color: .teal,
                               title: lang.tr("الويدجت"),
                               subtitle: lang.tr("مواقيت، أذكار، تاريخ هجري")) {
                            WidgetSettingsPage()
                        }
                    }

                    group(title: lang.t("عام", "General", "Genel", "Général")) {
                        navRow(icon: "globe", color: .blue,
                               title: lang.tr("اللغة"),
                               subtitle: settings.language.name) {
                            LanguageSettingsPage()
                        }
                        divider
                        navRow(icon: "info.circle.fill", color: .gray,
                               title: lang.tr("عن زيـن"),
                               subtitle: lang.tr("الإصدار") + " 2.0") {
                            AboutPage()
                        }
                    }

                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.gold)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 118)
            }
            .navigationBarHidden(true)
        }
    }

    private var divider: some View {
        Divider().opacity(0.35).padding(.leading, 58)
    }

    private func group<Content: View>(title: String,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(settings.singleSectionColor ? Color.primary : theme.gold)
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                content()
            }
            .padding(.vertical, 6)
            .glassSurface(radius: 26)
        }
    }

    private func navRow<Destination: View>(icon: String, color: Color,
                                           title: String, subtitle: String,
                                           @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(LinearGradient(colors: [color, color.opacity(0.72)],
                                                 startPoint: .top, endPoint: .bottom))
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressAnimationStyle())
    }
}

// MARK: - هيكل صفحة إعدادات فرعية

struct SettingsPage<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            AppBackground(theme: settings.effectiveTheme(dark: scheme == .dark))
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    content
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 118)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.vertical, 6)
            .glassSurface(radius: 26)
    }
}

struct CardDivider: View {
    var body: some View {
        Divider().opacity(0.35).padding(.leading, 16)
    }
}

// MARK: - المظهر والثيمات

struct AppearanceSettingsPage: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    @State private var editingDay = true

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        SettingsPage(title: lang.tr("المظهر")) {
            SettingsCard {
                Toggle(isOn: $settings.autoTheme) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.tr("تلقائي نفس شكل الجهاز"))
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(lang.tr("إذا رغبت بالتغيير التلقائي للوضع الليلي حسب إعدادات الجهاز فعّل هذا الخيار."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(theme.accent)
                .padding(16)
                CardDivider()
                Toggle(isOn: $settings.singleSectionColor) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.tr("لون واحد للأقسام"))
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(lang.tr("استخدم لونًا واحدًا لأسماء الأقسام في الصفحة الرئيسية، أبيض أو أسود حسب لون الخلفية."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(theme.accent)
                .padding(16)
            }

            if settings.autoTheme {
                Picker("", selection: $editingDay) {
                    Text(lang.tr("مظهر النهار")).tag(true)
                    Text(lang.tr("مظهر الليل")).tag(false)
                }
                .pickerStyle(.segmented)

                Text(lang.tr("اختر مظهرًا للنهار وآخر لليل، وسيتحوّل التطبيق بينهما تلقائيًا حسب إعدادات جهازك."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(lang.tr("اختر خلفية التطبيق"))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
            }

            themeGrid
        }
    }

    private var selectedTheme: AppTheme {
        if settings.autoTheme {
            return editingDay ? settings.dayTheme : settings.nightTheme
        }
        return settings.theme
    }

    private func select(_ chosen: AppTheme) {
        haptic()
        withAnimation(.snappy) {
            if settings.autoTheme {
                if editingDay {
                    settings.dayTheme = chosen
                } else {
                    settings.nightTheme = chosen
                }
            } else {
                settings.theme = chosen
            }
        }
    }

    private var themeGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                  spacing: 14) {
            ForEach(AppTheme.allCases) { item in
                Button {
                    select(item)
                } label: {
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(LinearGradient(colors: item.deepSky,
                                                     startPoint: .top, endPoint: .bottom))
                            VStack(spacing: 5) {
                                Image(systemName: "moon.stars.fill")
                                    .font(.title3)
                                    .foregroundStyle(item.gold)
                                Capsule().fill(.white.opacity(0.28))
                                    .frame(width: 44, height: 7)
                                Capsule().fill(.white.opacity(0.16))
                                    .frame(width: 32, height: 7)
                            }
                            if selectedTheme == item {
                                VStack {
                                    HStack {
                                        Spacer()
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.title3)
                                            .foregroundStyle(.white, item.accent)
                                    }
                                    Spacer()
                                }
                                .padding(7)
                            }
                        }
                        .frame(height: 104)
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(selectedTheme == item ? item.gold : .white.opacity(0.18),
                                        lineWidth: selectedTheme == item ? 2.5 : 1)
                        }
                        Text(lang.tr(item.name))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                .buttonStyle(PressAnimationStyle())
            }
        }
    }
}

// MARK: - الموقع والمواقيت والتنبيهات

struct LocationSettingsPage: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager
    @Environment(\.colorScheme) private var scheme

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        SettingsPage(title: lang.tr("الموقع والمواقيت والتنبيهات")) {
            SectionTitle(text: lang.tr("الموقع"), theme: theme)
            SettingsCard {
                Toggle(isOn: Binding(
                    get: { settings.useDeviceLocation },
                    set: { value in
                        settings.useDeviceLocation = value
                        if value { locationManager.requestLocation() }
                    })) {
                    Text(lang.tr("استخدام موقعي الحالي"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                }
                .tint(theme.accent)
                .padding(16)

                CardDivider()
                HStack {
                    Text(lang.tr("المدينة الحالية"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(lang.tr(settings.effectiveCityName))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.gold)
                }
                .padding(16)

                if locationManager.isDenied && settings.useDeviceLocation {
                    CardDivider()
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label(lang.tr("السماح بالوصول للموقع"), systemImage: "location.slash.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressAnimationStyle())
                }
            }

            SectionTitle(text: lang.tr("المدينة"), theme: theme)
            SettingsCard {
                ForEach(Array(CityPreset.all.enumerated()), id: \.element.id) { index, city in
                    Button {
                        haptic()
                        settings.manualCity = city
                        settings.useDeviceLocation = false
                    } label: {
                        HStack {
                            Text(lang.tr(city.name))
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                            if !settings.useDeviceLocation && settings.manualCity == city {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(theme.accent)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressAnimationStyle())
                    if index < CityPreset.all.count - 1 {
                        CardDivider()
                    }
                }
            }

            SectionTitle(text: lang.tr("حساب المواقيت"), theme: theme)
            SettingsCard {
                menuRow(title: lang.tr("طريقة الحساب"),
                        value: lang.tr(settings.method.name)) {
                    ForEach(CalculationMethod.allCases) { method in
                        Button(lang.tr(method.name)) { settings.method = method }
                    }
                }
                CardDivider()
                menuRow(title: lang.tr("مذهب العصر"),
                        value: lang.tr(settings.madhab.name)) {
                    ForEach(AsrMadhab.allCases) { madhab in
                        Button(lang.tr(madhab.name)) { settings.madhab = madhab }
                    }
                }
            }

            SectionTitle(text: lang.tr("التنبيهات"), theme: theme)
            SettingsCard {
                Toggle(isOn: $settings.notificationsEnabled) {
                    Text(lang.tr("تنبيهات الصلوات"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                }
                .tint(theme.accent)
                .padding(16)

                if settings.notificationsEnabled {
                    CardDivider()
                    menuRow(title: lang.tr("التنبيه قبل الأذان"),
                            value: beforeText(settings.notifyMinutesBefore)) {
                        ForEach([0, 5, 10, 15], id: \.self) { minutes in
                            Button(beforeText(minutes)) {
                                settings.notifyMinutesBefore = minutes
                            }
                        }
                    }
                    ForEach(Prayer.allCases.filter(\.isPrayer)) { prayer in
                        CardDivider()
                        Toggle(isOn: Binding(
                            get: { settings.alertEnabled(for: prayer) },
                            set: { settings.setAlert($0, for: prayer) })) {
                            Label(lang.tr(prayer.name), systemImage: prayer.systemImage)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                        }
                        .tint(theme.accent)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }

                CardDivider()
                Toggle(isOn: $settings.adhkarRemindersEnabled) {
                    Text(lang.tr("تذكير أذكار الصباح والمساء"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                }
                .tint(theme.accent)
                .padding(16)
            }
        }
    }

    private func beforeText(_ minutes: Int) -> String {
        switch minutes {
        case 0: return lang.tr("عند الأذان")
        case 5: return lang.tr("قبل 5 دقائق")
        case 10: return lang.tr("قبل 10 دقائق")
        default: return lang.tr("قبل 15 دقيقة")
        }
    }

    private func menuRow<Content: View>(title: String, value: String,
                                        @ViewBuilder menu: () -> Content) -> some View {
        Menu {
            menu()
        } label: {
            HStack {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.gold)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
    }
}

// MARK: - الصلاة على النبي (اختياري)

struct SalawatSettingsPage: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        SettingsPage(title: lang.t("الصلاة على النبي ﷺ", "Salawat ﷺ", "Salavat ﷺ", "Salawat ﷺ")) {
            VStack(spacing: 10) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Color(red: 0.92, green: 0.38, blue: 0.50))
                Text("اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ")
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary)
                Text(lang.t("التفعيل اختياري تمامًا، ومغلق افتراضيًا. عند تفعيله يصلك تذكير هادئ بالصلاة على النبي بالفترة التي تختارها.",
                            "Completely optional and off by default. When enabled, you get a gentle reminder at the interval you choose.",
                            "Tamamen isteğe bağlı ve varsayılan olarak kapalı. Açarsanız seçtiğiniz aralıkta nazik bir hatırlatma alırsınız.",
                            "Entièrement optionnel et désactivé par défaut. Activé, vous recevez un rappel doux à l'intervalle choisi."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(22)
            .glassSurface(radius: 28, tint: Color(red: 0.92, green: 0.38, blue: 0.50))

            SettingsCard {
                Toggle(isOn: $settings.salawatEnabled) {
                    Text(lang.t("تفعيل التذكير", "Enable reminders",
                                "Hatırlatmaları aç", "Activer les rappels"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                }
                .tint(theme.accent)
                .padding(16)

                if settings.salawatEnabled {
                    CardDivider()
                    Menu {
                        ForEach([15, 30, 60, 120], id: \.self) { minutes in
                            Button(intervalText(minutes)) {
                                settings.salawatIntervalMinutes = minutes
                            }
                        }
                    } label: {
                        HStack {
                            Text(lang.t("كل", "Every", "Her", "Toutes les"))
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(intervalText(settings.salawatIntervalMinutes))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.gold)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .contentShape(Rectangle())
                    }
                    CardDivider()
                    Toggle(isOn: $settings.salawatQuietHours) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang.t("ساعات هدوء ليلية", "Night quiet hours",
                                        "Gece sessiz saatler", "Heures calmes la nuit"))
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Text(lang.t("لا تذكير من 11 مساءً إلى 6 صباحًا",
                                        "No reminders 11 PM – 6 AM",
                                        "23.00–06.00 arası hatırlatma yok",
                                        "Aucun rappel de 23 h à 6 h"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(theme.accent)
                    .padding(16)
                }
            }

            Button {
                haptic(.medium)
                settings.incrementSalawat()
            } label: {
                HStack {
                    Text(lang.t("صلاتي على النبي اليوم", "My salawat today",
                                "Bugünkü salavatım", "Mes salawat aujourd'hui"))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(settings.salawatTodayCount)")
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(theme.gold)
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(theme.accent)
                }
                .padding(18)
                .glassSurface(radius: 26, interactive: true)
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private func intervalText(_ minutes: Int) -> String {
        switch minutes {
        case 15: return lang.t("15 دقيقة", "15 minutes", "15 dakika", "15 minutes")
        case 30: return lang.t("30 دقيقة", "30 minutes", "30 dakika", "30 minutes")
        case 60: return lang.t("ساعة", "1 hour", "1 saat", "1 heure")
        default: return lang.t("ساعتين", "2 hours", "2 saat", "2 heures")
        }
    }
}

// MARK: - اللغة

struct LanguageSettingsPage: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }

    var body: some View {
        SettingsPage(title: settings.language.tr("اللغة")) {
            SettingsCard {
                ForEach(Array(AppLanguage.allCases.enumerated()), id: \.element.id) { index, language in
                    Button {
                        haptic()
                        withAnimation(.snappy) { settings.language = language }
                    } label: {
                        HStack {
                            Text(language.name)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                            if settings.language == language {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(theme.accent)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressAnimationStyle())
                    if index < AppLanguage.allCases.count - 1 {
                        CardDivider()
                    }
                }
            }
        }
    }
}

// MARK: - الخطوط

struct FontSettingsPage: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    @State private var sliderValue: Double = 21

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        SettingsPage(title: lang.tr("الخطوط")) {
            SettingsCard {
                ForEach(Array(AppFont.allCases.enumerated()), id: \.element.id) { index, font in
                    Button {
                        haptic()
                        settings.fontChoice = font
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.tr(font.name))
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                                    .font(.system(size: 17, design: font.design))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if settings.fontChoice == font {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(theme.accent)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressAnimationStyle())
                    if index < AppFont.allCases.count - 1 {
                        CardDivider()
                    }
                }
            }

            SectionTitle(text: lang.tr("حجم خط الأذكار"), theme: theme)
            VStack(spacing: 14) {
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(.system(size: sliderValue, design: settings.fontChoice.design))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                HStack(spacing: 12) {
                    Text("A").font(.caption).foregroundStyle(.secondary)
                    Slider(value: $sliderValue, in: 16...30, step: 1) { editing in
                        if !editing {
                            settings.adhkarFontSize = sliderValue
                        }
                    }
                    .tint(theme.accent)
                    Text("A").font(.title3).foregroundStyle(.secondary)
                }
            }
            .padding(18)
            .glassSurface(radius: 26)
            .onAppear { sliderValue = settings.adhkarFontSize }
        }
    }
}

// MARK: - الويدجت

struct WidgetSettingsPage: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        SettingsPage(title: lang.tr("الويدجت")) {
            Text(lang.tr("أربعة ويدجت مميزة لشاشتك الرئيسية وشاشة القفل، بتتحدث لوحدها من غير ما تفتح التطبيق."))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            widgetPreview(icon: "clock.fill",
                          title: lang.t("ساعة وشحن", "Clock & Battery", "Saat ve Pil", "Horloge et batterie"),
                          subtitle: lang.t("ساعة رقمية شفافة ليكود جلاس مع نسبة الشحن والصلاة القادمة",
                                           "Transparent Liquid Glass digital clock with battery and next prayer",
                                           "Pil ve sonraki namaz ile şeffaf Liquid Glass dijital saat",
                                           "Horloge numérique Liquid Glass transparente avec batterie et prochaine prière"))
            widgetPreview(icon: "moon.stars.fill",
                          title: lang.tr("مواقيت الصلاة"),
                          subtitle: lang.tr("الصلاة القادمة والعدّاد + مواقيت اليوم كاملة"))
            widgetPreview(icon: "book.fill",
                          title: lang.tr("ذكر اليوم"),
                          subtitle: lang.tr("ذكر متجدد كل ساعة من أذكار الصباح والمساء"))
            widgetPreview(icon: "calendar",
                          title: lang.tr("التاريخ الهجري"),
                          subtitle: lang.tr("التاريخ الهجري والميلادي بتصميم أسود وذهبي"))

            SectionTitle(text: lang.tr("إزاي تضيف الويدجت؟"), theme: theme)
            VStack(alignment: .leading, spacing: 12) {
                step(1, lang.tr("اضغط مطولًا على مكان فاضي في الشاشة الرئيسية."))
                step(2, lang.tr("اضغط علامة + فوق الشاشة."))
                step(3, lang.tr("ابحث عن «زيـن» واختر الويدجت والحجم اللي يعجبك."))
                step(4, lang.tr("اضغط «إضافة الويدجت» وحركه للمكان المناسب."))
                step(5, lang.tr("لشاشة القفل: اضغط مطولًا على شاشة القفل ← تخصيص ← إضافة ويدجت ← زيـن."))
            }
            .padding(18)
            .lightGlass(radius: 26)
        }
    }

    private func widgetPreview(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: theme.deepSky,
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 76, height: 76)
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(theme.gold)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .glassSurface(radius: 26)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.black.opacity(0.75))
                .frame(width: 24, height: 24)
                .background(Circle().fill(theme.gold))
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
            Spacer()
        }
    }
}

// MARK: - عن زيـن

struct AboutPage: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        SettingsPage(title: lang.tr("عن زيـن")) {
            VStack(spacing: 14) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 54, weight: .light))
                    .foregroundStyle(LinearGradient(colors: [theme.gold, theme.accent],
                                                    startPoint: .top, endPoint: .bottom))
                    .frame(width: 116, height: 116)
                    .glassSurface(radius: 58)
                Text("زيـن | Zain")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(lang.tr("الإصدار") + " 2.0")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.gold)
                Text(lang.tr("زيـن | Zain — رفيقك اليومي للصلاة والذكر. المواقيت تُحسب فلكيًا على جهازك دون الحاجة للإنترنت، ولا يجمع التطبيق أي بيانات عنك."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(lang.tr("الأذكار مختارات من «حصن المسلم». يُرجى التحقق من مواقيت مسجدك المحلي عند الاختلاف."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .glassSurface(radius: 30, tint: theme.accent)

            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .font(.headline.weight(.bold))
                .foregroundStyle(theme.gold)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
        }
    }
}
