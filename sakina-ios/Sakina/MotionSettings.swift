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
    @AppStorage("haptics") private var hapticsOn = true
    @State private var demoNumber = 33
    @State private var iconTrigger = 0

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
