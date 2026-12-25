import SwiftUI
import UniformTypeIdentifiers
import UIKit

/// Home in the two website interfaces, genuinely different in structure:
/// «المميز» rich cards (greeting, hero + night marks, adhkar/qibla/mosques
/// grid, white days, quick access, salawat, wird, verse, moment dhikr,
/// progress) and «البسيط» calm (title, اليوم/المواقيت/الأذكار segments,
/// hero with alert buttons, icon row, start reading, «يومك ببساطة» steps).
struct HomeView: View {
    @Binding var tab: Int
    @Environment(\.colorScheme) private var scheme
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("homeOrder") private var orderRaw = "next,carousel,grid,white,ramadan,quick,salawat,wird,verse,moment,progress"
    @AppStorage("motionCarousel") private var carouselMotion = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("notifOn") private var notifOn = false
    @AppStorage("haptics") private var hapticsOn = true
    @EnvironmentObject var toasts: ToastCenter
    @State private var showCalendar = false
    @State private var showSearch = false
    @State private var showRamadan = false
    @State private var showQibla = false
    @State private var showFeatures = false
    @State private var showLearn = false
    @State private var showMosques = false
    @State private var arranging = false
    @State private var carouselIndex = 0
    @State private var segment = 0
    @State private var dhikrIndex = 0
    @State private var dhikrCount = 0
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var refresh = 0
    @State private var scrollOffset: CGFloat = 0
    @State private var draggingCard: String?

    var distinctive: Bool { interface == "distinctive" }

