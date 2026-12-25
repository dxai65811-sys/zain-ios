import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - الرئيسية (واجهتان: البسيط / المميز — كما في موقع التجربة)

struct HomeSheet: Identifiable { let id: String }

struct HomeView: View {
    @Binding var selectedTab: Int
    init(selectedTab: Binding<Int>) { _selectedTab = selectedTab }
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var store: QuranStore
    @AppStorage("language") private var language = "ar"
    @AppStorage("interfaceStyle") private var interfaceStyle = "simple"
    @AppStorage("cityName") private var cityName = "القاهرة"
    @AppStorage("method") private var methodRaw = "egyptian"
    @AppStorage("madhab") private var madhabRaw = "standard"
    @AppStorage("minuteAdjustment") private var minuteAdjustment = 0
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("lastAyah") private var lastAyah = 0
    @AppStorage("dhikrCounts") private var dhikrCountsRaw = ""
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("salawatReminder") private var salawatReminder = false
    @AppStorage("notificationsOn") private var notificationsOn = false
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("homeOrder") private var homeOrderRaw = "prayer,today,cards,hijri,quick,salawat,wird,verse,moment,progress"
    @AppStorage("homeSteps") private var homeStepsRaw = ""
    @AppStorage("homeStepsDay") private var homeStepsDay = ""
    @State private var sheet: HomeSheet? = nil
    @EnvironmentObject var toasts: ToastCenter
    @State private var momentIndex = 0
    @State private var now = Date()
    @AppStorage("motionScroll") private var scrollMotionOn = true
    @AppStorage("motionDrag") private var dragMotionOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var arranging = false
    @State private var draggedBlock: String? = nil
    @State private var orderBeforeDrag: [String] = []
    @State private var scrollOffset: CGFloat = 0
    @State private var lastScrollOffset: CGFloat = 0
    @State private var barHidden = false
    @State private var navSurah: Surah? = nil
    @State private var homeSegment = 0
    var scrollMotionActive: Bool { scrollMotionOn && !reduceAll && !systemReduce }

