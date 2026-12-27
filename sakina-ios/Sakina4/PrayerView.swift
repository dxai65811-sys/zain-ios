import SwiftUI
import CoreLocation
import UserNotifications

// MARK: - Prayer times page, website system exactly (صفحة المواقيت بنظام الموقع)
// Header «المواقيت» + gold diamond + Gregorian — Hijri date + city pill,
// emerald hero (الصلاة القادمة, name + time + gold remain pill, gold
// progress bar, live countdown), sun arc card, «مواقيت اليوم» grouped list
// (emerald icon squares, gold for the next prayer, bell per prayer),
// duha/midnight/last-third marks, city + calculation method + calendar,
// then the website table inline: search, المواقيت/إنجازي tabs, sortable
// columns, status pills, bell toggles and achievement bars — real data.

struct PrayerView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageIsActive) private var outerPageActive
    @AppStorage("cityName") private var cityName = CityPreset.cairo.name
    @AppStorage("customCityName") private var customCityName = ""
    @AppStorage("method") private var methodRaw = CalculationMethod.egyptian.rawValue
    @AppStorage("notifOn") private var notifOn = false
    @State private var showLocation = false
    @State private var showCalendar = false
    @State private var showQibla = false
    @State private var bellTick = 0
    @State private var tblTab = SessionState.prayerTblTab  // per-launch only (MED-app24)
    @State private var refreshTick = 0
    @State private var suppressNotifToast = false
    @State private var tblQuery = ""
    @State private var tblDebounced = ""
    @State private var sortKey = "time"
    @State private var sortDir = 1
    @Environment(\.toastCenter) private var toastCenterOpt

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    BarScrollReporter(tab: 1).id("pageTop")
                    header.scrollReveal(0, key: "prayer-header")
                    hero.prayerScrub().scrollReveal(1, key: "prayer-hero")
                    timesSection
                    nightMarks
                    infoCard.scrollReveal(12, key: "prayer-infoCard")
                    alertsCard.scrollReveal(13, key: "prayer-alertsCard")
                    // Additions below the website sections, not
                    // cutting between them (build 106). The old
                    // sortable table repeated timesSection and
                    // is no longer shown.
                    SunArcCard().padding(.top, 14).scrollReveal(14, key: "prayer-sunarc")
                    PrayerTrackingCard().padding(.top, 14).scrollReveal(15, key: "prayer-tracking")
                    FocusModeCard().padding(.top, 14).scrollReveal(16, key: "prayer-focus")
                    QadaCard().padding(.top, 14).scrollReveal(17, key: "prayer-qada")
                }
                .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 124)
                .scrollReporter17(tab: 1, page: 1)
            }
            .onReceive(NotificationCenter.default.publisher(for: .scrollToTop)) { note in
                guard (note.userInfo?["tab"] as? Int) == 1 else { return }
                if MotionPrefs.scroll {
                    withAnimation(.easeInOut(duration: 0.45)) { proxy.scrollTo("pageTop", anchor: .top) }
                } else { proxy.scrollTo("pageTop", anchor: .top) }
            }
            }
            .coordinateSpace(name: "barScroll1")
            .barScrollTracking(tab: 1)
            .scrollProgressTracking(page: 1)
            .overlay(alignment: .top) { ScrollProgressOverlay(page: 1) }
            .background(Theme.bg(scheme))
            .navigationBarHidden(true)
            .sheet(isPresented: $showLocation) { LocationPage().presentedSheetContent() }
            .sheet(isPresented: $showCalendar) { CalendarSheet().presentedSheetContent() }
            .sheet(isPresented: $showQibla) { QiblaSheet().presentedSheetContent() }
            .environment(\.pageIsActive, outerPageActive && !(showLocation || showCalendar || showQibla))
            .onChange(of: tblTab) { _, value in SessionState.prayerTblTab = value }
            .onAppear {
                if UserDefaults.standard.bool(forKey: "pendingQibla") {
                    UserDefaults.standard.set(false, forKey: "pendingQibla")
                    MotionPrefs.presentSheet { showQibla = true }
                }
            }
        }
    }

    // MARK: Header (website .head + .loc)

    var header: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    DynText(text: setText("المواقيت", "prayerTimes"), size: 27, weight: .bold)
                    Rectangle().fill(SetPal.gold).frame(width: 9, height: 9)
                        .rotationEffect(.degrees(45))
                }
                Text("\(Fmt.gregorian(Date())) — \(Fmt.hijri(Date()))")
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button { MotionPrefs.presentSheet { showLocation = true } } label: {
                HStack(spacing: 6) {
                    Circle().fill(SetPal.emerald2).frame(width: 7, height: 7)
                    Text(CityNames.display(Prefs.city.name))
                        .font(AppFont.ui(size: 13.5, weight: .semibold))
                }
                .padding(.horizontal, 13).frame(minHeight: 44)
                .background(Theme.card(scheme)).clipShape(Capsule())
                .contentShape(Capsule())
                .overlay(Capsule().stroke(Theme.line(scheme), lineWidth: 1))
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
        .padding(.bottom, 16)
    }

    // MARK: Hero (website .hero)

    var hero: some View {
        // Static card from cached times; remain/progress/countdown
        // tick in isolated leaves that pause offscreen/under sheets.
        let pair = PrayerDayCache.nextAndPrevious(at: Date())
        let next = pair.next
        let prev = pair.previous?.1 ?? next.1.addingTimeInterval(-6 * 3600)
        return VStack(alignment: .leading, spacing: 0) {
                Text(L10n.t("nextPrayer"))
                    .font(AppFont.ui(size: 13)).foregroundStyle(Theme.onAccentSoft)
                HStack(alignment: .center, spacing: 12) {
                    Text(next.0.localizedName)
                        .font(AppFont.ui(size: 32, weight: .bold)).foregroundStyle(.white)
                    Text(Fmt.time(next.1))
                        .font(AppFont.ui(size: 30, weight: .bold)).foregroundStyle(.white)
                        .monospacedDigit()
                    Spacer(minLength: 0)
                    ActiveTicker(interval: 15) { now in
                        Text(remainText(max(0, next.1.timeIntervalSince(now))))
                            .font(AppFont.ui(size: 13.5, weight: .bold))
                            .foregroundStyle(SetPal.hex(0x2c, 0x1e, 0x04))
                            .padding(.horizontal, 14).padding(.vertical, 7)
                            .background(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                                       startPoint: .leading, endPoint: .trailing))
                            .clipShape(Capsule())
                    }
                }
                .padding(.top, 2)
                ActiveTicker(interval: 5) { now in
                    let span = max(1, next.1.timeIntervalSince(prev))
                    let pct = min(1, max(0, now.timeIntervalSince(prev) / span))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.22))
                            Capsule().fill(LinearGradient(colors: [SetPal.gold2, .white],
                                                          startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * CGFloat(pct))
                        }
                    }
                    .frame(height: 4)
                }
                .frame(height: 4).padding(.top, 16).padding(.bottom, 14)
                HStack(spacing: 6) {
                    Text("\(L10n.t("countdownWord")):")
                        .font(AppFont.ui(size: 14)).foregroundStyle(Theme.onAccentSoft)
                    GatedCountdown(target: next.1, size: 14)
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 18).padding(.top, 20).padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [Theme.emerald2,
                                                Theme.emeraldDeep],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .task(id: next.1) {
                let wait = next.1.timeIntervalSinceNow + 1
                guard wait > 0, wait < 12 * 3600 else { return }
                try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
                if !Task.isCancelled { refreshTick += 1 }
            }
    }

    func remainText(_ diff: TimeInterval) -> String {
        let h = Int(diff) / 3600, m = (Int(diff) % 3600) / 60
        if h > 0 {
            return "\(L10n.t("remaining")) \(L10n.num(h)) \(L10n.t("hourWord")) \(L10n.num(m)) \(L10n.t("minutesWord"))"
        }
        return "\(L10n.t("remaining")) \(L10n.num(m)) \(L10n.t("minutesWord"))"
    }

    // MARK: Today's times (website #timesList)

    func bellOn(_ prayer: Prayer) -> Bool {
        _ = bellTick
        return UserDefaults.standard.object(forKey: "bell-\(prayer.rawValue)") as? Bool ?? true
    }
    func toggleBell(_ prayer: Prayer) {
        let nowOn = !bellOn(prayer)
        UserDefaults.standard.set(nowOn, forKey: "bell-\(prayer.rawValue)")
        bellTick += 1
        if !nowOn {
            NotificationScheduler.rescheduleAll()
            toastCenterOpt?.show(L10n.t("alertOff"), icon: "bell.fill")
            return
        }
        if nowOn && !notifOn {
            // Per-prayer bell alone schedules nothing while the
            // main prayer alerts are off — say so instead of
            // claiming the alert is on. It does NOT silently
            // enable the main toggle either.
            toastCenterOpt?.show(biText("اتحفظ اختيار الصلاة — فعّل «تنبيهات الصلاة» عشان التنبيه يوصلك",
                               "Saved — enable Prayer alerts for this to notify you"),
                        icon: "bell.slash.fill")
        } else if nowOn {
            // Permission FIRST, schedule only on a grant:
            // rescheduling before the answer let a denied state
            // turn the master/salawat/Ramadan switches off.
            // Switching the bell back off while the request is
            // in flight wins — no late toast, no schedule.
            let epoch = NotificationScheduler.epoch
            NotifPermission.request { granted in
                guard epoch == NotificationScheduler.epoch,
                      bellOn(prayer) else { return }
                if granted {
                    NotificationScheduler.rescheduleAll()
                    toastCenterOpt?.show(L10n.t("alertOn"), icon: "bell.fill")
                } else {
                    UserDefaults.standard.set(false,
                                              forKey: "bell-\(prayer.rawValue)")
                    bellTick += 1
                    toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                icon: "bell.slash.fill")
                }
            }
        }
    }

    var timesSection: some View {
        let today = PrayerDayCache.times(on: Date())
        let nextPrayer = PrayerDayCache.nextAndPrevious(at: Date()).next.0
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t("todayTimesW")).font(AppFont.ui(size: 19, weight: .bold))
                Spacer()
                Text(L10n.t("tapPrayerBell")).font(AppFont.ui(size: 12.5))
                    .foregroundStyle(Theme.muted(scheme))
            }
            .padding(.horizontal, 2).padding(.top, 24).padding(.bottom, 12)
            .scrollReveal(2, key: "prayer-timesHead")
            SetCard {
                ForEach(Array(today.ordered.enumerated()), id: \.element.prayer) { index, entry in
                    if index > 0 { SetDivider() }
                    timeRow(entry.prayer, entry.time, isNext: entry.prayer == nextPrayer)
                        .scrollReveal(index + 3, key: "prayer-row-\(entry.prayer.rawValue)")
                }
            }
            if PrayerDayCache.polarFallbackToday
                && Prayer.allCases.contains(where: {
                    Prefs.calculator.times(on: Date()).times[$0] == nil
                }) {
                // Note only when the sun really does not rise/set
                // today; high latitude alone (spring/autumn) still
                // has real sunrise/sunset and must not claim the
                // polar fallback. (Times themselves come from
                // PrayerDayCache in HomeCards.swift.)
                Text(PrayerDayCache.polarNote)
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
                    .padding(.top, 8)
            }
        }
    }

    func timeRow(_ prayer: Prayer, _ time: Date, isNext: Bool) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: prayer.systemImage,
                    colors: isNext
                        ? [Theme.goldLight, SetPal.hex(0xa8, 0x7c, 0x1e)]
                        : prayerColors(prayer))
            VStack(alignment: .leading, spacing: 2) {
                Text(prayer.localizedName)
                    .font(AppFont.ui(size: 15.5, weight: .semibold)).foregroundStyle(.primary)
                if isNext {
                    Text(L10n.t("nextPrayer")).font(AppFont.ui(size: 12.5))
                        .foregroundStyle(Theme.muted(scheme))
                } else if !prayer.isPrayer {
                    Text(L10n.t("timeMark")).font(AppFont.ui(size: 12.5))
                        .foregroundStyle(Theme.muted(scheme))
                }
            }
            Spacer()
            Text(Fmt.time(time)).font(AppFont.ui(size: 15.5, weight: .semibold)).monospacedDigit()
            if prayer.isPrayer {
                Button { toggleBell(prayer) } label: {
                    Image(systemName: bellOn(prayer) ? "bell.fill" : "bell.slash")
                        .font(AppFont.ui(size: 15))
                        .foregroundStyle(bellOn(prayer) ? SetPal.gold : Theme.muted(scheme))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .accessibilityLabel("\(prayer.localizedName) — \(bellOn(prayer) ? L10n.t("alertOn") : L10n.t("alertOff"))")
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(isNext ? SetPal.gold.opacity(0.13) : Color.clear)
        .contentShape(Rectangle())
    }

    /// Distinct colour per prayer so rows don't all read as
    /// the same crescent (build 106).
    func prayerColors(_ prayer: Prayer) -> [Color] {
        switch prayer {
        case .fajr: return [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2e, 0x8a)]
        case .sunrise: return [SetPal.hex(0xf6, 0xb7, 0x3c), SetPal.hex(0xe0, 0x7f, 0x13)]
        case .dhuhr: return [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)]
        case .asr: return [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)]
        case .maghrib: return [SetPal.hex(0xc0, 0x45, 0x3a), SetPal.hex(0x8a, 0x2a, 0x20)]
        case .isha: return [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x0d, 0x14, 0x28)]
        }
    }

    // MARK: Duha / midnight / last third

    var nightMarks: some View {
        let marks = HomeData.nightMarks()
        return HStack(spacing: 10) {
            markCard(L10n.t("duha"), marks.duha, "sun.max.fill",
                     [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)], reveal: 9)
            markCard(L10n.t("midnight"), marks.midnight, "moon.fill",
                     [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2e, 0x8a)], reveal: 10)
            markCard(L10n.t("lastThird"), marks.lastThird, "sparkles",
                     [Theme.emeraldDeep, Theme.emeraldDeep], reveal: 11)
        }
        .padding(.top, 14)
    }
    func markCard(_ title: String, _ time: Date, _ symbol: String, _ colors: [Color],
                  reveal: Int = 9) -> some View {
        VStack(spacing: 5) {
            SetIcon(symbol: symbol, colors: colors)
            Text(title).font(AppFont.ui(size: 12.5, weight: .semibold))
                .lineLimit(2).minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
            Text(Fmt.time(time)).font(AppFont.ui(size: 13, weight: .bold)).monospacedDigit()
                .foregroundStyle(Theme.emeraldText(scheme))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 13)
        .background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line(scheme), lineWidth: 1))
        .scrollReveal(reveal, key: "mark-\(title)")
    }

    // MARK: City / method / calendar

    var infoCard: some View {
        let method = CalculationMethod(rawValue: methodRaw) ?? .egyptian
        return SetCard {
            HStack(spacing: 13) {
                SetIcon(symbol: "location.fill",
                        colors: [Theme.emerald2, Theme.emeraldDeep])
                VStack(alignment: .leading, spacing: 2) {
                    Text(CityNames.display(Prefs.city.name))
                        .font(AppFont.ui(size: 15.5, weight: .semibold))
                    Text("\(L10n.t("method")): \(method.localizedName)")
                        .font(AppFont.ui(size: 12.5)).foregroundStyle(Theme.muted(scheme))
                }
                Spacer()
                Button { MotionPrefs.presentSheet { showLocation = true } } label: {
                    Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                        .font(AppFont.ui(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted(scheme))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .accessibilityLabel(L10n.t("locationCity"))
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            SetDivider()
            HStack(spacing: 10) {
                Button { MotionPrefs.presentSheet { showCalendar = true } } label: {
                    Label(L10n.t("calendar"), systemImage: "calendar")
                        .font(AppFont.ui(size: 14, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(SetPal.emerald).foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                Button { MotionPrefs.presentSheet { showQibla = true } } label: {
                    Label(L10n.t("qiblaWord"), systemImage: "location.north.fill")
                        .font(AppFont.ui(size: 14, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(SetPal.gold).foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
        }
        .padding(.top, 14)
    }

    // MARK: Table (website #tblSection, inline like the website)

    struct TblPrayer: Identifiable {
        let prayer: Prayer; let time: Date; let status: String; let isNext: Bool
        var id: String { prayer.rawValue }
    }
    struct TblStat: Identifiable {
        let name: String; let done: Int; let max: Int
        var pct: Int { max > 0 ? min(100, done * 100 / max) : 0 }
        var id: String { name }
    }

    var tblPrayers: [TblPrayer] {
        let today = PrayerDayCache.times(on: Date())
        let next = PrayerDayCache.nextAndPrevious(at: Date()).next.0
        var rows = today.ordered.map { entry in
            TblPrayer(prayer: entry.prayer, time: entry.time,
                      status: entry.prayer == next ? "next"
                          : (entry.time <= Date() ? "done" : "coming"),
                      isNext: entry.prayer == next)
        }
        if !tblDebounced.isEmpty {
            rows = rows.filter { ArabicSearch.matches($0.prayer.localizedName, tblDebounced)
                || ArabicSearch.matches($0.prayer.name, tblDebounced) }
        }
        rows.sort { a, b in
            let less: Bool
            switch sortKey {
            case "name": less = a.prayer.localizedName < b.prayer.localizedName
            case "status": less = a.status < b.status
            case "bell": less = (bellOn(a.prayer) ? 1 : 0) < (bellOn(b.prayer) ? 1 : 0)
            default: less = a.time < b.time
            }
            return sortDir == 1 ? less : !less
        }
        return rows
    }

    var tblStats: [TblStat] {
        let adhkar = HomeData.adhkarProgress()
        let planPages = HomeData.wirdGoal
        var rows = [
            TblStat(name: L10n.t("dailyWird"), done: HomeData.wirdPages, max: planPages),
            TblStat(name: L10n.t("adhkarWord"), done: adhkar.done, max: adhkar.total),
            TblStat(name: L10n.t("tasbeeh"),
                    done: UserDefaults.standard.integer(forKey: "tasbeehCount"),
                    max: max(1, UserDefaults.standard.object(forKey: "tasbeehTarget") as? Int ?? 33)),
            TblStat(name: L10n.t("salawat"),
                    done: UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
                        ? UserDefaults.standard.integer(forKey: "salawatCount") : 0,
                    max: max(1, UserDefaults.standard.object(forKey: "salawatTarget") as? Int ?? 100)),
            TblStat(name: "\(L10n.t("khatma")) (\(L10n.t("pagesWord")))",
                    done: min(604, UserDefaults.standard.integer(forKey: "khatmaPagesTotal")), max: 604),
        ]
        if !tblDebounced.isEmpty {
            rows = rows.filter { ArabicSearch.matches($0.name, tblDebounced) }
        }
        rows.sort { a, b in
            let less: Bool
            switch sortKey {
            case "name": less = a.name < b.name
            case "done": less = a.done < b.done
            default: less = a.pct < b.pct
            }
            return sortDir == 1 ? less : !less
        }
        return rows
    }

    func sortButton(_ key: String, _ title: String) -> some View {
        Button {
            if sortKey == key { sortDir = -sortDir }
            else { sortKey = key; sortDir = 1 }
        } label: {
            HStack(spacing: 3) {
                Text(title).font(AppFont.ui(size: 12.5, weight: .bold))
                if sortKey == key {
                    Image(systemName: sortDir == 1 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(AppFont.ui(size: 8))
                }
            }
            .foregroundStyle(Theme.muted(scheme))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
    }

    var tableSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t("tableWord")).font(AppFont.ui(size: 19, weight: .bold))
                Spacer()
                Text(L10n.t("sortColumnsHint")).font(AppFont.ui(size: 12.5))
                    .foregroundStyle(Theme.muted(scheme))
            }
            .padding(.horizontal, 2).padding(.top, 24).padding(.bottom, 12)
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(AppFont.ui(size: 16)).foregroundStyle(Theme.muted(scheme))
                TextField("\(L10n.t("tableSearchHint"))…", text: $tblQuery)
                    .font(AppFont.ui(size: 15)).autocorrectionDisabled()
                if !tblQuery.isEmpty {
                    Button { tblQuery = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.muted(scheme))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                    .accessibilityLabel(biText("مسح البحث", "Clear search"))
                }
            }
            .padding(.horizontal, 15).padding(.vertical, 13)
            .background(Theme.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.line(scheme), lineWidth: 1))
            .task(id: tblQuery) {
                try? await Task.sleep(nanoseconds: 250_000_000)
                if !Task.isCancelled { tblDebounced = tblQuery }
            }
            HStack(spacing: 4) {
                tblPill(0, L10n.t("prayerTimes"))
                tblPill(1, L10n.t("myAchievement"))
            }
            .padding(4)
            .background(Theme.line(scheme).opacity(0.45))
            .clipShape(Capsule())
            .padding(.top, 10).padding(.bottom, 12)
            SetCard {
                if tblTab == 0 {
                    HStack(spacing: 8) {
                        sortButton("name", L10n.t("prayerCol")).frame(maxWidth: .infinity, alignment: .leading)
                        sortButton("status", L10n.t("statusCol")).frame(width: 74)
                        sortButton("bell", L10n.t("alertCol")).frame(width: 52)
                        sortButton("time", L10n.t("timeCol")).frame(width: 74, alignment: .trailing)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 11)
                    if tblPrayers.isEmpty { emptyRow }
                    ForEach(tblPrayers) { row in
                        SetDivider()
                        HStack(spacing: 8) {
                            Text(row.prayer.localizedName)
                                .font(AppFont.ui(size: 14.5, weight: .semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            statusPill(row.status).frame(width: 74)
                            Group {
                                if row.prayer.isPrayer {
                                    Button { toggleBell(row.prayer) } label: {
                                        Image(systemName: bellOn(row.prayer) ? "bell.fill" : "bell.slash")
                                            .font(AppFont.ui(size: 14))
                                            .foregroundStyle(bellOn(row.prayer) ? SetPal.gold : Theme.muted(scheme))
                                            .frame(width: 44, height: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                                    .accessibilityLabel(
                                        "\(row.prayer.localizedName) — \(bellOn(row.prayer) ? L10n.t("alertOn") : L10n.t("alertOff"))")
                                } else {
                                    Text("—").foregroundStyle(Theme.muted(scheme))
                                }
                            }
                            .frame(width: 52)
                            Text(Fmt.time(row.time))
                                .font(AppFont.ui(size: 14, weight: .semibold)).monospacedDigit()
                                .frame(width: 74, alignment: .trailing)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(row.isNext ? SetPal.gold.opacity(0.13) : Color.clear)
                    }
                } else {
                    HStack(spacing: 8) {
                        sortButton("name", L10n.t("worshipCol")).frame(maxWidth: .infinity, alignment: .leading)
                        sortButton("done", L10n.t("doneCol")).frame(width: 92)
                        sortButton("pct", L10n.t("percentCol")).frame(width: 110, alignment: .trailing)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 11)
                    if tblStats.isEmpty { emptyRow }
                    ForEach(tblStats) { row in
                        SetDivider()
                        HStack(spacing: 8) {
                            Text(row.name).font(AppFont.ui(size: 14.5, weight: .semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .lineLimit(2)
                            Text("\(L10n.num(row.done)) \(L10n.t("ofWord")) \(L10n.num(row.max))")
                                .font(AppFont.ui(size: 13)).foregroundStyle(Theme.muted(scheme))
                                .frame(width: 92)
                            HStack(spacing: 7) {
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Theme.line(scheme).opacity(0.6))
                                        Capsule().fill(SetPal.emerald2)
                                            .frame(width: geo.size.width * CGFloat(row.pct) / 100)
                                    }
                                }
                                .frame(height: 6)
                                Text(L10n.percent(row.pct))
                                    .font(AppFont.ui(size: 13, weight: .bold)).monospacedDigit()
                            }
                            .frame(width: 110)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 11)
                    }
                }
            }
        }
    }

    var emptyRow: some View {
        Text(L10n.t("noTableResults")).font(AppFont.ui(size: 14))
            .foregroundStyle(Theme.muted(scheme))
            .frame(maxWidth: .infinity).padding(.vertical, 24)
    }

    func tblPill(_ tag: Int, _ title: String) -> some View {
        Button {
            MotionPrefs.perform("motionPage", .easeInOut(duration: 0.2)) {
                tblTab = tag
                sortKey = tag == 0 ? "time" : "pct"
                sortDir = tag == 0 ? 1 : -1
            }
        } label: {
            Text(title).font(AppFont.ui(size: 14, weight: .semibold))
                .foregroundStyle(tblTab == tag ? .white : Theme.muted(scheme))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(tblTab == tag ? SetPal.emerald : Color.clear)
                .clipShape(Capsule())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
    }

    func statusPill(_ status: String) -> some View {
        let title = status == "next" ? L10n.t("nextWord")
            : status == "done" ? L10n.t("statusDone") : L10n.t("statusComing")
        let bg: Color = status == "next" ? SetPal.gold.opacity(0.22)
            : status == "done" ? SetPal.emerald2.opacity(0.16) : Theme.line(scheme).opacity(0.55)
        let fg: Color = status == "next" ? SetPal.gold
            : status == "done" ? SetPal.emerald2 : Theme.muted(scheme)
        return Text(title).font(AppFont.ui(size: 12, weight: .bold)).foregroundStyle(fg)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(bg).clipShape(Capsule())
    }

    // MARK: Alerts (honest: scheduler covers up to 12 days
    // within its request budget, renews on open)

    var alertsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SetCard {
                HStack(spacing: 13) {
                    SetIcon(symbol: "bell.fill",
                            colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)])
                    Text(L10n.t("prayerAlerts")).font(AppFont.ui(size: 15.5, weight: .semibold))
                    Spacer()
                    Toggle("", isOn: $notifOn).labelsHidden().tint(SetPal.emerald2)
                        .accessibilityLabel(L10n.t("prayerAlerts"))
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
            Text(L10n.t("notifRenewNote")).font(AppFont.ui(size: 12.5))
                .foregroundStyle(Theme.muted(scheme))
                .padding(.horizontal, 4)
        }
        .padding(.top, 16)
        .onChange(of: notifOn) { _, on in
            if suppressNotifToast { suppressNotifToast = false; return }
            guard on else {
                NotificationScheduler.rescheduleAll()
                toastCenterOpt?.show(L10n.t("notifOff"), icon: "bell.fill")
                return
            }
            // Never claim "on" before iOS grants permission: a
            // denied toggle flips back with an honest message.
            // Switching off while the request is in flight wins:
            // no late "on" toast or schedule after it.
            let epoch = NotificationScheduler.epoch
            NotifPermission.request { granted in
                guard epoch == NotificationScheduler.epoch, notifOn
                else { return }
                if granted {
                    NotificationScheduler.rescheduleAll()
                    toastCenterOpt?.show(L10n.t("notifOn"), icon: "bell.fill")
                } else {
                    suppressNotifToast = true
                    notifOn = false
                    toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                icon: "bell.slash.fill")
                }
            }
        }
    }
}


/// Central notification scheduler: one place owns every pending
/// request inside a 63 budget (iOS cap 64, one slot spare), prayers
/// first: salawat reserves 1, reminder-10 reserves 15 (3 days),
/// Ramadan reserves 6 in-window, and prayers take the rest —
/// min(12, remaining/5) days. Turning a toggle off cancels its
/// requests; denied permission turns the toggles back off instead
/// of lying "enabled". `rescheduleAll(requestIfNeeded: false)` is
/// the BG-refresh entry point (com.dx.sakina.notifRenew): it never
/// prompts and no-ops when nothing is enabled.
enum NotificationScheduler {
    static let prefixes = ["prayer-", "prayer10-", "ramadan-", "salawat-"]
    /// Generation guard (build 95 audit #5): reset/restore bump
    /// the epoch, so a schedule already in flight (settings ->
    /// pending -> add) can never re-add alerts after the reset
    /// removed them, and a stale turnAllOff cannot flip restored
    /// toggles back off. Focus/preview starts capture it too.
    private static var epochValue = 0
    private static let epochLock = NSLock()
    static var epoch: Int {
        epochLock.lock(); defer { epochLock.unlock() }
        return epochValue
    }
    @discardableResult
    static func invalidatePendingWork() -> Int {
        epochLock.lock(); epochValue += 1; let value = epochValue
        epochLock.unlock()
        cancelAll()
        return value
    }
    /// `requestIfNeeded` defaults FALSE (build 95 audit #4):
    /// rescheduling is called from muezzin/city/backup-restore
    /// changes, where a permission prompt is in the wrong place
    /// (restored toggles + undecided permission prompted there).
    /// Only explicit enable actions request permission, through
    /// NotifPermission, before calling this.
    static func rescheduleAll(requestIfNeeded: Bool = false) {
        let capturedEpoch = epoch
        let defaults = UserDefaults.standard
        let anyOn = ["notifOn", "salawatOn", "ramadanAlerts"]
            .contains { defaults.bool(forKey: $0) }
        if !anyOn {
            // Nothing enabled: clear stale requests, and NEVER pop
            // a permission prompt for a bell/city/muezzin change
            // (permission was being requested from wrong places).
            cancelAll()
            return
        }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard capturedEpoch == Self.epoch else { return }
            switch settings.authorizationStatus {
            case .notDetermined:
                guard requestIfNeeded else { return }
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    guard capturedEpoch == Self.epoch else { return }
                    if granted { schedule(epoch: capturedEpoch) }
                    else { turnAllOff(epoch: capturedEpoch); cancelAll() }
                }
            case .denied:
                turnAllOff(epoch: capturedEpoch)
                cancelAll()
            default:
                schedule(epoch: capturedEpoch)
            }
        }
    }
    static func turnAllOff(epoch: Int) {
        DispatchQueue.main.async {
            guard epoch == Self.epoch else { return }
            // reminder10 is a subordinate preference, not an
            // enabled alert: keep it, so re-granting permission
            // later does not silently lose the user's choice
            // (and turning it on never enables notifOn by itself).
            for key in ["notifOn", "ramadanAlerts", "salawatOn"] {
                UserDefaults.standard.set(false, forKey: key)
            }
        }
    }
    static func cancelAll() {
        let capturedEpoch = epoch
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { pending in
            // A cancel queued before a reset/restore must not
            // remove the NEW schedule added after it.
            guard capturedEpoch == Self.epoch else { return }
            center.removePendingNotificationRequests(withIdentifiers:
                pending.map(\.identifier).filter { id in prefixes.contains { id.hasPrefix($0) } })
        }
    }
    private static func schedule(epoch: Int) {
        let center = UNUserNotificationCenter.current()
        let defaults = UserDefaults.standard
        center.getPendingNotificationRequests { pending in
            guard epoch == Self.epoch else { return }
            center.removePendingNotificationRequests(withIdentifiers:
                pending.map(\.identifier).filter { id in prefixes.contains { id.hasPrefix($0) } })
            let calc = Prefs.calculator
            // Days are counted in the selected city's zone, so a city
            // ahead of/behind the device never skips or repeats a day.
            var cityCal = Calendar(identifier: .gregorian)
            cityCal.timeZone = calc.timeZone
            // Budget 63, prayers first (build 92 hook).
            let salawatOn = defaults.bool(forKey: "salawatOn")
            let prayersOn = defaults.bool(forKey: "notifOn")
            let reminderOn = prayersOn
                && (defaults.object(forKey: "reminder10") as? Bool ?? true)
            let ramadanOn = defaults.bool(forKey: "ramadanAlerts")
                && (RamadanInfo.inRamadan || RamadanInfo.daysLeft <= 14)
            // Exact Ramadan reserve: only days actually inside
            // Ramadan in the next 3 city-days get iftar+suhoor;
            // reserving 6 before Ramadan starved prayer days.
            var ramadanReserve = 0
            if ramadanOn {
                for offset in 0..<3 {
                    if let day = cityCal.date(byAdding: .day, value: offset, to: Date()),
                       RamadanInfo.hijri.component(.month, from: day) == 9 {
                        ramadanReserve += 2
                    }
                }
            }
            // Focus (2 requests) and the adhan preview (1) live
            // outside our prefixes and can start AFTER a full
            // schedule exists: starting focus then reached 65
            // pending and iOS silently dropped the farthest
            // alert (build 95 audit #10). Always reserve those 3,
            // so scheduler (<=60) + focus (2) + preview (1) <= 63,
            // inside the iOS 64 cap with a slot to spare.
            let reserve = (salawatOn ? 1 : 0) + (reminderOn ? 15 : 0)
                + ramadanReserve + 3
            let prayerDays = prayersOn ? min(12, max(0, 63 - reserve) / 5) : 0
            let prayerCap = prayerDays * 5
            var budget = 63
            @discardableResult
            func add(_ id: String, _ body: String, _ fire: Date, repeats: Bool = false,
                     userInfo: [String: Any] = [:]) -> Bool {
                // Big2 epoch guard before EACH add: the getPending
                // completion check alone left a window where a
                // reset/restore bumped the epoch mid-loop (while
                // prayer times were being computed) and the stale
                // schedule kept adding alerts after the reset.
                guard epoch == Self.epoch else { return false }
                guard budget > 0 else { return false }
                let content = UNMutableNotificationContent()
                content.title = L10n.lang == "ar" ? "سكينة" : "Sakina"
                content.body = body
                // Honest sound contract (#7): iOS cannot stream a full
                // adhan as a scheduled notification sound (only the
                // system sound or a bundled <=30s clip; no fake tone is
                // bundled). The alert uses the system sound, and
                // tapping it plays the chosen muezzin in-app via
                // AdhanNotificationDelegate (userInfo kind/prayer/muezzin).
                content.sound = .default
                var info = userInfo
                info["schedEpoch"] = epoch
                content.userInfo = info
                let trigger: UNNotificationTrigger
                if repeats {
                    var comps = DateComponents(); comps.minute = 0
                    trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                } else {
                    guard fire > Date() else { return false }
                    // Include seconds: minute-only fired up to 59s early.
                    // Components in the city's zone with the zone set,
                    // so the trigger fires at the city's wall time
                    // even when the phone is in another zone (#12).
                    var comps = cityCal.dateComponents(
                        [.year, .month, .day, .hour, .minute, .second], from: fire)
                    comps.timeZone = calc.timeZone
                    trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                }
                guard epoch == Self.epoch else { return false }
                // Build 98 (BIG4): completion check on every
                // in-flight add — if reset/restore moved the
                // epoch while the system was registering this
                // request, remove it again instead of letting
                // it revive after the sweep.
                center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { _ in
                    // Epoch moved: remove ONLY if the pending
                    // request is still this epoch's — a newer
                    // schedule reuses the same identifier and
                    // must survive (build 99).
                    if epoch != Self.epoch {
                        center.getPendingNotificationRequests { pending in
                            let mine = pending.first {
                                $0.identifier == id
                                    && ($0.content.userInfo["schedEpoch"]
                                        as? Int) == epoch
                            }
                            if mine != nil {
                                center.removePendingNotificationRequests(
                                    withIdentifiers: [id])
                            }
                        }
                    }
                }
                budget -= 1
                return true
            }
            func bellOn(_ prayer: Prayer) -> Bool {
                defaults.object(forKey: "bell-\(prayer.rawValue)") as? Bool ?? true
            }
            if salawatOn {
                add("salawat-hourly", "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
                    Date(), repeats: true)
            }
            if prayersOn {
                var count = 0
                for offset in 0..<prayerDays where count < prayerCap {
                    guard let day = cityCal.date(byAdding: .day, value: offset, to: Date()) else { continue }
                    for entry in PrayerDayCache.times(calc: calc, on: day).ordered
                    where entry.prayer.isPrayer && bellOn(entry.prayer) && count < prayerCap {
                        let muezzinID = AdhanCatalog.resolvedID(forPrayer: entry.prayer.rawValue)
                        let muezzin = AdhanCatalog.byID(muezzinID)
                        let body = L10n.lang == "ar"
                            ? "حان وقت صلاة \(entry.prayer.localizedName) — اضغط لتشغيل الأذان داخل التطبيق بصوت «\(muezzin.short)»"
                            : "\(L10n.t("prayerNow")) \(entry.prayer.localizedName) — \(muezzin.shortName)"
                        if add("prayer-\(offset)-\(entry.prayer.rawValue)",
                               body, entry.time,
                               userInfo: ["kind": "prayer",
                                          "prayer": entry.prayer.rawValue,
                                          "muezzin": muezzin.id,
                                          "fireAt": entry.time.timeIntervalSince1970]) {
                            count += 1
                        }
                    }
                }
            }
            // reminder10 defaults ON in Settings UI; read it the same
            // way here (bool(forKey:) read unset as false = UI/scheduler
            // disagreement), and only as part of prayer alerts.
            if reminderOn {
                var count = 0
                for offset in 0..<3 where count < 15 {
                    guard let day = cityCal.date(byAdding: .day, value: offset, to: Date()) else { continue }
                    for entry in PrayerDayCache.times(calc: calc, on: day).ordered
                    where entry.prayer.isPrayer && bellOn(entry.prayer) && count < 15 {
                        if add("prayer10-\(offset)-\(entry.prayer.rawValue)",
                               "\(L10n.t("prayerSoon")) \(entry.prayer.localizedName)",
                               entry.time.addingTimeInterval(-600),
                               userInfo: ["kind": "reminder",
                                          "prayer": entry.prayer.rawValue]) {
                            count += 1
                        }
                    }
                }
            }
            if ramadanOn {
                var count = 0
                for offset in 0..<3 where count < 6 {
                    guard let day = cityCal.date(byAdding: .day, value: offset, to: Date()),
                          RamadanInfo.hijri.component(.month, from: day) == 9 else { continue }
                    let times = PrayerDayCache.times(calc: calc, on: day)
                    if add("ramadan-iftar-\(offset)", "\(L10n.t("iftarTime")) 🌙", times.time(for: .maghrib)) { count += 1 }
                    if add("ramadan-suhoor-\(offset)", "\(L10n.t("suhoorWord")): \(L10n.t("suhoorSoon"))",
                           times.time(for: .fajr).addingTimeInterval(-1200)) { count += 1 }
                }
            }
        }
    }
}

enum NotificationHelper {
    static func requestAndSchedule() { NotificationScheduler.rescheduleAll() }
    static func setReminder10(_ on: Bool) { NotificationScheduler.rescheduleAll() }
}

/// Permission check for alert toggles: completion(true) only when
/// iOS actually allows alerts (requesting first when undecided),
/// so no toggle ever shows enabled while permission is denied.
enum NotifPermission {
    static func request(_ completion: @escaping (Bool) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                // Build 98 (MED5): authorized but banners/sound
                // disabled in iOS Settings = nothing arrives.
                let styleOff = settings.alertSetting == .disabled
                    || settings.alertStyle == .none
                    || settings.soundSetting == .disabled
                DispatchQueue.main.async { completion(!styleOff) }
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    DispatchQueue.main.async { completion(granted) }
                }
            default:
                DispatchQueue.main.async { completion(false) }
            }
        }
    }
}

/// Compass heading, filtered (build 92, BIG7): raw CLHeading updates
/// arrived unfiltered at display rate and redrew the whole dial;
/// now a circular low-pass with a minimum delta and a ~20/s publish
/// cap feeds one smoothed value that dial and needle share, so the
/// needle no longer lags the ticks. Also owns device location for
/// the qibla origin (SMALL-app11) and honest accuracy/true-north
/// state instead of presenting magnetic heading as exact.
final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    /// True only after a real heading sample this session: the
    /// dial must not present heading 0 as a live compass before
    /// permission/sensor data arrives.
    @Published var hasHeading = false
    @Published var denied = false
    var headingAvailable: Bool { CLLocationManager.headingAvailable() }
    @Published var coordinate: CLLocationCoordinate2D? = nil
    /// ± degrees, nil when the system reports no accuracy.
    @Published var accuracy: Double? = nil
    /// True when heading is referenced to true north; false means
    /// magnetic north (declination not applied by the system).
    @Published var isTrueNorth = false
    /// Magnetic declination in degrees when both headings exist.
    @Published var declination: Double? = nil
    private let manager = CLLocationManager()
    private var lastPublish = Date.distantPast

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 50
        manager.headingFilter = 0.5
    }
    func start() {
        denied = manager.authorizationStatus == .denied
            || manager.authorizationStatus == .restricted
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
        if manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }
    func stop() {
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
        // Next open starts honest: no stale heading/coordinate
        // presented as live (travel between opens included).
        hasHeading = false
        coordinate = nil
        accuracy = nil
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let useTrue = newHeading.trueHeading >= 0
        let raw = useTrue ? newHeading.trueHeading : newHeading.magneticHeading
        guard raw >= 0 else { return }
        // Throttle BEFORE publishing anything: accuracy/declination
        // used to republish on every raw sensor tick and redraw the
        // whole qibla sheet despite the heading filter.
        let now = Date()
        guard now.timeIntervalSince(lastPublish) >= 0.05 else { return }
        if isTrueNorth != useTrue { isTrueNorth = useTrue }
        let acc: Double? = newHeading.headingAccuracy >= 0 ? newHeading.headingAccuracy : nil
        if accuracy != acc { accuracy = acc }
        if useTrue {
            var d = newHeading.trueHeading - newHeading.magneticHeading
            if d > 180 { d -= 360 }
            if d < -180 { d += 360 }
            if declination == nil || abs((declination ?? 0) - d) >= 0.1 { declination = d }
        } else if declination != nil {
            declination = nil
        }
        if !hasHeading {
            heading = raw
            hasHeading = true
            lastPublish = now
            return
        }
        var delta = raw - heading
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        guard abs(delta) >= 0.4 else { return }
        var smoothed = heading + delta * 0.35
        if smoothed < 0 { smoothed += 360 }
        if smoothed >= 360 { smoothed -= 360 }
        heading = smoothed
        lastPublish = now
    }
    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        if let location = locations.last,
           location.horizontalAccuracy >= 0,
           location.horizontalAccuracy < 5000,
           abs(location.timestamp.timeIntervalSinceNow) < 120 {
            // Fresh fixes only: a cached pre-travel coordinate
            // must not become the qibla origin.
            coordinate = location.coordinate
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        denied = manager.authorizationStatus == .denied
            || manager.authorizationStatus == .restricted
        if denied { coordinate = nil }
        if manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
            if CLLocationManager.headingAvailable() {
                manager.startUpdatingHeading()
            }
        }
    }
}