    /// Sanitised against values stored by older Sakina versions on the same
    /// device: unknown/duplicate card ids are dropped, never trusted.
    static let knownCards = ["next", "carousel", "grid", "white", "ramadan", "quick",
                             "salawat", "wird", "verse", "moment", "progress"]
    /// Sanitised + completed: stored order first, missing known cards appended
    /// in website order, so reorder always drives the real layout.
    var order: [String] {
        var seen = Set<String>()
        let cleaned = orderRaw.split(separator: ",").map(String.init)
            .filter { Self.knownCards.contains($0) && seen.insert($0).inserted }
        return cleaned + Self.knownCards.filter { !seen.contains($0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    Color.clear.frame(height: 0)
                        .background(GeometryReader { geo in
                            Color.clear.preference(key: ScrollOffsetKey.self,
                                                   value: -geo.frame(in: .named("homeScroll")).minY)
                        })
                    if distinctive { distinctiveHome } else { simpleHome }
                }
                .padding(.horizontal, 16).padding(.bottom, 120)
            }
            .coordinateSpace(name: "homeScroll")
            .onPreferenceChange(ScrollOffsetKey.self) { scrollOffset = $0 }
            .overlay(alignment: .top) { ScrollProgressBar(offset: scrollOffset) }
            .overlay(alignment: .bottomTrailing) {
                FloatingQuickMenu(actions: [
                    ("calendar", L10n.t("calendar"), { showCalendar = true }),
                    ("magnifyingglass", L10n.t("quickSearch"), { showSearch = true }),
                    ("location.north.fill", L10n.t("qiblaWord"), { showQibla = true }),
                    ("square.grid.2x2.fill", L10n.t("allSections"), { showFeatures = true })
                ])
                .padding(.trailing, 16).padding(.bottom, 96)
            }
            .background(Theme.bg(scheme, distinctive: distinctive))
            .navigationBarHidden(true)
            .sheet(isPresented: $showCalendar) { CalendarSheet() }
            .sheet(isPresented: $showSearch) { QuickSearchSheet(tab: $tab) }
            .sheet(isPresented: $showRamadan) { RamadanView() }
            .sheet(isPresented: $showQibla) { QiblaSheet() }
            .sheet(isPresented: $showFeatures) { FeaturesSheet(tab: $tab) }
            .sheet(isPresented: $showLearn) { LearnPrayerSheet() }
            .sheet(isPresented: $showMosques) { MosquesSheet() }
            .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        }
    }

    // MARK: - «المميز» rich interface

    @ViewBuilder var distinctiveHome: some View {
        header.staggeredEntry(0)
        ForEach(Array(order.enumerated()), id: \.element) { idx, card in
            distinctiveCard(card)
                .staggeredEntry(idx + 1)
                .opacity(draggingCard == card ? 0.55 : 1)
                .onDrag {
                    guard arranging, MotionPrefs.drag else {
                        return NSItemProvider(object: "" as NSString)
                    }
                    draggingCard = card
                    return NSItemProvider(object: card as NSString)
                }
                .onDrop(of: [.text], delegate: CardDropDelegate(
                    item: card, dragging: $draggingCard) { from, to in
                    liveReorder(from: from, to: to)
                })
        }
        customizeCard
        closingLine
    }

    @ViewBuilder func distinctiveCard(_ card: String) -> some View {
        switch card {
        case "next": heroCard(compact: false)
        case "carousel": todayCarousel
        case "grid":
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                gridCard("sunrise.fill", L10n.t("morningAdhkar"), L10n.t("startYourDay"), [.orange, .pink]) { openAdhkar("morning") }
                gridCard("moon.fill", L10n.t("sleepAdhkar"), L10n.t("itsTime"), [.indigo, .purple]) { openAdhkar("sleep") }
                gridCard("location.north.fill", L10n.t("qiblaWord"), L10n.t("kaabaDirection"), [Theme.emerald, .teal]) { showQibla = true }
                gridCard("building.columns.fill", L10n.t("nearbyMosques"), L10n.t("nearestToYou"), [Theme.gold, .orange]) { openMosques() }
            }
        case "white": whiteDaysCard
        case "ramadan": ramadanCard
        case "quick": quickAccess
        case "salawat": salawatCard
        case "wird": wirdCard
        case "verse": verseCard
        case "moment": momentDhikrCard
        default: progressCard
        }
    }

    func liveReorder(from: String, to: String) {
        var list = order
        guard let a = list.firstIndex(of: from), let b = list.firstIndex(of: to), a != b else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            list.move(fromOffsets: IndexSet(integer: a), toOffset: b > a ? b + 1 : b)
            orderRaw = list.joined(separator: ",")
        }
    }

    var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(HomeData.greeting).font(.title2.bold())
                Text("\(Prefs.city.name) • \(Fmt.hijri(Date()))")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            roundButton("calendar", L10n.t("calendar")) { showCalendar = true }
            roundButton("magnifyingglass", L10n.t("quickSearch")) { showSearch = true }
        }
        .padding(.top, 8)
    }

    func roundButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.emerald)
                .frame(width: 44, height: 44)
                .background(Theme.card(scheme)).clipShape(Circle())
                .overlay(Circle().stroke(Theme.gold.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }

    func gridCard(_ icon: String, _ title: String, _ sub: String, _ colors: [Color],
                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                GradientIcon(symbol: icon, colors: colors, size: 44)
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(sub).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14).background(Theme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressStyle())
    }

    var whiteDaysCard: some View {
        let day = HomeData.hijriDay()
        let inside = (13...15).contains(day)
        let left = HomeData.daysToWhiteDays()
        return Button { showCalendar = true } label: {
            HStack(spacing: 12) {
                GradientIcon(symbol: "moon.stars.fill", colors: [Theme.gold, Theme.goldLight], size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("whiteDays")).font(.headline).foregroundStyle(.primary)
                    Text(inside ? "\(day) / ١٣–١٥" : "\(L10n.t("remainingWord")) \(left)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    ForEach([13, 14, 15], id: \.self) { d in
                        Text("\(d)").font(.caption.bold())
                            .frame(width: 34, height: 34)
                            .background(day == d ? Theme.gold : Theme.gold.opacity(0.14))
                            .foregroundStyle(day == d ? .white : Theme.gold)
                            .clipShape(Circle())
                    }
                }
            }
            .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressStyle())
    }

    var quickAccess: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: L10n.t("quickAccess"))
                Text(L10n.t("quickAccessSub")).font(.caption).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(quickItems, id: \.0) { item in
                    quickItem(item.1, item.2, item.3) { trackQuick(item.0); item.4() }
                }
            }
        }
    }

    /// Quick access genuinely ordered by the user's own tap counts.
    var quickItems: [(String, String, String, [Color], () -> Void)] {
        let all: [(String, String, String, [Color], () -> Void)] = [
            ("duas", "hands.sparkles.fill", L10n.t("duas"), [.pink, .orange], { openAdhkar("duas") }),
            ("khatma", "book.closed.fill", L10n.t("khatma"), [.indigo, .purple], { tab = 2 }),
            ("learn", "figure.stand", L10n.t("learnPrayer"), [Theme.emerald, .teal], { showLearn = true }),
            ("sections", "square.grid.2x2.fill", L10n.t("allSections"), [Theme.gold, .orange], { showFeatures = true })
        ]
        return all.sorted {
            UserDefaults.standard.integer(forKey: "quickUse-\($0.0)")
                > UserDefaults.standard.integer(forKey: "quickUse-\($1.0)")
        }
    }
    func trackQuick(_ id: String) {
        let key = "quickUse-\(id)"
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: key) + 1, forKey: key)
    }

    func quickItem(_ symbol: String, _ title: String, _ colors: [Color], action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                GradientIcon(symbol: symbol, colors: colors, size: 48)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1)
            }
        }
        .buttonStyle(PressStyle())
    }

    var salawatCard: some View {
        HStack(spacing: 12) {
            GradientIcon(symbol: "heart.fill", colors: [.pink, Theme.gold], size: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("salawat")).font(.headline)
                Text(L10n.t("salawatHourlySub")).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button(salawatOn ? L10n.t("enabledWord") : L10n.t("enableReminder")) {
                salawatOn.toggle()
                SalawatReminder.setEnabled(salawatOn)
                toasts.show(salawatOn ? L10n.t("reminderOn") : L10n.t("alertOff"), icon: "heart.fill")
            }
            .font(.subheadline.bold())
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(salawatOn ? Theme.emerald : Theme.gold)
            .foregroundStyle(.white).clipShape(Capsule())
            .buttonStyle(PressStyle())
        }
        .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    var wirdCard: some View {
        let pages = HomeData.wirdPages
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: L10n.t("dailyWird"))
                Text("\(pages) / 4").font(.headline.monospacedDigit()).foregroundStyle(Theme.emerald)
            }
            ProgressView(value: Double(pages), total: 4).tint(Theme.gold)
            HStack(spacing: 10) {
                Button { tab = 2 } label: {
                    Label(L10n.t("continueReading"), systemImage: "book.fill")
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Theme.emerald).foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
                Button {
                    HomeData.addWirdPage(); refresh += 1; haptic(hapticsOn)
                } label: {
                    Text("+1").font(.headline)
                        .frame(width: 64).padding(.vertical, 11)
                        .background(Theme.gold.opacity(0.18)).foregroundStyle(Theme.gold)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(L10n.t("wirdWord"))
            }
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        .id(refresh)
    }

    var verseCard: some View {
        VStack(spacing: 10) {
            SectionTitle(title: L10n.t("verseOfDay"))
            Text(HomeData.verseOfDay.0).font(AppFont.quran(size: 20)).multilineTextAlignment(.center)
            Text(HomeData.verseOfDay.1).font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                verseButton("doc.on.doc.fill", L10n.t("copyWord")) {
                    UIPasteboard.general.string = "\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"
                    toasts.show(L10n.t("verseCopied"), icon: "doc.on.doc.fill")
                }
                verseButton("square.and.arrow.up.fill", L10n.t("shareWord")) {
                    shareItems = ["\(HomeData.verseOfDay.0) — \(HomeData.verseOfDay.1)"]
                    showShare = true
                }
                verseButton("photo.fill", L10n.t("discover")) { shareVerseImage() }
            }
        }
        .padding(16).frame(maxWidth: .infinity).background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    func verseButton(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(Theme.emerald.opacity(0.12)).foregroundStyle(Theme.emerald)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(PressStyle())
    }

    func shareVerseImage() {
        let card = VStack(spacing: 12) {
            Text("سكينة").font(.title2.bold()).foregroundStyle(Theme.goldLight)
            Text(HomeData.verseOfDay.0).font(.title.bold()).foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(HomeData.verseOfDay.1).foregroundStyle(.white.opacity(0.8))
        }
        .padding(28).frame(width: 360)
        .background(LinearGradient(colors: [Theme.emerald, Theme.emeraldDeep],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        if let image = renderer.uiImage {
            shareItems = [image]
            showShare = true
        }
    }

    var momentDhikrCard: some View {
        VStack(spacing: 10) {
            HStack {
                SectionTitle(title: L10n.t("momentDhikr"))
                Text("100 \(L10n.t("timesWord"))").font(.caption.bold()).foregroundStyle(Theme.gold)
            }
            Text(HomeData.dhikrs[dhikrIndex % HomeData.dhikrs.count])
                .font(AppFont.quran(size: 20)).multilineTextAlignment(.center)
            RollingNumber(value: dhikrCount, size: 34).foregroundStyle(Theme.emerald)
            HStack(spacing: 10) {
                Button {
                    dhikrCount = min(100, dhikrCount + 1); haptic(hapticsOn)
                    if dhikrCount == 100 { toasts.show(L10n.t("dhikrDone"), icon: "checkmark.seal.fill") }
                } label: {
                    Text(L10n.t("startCounting")).font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Theme.emerald).foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
                Button {
                    dhikrIndex += 1; dhikrCount = 0
                } label: {
                    Text(L10n.t("anotherDhikr")).font(.subheadline.bold())
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .background(Theme.gold.opacity(0.18)).foregroundStyle(Theme.gold)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    var progressCard: some View {
        let adhkar = HomeData.adhkarProgress()
        let percent = adhkar.total > 0 ? adhkar.done * 100 / adhkar.total : 0
        return VStack(spacing: 12) {
            SectionTitle(title: L10n.t("todayProgress"))
            HStack {
                stat("\(HomeData.prayersPassed()) / 5", L10n.t("prayersWord"))
                Spacer()
                stat("\(HomeData.wirdPages) / 4", L10n.t("wirdWord"))
                Spacer()
                stat("\(percent)٪", L10n.t("adhkarWord"))
            }
            ProgressView(value: Double(percent), total: 100).tint(Theme.gold)
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(Theme.emerald)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
    }

    var customizeCard: some View {
        VStack(spacing: 8) {
            Button { arranging.toggle() } label: {
                HStack(spacing: 12) {
                    GradientIcon(symbol: "arrow.up.arrow.down", colors: [.gray, .black], size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("customizeHome")).font(.headline).foregroundStyle(.primary)
                        Text(L10n.t("reorderCardsSub")).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: arranging ? "chevron.up" : "chevron.left")
                        .foregroundStyle(.secondary)
                }
                .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .buttonStyle(PressStyle())
            if arranging {
                ForEach(order, id: \.self) { card in
                    HStack {
                        Text(cardName(card)).font(.subheadline)
                        Spacer()
                        Button { move(card, -1) } label: { Image(systemName: "chevron.up") }
                            .frame(width: 44, height: 44)
                        Button { move(card, 1) } label: { Image(systemName: "chevron.down") }
                            .frame(width: 44, height: 44)
                    }
                    .padding(.horizontal, 10).background(Theme.card(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                Text(L10n.t("dragHint")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    var closingLine: some View {
        Text("سكينة — طمأنينة في كل لحظة")
            .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity).padding(.top, 4)
    }

    // MARK: - «البسيط» calm interface

    @ViewBuilder var simpleHome: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("homeTab")).font(.largeTitle.bold()).foregroundStyle(Theme.emerald)
                Text("طمأنينة في كل لحظة").font(.subheadline.weight(.semibold)).foregroundStyle(Color(red: 0.66, green: 0.49, blue: 0.12))
            }
            Spacer()
            Text("س").font(.title3.bold()).foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(Circle())
            roundButton("calendar", L10n.t("calendar")) { showCalendar = true }
            roundButton("magnifyingglass", L10n.t("quickSearch")) { showSearch = true }
        }
        .padding(.top, 8)
        Button { showSearch = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.emerald)
                Text(L10n.t("quickSearchSub")).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .background(Theme.card(scheme)).clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.gold.opacity(0.3), lineWidth: 1))
        }
        .buttonStyle(PressStyle())
        Picker("", selection: $segment) {
            Text(L10n.t("todayWord")).tag(0)
            Text(L10n.t("prayerTimes")).tag(1)
            Text(L10n.t("adhkar")).tag(2)
        }
        .pickerStyle(.segmented)
        if segment == 1 {
            simpleTimes
        } else if segment == 2 {
            simpleAdhkar
        } else {
            ForEach(Array(order.filter { ["next", "carousel", "ramadan", "quick", "verse", "progress"].contains($0) }.enumerated()),
                    id: \.element) { idx, card in
                simpleCard(card).staggeredEntry(idx)
            }
            eveningAdhkarCard
            salawatCard
            customizeCard
            closingLine
        }
    }

    @ViewBuilder func simpleCard(_ card: String) -> some View {
        switch card {
        case "next": simpleHero
        case "carousel": VStack(spacing: 12) { todayCarousel; iconRow }
        case "ramadan": ramadanCard
        case "quick": startReadingCard
        case "verse": verseCard
        default: yourDayCard
        }
    }

    var simpleTimes: some View {
        let next = Prefs.calculator.nextAndPrevious(at: Date()).next
        return VStack(spacing: 10) {
            ForEach(Prefs.calculator.times(on: Date()).ordered, id: \.prayer) { entry in
                HStack(spacing: 12) {
                    GradientIcon(symbol: entry.prayer.systemImage,
                                 colors: entry.prayer == next.0 ? [Theme.gold, .orange] : [Theme.emerald, .teal],
                                 size: 40)
                    Text(entry.prayer.name).font(.headline)
                    if entry.prayer == next.0 {
                        Text(L10n.t("nextBadge")).font(.caption.bold())
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Theme.gold.opacity(0.2)).foregroundStyle(Theme.gold)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Text(Fmt.time(entry.time)).font(.headline.monospacedDigit())
                }
                .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    var simpleAdhkar: some View {
        VStack(spacing: 10) {
            adhkarRow("sunrise.fill", L10n.t("morningAdhkar"), [.orange, .pink], "morning")
            adhkarRow("sunset.fill", L10n.t("eveningAdhkar"), [.indigo, .purple], "evening")
            adhkarRow("circle.grid.cross.fill", L10n.t("tasbeeh"), [Theme.emerald, .teal], "tasbeeh")
            adhkarRow("heart.fill", L10n.t("salawat"), [.pink, Theme.gold], "salawat")
        }
    }

    func adhkarRow(_ icon: String, _ title: String, _ colors: [Color], _ category: String) -> some View {
        Button { openAdhkar(category) } label: {
            HStack(spacing: 12) {
                GradientIcon(symbol: icon, colors: colors, size: 44)
                Text(title).font(.headline).foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.left").foregroundStyle(.secondary)
            }
            .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(PressStyle())
    }

    var iconRow: some View {
        HStack(spacing: 12) {
            quickItem("sparkles", L10n.t("adhkar"), [.orange, .pink]) { openAdhkar("morning") }
            Spacer()
            quickItem("location.north.fill", L10n.t("qiblaWord"), [Theme.emerald, .teal]) { showQibla = true }
            Spacer()
            quickItem("book.fill", L10n.t("mushaf"), [.indigo, .purple]) { tab = 2 }
            Spacer()
            quickItem("circle.grid.cross.fill", L10n.t("tasbeeh"), [Theme.gold, .orange]) { openAdhkar("tasbeeh") }
        }
        .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    var startReadingCard: some View {
        let pages = HomeData.wirdPages
        return Button { tab = 2 } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Theme.emerald.opacity(0.15), lineWidth: 7)
                    Circle().trim(from: 0, to: Double(pages) / 4)
                        .stroke(Theme.gold, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(pages * 25)٪").font(.caption.bold()).foregroundStyle(Theme.emerald)
                }
                .frame(width: 62, height: 62)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("continueReading")).font(.headline).foregroundStyle(.primary)
                    Text("\(L10n.t("dailyWird")): \(pages) / 4").font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundStyle(.secondary)
            }
            .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressStyle())
    }

    var eveningAdhkarCard: some View {
        let adhkar = HomeData.adhkarProgress()
        let percent = adhkar.total > 0 ? adhkar.done * 100 / adhkar.total : 0
        let evening = Calendar.current.component(.hour, from: Date()) >= 15
        return Button { tab = 3 } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(evening ? L10n.t("eveningAdhkar") : L10n.t("morningAdhkar"))
                        .font(.headline).foregroundStyle(.primary)
                    Spacer()
                    Text("\(percent)٪").font(.headline.monospacedDigit()).foregroundStyle(Theme.emerald)
                }
                ProgressView(value: Double(percent), total: 100).tint(Theme.gold)
            }
            .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressStyle())
    }

    var yourDayCard: some View {
        let next = Prefs.calculator.nextAndPrevious(at: Date()).next
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: L10n.t("yourDaySimple"))
            Text(L10n.t("threeSteps")).font(.caption).foregroundStyle(.secondary)
            stepRow("pray", "\(L10n.t("prayStep")) \(next.0.name)", Fmt.time(next.1))
            stepRow("wird", L10n.t("readWird"), "\(HomeData.wirdPages) / 4")
            stepRow("adhkar", L10n.t("eveningAdhkar"), "\(HomeData.adhkarProgress().done)")
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    func stepRow(_ id: String, _ title: String, _ detail: String) -> some View {
        let key = "step-\(HomeData.todayKey)-\(id)"
        let done = UserDefaults.standard.bool(forKey: key)
        return Button {
            UserDefaults.standard.set(!done, forKey: key)
            refresh += 1; haptic(hapticsOn)
            if !done { toasts.show(L10n.t("stepDone"), icon: "checkmark.circle.fill") }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title3).foregroundStyle(done ? Theme.emerald : .secondary)
                Text(title).font(.headline)
                    .foregroundStyle(done ? .secondary : .primary)
                    .strikethrough(done)
                Spacer()
                Text(detail).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
            }
            .frame(minHeight: 44)
        }
        .buttonStyle(PressStyle())
        .id("\(id)-\(refresh)")
    }


    /// «البسيط» prayer card as on the website (.m-prayer): emerald gradient,
    /// triple gold crescent, gold progress track between previous and next.
    var simpleHero: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let pair = Prefs.calculator.nextAndPrevious(at: context.date)
            let next = pair.next
            let prevTime = pair.previous?.1 ?? next.1.addingTimeInterval(-4 * 3600)
            let span = max(1, next.1.timeIntervalSince(prevTime))
            let progress = min(1, max(0, context.date.timeIntervalSince(prevTime) / span))
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("nextPrayer")).font(.subheadline).foregroundStyle(.white.opacity(0.85))
                        Text(Prefs.city.name).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "sun.max.fill").foregroundStyle(Theme.goldLight)
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(next.0.name).font(.system(size: 36, weight: .bold)).foregroundStyle(.white)
                    Text(Fmt.time(next.1)).font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Theme.goldLight)
                }
                HStack(spacing: 12) {
                    Text("\(L10n.t("remainingWord")) \(Fmt.countdown(next.1.timeIntervalSince(context.date)))")
                        .font(.subheadline.bold().monospacedDigit())
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(.white.opacity(0.16)).foregroundStyle(.white)
                        .clipShape(Capsule())
                    ProgressView(value: progress).tint(Theme.goldLight)
                }
                HStack(spacing: 10) {
                    Button {
                        notifOn.toggle()
                        NotificationScheduler.rescheduleAll()
                        toasts.show(notifOn ? L10n.t("alertOn") : L10n.t("alertOff"), icon: "bell.fill")
                    } label: {
                        Label(notifOn ? L10n.t("alertOn") : L10n.t("enableReminder"), systemImage: "bell.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity).padding(.vertical, 11)
                            .background(.white.opacity(0.16)).foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressStyle())
                    Button { tab = 1 } label: {
                        Text(L10n.t("prayerTimes")).font(.subheadline.bold())
                            .frame(maxWidth: .infinity).padding(.vertical, 11)
                            .background(Theme.gold).foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .padding(20)
            .background(LinearGradient(colors: [Color(red: 0.05, green: 0.36, blue: 0.26),
                                                Color(red: 0.03, green: 0.24, blue: 0.17)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Theme.emerald.opacity(0.35), radius: 14, y: 6)
            .onTapGesture { tab = 1 }
        }
    }

    // MARK: - Shared hero + carousel + ramadan

    func heroCard(compact: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let calc = Prefs.calculator
            let next = calc.nextAndPrevious(at: context.date).next
            let marks = HomeData.nightMarks()
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("\(L10n.t("nextPrayer")) • \(Prefs.city.name)")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                    Spacer()
                    TripleCrescent()
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(next.0.name).font(.system(size: 34, weight: .bold)).foregroundStyle(.white)
                    Text(Fmt.time(next.1)).font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Theme.goldLight)
                    Spacer()
                    Text("\(L10n.t("remainingWord")) \(Fmt.countdown(next.1.timeIntervalSince(context.date)))")
                        .font(.subheadline.bold().monospacedDigit())
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(LinearGradient(colors: [Theme.goldLight, Theme.gold],
                                                   startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(Color(red: 0.17, green: 0.12, blue: 0.02))
                        .clipShape(Capsule())
                }
                if compact {
                    HStack(spacing: 10) {
                        Button {
                            notifOn.toggle()
                            NotificationScheduler.rescheduleAll()
                            toasts.show(notifOn ? L10n.t("alertOn") : L10n.t("alertOff"), icon: "bell.fill")
                        } label: {
                            Label(notifOn ? L10n.t("alertOn") : L10n.t("enableReminder"),
                                  systemImage: "bell.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .background(.white.opacity(0.16)).foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(PressStyle())
                        Button { tab = 1 } label: {
                            Text(L10n.t("prayerTimes")).font(.subheadline.bold())
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .background(Theme.gold).foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(PressStyle())
                    }
                } else {
                    Divider().background(.white.opacity(0.25))
                    HStack {
                        mark(L10n.t("duha"), marks.duha)
                        Spacer()
                        mark(L10n.t("midnight"), marks.midnight)
                        Spacer()
                        mark(L10n.t("lastThird"), marks.lastThird)
                    }
                }
            }
            .padding(18)
            .background(LinearGradient(colors: [Color(red: 0.04, green: 0.42, blue: 0.31),
                                                Color(red: 0.02, green: 0.24, blue: 0.17)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(Theme.gold.opacity(0.45), lineWidth: 1))
            .onTapGesture { tab = 1 }
        }
    }

    func mark(_ title: String, _ date: Date) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.white.opacity(0.8))
            Text(Fmt.time(date)).font(.subheadline.bold().monospacedDigit()).foregroundStyle(.white)
        }
    }

    var todayCarousel: some View {
        let items: [(String, String, String, [Color], () -> Void)] = [
            ("clock.fill", L10n.t("carouselPrayer"), Prefs.city.name,
             [Theme.emerald, Theme.emeraldDeep], { tab = 1 }),
            ("book.fill", L10n.t("carouselVerse"), HomeData.verseOfDay.0,
             [.indigo, .purple], { tab = 2 }),
            ("sparkles", L10n.t("carouselAdhkar"), L10n.t("morningAdhkar"),
             [.orange, .pink], { openAdhkar("morning") }),
            ("bookmark.fill", L10n.t("carouselContinue"), continueLabel,
             [Theme.gold, .orange], { tab = 2 }),
            ("calendar", L10n.t("carouselCalendar"), Fmt.hijri(Date()),
             [.teal, Theme.emerald], { showCalendar = true })
        ]
        return VStack(spacing: 8) {
            TabView(selection: $carouselIndex) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                    Button { item.4() } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.0)
                                .font(.system(size: 30, weight: .regular))
                                .foregroundStyle(.white)
                                .frame(width: 62, height: 62)
                                .background(.white.opacity(0.18)).clipShape(Circle())
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.1).font(.title3.bold()).foregroundStyle(.white)
                                Text(item.2).font(.subheadline).foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(2).multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.left").foregroundStyle(.white.opacity(0.8))
                        }
                        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                        .background(LinearGradient(colors: item.3, startPoint: .topLeading,
                                                   endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                    }
                    .buttonStyle(PressStyle())
                    .tag(idx).padding(.horizontal, 2)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 128)
            HStack(spacing: 6) {
                ForEach(0..<items.count, id: \.self) { i in
                    Capsule().fill(i == carouselIndex ? Theme.gold : Color.secondary.opacity(0.35))
                        .frame(width: i == carouselIndex ? 18 : 7, height: 7)
                }
            }
        }
        .task(id: carouselMotion && !reduceAll) {
            guard carouselMotion && !reduceAll else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                withAnimation(.easeInOut(duration: 0.45)) {
                    carouselIndex = (carouselIndex + 1) % items.count
                }
            }
        }
    }

    var ramadanCard: some View {
        let prominent = RamadanInfo.inRamadan || RamadanInfo.daysLeft <= 30
        return Button { showRamadan = true } label: {
            HStack(spacing: 12) {
                GradientIcon(symbol: "moon.stars.fill", colors: [Theme.emeraldDeep, Theme.gold], size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text("رمضان").font(.headline)
                        .foregroundStyle(prominent ? .white : .primary)
                    Text(RamadanInfo.daysLabel).font(.subheadline)
                        .foregroundStyle(prominent ? Theme.goldLight : .secondary)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundStyle(.secondary)
            }
            .padding(prominent ? 18 : 14)
            .background(prominent
                ? AnyShapeStyle(LinearGradient(colors: [Theme.emeraldDeep, Color.black],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                : AnyShapeStyle(Theme.card(scheme)))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(prominent ? Theme.gold : Color.clear, lineWidth: 1.5))
        }
        .buttonStyle(PressStyle())
    }

    var continueLabel: String {
        let surah = UserDefaults.standard.integer(forKey: "lastSurah")
        return surah > 0 ? "\(L10n.t("surah")) \(surah)" : L10n.t("mushaf")
    }

    func openMosques() { showMosques = true }

    /// Deep-link into a specific adhkar category, not the generic tab.
    func openAdhkar(_ category: String) {
        UserDefaults.standard.set(category, forKey: "adhkarCategory")
        tab = 3
    }

    func cardName(_ card: String) -> String {
        switch card {
        case "next": return L10n.t("nextPrayer")
        case "carousel": return L10n.t("todayCards")
        case "ramadan": return "رمضان"
        case "quick": return L10n.t("quickAccess")
        case "verse": return L10n.t("verseOfDay")
        case "grid": return L10n.t("adhkar")
        case "white": return L10n.t("whiteDays")
        case "salawat": return L10n.t("salawat")
        case "wird": return L10n.t("dailyWird")
        case "moment": return L10n.t("momentDhikr")
        default: return L10n.t("todayProgress")
        }
    }

    func move(_ card: String, _ delta: Int) {
        var list = order
        guard let i = list.firstIndex(of: card) else { return }
        let j = i + delta
        guard list.indices.contains(j) else { return }
        let before = orderRaw
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            list.swapAt(i, j)
            orderRaw = list.joined(separator: ",")
        }
        toasts.show(L10n.t("homeReordered"), icon: "arrow.up.arrow.down") { orderRaw = before }
    }
}