    var isSimple: Bool { interfaceStyle != "distinctive" }
    var city: SakinaCity { SakinaCity.named(cityName) }
    var calc: PrayerCalculator {
        var c = PrayerCalculator(latitude: city.lat, longitude: city.lon,
                                 method: CalculationMethod(rawValue: methodRaw) ?? .egyptian,
                                 madhab: AsrMadhab(rawValue: madhabRaw) ?? .standard)
        c.timeZone = TimeZone(identifier: city.tz) ?? .current
        c.minuteAdjustment = minuteAdjustment
        return c
    }
    func nextPrayer(at date: Date, today: DayPrayerTimes) -> (Prayer, Date) {
        for entry in today.ordered where entry.prayer.isPrayer && entry.time > date {
            return (entry.prayer, entry.time)
        }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date
        return (.fajr, calc.times(on: tomorrow).time(for: .fajr))
    }
    func previousPrayerTime(at date: Date, today: DayPrayerTimes) -> Date {
        if let prev = today.ordered.last(where: { $0.prayer.isPrayer && $0.time <= date }) { return prev.time }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        return calc.times(on: yesterday).time(for: .isha)
    }
    func clockString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm"
        f.timeZone = TimeZone(identifier: city.tz)
        return f.string(from: date)
    }
    func hijriString(_ date: Date, weekday: Bool) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: L10n.lang)
        f.timeZone = TimeZone(identifier: city.tz)
        f.dateFormat = weekday ? ((L10n.lang == "ar" || L10n.lang == "ur") ? "EEEE، d MMMM yyyy" : "EEEE, d MMMM yyyy") : "d MMMM yyyy"
        return f.string(from: date) + (L10n.lang == "ar" || L10n.lang == "ur" ? " هـ" : " AH")
    }
    func gregorianString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.lang == "ar" ? "ar_EG" : L10n.lang)
        f.timeZone = TimeZone(identifier: city.tz)
        f.dateFormat = (L10n.lang == "ar" || L10n.lang == "ur") ? "EEEE، d MMMM yyyy" : "EEEE, d MMMM yyyy"
        return f.string(from: date)
    }
    func remainingText(_ target: Date, _ from: Date) -> String {
        let mins = max(0, Int(target.timeIntervalSince(from)) / 60)
        if mins >= 60 {
            return "\(L10n.t("remaining")) \(localizedNumber(mins / 60)) \(L10n.t("hourShort")) \(localizedNumber(mins % 60)) \(L10n.t("minShort"))"
        }
        return "\(L10n.t("remaining")) \(localizedNumber(mins)) \(L10n.t("minShort"))"
    }
    var homeBg: Color {
        if isSimple { return scheme == .dark ? Color(red: 0.04, green: 0.06, blue: 0.05) : Color(red: 0.973, green: 0.969, blue: 0.953) }
        return scheme == .dark ? Color(red: 0.027, green: 0.102, blue: 0.075) : Color(red: 0.98, green: 0.965, blue: 0.925)
    }
    var emeraldGrad: LinearGradient {
        LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31), Color(red: 0.016, green: 0.24, blue: 0.17)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var goldGrad: LinearGradient {
        LinearGradient(colors: [Color(red: 0.89, green: 0.70, blue: 0.31), Color(red: 0.79, green: 0.59, blue: 0.18)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var counts: [String: Int] {
        var result: [String: Int] = [:]
        for part in dhikrCountsRaw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { result[String(pieces[0])] = v }
        }
        return result
    }
    func remainingAdhkar(_ items: [DhikrItem]) -> Int {
        items.filter { (counts[$0.id] ?? 0) < $0.target }.count
    }
    var verseOfDay: (surah: Int, ayah: Int, text: String) {
        let picks: [(Int, Int)] = [(94, 5), (2, 152), (65, 3), (14, 7), (2, 286), (55, 13), (40, 60), (13, 28)]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 1
        let pick = picks[day % picks.count]
        if let s = store.surahs.first(where: { $0.n == pick.0 }),
           s.displayAyahs.indices.contains(pick.1 - 1) {
            return (pick.0, pick.1, s.displayAyahs[pick.1 - 1])
        }
        return (94, 6, "إِنَّ مَعَ الْعُسْرِ يُسْرًا")
    }
    func showToast(_ text: String) {
        toasts.show(text)
    }
    func toggleSalawatReminder() {
        let on = !(salawatOn && salawatReminder)
        salawatOn = on; salawatReminder = on
        scheduleSakinaNotifications()
        haptic(hapticsOn)
    }
    var salawatActive: Bool { salawatOn && salawatReminder }

    func handleSearchAction(_ action: QuickSearchAction) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            switch action {
            case .tab(let tab): selectedTab = tab
            case .sheet(let id): sheet = HomeSheet(id: id)
            case .surah(let surah): navSurah = surah
            case .adhkar(let category): sheet = HomeSheet(id: category)
            }
        }
    }

    var todayItems: [TodayCardItem] {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now, today: today)
        let v = verseOfDay
        let surahName = store.surahs.first(where: { $0.n == v.surah })?.displayName ?? ""
        let remaining = remainingAdhkar(AdhkarView.morning) + remainingAdhkar(AdhkarView.evening)
        var items: [TodayCardItem] = [
            TodayCardItem(id: "prayer", title: "\(L10n.t("carouselPrayer")): \(prayerName(next.0))",
                          subtitle: "\(clockString(next.1)) — \(remainingText(next.1, now))",
                          icon: "clock.fill", green: true),
            TodayCardItem(id: "verse", title: L10n.t("carouselVerse"),
                          subtitle: "﴿\(v.text)﴾ — \(surahName)",
                          icon: "sparkle", green: false),
            TodayCardItem(id: "adhkar", title: L10n.t("carouselAdhkar"),
                          subtitle: "\(localizedNumber(remaining)) \(L10n.t("adhkarWord"))",
                          icon: "moon.fill", green: false),
            TodayCardItem(id: "calendar", title: L10n.t("carouselCalendar"),
                          subtitle: hijriString(now, weekday: false),
                          icon: "calendar", green: false),
        ]
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
            items.append(TodayCardItem(
                id: "continue", title: L10n.t("carouselContinue"),
                subtitle: "\(L10n.t("surah")) \(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))",
                icon: "book.closed.fill", green: true))
        }
        return items
    }

    func todayCardAction(_ id: String) {
        haptic(hapticsOn)
        switch id {
        case "prayer": selectedTab = 1
        case "verse": navSurah = store.surahs.first(where: { $0.n == verseOfDay.surah })
        case "adhkar": sheet = HomeSheet(id: "evening")
        case "calendar": sheet = HomeSheet(id: "calendar")
        case "continue":
            if let last = store.surahs.first(where: { $0.n == lastSurah }) { navSurah = last }
        default: break
        }
    }

    var todayCarousel: some View {
        TodayCarouselView(items: todayItems) { todayCardAction($0) }
    }

    // عناصر الرئيسية زي الموقع: شريط بحث سريع، بانر الإضافات، ومبدّل الأقسام.
    var quickSearchBar: some View {
        Button { sheet = HomeSheet(id: "search") } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                Text(L10n.t("searchHint")).font(sakinaAppFont(15))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 16).frame(minHeight: 52)
            .background(SakinaTheme.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.t("quickSearch"))
    }

    var additionsBanner: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("bannerTitle")).font(sakinaAppFont(20, .bold)).foregroundStyle(.white)
                Text(L10n.t("aboutTagline")).font(sakinaAppFont(14))
                    .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
            }
            Spacer()
            Button(L10n.t("startWord")) { sheet = HomeSheet(id: "all") }
                .font(sakinaAppFont(15, .bold))
                .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                .padding(.horizontal, 22).frame(minHeight: 44)
                .background(goldGrad).clipShape(Capsule())
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(emeraldGrad).clipShape(RoundedRectangle(cornerRadius: 26))
    }

    var homeSwitcher: some View {
        HStack(spacing: 6) {
            ForEach(Array([(L10n.t("todayWord"), 0), (L10n.t("prayerTimes"), 1),
                           (L10n.t("adhkar"), 3)].enumerated()), id: \.offset) { index, item in
                Button {
                    homeSegment = index
                    if item.1 != 0 { selectedTab = item.1 }
                    haptic(hapticsOn)
                } label: {
                    Text(item.0).font(sakinaAppFont(15, .semibold))
                        .foregroundStyle(homeSegment == index ? .white : .secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(homeSegment == index ? SakinaTheme.emerald : Color.clear)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(SakinaTheme.card(scheme))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    ScrollOffsetReader(space: "homeScroll")
                    Group {
                        if isSimple { simpleHome } else { distinctiveHome }
                    }
                    .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 30)
                    .frame(maxWidth: 700)
                }
            }
            .coordinateSpace(name: "homeScroll")
            .onPreferenceChange(ScrollOffsetKey.self) { offset in
                guard scrollMotionActive else { barHidden = false; return }
                scrollOffset = offset
                if offset > -60 {
                    barHidden = false
                } else if offset < lastScrollOffset - 14 {
                    barHidden = true
                } else if offset > lastScrollOffset + 14 {
                    barHidden = false
                }
                lastScrollOffset = offset
            }
            .overlay(alignment: .top) {
                if scrollMotionActive {
                    ScrollProgressBar(progress: Double(min(1, max(0, -scrollOffset / 1400))))
                        .padding(.horizontal, 18)
                        .padding(.top, 2)
                }
            }
            .toolbar(barHidden && scrollMotionActive ? .hidden : .visible, for: .tabBar)
            .background(homeBg)
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Surah.self) { ReaderView(surah: $0, startAyah: nil) }
            .navigationDestination(for: AyahHit.self) { ReaderView(surah: $0.surah, startAyah: $0.ayahIndex) }
            .navigationDestination(item: $navSurah) { ReaderView(surah: $0, startAyah: nil) }
            .sheet(item: $sheet) { s in sheetContent(s.id) }
            .onAppear { now = Date(); resetAdhkarIfNewDay(); rollStepsDay() }
            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { now = $0 }
        }
    }

    @ViewBuilder func sheetContent(_ id: String) -> some View {
        switch id {
        case "tasbeeh":
            VStack(spacing: 14) {
                Text(L10n.t("tasbeeh")).font(sakinaAppFont(21, .bold))
                TasbeehView()
                Button(L10n.t("doneWord")) { sheet = nil }
                    .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(18).background(homeBg)
            .presentationDetents([.large])
        case "qibla":
            VStack(spacing: 14) {
                Text(L10n.t("qiblaWord")).font(sakinaAppFont(21, .bold))
                QiblaView(calc: calc, city: city)
                Button(L10n.t("doneWord")) { sheet = nil }
                    .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(18).background(homeBg)
            .presentationDetents([.medium, .large])
        case "reorder":
            reorderSheet
        case "search":
            QuickSearchView { handleSearchAction($0) }
                .presentationDetents([.large])
        case "calendar":
            NavigationStack {
                SakinaCalendarView(timeZone: TimeZone(identifier: city.tz) ?? .current)
            }
            .presentationDetents([.large])
        case "table":
            NavigationStack {
                PrayerTableView(calc: calc, city: city)
            }
            .presentationDetents([.large])
        case "all":
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("allSections")).font(sakinaAppFont(21, .bold))
                ForEach([(1, L10n.t("prayerTimes"), "clock.fill"), (2, L10n.t("mushaf"), "book.closed.fill"),
                         (3, L10n.t("adhkar"), "sparkles"), (4, L10n.t("settings"), "gearshape.fill")], id: \.0) { tab, label, icon in
                    Button { sheet = nil; selectedTab = tab } label: {
                        HStack(spacing: 12) {
                            Image(systemName: icon).foregroundStyle(SakinaTheme.accentText(scheme))
                            Text(label).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: sakinaChevron).foregroundStyle(.secondary)
                        }
                        .padding(16).background(SakinaTheme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                }
                Spacer()
            }
            .padding(18).background(homeBg)
            .presentationDetents([.medium])
        case "guide":
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L10n.t("learnPrayer")).font(sakinaAppFont(21, .bold))
                    ForEach(["guide1", "guide2", "guide3", "guide4"], id: \.self) { key in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(SakinaTheme.accentText(scheme))
                            Text(L10n.t(key)).font(sakinaAppFont(16)).foregroundStyle(.primary)
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    Button(L10n.t("doneWord")) { sheet = nil }
                        .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(18)
            }
            .background(homeBg)
            .presentationDetents([.medium, .large])
        default:
            // أذكار بقسمها الحقيقي
            AdhkarView(initialCategory: id)
                .presentationDetents([.large])
        }
    }

    var blockNames: [(String, String)] {
        [("prayer", L10n.t("prayerTimesTitle")), ("today", L10n.t("todayCards")),
         ("cards", "\(L10n.t("adhkar")) • \(L10n.t("qiblaWord"))"),
         ("hijri", hijriString(now, weekday: false)), ("quick", L10n.t("quickAccess")),
         ("salawat", L10n.t("salawat")), ("wird", L10n.t("dailyWird")),
         ("verse", L10n.t("verseOfDay")), ("moment", L10n.t("momentDhikr")),
         ("progress", L10n.t("todayProgress"))]
    }
    var orderedBlocks: [String] {
        let all = blockNames.map(\.0)
        var order = homeOrderRaw.split(separator: ",").map(String.init).filter { all.contains($0) }
        for b in all where !order.contains(b) { order.append(b) }
        return order
    }
    var reorderSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("reorderCardsSub")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                Text(L10n.t("dragHint")).font(sakinaAppFont(13, .semibold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
                List {
                    ForEach(orderedBlocks, id: \.self) { block in
                        HStack(spacing: 10) {
                            Image(systemName: "line.3.horizontal")
                                .foregroundStyle(SakinaTheme.goldText(scheme))
                            Text(blockNames.first(where: { $0.0 == block })?.1 ?? block)
                                .font(sakinaAppFont(16, .semibold)).foregroundStyle(.primary)
                            Spacer()
                        }
                        .padding(.vertical, 6)
                        .listRowBackground(SakinaTheme.card(scheme))
                    }
                    .onMove { offsets, destination in
                        let before = orderedBlocks
                        var order = orderedBlocks
                        order.move(fromOffsets: offsets, toOffset: destination)
                        homeOrderRaw = order.joined(separator: ",")
                        haptic(hapticsOn)
                        toasts.show(L10n.t("cardMoved"), icon: "arrow.up.arrow.down") {
                            homeOrderRaw = before.joined(separator: ",")
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.editMode, .constant(.active))
                Button(L10n.t("doneWord")) { sheet = nil }
                    .font(sakinaAppFont(16, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(SakinaTheme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(18).background(homeBg)
            .navigationTitle(L10n.t("customizeHome"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large])
    }
    func moveBlock(_ idx: Int, _ delta: Int) {
        var order = orderedBlocks
        let target = idx + delta
        guard order.indices.contains(idx), order.indices.contains(target) else { return }
        order.swapAt(idx, target)
        let before = orderedBlocks
        homeOrderRaw = order.joined(separator: ",")
        haptic(hapticsOn)
        toasts.show(L10n.t("cardMoved"), icon: "arrow.up.arrow.down") {
            homeOrderRaw = before.joined(separator: ",")
        }
    }

    // MARK: البسيط
    var simpleHome: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now, today: today)
        let prev = previousPrayerTime(at: now, today: today)
        return VStack(spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionTitle(title: L10n.t("homeTab"))
                    Text(L10n.t("aboutTagline")).font(sakinaAppFont(14))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { sheet = HomeSheet(id: "calendar") } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                        .frame(width: 46, height: 46)
                        .background(SakinaTheme.card(scheme))
                        .clipShape(Circle())
                        .overlay(Circle().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                .accessibilityLabel(L10n.t("calendar"))
                Button { sheet = HomeSheet(id: "search") } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                        .frame(width: 46, height: 46)
                        .background(SakinaTheme.card(scheme))
                        .clipShape(Circle())
                        .overlay(Circle().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                .accessibilityLabel(L10n.t("quickSearch"))
                Text("س").font(sakinaAppFont(21, .bold)).foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(LinearGradient(colors: [Color(red: 0.04, green: 0.54, blue: 0.41), Color(red: 0.02, green: 0.27, blue: 0.20)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Circle())
            }
            quickSearchBar
            additionsBanner
            homeSwitcher
            // بطاقة الصلاة البيضاء
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let fraction = min(1, max(0, context.date.timeIntervalSince(prev) / max(1, next.1.timeIntervalSince(prev))))
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top) {
                        Text(L10n.t("nextPrayer")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(city.displayName).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                            Text(hijriString(now, weekday: false)).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                        }
                        GoldCrescent3D(size: 62)
                    }
                    Text(prayerName(next.0)).font(sakinaAppFont(30, .bold))
                    Text(clockString(next.1)).font(sakinaAppFont(54, .bold))
                        .foregroundStyle(scheme == .dark ? Color(red: 0.56, green: 0.89, blue: 0.75) : Color(red: 0.04, green: 0.42, blue: 0.31))
                        .environment(\.layoutDirection, .leftToRight)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 12) {
                        Text(remainingText(next.1, context.date))
                            .font(sakinaAppFont(14, .semibold))
                            .foregroundStyle(scheme == .dark ? Color(red: 0.56, green: 0.89, blue: 0.75) : Color(red: 0.03, green: 0.31, blue: 0.24))
                            .padding(.horizontal, 14).padding(.vertical, 6)
                            .background(scheme == .dark ? Color(red: 0.07, green: 0.24, blue: 0.18) : Color(red: 0.87, green: 0.95, blue: 0.91))
                            .clipShape(Capsule())
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.secondary.opacity(0.18)).frame(height: 5)
                                Capsule().fill(SakinaTheme.gold).frame(width: geo.size.width * fraction, height: 5)
                            }
                        }
                        .frame(height: 5)
                        .environment(\.layoutDirection, .leftToRight)
                    }
                }
                .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 28))
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                .shadow(color: scheme == .dark ? .clear : Color.black.opacity(0.05), radius: 14, y: 6)
            }
            todayCarousel.revealOnScroll()
            // أربع دوائر
            HStack(spacing: 8) {
                simpleCircle(L10n.t("adhkar"), "moon.fill",
                             Color(red: 0.91, green: 0.90, blue: 0.98), Color(red: 0.36, green: 0.29, blue: 0.77)) { sheet = HomeSheet(id: "evening") }
                simpleCircle(L10n.t("qiblaWord"), "location.north.circle.fill",
                             Color(red: 0.98, green: 0.94, blue: 0.84), Color(red: 0.66, green: 0.49, blue: 0.12)) { sheet = HomeSheet(id: "qibla") }
                simpleCircle(L10n.t("mushaf"), "book.closed.fill",
                             Color(red: 0.87, green: 0.95, blue: 0.91), Color(red: 0.04, green: 0.42, blue: 0.31)) { selectedTab = 2 }
                simpleCircle(L10n.t("tasbeeh"), "sparkle",
                             Color(red: 0.98, green: 0.91, blue: 0.89), Color(red: 0.75, green: 0.27, blue: 0.23)) {
                    UserDefaults.standard.set("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", forKey: "tasbeehPhrase")
                    sheet = HomeSheet(id: "tasbeeh")
                }
            }
            // ثلاثة صفوف
            continueRow
            simpleRow(L10n.t("eveningAdhkar"),
                      "\(L10n.t("remainingWord")) \(localizedNumber(remainingAdhkar(AdhkarView.evening))) \(L10n.t("adhkarWord"))",
                      "moon.fill", SakinaTheme.accentText(scheme)) { sheet = HomeSheet(id: "evening") }
            simpleRow(L10n.t("verseOfDay"), "﴿\(verseOfDay.text)﴾",
                      "sparkle", SakinaTheme.goldText(scheme)) {
                UIPasteboard.general.string = "﴿\(verseOfDay.text)﴾ — \(L10n.t("surah")) \(store.surahs.first(where: { $0.n == verseOfDay.surah })?.displayName ?? ""), \(L10n.t("ayah")) \(localizedNumber(verseOfDay.ayah))"
                haptic(hapticsOn); showToast(L10n.t("verseCopied"))
            }
            simpleRow(L10n.t("calendar"), hijriString(now, weekday: false),
                      "calendar", SakinaTheme.goldText(scheme)) { sheet = HomeSheet(id: "calendar") }
            simpleRow(L10n.t("tableTitle"), L10n.t("tableSub"),
                      "tablecells.fill", SakinaTheme.accentText(scheme)) { sheet = HomeSheet(id: "table") }
            // يومك ببساطة
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t("yourDaySimple")).font(sakinaAppFont(23, .bold))
                Text(L10n.t("threeSteps")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                stepRow("prayer", "\(L10n.t("prayStep")) \(prayerName(next.0))",
                        "\(remainingText(next.1, now)) — \(notificationsOn ? L10n.t("alertOn") : L10n.t("alertOff"))")
                stepRow("wird", L10n.t("readWird"), wirdSubtitle)
                stepRow("adhkar", L10n.t("eveningAdhkar"),
                        "\(L10n.t("remainingWord")) \(localizedNumber(remainingAdhkar(AdhkarView.evening))) \(L10n.t("adhkarWord"))")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // الصلاة على النبي
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("salawat")).font(sakinaAppFont(20, .bold)).foregroundStyle(.white)
                    Text(L10n.t("salawatHourlySub")).font(sakinaAppFont(14))
                        .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
                }
                Spacer()
                Button(salawatActive ? L10n.t("enabledWord") : L10n.t("enableIt")) { toggleSalawatReminder() }
                    .font(sakinaAppFont(15, .bold))
                    .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                    .padding(.horizontal, 20).frame(minHeight: 44)
                    .background(goldGrad).clipShape(Capsule())
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(emeraldGrad).clipShape(RoundedRectangle(cornerRadius: 26))
            // رتّب رئيسيتك
            Button { sheet = HomeSheet(id: "reorder") } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("reorderHome")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                        Text(L10n.t("chooseFirst")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "square.grid.2x2.fill").font(.system(size: 20))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
        }
    }
    func simpleCircle(_ label: String, _ icon: String, _ bg: Color, _ fg: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 25)).foregroundStyle(fg)
                    .frame(width: 64, height: 64)
                    .background(scheme == .dark ? Color(red: 0.09, green: 0.14, blue: 0.11) : bg)
                    .clipShape(Circle())
                Text(label).font(sakinaAppFont(14, .semibold)).foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
    func simpleRow(_ title: String, _ subtitle: String, _ icon: String, _ fg: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 20)).foregroundStyle(fg)
                    .frame(width: 50, height: 50)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13) : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                    Text(subtitle).font(sakinaAppFont(14)).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                Image(systemName: sakinaChevron).foregroundStyle(.secondary)
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    @ViewBuilder var continueRow: some View {
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
            NavigationLink(value: AyahHit(surah: last, ayahIndex: min(lastAyah, max(0, last.displayAyahs.count - 1)),
                                          text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                HStack(spacing: 12) {
                    Image(systemName: "book.closed.fill").font(.system(size: 20))
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                        .frame(width: 50, height: 50)
                        .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13) : Color(red: 0.93, green: 0.96, blue: 0.94))
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("continueReading")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                        Text("\(L10n.t("surah")) \(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))")
                            .font(sakinaAppFont(14)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: sakinaChevron).foregroundStyle(.secondary)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            }
            .buttonStyle(.plain)
        } else {
            simpleRow(L10n.t("continueReading"), L10n.t("mushaf"), "book.closed.fill", SakinaTheme.accentText(scheme)) { selectedTab = 2 }
        }
    }
    var wirdSubtitle: String {
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
            return "\(L10n.t("surah")) \(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))"
        }
        return L10n.t("mushaf")
    }
    func rollStepsDay() {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: city.tz) ?? .current
        let c = cal.dateComponents([.year, .month, .day], from: Date())
        let key = "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
        if homeStepsDay != key { homeStepsDay = key; homeStepsRaw = "" }
    }
    func stepRow(_ id: String, _ title: String, _ subtitle: String) -> some View {
        let done = homeStepsRaw.split(separator: ",").map(String.init).contains(id)
        return Button {
            var set = Set(homeStepsRaw.split(separator: ",").map(String.init).filter { !$0.isEmpty })
            if done { set.remove(id) } else { set.insert(id) }
            homeStepsRaw = set.sorted().joined(separator: ",")
            haptic(hapticsOn)
            showToast(done ? L10n.t("stepUndone") : L10n.t("stepDone"))
        } label: {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark" : "circle")
                    .font(.system(size: done ? 18 : 22, weight: .bold))
                    .foregroundStyle(done ? .white : Color.secondary.opacity(0.5))
                    .frame(width: 48, height: 48)
                    .background(done ? Color(red: 0.04, green: 0.42, blue: 0.31) : Color.clear)
                    .overlay(Circle().stroke(done ? Color.clear : Color.secondary.opacity(0.35), lineWidth: 1.5))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sakinaAppFont(17, .semibold))
                        .foregroundStyle(done ? .secondary : .primary)
                    Text(subtitle).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: المميز
    var greeting: String {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: city.tz) ?? .current
        let h = cal.component(.hour, from: now)
        if h < 5 { return L10n.t("calmNight") }
        if h < 12 { return L10n.t("goodMorning") }
        if h < 18 { return L10n.t("goodDay") }
        return L10n.t("goodEvening")
    }
    var distinctiveHome: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting).font(sakinaAppFont(27, .bold))
                    Text(L10n.t("aboutTagline")).font(sakinaAppFont(14))
                        .foregroundStyle(.secondary)
                    Text("\(gregorianString(now)) — \(hijriString(now, weekday: false))")
                        .font(sakinaAppFont(13)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { sheet = HomeSheet(id: "calendar") } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                        .frame(width: 42, height: 42)
                        .background(SakinaTheme.card(scheme))
                        .clipShape(Circle())
                        .overlay(Circle().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                .accessibilityLabel(L10n.t("calendar"))
                Button { sheet = HomeSheet(id: "search") } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                        .frame(width: 42, height: 42)
                        .background(SakinaTheme.card(scheme))
                        .clipShape(Circle())
                        .overlay(Circle().stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                .accessibilityLabel(L10n.t("quickSearch"))
                CityFloatingMenu(currentName: cityName) { selected in
                    cityName = selected.name
                    if !UserDefaults.standard.bool(forKey: "methodManual") {
                        methodRaw = selected.method
                    }
                    scheduleSakinaNotifications()
                    haptic(hapticsOn)
                    toasts.show("\(L10n.t("cityChanged")) \(selected.displayName)",
                                icon: "mappin.circle.fill")
                }
            }
            quickSearchBar
            additionsBanner
            homeSwitcher
            ForEach(orderedBlocks, id: \.self) { block in
                if arranging && dragMotionOn && !reduceAll {
                    distinctiveBlock(block)
                        .overlay(alignment: .topTrailing) { DragHandleBadge().padding(10) }
                        .opacity(draggedBlock == block ? 0.55 : 1)
                        .scaleEffect(draggedBlock == block ? 0.98 : 1)
                        .onDrag {
                            orderBeforeDrag = orderedBlocks
                            draggedBlock = block
                            return NSItemProvider(object: block as NSString)
                        }
                        .onDrop(of: [.text], delegate: BlockDropDelegate(
                            target: block,
                            order: Binding(get: { orderedBlocks },
                                           set: { homeOrderRaw = $0.joined(separator: ",") }),
                            dragged: $draggedBlock,
                            onDropFinished: {
                                let before = orderBeforeDrag
                                if !before.isEmpty && before != orderedBlocks {
                                    haptic(hapticsOn)
                                    toasts.show(L10n.t("cardMoved"), icon: "arrow.up.arrow.down") {
                                        homeOrderRaw = before.joined(separator: ",")
                                    }
                                }
                            }))
                } else {
                    distinctiveBlock(block)
                        .revealOnScroll()
                }
            }
            if arranging {
                Text(L10n.t("dragHint"))
                    .font(sakinaAppFont(13, .semibold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
            }
            Button {
                if dragMotionOn && !reduceAll {
                    withAnimation { arranging.toggle() }
                    haptic(hapticsOn)
                } else {
                    sheet = HomeSheet(id: "reorder")
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: arranging ? "checkmark.circle.fill" : "gearshape.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(arranging ? L10n.t("arrangeDone") : L10n.t("customizeHome"))
                            .font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                        Text(L10n.t("reorderCardsSub")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !arranging {
                        Button { sheet = HomeSheet(id: "reorder") } label: {
                            Image(systemName: "list.bullet")
                                .foregroundStyle(SakinaTheme.accentText(scheme))
                                .frame(width: 40, height: 40)
                        }
                        .accessibilityLabel(L10n.t("arrangeMode"))
                    }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Text(L10n.t("everyCardReal")).font(sakinaAppFont(13)).foregroundStyle(.secondary)
        }
    }
    @ViewBuilder func distinctiveBlock(_ block: String) -> some View {
        switch block {
        case "prayer": heroPrayer
        case "today": todayCarousel
        case "cards": adhkarQiblaGrid
        case "hijri": hijriCard
        case "quick": quickAccess
        case "salawat": salawatCard
        case "wird": wirdGrid
        case "verse": verseCard
        case "moment": momentCard
        case "progress": progressCard
        default: EmptyView()
        }
    }
    var heroPrayer: some View {
        let today = calc.times(on: now)
        let next = nextPrayer(at: now, today: today)
        let prev = previousPrayerTime(at: now, today: today)
        let sunrise = today.time(for: .sunrise)
        let maghrib = today.time(for: .maghrib)
        let tomorrowFajr = calc.times(on: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now).time(for: .fajr)
        let night = tomorrowFajr.timeIntervalSince(maghrib)
        let midnight = maghrib.addingTimeInterval(night / 2)
        let lastThird = maghrib.addingTimeInterval(night * 2 / 3)
        let duha = sunrise.addingTimeInterval(20 * 60)
        return TimelineView(.periodic(from: .now, by: 1)) { context in
            let fraction = min(1, max(0, context.date.timeIntervalSince(prev) / max(1, next.1.timeIntervalSince(prev))))
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    Text(L10n.t("nextPrayer")).font(sakinaAppFont(13))
                        .foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
                    Spacer()
                    GoldCrescent3D(size: 58)
                }
                HStack(alignment: .center, spacing: 10) {
                    Text(prayerName(next.0)).font(sakinaAppFont(32, .bold)).foregroundStyle(.white)
                    Text(clockString(next.1)).font(sakinaAppFont(32, .bold)).foregroundStyle(.white)
                        .environment(\.layoutDirection, .leftToRight)
                    Spacer()
                    Text(remainingText(next.1, context.date))
                        .font(sakinaAppFont(13, .bold))
                        .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(goldGrad).clipShape(Capsule())
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.22)).frame(height: 4)
                        Capsule().fill(LinearGradient(colors: [Color(red: 0.89, green: 0.70, blue: 0.31), .white],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * fraction, height: 4)
                    }
                }
                .frame(height: 4)
                .environment(\.layoutDirection, .leftToRight)
                HStack(spacing: 4) {
                    ForEach(today.ordered, id: \.prayer) { entry in
                        let isNext = entry.prayer == next.0
                        let passed = entry.time <= now && !isNext
                        VStack(spacing: 3) {
                            Text(prayerName(entry.prayer)).font(sakinaAppFont(12))
                                .foregroundStyle(isNext ? Color(red: 0.35, green: 0.26, blue: 0.05)
                                                 : Color(red: 0.75, green: 0.89, blue: 0.83))
                            Text(today.times[entry.prayer] == nil ? "--:--" : clockString(entry.time))
                                .font(sakinaAppFont(14, .bold))
                                .foregroundStyle(isNext ? Color(red: 0.17, green: 0.12, blue: 0.02) : .white)
                                .environment(\.layoutDirection, .leftToRight)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(isNext ? AnyShapeStyle(goldGrad) : AnyShapeStyle(Color.clear))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .opacity(passed ? 0.45 : 1)
                    }
                }
                HStack(spacing: 8) {
                    extraTime(L10n.t("duha"), duha)
                    extraTime(L10n.t("midnight"), midnight)
                    extraTime(L10n.t("lastThird"), lastThird)
                }
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(emeraldGrad).clipShape(RoundedRectangle(cornerRadius: 26))
        }
    }
    func extraTime(_ label: String, _ date: Date) -> some View {
        HStack(spacing: 5) {
            Text(label).font(sakinaAppFont(12)).foregroundStyle(Color(red: 0.75, green: 0.89, blue: 0.83))
            Text(clockString(date)).font(sakinaAppFont(12, .bold)).foregroundStyle(.white)
                .environment(\.layoutDirection, .leftToRight)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(Color.white.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 12))
    }
    func gridCard(_ title: String, _ subtitle: String, _ icon: String, green: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).font(.system(size: 19))
                    .foregroundStyle(green ? .white : SakinaTheme.accentText(scheme))
                    .frame(width: 44, height: 44)
                    .background(green ? AnyShapeStyle(goldGrad)
                                : AnyShapeStyle(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                                : Color(red: 0.93, green: 0.96, blue: 0.94)))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sakinaAppFont(17, .semibold))
                        .foregroundStyle(green ? .white : .primary)
                    Text(subtitle).font(sakinaAppFont(13))
                        .foregroundStyle(green ? Color.white.opacity(0.78) : .secondary)
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(green ? AnyShapeStyle(emeraldGrad) : AnyShapeStyle(SakinaTheme.card(scheme)))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(green ? Color.clear : SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var adhkarQiblaGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                gridCard(L10n.t("morningAdhkar"), L10n.t("startYourDay"), "sun.max.fill", green: true) { sheet = HomeSheet(id: "morning") }
                gridCard(L10n.t("sleepAdhkar"), L10n.t("itsTime"), "moon.fill", green: false) { sheet = HomeSheet(id: "sleep") }
            }
            HStack(spacing: 12) {
                gridCard(L10n.t("qiblaWord"), L10n.t("kaabaDirection"), "location.north.circle.fill", green: true) { sheet = HomeSheet(id: "qibla") }
                gridCard(L10n.t("nearbyMosques"), L10n.t("nearestToYou"), "building.columns.fill", green: false) {
                    if let url = URL(string: "https://maps.apple.com/?q=mosque") {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
    }
    var hijriCard: some View {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = TimeZone(identifier: city.tz) ?? .current
        let day = cal.component(.day, from: now)
        let isWhite = (13...15).contains(day)
        return HStack(spacing: 14) {
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.96, green: 0.89, blue: 0.68), Color(red: 0.85, green: 0.71, blue: 0.36)],
                                     center: .center, startRadius: 4, endRadius: 30))
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text(hijriString(now, weekday: false)).font(sakinaAppFont(19, .bold)).foregroundStyle(.white)
                Text(isWhite ? L10n.t("whiteDays") : L10n.t("whiteDaysSoon"))
                    .font(sakinaAppFont(13)).foregroundStyle(Color(red: 0.73, green: 0.76, blue: 0.87))
            }
            Spacer()
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Color(red: 0.11, green: 0.14, blue: 0.25), Color(red: 0.05, green: 0.08, blue: 0.16)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .contentShape(Rectangle())
        .onTapGesture { sheet = HomeSheet(id: "calendar") }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(L10n.t("calendar"))
    }
    var quickAccess: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.t("quickAccess")).font(sakinaAppFont(19, .bold))
                Spacer()
                Text(L10n.t("quickAccessSub")).font(sakinaAppFont(12)).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                quickButton(L10n.t("duas"), "hands.sparkles.fill") { sheet = HomeSheet(id: "prayer") }
                quickButton(L10n.t("khatma"), "book.closed.fill") { selectedTab = 2 }
                quickButton(L10n.t("learnPrayer"), "clock.fill") { sheet = HomeSheet(id: "guide") }
                quickButton(L10n.t("allSections"), "square.grid.2x2.fill") { sheet = HomeSheet(id: "all") }
            }
        }
    }
    func quickButton(_ label: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 19))
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                    .frame(width: 46, height: 46)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Circle())
                Text(label).font(sakinaAppFont(13, .semibold)).foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var salawatCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("salawat")).font(sakinaAppFont(19, .bold))
                Spacer()
                Text(L10n.t("discover")).font(sakinaAppFont(13, .bold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
            }
            Text(L10n.t("salawatHourlySub")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Button(salawatActive ? L10n.t("reminderOn") : L10n.t("enableReminder")) { toggleSalawatReminder() }
                    .font(sakinaAppFont(15, .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 20).frame(minHeight: 46)
                    .background(SakinaTheme.emerald).clipShape(Capsule())
                Button(L10n.t("allFeatures")) { sheet = HomeSheet(id: "all") }
                    .font(sakinaAppFont(15, .semibold)).foregroundStyle(.primary)
                    .padding(.horizontal, 20).frame(minHeight: 46)
                    .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                : Color(red: 0.93, green: 0.96, blue: 0.94))
                    .clipShape(Capsule())
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.gold, lineWidth: 1.2))
    }
    var wirdGrid: some View {
        HStack(spacing: 12) {
            gridCard(L10n.t("dailyWird"), wirdSubtitle, "book.closed.fill", green: true) { selectedTab = 2 }
            if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }) {
                NavigationLink(value: AyahHit(surah: last, ayahIndex: min(lastAyah, max(0, last.displayAyahs.count - 1)),
                                              text: last.displayAyahs.indices.contains(lastAyah) ? last.displayAyahs[lastAyah] : "")) {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: "sparkle").font(.system(size: 19))
                            .foregroundStyle(SakinaTheme.accentText(scheme))
                            .frame(width: 44, height: 44)
                            .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                                        : Color(red: 0.93, green: 0.96, blue: 0.94))
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.t("continueReading")).font(sakinaAppFont(17, .semibold)).foregroundStyle(.primary)
                            Text("\(last.displayName) — \(L10n.t("ayah")) \(localizedNumber(lastAyah + 1))")
                                .font(sakinaAppFont(13)).foregroundStyle(.secondary)
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                gridCard(L10n.t("continueReading"), L10n.t("mushaf"), "sparkle", green: false) { selectedTab = 2 }
            }
        }
    }
    var verseCard: some View {
        let v = verseOfDay
        let surahName = store.surahs.first(where: { $0.n == v.surah })?.displayName ?? ""
        let shareText = "﴿\(v.text)﴾ — \(L10n.t("surah")) \(surahName), \(L10n.t("ayah")) \(localizedNumber(v.ayah))"
        return VStack(spacing: 14) {
            HStack {
                Text(L10n.t("verseOfDay")).font(sakinaAppFont(16, .bold))
                    .foregroundStyle(scheme == .dark ? Color(red: 0.50, green: 0.84, blue: 0.71) : Color(red: 0.04, green: 0.42, blue: 0.31))
                Spacer()
                Text("\(L10n.t("surah")) \(surahName) — \(localizedNumber(v.ayah))")
                    .font(sakinaAppFont(13)).foregroundStyle(.secondary)
            }
            Text(v.text).font(sakinaAppFont(28, .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(scheme == .dark ? Color(red: 0.95, green: 0.90, blue: 0.77) : Color(red: 0.17, green: 0.14, blue: 0.06))
            HStack(spacing: 8) {
                verseButton(L10n.t("mushaf"), "book.closed.fill") { selectedTab = 2 }
                verseButton(L10n.t("copyWord"), "doc.on.doc") {
                    UIPasteboard.general.string = shareText
                    haptic(hapticsOn); showToast(L10n.t("verseCopied"))
                }
                ShareLink(item: shareText) {
                    VStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 16))
                        Text(L10n.t("shareWord")).font(sakinaAppFont(12, .semibold))
                    }
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color.white.opacity(scheme == .dark ? 0.08 : 0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                verseButton(L10n.t("verseOfDay"), "photo") {
                    UIPasteboard.general.string = shareText
                    haptic(hapticsOn); showToast(L10n.t("verseCopied"))
                }
            }
        }
        .padding(18).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: scheme == .dark
                                   ? [Color(red: 0.16, green: 0.13, blue: 0.06), Color(red: 0.11, green: 0.09, blue: 0.03)]
                                   : [Color(red: 1.0, green: 0.98, blue: 0.94), Color(red: 0.97, green: 0.93, blue: 0.82)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(scheme == .dark ? Color(red: 0.29, green: 0.23, blue: 0.08)
                    : Color(red: 0.91, green: 0.85, blue: 0.68), lineWidth: 1))
    }
    func verseButton(_ label: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 16))
                Text(label).font(sakinaAppFont(12, .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.white.opacity(scheme == .dark ? 0.08 : 0.75))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var momentPhrases: [String] {
        ["أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
         "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ"]
    }
    var momentCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text(L10n.t("momentDhikr")).font(sakinaAppFont(16, .bold))
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                Spacer()
                Text("\(localizedNumber(100)) \(L10n.t("timesWord"))")
                    .font(sakinaAppFont(13)).foregroundStyle(.secondary)
            }
            Text(momentPhrases[momentIndex % momentPhrases.count])
                .font(sakinaAppFont(25, .bold)).multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button(L10n.t("startCounting")) {
                    UserDefaults.standard.set(momentPhrases[momentIndex % momentPhrases.count], forKey: "tasbeehPhrase")
                    UserDefaults.standard.set(100, forKey: "tasbeehTarget")
                    sheet = HomeSheet(id: "tasbeeh")
                }
                .font(sakinaAppFont(15, .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 22).frame(minHeight: 46)
                .background(SakinaTheme.emerald).clipShape(Capsule())
                Button(L10n.t("anotherDhikr")) {
                    momentIndex += 1; haptic(hapticsOn)
                }
                .font(sakinaAppFont(15, .semibold)).foregroundStyle(.primary)
                .padding(.horizontal, 22).frame(minHeight: 46)
                .background(scheme == .dark ? Color(red: 0.05, green: 0.16, blue: 0.13)
                            : Color(red: 0.93, green: 0.96, blue: 0.94))
                .clipShape(Capsule())
            }
        }
        .padding(18).frame(maxWidth: .infinity)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
    }
    var progressCard: some View {
        let today = calc.times(on: now)
        let passed = today.ordered.filter { $0.prayer.isPrayer && $0.time <= now }.count
        let allAdhkar = AdhkarView.morning + AdhkarView.evening
        let doneAdhkar = allAdhkar.filter { (counts[$0.id] ?? 0) >= $0.target }.count
        let adhkarFraction = allAdhkar.isEmpty ? 0 : Double(doneAdhkar) / Double(allAdhkar.count)
        var wirdFraction = 0.0
        var wirdLabel = "—"
        if lastSurah > 0, let last = store.surahs.first(where: { $0.n == lastSurah }), !last.displayAyahs.isEmpty {
            wirdFraction = min(1, Double(lastAyah + 1) / Double(last.displayAyahs.count))
            wirdLabel = "\(localizedNumber(lastAyah + 1)) \(L10n.t("of")) \(localizedNumber(last.displayAyahs.count))"
        }
        return VStack(alignment: .leading, spacing: 14) {
            Text(L10n.t("todayProgress")).font(sakinaAppFont(19, .bold))
            progressRow(L10n.t("prayersWord"),
                        "\(localizedNumber(passed)) \(L10n.t("of")) \(localizedNumber(5))",
                        Double(passed) / 5)
            progressRow(L10n.t("wirdWord"), wirdLabel, wirdFraction)
            progressRow(L10n.t("adhkar"),
                        "\(localizedNumber(Int((adhkarFraction * 100).rounded())))٪",
                        adhkarFraction)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture { sheet = HomeSheet(id: "table") }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(L10n.t("tableTitle"))
    }
    func progressRow(_ label: String, _ value: String, _ fraction: Double) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(label).font(sakinaAppFont(15, .semibold))
                Spacer()
                Text(value).font(sakinaAppFont(14, .bold))
                    .foregroundStyle(SakinaTheme.goldText(scheme))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.18)).frame(height: 5)
                    Capsule().fill(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                           Color(red: 0.89, green: 0.70, blue: 0.31)],
                                                  startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * min(1, max(0, fraction)), height: 5)
                }
            }
            .frame(height: 5)
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}
