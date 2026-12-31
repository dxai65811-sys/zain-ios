import SwiftUI

// Zain 4.0 — Settings (white pal.row boards, coloured icons, same system).

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme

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

            SectionTitle(title: "المظهر").blurFade(1)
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

    // MARK: - Appearance
    func appearanceCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "circle.lefthalf.filled", color: hexColor(0x0D0D0D),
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
                    get: { store.notifPrayer },
                    set: { on in
                        store.notifPrayer = on
                        if on { Notifications.requestAndReschedule(store: store) }
                        else { Notifications.reschedule(store: store) }
                    }))
                    .labelsHidden().tint(store.accent)
            }
            Divider().overlay(pal.line)
            row(pal, icon: "book.fill", color: hexColor(0x2FD08C),
                title: "تذكير الأذكار", sub: "أذكار الصباح والمساء كل يوم") {
                Toggle("", isOn: Binding(
                    get: { store.notifAdhkar },
                    set: { on in
                        store.notifAdhkar = on
                        if on { Notifications.requestAndReschedule(store: store) }
                        else { Notifications.reschedule(store: store) }
                    }))
                    .labelsHidden().tint(store.accent)
            }
            Divider().overlay(pal.line)
            row(pal, icon: "speaker.wave.2.fill", color: hexColor(0xFF8A3D),
                title: "صوت الأذان", sub: "الصوت اللي ييجي مع إشعار الصلاة") {
                Menu {
                    Button("صوت النظام") {
                        store.adhanSound = "system"
                        Notifications.reschedule(store: store)
                    }
                    Button("بدون صوت") {
                        store.adhanSound = "none"
                        Notifications.reschedule(store: store)
                    }
                } label: {
                    menuLabel(pal, store.adhanSound == "none" ? "بدون صوت" : "صوت النظام")
                }
            }
        }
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
            return "دخول البطاقات بنعومة بس — من غير حركات مستمرة، أخف على البطارية."
        case "off":
            return "كل حاجة ثابتة تمامًا — أهدى للعين وأخف أداء."
        default:
            return "دخول البطاقات، حركة الماسكوت، وانفجار نقاط السبحة — التجربة الكاملة."
        }
    }

    // MARK: - City & calculation
    func locationCard(_ pal: Palette) -> some View {
        card(pal) {
            row(pal, icon: "mappin.and.ellipse", color: hexColor(0xFF7BAC),
                title: "المدينة", sub: "مواقيت الصلاة والقبلة بتتحسب منها") {
                Menu {
                    ForEach(CityPreset.all) { city in
                        Button(city.name) {
                            store.cityName = city.name
                            store.latitude = city.latitude
                            store.longitude = city.longitude
                            store.syncShared()
                            Notifications.reschedule(store: store)
                            store.showToast("المدينة: \(city.name)")
                        }
                    }
                } label: {
                    menuLabel(pal, store.cityName)
                }
            }
            Divider().overlay(pal.line)
            row(pal, icon: "function", color: hexColor(0x6EC3F5),
                title: "طريقة الحساب", sub: store.method.name) {
                Menu {
                    ForEach(CalculationMethod.allCases) { method in
                        Button(method.name) {
                            store.methodRaw = method.rawValue
                            store.syncShared()
                            Notifications.reschedule(store: store)
                        }
                    }
                } label: {
                    menuLabel(pal, "تغيير")
                }
            }
            Divider().overlay(pal.line)
            row(pal, icon: "sun.min.fill", color: hexColor(0xE9C46A),
                title: "حساب العصر", sub: store.madhab.name) {
                Menu {
                    ForEach(AsrMadhab.allCases) { madhab in
                        Button(madhab.name) {
                            store.madhabRaw = madhab.rawValue
                            store.syncShared()
                            Notifications.reschedule(store: store)
                        }
                    }
                } label: {
                    menuLabel(pal, "تغيير")
                }
            }
        }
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
                        store.showToast("ثيم \(theme.name) اتطبّق على التطبيق كله")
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
            row(pal, icon: "textformat.size", color: hexColor(0x0D0D0D),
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
            Text("اضغط مطولًا على الشاشة الرئيسية ← + ← اختر «زين» ← اختر الحجم ← إضافة. الويدجت بيوريك الصلاة القادمة ومواقيت اليوم من مدينتك المختارة.")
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
                    Text("الإصدار 4.0").zFont(13, .semibold).foregroundColor(pal.muted)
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
