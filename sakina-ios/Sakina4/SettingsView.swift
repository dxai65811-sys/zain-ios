import SwiftUI
import UIKit
import CoreLocation
import UserNotifications

// MARK: - Website Settings system (صفحة الإعدادات بنظامها وألوانها)
// Cream ground #FAF6EC, white cards, line #E7E2D4, emerald #07503C/#0E5C43,
// gold #C9972F/#E3B34E, 38pt gradient icon squares with the website's exact
// gradient pairs, one grouped list in the website's order, bottom sheets for
// fonts/language/alarm/storage/appearance/location, full pages for
// interface/widgets/about/Ramadan/perks, motions expanding inline.

enum SetPal {
    static func hex(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
    /// Cached read (DefaultsCache): this ran a defaults
    /// read for every SetPal colour in every settings row.
    static var accent: String { DefaultsCache.accent }
    static var emerald: Color {
        switch accent {
        case "blackgold": return hex(0x2c, 0x21, 0x10)
        case "navy": return hex(0x1b, 0x24, 0x40)
        default: return hex(0x07, 0x50, 0x3c)
        }
    }
    static var emerald2: Color {
        switch accent {
        case "blackgold": return hex(0x8a, 0x64, 0x14)
        case "navy": return hex(0x33, 0x50, 0x9e)
        default: return hex(0x0a, 0x6b, 0x50)
        }
    }
    static var gold: Color {
        switch accent {
        case "blackgold": return hex(0xdd, 0xb1, 0x5e)
        case "navy": return hex(0x7a, 0x9b, 0xe0)
        default: return hex(0xc9, 0x97, 0x2f)
        }
    }
    static var gold2: Color {
        switch accent {
        case "blackgold": return hex(0xf0, 0xcd, 0x82)
        case "navy": return hex(0xa9, 0xc2, 0xf2)
        default: return hex(0xe3, 0xb3, 0x4e)
        }
    }
    static func bg(_ scheme: ColorScheme) -> Color { Theme.bg(scheme) }
    static func card(_ scheme: ColorScheme) -> Color { Theme.card(scheme) }
    static func line(_ scheme: ColorScheme) -> Color { Theme.line(scheme) }
    static func muted(_ scheme: ColorScheme) -> Color { Theme.muted(scheme) }
}

/// Arabic-exact website wording in Arabic; localised key otherwise.
func setText(_ ar: String, _ key: String) -> String {
    L10n.lang == "ar" ? ar : L10n.t(key)
}

/// Like setText, for strings with interpolated values: the table
/// entry holds %@ placeholders filled in order, so non-Arabic
/// keeps the dynamic value instead of dropping it.
func setTextFmt(_ ar: String, _ key: String, _ args: String...) -> String {
    if L10n.lang == "ar" { return ar }
    var s = L10n.t(key)
    for a in args {
        if let r = s.range(of: "%@") { s.replaceSubrange(r, with: a) }
    }
    return s
}

struct SetIcon: View {
    let symbol: String
    let colors: [Color]
    var text: String? = nil
    var motionIndex: Int? = nil
    var popReplay: Int? = nil
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.motionEpochKey) private var epochKey
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @ObservedObject private var sheets = SheetMonitor.shared
    /// Whole-tile pop (website icPop): scale .4 rotate -14
    /// opacity 0 -> 1.22/+4 at 55% -> .94/-2 at 78% -> rest,
    /// .55s total, delay .07/row from the appearance session.
    /// Burst (icBurst .65s) on row tap. Build 94: both are
    /// cancellable tasks (no DispatchQueue timers stacking or
    /// firing after the row is covered/gone), pop plays only
    /// for the first screen of a session (lazy rows scrolling
    /// in appear settled, not blank for their stagger delay),
    /// and neither plays under a sheet / inactive page / intro.
    @State private var popStage: Int
    @State private var burstStage = 0
    @State private var burstToken = 0
    @State private var poppedFor: String? = nil
    /// Real on-screen visibility from the row entry
    /// (build 105): only visible tiles pop/idle/shine and
    /// retain the sheet monitor.
    @Environment(\.rowVisible) private var visible
    @State private var sheetsRetained = false

    init(symbol: String, colors: [Color], text: String? = nil,
         motionIndex: Int? = nil, popReplay: Int? = nil) {
        self.symbol = symbol
        self.colors = colors
        self.text = text
        self.motionIndex = motionIndex
        self.popReplay = popReplay
        _popStage = State(initialValue: (motionIndex ?? 99) <= 5 ? 0 : 3)
    }

    private var popOn: Bool {
        motionIndex != nil && iconsOn && !reduceAll && !systemReduce
    }
    private var uncovered: Bool { sheets.depth <= sheetDepth }
    private var gateActive: Bool {
        popOn && envActive && scenePhase == .active
    }
    private var live: Bool {
        gateActive && visible && uncovered
    }
    private var popSession: String {
        popReplay.map { "demo-\($0)" } ?? epochKey
    }
    private var tileScale: CGFloat {
        let pop: CGFloat = popStage == 0 ? 0.4 : popStage == 1 ? 1.22
            : popStage == 2 ? 0.94 : 1
        let burst: CGFloat = burstStage == 1 ? 1.35 : burstStage == 2 ? 0.9 : 1
        return pop * burst
    }
    private var tileRotation: Double {
        let pop: Double = popStage == 0 ? -14 : popStage == 1 ? 4
            : popStage == 2 ? -2 : 0
        let burst: Double = burstStage == 1 ? -6 : burstStage == 2 ? 3 : 0
        return pop + burst
    }
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: 38, height: 38)
            .overlay(
                Group {
                    if let text {
                        AnimatedTextIcon(text: text, popIndex: motionIndex,
                                         popReplay: popReplay)
                    } else {
                        AnimatedSymbol(symbol: symbol, popIndex: motionIndex, popReplay: popReplay)
                            .font(AppFont.ui(size: 17, weight: .semibold)).foregroundStyle(.white)
                    }
                }
            )
            .modifier(IconShine(index: motionIndex ?? 0,
                                pageActive: motionIndex != nil,
                                popReplay: popReplay))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            // icBurst gold ring: 0 0 0 7px rgba(227,179,78,.35)
            // at the 30% peak, clearing by 700ms.
            .overlay(RoundedRectangle(cornerRadius: 13)
                .stroke(Color(red: 227 / 255, green: 179 / 255,
                              blue: 78 / 255).opacity(0.35), lineWidth: 7)
                .padding(-3.5)
                .opacity(popOn && burstStage == 1 ? 1 : 0))
            // Shadow only at burst peak (build 99, BIG5):
            // a permanent shadow per tile is an offscreen
            // pass on every settings scroll frame.
            .shadow(color: .black.opacity(popOn && burstStage == 1 ? 0.3 : 0),
                    radius: popOn && burstStage == 1 ? 12 : 0,
                    y: popOn && burstStage == 1 ? 10 : 0)
            .scaleEffect(popOn ? tileScale : 1)
            .rotationEffect(.degrees(popOn ? tileRotation : 0))
            .opacity(popOn && popStage == 0 ? 0 : 1)
            // No viewport measurement while the pop cannot
            // run (icons off / Reduce Motion / inactive
            // page / background) — build 98 smoothness.
            .onAppear { syncSheets() }
            .onChange(of: visible) { _, _ in syncSheets() }
            .onDisappear {
                burstStage = 0
                if sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
            }
            .onChange(of: popOn) { _, _ in syncSheets() }
            .task(id: "pop-\(popOn)-\(visible)-\(popSession)") { await playPop() }
            .task(id: "burst-\(burstToken)") { await playBurst() }
            .onReceive(NotificationCenter.default.publisher(
                for: .sakinaIconBurst)) { note in
                guard live,
                      let idx = note.userInfo?["index"] as? Int,
                      idx == motionIndex else { return }
                burstToken += 1
            }
    }
    private func syncSheets() {
        if popOn && visible && !sheetsRetained {
            sheetsRetained = true
            sheets.retain()
        } else if (!popOn || !visible) && sheetsRetained {
            sheetsRetained = false
            sheets.release()
        }
    }
    private func playPop() async {
        // Build 105: pop only when the row is really
        // visible; delay only for first-screen rows
        // (index <= 5, max .275s), scroll arrivals pop
        // immediately — no blank tile waiting ~.44s.
        guard popOn else { popStage = 3; return }
        guard visible else { return } // reruns when visible
        guard poppedFor != popSession else { return }
        poppedFor = popSession
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { popStage = 0 }
        let idx = motionIndex ?? 0
        let delay = idx <= 5 ? Double(max(idx, 0)) * 0.055 : 0
        if delay > 0 {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { popStage = 3; return }
        }
        withAnimation(.timingCurve(0.32, 1.4, 0.4, 1, duration: 0.3025)) {
            popStage = 1
        }
        try? await Task.sleep(nanoseconds: 302_500_000)
        guard !Task.isCancelled else { popStage = 3; return }
        withAnimation(.timingCurve(0.32, 1.4, 0.4, 1, duration: 0.1265)) {
            popStage = 2
        }
        try? await Task.sleep(nanoseconds: 126_500_000)
        guard !Task.isCancelled else { popStage = 3; return }
        withAnimation(.timingCurve(0.32, 1.4, 0.4, 1, duration: 0.121)) {
            popStage = 3
        }
    }
    private func playBurst() async {
        guard burstToken > 0, live else { return }
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { burstStage = 0 }
        withAnimation(.timingCurve(0.32, 1.4, 0.4, 1, duration: 0.195)) {
            burstStage = 1
        }
        try? await Task.sleep(nanoseconds: 195_000_000)
        guard !Task.isCancelled else { burstStage = 0; return }
        withAnimation(.timingCurve(0.32, 1.4, 0.4, 1, duration: 0.195)) {
            burstStage = 2
        }
        try? await Task.sleep(nanoseconds: 195_000_000)
        guard !Task.isCancelled else { burstStage = 0; return }
        withAnimation(.timingCurve(0.32, 1.4, 0.4, 1, duration: 0.26)) {
            burstStage = 0
        }
    }
}

extension Notification.Name {
    static let sakinaIconBurst = Notification.Name("sakinaIconBurst")
}