/// Qibla origin: device location when authorized, selected city
/// otherwise — and the label says which (SMALL-app11).
struct QiblaOrigin {
    let latitude: Double
    let longitude: Double
    let isDevice: Bool
    var bearing: Double {
        let lat1 = latitude * .pi / 180, lat2 = 21.4225 * .pi / 180
        let dLon = (39.8262 - longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        var deg = atan2(y, x) * 180 / .pi
        if deg < 0 { deg += 360 }
        return deg
    }
    var distanceKm: Double {
        let r = 6371.0
        let lat1 = latitude * .pi / 180, lat2 = 21.4225 * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (39.8262 - longitude) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * r * asin(min(1, sqrt(a)))
    }
    static func current(device: CLLocationCoordinate2D?) -> QiblaOrigin {
        if let device {
            return QiblaOrigin(latitude: device.latitude,
                               longitude: device.longitude, isDevice: true)
        }
        return QiblaOrigin(latitude: Prefs.city.latitude,
                           longitude: Prefs.city.longitude, isDevice: false)
    }
    var label: String {
        isDevice
            ? biText("من موقعك الحالي", "From your current location")
            : "\(L10n.t("qiblaFrom")) \(CityNames.display(Prefs.city.name))"
    }
}

/// Honest compass note: accuracy, true vs magnetic north, declination.
func compassAccuracyNote(_ compass: HeadingManager) -> String {
    if !compass.headingAvailable {
        return biText("الجهاز ده مفيهوش حساس بوصلة — الاتجاه المعروض من مدينتك بس",
                      "This device has no compass sensor — showing the bearing from your city only")
    }
    if compass.denied { return L10n.t("compassNeedLocation") }
    if !compass.hasHeading {
        return biText("في انتظار البوصلة الحية…",
                      "Waiting for the live compass…")
    }
    var parts: [String] = []
    parts.append(compass.isTrueNorth
        ? biText("الشمال الحقيقي", "True north")
        : biText("الشمال المغناطيسي (الانحراف غير مطبّق)", "Magnetic north (declination not applied)"))
    if let accuracy = compass.accuracy {
        parts.append("\(biText("الدقة", "Accuracy")) ±\(L10n.num(Int(accuracy.rounded())))°")
    } else {
        parts.append(biText("الدقة غير متاحة — عايِر البوصلة", "Accuracy unavailable — calibrate the compass"))
    }
    if let declination = compass.declination {
        parts.append("\(biText("الانحراف المغناطيسي", "Declination")) \(L10n.num(Int(declination.rounded())))°")
    }
    return parts.joined(separator: " • ")
}

/// Static-dial qibla compass (BIG7): the 36 ticks + cardinal labels
/// are rasterised once (drawingGroup) and rotated as ONE layer;
/// only the needle layer rotates separately, from the same smoothed
/// heading with no extra animation, so needle and dial never drift
/// apart. Material/shadow stay outside the rotating layers.
struct StaticQiblaCompass: View {
    let bearing: Double
    let heading: Double
    let distanceKm: Double
    /// False until a real heading sample arrives: no aligned
    /// claim, needle dimmed, dial unrotated.
    var live: Bool = true
    @Environment(\.colorScheme) private var scheme
    var aligned: Bool {
        guard live else { return false }
        var d = abs((bearing - heading).truncatingRemainder(dividingBy: 360))
        if d > 180 { d = 360 - d }
        return d < 5
    }
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(.ultraThinMaterial).frame(width: 250, height: 250)
                Circle().stroke(LinearGradient(colors: [Theme.goldLight, Theme.emerald],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 2.5).frame(width: 250, height: 250)
                dialLayer
                    .rotationEffect(.degrees(live ? -heading : 0))
                needleLayer
                    .opacity(live ? 1 : 0.45)
                    .rotationEffect(.degrees(live ? bearing - heading : bearing))
                Circle().fill(Theme.emerald).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
            }
            .frame(width: 260, height: 260)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                "\(L10n.t("qiblaWord")) \(L10n.num(Int(bearing.rounded())))° \(L10n.t("fromNorth"))"
                + (aligned ? " — \(biText("أنت باتجاه القبلة", "You are facing the qibla"))" : ""))
            HStack(spacing: 10) {
                Label("\(L10n.num(Int(bearing.rounded())))°", systemImage: "location.north.fill")
                Label("\(L10n.num(Int(distanceKm.rounded()))) \(L10n.t("km"))",
                      systemImage: "ruler.fill")
                if aligned {
                    Label(L10n.t("qiblaWord"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.emeraldText(scheme))
                }
            }
            .font(.subheadline.bold())
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.ultraThinMaterial).clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.gold.opacity(0.45), lineWidth: 1))
        }
    }

    private var dialLayer: some View {
        ZStack {
            ForEach(0..<36, id: \.self) { i in
                Capsule().fill(Theme.gold.opacity(i % 9 == 0 ? 0.9 : 0.35))
                    .frame(width: 2, height: i % 9 == 0 ? 14 : 8)
                    .offset(y: -112)
                    .rotationEffect(.degrees(Double(i) * 10))
            }
            ForEach(Array([L10n.t("northWord"), L10n.t("eastWord"),
                           L10n.t("southWord"), L10n.t("westWord")].enumerated()),
                    id: \.offset) { idx, name in
                Text(name).font(.caption.bold())
                    .foregroundStyle(idx == 0 ? Theme.goldText(scheme) : .secondary)
                    .offset(y: -92)
                    .rotationEffect(.degrees(Double(idx) * 90))
            }
        }
        .frame(width: 260, height: 260)
        .drawingGroup()
    }

    private var needleLayer: some View {
        ZStack {
            Image(systemName: "location.north.fill")
                .font(AppFont.ui(size: 84))
                .foregroundStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                startPoint: .top, endPoint: .bottom))
                .shadow(color: Theme.gold.opacity(aligned ? 0.9 : 0.35),
                        radius: aligned ? 16 : 6)
            VStack(spacing: 2) {
                Image(systemName: "building.columns.fill").foregroundStyle(Theme.goldText(scheme))
                Text(L10n.t("kaabaWord")).font(.caption2.bold())
            }
            .offset(y: -58)
        }
        .frame(width: 260, height: 260)
    }
}

