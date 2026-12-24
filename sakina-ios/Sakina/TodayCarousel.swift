import SwiftUI

// MARK: - كاروسيل «بطاقات اليوم» بالسحب
// بطاقات حقيقية من بيانات اليوم (صلاة قادمة/آية/أذكار/متابعة قراءة/تقويم)،
// كل بطاقة تفتح ميزتها. لو الحركة مقفولة تظهر البطاقات قائمة ثابتة.

struct TodayCardItem: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let green: Bool
}

struct TodayCarouselView: View {
    let items: [TodayCardItem]
    let action: (String) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("motionCarousel") private var carouselOn = true
    @State private var page = 0

    private var still: Bool { reduceAll || systemReduce || !carouselOn }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("todayCards")).font(sakinaAppFont(19, .bold))
                Spacer()
                Text(L10n.t("todayCardsSub")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
            if still {
                VStack(spacing: 10) {
                    ForEach(items) { card($0) }
                }
            } else {
                TabView(selection: $page) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        card(item)
                            .padding(.horizontal, 2)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 132)
                HStack(spacing: 6) {
                    Spacer()
                    ForEach(items.indices, id: \.self) { index in
                        Circle()
                            .fill(index == page ? SakinaTheme.gold : Color.secondary.opacity(0.35))
                            .frame(width: index == page ? 9 : 7, height: index == page ? 9 : 7)
                    }
                    Spacer()
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func card(_ item: TodayCardItem) -> some View {
        Button { action(item.id) } label: {
            HStack(spacing: 14) {
                Image(systemName: item.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(item.green ? SakinaTheme.goldOnEmerald : SakinaTheme.accentText(scheme))
                    .frame(width: 56, height: 56)
                    .background(item.green ? Color.white.opacity(0.14)
                                : (scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                                   : Color(red: 0.93, green: 0.96, blue: 0.94)))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.title)
                        .font(sakinaAppFont(18, .bold))
                        .foregroundStyle(item.green ? .white : .primary)
                        .lineLimit(1)
                    Text(item.subtitle)
                        .font(sakinaAppFont(14))
                        .foregroundStyle(item.green ? Color.white.opacity(0.85) : .secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: sakinaChevron)
                    .foregroundStyle(item.green ? Color.white.opacity(0.8) : .secondary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
            .background(item.green
                        ? AnyShapeStyle(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                                Color(red: 0.016, green: 0.24, blue: 0.17)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(SakinaTheme.card(scheme)))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(item.green ? SakinaTheme.gold.opacity(0.55) : SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