/// «Aa» font icon: website icType idle on the shared engine
/// (cycle 3.8s, delay .45/row from the session epoch), tile
/// pop handled by SetIcon. Static text when unindexed.
struct AnimatedTextIcon: View {
    let text: String
    var popIndex: Int? = nil
    var popReplay: Int? = nil
    var body: some View {
        if let popIndex {
            LiveAnimatedTextIcon(text: text, index: popIndex,
                                 popReplay: popReplay)
        } else {
            Text(text).font(AppFont.ui(size: 15, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}

private struct LiveAnimatedTextIcon: View {
    let text: String
    let index: Int
    var popReplay: Int? = nil
    @Environment(\.pageIsActive) private var envActive
    @Environment(\.sheetDepth) private var sheetDepth
    @Environment(\.motionEpochKey) private var epochKey
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("motionIcons") private var iconsOn = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @StateObject private var channel = IconMotionChannel()
    @ObservedObject private var sheets = SheetMonitor.shared
    @Environment(\.rowVisible) private var visible
    @State private var sheetsRetained = false
    @State private var demoID = UUID().uuidString
    private var baseEnabled: Bool { visible && gateActive }
    private var gateActive: Bool {
        envActive && iconsOn && !reduceAll
            && !systemReduce && scenePhase == .active
    }
    private var active: Bool {
        baseEnabled && sheets.depth <= sheetDepth
    }
    private var sessionKey: String {
        popReplay != nil ? "demo-\(demoID)-\(popReplay ?? 0)" : epochKey
    }
    private var pose: (Double, Double) {
        guard active,
              let f = IconMotionClock.cycle(
                elapsed: channel.localElapsed,
                delay: Double(index) * 0.45, period: 3.8)
        else { return (1, 0) }
        let k = IconMotionClock.key
        return (k([(0, 1), (0.10, 1.16), (0.20, 0.90), (0.30, 1.06),
                   (0.40, 1), (1, 1)], f),
                k([(0, 0), (0.10, -3.5), (0.20, 1.5), (0.30, -1.5),
                   (0.40, 0), (1, 0)], f))
    }
    var body: some View {
        Text(text).font(AppFont.ui(size: 15, weight: .bold)).foregroundStyle(.white)
            .scaleEffect(x: 1, y: pose.0)
            .offset(y: pose.1)
            // Build 105: real row visibility gates the idle.
            .onDisappear {
                IconMotionClock.shared.unregister(channel)
                if sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
            }
            .task(id: "\(active)-\(baseEnabled)-\(sessionKey)-\(index)") {
                if baseEnabled && !sheetsRetained {
                    sheetsRetained = true
                    sheets.retain()
                } else if !baseEnabled && sheetsRetained {
                    sheetsRetained = false
                    sheets.release()
                }
                if active {
                    IconMotionClock.shared.register(
                        channel, key: sessionKey,
                        delay: Double(index) * 0.45, period: 3.8,
                        windows: [(0, 0.44)])
                } else {
                    IconMotionClock.shared.unregister(channel)
                }
            }
    }
}

struct SetCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
            .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(SetPal.line(scheme), lineWidth: 1))
    }
}

struct SetDivider: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Rectangle().fill(SetPal.line(scheme)).frame(height: 1).padding(.leading, 67)
    }
}

struct SetRow: View {
    @Environment(\.colorScheme) private var scheme
    let symbol: String
    let colors: [Color]
    var iconText: String? = nil
    var motionIndex: Int? = nil
    let title: String
    let subtitle: String
    var body: some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors, text: iconText, motionIndex: motionIndex)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.ui(size: 15.5, weight: .semibold)).foregroundStyle(.primary)
                Text(subtitle).font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                    .lineLimit(2)
            }
            Spacer()
            Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                .font(AppFont.ui(size: 13, weight: .semibold)).foregroundStyle(SetPal.muted(scheme))
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}

struct SetSectionHead: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let side: String
    /// Sequential position in the page (build 106): heads
    /// reveal in order instead of all sharing index 0.
    var index: Int = 0
    var body: some View {
        HStack {
            Text(title).font(.headline)
            Spacer()
            Text(side).font(.caption).foregroundStyle(SetPal.muted(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 22).padding(.bottom, 10)
        .scrollReveal(index, key: "head-\(title)")
        .background(SetPal.bg(scheme))
    }
}

struct SetSheetHeader: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    let title: String
    let subtitle: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.title3.bold())
                Text(subtitle).font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
            Button { MotionPrefs.presentSheet { dismiss() } } label: {
                Image(systemName: "xmark")
                    .font(AppFont.ui(size: 12, weight: .bold)).foregroundStyle(SetPal.muted(scheme))
                    .frame(width: 44, height: 44)
                    .background(SetPal.line(scheme).opacity(0.5)).clipShape(Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.16))
            .accessibilityLabel(biText("إغلاق", "Close"))
        }
        .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 12)
    }
}

struct SetDoneButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button { MotionPrefs.presentSheet { dismiss() } } label: {
            Text(setText("تم", "doneWord")).font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                           startPoint: .top, endPoint: .bottom))
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .padding(.horizontal, 20).padding(.vertical, 14)
    }
}

// MARK: - Main Settings page

