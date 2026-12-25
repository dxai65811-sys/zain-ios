import SwiftUI

struct CalendarSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var monthOffset = 0
    var baseDate: Date { Calendar.current.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date() }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text(Fmt.hijri(Date())).font(.title3.bold()).foregroundStyle(Theme.emerald)
                        Text(Fmt.gregorian(Date())).foregroundStyle(.secondary)
                        if isWhiteDay(Date()) {
                            Text("🌕 \(L10n.t("whiteDays"))").font(.subheadline.bold()).foregroundStyle(Theme.gold)
                        }
                    }
                    HStack {
                        Button { monthOffset -= 1 } label: { Image(systemName: "chevron.right") }
                        Spacer()
                        Text(monthTitle).font(.headline)
                        Spacer()
                        Button { monthOffset += 1 } label: { Image(systemName: "chevron.left") }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                        ForEach(daysInMonth, id: \.self) { day in
                            let date = dateFor(day: day)
                            VStack(spacing: 1) {
                                Text("\(day)").font(.subheadline.bold())
                                Text("\(hijriDay(date))").font(.caption2).foregroundStyle(.secondary)
                                if isWhiteDay(date) { Circle().fill(Theme.gold).frame(width: 5, height: 5) }
                            }
                            .frame(height: 46)
                            .background(Calendar.current.isDateInToday(date) ? Theme.emerald.opacity(0.18) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    Text(L10n.t("whiteDaysInfo")).font(.caption).foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .navigationTitle(L10n.t("calendar"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
        }
    }
    var monthTitle: String {
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang); f.dateFormat = "MMMM yyyy"
        return f.string(from: baseDate)
    }
    var daysInMonth: [Int] {
        let range = Calendar.current.range(of: .day, in: .month, for: baseDate) ?? 1..<31
        return Array(range)
    }
    func dateFor(day: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month], from: baseDate)
        comps.day = day
        return Calendar.current.date(from: comps) ?? baseDate
    }
    func hijriDay(_ date: Date) -> Int { Calendar(identifier: .islamicUmmAlQura).component(.day, from: date) }
    func isWhiteDay(_ date: Date) -> Bool { [13, 14, 15].contains(hijriDay(date)) }
}

struct QuickSearchSheet: View {
    @Binding var tab: Int
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var showRamadan = false
    @State private var showCalendar = false

    var sections: [(String, String, Int)] {
        [(L10n.t("homeTab"), "house.fill", 0), (L10n.t("prayerTimes"), "clock.fill", 1),
         (L10n.t("mushaf"), "book.fill", 2), (L10n.t("adhkar"), "sparkles", 3),
         (L10n.t("settings"), "gearshape.fill", 4), ("رمضان", "moon.stars.fill", -1),
         (L10n.t("calendar"), "calendar", -2), (L10n.t("tasbeeh"), "circle.grid.cross.fill", 3),
         (L10n.t("qiblaWord"), "location.north.fill", 1), (L10n.t("interface"), "rectangle.3.group.fill", 4),
         (L10n.t("about"), "info.circle.fill", 4), (L10n.t("motionSection"), "wand.and.stars", 4)]
    }
    var filtered: [(String, String, Int)] {
        query.isEmpty ? sections : sections.filter { $0.0.contains(query) }
    }
    var body: some View {
        NavigationStack {
            List(filtered, id: \.0) { item in
                Button {
                    if item.2 == -1 { showRamadan = true }
                    else if item.2 == -2 { showCalendar = true }
                    else { tab = item.2; dismiss() }
                } label: {
                    HStack(spacing: 12) {
                        GradientIcon(symbol: item.1, colors: [Theme.emerald, Theme.gold], size: 34)
                        Text(item.0).foregroundStyle(.primary)
                    }
                }
            }
            .searchable(text: $query, prompt: L10n.t("quickSearch"))
            .navigationTitle(L10n.t("quickSearch"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
            .sheet(isPresented: $showRamadan) { RamadanView() }
            .sheet(isPresented: $showCalendar) { CalendarSheet() }
        }
    }
}
