import SwiftUI

// MARK: - قسم «الحركات والمؤثرات» في الإعدادات
// كل الحركات اختيارية: مفتاح رئيسي «تقليل الحركة» يوقفها كلها مع حفظ
// اختيارات كل حركة، ولكل حركة مفتاحها وزر «جرّبها» يشغّلها فعليًا.
// المفاتيح موصلة بالحركات نفسها (إشعارات/عدّادات/أيقونات)، مش شكل بس.

struct MotionSettingsPage: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @EnvironmentObject var toasts: ToastCenter
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionToasts") private var toastsOn = true
    @AppStorage("motionRolling") private var rollingOn = true
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionCarousel") private var carouselOn = true
    @AppStorage("motionDrag") private var dragOn = true
    @AppStorage("motionScroll") private var scrollOn = true
    @AppStorage("motionFloating") private var floatingOn = true
    @AppStorage("motionPage") private var pageOn = true
    @AppStorage("motionPageStyle") private var pageStyle = "slide"
    @State private var demoPageSel = 0
    @AppStorage("haptics") private var hapticsOn = true
    @State private var demoNumber = 33
    @State private var iconTrigger = 0
    @State private var demoPage = 0
    @State private var demoOrder = ["morningAdhkar", "eveningAdhkar", "sleepAdhkar"]
    @State private var demoProgress = 0.0
    @State private var showDemoTooltip = false

    var body: some View {
        Form {
            Section {
                Toggle(L10n.t("reduceMotion"), isOn: $reduceAll)
                Text(L10n.t("reduceMotionNote"))
                    .font(sakinaAppFont(12)).foregroundStyle(.secondary)
                if systemReduce {
                    Text(L10n.t("systemReduceOn"))
                        .font(sakinaAppFont(12)).foregroundStyle(.secondary)
                }
            } header: {
                Text(L10n.t("motionSection"))
            } footer: {
                Text(L10n.t("motionOptionalNote"))
            }
            .listRowBackground(SakinaTheme.card(scheme))

            Section(L10n.t("motionList")) {
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "rectangle.on.rectangle.angled.fill",
                        colors: [Color(red: 0.05, green: 0.68, blue: 0.45),
                                 Color(red: 0.88, green: 0.62, blue: 0.06)],
                        title: L10n.t("motionPage"),
                        desc: L10n.t("motionPageDesc"),
                        isOn: $pageOn
                    ) {
                        if pageOn { demoPageSel = (demoPageSel + 1) % 3 }
                        haptic(hapticsOn)
                    }
                    Picker(L10n.t("motionPage"), selection: $pageStyle) {
                        Text(L10n.t("motionPageSlide")).tag("slide")
                        Text(L10n.t("motionPageCube")).tag("cube")
                        Text(L10n.t("motionPageZoom")).tag("zoom")
                    }
                    .pickerStyle(.segmented)
                    .disabled(!pageOn)
                    ZStack {
                        ForEach(Array(["homeTab", "prayerTimes", "mushaf"].enumerated()),
                                id: \.offset) { index, key in
                            if index == demoPageSel {
                                Text(L10n.t(key))
                                    .font(sakinaAppFont(17, .bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 72)
                                    .background(LinearGradient(
                                        colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                 Color(red: 0.016, green: 0.24, blue: 0.17)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .pageTransition(selectedTab: demoPageSel,
                                                    tabIndex: index, direction: 1)
                            }
                        }
                    }
                    .frame(height: 72)
                    .clipped()
                    .opacity(pageOn ? 1 : 0.5)
                }
                motionRow(
                    icon: "bell.badge.fill",
                    colors: [Color(red: 0.05, green: 0.68, blue: 0.45),
                             Color(red: 0.02, green: 0.50, blue: 0.34)],
                    title: L10n.t("motionToasts"),
                    desc: L10n.t("motionToastsDesc"),
                    isOn: $toastsOn
                ) {
                    // تجربة حقيقية: إشعار بتراجع، ولو مقفولة لا يظهر شيء.
                    if toastsOn {
                        toasts.show(L10n.t("toastTry"), icon: "bell.badge.fill") {
                            toasts.show(L10n.t("toastUndone"), icon: "arrow.uturn.backward")
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "number",
                        colors: [Color(red: 0.88, green: 0.62, blue: 0.06),
                                 Color(red: 0.72, green: 0.46, blue: 0.02)],
                        title: L10n.t("motionRolling"),
                        desc: L10n.t("motionRollingDesc"),
                        isOn: $rollingOn
                    ) {
                        demoNumber += 7
                        haptic(hapticsOn)
                    }
                    HStack {
                        Spacer()
                        RollingNumber(value: demoNumber, size: 34, weight: .bold,
                                      color: SakinaTheme.accentText(scheme))
                        Spacer()
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "sparkles",
                        colors: [Color(red: 0.75, green: 0.45, blue: 1.0),
                                 Color(red: 0.55, green: 0.25, blue: 0.95)],
                        title: L10n.t("motionIcons"),
                        desc: L10n.t("motionIconsDesc"),
                        isOn: $iconsOn
                    ) {
                        iconTrigger += 1
                        haptic(hapticsOn)
                    }
                    HStack(spacing: 14) {
                        Spacer()
                        AnimatedSettingsIcon(icon: "moon.fill",
                            colors: [Color(red: 0.05, green: 0.68, blue: 0.45),
                                     Color(red: 0.02, green: 0.50, blue: 0.34)],
                            trigger: iconTrigger)
                        AnimatedSettingsIcon(icon: "music.note",
                            colors: [Color(red: 0.92, green: 0.52, blue: 0.08),
                                     Color(red: 0.82, green: 0.34, blue: 0.04)],
                            trigger: iconTrigger)
                        AnimatedSettingsIcon(icon: "target",
                            colors: [Color(red: 1.0, green: 0.35, blue: 0.45),
                                     Color(red: 0.90, green: 0.15, blue: 0.35)],
                            trigger: iconTrigger)
                        AnimatedSettingsIcon(icon: "gearshape.fill",
                            colors: [Color(red: 0.30, green: 0.32, blue: 0.55),
                                     Color(red: 0.10, green: 0.10, blue: 0.30)],
                            trigger: iconTrigger)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "rectangle.stack.fill",
                        colors: [Color(red: 0.05, green: 0.62, blue: 0.72),
                                 Color(red: 0.02, green: 0.42, blue: 0.58)],
                        title: L10n.t("motionCarousel"),
                        desc: L10n.t("motionCarouselDesc"),
                        isOn: $carouselOn
                    ) {
                        if carouselOn {
                            withAnimation { demoPage = (demoPage + 1) % 3 }
                        }
                        haptic(hapticsOn)
                    }
                    TabView(selection: $demoPage) {
                        ForEach(Array(demoOrder.enumerated()), id: \.element) { index, key in
                            Text(L10n.t(key))
                                .font(sakinaAppFont(16, .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 64)
                                .background(LinearGradient(
                                    colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                             Color(red: 0.016, green: 0.24, blue: 0.17)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .padding(.horizontal, 2)
                                .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .always))
                    .frame(height: 84)
                    .disabled(!carouselOn)
                    .opacity(carouselOn ? 1 : 0.5)
                }
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "arrow.up.arrow.down",
                        colors: [Color(red: 0.92, green: 0.52, blue: 0.08),
                                 Color(red: 0.82, green: 0.34, blue: 0.04)],
                        title: L10n.t("motionDrag"),
                        desc: L10n.t("motionDragDesc"),
                        isOn: $dragOn
                    ) {
                        if dragOn {
                            let before = demoOrder
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                demoOrder.move(fromOffsets: IndexSet(integer: 0), toOffset: 2)
                            }
                            toasts.show(L10n.t("cardMoved"), icon: "arrow.up.arrow.down") {
                                withAnimation { demoOrder = before }
                            }
                        }
                        haptic(hapticsOn)
                    }
                    ForEach(demoOrder, id: \.self) { key in
                        HStack(spacing: 10) {
                            Image(systemName: "line.3.horizontal")
                                .foregroundStyle(SakinaTheme.goldText(scheme))
                            Text(L10n.t(key)).font(sakinaAppFont(15, .semibold))
                            Spacer()
                        }
                        .padding(.horizontal, 12).frame(minHeight: 40)
                        .background(SakinaTheme.bg(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .opacity(dragOn ? 1 : 0.5)
                }
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "scroll.fill",
                        colors: [Color(red: 0.35, green: 0.55, blue: 1.0),
                                 Color(red: 0.20, green: 0.30, blue: 0.95)],
                        title: L10n.t("motionScroll"),
                        desc: L10n.t("motionScrollDesc"),
                        isOn: $scrollOn
                    ) {
                        if scrollOn {
                            demoProgress = 0
                            withAnimation(.easeInOut(duration: 1.1)) { demoProgress = 1 }
                        }
                        haptic(hapticsOn)
                    }
                    ScrollProgressBar(progress: scrollOn ? demoProgress : 0)
                        .padding(.vertical, 6)
                }
                VStack(alignment: .leading, spacing: 8) {
                    motionRow(
                        icon: "bubble.left.fill",
                        colors: [Color(red: 1.0, green: 0.35, blue: 0.45),
                                 Color(red: 0.90, green: 0.15, blue: 0.35)],
                        title: L10n.t("motionFloating"),
                        desc: L10n.t("motionFloatingDesc"),
                        isOn: $floatingOn
                    ) {
                        if floatingOn { showDemoTooltip = true }
                        haptic(hapticsOn)
                    }
                    .popover(isPresented: $showDemoTooltip) {
                        Text(L10n.t("motionFloatingDesc"))
                            .font(sakinaAppFont(15))
                            .padding(16)
                            .frame(width: 260)
                            .presentationCompactAdaptation(.popover)
                    }
                }
            }
            .listRowBackground(SakinaTheme.card(scheme))
            .disabled(reduceAll)
            .opacity(reduceAll ? 0.55 : 1)
        }
        .scrollContentBackground(.hidden)
        .background(SakinaTheme.bg(scheme))
        .font(sakinaAppFont(17))
        .navigationTitle(L10n.t("motionSection"))
    }

    @ViewBuilder private func motionRow(icon: String, colors: [Color],
                                        title: String, desc: String,
                                        isOn: Binding<Bool>,
                                        tryIt: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                AnimatedSettingsIcon(icon: icon, colors: colors, trigger: iconTrigger)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(sakinaAppFont(16, .semibold))
                    Text(desc).font(sakinaAppFont(12)).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: isOn).labelsHidden()
            }
            Button(L10n.t("tryIt")) { tryIt() }
                .font(sakinaAppFont(14, .semibold))
                .foregroundStyle(SakinaTheme.accentText(scheme))
                .frame(minHeight: 36)
        }
        .padding(.vertical, 4)
    }
}