struct SettingsView: View {
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("language") private var language = ""
    @AppStorage("appearance") private var appearance = "light"
    @AppStorage("cityName") private var cityName = CityPreset.cairo.name
    @AppStorage("method") private var method = CalculationMethod.egyptian.rawValue
    @AppStorage("salawatOn") private var salawatOn = false
    /// Flip-back guard when permission is denied (no toast loop).
    @State private var suppressSalawatToast = false
    @AppStorage("reminder10") private var reminder10 = true
    @AppStorage("notifOn") private var notifOn = false
    @AppStorage("quranFontSize") private var fontSize = 24.0
    @AppStorage("widgetFace") private var widgetFace = "strong"
    @AppStorage("accountName") private var accountName = ""
    @AppStorage("accountVerified") private var accountVerified = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageIsActive) private var outerActive
    @Environment(\.toastCenter) private var toastCenterOpt
    // Always start at the settings root: restoring the
    // saved deep page on every launch trapped users in a subpage.
    // settingsPath is still written for backup compatibility.
    @State private var path: [String] = []
    @State private var sheet: SetSheetKind? = nil
        @State private var notifStatus = ""
    /// Reading-section alerts button: a second tap while the
    /// permission request is in flight must not stack requests
    /// (both callbacks then set notifOn + toast).
    @State private var notifRequestInFlight = false
    /// Pending row navigation after the icon burst (build 94):
    /// cancellable, latest tap wins, never stacks pushes.
    @State private var navTask: Task<Void, Never>? = nil

    var body: some View {
        NavigationStack(path: Binding(
            get: { path },
            set: { newPath in
                if MotionPrefs.page { path = newPath }
                else {
                    var t = Transaction(); t.disablesAnimations = true
                    withTransaction(t) { path = newPath }
                }
            })) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        BarScrollReporter(tab: 4).id("pageTop")
                        header.settingsRowEntry(0, key: "set-header")
                            .background(SetPal.bg(scheme))
                        perksCard.settingsRowEntry(1, key: "set-perks")
                        settingsRows(proxy)
                        footer.scrollReveal(23, key: "set-footer")
                            .background(SetPal.bg(scheme))
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 140)
                    .scrollReporter17(tab: 4, page: 4)
                    // Settings icons/shine stop while a subpage or
                    // sheet covers this list, and while this tab is
                    // the outgoing page / under the intro (the old
                    // override dropped the root gate entirely).
                    .environment(\.pageIsActive,
                                 outerActive && path.isEmpty && sheet == nil)
                }
                .coordinateSpace(name: "barScroll4")
                .onReceive(NotificationCenter.default.publisher(for: .scrollToTop)) { note in
                    guard (note.userInfo?["tab"] as? Int) == 4 else { return }
                    // Current-tab tap exits the subsection first,
                    // then scrolls to top (Dx's bar behaviour).
                    if !path.isEmpty {
                        if MotionPrefs.page {
                            withAnimation(MotionPrefs.pageCurve) { path = [] }
                        } else { path = [] }
                        return
                    }
                    if sheet != nil {
                        MotionPrefs.presentSheet { sheet = nil }
                        return
                    }
                    if MotionPrefs.scroll {
                        withAnimation(.easeInOut(duration: 0.45)) { proxy.scrollTo("pageTop", anchor: .top) }
                    } else { proxy.scrollTo("pageTop", anchor: .top) }
                }
            .barScrollTracking(tab: 4)
            .scrollProgressTracking(page: 4)
            .overlay(alignment: .top) { ScrollProgressOverlay(page: 4) }
                .background(SetPal.bg(scheme))
                .overlay(alignment: .top) {
                    SetPal.bg(scheme).frame(height: 60)
                        .offset(y: -60).allowsHitTesting(false)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { dest in
                Group {
                switch dest {
                case "interface": InterfacePage()
                case "widget": WidgetPage()
                case "about": AboutPage()
                case "motions": MotionsPage()
                case "fonts": FontsPage()
                case "language": LanguagePage()
                case "appearance": AppearancePage()
                case "storage": StoragePage()
                case "location": LocationPage()
                case "perks": PerksPage(name: accountName)
                case "ramadan": RamadanView(embedded: true)
                case "icons": IconsPage()
                case "adhan": AdhanPage()
                case "recitations": RecitationsPage()
                default: EmptyView()
                    .onAppear { path = [] }
                }
                }
                .environment(\.entranceEnabled, false)
                .modifier(DestinationEntry(dest: dest))
            }
            .sheet(item: $sheet) { which in
                sheetContent(which)
                    .presentedSheetContent()
                    .presentationDetents(which == .appearance
                                         ? [.height(540), .large] : [.large])
                    .presentationDragIndicator(.visible)
            }
            // No path reset on goToTab: trying the interface on Home
            // must not wipe the settings stack the user returns to.
            .onAppear { applyPendingDest(); refreshNotifStatus() }
            .onChange(of: path) { _, newPath in
                UserDefaults.standard.set(newPath.joined(separator: ","),
                                          forKey: "settingsPath")
                NotificationCenter.default.post(name: .barScrollOffset, object: nil,
                                                userInfo: ["tab": 4, "y": CGFloat(0)])
            }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
                applyPendingDest()
            }
            .onDisappear { navTask?.cancel(); navTask = nil }
            .onChange(of: outerActive) { _, active in
                if !active { navTask?.cancel(); navTask = nil }
            }
        }
        // No pageMotionTransaction on this stack: a permanent
        // disablesAnimations transaction also kills press/icon
        // motion when only the page switch is off. Push is
        // disabled in the path binding setter, sheets present
        // instantly via MotionPrefs.presentSheet; the system
        // sheet slide itself has no iOS 17 duration/off API.
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text(L10n.t("settings")).font(AppFont.ui(size: 30, weight: .bold))
            Rectangle().fill(SetPal.gold).frame(width: 9, height: 9).rotationEffect(.degrees(45))
            Spacer()
        }
        .padding(.top, 18).padding(.bottom, 16)
    }

    private var perksCard: some View {
        Button {
            MotionPrefs.perform("motionPage", MotionPrefs.pageCurve) {
                path.append("perks")
            }
        } label: {
            ZStack(alignment: .topLeading) {
                Circle().stroke(SetPal.gold2.opacity(0.22), lineWidth: 20)
                    .frame(width: 110, height: 110)
                    .offset(x: -40, y: -55)
                VStack(alignment: .leading, spacing: 8) {
                    Text(setText("مزايا سكينة", "sakinaPerks"))
                        .font(AppFont.ui(size: 19, weight: .bold)).foregroundStyle(.white)
                    Text(setText("داخل التطبيق: إحصائياتك وعلاماتك وآخر قراءة محفوظة على جهازك، ونسخة احتياطية لإعداداتك تقدر تشاركها.",
                                 "insideAppDesc"))
                        .font(AppFont.ui(size: 13)).foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.leading)
                    Text(setText("اكتشف المزايا", "discoverPerks"))
                        .font(AppFont.ui(size: 13, weight: .bold)).foregroundStyle(.black.opacity(0.85))
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                                   startPoint: .top, endPoint: .bottom))
                        .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18)
            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .padding(.top, 14).padding(.bottom, 16)
    }

    // Rows are direct LazyVStack children (true laziness); each
    // row carries its own card background. Motion indices are
    // GLOBAL across groups (0...18) — restarting per
    // group made icons share pop/idle/shine phase and one tap
    // burst every icon with the same index.
    @ViewBuilder private func settingsRows(_ proxy: ScrollViewProxy) -> some View {
            SetSectionHead(title: setText("التخصيص", "groupCustomize"), side: setText("الواجهة والمظهر", "groupCustomizeSide"), index: 2)
            navRow(symbol: "square.grid.2x2.fill",
                   colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)],
                   title: L10n.t("interface"),
                   subtitle: "\(interface == "distinctive" ? L10n.t("interfaceDistinctive") : L10n.t("interfaceSimple")) — \(setText("المستخدمة الآن", "usedNow"))",
                   dest: "interface", index: 0, entry: 3)
            sheetRow(kind: .appearance, symbol: "moon.fill",
                     colors: [SetPal.hex(0x3a, 0x4a, 0x8c), SetPal.hex(0x1b, 0x24, 0x40)],
                     title: L10n.t("appearance"), subtitle: appearanceLabel, index: 1, entry: 4)
            navRow(symbol: "app.badge.fill",
                   colors: [SetPal.hex(0xe3, 0xb3, 0x4e), SetPal.hex(0x0e, 0x6b, 0x4f)],
                   title: setText("الأيقونات", "iconsSection"),
                   subtitle: setText("أيقونة سكينة على شاشتك", "sakinaIconOnScreen"),
                   dest: "icons", index: 2, entry: 5)
            sheetRow(kind: .fonts, symbol: "textformat",
                     colors: [SetPal.hex(0x3b, 0x82, 0xf6), SetPal.hex(0x1d, 0x4e, 0xd8)],
                     iconText: "Aa",
                     title: L10n.t("fonts"), subtitle: L10n.t("fontSubtitle"), index: 3, entry: 6)
            fontSizeCard
            navRow(symbol: "sparkles",
                   colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)],
                   title: L10n.t("motionSection"),
                   subtitle: setText("كل حركة اختيارية — شغّل أو وقّف لوحدها", "eachMotionOptional"),
                   dest: "motions", index: 4, entry: 8)
            navRow(symbol: "square.on.square",
                   colors: [SetPal.hex(0x1a, 0x9d, 0xb5), SetPal.hex(0x0d, 0x6e, 0x80)],
                   title: L10n.t("widgetSection"),
                   subtitle: widgetFace == "calm"
                       ? setText("«الهدوء» مختارة — بدّل للأقوى", "calmChosenSwitch")
                       : setText("«الأقوى» مختارة، بدّل للهدوء", "strongChosenSwitch"),
                   dest: "widget", index: 5, entry: 9)
            SetSectionHead(title: setText("الصلاة والتنبيهات", "groupPrayerAlerts"), side: setText("المواقيت والأذان", "groupPrayerSide"), index: 10)
            sheetRow(kind: .location, symbol: "mappin.and.ellipse",
                     colors: [SetPal.hex(0xe0, 0x55, 0x6b), SetPal.hex(0xb0, 0x2a, 0x44)],
                     title: L10n.t("locationCity"),
                     subtitle: "\(CityNames.display(Prefs.city.name)) — \(methodShort)", index: 6, entry: 11)
            navRow(symbol: "speaker.wave.2.fill",
                   colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)],
                   title: L10n.t("adhanSounds"), subtitle: L10n.t("adhanSubtitle"),
                   dest: "adhan", index: 7, entry: 12)
            sheetRow(kind: .alarm, symbol: "bell.fill",
                     colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)],
                     title: setText("منبه الصلاة", "alarm"), subtitle: L10n.t("alarmSubtitle"), index: 8, entry: 13)
            prayerAlertsCard
            salawatRow
            SetSectionHead(title: setText("المحتوى", "groupContent"), side: setText("اللغة والتلاوات", "groupContentSide"), index: 16)
            sheetRow(kind: .language, symbol: "globe",
                     colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)],
                     title: L10n.t("language"), subtitle: languageName, index: 10, entry: 17)
            navRow(symbol: "headphones",
                   colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)],
                   title: L10n.t("recitations"), subtitle: L10n.t("recitationsSubtitle"),
                   dest: "recitations", index: 11, entry: 18)
            navRow(symbol: "moon.stars.fill",
                   colors: [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x0d, 0x14, 0x28)],
                   title: L10n.t("ramadanWord"),
                   subtitle: "\(RamadanInfo.daysLabel) — \(setText("إمساكية وختمة", "imsakiaAndKhatma"))",
                   dest: "ramadan", index: 12, entry: 19)
            SetSectionHead(title: setText("عام", "groupGeneral"), side: setText("التخزين وحول", "groupGeneralSide"), index: 20)
            sheetRow(kind: .storage, symbol: "internaldrive.fill",
                     colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                     title: setText("التخزين والنسخ الاحتياطي", "storageAndBackup"),
                     subtitle: L10n.t("storageSubtitle"), index: 13, entry: 21)
            navRow(symbol: "info.circle.fill",
                   colors: [SetPal.hex(0xe3, 0xb3, 0x4e), SetPal.hex(0xa8, 0x7c, 0x1e)],
                   title: L10n.t("aboutSakina"),
                   subtitle: setText("الشكل النهائي والمميزات", "finalLookFeatures"),
                   dest: "about", index: 14, entry: 22)
    }

    private var salawatRow: some View {
        HStack(spacing: 13) {
            SetIcon(symbol: "heart.fill",
                    colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)],
                    motionIndex: 9)
            VStack(alignment: .leading, spacing: 2) {
                Text(setText("الصلاة على النبي ﷺ", "salawat"))
                    .font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(setText("تذكير اختياري كل ساعة", "hourlyOptionalReminder"))
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
            Toggle("", isOn: $salawatOn).labelsHidden().tint(SetPal.emerald2)
                .accessibilityLabel(setText("الصلاة على النبي ﷺ", "salawat"))
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .settingsRowEntry(15, key: "set-salawat")
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(SetPal.line(scheme), lineWidth: 1))
        .padding(.bottom, 8)
        .onChange(of: salawatOn) { _, on in
            if suppressSalawatToast { suppressSalawatToast = false; return }
            guard on else {
                SalawatReminder.setEnabled(false)
                toastCenterOpt?.show(L10n.t("alertOff"), icon: "heart.fill")
                return
            }
            // Enabled message only after a real grant. The epoch
            // token drops the completion entirely if a reset /
            // restore landed while permission was pending, so a
            // late grant can never re-add alerts after the reset
            // removed them; a toggle-off meanwhile also wins.
            let epoch = NotificationScheduler.epoch
            NotifPermission.request { granted in
                guard epoch == NotificationScheduler.epoch, salawatOn
                else { return }
                if granted {
                    SalawatReminder.setEnabled(true)
                    toastCenterOpt?.show(L10n.t("reminderOn"), icon: "heart.fill")
                } else {
                    // Denial is surfaced, never silent: flip back
                    // and say why.
                    suppressSalawatToast = true
                    salawatOn = false
                    toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                icon: "bell.slash.fill")
                }
            }
        }
    }

    /// Font size with Fonts in «التخصيص» (build 106
    /// grouping; was a detached bottom «القراءة والتنبيه»
    /// section splitting fonts and prayer alerts apart).
    private var fontSizeCard: some View {
        SetCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L10n.t("fontSize")).font(AppFont.ui(size: 15.5, weight: .semibold))
                        Spacer()
                        Text(fontBadge).font(.caption2.bold()).foregroundStyle(Theme.goldText(scheme))
                            .padding(.horizontal, 10).padding(.vertical, 3)
                            .background(SetPal.gold.opacity(0.15)).clipShape(Capsule())
                    }
                    Slider(value: fontPercent, in: 90...120, step: 5).tint(SetPal.gold)
                        .accessibilityLabel(L10n.t("fontSize"))
                        .accessibilityValue(fontBadge)
                    HStack {
                        Text(setText("صغير", "smallWord")).font(.caption)
                            .foregroundStyle(SetPal.muted(scheme))
                        Spacer()
                        Text(setText("كبير", "largeWord")).font(.caption)
                            .foregroundStyle(SetPal.muted(scheme))
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .scrollReveal(7, key: "set-fontsize")
        .background(SetPal.card(scheme),
                    in: RoundedRectangle(cornerRadius: Theme.cardRadius))
        .padding(.bottom, 8)
    }

    /// Prayer notifications with location/adhan/alarm in
    /// «الصلاة والتنبيهات» (build 106 grouping).
    private var prayerAlertsCard: some View {
        SetCard {
                Button {
                    reminder10.toggle()
                    if reminder10 && notifOn {
                        // Permission FIRST, reschedule only on a
                        // grant: rescheduling while denied made
                        // the scheduler turn the master prayer
                        // switch (and salawat/Ramadan) off, so a
                        // denied 10-minute reminder killed alerts
                        // the user never touched. Denial reverts
                        // only this reminder and is surfaced.
                        let epoch = NotificationScheduler.epoch
                        NotifPermission.request { granted in
                            guard epoch == NotificationScheduler.epoch,
                                  reminder10 else { return }
                            if granted {
                                NotificationHelper.setReminder10(true)
                                toastCenterOpt?.show(
                                    setText("تم تفعيل التذكير قبل الصلاة بعشر دقائق", "earlyReminderOn"),
                                    icon: "bell.fill")
                            } else {
                                reminder10 = false
                                toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                         "Notifications are blocked in iOS Settings — enable them there first"),
                                    icon: "bell.slash.fill")
                            }
                        }
                    } else if !reminder10 {
                        NotificationHelper.setReminder10(false)
                        toastCenterOpt?.show(
                            setText("تم إيقاف التذكير المبكر", "earlyReminderOff"),
                            icon: "bell.fill")
                    } else {
                        // Master off: keep the preference only.
                        // No reschedule — it could only cancel
                        // other alerts or turn their switches off.
                        toastCenterOpt?.show(
                            setText("التذكير المبكر جاهز — فعّل التنبيهات الرئيسية ليعمل", "earlyReminderNeedsMain"),
                            icon: "bell.fill")
                    }
                } label: {
                    HStack(spacing: 13) {
                        Image(systemName: reminder10 ? "checkmark.square.fill" : "square")
                            .font(AppFont.ui(size: 24))
                            .foregroundStyle(reminder10 ? Theme.emeraldText(scheme) : SetPal.muted(scheme))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(setText("تذكير قبل الصلاة بعشر دقائق", "reminderTenBefore"))
                                .font(AppFont.ui(size: 15.5, weight: .semibold)).foregroundStyle(.primary)
                            Text(setText("تنبيه إضافي قبل الأذان", "extraAlertBeforeAdhan"))
                                .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                SetDivider()
                Button {
                    if notifOn {
                        notifOn = false
                        NotificationScheduler.rescheduleAll()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { refreshNotifStatus() }
                        toastCenterOpt?.show(L10n.t("notifOff"), icon: "bell.fill")
                    } else if !notifRequestInFlight {
                        // "On" only after permission grants, and
                        // never after a reset/restore that landed
                        // while permission was pending (epoch).
                        notifRequestInFlight = true
                        let epoch = NotificationScheduler.epoch
                        NotifPermission.request { granted in
                            notifRequestInFlight = false
                            guard epoch == NotificationScheduler.epoch
                            else { return }
                            if granted {
                                notifOn = true
                                NotificationScheduler.rescheduleAll()
                                toastCenterOpt?.show(L10n.t("notifOn"), icon: "bell.fill")
                            } else {
                                toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                                   "Notifications are blocked in iOS Settings — enable them there first"),
                                            icon: "bell.slash.fill")
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { refreshNotifStatus() }
                        }
                    }
                } label: {
                    HStack(spacing: 13) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(setText("تنبيهات الصلاة على هذا الجهاز", "prayerAlertsDevice"))
                                .font(AppFont.ui(size: 15.5, weight: .semibold)).foregroundStyle(.primary)
                            Text(setText("إشعار عند الأذان لكل صلاة مفعّلة في «منبه الصلاة»", "alertAtAdhanDesc"))
                                .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                        }
                        Spacer()
                        Text(notifBadge).font(.caption2.bold())
                            .foregroundStyle(notifOn ? .white : SetPal.gold)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .background(notifOn ? SetPal.emerald2 : SetPal.gold.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        }
        .scrollReveal(14, key: "set-prayer-alerts")
        .background(SetPal.card(scheme),
                    in: RoundedRectangle(cornerRadius: Theme.cardRadius))
        .padding(.bottom, 8)
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text(setText("سكينة — طمأنينة في كل لحظة", "sakinaTaglineFull"))
                .font(.caption).foregroundStyle(SetPal.muted(scheme))
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .font(.caption.bold()).foregroundStyle(SetPal.muted(scheme))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }

    private func burstIcon(_ index: Int) {
        NotificationCenter.default.post(name: .sakinaIconBurst, object: nil,
                                        userInfo: ["index": index])
    }

    /// Settings icon touch motion (build 94): the burst plays
    /// where the user can see it — navigation waits 160ms for
    /// the burst peak instead of covering the icon instantly.
    /// Cancellable and latest-tap-wins; immediate when icon
    /// motion is off / Reduce Motion. Guards inside the action
    /// stop a double tap stacking two pushes/sheets.
    private func touchNavigate(index: Int, _ action: @escaping () -> Void) {
        burstIcon(index)
        navTask?.cancel()
        guard MotionPrefs.icons else { action(); return }
        navTask = Task {
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled else { return }
            action()
        }
    }

    private func navRow(symbol: String, colors: [Color], title: String,
                        subtitle: String, dest: String, index: Int = 0,
                        entry: Int = 0) -> some View {
        Button {
            touchNavigate(index: index) {
                guard path.isEmpty, sheet == nil else { return }
                MotionPrefs.perform("motionPage", MotionPrefs.pageCurve) {
                    path.append(dest)
                }
            }
        } label: {
            SetRow(symbol: symbol, colors: colors, motionIndex: index,
                   title: title, subtitle: subtitle)
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .settingsRowEntry(entry, key: "set-nav-\(dest)")
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(SetPal.line(scheme), lineWidth: 1))
        .padding(.bottom, 8)
        .accessibilityLabel("\(title). \(subtitle)")
    }

    private func sheetRow(kind: SetSheetKind, symbol: String, colors: [Color],
                          iconText: String? = nil,
                          title: String, subtitle: String, index: Int = 0,
                          entry: Int = 0) -> some View {
        Button {
            touchNavigate(index: index) {
                guard path.isEmpty, sheet == nil else { return }
                MotionPrefs.presentSheet { sheet = kind }
            }
        } label: {
            SetRow(symbol: symbol, colors: colors, iconText: iconText,
                   motionIndex: index, title: title, subtitle: subtitle)
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .settingsRowEntry(entry, key: "set-sheet-\(kind)")
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(SetPal.line(scheme), lineWidth: 1))
        .padding(.bottom, 8)
        .accessibilityLabel("\(title). \(subtitle)")
    }

    @ViewBuilder private func sheetContent(_ which: SetSheetKind) -> some View {
        switch which {
        case .fonts: FontsPage()
        case .language: LanguagePage()
        case .alarm: AlarmPage()
        case .storage: StoragePage()
        case .appearance: AppearancePage()
        case .location: LocationPage()
        }
    }

    private var fontPercent: Binding<Double> {
        Binding(get: { min(120, max(90, fontSize / 24 * 100)) },
                set: { fontSize = 24 * $0 / 100 })
    }
    private var fontBadge: String {
        let v = fontSize / 24 * 100
        if v < 97.5 { return setText("صغير", "smallWord") }
        if v > 107.5 { return setText("كبير", "largeWord") }
        return setText("متوسط", "mediumWord")
    }
    private var notifBadge: String {
        if notifStatus == "denied" { return setText("محظورة", "blockedWord") }
        return notifOn ? setText("مفعّلة ✓", "enabledFemCheck") : setText("فعّل", "enableWord")
    }
    private func refreshNotifStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                // Build 98 (MED5): banners/sound off in iOS
                // Settings counts as blocked, not "ok".
                let styleOff = settings.alertSetting == .disabled
                    || settings.alertStyle == .none
                    || settings.soundSetting == .disabled
                notifStatus = (settings.authorizationStatus == .denied
                               || styleOff) ? "denied" : "ok"
                if settings.authorizationStatus == .denied && notifOn { notifOn = false }
            }
        }
    }
    private var appearanceLabel: String {
        appearance == "dark" ? setText("الداكن", "theDark")
            : appearance == "light" ? setText("الفاتح", "theLight")
            : setText("يتبع الجهاز", "systemMode")
    }
    private var methodShort: String {
        switch CalculationMethod(rawValue: method) ?? .egyptian {
        case .egyptian: return setText("الطريقة المصرية", "egyptianMethod")
        case .ummAlQura: return setText("أم القرى", "method_ummAlQura")
        case .muslimWorldLeague: return setText("رابطة العالم الإسلامي", "method_muslimWorldLeague")
        case .turkey: return setText("الشؤون الدينية التركية", "method_turkey")
        default: return (CalculationMethod(rawValue: method) ?? .egyptian).localizedName
        }
    }
    private var languageName: String {
        if !L10n.supported.contains(language) {
            return L10n.t("deviceLanguage")
        }
        return ["ar": "العربية", "en": "English", "tr": "Türkçe",
                "fr": "Français", "ur": "اردو",
                "id": "Bahasa Indonesia", "ms": "Bahasa Melayu"][language]
            ?? L10n.t("deviceLanguage")
    }
    private func applyPendingDest() {
        guard let dest = UserDefaults.standard.string(forKey: "settingsDest"), !dest.isEmpty else { return }
        UserDefaults.standard.set("", forKey: "settingsDest")
        let known: Set<String> = ["interface", "widget", "about", "motions",
            "fonts", "language", "appearance", "storage", "location",
            "perks", "ramadan", "icons", "adhan", "recitations"]
        guard known.contains(dest) else { path = []; return }
        MotionPrefs.perform("motionPage", MotionPrefs.pageCurve) {
            path = [dest]
        }
    }
}


