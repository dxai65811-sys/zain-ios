import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager

    var body: some View {
        ZStack {
            AppBackground(theme: settings.theme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    locationCard
                    calculationCard
                    notificationsCard
                    appearanceCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private var header: some View {
        Text("الإعدادات")
            .font(.system(size: 32, weight: .bold, design: .serif))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
    }

    // MARK: - الموقع

    private var locationCard: some View {
        card(title: "الموقع", systemImage: "location.fill") {
            Toggle("استخدام موقعي الحالي", isOn: $settings.useDeviceLocation)
                .tint(settings.theme.gold)
                .onChange(of: settings.useDeviceLocation) { _, enabled in
                    if enabled { locationManager.requestLocation() }
                }

            if settings.useDeviceLocation {
                HStack {
                    Text("المدينة الحالية")
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text(settings.effectiveCityName)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                }
                if !locationManager.isAuthorized {
                    Button("السماح بالوصول للموقع") {
                        locationManager.requestLocation()
                    }
                    .foregroundStyle(settings.theme.gold)
                    .font(.subheadline.weight(.semibold))
                }
            } else {
                HStack {
                    Text("المدينة")
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Picker("المدينة", selection: $settings.manualCity) {
                        ForEach(CityPreset.all) { city in
                            Text(city.name).tag(city)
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
        card(title: "حساب المواقيت", systemImage: "function") {
            HStack {
                Text("طريقة الحساب")
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Picker("طريقة الحساب", selection: $settings.method) {
                    ForEach(CalculationMethod.allCases) { method in
                        Text(method.name).tag(method)
                    }
                }
                .pickerStyle(.menu)
                .tint(settings.theme.gold)
            }

            HStack {
                Text("مذهب العصر")
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Picker("مذهب العصر", selection: $settings.madhab) {
                    ForEach(AsrMadhab.allCases) { madhab in
                        Text(madhab.name).tag(madhab)
                    }
                }
                .pickerStyle(.menu)
                .tint(settings.theme.gold)
            }
        }
    }

    // MARK: - التنبيهات

    private var notificationsCard: some View {
        card(title: "التنبيهات", systemImage: "bell.fill") {
            Toggle("تنبيهات الصلوات", isOn: $settings.notificationsEnabled)
                .tint(settings.theme.gold)

            if settings.notificationsEnabled {
                HStack {
                    Text("التنبيه قبل الأذان")
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Picker("قبل الأذان", selection: $settings.notifyMinutesBefore) {
                        Text("عند الأذان").tag(0)
                        Text("قبل 5 دقائق").tag(5)
                        Text("قبل 10 دقائق").tag(10)
                        Text("قبل 15 دقيقة").tag(15)
                    }
                    .pickerStyle(.menu)
                    .tint(settings.theme.gold)
                }

                ForEach(Prayer.allCases.filter(\.isPrayer)) { prayer in
                    Toggle("تنبيه \(prayer.name)", isOn: Binding(
                        get: { settings.alertEnabled(for: prayer) },
                        set: { settings.setAlert($0, for: prayer) }
                    ))
                    .tint(settings.theme.gold)
                }
            }

            Toggle("تذكير أذكار الصباح والمساء", isOn: $settings.adhkarRemindersEnabled)
                .tint(settings.theme.gold)
        }
    }

    // MARK: - المظهر

    private var appearanceCard: some View {
        card(title: "المظهر", systemImage: "paintpalette.fill") {
            Text("لون التطبيق")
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
                            Text(theme.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("حجم خط الأذكار")
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text("\(Int(settings.adhkarFontSize))")
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.75))
                }
                Slider(value: $settings.adhkarFontSize, in: 17...30, step: 1)
                    .tint(settings.theme.gold)
                Text("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
                    .font(.system(size: settings.adhkarFontSize, design: .serif))
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - عن التطبيق

    private var aboutCard: some View {
        card(title: "عن زيـن", systemImage: "moon.stars.fill") {
            Text("زيـن | Zain — رفيقك اليومي للصلاة والذكر. المواقيت تُحسب فلكيًا على جهازك دون الحاجة للإنترنت، ولا يجمع التطبيق أي بيانات عنك.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.8))
                .lineSpacing(6)

            HStack {
                Text("الإصدار")
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text("1.0")
                    .foregroundStyle(.white)
            }

            Text("الأذكار مختارات من «حصن المسلم». يُرجى التحقق من مواقيت مسجدك المحلي عند الاختلاف.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))

            Divider()
                .overlay(settings.theme.gold.opacity(0.35))

            VStack(spacing: 6) {
                Image(systemName: "moon.stars.fill")
                    .font(.title3)
                    .foregroundStyle(settings.theme.gold)

                Text("الحقوق محفوظة للمبرمج")
                    .font(.system(size: 15, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.85))

                Text("علاء عبد السلام")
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
