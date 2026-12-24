import SwiftUI

// MARK: - قوائم وتلميحات عائمة ذكية بأسلوب Floating UI (نسخة SwiftUI أصلية)
// قائمة تغيير المدينة تطفو فوق الزر، والتلميحات تشرح الأزرار.
// لو الحركة مقفولة تفتح قائمة المدينة كصفحة سفلية عادية بدل الطفو.

struct CityFloatingMenu: View {
    let currentName: String
    let onSelect: (SakinaCity) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionFloating") private var floatingOn = true
    @State private var showPopover = false
    @State private var showSheet = false

    private var floating: Bool { floatingOn && !reduceAll && !systemReduce }

    var body: some View {
        Button {
            if floating { showPopover = true } else { showSheet = true }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "mappin.circle.fill")
                Text(SakinaCity.named(currentName).displayName)
                    .font(sakinaAppFont(14, .semibold))
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(SakinaTheme.accentText(scheme))
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background(SakinaTheme.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.t("changeCity"))
        .popover(isPresented: $showPopover) {
            cityList
                .frame(width: 300, height: 380)
                .presentationCompactAdaptation(.popover)
        }
        .sheet(isPresented: $showSheet) {
            NavigationStack {
                cityList
                    .navigationTitle(L10n.t("changeCity"))
                    .navigationBarTitleDisplayMode(.inline)
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var cityList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(SakinaCity.all) { city in
                    Button {
                        showPopover = false
                        showSheet = false
                        onSelect(city)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "mappin.circle.fill")
                                .foregroundStyle(city.name == currentName
                                                 ? SakinaTheme.goldText(scheme) : .secondary)
                            Text(city.displayName)
                                .font(sakinaAppFont(16, city.name == currentName ? .bold : .regular))
                                .foregroundStyle(.primary)
                            Spacer()
                            if city.name == currentName {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(SakinaTheme.accentText(scheme))
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 46)
                }
            }
        }
        .background(SakinaTheme.bg(scheme))
    }
}

/// زر تلميح عائم يشرح ما حوله.
struct TooltipButton: View {
    let text: String
    @Environment(\.colorScheme) private var scheme
    @State private var show = false

    var body: some View {
        Button { show = true } label: {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(SakinaTheme.goldText(scheme))
                .frame(width: 40, height: 40)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .popover(isPresented: $show) {
            Text(text)
                .font(sakinaAppFont(15))
                .padding(16)
                .frame(width: 260)
                .presentationCompactAdaptation(.popover)
        }
    }
}