/// «الأيقونات»: alternate-icon picker (carousel/grid), current
/// icon badge, apply / restore-original with toast feedback.
struct IconsPage: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var carousel = true
    @State private var selected = 0
    @State private var current: String? = UIApplication.shared.alternateIconName
    private var iconsSupported: Bool {
        UIApplication.shared.supportsAlternateIcons
    }
    private var selectedIsCurrent: Bool { current == "AltIcon\(selected + 1)" }
    private var names: [String] {
        [setText("زمردي", "iconNameEmerald"), setText("أسود وذهبي", "iconNameBlackGold"),
         setText("كحلي", "iconNameNavy"), setText("وردي ليلي", "iconNameNightPink"),
         setText("فاتح ذهبي", "iconNameLightGold"), setText("فيروزي", "iconNameTurquoise"),
         setText("برونزي", "iconNameBronze"), setText("بنفسجي", "iconNameViolet"),
         setText("عنبري", "iconNameAmber"), setText("أخضر فجر", "iconNameDawnGreen"),
         setText("لافندر", "iconNameLavender"), setText("ليلي ذهبي", "iconNameNightGold")]
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(setText("الأيقونات", "iconsSection")).font(AppFont.ui(size: 28, weight: .bold))
                if !iconsSupported {
                    Text(L10n.t("iconsUnsupported"))
                        .font(.subheadline).foregroundStyle(SetPal.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Picker("", selection: $carousel) {
                    Text(setText("كاروسيل", "carouselWord")).tag(true); Text(setText("شبكة", "gridWord")).tag(false)
                }.pickerStyle(.segmented)
                if carousel {
                    TabView(selection: $selected) {
                        ForEach(0..<12, id: \.self) { i in
                            VStack(spacing: 12) {
                                iconImage(i).frame(width: 180, height: 180)
                                    .clipShape(RoundedRectangle(cornerRadius: 40))
                                    .overlay(alignment: .topTrailing) {
                                        if current == "AltIcon\(i + 1)" { currentBadge }
                                    }
                                Text("\(i + 1) / 12 — \(names[i])").font(.headline)
                            }.tag(i)
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .always)).frame(height: 280)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 14)], spacing: 14) {
                        ForEach(0..<12, id: \.self) { i in
                            Button { selected = i } label: {
                                VStack(spacing: 6) {
                                    iconImage(i).frame(width: 76, height: 76)
                                        .clipShape(RoundedRectangle(cornerRadius: 18))
                                        .overlay(RoundedRectangle(cornerRadius: 18)
                                            .stroke(selected == i ? SetPal.gold : .clear, lineWidth: 3))
                                        .overlay(alignment: .topTrailing) {
                                            if current == "AltIcon\(i + 1)" {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(.white, SetPal.emerald2)
                                                    .offset(x: 5, y: -5)
                                            }
                                        }
                                    Text(names[i]).font(.caption).lineLimit(2)
                                        .multilineTextAlignment(.center)
                                }
                            }.buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
                        }
                    }
                }
                Button {
                    let name = "AltIcon\(selected + 1)"
                    UIApplication.shared.setAlternateIconName(name) { err in
                        DispatchQueue.main.async {
                            if err == nil { current = name; toastCenterOpt?.show(setText("تم تغيير أيقونة التطبيق", "iconChanged"), icon: "checkmark.circle.fill") }
                            else { toastCenterOpt?.show(setText("تعذّر تغيير الأيقونة", "iconChangeFailed"), icon: "exclamationmark.circle.fill") }
                        }
                    }
                } label: {
                    Text(selectedIsCurrent
                         ? setText("دي الأيقونة المستخدمة الآن", "thisIconInUse")
                         : setText("تطبيق الأيقونة", "applyIcon"))
                        .font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(selectedIsCurrent ? SetPal.muted(scheme)
                                    : SetPal.emerald2)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .disabled(selectedIsCurrent || !iconsSupported)
                .accessibilityLabel(names[selected])
                Button(current == nil
                       ? setText("الأيقونة الأصلية هي المستخدمة الآن", "originalIconInUse")
                       : setText("الرجوع للأيقونة الأصلية", "backToOriginalIcon")) {
                    UIApplication.shared.setAlternateIconName(nil) { err in
                        DispatchQueue.main.async {
                            if err == nil {
                                current = nil
                                toastCenterOpt?.show(setText("تم الرجوع للأيقونة الأصلية", "originalIconRestored"),
                                            icon: "checkmark.circle.fill")
                            } else {
                                toastCenterOpt?.show(setText("تعذّر تغيير الأيقونة", "iconChangeFailed"),
                                            icon: "exclamationmark.circle.fill")
                            }
                        }
                    }
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .disabled(current == nil || !iconsSupported)
                .frame(maxWidth: .infinity, minHeight: 44)
            }.padding(16).padding(.bottom, 124)
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("الأيقونات", "iconsSection"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            current = UIApplication.shared.alternateIconName
            if let current, current.hasPrefix("AltIcon"),
               let n = Int(current.dropFirst("AltIcon".count)),
               (1...12).contains(n) {
                selected = n - 1
            }
        }
    }
    private var currentBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark")
            Text(setText("المستخدمة الآن", "usedNow"))
        }
        .font(AppFont.ui(size: 11, weight: .bold)).foregroundStyle(.white)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(SetPal.emerald2).clipShape(Capsule())
        .padding(8)
    }
    /// Real alternate-icon artwork: ci/build.sh decodes each
    /// AltIconN.png.b64 into the AltIconN appiconset (for
    /// setAlternateIconName) and a loose AltIconPreviewN.png
    /// resource (for this preview). Exact-name lookup only —
    /// a prefix scan would match AltIcon10/11/12 for AltIcon1.
    /// Build 107: decoded previews are cached. This ran
    /// UIImage(contentsOfFile:) inside body, so every
    /// render of the carousel/grid re-read and re-decoded
    /// PNGs from disk (12 icons x every state change).
    private static let previewCache = NSCache<NSNumber, UIImage>()
    private func iconUIImage(_ i: Int) -> UIImage? {
        if let hit = Self.previewCache.object(
            forKey: NSNumber(value: i)) { return hit }
        let preview = "AltIconPreview\(i + 1)"
        var found: UIImage?
        if let path = Bundle.main.path(forResource: preview, ofType: "png"),
           let ui = UIImage(contentsOfFile: path) { found = ui }
        else if let ui = UIImage(named: preview) { found = ui }
        else {
            // Fallback: actool's loose alternate-icon files
            // (INCLUDE_ALL_APPICON_ASSETS), exact base name only.
            let base = "AltIcon\(i + 1)"
            for suffix in ["@3x", "@2x", ""] {
                let path = Bundle.main.bundlePath + "/" + base + suffix + ".png"
                if let ui = UIImage(contentsOfFile: path) {
                    found = ui; break
                }
            }
        }
        if let found {
            Self.previewCache.setObject(found,
                                        forKey: NSNumber(value: i))
        }
        return found
    }
    @ViewBuilder private func iconImage(_ i: Int) -> some View {
        if let ui = iconUIImage(i) {
            Image(uiImage: ui).resizable().scaledToFill()
        } else {
            ZStack {
                LinearGradient(colors: [SetPal.emerald, SetPal.emerald2], startPoint: .top, endPoint: .bottom)
                VStack(spacing: 6) {
                    Image(systemName: "moon.stars.fill").font(AppFont.ui(size: 44)).foregroundStyle(Theme.goldText(scheme))
                    Text(L10n.t("iconPreviewUnavailable")).font(.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
        }
    }
}

enum SetSheetKind: String, Identifiable {
    case fonts, language, alarm, storage, appearance, location
    var id: String { rawValue }
}

/// Pushed-page entry: website .52s page settle for
/// ordinary sections. Widget + interface pages run their
/// own staggered entry, so the whole-page transform is
/// skipped there to avoid a double animation.
struct DestinationEntry: ViewModifier {
    let dest: String
    func body(content: Content) -> some View {
        if dest == "widget" || dest == "interface" {
            content
        } else {
            content.modifier(PageEntryOnce())
        }
    }
}

// MARK: - الواجهة (full page, website system — copied complete from
// the Sakina website / approved preview: back «الإعدادات», title +
// gold diamond, intro, two live-preview cards البسيط/المميز with
// next prayer + remaining countdown, check + badge, instant switch
// with Sonner toast + undo, «جرّبها في الرئيسية», light/dark/system,
// «إيه الفرق؟», staggered entry motion, no duplicate header.)

struct InterfacePage: View {
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("appearance") private var appearance = "light"
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                backRow.entryStep(0, appeared)
                header.entryStep(1, appeared)
                Text(biText("اختر واجهة سكينة المناسبة ليك. الواجهة بتتطبق على التطبيق كله — نفس الخلفية والهوية في كل الصفحات، وشكل الرئيسية بيختلف بين الواجهتين. التبديل فوري.",
                             "Choose the Sakina interface that suits you. It applies across the whole app — the same ground and identity on every page, with a different Home layout in each. Switching is instant."))
                    .font(.subheadline).foregroundStyle(SetPal.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
                    .entryStep(2, appeared)
                HStack(alignment: .top, spacing: 12) {
                    ifaceCard(id: "simple", title: L10n.t("interfaceSimple"),
                              desc: L10n.t("interfaceSimpleDesc"), simple: true)
                        .entryStep(3, appeared)
                        .background(SetPal.card(scheme),
                                    in: RoundedRectangle(cornerRadius: Theme.cardRadius))
                    ifaceCard(id: "distinctive", title: L10n.t("interfaceDistinctive"),
                              desc: L10n.t("interfaceDistinctiveDesc"), simple: false)
                        .entryStep(4, appeared)
                        .background(SetPal.card(scheme),
                                    in: RoundedRectangle(cornerRadius: Theme.cardRadius))
                }
                tryButton.entryStep(5, appeared)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "circle.lefthalf.filled")
                            .font(AppFont.ui(size: 15, weight: .bold))
                            .foregroundStyle(Theme.goldText(scheme))
                        Text(L10n.t("appearance")).font(.headline)
                        Spacer()
                    }
                    appearanceSegment
                    Text(setText("المظهر بيطبق على التطبيق كله فورًا، في الواجهتين.",
                                 "appearanceAppliesAll"))
                        .font(.caption).foregroundStyle(SetPal.muted(scheme))
                }
                .entryStep(6, appeared)
                HStack(spacing: 8) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(AppFont.ui(size: 15, weight: .bold))
                        .foregroundStyle(Theme.goldText(scheme))
                    Text(setText("إيه الفرق؟", "whatsDifference")).font(.headline)
                    Spacer()
                }
                .padding(.top, 6)
                .entryStep(7, appeared)
                SetCard {
                    diffRow(icon: "leaf.fill",
                            colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)],
                            title: L10n.t("interfaceSimple"),
                            desc: setText("هادئ ونظيف — الصلاة القادمة وخطوات يومك في المقدمة، شكل طبيعي قريب من تطبيقات آيفون.",
                                          "simpleDescLong"))
                    SetDivider()
                    diffRow(icon: "sparkles",
                            colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)],
                            title: L10n.t("interfaceDistinctive"),
                            desc: setText("بطاقات غنية — أذكار وقبلة وآية اليوم وتقدّمك قدامك، والبطاقات تترتب بالسحب على ذوقك.",
                                          "distinctiveDescLong"))
                    SetDivider()
                    diffRow(icon: "arrow.left.arrow.right",
                            colors: [SetPal.hex(0xe3, 0xb3, 0x4e), SetPal.hex(0xa8, 0x7c, 0x1e)],
                            title: setText("الاتنين", "bothWord"),
                            desc: biText("نفس المواقيت والأذكار والمصحف والإعدادات والويدجت — الواجهة المختارة بتتطبق على كل الصفحات بنفس الخلفية والهوية، والفرق الأكبر في شكل الرئيسية. التبديل فوري وتقدر ترجع في أي وقت.",
                                          "Same times, adhkar, Quran, settings and widgets — the chosen interface applies on every page with the same ground and identity, and the biggest difference is the Home layout. Switching is instant."))
                }
                .entryStep(8, appeared)
            }
            .padding(16).padding(.bottom, 124)
        }
        .scrollProgressTracking()
        .overlay(alignment: .top) { ScrollProgressOverlay() }
        .background(SetPal.bg(scheme))
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard !appeared else { return }
            // Next runloop so the entrance pose renders first;
            // cancellable if the page is dismissed immediately.
            try? await Task.sleep(nanoseconds: 16_000_000)
            guard !Task.isCancelled else { return }
            if MotionPrefs.entrance {
                withAnimation(MotionPrefs.entranceCurve) { appeared = true }
            } else { appeared = true }
        }
    }

    private var backRow: some View {
        Button { MotionPrefs.presentSheet { dismiss() } } label: {
            HStack(spacing: 7) {
                Image(systemName: L10n.isRTL ? "chevron.right" : "chevron.left")
                    .font(AppFont.ui(size: 13, weight: .bold))
                    .frame(width: 30, height: 30)
                    .background(SetPal.emerald2.opacity(0.12)).clipShape(Circle())
                Text(L10n.t("settings")).font(AppFont.ui(size: 15, weight: .semibold))
            }
            .frame(minHeight: 44)
            .foregroundStyle(Theme.emeraldText(scheme))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                SetIcon(symbol: "square.grid.2x2.fill",
                        colors: [SetPal.hex(0x5b, 0x4b, 0xc4), SetPal.hex(0x3a, 0x2d, 0x8f)])
                Text(L10n.t("interface")).font(AppFont.ui(size: 28, weight: .bold))
                Rectangle().fill(SetPal.gold).frame(width: 9, height: 9)
                    .rotationEffect(.degrees(45))
                Spacer()
            }
            Capsule().fill(LinearGradient(colors: [SetPal.gold, SetPal.gold2],
                                          startPoint: .leading, endPoint: .trailing))
                .frame(width: 64, height: 4)
        }
    }

    private var tryButton: some View {
        Button {
            let title = interface == "distinctive"
                ? L10n.t("interfaceDistinctive") : L10n.t("interfaceSimple")
            toastCenterOpt?.show(setTextFmt("دي واجهة \(title)", "thisIsInterface", "\(title)"),
                        icon: "house.fill")
            NotificationCenter.default.post(name: .goToTab, object: nil,
                                            userInfo: ["tab": 0])
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "house.fill").font(AppFont.ui(size: 15, weight: .semibold))
                Text(setText("جرّبها في الرئيسية", "tryInHome"))
                    .font(AppFont.ui(size: 16, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                       startPoint: .top, endPoint: .bottom))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }

    private var appearanceSegment: some View {
        HStack(spacing: 0) {
            ForEach([("light", setText("فاتح", "light"), "sun.max.fill"),
                     ("dark", setText("داكن", "dark"), "moon.fill"),
                     ("system", setText("حسب النظام", "followSystem"), "iphone")], id: \.0) { item in
                Button {
                    haptic(true)
                    if MotionPrefs.press {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                            appearance = item.0
                        }
                    } else { appearance = item.0 }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item.2)
                            .font(AppFont.ui(size: 13, weight: .semibold))
                        Text(item.1)
                            .font(.subheadline.weight(appearance == item.0 ? .bold : .regular))
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                        .foregroundStyle(appearance == item.0 ? .white : SetPal.muted(scheme))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(appearance == item.0 ? SetPal.emerald : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                        .contentShape(Rectangle())
                }.buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
            }
        }
        .padding(4).background(SetPal.line(scheme).opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func diffRow(icon: String, colors: [Color],
                         title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            SetIcon(symbol: icon, colors: colors)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(AppFont.ui(size: 15.5, weight: .bold))
                Text(desc).font(.caption).foregroundStyle(SetPal.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    private func select(_ id: String, title: String) {
        guard interface != id else {
            toastCenterOpt?.show(setTextFmt("واجهة \(title) هي المستخدمة الآن", "interfaceInUseFmt", "\(title)"),
                        icon: "checkmark.circle.fill")
            return
        }
        let previous = interface
        let previousTitle = previous == "distinctive"
            ? L10n.t("interfaceDistinctive") : L10n.t("interfaceSimple")
        if MotionPrefs.page {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                interface = id
            }
        } else { interface = id }
        toastCenterOpt?.show("\(L10n.t("switchedTo")) \(title)",
                    icon: "square.grid.2x2.fill") {
            if MotionPrefs.page {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                    interface = previous
                }
            } else { interface = previous }
            toastCenterOpt?.show("\(L10n.t("switchedTo")) \(previousTitle)",
                        icon: "arrow.uturn.backward")
        }
    }

    private func ifaceCard(id: String, title: String, desc: String, simple: Bool) -> some View {
        let selected = interface == id
        return Button { select(id, title: title) } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Theme.pageGround(scheme, simple: simple))
                        .frame(height: 184)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(simple ? L10n.t("homeTab") : HomeData.greeting)
                            .font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.85)
                            .padding(.trailing, 34)
                            .foregroundStyle(scheme == .dark ? .white : SetPal.emerald)
                        TimelineView(.periodic(from: .now, by: 30)) { context in
                            let next = PrayerDayCache
                                .nextAndPrevious(at: context.date).next
                            RoundedRectangle(cornerRadius: 12)
                                .fill(LinearGradient(colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                                              SetPal.hex(0x07, 0x3d, 0x2b)],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(height: 76)
                                .overlay(
                                    VStack(alignment: .leading, spacing: 1) {
                                        HStack(spacing: 5) {
                                            Image(systemName: "moon.fill")
                                                .font(AppFont.ui(size: 11, weight: .bold))
                                                .foregroundStyle(SetPal.gold2)
                                            Text(L10n.t("nextPrayer")).font(.caption2)
                                        }
                                            .foregroundStyle(.white.opacity(0.8))
                                        Text(next.0.localizedName)
                                            .font(.headline.bold()).foregroundStyle(.white)
                                            .lineLimit(1).minimumScaleFactor(0.85)
                                        Text("\(Fmt.time(next.1)) · \(setText("متبقي", "remaining")) \(Fmt.countdown(next.1.timeIntervalSince(context.date)))")
                                            .font(.caption.bold()).foregroundStyle(SetPal.gold2)
                                            .monospacedDigit().lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 10)
                                )
                        }
                        if !simple {
                            HStack(spacing: 6) {
                                ForEach(["sunrise.fill", "moon.fill", "location.north.fill",
                                         "building.columns.fill"], id: \.self) { s in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(scheme == .dark
                                              ? Color.white.opacity(0.14)
                                              : SetPal.emerald.opacity(0.10)).frame(height: 30)
                                        .overlay(Image(systemName: s)
                                            .font(AppFont.ui(size: 14, weight: .semibold))
                                            .foregroundStyle(SetPal.gold2))
                                }
                            }
                            RoundedRectangle(cornerRadius: 8)
                                .fill(scheme == .dark
                                      ? Color.white.opacity(0.07)
                                      : Color.white).frame(height: 22)
                        } else {
                            HStack(spacing: 6) {
                                ForEach(Array(zip(
                                    [SetPal.hex(0xe9, 0xe6, 0xfb), SetPal.hex(0xfb, 0xf0, 0xd7),
                                     SetPal.hex(0xdf, 0xf2, 0xe8), SetPal.hex(0xfb, 0xe7, 0xe4)],
                                    ["sunrise.fill", "moon.fill", "location.north.fill",
                                     "building.columns.fill"])), id: \.1) { c, s in
                                    Circle().fill(c).frame(height: 30)
                                        .overlay(Image(systemName: s)
                                            .font(AppFont.ui(size: 13, weight: .semibold))
                                            .foregroundStyle(Theme.emeraldText(scheme)))
                                }
                            }
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white).frame(height: 22)
                        }
                    }
                    .padding(12)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(AppFont.ui(size: 12, weight: .heavy)).foregroundStyle(.white)
                            .frame(width: 27, height: 27)
                            .background(SetPal.hex(0x0e, 0x6b, 0x4f)).clipShape(Circle())
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        Circle().stroke(SetPal.muted(scheme).opacity(0.45), lineWidth: 2)
                            .frame(width: 25, height: 25)
                            .padding(9)
                    }
                }
                HStack(spacing: 7) {
                    Image(systemName: simple ? "leaf.fill" : "sparkles")
                        .font(AppFont.ui(size: 15, weight: .bold))
                        .foregroundStyle(simple ? SetPal.emerald2 : SetPal.hex(0x5b, 0x4b, 0xc4))
                    Text(title).font(.headline).foregroundStyle(.primary)
                }
                Text(desc).font(.caption).foregroundStyle(SetPal.muted(scheme))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 5) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "hand.tap.fill")
                        .font(AppFont.ui(size: 11, weight: .bold))
                    Text(selected ? L10n.t("usedNow") : L10n.t("tapToTry"))
                        .font(.caption2.bold())
                }
                    .foregroundStyle(selected ? SetPal.emerald2 : SetPal.muted(scheme))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background((selected ? SetPal.emerald2 : SetPal.muted(scheme)).opacity(0.12))
                    .clipShape(Capsule())
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(selected ? SetPal.gold : SetPal.line(scheme),
                        lineWidth: selected ? 2 : 1))
            .shadow(color: selected ? SetPal.gold.opacity(0.30) : .clear,
                    radius: 9, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
        .animation(MotionPrefs.anim("motionPress", MotionPrefs.pressCurve), value: selected)
    }
}