struct QiblaSheet: View {
    @Environment(\.colorScheme) private var scheme
    @StateObject private var compass = HeadingManager()
    @Environment(\.dismiss) private var dismiss
    var origin: QiblaOrigin { QiblaOrigin.current(device: compass.coordinate) }
    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text(origin.label).font(.headline)
                StaticQiblaCompass(bearing: origin.bearing, heading: compass.heading,
                                   distanceKm: origin.distanceKm,
                                   live: compass.hasHeading)
                Text("\(L10n.num(Int(origin.bearing.rounded())))° \(L10n.t("fromNorth"))")
                    .font(.title3.bold())
                Text("\(L10n.t("kaabaDistance")): \(L10n.num(Int(origin.distanceKm.rounded()))) \(L10n.t("km"))")
                    .font(.headline).foregroundStyle(Theme.emeraldText(scheme))
                Text(compassAccuracyNote(compass))
                    .font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(L10n.t("calibrate"))
                    .font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .navigationTitle(L10n.t("qiblaWord"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }.buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15)) } }
            .onAppear { compass.start() }
            .onDisappear { compass.stop() }
        }
    }
}

/// Sun arc design 1 (approved preview «الشكل الأول»): emerald sky gradient,
/// glowing sun on a gold arc, prayer name + time under each point aligned
/// to it, next prayer gold, crescent + stars at night. Real times/position.
struct SunArcCard: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ActiveTicker(interval: 60) { contextDate in
            let today = PrayerDayCache.times(on: contextDate)
            let prayers = today.ordered.filter { $0.prayer.isPrayer }
            let next = PrayerDayCache.nextAndPrevious(at: contextDate).next.0
            let start = prayers.first?.time ?? contextDate
            let end = prayers.last?.time ?? contextDate
            let night = contextDate < start || contextDate > end
            GeometryReader { geo in
                let w = geo.size.width, h: CGFloat = 168
                let span = max(1, end.timeIntervalSince(start))
                ZStack {
                    LinearGradient(
                        colors: night
                            ? [Theme.hex(0x0d, 0x14, 0x28), Theme.hex(0x1b, 0x24, 0x40)]
                            : [Theme.emeraldDeep, Theme.emerald2],
                        startPoint: .top, endPoint: .bottom)
                    if night {
                        ForEach(Array(starPoints(w: w).enumerated()), id: \.offset) { _, pt in
                            Circle().fill(.white.opacity(0.8))
                                .frame(width: 2.5, height: 2.5).position(pt)
                        }
                    }
                    Path { path in
                        path.move(to: CGPoint(x: 22, y: 104))
                        path.addQuadCurve(to: CGPoint(x: w - 22, y: 104),
                                          control: CGPoint(x: w / 2, y: -46))
                    }
                    .stroke(Theme.goldLight.opacity(0.9),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 5]))
                    ForEach(prayers, id: \.prayer) { item in
                        let tt = min(1, max(0, item.time.timeIntervalSince(start) / span))
                        let pt = arcPoint(t: tt, w: w)
                        Circle()
                            .fill(item.prayer == next ? Theme.goldLight : .white)
                            .overlay(Circle().stroke(Theme.gold, lineWidth: 1.5))
                            .frame(width: item.prayer == next ? 13 : 8,
                                   height: item.prayer == next ? 13 : 8)
                            .position(pt)
                        VStack(spacing: 1) {
                            Text(item.prayer.localizedName)
                                .font(AppFont.ui(size: 11.5, weight: item.prayer == next ? .bold : .semibold))
                                .foregroundStyle(item.prayer == next ? Theme.goldLight : .white)
                            Text(Fmt.time(item.time))
                                .font(AppFont.ui(size: 10.5).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .fixedSize()
                        .position(x: min(max(pt.x, 34), w - 34), y: 132)
                    }
                    let nowT = min(1, max(0, contextDate.timeIntervalSince(start) / span))
                    if night {
                        Image(systemName: "moon.fill")
                            .font(AppFont.ui(size: 26))
                            .foregroundStyle(Theme.goldLight)
                            .shadow(color: Theme.gold.opacity(0.8), radius: 9)
                            .position(x: w / 2, y: 42)
                    } else {
                        Circle().fill(
                            RadialGradient(colors: [.white, Theme.goldLight, Theme.gold],
                                           center: .center, startRadius: 2, endRadius: 14))
                            .frame(width: 26, height: 26)
                            .shadow(color: Theme.goldLight.opacity(0.95), radius: 12)
                            .position(arcPoint(t: nowT, w: w))
                    }
                }
                .frame(width: w, height: h)
            }
            .frame(height: 168)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(Theme.gold.opacity(0.45), lineWidth: 1))
        }
    }
    private func arcPoint(t: Double, w: CGFloat) -> CGPoint {
        let x0: CGFloat = 22, y0: CGFloat = 104
        let cx: CGFloat = w / 2, cy: CGFloat = -46
        let x1: CGFloat = w - 22, y1: CGFloat = 104
        let u = CGFloat(1 - t), tt = CGFloat(t)
        return CGPoint(x: u * u * x0 + 2 * u * tt * cx + tt * tt * x1,
                       y: u * u * y0 + 2 * u * tt * cy + tt * tt * y1)
    }
    private func starPoints(w: CGFloat) -> [CGPoint] {
        [(0.12, 24), (0.28, 14), (0.44, 30), (0.62, 16), (0.78, 28), (0.9, 18),
         (0.2, 52), (0.7, 54), (0.36, 58), (0.86, 60)].map {
            CGPoint(x: w * $0.0, y: CGFloat($0.1))
        }
    }
}
