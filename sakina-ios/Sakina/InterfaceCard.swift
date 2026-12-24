import SwiftUI

/// بطاقة اختيار واجهة بمعاينة مصغّرة حية ببيانات الصلاة القادمة الحقيقية.
struct InterfaceCardView: View {
    let style: String
    let name: String
    let desc: String
    let selected: Bool
    let nextName: String
    let clock: String
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Button(action: action) {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.t("homeTab")).font(sakinaAppFont(15, .bold)).foregroundStyle(.primary)
                    Rectangle().fill(SakinaTheme.gold).frame(width: 34, height: 3)
                    if style == "simple" {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.t("nextPrayer")).font(sakinaAppFont(10)).foregroundStyle(.secondary)
                            Text(nextName).font(sakinaAppFont(13, .semibold)).foregroundStyle(.primary)
                            Text(clock).font(sakinaAppFont(25, .bold))
                                .foregroundStyle(Color(red: 0.04, green: 0.42, blue: 0.31))
                                .environment(\.layoutDirection, .leftToRight)
                            Text(L10n.t("remaining")).font(sakinaAppFont(10, .semibold))
                                .foregroundStyle(Color(red: 0.03, green: 0.31, blue: 0.24))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Color(red: 0.87, green: 0.95, blue: 0.91)).clipShape(Capsule())
                        }
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 14))
                        HStack(spacing: 8) {
                            ForEach([Color(red: 0.91, green: 0.90, blue: 0.98), Color(red: 0.98, green: 0.94, blue: 0.84),
                                     Color(red: 0.87, green: 0.95, blue: 0.91), Color(red: 0.98, green: 0.91, blue: 0.89)], id: \.self) { c in
                                Circle().fill(scheme == .dark ? Color(red: 0.09, green: 0.14, blue: 0.11) : c)
                                    .frame(width: 26, height: 26)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.t("nextPrayer")).font(sakinaAppFont(10))
                                .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
                            HStack(spacing: 6) {
                                Text(nextName).font(sakinaAppFont(13, .semibold)).foregroundStyle(.white)
                                Text(clock).font(sakinaAppFont(21, .bold)).foregroundStyle(.white)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            Text(L10n.t("remaining")).font(sakinaAppFont(10, .bold))
                                .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(LinearGradient(colors: [Color(red: 0.89, green: 0.70, blue: 0.31),
                                                                     Color(red: 0.79, green: 0.59, blue: 0.18)],
                                                            startPoint: .leading, endPoint: .trailing))
                                .clipShape(Capsule())
                        }
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                             Color(red: 0.016, green: 0.24, blue: 0.17)],
                                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        VStack(spacing: 8) {
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                                   Color(red: 0.016, green: 0.24, blue: 0.17)],
                                                          startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(height: 34)
                                RoundedRectangle(cornerRadius: 10).fill(SakinaTheme.card(scheme))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                    .frame(height: 34)
                            }
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 10).fill(SakinaTheme.card(scheme))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                    .frame(height: 34)
                                RoundedRectangle(cornerRadius: 10).fill(SakinaTheme.card(scheme))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                                    .frame(height: 34)
                            }
                        }
                    }
                }
                .padding(12).frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
                .background(style == "simple"
                            ? (scheme == .dark ? Color(red: 0.04, green: 0.06, blue: 0.05)
                               : Color(red: 0.973, green: 0.969, blue: 0.953))
                            : (scheme == .dark ? Color(red: 0.027, green: 0.102, blue: 0.075)
                               : Color(red: 0.98, green: 0.965, blue: 0.925)))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color(red: 0.04, green: 0.42, blue: 0.31))
                        .clipShape(Circle())
                        .padding(8)
                }
            }
            Text(name).font(sakinaAppFont(16, .bold)).foregroundStyle(.primary)
            Text(desc).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            Text(selected ? L10n.t("usedNow") : L10n.t("tapToTry"))
                .font(sakinaAppFont(11, .bold))
                .foregroundStyle(selected ? Color(red: 0.03, green: 0.31, blue: 0.24) : .secondary)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(selected ? Color(red: 0.87, green: 0.95, blue: 0.91)
                            : (scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                               : Color(red: 0.93, green: 0.96, blue: 0.94)))
                .clipShape(Capsule())
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(selected ? Color(red: 0.04, green: 0.42, blue: 0.31) : SakinaTheme.cardBorder(scheme),
                    lineWidth: 2))
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(name)
    .accessibilityAddTraits(selected ? [.isSelected] : [])
}
}