/// Website staggered entrance for pushed sections: y20 + scale
/// .985 + fade, .65s back-out, stagger .055 capped at step 8 —
/// driven by the page's own appeared state so it plays once on
/// entry without duplicating content during the navigation
/// push, and instant when the entrance switch / Reduce Motion
/// is off. Pages set `appeared` from a cancellable task.
extension View {
    func entryStep(_ index: Int, _ appeared: Bool) -> some View {
        let enabled = MotionPrefs.entrance
        return self
            .opacity(appeared || !enabled ? 1 : 0)
            .scaleEffect(appeared || !enabled ? 1 : 0.985)
            .offset(y: appeared || !enabled ? 0 : 20)
            // Posed invisible = not tappable, not VoiceOver-
            // reachable (build 98); both return with `appeared`.
            .allowsHitTesting(appeared || !enabled)
            .accessibilityHidden(!appeared && enabled)
            .animation(enabled
                       ? MotionPrefs.entranceCurve
                           .delay(index <= 5
                                  ? Double(max(index, 0)) * 0.055 : 0)
                       : nil,
                       value: appeared)
    }
}

// MARK: - المظهر (sheet: mode segment + colour themes)

struct AppearancePage: View {
    @AppStorage("appearance") private var appearance = "light"
    @AppStorage("accentTheme") private var accentTheme = "emerald"
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var appeared = false
    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: L10n.t("appearance"),
                           subtitle: setText("فاتح أو داكن أو حسب نظام جهازك، مع ثيمات ألوان",
                                             "appearanceOptionsDesc"))
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 0) {
                        modeButton("light", setText("فاتح", "light"))
                        modeButton("dark", setText("داكن", "dark"))
                        modeButton("system", setText("حسب النظام", "followSystem"))
                    }
                    .padding(4)
                    .background(SetPal.line(scheme).opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .entryStep(0, appeared)
                    Text(setText("ثيم الألوان", "colourTheme")).font(.headline)
                        .entryStep(1, appeared)
                    HStack(spacing: 12) {
                        accentCard("emerald", setText("زمردي وذهبي", "emeraldAndGold"),
                                   [SetPal.hex(0x0b, 0x4f, 0x3a), SetPal.hex(0xc6, 0x9a, 0x3d), SetPal.hex(0xfa, 0xf6, 0xec)])
                        accentCard("blackgold", setText("أسود وذهبي", "iconNameBlackGold"),
                                   [Color.black, SetPal.hex(0xdd, 0xb1, 0x5e), SetPal.hex(0x2c, 0x21, 0x10)])
                        accentCard("navy", setText("كحلي هادئ", "calmNavy"),
                                   [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x7a, 0x9b, 0xe0), SetPal.hex(0xe8, 0xee, 0xf8)])
                    }
                    .entryStep(2, appeared)
                    Text(setText("ثيم الألوان والمظهر بيتطبقوا على التطبيق كله فورًا.",
                                 "themeAppliesAll"))
                        .font(.caption).foregroundStyle(SetPal.muted(scheme))
                        .entryStep(3, appeared)
                }
                .padding(.horizontal, 20)
            }
            SetDoneButton()
        }
        .background(SetPal.bg(scheme))
        .task {
            guard !appeared else { return }
            // Next runloop so the entrance pose renders first;
            // cancellable if the page is dismissed immediately.
            try? await Task.sleep(nanoseconds: 16_000_000)
            guard !Task.isCancelled else { return }
            if MotionPrefs.entrance {
                withAnimation(MotionPrefs.entranceCurve) { appeared = true }
            } else { appeared = true }
        }
    }
    private func modeButton(_ key: String, _ label: String) -> some View {
        Button {
            haptic(true)
            if MotionPrefs.press {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                    appearance = key
                }
            } else { appearance = key }
            toastCenterOpt?.show(key == "system" ? setText("المظهر يتبع نظام جهازك", "appearanceFollowsSystem")
                        : key == "dark" ? setText("المظهر الداكن", "darkAppearance")
                        : setText("المظهر الفاتح", "lightAppearance"), icon: "moon.fill")
        } label: {
            Text(label).font(.subheadline.weight(appearance == key ? .bold : .regular))
                .foregroundStyle(appearance == key ? .white : SetPal.muted(scheme))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(appearance == key ? SetPal.emerald : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.12))
    }
    private func accentCard(_ key: String, _ label: String, _ dots: [Color]) -> some View {
        Button {
            if MotionPrefs.press {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                    accentTheme = key
                }
            } else { accentTheme = key }
            toastCenterOpt?.show(setText("تم تطبيق الثيم على التطبيق كله", "themeAppliedAll"),
                        icon: "paintpalette.fill")
        } label: {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    ForEach(dots, id: \.self) { c in
                        Circle().fill(c).frame(width: 22, height: 22)
                            .overlay(Circle().stroke(SetPal.line(scheme), lineWidth: 1))
                    }
                }
                Text(label).font(.caption.bold()).foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Image(systemName: "checkmark.circle.fill")
                    .font(AppFont.ui(size: 16))
                    .foregroundStyle(accentTheme == key ? SetPal.gold : Color.clear)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(accentTheme == key ? SetPal.gold : SetPal.line(scheme),
                        lineWidth: accentTheme == key ? 2 : 1))
            .shadow(color: accentTheme == key ? SetPal.gold.opacity(0.30) : .clear,
                    radius: 8, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .animation(MotionPrefs.anim("motionPress", MotionPrefs.pressCurve), value: accentTheme == key)
    }
}

