import SwiftUI

// MARK: - تقويم هجري وميلادي مع الأيام البيض
// تواريخ حقيقية محسوبة من تقويم أم القرى والتقويم الميلادي،
// والأيام البيض (١٣ و١٤ و١٥ هجري) مميزة في العرضين.

struct SakinaCalendarView: View {
    let timeZone: TimeZone
    @Environment(\.colorScheme) private var scheme
    @State private var hijriMode = true
    @State private var monthOffset = 0
    @State private var selected: Date = Date()

    private var hijriCal: Calendar {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = timeZone
        return cal
    }
    private var gregCal: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }
    private var activeCal: Calendar { hijriMode ? hijriCal : gregCal }

    private var displayedMonthStart: Date {
        let base = activeCal.dateInterval(of: .month, for: Date())?.start ?? Date()
        return activeCal.date(byAdding: .month, value: monthOffset, to: base) ?? base
    }

    private func monthTitle(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = activeCal
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeZone = timeZone
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date) + (hijriMode && (L10n.lang == "ar" || L10n.lang == "ur") ? " هـ" : "")
    }

    private func fullDate(_ date: Date, calendar: Calendar, suffix: String) -> String {
        let f = DateFormatter()
        f.calendar = calendar
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeZone = timeZone
        f.dateFormat = (L10n.lang == "ar" || L10n.lang == "ur") ? "EEEE، d MMMM yyyy" : "EEEE, d MMMM yyyy"
        return f.string(from: date) + suffix
    }

    private var weekdaySymbols: [String] {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        let symbols = f.shortWeekdaySymbols ?? []
        guard symbols.count == 7 else { return symbols }
        let first = activeCal.firstWeekday - 1
        return Array(symbols[first...]) + Array(symbols[..<first])
    }

    private var cells: [Date?] {
        let cal = activeCal
        let start = displayedMonthStart
        let days = cal.range(of: .day, in: .month, for: start)?.count ?? 30
        let weekday = cal.component(.weekday, from: start)
        let leading = (weekday - cal.firstWeekday + 7) % 7
        var result: [Date?] = Array(repeating: nil, count: leading)
        for day in 0..<days {
            result.append(cal.date(byAdding: .day, value: day, to: start))
        }
        return result
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(L10n.t("calendar")).font(sakinaAppFont(24, .bold))
                    Spacer()
                    TooltipButton(text: L10n.t("whiteDaysInfo"))
                }
                Picker(L10n.t("calendar"), selection: $hijriMode) {
                    Text(L10n.t("hijri")).tag(true)
                    Text(L10n.t("gregorian")).tag(false)
                }
                .pickerStyle(.segmented)
                .onChange(of: hijriMode) { _, _ in monthOffset = 0 }

                HStack {
                    Button { monthOffset -= 1 } label: {
                        Image(systemName: L10n.isRTL ? "chevron.right" : "chevron.left")
                            .frame(width: 44, height: 44)
                            .background(SakinaTheme.card(scheme)).clipShape(Circle())
                    }
                    Spacer()
                    Text(monthTitle(displayedMonthStart)).font(sakinaAppFont(19, .bold))
                    Spacer()
                    Button { monthOffset += 1 } label: {
                        Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                            .frame(width: 44, height: 44)
                            .background(SakinaTheme.card(scheme)).clipShape(Circle())
                    }
                }
                if monthOffset != 0 {
                    Button(L10n.t("todayWord")) { monthOffset = 0; selected = Date() }
                        .font(sakinaAppFont(14, .semibold))
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                        .frame(minHeight: 36)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol).font(sakinaAppFont(12, .semibold)).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayCell(date)
                        } else {
                            Color.clear.frame(height: 46)
                        }
                    }
                }
                .padding(14)
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))

                detailsCard
            }
            .padding(18)
            .frame(maxWidth: 700)
        }
        .background(SakinaTheme.bg(scheme))
        .navigationTitle(L10n.t("calendar"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func dayCell(_ date: Date) -> some View {
        let hijriDay = hijriCal.component(.day, from: date)
        let isWhite = (13...15).contains(hijriDay)
        let isToday = activeCal.isDateInToday(date)
        let isSelected = activeCal.isDate(date, inSameDayAs: selected)
        let dayNumber = activeCal.component(.day, from: date)
        return Button { selected = date } label: {
            VStack(spacing: 1) {
                Text(localizedNumber(dayNumber))
                    .font(sakinaAppFont(16, isToday ? .bold : .semibold))
                    .foregroundStyle(isToday ? .white : .primary)
                if isWhite {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(isToday ? SakinaTheme.goldOnEmerald : SakinaTheme.goldText(scheme))
                } else {
                    Color.clear.frame(height: 8)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(isToday ? SakinaTheme.emerald : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13)
                .stroke(isSelected ? SakinaTheme.gold : (isWhite ? SakinaTheme.gold.opacity(0.65) : Color.clear),
                        lineWidth: isSelected ? 2 : 1.2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(fullDate(date, calendar: hijriCal, suffix: ""))
    }

    private var detailsCard: some View {
        let hijriDay = hijriCal.component(.day, from: selected)
        let isWhite = (13...15).contains(hijriDay)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "moon.fill").foregroundStyle(SakinaTheme.goldText(scheme))
                Text(fullDate(selected, calendar: hijriCal,
                              suffix: (L10n.lang == "ar" || L10n.lang == "ur") ? " هـ" : " AH"))
                    .font(sakinaAppFont(17, .bold))
            }
            Text(fullDate(selected, calendar: gregCal, suffix: ""))
                .font(sakinaAppFont(15)).foregroundStyle(.secondary)
            if isWhite {
                Text(L10n.t("whiteDays"))
                    .font(sakinaAppFont(14, .semibold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.gold.opacity(scheme == .dark ? 0.14 : 0.10))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.gold, lineWidth: 1.2))
    }
}
