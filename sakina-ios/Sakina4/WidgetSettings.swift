import SwiftUI
import WidgetKit

/// مزامنة إعدادات الويدجت عبر App Group، مع بديل آمن لو انقطعت المشاركة بالتوقيع المجاني:
/// الويدجت يحسب بنفسه على الافتراضي بدل عرض بيانات وهمية.
enum WidgetSync {
    /// Build 98: AltStore/SideStore free-team resigning grants
    /// a team-suffixed group and publishes it as ALTAppGroups
    /// in Info.plist; resolve that first (widget side does the
    /// same), literal group as fallback.
    static var appGroup: String {
        // Unified resolver (build 102, BIG7): app, widget
        // and L10n all take the first group.* entry (array
        // or string form) — picking different entries split
        // the shared container after a resign.
        if let groups = Bundle.main.object(
            forInfoDictionaryKey: "ALTAppGroups") as? [String],
           let first = groups.first(where: { $0.hasPrefix("group.") }) {
            return first
        }
        if let group = Bundle.main.object(
            forInfoDictionaryKey: "ALTAppGroups") as? String,
           group.hasPrefix("group.") {
            return group
        }
        return "group.com.dx.sakina"
    }
    /// True only when this build's signing actually grants the App
    /// Group container. UserDefaults(suiteName:) is non-nil even
    /// without the entitlement, so it cannot detect the cut;
    /// containerURL can. Unsigned/free-signed builds usually lose
    /// the group — the page says so instead of promising sync.
    static var isShared: Bool {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup) != nil
    }
    private static var lastSync = Date.distantPast
    /// Reset generation (build 98 BIG3): a deferred sync
    /// scheduled before a full reset used to fire 1.2s later
    /// and re-write the (pre-reset / default) data into the
    /// App Group the reset had just cleared, reviving it in
    /// widgets. Every deferred/direct sync captures the
    /// generation at call time; resetToDefault bumps it, and
    /// a captured generation that no longer matches is dropped.
    private static var generation = 0
    private static var pendingGeneration: Int? = nil
    private static let lock = NSLock()
    /// Serializes the sync body itself (build 97): lastSync was
    /// read/written unlocked and concurrent syncs from counter
    /// bursts interleaved App Group writes, so a stale pass
    /// could land after a newer one. Separate from `lock` so
    /// the throttled path can call syncDeferred() without
    /// deadlocking on a non-recursive lock.
    private static let syncLock = NSLock()

    /// Deferred + coalesced: entering the section must never block the
    /// navigation push on App Group writes / timeline reloads.
    static func syncDeferred() {
        lock.lock()
        let captured = generation
        lock.unlock()
        syncDeferred(generation: captured)
    }

    private static func syncDeferred(generation captured: Int) {
        lock.lock()
        // Coalesce only within the same generation: a deferred
        // sync queued before a reset must not block (or be
        // mistaken for) one queued after it. A stale captured
        // generation (throttled path racing a reset) is dropped
        // outright instead of re-capturing the new generation.
        guard captured == generation,
              pendingGeneration != generation else {
            lock.unlock(); return
        }
        pendingGeneration = captured
        lock.unlock()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            lock.lock()
            if pendingGeneration == captured {
                pendingGeneration = nil
            }
            let current = generation
            lock.unlock()
            // Reset landed while deferred: drop, never revive.
            // Pass the captured generation on so a reset landing
            // between this check and sync() still drops it.
            guard captured == current else { return }
            sync(force: false, generation: captured)
        }
    }

    static func sync(force: Bool = false) {
        lock.lock()
        let captured = generation
        lock.unlock()
        sync(force: force, generation: captured)
    }

    private static func sync(force: Bool, generation captured: Int) {
        syncLock.lock()
        // A sync call that was blocked on syncLock while a
        // reset ran must not write after the reset's clear.
        lock.lock()
        let stillCurrent = captured == generation
        lock.unlock()
        guard stillCurrent else { syncLock.unlock(); return }
        // Throttled, but never dropped: a counter burst inside the
        // window schedules one trailing sync with the final value.
        if !force, Date().timeIntervalSince(lastSync) < 1.5 {
            syncLock.unlock()
            // Captured generation, not a fresh one: a reset that
            // landed while this call held syncLock must not let
            // the trailing sync re-capture post-reset state.
            syncDeferred(generation: captured)
            return
        }
        lastSync = Date()
        defer { syncLock.unlock() }
        // Recompute + publish the adhkar count first: standard
        // defaults stay correct even if the App Group is cut by
        // free signing, and a new day resets the count to 0.
        let adhkarDone = DhikrCounts.publishDoneCount()
        guard let group = UserDefaults(suiteName: appGroup) else { return }
        let standard = UserDefaults.standard
        let city = Prefs.city
        group.set(city.name, forKey: "sakina.cityName")
        group.set(city.latitude, forKey: "sakina.latitude")
        group.set(city.longitude, forKey: "sakina.longitude")
        // Current city zone on EVERY sync (build 92): a zone written
        // once at pick time went stale when the city/travel changed.
        group.set(city.timeZone.identifier, forKey: "sakina.timeZoneID")
        group.set(standard.string(forKey: "method") ?? CalculationMethod.egyptian.rawValue, forKey: "sakina.method")
        group.set(standard.string(forKey: "madhab") ?? AsrMadhab.standard.rawValue, forKey: "sakina.madhab")
        // Clamped exactly like Prefs.calculator (MED6): an
        // out-of-range stored value made widget times diverge
        // from the app, which clamps to -30...30.
        group.set(max(-30, min(30, standard.integer(forKey: "minuteAdjust"))),
                  forKey: "sakina.minuteAdjust")
        group.set(standard.string(forKey: "widgetFace") ?? "strong", forKey: "sakina.widgetFace")
        group.set(standard.string(forKey: "widgetStyle") ?? "emerald", forKey: "sakina.widgetStyle")
        group.set(max(0, standard.integer(forKey: "tasbeehCount")), forKey: "sakina.tasbeehCount")
        group.set(max(0, standard.integer(forKey: "tasbeehTotal")), forKey: "sakina.tasbeehTotal")
        // User's own tasbeeh goal for the widget ring (was fixed 33).
        let goal = standard.object(forKey: "tasbeehTarget") as? Int ?? 33
        group.set(max(1, goal), forKey: "sakina.tasbeehGoal")
        // Explicit language only: writing the resolved device
        // language froze it in the widget. No explicit choice =
        // remove the key so the widget follows the device live.
        let explicit = standard.string(forKey: "language") ?? ""
        if L10n.supported.contains(explicit) || explicit == "device" {
            group.set(explicit, forKey: "sakina.language")
        } else {
            // No explicit choice = Arabic default, written
            // explicitly so the widget matches the app even
            // on an English device (build 99).
            group.set("ar", forKey: "sakina.language")
        }
        let today = HomeData.todayKey
        group.set(standard.string(forKey: "salawatDate") == today ? standard.integer(forKey: "salawatCount") : 0, forKey: "sakina.salawatCount")
        group.set(today, forKey: "sakina.salawatDate")
        group.set(max(0, standard.integer(forKey: "khatmaPagesTotal")), forKey: "sakina.khatmaPages")
        group.set(adhkarDone, forKey: "sakina.adhkarDone")
        group.set(today, forKey: "sakina.adhkarDoneDate")
        // ALL adhkar sections (build 92): the 6 main categories plus
        // waking/home/mosque/travel, which DhikrCounts does not count.
        // Same completion rule: every item at/above its target today.
        let extra = ["waking", "home", "mosque", "travel"].filter {
            DhikrCounts.isComplete($0)
        }.count
        group.set(adhkarDone + extra, forKey: "sakina.adhkarDoneTotal")
        group.set(DhikrCounts.allCategories.count,
                  forKey: "sakina.adhkarSectionsTotal")
        group.set(today, forKey: "sakina.adhkarDoneTotalDate")
        // Sync stamp: widgets surface a stale-data note instead
        // of silently showing old counters/city forever.
        group.set(Date().timeIntervalSince1970, forKey: "sakina.syncedAt")
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// After a full data reset (build 97): clear the App Group
    /// and reload, WITHOUT writing defaults + a fresh sync
    /// stamp — that presented reset defaults (Cairo etc.) to
    /// widgets as synced user data. An empty group makes the
    /// widgets show their honest default-data note until the
    /// next real sync. Serialized with sync() so an in-flight
    /// pass cannot re-write after the clear; lastSync resets
    /// so the next real sync is not throttled away.
    static func resetToDefault() {
        // Bump FIRST (BIG3): any deferred sync, throttled
        // trailing sync, or sync blocked on syncLock that
        // captured the old generation now drops instead of
        // reviving data after the clear below.
        lock.lock()
        generation += 1
        pendingGeneration = nil
        lock.unlock()
        syncLock.lock()
        defer { syncLock.unlock() }
        if let group = UserDefaults(suiteName: appGroup) {
            for key in Array(group.dictionaryRepresentation().keys) {
                group.removeObject(forKey: key)
            }
        }
        lastSync = .distantPast
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// قسم الويدجت — نسخ كامل من قسم الموقع: وجهتا «الهدوء»/«الأقوى»،
/// معاينة حية بمواقيت مدينة المستخدم وعدّاده الحقيقي، مقارنة، قائمة
/// كل الويدجت وخطوات الإضافة. الاختيار هنا يغيّر الويدجت الفعلية عبر
/// App Group + reloadAllTimelines في WidgetSync.
struct WidgetPage: View {
    @AppStorage("widgetFace") private var face = "strong"
    @AppStorage("widgetStyle") private var style = "emerald"
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var previewTab = "strong"     // calm | strong
    @State private var screenTab = "home"        // home | lock
    @State private var appearanceTab = ""        // "" = حسب الجهاز، light | dark
    @State private var highlight: String? = nil
    @State private var selectedWidget = "prayer"
    @State private var appeared = false
    /// Preview data loaded ONCE per appearance (build 94): body
    /// previously re-read UserDefaults, recomputed prayer maths and
    /// recounted adhkar sections on every render pass (the adhkar
    /// count alone ran 3x per pass). Counters cannot change while
    /// this page is open, so a snapshot is exact, not stale.
    struct PreviewSnapshot {
        let nextPrayer: Prayer
        let nextTime: Date
        let today: DayPrayerTimes
        let cityName: String
        let tasbeehCount: Int
        let tasbeehTotal: Int
        let adhkarDone: Int
        let adhkarTotal: Int
        let salawat: Int
        let khatmaPages: Int
        static func load() -> PreviewSnapshot {
            let standard = UserDefaults.standard
            let next = PrayerDayCache.nextAndPrevious(at: Date()).next
            let done = DhikrCounts.completedCategoryCount
                + ["waking", "home", "mosque", "travel"].filter {
                    DhikrCounts.isComplete($0)
                }.count
            return PreviewSnapshot(
                nextPrayer: next.0, nextTime: next.1,
                today: PrayerDayCache.times(on: Date()),
                cityName: Prefs.city.name,
                tasbeehCount: max(0, standard.integer(forKey: "tasbeehCount")),
                tasbeehTotal: max(0, standard.integer(forKey: "tasbeehTotal")),
                adhkarDone: done,
                adhkarTotal: DhikrCounts.allCategories.count,
                salawat: standard.string(forKey: "salawatDate")
                    == HomeData.todayKey
                    ? max(0, standard.integer(forKey: "salawatCount")) : 0,
                khatmaPages: max(0, standard.integer(
                    forKey: "khatmaPagesTotal")))
        }
    }
    @State private var snapshot = PreviewSnapshot.load()

    private var previewScheme: ColorScheme {
        appearanceTab == "light" ? .light : appearanceTab == "dark" ? .dark : scheme
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    header.revealOnAppear(0, key: "widget-header")
                    if !WidgetSync.isShared { appGroupBanner }
                    else if let note = staleSyncNote {
                        staleBanner(note)
                    }
                    faceChooser.revealOnAppear(1, key: "widget-face")
                    // Build 86 (Dx verdict 85: page opened, no widgets
                    // visible): the widget list is FIRST and always
                    // visible; preview below it auto-mounts.
                    allWidgetsHeader.scrollReveal(2, key: "widget-list-head")
                    widgetRows(proxy)
                    stageControls.scrollReveal(3, key: "widget-stage-controls")
                    stageArea.id("widgetStage")
                        .scrollReveal(4, key: "widget-stage")
                    addSteps.scrollReveal(5, key: "widget-steps")
                }
                .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 124)
                .scrollReporter17()
            }
            .overlay(alignment: .top) { ScrollProgressOverlay() }
            .scrollProgressTracking()
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("الويدجت", "widgetSection"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            snapshot = PreviewSnapshot.load()
            previewTab = face
            guard !appeared else { return }
            if MotionPrefs.entrance {
                DispatchQueue.main.async {
                    withAnimation(MotionPrefs.entranceCurve) { appeared = true }
                }
            } else { appeared = true }
        }
        .onChange(of: face) { _, new in WidgetSync.syncDeferred(); _ = new }
        .onChange(of: style) { _, _ in WidgetSync.syncDeferred() }
    }

    // MARK: Header + face chooser

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("◆").font(AppFont.ui(size: 20)).foregroundStyle(Theme.goldText(scheme))
                Text(setText("ويدجت سكينة", "sakinaWidgetsWord"))
                    .font(AppFont.ui(size: 28, weight: .bold))
            }
            Text(setTextFmt("معاينة تفاعلية لوجهتي الويدجت. الواجهة المختارة دلوقتي «\(face == "calm" ? "الهدوء" : "الأقوى")» هي اللي بتظهر على الويدجت الفعلي على شاشتك — بمواقيت مدينتك \(CityNames.display(snapshot.cityName)) وعدّاد للصلاة القادمة. إضافة الويدجت من الشاشة الرئيسية بالضغط المطوّل.", "widgetPreviewLong", "\(face == "calm" ? setText("الهدوء", "widgetCalm") : setText("الأقوى", "widgetStrong"))", "\(CityNames.display(snapshot.cityName))"))
                .font(.subheadline).foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Honest fallback notice: without the App Group the installed
    /// widgets cannot receive city/counters/face/style.
    private var appGroupBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.goldText(scheme))
            Text(L10n.t("appGroupUnavailable"))
                .font(AppFont.ui(size: 13))
                .foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(SetPal.gold.opacity(0.55), lineWidth: 1))
    }

    /// Stale-sync warning (build 97): the page preview is live
    /// app data, but the installed widgets read the App Group —
    /// when that copy is missing a stamp, over a day old, or
    /// from a previous city-day, say so here instead of letting
    /// the preview imply the widgets are current. Same rule as
    /// the widget's own dataNote.
    private var staleSyncNote: String? {
        let group = UserDefaults(suiteName: WidgetSync.appGroup)
        guard group?.string(forKey: "sakina.cityName") != nil else {
            return L10n.t("widgetDefaultNote")
        }
        guard let synced = group?.object(forKey: "sakina.syncedAt")
            as? Double, synced > 0 else {
            return L10n.t("widgetStaleNote")
        }
        let syncedDate = Date(timeIntervalSince1970: synced)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Prefs.city.timeZone
        if Date().timeIntervalSince(syncedDate) > 86_400
            || !cal.isDate(syncedDate, inSameDayAs: Date()) {
            return L10n.t("widgetStaleNote")
        }
        return nil
    }

    private func staleBanner(_ note: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.goldText(scheme))
            VStack(alignment: .leading, spacing: 4) {
                Text(note)
                    .font(AppFont.ui(size: 13, weight: .semibold))
                    .foregroundStyle(SetPal.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    WidgetSync.sync(force: true)
                    snapshot = PreviewSnapshot.load()
                    toastCenterOpt?.show(L10n.t("doneWord"),
                                         icon: "arrow.triangle.2.circlepath")
                } label: {
                    Text(biText("مزامنة دلوقتي", "Sync now"))
                        .font(AppFont.ui(size: 13, weight: .bold))
                        .foregroundStyle(Theme.emeraldText(scheme))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            }
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(SetPal.gold.opacity(0.55), lineWidth: 1))
    }

    private var faceChooser: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(setText("واجهة الويدجت الفعلية على شاشتك — اضغط للتبديل", "widgetFacePreviewTap"))
                .font(AppFont.ui(size: 14, weight: .bold)).foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: 12) {
                faceCard(id: "calm", number: L10n.num(1), title: setText("الهدوء", "widgetCalm"),
                         desc: setText("بطاقات بيضاء بسيطة وواضحة، إحساس طبيعي زي ويدجت آيفون",
                                       "calmWidgetDesc2"), dark: false)
                faceCard(id: "strong", number: L10n.num(2), title: setText("الأقوى", "widgetStrong"),
                         desc: setText("قوس شمس حي وبطاقات زمردية وذهبية، حضور أقوى على الشاشة",
                                       "strongWidgetDesc2"), dark: true)
            }
        }
    }

    private func faceCard(id: String, number: String, title: String,
                          desc: String, dark: Bool) -> some View {
        let selected = face == id
        return Button {
            face = id
            previewTab = id
            haptic(true)
            toastCenterOpt?.show(setTextFmt("اخترت «\(title)» للمعاينة على الشاشتين", "choseFacePreview", "\(title)"),
                        icon: "rectangle.on.rectangle.angled.fill")
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(dark
                              ? AnyShapeStyle(LinearGradient(
                                  colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                           SetPal.hex(0x03, 0x21, 0x17)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing))
                              : AnyShapeStyle(LinearGradient(
                                  colors: [SetPal.hex(0xe9, 0xf0, 0xe0),
                                           SetPal.hex(0xf7, 0xef, 0xdb)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)))
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(dark ? Color.white.opacity(0.25) : Color.white)
                            .frame(height: 16)
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 5)
                                .fill(dark ? SetPal.gold.opacity(0.55) : Color.white)
                                .frame(height: 22)
                            RoundedRectangle(cornerRadius: 5)
                                .fill(dark ? Color.white.opacity(0.18) : Color.white)
                                .frame(height: 22)
                        }
                        RoundedRectangle(cornerRadius: 5)
                            .fill(dark ? Color.white.opacity(0.18) : Color.white)
                            .frame(height: 14)
                    }
                    .padding(10)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(AppFont.ui(size: 12, weight: .heavy)).foregroundStyle(.white)
                            .frame(width: 27, height: 27)
                            .background(SetPal.emerald2).clipShape(Circle())
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(minHeight: 74)
                Text("\(number) — \(title)").font(AppFont.ui(size: 16, weight: .bold))
                    .foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.8)
                Text(desc).font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(selected
                     ? (id == "strong"
                        ? setText("الافتراضية — مختارة للمعاينة", "defaultChosenPreview")
                        : setText("مختارة للمعاينة", "chosenForPreview"))
                     : setText("اخترها", "chooseItFem"))
                    .font(AppFont.ui(size: 12, weight: .bold))
                    .foregroundStyle(selected ? SetPal.emerald2
                                     : SetPal.muted(scheme))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(selected ? SetPal.emerald2.opacity(0.14)
                                : SetPal.line(scheme).opacity(0.5))
                    .clipShape(Capsule())
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(selected ? SetPal.emerald2
                        : SetPal.line(scheme),
                        lineWidth: 2))
            .shadow(color: selected ? SetPal.emerald2.opacity(0.25) : .clear,
                    radius: 8, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .animation(MotionPrefs.anim("motionPress", MotionPrefs.pressCurve), value: selected)
        .accessibilityLabel("\(title). \(desc)")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    // MARK: Stage controls

    private var stageControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(setText("شوفها على الشاشة", "seeItOnScreen"))
                .font(AppFont.ui(size: 18, weight: .bold))
            segmented(options: [("calm", setText("الهدوء كاملة", "calmFull"), L10n.num(1)),
                                ("strong", setText("الأقوى كاملة", "strongFull"), L10n.num(2)),
],
                      selection: $previewTab) { value in
                if value == "calm" || value == "strong" { face = value }
            }
            segmented(options: [("home", setText("الشاشة الرئيسية", "homeScreenWord"), nil),
                                ("lock", setText("شاشة القفل", "lockScreenWord"), nil)],
                      selection: $screenTab)
            segmented(options: [("", setText("حسب الجهاز", "followDevice"), nil),
                                ("light", setText("فاتح", "light"), nil),
                                ("dark", setText("داكن", "dark"), nil)],
                      selection: $appearanceTab)
            Text(setText("المظهر هنا للمعاينة فقط — الويدجت الفعلية تتبع مظهر جهازك.",
                         "widgetPreviewOnlyNote"))
                .font(AppFont.ui(size: 12)).foregroundStyle(SetPal.muted(scheme))
            if previewTab == "strong" {
                styleRow
            }
        }
    }

    /// Lightweight REAL preview (build 88): every card shows the
    /// user's actual data — next prayer + countdown, adhkar done,
    /// Hijri date, tasbeeh — in the chosen face/style/appearance.
    /// No qibla card: there is no qibla widget. The tapped row's
    /// widget is shown large on top. No TimelineView stage (the
    /// heavy phone preview crashed the section in build 86).
    /// Appearance control drives the preview in BOTH faces: the
    /// strong face keeps its emerald/gold identity in light mode
    /// (pale emerald card, dark text) instead of forcing dark.
    private var previewDark: Bool {
        previewScheme == .dark
    }
    @ViewBuilder private var stageArea: some View {
        VStack(alignment: .leading, spacing: 12) {
            selectedWidgetCard
            if screenTab == "lock" {
                lockPreviewRow
            } else {
                HStack(spacing: 12) {
                    lightWidgetCard(title: setText("الصلاة القادمة", "nextPrayer"),
                                    symbol: "moon.stars.fill",
                                    value: nextPrayerLine, detail: countdownLine)
                    lightWidgetCard(title: setText("أذكار اليوم", "todaysAdhkar"),
                                    symbol: "sparkles",
                                    value: dhikrLabel, detail: adhkarLabel)
                }
                HStack(spacing: 12) {
                    lightWidgetCard(title: setText("التاريخ الهجري", "hijriDateWord"),
                                    symbol: "calendar",
                                    value: Fmt.hijri(Date()), detail: Fmt.gregorian(Date()))
                    lightWidgetCard(title: setText("السبحة", "tasbeeh"),
                                    symbol: "circle.grid.cross.fill",
                                    value: L10n.num(snapshot.tasbeehCount),
                                    detail: setTextFmt("المجموع \(L10n.num(snapshot.tasbeehTotal))", "totalFmt", "\(L10n.num(snapshot.tasbeehTotal))"))
                }
            }
        }
        .animation(MotionPrefs.anim("motionEntrance", MotionPrefs.entranceCurve), value: selectedWidget)
        .animation(MotionPrefs.anim("motionEntrance", MotionPrefs.entranceCurve), value: screenTab)
        .animation(MotionPrefs.anim("motionEntrance", MotionPrefs.entranceCurve), value: previewTab)
        .animation(MotionPrefs.anim("motionEntrance", MotionPrefs.entranceCurve), value: appearanceTab)
    }

    private var nextPrayerLine: String {
        "\(snapshot.nextPrayer.localizedName) · \(Fmt.time(snapshot.nextTime))"
    }
    private var countdownLine: String {
        "\(setText("متبقي", "remaining")) \(Fmt.countdown(snapshot.nextTime.timeIntervalSince(Date()))) — \(CityNames.display(snapshot.cityName))"
    }
    private var dhikrLabel: String {
        // City-zone hour, not device hour (build 94).
        let hour = CityDay.gregorian.component(.hour, from: Date())
        return hour < 12 ? setText("أذكار الصباح", "morningAdhkar")
                         : setText("أذكار المساء", "eveningAdhkar")
    }
    private var adhkarLabel: String {
        setTextFmt("أنجزت \(L10n.num(snapshot.adhkarDone))/\(L10n.num(snapshot.adhkarTotal)) أقسام اليوم",
                   "completedSectionsToday",
                   "\(L10n.num(snapshot.adhkarDone))/\(L10n.num(snapshot.adhkarTotal))")
    }
    /// The installed verse/dhikr widgets rotate five fixed texts by
    /// city-zone day-of-year (WFmt in SakinaWidgets); the preview
    /// must show that same rotation, not HomeData's mushaf verse /
    /// full dhikr pool, or preview != widget (build 94).
    private var widgetDayIndex: Int {
        (CityDay.gregorian.ordinality(of: .day, in: .year, for: Date()) ?? 1) % 5
    }
    private var widgetVerse: (String, String) {
        let verses = ["﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾",
                      "﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾",
                      "﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾",
                      "﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾",
                      "﴿فَاذْكُرُونِي أَذْكُرْكُمْ﴾"]
        return (verses[widgetDayIndex],
                L10n.t("verseRef\(widgetDayIndex + 1)"))
    }
    private var widgetDhikr: String {
        ["سبحان الله", "الحمد لله", "الله أكبر", "أستغفر الله",
         "لا إله إلا الله"][widgetDayIndex]
    }

    /// The widget tapped in «كل الويدجت», shown with its real data.
    @ViewBuilder private var selectedWidgetCard: some View {
        let dark = previewDark
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: widgetSymbol(selectedWidget))
                    .font(AppFont.ui(size: 18, weight: .bold))
                    .foregroundStyle(dark ? SetPal.gold2 : SetPal.hex(0x0e, 0x6b, 0x4f))
                Text(widgetName(selectedWidget))
                    .font(AppFont.ui(size: 16, weight: .bold))
                    .foregroundStyle(dark ? .white : Theme.ink(.light))
                Spacer()
                Text(setText("معاينة", "previewWord"))
                    .font(AppFont.ui(size: 11, weight: .bold))
                    .foregroundStyle(dark ? SetPal.gold2 : SetPal.gold)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(SetPal.gold.opacity(0.16)).clipShape(Capsule())
            }
            if selectedWidget == "prayer" && previewTab == "strong" {
                SunArcPreview(today: snapshot.today,
                              now: Date(),
                              next: snapshot.nextPrayer,
                              dark: dark)
                    .frame(height: 84)
            }
            Text(widgetValue(selectedWidget))
                .font(AppFont.ui(size: 20, weight: .bold))
                .foregroundStyle(dark ? .white : Theme.ink(.light))
                .fixedSize(horizontal: false, vertical: true)
            Text(widgetDetail(selectedWidget))
                .font(AppFont.ui(size: 13))
                .foregroundStyle(dark ? Color.white.opacity(0.78) : SetPal.muted(previewScheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground(dark: dark))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(SetPal.gold.opacity(0.55), lineWidth: 1.5))
        .id(selectedWidget)
    }

    private func cardBackground(dark: Bool) -> Color {
        if previewTab == "strong" {
            switch style {
            case "blackGold":
                return dark ? .black : SetPal.hex(0xf7, 0xef, 0xdb)
            case "glass":
                return dark ? SetPal.hex(0x14, 0x3d, 0x33)
                            : SetPal.hex(0xe6, 0xf0, 0xe8)
            default: // emerald
                return dark ? SetPal.hex(0x03, 0x21, 0x17)
                            : SetPal.hex(0xdf, 0xf2, 0xe8)
            }
        }
        return dark ? SetPal.hex(0x10, 0x24, 0x1c) : .white
    }

    private func widgetSymbol(_ id: String) -> String {
        ["prayer": "sun.max.fill", "ayah": "book.fill",
         "dhikr": "hands.sparkles.fill", "adhkar": "sparkles",
         "tasbeeh": "circle.grid.cross.fill", "hijri": "calendar",
         "whiteDays": "moon.stars.fill", "khatma": "book.pages.fill",
         "salawat": "heart.fill"][id] ?? "rectangle.on.rectangle.angled.fill"
    }
    private func widgetName(_ id: String) -> String {
        switch id {
        case "ayah": return setText("آية اليوم", "verseOfDay")
        case "dhikr": return setText("ذكر اليوم", "dhikrOfDayW")
        case "adhkar": return setText("أذكار اليوم", "todaysAdhkar")
        case "tasbeeh": return setText("السبحة", "tasbeeh")
        case "hijri": return setText("التاريخ الهجري", "hijriDateWord")
        case "whiteDays": return setText("الأيام البيض", "whiteDaysW")
        case "khatma": return setText("تقدم الختمة", "khatmaProgressShort")
        case "salawat": return setText("الصلاة على النبي ﷺ", "salawat")
        default: return setText("الصلاة القادمة ومواقيت اليوم", "nextPrayerTodayTimes")
        }
    }
    private func widgetValue(_ id: String) -> String {
        switch id {
        case "ayah": return widgetVerse.0
        case "dhikr": return widgetDhikr
        case "adhkar": return adhkarLabel
        case "tasbeeh": return L10n.num(snapshot.tasbeehCount)
        case "hijri": return Fmt.hijri(Date())
        case "whiteDays":
            // Same count the installed widget shows, including
            // across the month boundary (was "next month" vague).
            let day = HomeData.hijriDay()
            return (13...15).contains(day) ? L10n.t("whiteDaysToday")
                : "\(L10n.t("whiteDaysAfter")) \(L10n.num(HomeData.daysToWhiteDays())) \(L10n.t("daysWord"))"
        case "khatma":
            return "\(L10n.num(min(604, snapshot.khatmaPages))) / \(L10n.num(604))"
        case "salawat": return L10n.num(snapshot.salawat)
        default: return nextPrayerLine
        }
    }
    private func widgetDetail(_ id: String) -> String {
        switch id {
        case "ayah": return widgetVerse.1
        case "dhikr", "adhkar": return adhkarLabel
        case "tasbeeh": return setTextFmt("المجموع \(L10n.num(snapshot.tasbeehTotal))", "totalFmt", "\(L10n.num(snapshot.tasbeehTotal))")
        case "hijri": return Fmt.gregorian(Date())
        case "whiteDays": return setText("١٣ و١٤ و١٥ من الشهر الهجري", "whiteDaysDatesShort")
        case "khatma":
            return L10n.percent(min(604, snapshot.khatmaPages) * 100 / 604)
        case "salawat": return setText("صلواتك اليوم", "yourSalawatToday")
        default: return countdownLine
        }
    }

    /// Lock-screen accessory preview: real next prayer / Hijri /
    /// tasbeeh circles, like the installed accessory widgets.
    private var lockPreviewRow: some View {
        // Lock preview follows the appearance control too (it was
        // hardcoded dark): light = pale wallpaper tint + dark text,
        // in both faces; strong keeps the gold ring, calm emerald.
        let dark = previewDark
        return HStack(spacing: 14) {
            lockCircle(symbol: "moon.fill",
                       value: Fmt.countdown(snapshot.nextTime.timeIntervalSince(Date())),
                       label: snapshot.nextPrayer.localizedName, dark: dark)
            lockCircle(symbol: "circle.grid.cross.fill",
                       value: L10n.num(snapshot.tasbeehCount),
                       label: setText("السبحة", "tasbeeh"), dark: dark)
            lockCircle(symbol: "hands.sparkles.fill",
                       value: "\(L10n.num(snapshot.adhkarDone))/\(L10n.num(snapshot.adhkarTotal))",
                       label: setText("الأذكار", "adhkar"), dark: dark)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(dark ? SetPal.hex(0x03, 0x21, 0x17)
                         : SetPal.hex(0xe9, 0xf0, 0xe0))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22)
            .stroke(previewTab == "strong" ? SetPal.gold.opacity(0.55)
                    : SetPal.emerald.opacity(0.35), lineWidth: 1))
    }
    private func lockCircle(symbol: String, value: String, label: String,
                            dark: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(AppFont.ui(size: 15, weight: .bold))
                .foregroundStyle(dark ? SetPal.gold2 : SetPal.emerald2)
            Text(value).font(AppFont.ui(size: 12, weight: .bold))
                .foregroundStyle(dark ? .white : Theme.ink(.light))
                .lineLimit(1).minimumScaleFactor(0.75)
            Text(label).font(AppFont.ui(size: 10))
                .foregroundStyle(dark ? Color.white.opacity(0.7)
                                 : SetPal.muted(.light))
                .lineLimit(2).multilineTextAlignment(.center)
        }
        .frame(width: 86, height: 86)
        .background(dark ? Color.white.opacity(0.10)
                    : Color.white.opacity(0.65)).clipShape(Circle())
        .overlay(Circle().stroke(SetPal.gold.opacity(0.5), lineWidth: 1))
    }

    private func lightWidgetCard(title: String, symbol: String,
                                 value: String, detail: String) -> some View {
        let dark = previewDark
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(AppFont.ui(size: 15, weight: .bold))
                    .foregroundStyle(dark ? SetPal.gold2 : SetPal.hex(0x0e, 0x6b, 0x4f))
                Text(title).font(AppFont.ui(size: 13, weight: .bold))
                    .foregroundStyle(dark ? .white.opacity(0.85) : SetPal.muted(previewScheme))
                    .lineLimit(1).minimumScaleFactor(0.85)
            }
            Text(value).font(AppFont.ui(size: 16, weight: .bold))
                .foregroundStyle(dark ? .white : Theme.ink(.light))
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Text(detail).font(AppFont.ui(size: 12))
                .foregroundStyle(dark ? Color.white.opacity(0.75) : SetPal.muted(previewScheme))
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground(dark: dark))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .stroke(SetPal.gold.opacity(0.35), lineWidth: 1))
    }

    private func segmented(options: [(String, String, String?)],
                           selection: Binding<String>,
                           onSelect: ((String) -> Void)? = nil) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.0) { value, label, number in
                let active = selection.wrappedValue == value
                Button {
                    MotionPrefs.perform("motionPress", .easeInOut(duration: 0.2)) { selection.wrappedValue = value }
                    onSelect?(value)
                    haptic(true)
                } label: {
                    HStack(spacing: 6) {
                        if let number {
                            Text(number).font(AppFont.ui(size: 11, weight: .heavy))
                                .foregroundStyle(active ? .white : SetPal.muted(scheme))
                                .frame(width: 19, height: 19)
                                .background(active
                                            ? AnyShapeStyle(LinearGradient(
                                                colors: [SetPal.gold, SetPal.gold2],
                                                startPoint: .top, endPoint: .bottom))
                                            : AnyShapeStyle(SetPal.line(scheme)))
                                .clipShape(Circle())
                        }
                        Text(label).font(AppFont.ui(size: 13.5, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? .white : SetPal.muted(scheme))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(active ? SetPal.emerald : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
                .accessibilityAddTraits(active ? [.isSelected] : [])
            }
        }
        .padding(4)
        .background(SetPal.line(scheme).opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var styleRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(setText("أسلوب الواجهة الثانية — جرّب التلاتة", "secondFaceStyle"))
                .font(AppFont.ui(size: 14, weight: .bold)).foregroundStyle(SetPal.muted(scheme))
            HStack(spacing: 8) {
                stylePill("emerald", setText("زمردي", "iconNameEmerald"),
                          SetPal.hex(0x0e, 0x6b, 0x4f),
                          setText("الأسلوب الزمردي — هوية سكينة", "emeraldStyleIdentity"))
                stylePill("blackGold", setText("أسود وذهبي", "iconNameBlackGold"),
                          Color.black,
                          setText("أسلوب أسود وذهبي فاخر", "luxuryBlackGoldStyle"))
                stylePill("glass", setText("زجاج سائل", "liquidGlassWord"),
                          SetPal.hex(0xbf, 0xe3, 0xc9),
                          setText("زجاج سائل شفاف فوق الخلفية", "liquidGlassDesc"))
            }
        }
    }
    private func stylePill(_ id: String, _ label: String, _ dot: Color,
                           _ toast: String) -> some View {
        let active = style == id
        return Button {
            MotionPrefs.perform("motionEntrance", .easeInOut(duration: 0.35)) { style = id }
            haptic(true)
            toastCenterOpt?.show(toast, icon: "paintpalette.fill")
        } label: {
            HStack(spacing: 7) {
                Circle().fill(dot).frame(width: 17, height: 17)
                    .overlay(Circle().stroke(SetPal.gold, lineWidth: 1))
                Text(label).font(AppFont.ui(size: 13, weight: .bold))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(active ? .white : SetPal.muted(scheme))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(active ? SetPal.emerald : SetPal.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(active ? SetPal.emerald : SetPal.line(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .accessibilityAddTraits(active ? [.isSelected] : [])
    }

    // MARK: All widgets + steps

    private var allWidgetsHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(setText("كل الويدجت (\(L10n.num(9)))", "allWidgets9")).font(AppFont.ui(size: 19, weight: .bold))
            Text(setText("اضغط أي ويدجت لتشوفه على الشاشة", "tapWidgetSeeScreen"))
                .font(AppFont.ui(size: 13)).foregroundStyle(SetPal.muted(scheme))
        }
    }

    /// Exactly the 9 installed widget kinds in SakinaWidgetsBundle
    /// (hero/times/next/lock were one widget + families listed as
    /// separate widgets, and adhkar/white-days were missing).
    @ViewBuilder private func widgetRows(_ proxy: ScrollViewProxy) -> some View {
                widgetRow("prayer", "sun.max.fill",
                          setText("الصلاة القادمة ومواقيت اليوم", "nextPrayerTodayTimes"),
                          setText("قوس الشمس والعدّاد والصلوات الخمس والهجري — وشاشة القفل", "strongWidgetList"),
                          setText("صغير / متوسط / كبير / قفل", "sizesAllLock"), proxy)
                widgetRow("ayah", "book.fill", setText("آية اليوم", "verseOfDay"),
                          setText("آية مختارة تتجدد كل يوم", "verseRenewedDaily"),
                          setText("صغير / متوسط", "sizesSmallMed"), proxy)
                widgetRow("dhikr", "hands.sparkles.fill", setText("ذكر اليوم", "dhikrOfDayW"),
                          setText("ذكر اليوم وأقسام أذكارك المنجزة", "dhikrAndSectionsDone"),
                          setText("صغير", "smallWord"), proxy)
                widgetRow("adhkar", "sparkles", setText("أذكار اليوم", "todaysAdhkar"),
                          setText("أقسام أذكارك المنجزة اليوم — وشاشة القفل", "adhkarSectionsDoneLock"),
                          setText("صغير / متوسط / قفل", "sizesSmallMedLock"), proxy)
                widgetRow("tasbeeh", "circle.grid.cross.fill", setText("السبحة", "tasbeeh"),
                          setText("عدّاد سبحتك الحالي والمجموع — وشاشة القفل", "tasbeehCounterLock"),
                          setText("صغير / قفل", "sizesSmallLock"), proxy)
                widgetRow("hijri", "calendar", setText("التاريخ الهجري", "hijriDateWord"),
                          setText("اليوم والشهر والسنة الهجرية — وشاشة القفل", "hijriDayMonthYear"),
                          setText("صغير / متوسط / قفل", "sizesSmallMedLock"), proxy)
                widgetRow("whiteDays", "moon.stars.fill", setText("الأيام البيض", "whiteDaysW"),
                          setText("أيام ١٣ و١٤ و١٥ من الشهر الهجري", "whiteDaysDatesLong"),
                          setText("صغير / متوسط", "sizesSmallMed"), proxy)
                widgetRow("khatma", "book.pages.fill", setText("تقدم الختمة", "khatmaProgressShort"),
                          setText("صفحاتك من ٦٠٤ ونسبة تقدمك — وشاشة القفل", "pagesOf604Lock"),
                          setText("صغير / متوسط / قفل", "sizesSmallMedLock"), proxy)
                widgetRow("salawat", "heart.fill", setText("الصلاة على النبي ﷺ", "salawat"),
                          setText("عدّاد صلواتك اليوم — وشاشة القفل", "salawatCounterLock"),
                          setText("صغير / قفل", "sizesSmallLock"), proxy)
    }

    private func widgetRow(_ id: String, _ icon: String, _ name: String,
                           _ desc: String, _ size: String,
                           _ proxy: ScrollViewProxy) -> some View {
        Button {
            // Tapping a row shows THAT widget in the preview above
            // the controls, then scrolls to it.
            selectedWidget = id
            screenTab = "home"
            MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.45)) {
                proxy.scrollTo("widgetStage", anchor: .top)
            }
            highlight = id
            haptic(true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                if highlight == id { highlight = nil }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(AppFont.ui(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(AppFont.ui(size: 15.5, weight: .bold)).foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(desc).font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text(size).font(AppFont.ui(size: 11, weight: .bold))
                    .foregroundStyle(Theme.goldText(scheme))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(SetPal.gold.opacity(0.14)).clipShape(Capsule())
                    .lineLimit(2).multilineTextAlignment(.trailing)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(highlight == id || selectedWidget == id
                        ? SetPal.gold : SetPal.line(scheme),
                        lineWidth: highlight == id || selectedWidget == id ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .accessibilityLabel("\(name). \(desc). \(size)")
        .accessibilityAddTraits(selectedWidget == id ? [.isSelected] : [])
        .revealOnAppear(2, key: "widget-\(id)")
    }

    private var addSteps: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(setText("إزاي تضيف الويدجت؟", "howAddWidget"))
                .font(AppFont.ui(size: 19, weight: .bold))
            VStack(spacing: 0) {
                stepRow(1, setText("اضغط مطوّلًا على مكان فاضي في الشاشة الرئيسية", "longPressHomeEmpty"))
                Divider().padding(.leading, 52)
                stepRow(2, setText("اضغط علامة + وابحث عن سكينة", "tapPlusSearchSakina"))
                Divider().padding(.leading, 52)
                stepRow(3, setText("اختر الويدجت والحجم — صغير أو متوسط أو كبير — واضغط «إضافة»",
                                   "chooseWidgetSizeAdd"))
                Divider().padding(.leading, 52)
                stepRow(4, setText("لشاشة القفل: اضغط مطوّلًا عليها ثم «تخصيص» واختر ويدجت سكينة",
                                   "lockScreenAddSteps"))
            }
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
            Text(setText("دي معاينة بمواقيت مدينتك وعدّادك الحي — الإضافة الفعلية على شاشتك تتم من التطبيق، والواجهة والأسلوب اللي تختارهم هنا بيوصلوا للويدجت المثبتة.",
                         "widgetPreviewNoteLong"))
                .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    private func stepRow(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(L10n.num(n)).font(AppFont.ui(size: 14, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(LinearGradient(colors: [SetPal.gold, SetPal.gold2],
                                           startPoint: .top, endPoint: .bottom))
                .clipShape(Circle())
            Text(text).font(AppFont.ui(size: 14.5))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
    }

}

/// Gold highlight ring when a row in «كل الويدجت» is tapped (2.2s).
extension View {
    func highlightRing(_ on: Bool) -> some View {
        overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(on ? SetPal.gold : Color.clear, lineWidth: 3))
            .shadow(color: on ? SetPal.gold.opacity(0.55) : .clear, radius: 10)
            .scaleEffect(on ? 1.02 : 1)
            .animation(MotionPrefs.anim("motionPress", MotionPrefs.pressCurve), value: on)
    }
}

/// Sun arc for the widget preview hero: Fajr (right, RTL) to Isha
/// (left), gold progress, five prayer dots, sun/crescent marker.
struct SunArcPreview: View {
    let today: DayPrayerTimes
    let now: Date
    let next: Prayer
    var dark: Bool = true
    @State private var pulse = false
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let items = today.ordered.filter { $0.prayer.isPrayer }
            let start = items.first?.time ?? now
            let end = items.last?.time ?? now
            let span = max(1, end.timeIntervalSince(start))
            let nowT = min(1, max(0, now.timeIntervalSince(start) / span))
            let night = now < start || now > end
            ZStack {
                arcPath(w: w, h: h, from: 0, to: 1)
                    .stroke(dark ? Color.white.opacity(0.20)
                            : SetPal.emerald.opacity(0.18),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round))
                arcPath(w: w, h: h, from: 0, to: nowT)
                    .stroke(LinearGradient(colors: [SetPal.gold, SetPal.gold2],
                                           startPoint: .trailing, endPoint: .leading),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round))
                ForEach(items, id: \.prayer) { item in
                    let t = min(1, max(0, item.time.timeIntervalSince(start) / span))
                    Circle()
                        .fill(item.prayer == next ? SetPal.gold
                              : dark ? Color.white.opacity(0.35)
                              : SetPal.emerald.opacity(0.35))
                        .frame(width: item.prayer == next ? 11 : 7,
                               height: item.prayer == next ? 11 : 7)
                        .position(arcPoint(t: t, w: w, h: h))
                }
                ZStack {
                    Circle().fill(SetPal.gold.opacity(0.35))
                        .frame(width: 34, height: 34)
                        .scaleEffect(1.12)
                    Image(systemName: night ? "moon.fill" : "sun.max.fill")
                        .font(AppFont.ui(size: 17, weight: .bold))
                        .foregroundStyle(SetPal.gold2)
                }
                .position(arcPoint(t: nowT, w: w, h: h))

            }
            .onAppear { pulse = true }
        }
    }
    private func arcPoint(t: Double, w: CGFloat, h: CGFloat) -> CGPoint {
        // RTL: t=0 (Fajr) at right, t=1 (Isha) at left.
        let x = w - 14 - CGFloat(t) * (w - 28)
        let y = h - 8 - sin(CGFloat(t) * .pi) * (h - 26)
        return CGPoint(x: x, y: y)
    }
    private func arcPath(w: CGFloat, h: CGFloat, from: Double, to: Double) -> Path {
        Path { path in
            guard to > from else { return }
            let steps = 48
            for i in 0...steps {
                let t = from + (to - from) * Double(i) / Double(steps)
                let point = arcPoint(t: t, w: w, h: h)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }
}