// MARK: - اللغة (sheet)

struct LanguagePage: View {
    @AppStorage("language") private var language = ""
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.toastCenter) private var toastCenterOpt
    private var langs: [(String, String, String)] {
        // Device option first (build 92): choosing a language used
        // to be one-way. "" = follow the iPhone language live.
        [("device", L10n.t("deviceLanguage"), L10n.t("deviceLanguageDesc")),
         ("ar", "العربية", "Arabic"), ("en", "English", "English"),
         ("tr", "Türkçe", "Turkish"), ("fr", "Français", "French"),
         ("ur", "اردو", "Urdu"), ("id", "Bahasa Indonesia", "Indonesian"),
         ("ms", "Bahasa Melayu", "Malay")]
    }
    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: L10n.t("language"),
                           subtitle: setText("لغة واجهة التطبيق — الأذكار والآيات بالعربية كما هي",
                                             "interfaceLangNote"))
            ScrollView {
                SetCard {
                    ForEach(Array(langs.enumerated()), id: \.offset) { index, lang in
                        if index > 0 { SetDivider() }
                        Button {
                            language = lang.0
                            if lang.0 == "device" {
                                UserDefaults.standard.set(true, forKey: "languageExplicit")
                                UserDefaults(suiteName: WidgetSync.appGroup)?
                                    .set("device", forKey: "sakina.language")
                            } else {
                                UserDefaults.standard.set(true, forKey: "languageExplicit")
                                UserDefaults(suiteName: WidgetSync.appGroup)?
                                    .set(lang.0, forKey: "sakina.language")
                            }
                            WidgetSync.sync()
                            toastCenterOpt?.show("\(L10n.t("languageChanged")): \(lang.1)", icon: "globe")
                            MotionPrefs.presentSheet { dismiss() }
                        } label: {
                            HStack(spacing: 13) {
                                SetIcon(symbol: "globe",
                                        colors: [SetPal.hex(0x14, 0xb8, 0xa6),
                                                 SetPal.hex(0x0d, 0x7a, 0x6e)])
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lang.1).font(AppFont.ui(size: 15.5, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Text(lang.2).font(AppFont.ui(size: 12.5))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                                Spacer()
                                if language == lang.0
                                    || (lang.0 == "ar"
                                        && !L10n.supported.contains(language)
                                        && language != "device") {
                                    Text(setText("الحالية", "currentWord")).font(.caption2.bold())
                                        .foregroundStyle(Theme.emeraldText(scheme))
                                        .padding(.horizontal, 10).padding(.vertical, 4)
                                        .background(SetPal.emerald2.opacity(0.12))
                                        .clipShape(Capsule())
                                }
                                Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                    .font(AppFont.ui(size: 13, weight: .semibold))
                                    .foregroundStyle(SetPal.muted(scheme))
                            }
                            .padding(.horizontal, 16).padding(.vertical, 13)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        .accessibilityLabel(lang.1)
                        .accessibilityAddTraits(
                            language == lang.0 ? [.isSelected] : [])
                    }
                }
                .padding(.horizontal, 20)
                Text(L10n.t("langNote")).font(.caption)
                    .foregroundStyle(SetPal.muted(scheme))
                    .padding(.horizontal, 20).padding(.top, 12)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(L10n.t("language"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - الخطوط (sheet)

struct FontsPage: View {
    @AppStorage("fontFamily") private var fontFamily = "default"
    @AppStorage("quranFontSize") private var fontSize = 24.0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.toastCenter) private var toastCenterOpt
    // Ten genuinely distinct options (build 92): each is a unique
    // system design + weight (+ width) combination that renders
    // Arabic on-device. Latin family names are gone — those fonts
    // have no Arabic glyphs, so previews promised a shape the text
    // never had. Keys are unchanged for backup compatibility.
    // previewFont below is the exact applied combination; AppFont
    // (Theme.swift) must mirror this table — see build-92 report.
    private var fonts: [(String, String, String)] {
        [("default", setText("الكلاسيكي", "fontClassic"),
          biText("واجهة نظيفة زي الموقع، وسيريف للمصحف فقط",
                 "Clean website-like interface, serif for the Quran only")),
         ("serif", setText("المزخرف", "fontDecorated"),
          setText("سيريف عريض واضح ومريح للقراءة الطويلة", "fontDescSerif")),
         ("rounded", setText("المستدير", "fontRoundedName"),
          setText("مستدير عصري ونظيف للواجهة والأذكار", "fontDescRounded")),
         ("georgia", setText("سيريف أنيق", "fontElegantName"),
          setText("سيريف خفيف أنيق بحجم أكبر قليلًا", "fontDescGeorgia")),
         ("palatino", setText("سيريف الكتب", "fontBookName"),
          setText("سيريف متوسط هادئ ومقروء كالكتب", "fontDescPalatino")),
         ("avenir", setText("عصري هندسي", "fontGeometricName"),
          setText("هندسي متوسط بعرض أوسع", "fontDescAvenir")),
         ("helvetica", setText("نظيف بسيط", "fontCleanName"),
          setText("نظيف خفيف بسيط للواجهة", "fontDescHelvetica")),
         ("times", setText("سيريف الصحف", "fontNewspaperName"),
          setText("سيريف مضغوط كالصحف الكلاسيكية", "fontDescTimes")),
         ("courier", setText("آلة كاتبة", "fontTypewriterName"),
          setText("أحادي العرض مميز كالآلة الكاتبة", "fontDescCourier")),
         ("heavy", setText("عريض غامق", "fontHeavyName"),
          setText("خط عريض غامق واضح لكل التطبيق", "fontDescHeavy"))]
    }
    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: L10n.t("fonts"),
                           subtitle: setText("خط التطبيق كله — جرّب وشوف بنفسك", "wholeAppFontDesc"))
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(fonts, id: \.0) { font in
                        Button {
                            fontFamily = font.0
                            toastCenterOpt?.show(setText("تم تطبيق الخط على التطبيق كله", "fontAppliedWord"),
                                        icon: "textformat")
                            MotionPrefs.presentSheet { dismiss() }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(font.1).font(.headline).foregroundStyle(.primary)
                                        Text(font.2).font(.caption)
                                            .foregroundStyle(SetPal.muted(scheme))
                                    }
                                    Spacer()
                                    if fontFamily == font.0 {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Theme.emeraldText(scheme))
                                    }
                                }
                                Text("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                                    .font(previewFont(font.0))
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.top, 6)
                                // Interface sample too (build
                                // 106): the basmala alone hid
                                // that the default set the
                                // whole UI in serif.
                                Text(biText("سكينة — طمأنينة في كل لحظة",
                                            "Sakina — calm in every moment"))
                                    .font(previewUIFont(font.0))
                                    .foregroundStyle(SetPal.muted(scheme))
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.bottom, 6)
                            }
                            .padding(16)
                            .background(SetPal.card(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18)
                                .stroke(fontFamily == font.0 ? SetPal.gold : SetPal.line(scheme),
                                        lineWidth: fontFamily == font.0 ? 2 : 1))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        .accessibilityLabel("\(font.1). \(font.2)")
                        .accessibilityAddTraits(
                            fontFamily == font.0 ? [.isSelected] : [])
                    }
                    Text(L10n.t("fontNote"))
                        .font(.caption).foregroundStyle(SetPal.muted(scheme))
                }
                .padding(.horizontal, 20)
            }
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(L10n.t("fonts"))
        .navigationBarTitleDisplayMode(.inline)
    }
    /// Exact applied combination per option (design/weight/width),
    /// so the preview is what the whole app gets — no custom Latin
    /// fonts, no silent Arabic fallback.
    /// Interface-text sample per option: same design the
    /// app UI actually gets (default = clean sans, build
    /// 106; its serif is Qur'an-only, shown above).
    private func previewUIFont(_ key: String) -> Font {
        switch key {
        case "serif", "georgia", "palatino", "times":
            return .system(size: 15, weight: .semibold, design: .serif)
        case "rounded":
            return .system(size: 15, weight: .semibold, design: .rounded)
        case "courier":
            return .system(size: 15, weight: .semibold, design: .monospaced)
        case "heavy":
            return .system(size: 15, weight: .heavy, design: .default)
        default:
            return .system(size: 15, weight: .semibold, design: .default)
        }
    }
    private func previewFont(_ key: String) -> Font {
        switch key {
        case "serif":
            return .system(size: fontSize, weight: .semibold, design: .serif)
        case "rounded":
            return .system(size: fontSize, weight: .regular, design: .rounded)
        case "georgia":
            return .system(size: fontSize + 2, weight: .light, design: .serif)
        case "palatino":
            return .system(size: fontSize, weight: .medium, design: .serif)
        case "avenir":
            return .system(size: fontSize, weight: .medium, design: .default)
                .width(.expanded)
        case "helvetica":
            return .system(size: fontSize, weight: .light, design: .default)
        case "times":
            return .system(size: fontSize, weight: .regular, design: .serif)
                .width(.condensed)
        case "courier":
            return .system(size: fontSize, weight: .regular, design: .monospaced)
        case "heavy":
            return .system(size: fontSize, weight: .heavy, design: .default)
        default: // classic: serif mushaf, regular weight
            return .system(size: fontSize, weight: .regular, design: .serif)
        }
    }
}

