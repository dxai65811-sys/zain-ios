import SwiftUI
import UniformTypeIdentifiers
import UIKit

/// Home exactly as the trial website, both interfaces:
/// «المميز» (design1): greeting + Gregorian—Hijri date, calendar button +
/// city pill, search pill, emerald hero (next prayer, gold remain pill,
/// progress bar, six-times strip, duha/midnight/last-third), «بطاقات اليوم»
/// carousel inside the prayer block, adhkar/qibla/mosques grid, navy Hijri
/// white-days card, Ramadan card with days box, quick access, salawat wide
/// card, wird + continue grid, ayah of the day, moment dhikr, today's
/// progress, customize, closing line.
/// «البسيط» (designModern): الرئيسية + طمأنينة في كل لحظة, calendar/search
/// round buttons, search pill, اليوم/المواقيت/الأذكار tabs (navigate),
/// emerald prayer card with triple gold crescent, bell + all-times buttons
/// below it, soft circles, carousel, Ramadan, continue/evening/ayah rows,
/// «يومك ببساطة» three steps, salawat row, reorder row.
/// Reorder drives the real layout in both interfaces (website blocks).
struct HomeView: View {
    @Binding var tab: Int
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageIsActive) private var pageIsActive
    @Environment(\.pageActivation) private var pageActivation
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("homeOrder") private var orderRaw = "next,grid,white,ramadan,quick,salawat,wird,verse,moment,progress"
    @AppStorage("homeOrderSimple") private var simpleOrderRaw = "m-prayer,m-circles,m-rows,m-steps,m-salawat"
    @AppStorage("salawatOn") private var salawatOn = false
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var showCalendar = false
    @State private var showSearch = false
    @State private var showRamadan = false
    @State private var showQibla = false
    @State private var showFeatures = false
    @State private var showLearn = false
    @State private var showMosques = false
    @State private var arranging = false
    @State private var showArrange = false
    @State private var arrangeSimple = false
    @State private var dhikrIndex = HomeData.dhikrDayIndex
    @State private var verseImageCache: [String: UIImage] = [:]
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var refresh = 0
    @State private var draggingCard: String?
    @State private var bellTick = 0

    var distinctive: Bool { interface == "distinctive" }
    var dark: Bool { scheme == .dark }

    static let knownCards = ["next", "grid", "white", "ramadan", "quick",
                             "salawat", "wird", "verse", "moment", "progress"]
    static let knownSimple = ["m-prayer", "m-circles", "m-rows", "m-steps", "m-salawat"]

    /// Sanitised + completed against stored values from older versions.
    func sanitised(_ raw: String, _ known: [String]) -> [String] {
        var seen = Set<String>()
        let cleaned = raw.split(separator: ",").map(String.init)
            .filter { known.contains($0) && seen.insert($0).inserted }
        return cleaned + known.filter { !seen.contains($0) }
    }
    var order: [String] { sanitised(orderRaw, Self.knownCards) }
    var simpleOrder: [String] { sanitised(simpleOrderRaw, Self.knownSimple) }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    BarScrollReporter(tab: 0).id("pageTop")
                    if distinctive { distinctiveHome } else { simpleHome }
                }
                .padding(.horizontal, 16).padding(.bottom, 124) // clear of the floating bar
                .scrollReporter17(tab: 0, page: 0)
            }
            .onReceive(NotificationCenter.default.publisher(for: .scrollToTop)) { note in
                guard (note.userInfo?["tab"] as? Int) == 0 else { return }
                if MotionPrefs.scroll {
                    withAnimation(.easeInOut(duration: 0.45)) { proxy.scrollTo("pageTop", anchor: .top) }
                } else { proxy.scrollTo("pageTop", anchor: .top) }
            }
            }
            .coordinateSpace(name: "homeScroll")
            .coordinateSpace(name: "barScroll0")
            .barScrollTracking(tab: 0)
            .scrollProgressTracking(page: 0)
            .overlay(alignment: .top) { ScrollProgressOverlay(page: 0) }
            // Build 106: no floating «+» quick menu — it covered
            // home content; calendar/search/qibla/sections are
            // reachable from the header, circles and search pill.
            // Theme.bg's flag is the modern ground: البسيط #F8F7F3/#0A100D,
            // المميز cream #FAF6EC / #071A13 — exactly the website.
            .background(Theme.bg(scheme, distinctive: !distinctive))
            .navigationBarHidden(true)
            .sheet(isPresented: $showCalendar) { CalendarSheet().presentedSheetContent() }
            .sheet(isPresented: $showSearch) { QuickSearchSheet(tab: $tab).presentedSheetContent() }
            .sheet(isPresented: $showRamadan) { RamadanView().presentedSheetContent() }
            .sheet(isPresented: $showQibla) { QiblaSheet().presentedSheetContent() }
            .sheet(isPresented: $showFeatures) { FeaturesSheet(tab: $tab).presentedSheetContent() }
            .sheet(isPresented: $showArrange, onDismiss: { arranging = false }) { arrangeSheet(simple: arrangeSimple).presentedSheetContent() }
            .sheet(isPresented: $showLearn) { LearnPrayerSheet().presentedSheetContent() }
            .sheet(isPresented: $showMosques) { MosquesSheet().presentedSheetContent() }
            .sheet(isPresented: $showShare) { ShareSheet(items: shareItems).presentedSheetContent() }
            // Motions pause under any sheet (carousel/icons).
            .environment(\.pageIsActive,
                         pageIsActive && !(showCalendar || showSearch || showRamadan || showQibla
                           || showFeatures || showLearn || showMosques
                           || showArrange || showShare))
            // No pageMotionTransaction here: it would kill
            // press/icon/carousel motion when only the page
            // switch is off (see SettingsView note).
        }
    }

    // MARK: - Shared website pieces

    var ink: Color { Theme.ink(scheme) }
    var muted: Color { Theme.muted(scheme) }

    func cardStyle(_ radius: CGFloat = 22) -> some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(Theme.card(scheme))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line(scheme), lineWidth: 1))
    }

    /// .icon-btn — card square, radius 14.
    func iconButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(AppFont.ui(size: 17, weight: .regular))
                .foregroundStyle(dark ? Theme.emeraldText(.dark) : Theme.emerald2)
                .frame(width: 44, height: 44)
                .background(Theme.card(scheme))
                .clipShape(Circle())
                .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .accessibilityLabel(label)
    }

    /// .search-pill — ابحث في المصحف أو الأذكار…
    var searchPill: some View {
        Button { present { showSearch = true } } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(dark ? Theme.emeraldText(.dark) : Theme.emerald2)
                Text(L10n.t("searchPill")).font(.subheadline).foregroundStyle(muted)
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .background(Theme.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    /// .ic-wrap — line symbol in a soft circle.
    func softIcon(_ symbol: String, size: CGFloat = 44, green: Bool = false) -> some View {
        Circle()
            .fill(green
                  ? AnyShapeStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                  : AnyShapeStyle(Theme.soft(scheme)))
            .frame(width: size, height: size)
            .overlay(Image(systemName: symbol)
                .font(AppFont.ui(size: size * 0.45, weight: .regular))
                .foregroundStyle(green ? .white
                                 : (dark ? Theme.emeraldText(.dark) : Theme.emerald2)))
    }

    func remainText(_ seconds: TimeInterval) -> String {
        let mins = max(0, Int(seconds / 60))
        if mins >= 60 {
            return "\(L10n.t("remainingWord")) \(L10n.num(mins / 60)) \(L10n.t("hourShort")) \(L10n.num(mins % 60)) \(L10n.t("minuteShort"))"
        }
        return "\(L10n.t("remainingWord")) \(L10n.num(mins)) \(L10n.t("minuteShort"))"
    }

    func bellOn(_ prayer: Prayer) -> Bool {
        _ = bellTick
        return UserDefaults.standard.object(forKey: "bell-\(prayer.rawValue)") as? Bool ?? true
    }
    func toggleBell(_ prayer: Prayer) {
        let nowOn = !bellOn(prayer)
        UserDefaults.standard.set(nowOn, forKey: "bell-\(prayer.rawValue)")
        bellTick += 1
        // Turning ON reschedules only after permission grants
        // (a denied reschedule could turn other alerts off);
        // turning OFF reschedules immediately.
        if !nowOn { NotificationScheduler.rescheduleAll() }
        let undo = {
            UserDefaults.standard.set(!nowOn, forKey: "bell-\(prayer.rawValue)")
            bellTick += 1
            NotificationScheduler.rescheduleAll()
        }
        // Never claim "on" before the main toggle + iOS
        // permission are both real (build 95 audit #4).
        if nowOn && !UserDefaults.standard.bool(forKey: "notifOn") {
            toastCenterOpt?.show(biText("اتحفظ اختيار الصلاة — فعّل «تنبيهات الصلاة» عشان التنبيه يوصلك",
                               "Saved — enable Prayer alerts for this to notify you"),
                        icon: "bell.slash.fill", undo: undo)
        } else if nowOn {
            NotifPermission.request { granted in
                if granted {
                    NotificationScheduler.rescheduleAll()
                    toastCenterOpt?.show(L10n.t("alertOn"), icon: "bell.fill", undo: undo)
                } else {
                    toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                icon: "bell.slash.fill", undo: undo)
                }
            }
        } else {
            toastCenterOpt?.show(L10n.t("alertOff"), icon: "bell.fill", undo: undo)
        }
    }
    /// Salawat reminder toggle (both home interfaces): the
    /// enabled state/message only land after permission grants;
    /// denied flips back with the honest blocked message.
    func toggleSalawat() {
        if salawatOn {
            salawatOn = false
            SalawatReminder.setEnabled(false)
            toastCenterOpt?.show(L10n.t("alertOff"), icon: "heart.fill")
            return
        }
        NotifPermission.request { granted in
            if granted {
                salawatOn = true
                SalawatReminder.setEnabled(true)
                toastCenterOpt?.show(L10n.t("reminderOn"), icon: "heart.fill")
            } else {
                toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                   "Notifications are blocked in iOS Settings — enable them there first"),
                            icon: "bell.slash.fill")
            }
        }
    }

    /// Present a sheet with the website .32 curve (instant
    /// when page motion / Reduce Motion is off).
    func present(_ action: @escaping () -> Void) {
        MotionPrefs.presentSheet(action)
    }

    func openAdhkar(_ category: String) {
        UserDefaults.standard.set(category, forKey: "adhkarCategory")
        tab = 3
    }

    // MARK: - «المميز» design1

    @ViewBuilder var distinctiveHome: some View {
        distinctiveHeader.staggeredEntry(0, key: "home-header")
        ForEach(Array(order.enumerated()), id: \.element) { idx, card in
            // Grouped cards reveal their sub-cards individually
            // (build 106 scrollReveal) instead of transforming
            // one huge grouped layer; single cards reveal whole.
            distinctiveCard(card, idx: idx)
                .modifier(HomeCardReveal(grouped: ["next", "wird", "grid", "quick"].contains(card),
                                         index: idx + 1, key: "home-\(card)"))
                .opacity(draggingCard == card ? 0.55 : 1)
                .dragReorder(item: card, dragging: $draggingCard,
                             enabled: arranging) { from, to in
                    liveReorder(from: from, to: to, simple: false)
                }
        }
        searchPill.scrollReveal(11, key: "home-search")
        customizeCard(simple: false).scrollReveal(12, key: "home-customize")
        Text(setText("سكينة — طمأنينة في كل لحظة", "sakinaTaglineFull"))
            .font(AppFont.ui(size: 13)).foregroundStyle(muted)
            .frame(maxWidth: .infinity).padding(.top, 4)
    }

    var distinctiveHeader: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                DynText(text: HomeData.greeting, size: 27, weight: .bold).foregroundStyle(ink)
                Text("\(Fmt.gregorian(Date())) — \(Fmt.hijri(Date()))")
                    .font(AppFont.ui(size: 13)).foregroundStyle(muted)
            }
            Spacer()
            iconButton("calendar", L10n.t("calendar")) { present { showCalendar = true } }
            Button {
                UserDefaults.standard.set("location", forKey: "settingsDest")
                tab = 4
            } label: {
                HStack(spacing: 6) {
                    Circle().fill(Theme.gold).frame(width: 9, height: 9)
                        .background(Circle().fill(Theme.gold.opacity(0.25)).frame(width: 15, height: 15))
                    Text(CityNames.display(Prefs.city.name))
                        .font(AppFont.ui(size: 14, weight: .semibold)).foregroundStyle(ink)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .frame(minHeight: 44)
                .background(Theme.card(scheme)).clipShape(Capsule())
                .overlay(Capsule().stroke(Theme.line(scheme), lineWidth: 1))
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
        .padding(.top, 8)
    }

    @ViewBuilder func distinctiveCard(_ card: String, idx: Int = 0) -> some View {
        switch card {
        // No «بطاقات اليوم» carousel here (build 106): its ayah/
        // dhikr/wird/salawat slides repeated the cards below.
        case "next": heroCard.scrollReveal(idx + 1, key: "home-hero")
        case "grid": adhkarGrid
        case "white": hijriCard
        case "ramadan": ramadanCard
        case "quick": quickAccess
        case "salawat": salawatWide
        // No SmartWirdCard (build 106): it repeated the
        // continue-reading card in wirdGrid.
        case "wird": VStack(spacing: 12) {
            wirdGrid
            PrayerTrackingHomeRow { tab = 1 }
                .scrollReveal(idx + 3, key: "home-tracking")
        }
        case "verse": verseCard
        case "moment": momentDhikrCard
        default: progressCard
        }
    }

    /// .hero — emerald gradient, gold ring ornament, remain pill, progress
    /// bar, six-times strip, extra row. No crescent here (البسيط only).
    var heroCard: some View {
        // Static card from cached times; only the remain pill and the
        // progress bar tick, in isolated leaves that pause offscreen,
        // under sheets and during the intro.
        let pair = PrayerDayCache.nextAndPrevious(at: Date())
        let next = pair.next
        let prevTime = pair.previous?.1 ?? next.1.addingTimeInterval(-4 * 3600)
        let marks = HomeData.nightMarks()
        let todayTimes = PrayerDayCache.times(on: Date())
        // Real Button (build 97): was a press-less onTapGesture
        // with no scale/haptic feedback.
        return Button { tab = 1 } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(L10n.t("nextPrayer")).font(AppFont.ui(size: 13))
                    .foregroundStyle(Theme.onAccentSoft)
                HStack(alignment: .center, spacing: 12) {
                    Text(next.0.localizedName).font(AppFont.ui(size: 32, weight: .bold)).foregroundStyle(.white)
                    Text(Fmt.time(next.1)).font(AppFont.ui(size: 32, weight: .bold)).foregroundStyle(.white)
                    Spacer()
                    ActiveTicker(interval: 15) { now in
                        Text(remainText(next.1.timeIntervalSince(now)))
                            .font(AppFont.ui(size: 14, weight: .bold))
                            .padding(.horizontal, 14).padding(.vertical, 7)
                            .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                       startPoint: .leading, endPoint: .trailing))
                            .foregroundStyle(Theme.hex(0x2c, 0x1e, 0x04)).clipShape(Capsule())
                    }
                }
                .padding(.top, 2)
                ActiveTicker(interval: 5) { now in
                    let span = max(1, next.1.timeIntervalSince(prevTime))
                    let progress = min(1, max(0, now.timeIntervalSince(prevTime) / span))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.22))
                            Capsule().fill(LinearGradient(colors: [Theme.goldLight, .white],
                                                          startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * progress)
                        }
                    }
                    .frame(height: 4)
                }
                .frame(height: 4).padding(.top, 16).padding(.bottom, 14)
                HStack(spacing: 4) {
                    ForEach(todayTimes.ordered, id: \.prayer) { entry in
                        VStack(spacing: 2) {
                            Text(entry.prayer.localizedName).font(AppFont.ui(size: 12.5))
                                .foregroundStyle(entry.prayer == next.0
                                                 ? Theme.hex(0x5a, 0x43, 0x0c)
                                                 : Theme.onAccentSoft)
                            Text(Fmt.time(entry.time)).font(AppFont.ui(size: 14.5, weight: .bold))
                                .foregroundStyle(entry.prayer == next.0
                                                 ? Theme.hex(0x2c, 0x1e, 0x04) : .white)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(entry.prayer == next.0
                                    ? AnyShapeStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                                   startPoint: .top, endPoint: .bottom))
                                    : AnyShapeStyle(Color.clear))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .opacity(entry.prayer != next.0 && entry.time <= Date() ? 0.45 : 1)
                    }
                }
                HStack(spacing: 8) {
                    extraCell(L10n.t("duha"), marks.duha)
                    extraCell(L10n.t("midnight"), marks.midnight)
                    extraCell(L10n.t("lastThird"), marks.lastThird)
                }
                .padding(.top, 10)
            }
            .padding(.horizontal, 18).padding(.top, 20).padding(.bottom, 16)
            .background(
                ZStack(alignment: .topTrailing) {
                    LinearGradient(colors: [Theme.emerald2, Theme.emeraldDeep],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Circle().stroke(Theme.goldLight.opacity(0.14), lineWidth: 26)
                        .frame(width: 150, height: 150).offset(x: 46, y: -46)
                })
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .contentShape(RoundedRectangle(cornerRadius: 26))
        }
        .buttonStyle(PressVariantStyle(scale: 0.985, duration: 0.16))
        .accessibilityLabel(L10n.t("prayerTimes"))
        .task(id: next.1) {
            // Rebuild the static card once when the prayer passes.
            let wait = next.1.timeIntervalSinceNow + 1
            guard wait > 0, wait < 12 * 3600 else { return }
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            if !Task.isCancelled { refresh += 1 }
        }
    }

    func extraCell(_ title: String, _ date: Date) -> some View {
        VStack(spacing: 1) {
            Text(title).font(AppFont.ui(size: 12.5)).foregroundStyle(.white.opacity(0.85))
            Text(Fmt.time(date)).font(AppFont.ui(size: 13.5, weight: .bold)).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(.white.opacity(0.1)).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    var adhkarGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            gridCard("sunrise", L10n.t("morningAdhkar"), L10n.t("startYourDay"), green: true, reveal: 2) { openAdhkar("morning") }
            gridCard("moon", L10n.t("sleepAdhkar"), L10n.t("itsTime"), green: false, reveal: 3) { openAdhkar("sleep") }
            gridCard("location.north", L10n.t("qiblaWord"), L10n.t("kaabaDirection"), green: true, reveal: 4) { present { showQibla = true } }
            gridCard("building.columns", L10n.t("nearbyMosques"), L10n.t("searchAround"), green: false, reveal: 5) { present { showMosques = true } }
        }
    }

    func gridCard(_ icon: String, _ title: String, _ sub: String, green: Bool,
                  reveal: Int = 0,
                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                softIcon(icon, green: green).padding(.bottom, 10)
                Text(title).font(AppFont.ui(size: 17, weight: .semibold))
                    .foregroundStyle(green ? .white : ink)
                Text(sub).font(AppFont.ui(size: 13))
                    .foregroundStyle(green ? .white.opacity(0.78) : muted)
                    .padding(.top, 3).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background(green
                        ? AnyShapeStyle(LinearGradient(colors: [Theme.emerald2, Theme.emeraldDeep],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(Theme.card(scheme)))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22)
                .stroke(green ? Color.clear : Theme.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .scrollReveal(reveal, key: "grid-\(title)")
    }

    /// .hijri — navy card, gold moon disc, Hijri date, white-days line.
    var hijriCard: some View {
        let day = HomeData.hijriDay()
        let line: String = (13...15).contains(day) ? L10n.t("whiteDaysToday")
            : day < 13 ? "\(L10n.t("whiteDaysAfter")) \(L10n.num(13 - day)) \(13 - day == 1 ? L10n.t("dayWord") : L10n.t("daysWord")) — \(L10n.t("whiteDaysFast"))"
            : L10n.t("whiteDaysNextMonth")
        return Button { present { showCalendar = true } } label: {
            HStack(spacing: 14) {
                Circle()
                    .fill(RadialGradient(colors: [Theme.hex(0xf6, 0xe3, 0xae), Theme.hex(0xd9, 0xb4, 0x5c)],
                                         center: UnitPoint(x: 0.35, y: 0.35),
                                         startRadius: 2, endRadius: 30))
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(Fmt.hijri(Date())).font(AppFont.ui(size: 19, weight: .semibold)).foregroundStyle(.white)
                    Text(line).font(AppFont.ui(size: 13)).foregroundStyle(Theme.hex(0xb9, 0xc2, 0xdd))
                }
                Spacer()
            }
            .padding(18)
            .background(LinearGradient(colors: [Theme.hex(0x1b, 0x24, 0x40), Theme.hex(0x0d, 0x14, 0x28)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    /// .ram-home — prominent near/in Ramadan, calm outside it.
    var ramadanCard: some View {
        let prominent = RamadanInfo.inRamadan || RamadanInfo.daysLeft <= 60
        return Button { present { showRamadan = true } } label: {
            HStack(spacing: 14) {
                Circle()
                    .fill(prominent
                          ? AnyShapeStyle(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(Theme.soft(scheme)))
                    .frame(width: prominent ? 52 : 44, height: prominent ? 52 : 44)
                    .overlay(Image(systemName: "moon")
                        .foregroundStyle(prominent ? Theme.hex(0x2c, 0x1e, 0x04)
                                         : (dark ? Theme.goldLight : Theme.hex(0xa8, 0x7c, 0x1e))))
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("ramadanWord"))
                        .font(AppFont.ui(size: prominent ? 19 : 16.5, weight: .semibold))
                        .foregroundStyle(prominent ? .white : ink)
                    Text(L10n.t("ramadanHomeSub")).font(AppFont.ui(size: 13))
                        .foregroundStyle(prominent ? Theme.hex(0xc6, 0xd2, 0xe8) : muted)
                }
                Spacer()
                VStack(spacing: 1) {
                    Text(RamadanInfo.inRamadan ? L10n.num(HomeData.hijriDay()) : L10n.num(RamadanInfo.daysLeft))
                        .font(AppFont.ui(size: 21, weight: .bold))
                    Text(RamadanInfo.inRamadan ? L10n.t("ramadanWord") : L10n.t("daysToRamadan"))
                        .font(AppFont.ui(size: 11, weight: .semibold))
                }
                .foregroundStyle(prominent ? Theme.goldLight : muted)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(prominent ? Theme.goldLight.opacity(0.16) : Theme.soft(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(prominent ? Theme.goldLight.opacity(0.45) : Theme.line(scheme), lineWidth: 1))
            }
            .padding(prominent ? 18 : 14)
            .background(prominent
                        ? AnyShapeStyle(LinearGradient(colors: [Theme.hex(0x1b, 0x24, 0x40),
                                                                Theme.soft(.dark)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(Theme.card(scheme)))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(prominent ? Theme.gold : Theme.line(scheme), lineWidth: prominent ? 1.5 : 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    var quickAccess: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.t("quickAccess")).font(AppFont.ui(size: 19, weight: .semibold)).foregroundStyle(ink)
                Spacer()
                Text(L10n.t("quickAccessSub")).font(AppFont.ui(size: 12.5)).foregroundStyle(muted)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                ForEach(Array(quickItems.enumerated()), id: \.element.0) { idx, item in
                    Button { trackQuick(item.0); item.3() } label: {
                        VStack(spacing: 8) {
                            Circle().fill(Theme.soft(scheme))
                                .frame(width: 52, height: 52)
                                .overlay(Image(systemName: item.1)
                                    .font(AppFont.ui(size: 22, weight: .regular))
                                    .foregroundStyle(dark ? Theme.emeraldText(.dark) : Theme.emerald2))
                            Text(item.2).font(AppFont.ui(size: 13, weight: .semibold))
                                .foregroundStyle(ink).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity).padding(.top, 14).padding(.bottom, 11)
                        .background(Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line(scheme), lineWidth: 1))
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    .scrollReveal(idx + 2, key: "quick-\(item.0)")
                }
            }
        }
    }

    /// Ordered by the user's own tap counts (مرتبة حسب استخدامك, for real).
    var quickItems: [(String, String, String, () -> Void)] {
        let all: [(String, String, String, () -> Void)] = [
            ("duas", "hands.sparkles", L10n.t("duas"), { openAdhkar("duas") }),
            ("khatma", "book.closed", L10n.t("khatma"), { openAdhkar("khatma") }),
            ("learn", "clock", L10n.t("learnPrayer"), { present { showLearn = true } }),
            ("sections", "square.grid.2x2", L10n.t("allSections"), { present { showFeatures = true } })
        ]
        // Counts read once, not inside the sort comparator
        // (defaults reads per comparison, in body).
        let counts = Dictionary(uniqueKeysWithValues: all.map {
            ($0.0, DefaultsCache.int("quickUse-\($0.0)"))
        })
        return all.sorted { (counts[$0.0] ?? 0) > (counts[$1.0] ?? 0) }
    }
    func trackQuick(_ id: String) {
        let key = "quickUse-\(id)"
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: key) + 1, forKey: key)
    }

    /// .card.wide gold border — الصلاة على النبي ﷺ + اكتشف + two buttons.
    var salawatWide: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L10n.t("salawat")).font(AppFont.ui(size: 19, weight: .semibold)).foregroundStyle(ink)
                Spacer()
                Text(L10n.t("discover")).font(AppFont.ui(size: 13, weight: .bold)).foregroundStyle(Theme.goldText(scheme))
            }
            Text(L10n.t("salawatDiscoverSub")).font(AppFont.ui(size: 13)).foregroundStyle(muted)
                .padding(.top, 3)
            HStack(spacing: 10) {
                Button {
                    toggleSalawat()
                } label: {
                    Text(salawatOn ? L10n.t("enabledWord") : L10n.t("enableReminder"))
                        .font(AppFont.ui(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(salawatOn ? Theme.emerald2 : Theme.emerald)
                        .foregroundStyle(.white).clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                Button { present { showFeatures = true } } label: {
                    Text(L10n.t("allFeatures")).font(AppFont.ui(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(Theme.soft(scheme)).foregroundStyle(ink).clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            .padding(.top, 14)
        }
        .padding(16).background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.gold, lineWidth: 1))
    }

    var wirdGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            gridCard("book", L10n.t("dailyWird"),
                     "\(L10n.t("wirdToday")): \(L10n.num(HomeData.wirdPages)) \(L10n.t("ofWord")) \(L10n.num(HomeData.wirdGoal)) \(L10n.t("pagesWord"))",
                     green: true, reveal: 6) { openAdhkar("khatma") }
            gridCard("star", continueTitle, continueSub, green: false, reveal: 7) { tab = 2 }
        }
    }

    var lastSurah: Int { DefaultsCache.int("lastSurah") }
    var continueTitle: String { lastSurah > 0 ? L10n.t("continueReading") : L10n.t("startReading") }
    var continueSub: String {
        lastSurah > 0 ? "\(L10n.t("surah")) \(L10n.num(lastSurah)) — \(L10n.t("ayah")) \(L10n.num(max(1, DefaultsCache.int("lastAyah"))))"
                      : biText("ابدأ من الفاتحة", "Start with Al-Fatiha")
    }
    /// Real ayah-position progress, same as the Mushaf card.
    var continuePercent: Int {
        lastSurah > 0
            ? ReadingProgress.percent(surah: lastSurah,
                                      ayah: DefaultsCache.int("lastAyah"))
            : 0
    }

    /// .ayah — cream/gold card, four actions.
    var verseCard: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L10n.t("verseOfDay")).font(AppFont.ui(size: 16, weight: .bold))
                    .foregroundStyle(dark ? Theme.emeraldText(.dark) : Theme.emerald2)
                Spacer()
                Text(HomeData.verseOfDay.1).font(AppFont.ui(size: 12.5)).foregroundStyle(muted)
            }
            Text(HomeData.verseOfDay.0).font(AppFont.quran(size: 30))
                .multilineTextAlignment(.center)
                .foregroundStyle(dark ? Theme.hex(0xf2, 0xe6, 0xc4) : Theme.hex(0x2c, 0x24, 0x10))
                .padding(.vertical, 14)
            HStack(spacing: 8) {
                ayahAction("book", L10n.t("mushaf")) { tab = 2 }
                ayahAction("doc.on.doc", L10n.t("copyWord")) {
                    UIPasteboard.general.string = "\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"
                    toastCenterOpt?.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                }
                ayahAction("square.and.arrow.up", L10n.t("shareWord")) {
                    shareItems = ["\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"]
                    present { showShare = true }
                }
                ayahAction("photo", L10n.t("imageWord")) { shareVerseImage() }
            }
        }
        .padding(16)
        .background(LinearGradient(colors: dark ? [Theme.hex(0x2a, 0x21, 0x10), Theme.hex(0x1d, 0x17, 0x08)]
                                                : [Theme.hex(0xff, 0xfa, 0xf0), Theme.hex(0xf7, 0xec, 0xd2)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(dark ? Theme.hex(0x4a, 0x3a, 0x14) : Theme.hex(0xe8, 0xd9, 0xae), lineWidth: 1))
    }

    func ayahAction(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(AppFont.ui(size: 19))
                Text(title).font(AppFont.ui(size: 12.5, weight: .semibold))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(dark ? .white.opacity(0.08) : .white.opacity(0.75))
            .foregroundStyle(dark ? Theme.hex(0xf2, 0xe6, 0xc4) : Theme.hex(0x3a, 0x2f, 0x12))
            .clipShape(Capsule())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    func shareVerseImage() {
        let verse = HomeData.verseOfDay
        let key = verse.0 + "|" + verse.1 + "|" + L10n.lang
        if let cached = verseImageCache[key] {
            shareItems = [cached]
            present { showShare = true }
            return
        }
        // Render off the main thread (was ImageRenderer scale 3 on
        // main at tap time) and cache for repeat shares.
        DispatchQueue.global(qos: .userInitiated).async {
            let image = Self.renderVerseImage(text: verse.0, ref: verse.1)
            DispatchQueue.main.async {
                if let image {
                    verseImageCache[key] = image
                    shareItems = [image]
                    present { showShare = true }
                }
            }
        }
    }

    private static func renderVerseImage(text: String, ref: String) -> UIImage? {
        let size = CGSize(width: 720, height: 720)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let colors = [UIColor(red: 0x07 / 255, green: 0x50 / 255, blue: 0x3c / 255, alpha: 1).cgColor,
                          UIColor(red: 0x05 / 255, green: 0x44 / 255, blue: 0x33 / 255, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors as CFArray, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(
                    gradient, start: .zero,
                    end: CGPoint(x: size.width, y: size.height), options: [])
            }
            let gold = UIColor(red: 0xe3 / 255, green: 0xb3 / 255, blue: 0x4e / 255, alpha: 1)
            func draw(_ string: String, font: UIFont, color: UIColor, y: CGFloat, height: CGFloat) {
                let style = NSMutableParagraphStyle()
                style.alignment = .center
                style.lineBreakMode = .byWordWrapping
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font, .foregroundColor: color, .paragraphStyle: style]
                string.draw(in: CGRect(x: 48, y: y, width: size.width - 96, height: height),
                            withAttributes: attrs)
            }
            draw(biText("سكينة", "Sakina"), font: .boldSystemFont(ofSize: 44), color: gold, y: 72, height: 60)
            draw(text, font: .boldSystemFont(ofSize: 52), color: .white, y: 220, height: 300)
            draw(ref, font: .systemFont(ofSize: 34),
                 color: UIColor.white.withAlphaComponent(0.85), y: 560, height: 50)
        }
    }

    var momentDhikrCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L10n.t("momentDhikr")).font(AppFont.ui(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.emeraldText(scheme))
                Spacer()
                Text("\(L10n.num(100)) \(L10n.t("timesWord"))")
                    .font(AppFont.ui(size: 13)).foregroundStyle(muted)
            }
            Text(HomeData.dhikrs[dhikrIndex % HomeData.dhikrs.count])
                .font(AppFont.quran(size: 26)).multilineTextAlignment(.center)
                .foregroundStyle(ink).frame(maxWidth: .infinity)
                .padding(.top, 12).padding(.bottom, 4)
            HStack(spacing: 10) {
                Button { openAdhkar("tasbeeh") } label: {
                    Text(L10n.t("startCounting")).font(AppFont.ui(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(Theme.emerald).foregroundStyle(.white).clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                Button { dhikrIndex += 1 } label: {
                    Text(L10n.t("anotherDhikr")).font(AppFont.ui(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(Theme.soft(scheme)).foregroundStyle(ink).clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            .padding(.top, 14)
        }
        .padding(16).background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line(scheme), lineWidth: 1))
    }

    /// .prog — three labelled rows with tracks.
    var progressCard: some View {
        let adhkar = HomeData.adhkarProgress()
        let percent = adhkar.total > 0 ? adhkar.done * 100 / adhkar.total : 0
        return VStack(alignment: .leading, spacing: 0) {
            Text(L10n.t("todayProgress")).font(AppFont.ui(size: 17, weight: .semibold)).foregroundStyle(ink)
            // Time elapsed, not an achievement: no progress bar.
            progressRow(biText("صلوات اليوم اللي عدّت (وقت اليوم)", "Today's prayers already passed (time of day)"),
                        "\(L10n.num(HomeData.prayersPassed())) \(L10n.t("ofWord")) \(L10n.num(5))",
                        nil)
            progressRow(L10n.t("wirdWord"),
                        "\(L10n.num(HomeData.wirdPages)) \(L10n.t("ofWord")) \(L10n.num(HomeData.wirdGoal)) \(L10n.t("pagesWord"))",
                        Double(min(HomeData.wirdPages, HomeData.wirdGoal)) / Double(HomeData.wirdGoal))
            progressRow(L10n.t("adhkarWord"), "\(L10n.num(percent))٪", Double(percent) / 100)
        }
        .padding(16).background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line(scheme), lineWidth: 1))
    }

    func progressRow(_ label: String, _ value: String, _ fraction: Double?) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(label).font(AppFont.ui(size: 14)).foregroundStyle(ink)
                Spacer()
                Text(value).font(AppFont.ui(size: 14, weight: .bold)).foregroundStyle(Theme.goldText(scheme))
            }
            if let fraction {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.soft(scheme))
                    Capsule().fill(LinearGradient(colors: [Theme.emerald2, Theme.goldLight],
                                                  startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * min(1, max(0, fraction)))
                }
            }
            .frame(height: 5)
            }
        }
        .padding(.top, 14)
    }

    // MARK: - Carousel «بطاقات اليوم» (website slides, both interfaces)
    // Isolated subview (build 95): carousel index/dragging and the
    // prophet-salawat counter are @State inside TodayCarousel, so
    // auto-advance and salawat taps redraw only the carousel, not
    // the whole home page.
    var todayCarousel: some View {
        TodayCarousel(
            onCopyVerse: {
                UIPasteboard.general.string = "\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"
                toastCenterOpt?.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
            },
            onTasbeeh: { openAdhkar("tasbeeh") },
            onKhatma: { openAdhkar("khatma") })
    }

    // MARK: - «البسيط» designModern

    @ViewBuilder var simpleHome: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                DynText(text: HomeData.greeting, size: 32, weight: .bold)
                    .foregroundStyle(dark ? ink : Theme.emerald)
                Text(L10n.t("calmTagline")).font(AppFont.ui(size: 14.5, weight: .semibold))
                    .foregroundStyle(dark ? Theme.goldLight : Theme.hex(0xa8, 0x7c, 0x1e))
            }
            Spacer()
            iconButton("calendar", L10n.t("calendar")) { present { showCalendar = true } }
            iconButton("magnifyingglass", L10n.t("quickSearch")) { present { showSearch = true } }
        }
        .padding(.top, 8).staggeredEntry(0, key: "simple-header")
        // Build 106 website order: hero prayer first, then the
        // four shortcut circles, then the cards. Search, tabs,
        // Ramadan and tracking sit BELOW the cards — never
        // before the hero. No carousel / smart-wird here: they
        // repeated the ayah, salawat and continue cards.
        simplePrayerCard.scrollReveal(1, key: "simple-prayer")
        prayerBtnRow.scrollReveal(2, key: "simple-prayerbtns")
        circlesRow
        continueRow.scrollReveal(7, key: "simple-continue")
        adhkarTimeRow.scrollReveal(8, key: "simple-adhkar")
        ayahRow.scrollReveal(9, key: "simple-ayah")
        yourDaySteps
        salawatRow.scrollReveal(14, key: "simple-salawat")
        searchPill.scrollReveal(15, key: "simple-search")
        homeTabs.scrollReveal(16, key: "simple-tabs")
        ramadanCard.scrollReveal(17, key: "simple-ramadan")
        PrayerTrackingHomeRow { tab = 1 }
            .scrollReveal(18, key: "simple-tracking")
    }

    /// .home-tabs — اليوم stays, المواقيت/الأذكار navigate (website JS).
    var homeTabs: some View {
        HStack(spacing: 4) {
            tabButton(L10n.t("todayWord"), on: true) {
                NotificationCenter.default.post(
                    name: .scrollToTop, object: nil, userInfo: ["tab": 0])
            }
            tabButton(L10n.t("prayerTimes"), on: false) { tab = 1 }
            tabButton(L10n.t("adhkar"), on: false) { tab = 3 }
        }
        .padding(4).background(Theme.soft(scheme))
        .clipShape(Capsule())
    }

    func tabButton(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(AppFont.ui(size: 14.5, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(on ? (dark ? Theme.emerald2 : Theme.card(scheme)) : Color.clear)
                .foregroundStyle(on ? (dark ? .white : ink) : muted)
                .clipShape(Capsule())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    @ViewBuilder func simpleBlock(_ block: String) -> some View {
        switch block {
        case "m-prayer": VStack(spacing: 12) { simplePrayerCard; prayerBtnRow }
        case "m-circles": circlesRow
        case "m-rows": VStack(spacing: 14) {
            continueRow; adhkarTimeRow; ayahRow; ramadanCard
        }
        case "m-steps": yourDaySteps
        default: salawatRow
        }
    }

    /// .m-prayer — emerald gradient, triple gold crescent, glass badge,
    /// city + Hijri, remain + countdown pill, gold track.
    var simplePrayerCard: some View {
        let pair = PrayerDayCache.nextAndPrevious(at: Date())
        let next = pair.next
        let prevTime = pair.previous?.1 ?? next.1.addingTimeInterval(-4 * 3600)
        return Button { tab = 1 } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(L10n.t("nextPrayer")).font(AppFont.ui(size: 13, weight: .semibold))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(.white.opacity(0.16)).foregroundStyle(.white)
                        .clipShape(Capsule())
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(CityNames.display(Prefs.city.name))
                        Text(Fmt.hijri(Date()))
                    }
                    .font(AppFont.ui(size: 13)).foregroundStyle(Theme.hex(0xcf, 0xe3, 0xd6))
                    .multilineTextAlignment(.trailing)
                }
                Text(next.0.localizedName).font(AppFont.ui(size: 36, weight: .bold))
                    .foregroundStyle(.white).padding(.top, 14)
                Text(Fmt.time(next.1)).font(AppFont.ui(size: 34, weight: .bold))
                    .foregroundStyle(Theme.goldLight)
                HStack(spacing: 12) {
                    ActiveTicker(interval: 15) { now in
                        Text(remainText(next.1.timeIntervalSince(now)))
                            .font(AppFont.ui(size: 14.5, weight: .bold))
                            .padding(.horizontal, 18).padding(.vertical, 9)
                            .background(.white.opacity(0.14))
                            .foregroundStyle(Theme.hex(0xea, 0xf5, 0xee)).clipShape(Capsule())
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Text(L10n.t("afterWord")).font(AppFont.ui(size: 14, weight: .semibold))
                        GatedCountdown(target: next.1, size: 14)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 1))
                    .foregroundStyle(Theme.hex(0xea, 0xf5, 0xee))
                }
                .padding(.top, 14)
                ActiveTicker(interval: 5) { now in
                    let span = max(1, next.1.timeIntervalSince(prevTime))
                    let progress = min(1, max(0, now.timeIntervalSince(prevTime) / span))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.18))
                            Capsule().fill(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                          startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * progress)
                        }
                    }
                    .frame(height: 5)
                }
                .frame(height: 5).padding(.top, 16)
            }
            .padding(20)
            .background(
                ZStack(alignment: .trailing) {
                    LinearGradient(colors: [Theme.emerald, Theme.emeraldDeep],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    // Crescent on the trailing side, clear of the prayer
                    // name/time on the leading side (was overlapping الفجر).
                    VisibleCrescent().scaleEffect(0.78).opacity(0.92)
                        .padding(.trailing, 2).offset(y: -6)
                })
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .contentShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Theme.emerald.opacity(0.28), radius: 18, y: 8)
        }
        .buttonStyle(PressVariantStyle(scale: 0.985, duration: 0.16))
        .accessibilityLabel(L10n.t("prayerTimes"))
        .task(id: next.1) {
            let wait = next.1.timeIntervalSinceNow + 1
            guard wait > 0, wait < 12 * 3600 else { return }
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            if !Task.isCancelled { refresh += 1 }
        }
    }

    /// #prayerBtnRow — per-prayer bell + كل المواقيت, below the card.
    var prayerBtnRow: some View {
        let next = PrayerDayCache.nextAndPrevious(at: Date()).next.0
        let on = bellOn(next)
        return HStack(spacing: 10) {
            Button { toggleBell(next) } label: {
                Text(on ? "\(L10n.t("bellFor")) \(next.localizedName) \(L10n.t("enabledWord"))"
                        : "\(L10n.t("enableBellFor")) \(next.localizedName)")
                    .font(AppFont.ui(size: 15, weight: .bold))
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Theme.emerald).foregroundStyle(.white).clipShape(Capsule())
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            Button { tab = 1 } label: {
                Text(L10n.t("allTimes")).font(AppFont.ui(size: 15, weight: .bold))
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Theme.soft(scheme)).foregroundStyle(ink).clipShape(Capsule())
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
        .id(bellTick)
    }

    /// .m-circles — soft tinted rounded squares, line icons.
    var circlesRow: some View {
        HStack(spacing: 10) {
            circleItem(adhkarByTime == "morning" ? "sunrise" : "moon",
                       L10n.t("adhkar"), index: 0,
                       bg: Theme.hex(0xe9, 0xe6, 0xfb), fg: Theme.violet) { openAdhkar(adhkarByTime) }
            circleItem("location.north", L10n.t("qiblaWord"), index: 1,
                       bg: Theme.hex(0xfb, 0xf0, 0xd7), fg: Theme.hex(0xa8, 0x7c, 0x1e)) { present { showQibla = true } }
            circleItem("book", L10n.t("mushaf"), index: 2,
                       bg: Theme.hex(0xdf, 0xf2, 0xe8), fg: Theme.emerald2) { tab = 2 }
            circleItem("star", L10n.t("tasbeeh"), index: 3,
                       bg: Theme.hex(0xfb, 0xe7, 0xe4), fg: Theme.hex(0xc0, 0x45, 0x3a)) { openAdhkar("tasbeeh") }
        }
        .padding(.horizontal, 2).padding(.top, 12)
    }

    func circleItem(_ icon: String, _ title: String, index: Int,
                    bg: Color, fg: Color,
                    action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 9) {
                // Soft coloured circle (website .m-circles) —
                // not an emerald square with a gold border.
                Circle().fill(bg.opacity(dark ? 0.28 : 1))
                    .frame(width: 64, height: 64)
                    .overlay(Image(systemName: icon)
                        .font(AppFont.ui(size: 26, weight: .regular))
                        .foregroundStyle(fg))
                Text(title).font(AppFont.ui(size: 14, weight: .semibold)).foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .scrollReveal(index + 3, key: "circle-\(index)")
    }

    /// Morning adhkar in the morning, evening adhkar later —
    /// never always evening (build 106).
    var adhkarByTime: String {
        let h = CityDay.gregorian.component(.hour, from: Date())
        return (4..<15).contains(h) ? "morning" : "evening"
    }

    /// .m-row with mini progress + badge.
    func mRow(icon: String, title: String, sub: String, fraction: Double?,
              badge: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                softIcon(icon, size: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(AppFont.ui(size: 17.5, weight: .semibold)).foregroundStyle(ink)
                    Text(sub).font(AppFont.ui(size: 13.5)).foregroundStyle(muted)
                        .fixedSize(horizontal: false, vertical: true)
                    if let fraction {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.soft(scheme))
                                Capsule().fill(LinearGradient(colors: [Theme.emerald2, Theme.gold],
                                                              startPoint: .leading, endPoint: .trailing))
                                    .frame(width: geo.size.width * min(1, max(0, fraction)))
                            }
                        }
                        .frame(height: 5).padding(.top, 4)
                    }
                }
                Spacer()
                if !badge.isEmpty {
                    Text(badge).font(AppFont.ui(size: 12, weight: .bold))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Theme.soft(scheme)).foregroundStyle(muted).clipShape(Capsule())
                }
            }
            .padding(18).background(Theme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    var continueRow: some View {
        mRow(icon: "book", title: continueTitle, sub: continueSub,
             fraction: lastSurah > 0 ? Double(continuePercent) / 100 : nil,
             badge: lastSurah > 0 ? "\(L10n.num(continuePercent))٪" : "") { tab = 2 }
    }

    /// Morning/evening adhkar row by time of day, real counters.
    var adhkarTimeStats: (done: Int, total: Int) {
        let items = AdhkarData.items(for: adhkarByTime)
        let counts = DhikrCounts.today
        return (items.filter { (counts[$0.id] ?? 0) >= $0.target }.count, items.count)
    }

    var adhkarTimeRow: some View {
        let stats = adhkarTimeStats
        let percent = stats.total > 0 ? stats.done * 100 / stats.total : 0
        return mRow(icon: adhkarByTime == "morning" ? "sunrise" : "moon",
                    title: L10n.t(adhkarByTime == "morning" ? "morningAdhkar" : "eveningAdhkar"),
                    sub: "\(L10n.num(stats.done)) \(L10n.t("ofWord")) \(L10n.num(stats.total)) \(L10n.t("adhkarWord"))",
                    fraction: Double(percent) / 100,
                    badge: "\(L10n.num(percent))٪") { openAdhkar(adhkarByTime) }
    }

    var ayahRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Circle().fill(Theme.soft(scheme)).frame(width: 50, height: 50)
                    .overlay(Image(systemName: "star").foregroundStyle(Theme.goldText(scheme)))
                Text(L10n.t("verseOfDay")).font(AppFont.ui(size: 17.5, weight: .semibold)).foregroundStyle(ink)
                Spacer()
                Text(HomeData.verseOfDay.1).font(AppFont.ui(size: 12, weight: .bold))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Theme.soft(scheme)).foregroundStyle(muted).clipShape(Capsule())
            }
            Text(HomeData.verseOfDay.0).font(AppFont.quran(size: 20))
                .foregroundStyle(ink).lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = "\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"
                    toastCenterOpt?.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                } label: {
                    Label(L10n.t("copyWord"), systemImage: "doc.on.doc")
                        .font(AppFont.ui(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Theme.soft(scheme)).foregroundStyle(ink)
                        .clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                Button {
                    shareItems = ["\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"]
                    present { showShare = true }
                } label: {
                    Label(L10n.t("shareWord"), systemImage: "square.and.arrow.up")
                        .font(AppFont.ui(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Theme.emerald).foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
        }
        .padding(18).background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    /// يومك ببساطة — three tappable steps with check circles.
    var yourDaySteps: some View {
        let next = PrayerDayCache.nextAndPrevious(at: Date()).next
        let stats = adhkarTimeStats
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("yourDaySimple")).font(AppFont.ui(size: 23, weight: .bold)).foregroundStyle(ink)
                Text(L10n.t("stepsSub")).font(AppFont.ui(size: 14)).foregroundStyle(muted)
            }
            .padding(.top, 16)
            stepRow("pray", "\(L10n.t("prayStep")) \(next.0.localizedName)",
                    "\(remainText(next.1.timeIntervalSinceNow)) — \(bellOn(next.0) ? L10n.t("bellEnabled") : L10n.t("bellDisabled"))",
                    reveal: 11)
            stepRow("wird", L10n.t("readWird"),
                    "\(L10n.t("wirdToday")): \(L10n.num(HomeData.wirdPages)) \(L10n.t("ofWord")) \(L10n.num(HomeData.wirdGoal)) \(L10n.t("pagesWord"))",
                    reveal: 12)
            stepRow("adhkar-\(adhkarByTime)",
                    L10n.t(adhkarByTime == "morning" ? "morningAdhkar" : "eveningAdhkar"),
                    "\(L10n.num(stats.done)) \(L10n.t("ofWord")) \(L10n.num(stats.total)) \(L10n.t("adhkarWord"))",
                    reveal: 13)
        }
        .id(refresh)
    }

    func stepRow(_ id: String, _ title: String, _ detail: String,
                 reveal: Int = 11) -> some View {
        let key = "step-\(HomeData.todayKey)-\(id)"
        let done = UserDefaults.standard.bool(forKey: key)
        return Button {
            UserDefaults.standard.set(!done, forKey: key)
            refresh += 1; WidgetSync.sync()
            if !done { toastCenterOpt?.show(L10n.t("stepDone"), icon: "checkmark.circle.fill") }
        } label: {
            HStack(spacing: 14) {
                Circle()
                    .fill(done ? Theme.emerald2 : Theme.card(scheme))
                    .overlay(Circle().stroke(done ? Theme.emerald2 : Theme.line(scheme), lineWidth: 2))
                    .frame(width: 48, height: 48)
                    .overlay(Image(systemName: "checkmark").font(AppFont.ui(size: 18, weight: .bold))
                        .foregroundStyle(done ? .white : Color.clear))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(AppFont.ui(size: 17.5, weight: .semibold))
                        .foregroundStyle(done ? muted : ink)
                    Text(detail).font(AppFont.ui(size: 13.5)).foregroundStyle(muted)
                }
                Spacer()
            }
            .padding(18).background(Theme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .scrollReveal(reveal, key: "step-\(id)")
    }

    /// .m-salawat — emerald row, gold pill.
    var salawatRow: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("salawat")).font(AppFont.ui(size: 20, weight: .semibold)).foregroundStyle(.white)
                Text(L10n.t("salawatHourlySub")).font(AppFont.ui(size: 13.5))
                    .foregroundStyle(Theme.onAccentSoft)
            }
            Spacer()
            Button {
                toggleSalawat()
            } label: {
                Text(salawatOn ? L10n.t("enabledWord") : L10n.t("enableIt"))
                    .font(AppFont.ui(size: 15, weight: .bold))
                    .padding(.horizontal, 26).padding(.vertical, 11)
                    .frame(minHeight: 44)
                    .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                               startPoint: .leading, endPoint: .trailing))
                    .foregroundStyle(Theme.hex(0x2c, 0x1e, 0x04)).clipShape(Capsule())
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
        .padding(22)
        .background(LinearGradient(colors: [Theme.emerald2, Theme.emeraldDeep],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }

    var reorderRow: some View {
        Button { arrangeSimple = true; arranging = true; present { showArrange = true } } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("reorderHome")).font(AppFont.ui(size: 17.5, weight: .semibold)).foregroundStyle(ink)
                    Text(L10n.t("chooseFirst")).font(AppFont.ui(size: 13.5)).foregroundStyle(muted)
                }
                Spacer()
                Image(systemName: "square.grid.2x2").font(AppFont.ui(size: 20)).foregroundStyle(Theme.goldText(scheme))
            }
            .padding(18).background(Theme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    // MARK: - Customize / reorder (both interfaces, real layout)

    @ViewBuilder func customizeCard(simple: Bool) -> some View {
        VStack(spacing: 8) {
            Button { arrangeSimple = simple; arranging = true; present { showArrange = true } } label: {
                HStack(spacing: 14) {
                    softIcon("gearshape")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("customizeHome")).font(AppFont.ui(size: 17, weight: .semibold)).foregroundStyle(ink)
                        Text(L10n.t("reorderCardsSub")).font(AppFont.ui(size: 13)).foregroundStyle(muted)
                    }
                    Spacer()
                }
                .padding(16).background(Theme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line(scheme), lineWidth: 1))
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
    }

    /// Website «تخصيص الرئيسية» sheet exactly: cream sheet, handle, X
    /// circle, title + اسحب من المقبض subtitle, white rounded rows with a
    /// beige drag-handle square, name, beige up/down squares, emerald تم.
    @ViewBuilder func arrangeSheet(simple: Bool) -> some View {
        VStack(spacing: 0) {
            Capsule().fill(Theme.line(scheme)).frame(width: 42, height: 5)
                .padding(.top, 10).padding(.bottom, 14)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("customizeHome")).font(AppFont.ui(size: 22, weight: .bold))
                        .foregroundStyle(ink)
                    Text(setText("اسحب من المقبض أو استخدم الأسهم لترتيب البطاقات", "dragCardsHint"))
                        .font(AppFont.ui(size: 13.5)).foregroundStyle(muted)
                }
                Spacer()
                Button { present { showArrange = false } } label: {
                    Image(systemName: "xmark").font(AppFont.ui(size: 13, weight: .bold))
                        .accessibilityLabel(L10n.t("doneWord"))
                        .foregroundStyle(muted)
                        .frame(width: 44, height: 44)
                        .background(Theme.card(scheme)).clipShape(Circle())
                        .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
                        .contentShape(Circle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            ScrollView {
                VStack(spacing: 10) { arrangeList(simple: simple) }
                    .padding(.vertical, 16)
            }
            Button { present { showArrange = false } } label: {
                Text(L10n.t("doneWord")).font(AppFont.ui(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Theme.emerald).clipShape(RoundedRectangle(cornerRadius: 16))
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            .padding(.bottom, 8)
        }
        .padding(.horizontal, 18)
        .background(Theme.bg(scheme, distinctive: false))
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
    }

    @ViewBuilder func arrangeList(simple: Bool) -> some View {
        ForEach(simple ? simpleOrder : order, id: \.self) { card in
            HStack(spacing: 12) {
                Image(systemName: "line.3.horizontal")
                    .font(AppFont.ui(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.goldText(scheme))
                    .frame(width: 40, height: 40)
                    .background(Theme.hex(0xf3, 0xe9, 0xd2).opacity(scheme == .dark ? 0.18 : 1))
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                Text(cardName(card)).font(AppFont.ui(size: 15.5, weight: .semibold))
                    .foregroundStyle(ink)
                Spacer()
                arrowSquare("chevron.up") { move(card, -1, simple: simple) }
                    .accessibilityLabel(biText("نقل لأعلى", "Move up"))
                arrowSquare("chevron.down") { move(card, 1, simple: simple) }
                    .accessibilityLabel(biText("نقل لأسفل", "Move down"))
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(Theme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line(scheme), lineWidth: 1))
            .dragReorder(item: card, dragging: $draggingCard) { from, to in
                liveReorder(from: from, to: to, simple: simple)
            }
        }
    }

    func arrowSquare(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(AppFont.ui(size: 14, weight: .bold))
                .foregroundStyle(Theme.goldText(scheme))
                .frame(width: 44, height: 44)
                .background(Theme.hex(0xf3, 0xe9, 0xd2).opacity(scheme == .dark ? 0.18 : 1))
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    func cardName(_ card: String) -> String {
        switch card {
        case "next", "m-prayer": return L10n.t("nextPrayer")
        case "m-circles": return L10n.t("todayCards")
        case "m-rows": return L10n.t("continueReading")
        case "m-steps": return L10n.t("yourDaySimple")
        case "m-salawat", "salawat": return L10n.t("salawat")
        case "ramadan": return L10n.t("ramadanWord")
        case "quick": return L10n.t("quickAccess")
        case "verse": return L10n.t("verseOfDay")
        case "grid": return L10n.t("adhkar")
        case "white": return L10n.t("hijriCalendar")
        case "wird": return L10n.t("dailyWird")
        case "moment": return L10n.t("momentDhikr")
        default: return L10n.t("todayProgress")
        }
    }

    func liveReorder(from: String, to: String, simple: Bool) {
        var list = simple ? simpleOrder : order
        guard let a = list.firstIndex(of: from), let b = list.firstIndex(of: to), a != b else { return }
        MotionPrefs.perform("motionDrag", .spring(response: 0.35, dampingFraction: 0.85)) {
            list.move(fromOffsets: IndexSet(integer: a), toOffset: b > a ? b + 1 : b)
            if simple { simpleOrderRaw = list.joined(separator: ",") }
            else { orderRaw = list.joined(separator: ",") }
        }
    }

    func move(_ card: String, _ delta: Int, simple: Bool) {
        var list = simple ? simpleOrder : order
        guard let i = list.firstIndex(of: card) else { return }
        let j = i + delta
        guard list.indices.contains(j) else { return }
        let before = simple ? simpleOrderRaw : orderRaw
        MotionPrefs.perform("motionDrag", .spring(response: 0.35, dampingFraction: 0.85)) {
            list.swapAt(i, j)
            if simple { simpleOrderRaw = list.joined(separator: ",") }
            else { orderRaw = list.joined(separator: ",") }
        }
        let after = simple ? simpleOrderRaw : orderRaw
        toastCenterOpt?.show(L10n.t("homeReordered"), icon: "arrow.up.arrow.down", undo: {
            guard (simple ? simpleOrderRaw : orderRaw) == after else { return }
            if simple { simpleOrderRaw = before } else { orderRaw = before }
        })
    }
}

/// «بطاقات اليوم» carousel as an isolated leaf (build 95).
/// Forward-only wrap: a duplicate of the first slide sits after
/// the last, auto-advance/manual-next scroll FORWARD onto it,
/// then the position snaps back to the real first slide with
/// animations disabled — it never scrolls backwards through
/// every slide. Dots/arrows use the logical index. Build 97:
/// the wrap reset is a guarded state — drags/arrows/dots are
/// refused while it is pending and the snap retries until it
/// lands, so the carousel can no longer stick on the
/// duplicate slide (a drag starting inside the old one-shot
/// .55s timer cancelled the snap forever).
struct TodayCarousel: View {
    let onCopyVerse: () -> Void
    let onTasbeeh: () -> Void
    let onKhatma: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageIsActive) private var pageIsActive
    @Environment(\.pageActivation) private var pageActivation
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionCarousel") private var carouselMotion = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @State private var carouselIndex: Int? = 0
    @State private var carouselDragging = false
    @State private var carouselVisible = false
    @State private var carouselReset = 0
    /// True while landed on the duplicate first slide and the
    /// snap back to the real first slide is pending.
    @State private var wrapResetting = false
    @State private var salawatLocal: Int? = nil
    @State private var salawatLocalDay = ""

    private var ink: Color { Theme.ink(scheme) }
    private var dark: Bool { scheme == .dark }
    private var storedSalawat: Int {
        UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
            ? UserDefaults.standard.integer(forKey: "salawatCount") : 0
    }
    /// Fresh count (build 98): the local value only ever
    /// raises the stored one — a count advanced elsewhere
    /// (adhkar page) or a new day is never shadowed by a
    /// stale local value left over from an earlier tap.
    private var freshSalawatCount: Int {
        // Yesterday's local shadow never crosses midnight
        // (build 99): only today's local value counts.
        let local = salawatLocalDay == HomeData.todayKey
            ? (salawatLocal ?? 0) : 0
        return max(local, storedSalawat)
    }
    private var salawatToday: Int { freshSalawatCount }
    private typealias Slide = (cap: String, big: String, sub: String,
                               btn: String, colors: [Color], act: () -> Void)
    private var slides: [Slide] {
        [
            ("\(L10n.t("verseOfDay")) — \(HomeData.verseOfDay.1)", HomeData.verseOfDay.0,
             L10n.t("ayahSlideSub"), L10n.t("copyAyah"),
             [Theme.emerald2, Theme.emeraldDeep], onCopyVerse),
            (L10n.t("momentDhikr"), HomeData.dhikrOfDay,
             L10n.t("dhikrSlideSub"), L10n.t("startCounting"),
             [Theme.hex(0x6a, 0x5a, 0xe0), Theme.hex(0x46, 0x36, 0xa8)],
             onTasbeeh),
            (L10n.t("wirdToday"), L10n.t("khatma"),
             "\(L10n.t("wirdDoneToday")) \(L10n.num(HomeData.wirdPages)) \(L10n.t("ofWord")) \(L10n.num(HomeData.wirdGoal)) \(L10n.t("pagesWord"))",
             L10n.t("openKhatma"),
             [Theme.hex(0x1b, 0x7f, 0x9e), Theme.hex(0x0d, 0x4a, 0x63)],
             onKhatma),
            (L10n.t("salawat"), L10n.num(salawatToday),
             L10n.t("salawatSlideSub"), L10n.t("prayOnHim"),
             [Theme.gold, Theme.hex(0x8a, 0x64, 0x14)],
             { salawatLocalDay = HomeData.todayKey; salawatLocal = freshSalawatCount + 1 })
        ]
    }
    private var logicalIndex: Int {
        let count = slides.count
        return count > 0 ? ((carouselIndex ?? 0) % count + count) % count : 0
    }
    private func go(to target: Int) {
        // Refused during the wrap reset: a dot/arrow tap then
        // would scroll backwards through every slide or fight
        // the snap. The reset lands within ~.55s.
        guard !wrapResetting else { return }
        carouselReset += 1
        // Sitting on the duplicate first slide (reset somehow
        // not pending): snap to the real first slide first so
        // any target is reached moving forward, never by
        // sweeping backwards from the duplicate.
        if carouselIndex == slides.count {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { carouselIndex = 0 }
            if target == 0 { return }
        }
        if MotionPrefs.on("motionCarousel") {
            withAnimation(.easeInOut(duration: 0.45)) { carouselIndex = target }
        } else { carouselIndex = target }
    }
    /// One step forward, onto the duplicate first slide at the
    /// wrap; the onChange snap then resets without animation.
    private func advanceForward() {
        let count = slides.count
        guard count > 1 else { return }
        let current = carouselIndex ?? 0
        go(to: current >= count ? 1 : current + 1)
    }

    var body: some View {
        let slides = self.slides
        let displayed = slides + Array(slides.prefix(1))
        return VStack(spacing: 4) {
            HStack {
                Text(L10n.t("todayCards")).font(AppFont.ui(size: 18, weight: .semibold)).foregroundStyle(ink)
                Spacer()
                carouselArrow(L10n.isRTL ? "chevron.right" : "chevron.left", L10n.t("prevWord")) {
                    go(to: max(0, (carouselIndex ?? 0) - 1))
                }
                carouselArrow(L10n.isRTL ? "chevron.left" : "chevron.right", L10n.t("nextWord")) {
                    advanceForward()
                }
            }
            .padding(.bottom, 6)
            GeometryReader { geo in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(displayed.enumerated()), id: \.offset) { idx, slide in
                            VStack(alignment: .leading, spacing: 0) {
                                Text(slide.cap).font(AppFont.ui(size: 12.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.82))
                                Text(slide.big).font(AppFont.quran(size: 24))
                                    .contentTransition(MotionPrefs.rolling
                                                       ? .numericText() : .identity)
                                    .animation(MotionPrefs.rolling
                                               ? .timingCurve(0.32, 0.9, 0.3, 1, duration: 0.32)
                                               : nil, value: slide.big)
                                    .foregroundStyle(.white)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.top, 8).padding(.bottom, 4)
                                Text(slide.sub).font(AppFont.ui(size: 13.5))
                                    .foregroundStyle(.white.opacity(0.85)).lineLimit(2)
                                    .minimumScaleFactor(0.8)
                                Spacer(minLength: 8)
                                Button(action: slide.act) {
                                    Text(slide.btn).font(AppFont.ui(size: 13.5, weight: .bold))
                                        .padding(.horizontal, 20)
                                        .frame(minHeight: 44)
                                        .background(.white.opacity(0.92))
                                        .foregroundStyle(Theme.emeraldDeep)
                                        .clipShape(Capsule())
                                        .contentShape(Capsule())
                                }
                                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                            }
                            .padding(18)
                            .frame(width: geo.size.width * 0.86, height: 206, alignment: .leading)
                            .background(
                                ZStack(alignment: .bottomTrailing) {
                                    LinearGradient(colors: slide.colors,
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                                    Circle().stroke(.white.opacity(0.12), lineWidth: 20)
                                        .frame(width: 120, height: 120).offset(x: 34, y: 44)
                                })
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                            .id(idx)
                            // The duplicate wrap slide is visual only
                            // for VoiceOver (same content as slide 1).
                            .accessibilityHidden(idx >= slides.count)
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.horizontal, 2).padding(.vertical, 2)
                }
                .scrollTargetBehavior(.viewAligned) // card-width aligned, no paging drift (build 99)
                .scrollPosition(id: $carouselIndex)
                // No drag during the wrap reset (build 97).
                .scrollDisabled(wrapResetting)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { _ in
                            if !carouselDragging { carouselDragging = true }
                        }
                        .onEnded { _ in
                            carouselDragging = false
                            carouselReset += 1
                        })
            }
            .frame(height: 214)
            .clipped()
            HStack(spacing: 0) {
                ForEach(0..<slides.count, id: \.self) { i in
                    Button { go(to: i) } label: {
                        Capsule().fill(i == logicalIndex ? Theme.gold : Theme.line(scheme))
                            .frame(width: i == logicalIndex ? 22 : 7, height: 7)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.18))
                    .accessibilityLabel("\(L10n.t("cardWord")) \(L10n.num(i + 1))")
                    .accessibilityAddTraits(i == logicalIndex ? [.isSelected] : [])
                }
            }
            .animation(MotionPrefs.on("motionCarousel") ? .easeInOut(duration: 0.25) : nil, value: logicalIndex)
        }
        .scrollVisibilityGate($carouselVisible)
        .onChange(of: carouselIndex) { _, value in
            // Landed on the duplicate first slide: enter the
            // guarded wrap reset; the task below snaps to the
            // real first slide with no animation once the
            // forward scroll settles (never a backwards sweep,
            // dots already read logical index 0).
            if value == slides.count { wrapResetting = true }
        }
        .task(id: wrapResetting) {
            guard wrapResetting else { return }
            try? await Task.sleep(nanoseconds: 550_000_000)
            // A finger already down when the duplicate landed
            // may hold carouselDragging (scrollDisabled can
            // swallow its onEnded): wait briefly, then force
            // the snap anyway — never stick on the duplicate.
            var waited = 0.0
            while carouselDragging && waited < 1.2 && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 150_000_000)
                waited += 0.15
            }
            guard !Task.isCancelled else { return }
            carouselDragging = false
            if carouselIndex == slides.count {
                var t = Transaction(); t.disablesAnimations = true
                withTransaction(t) { carouselIndex = 0 }
            }
            wrapResetting = false
            carouselReset += 1
        }
        .task(id: salawatLocal) {
            guard let value = salawatLocal else { return }
            try? await Task.sleep(nanoseconds: 800_000_000)
            if Task.isCancelled { return }
            // Merge-max: never overwrite a newer adhkar count;
            // date-keyed so yesterday never carries over.
            let stored = UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
                ? UserDefaults.standard.integer(forKey: "salawatCount") : 0
            UserDefaults.standard.set(HomeData.todayKey, forKey: "salawatDate")
            UserDefaults.standard.set(max(stored, value), forKey: "salawatCount")
            WidgetSync.sync()
            // Saved: drop the local shadow so the slide reads
            // the stored count fresh from now on (build 98).
            if salawatLocal == value { salawatLocal = nil }
        }
        .onChange(of: carouselVisible) { _, visible in
            // Returning to the carousel: if the stored count
            // moved past the local one (or the day rolled
            // over), the stale local no longer shadows it.
            if visible, let local = salawatLocal,
               storedSalawat >= local {
                salawatLocal = nil
            }
        }
        .onDisappear {
            if let value = salawatLocal {
                let stored = UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
                    ? UserDefaults.standard.integer(forKey: "salawatCount") : 0
                UserDefaults.standard.set(HomeData.todayKey, forKey: "salawatDate")
                UserDefaults.standard.set(max(stored, value), forKey: "salawatCount")
            }
        }
        // Auto-advance pauses offscreen, while dragging, under a
        // sheet/intro, and the timer restarts after any manual
        // interaction (arrows, dots, swipe).
        .task(id: "\(pageActivation)-\(pageIsActive)-\(carouselVisible)-\(carouselDragging)-\(carouselReset)-\(carouselMotion)-\(reduceAll)-\(systemReduce)") {
            guard pageIsActive, carouselVisible, !carouselDragging,
                  MotionPrefs.on("motionCarousel") else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 6_500_000_000)
                if Task.isCancelled { break }
                guard MotionPrefs.on("motionCarousel") else { return }
                if wrapResetting { continue }
                if MotionPrefs.presentedDepth > 0 {
                    await MotionPrefs.waitWhileSheetPresented(ownDepth: 0)
                    continue
                }
                advanceForward()
            }
        }
    }

    private func carouselArrow(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(AppFont.ui(size: 14, weight: .semibold))
                .foregroundStyle(dark ? Theme.emeraldText(.dark) : Theme.emerald2)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .background(Theme.card(scheme)).clipShape(Circle())
                .overlay(Circle().stroke(Theme.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .accessibilityLabel(label)
    }
}

/// TripleCrescent (Theme.swift) with real on-screen gating
/// (build 98): the crescent already paused under a sheet, but
/// kept swaying while scrolled off screen. Feeding it
/// pageIsActive == false off screen pauses its loop through
/// its own gate; the crescent itself still renders at rest.
private struct VisibleCrescent: View {
    var body: some View { TripleCrescent() }
}

/// Build 106: single home cards scroll-reveal whole; grouped
/// cards (grids) reveal their sub-cards individually instead.
struct HomeCardReveal: ViewModifier {
    let grouped: Bool
    let index: Int
    let key: String
    func body(content: Content) -> some View {
        if grouped { content }
        else { content.scrollReveal(index, key: key) }
    }
}