// MARK: - منبه الصلاة (sheet, per-prayer bells)

struct AlarmPage: View {
    @AppStorage("notifOn") private var notifOn = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var refresh = 0
    @State private var suppressNotifToast = false
    var body: some View {
        VStack(spacing: 0) {
            SetSheetHeader(title: setText("منبه الصلاة", "alarm"),
                           subtitle: setText("تنبيه عند الأذان لكل صلاة — اضغط للتشغيل أو الإيقاف",
                                             "alertAtAdhanToggle"))
            ScrollView {
                VStack(spacing: 14) {
                    SetCard {
                        HStack(spacing: 13) {
                            SetIcon(symbol: "bell.badge.fill",
                                    colors: [SetPal.hex(0xf6, 0x8b, 0x3c),
                                             SetPal.hex(0xe0, 0x5e, 0x13)])
                            VStack(alignment: .leading, spacing: 2) {
                                Text(setText("تنبيهات الصلاة على هذا الجهاز", "prayerAlertsDevice"))
                                    .font(AppFont.ui(size: 15.5, weight: .semibold))
                                Text(notifOn
                                     ? setText("المفاتيح تحت شغالة فعليًا", "switchesBelowActive")
                                     : setText("شغّلها الأول علشان مفاتيح الصلوات تشتغل", "enableFirstSwitches"))
                                    .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                            }
                            Spacer()
                            Toggle("", isOn: $notifOn).labelsHidden().tint(SetPal.emerald2)
                                .accessibilityLabel(L10n.t("prayerAlerts"))
                        }
                        .padding(.horizontal, 16).padding(.vertical, 13)
                        .onChange(of: notifOn) { _, on in
                            if suppressNotifToast { suppressNotifToast = false; return }
                            guard on else {
                                NotificationScheduler.rescheduleAll()
                                toastCenterOpt?.show(L10n.t("notifOff"), icon: "bell.fill")
                                return
                            }
                            let epoch = NotificationScheduler.epoch
                            NotifPermission.request { granted in
                                guard epoch == NotificationScheduler.epoch,
                                      notifOn else { return }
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
                    SetCard {
                        ForEach(Array(Prayer.allCases.enumerated()), id: \.offset) { index, prayer in
                            if index > 0 { SetDivider() }
                            alarmRow(prayer)
                        }
                    }
                    .opacity(notifOn ? 1 : 0.55)
                    Text(L10n.t("notifRenewNote")).font(.caption)
                        .foregroundStyle(SetPal.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
            }
            SetDoneButton()
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("منبه الصلاة", "alarm"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func alarmRow(_ prayer: Prayer) -> some View {
        let time = PrayerDayCache.times(on: Date()).time(for: prayer)
        let key = "bell-\(prayer.rawValue)"
        let on = UserDefaults.standard.object(forKey: key) as? Bool ?? true
        return HStack(spacing: 13) {
            SetIcon(symbol: "bell.fill",
                    colors: [SetPal.hex(0xf6, 0x8b, 0x3c), SetPal.hex(0xe0, 0x5e, 0x13)])
            VStack(alignment: .leading, spacing: 2) {
                Text(prayer.localizedName).font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(prayer.isPrayer ? Fmt.time(time)
                     : "\(Fmt.time(time)) — \(setText("علامة وقت، بدون تنبيه", "timeMarkNoAlert"))")
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
            if prayer.isPrayer {
                Toggle("", isOn: Binding(
                    get: { on },
                    set: { newValue in
                        UserDefaults.standard.set(newValue, forKey: key)
                        refresh += 1
                        if newValue {
                            // Permission before any reschedule:
                            // rescheduling while denied turned
                            // the master switch off. Denial
                            // reverts only this bell, surfaced.
                            let epoch = NotificationScheduler.epoch
                            NotifPermission.request { granted in
                                // Bell switched back off while the
                                // request was in flight wins: no
                                // late enabled/blocked toast.
                                guard epoch == NotificationScheduler.epoch,
                                      UserDefaults.standard.object(
                                        forKey: key) as? Bool ?? true
                                else { return }
                                if granted {
                                    NotificationScheduler.rescheduleAll()
                                    toastCenterOpt?.show(setTextFmt("تنبيه \(prayer.localizedName) مفعّل عند الأذان", "alertEnabledAtAdhan", "\(prayer.localizedName)"),
                                                icon: "bell.fill")
                                } else {
                                    UserDefaults.standard.set(false, forKey: key)
                                    refresh += 1
                                    toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                                icon: "bell.slash.fill")
                                }
                            }
                        } else {
                            NotificationScheduler.rescheduleAll()
                            toastCenterOpt?.show(setTextFmt("تم إيقاف تنبيه \(prayer.localizedName)", "alertTurnedOffFmt", "\(prayer.localizedName)"),
                                        icon: "bell.fill")
                        }
                    }))
                .labelsHidden().tint(SetPal.emerald2)
                .disabled(!notifOn)
                .accessibilityLabel(prayer.localizedName)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .id("\(prayer.rawValue)-\(refresh)")
    }
}

