import SwiftUI

struct HomeView: View {
    @Binding var tab: Int
    @Environment(\.colorScheme) private var scheme
    @AppStorage("interface") private var interface = "simple"
    @AppStorage("homeOrder") private var orderRaw = "next,carousel,ramadan,quick,verse,progress"
    @AppStorage("motionCarousel") private var carouselMotion = true
    @AppStorage("motionReduceAll") private var reduceAll = false
    @EnvironmentObject var toasts: ToastCenter
    @State private var showCalendar = false
    @State private var showSearch = false
    @State private var showRamadan = false
    @State private var arranging = false
    @State private var carouselIndex = 0

    var distinctive: Bool { interface == "distinctive" }
    /// Sanitised against values stored by older Sakina versions on the same
    /// device: unknown/duplicate card ids are dropped, never trusted.
    var order: [String] {
        let known = ["next", "carousel", "ramadan", "quick", "verse", "progress"]
        var seen = Set<String>()
        let cleaned = orderRaw.split(separator: ",").map(String.init)
            .filter { known.contains($0) && seen.insert($0).inserted }
        return cleaned.isEmpty ? known : cleaned
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    header
                    ForEach(order, id: \.self) { card in
                        cardView(card)
                    }
                    arrangeButton
                }
                .padding(.horizontal, 16).padding(.bottom, 28)
            }
            .background(Theme.bg(scheme, distinctive: distinctive))
            .navigationBarHidden(true)
            .sheet(isPresented: $showCalendar) { CalendarSheet() }
            .sheet(isPresented: $showSearch) { QuickSearchSheet(tab: $tab) }
            .sheet(isPresented: $showRamadan) { RamadanView() }
        }
    }

    var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("سكينة").font(.largeTitle.bold())
                    .foregroundStyle(distinctive ? Theme.gold : .primary)
                Text(Fmt.hijri(Date())).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Button { showCalendar = true } label: {
                GradientIcon(symbol: "calendar", colors: [Theme.emerald, Theme.emeraldDeep], size: 40)
            }.accessibilityLabel(L10n.t("calendar"))
            Button { showSearch = true } label: {
                GradientIcon(symbol: "magnifyingglass", colors: [Theme.gold, Theme.goldLight], size: 40)
            }.accessibilityLabel(L10n.t("quickSearch"))
        }
        .padding(.top, 8)
    }

    @ViewBuilder func cardView(_ card: String) -> some View {
        switch card {
        case "next": nextPrayerCard
        case "carousel": todayCarousel
        case "ramadan": ramadanCard
        case "quick": quickAccess
        case "verse": verseCard
        default: progressCard
        }
    }

    var nextPrayerCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let calc = Prefs.calculator
            let next = calc.nextAndPrevious(at: context.date).next
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("nextPrayer")).font(.subheadline).foregroundStyle(.white.opacity(0.85))
                    Text(next.0.name).font(.title.bold()).foregroundStyle(.white)
                    Text(Fmt.time(next.1)).font(.headline).foregroundStyle(Theme.goldLight)
                    Text("\(L10n.t("remaining")) \(Fmt.countdown(next.1.timeIntervalSince(context.date)))")
                        .font(.subheadline.monospacedDigit()).foregroundStyle(.white)
                }
                Spacer()
                TripleCrescent()
            }
            .padding(18)
            .background(LinearGradient(colors: distinctive ? [Color.black, Theme.emeraldDeep] : [Theme.emerald, Theme.emeraldDeep],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: distinctive ? 26 : 20))
            .overlay(RoundedRectangle(cornerRadius: distinctive ? 26 : 20).stroke(Theme.gold.opacity(distinctive ? 0.7 : 0), lineWidth: 1.5))
            .onTapGesture { tab = 1 }
        }
    }

    var todayCarousel: some View {
        let items: [(String, String, String)] = [
            ("clock.fill", L10n.t("carouselPrayer"), Prefs.city.name),
            ("book.fill", L10n.t("carouselVerse"), verseOfDay.0),
            ("sparkles", L10n.t("carouselAdhkar"), L10n.t("morningAdhkar")),
            ("bookmark.fill", L10n.t("carouselContinue"), continueLabel),
            ("calendar", L10n.t("carouselCalendar"), Fmt.hijri(Date()))
        ]
        return VStack(spacing: 8) {
            TabView(selection: $carouselIndex) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                    HStack(spacing: 12) {
                        GradientIcon(symbol: item.0, colors: [Theme.emerald, Theme.gold], size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.1).font(.headline)
                            Text(item.2).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                        }
                        Spacer()
                    }
                    .padding(14).background(Theme.card(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 18)).tag(idx)
                    .padding(.horizontal, 2)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 86)
            HStack(spacing: 6) {
                ForEach(0..<items.count, id: \.self) { i in
                    Circle().fill(i == carouselIndex ? Theme.gold : Color.secondary.opacity(0.35))
                        .frame(width: 7, height: 7)
                }
            }
        }
    }

    var ramadanCard: some View {
        Button { showRamadan = true } label: {
            HStack(spacing: 12) {
                GradientIcon(symbol: "moon.stars.fill", colors: [Theme.emeraldDeep, Theme.gold], size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text("رمضان").font(.headline).foregroundStyle(.primary)
                    Text(RamadanInfo.daysLabel).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundStyle(.secondary)
            }
            .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    var quickAccess: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: L10n.t("quickAccess"))
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                quickItem("book.fill", L10n.t("mushaf"), [.indigo, .purple]) { tab = 2 }
                quickItem("sparkles", L10n.t("adhkar"), [.orange, .pink]) { tab = 3 }
                quickItem("clock.fill", L10n.t("prayerTimes"), [Theme.emerald, .teal]) { tab = 1 }
                quickItem("moon.stars.fill", "رمضان", [Theme.emeraldDeep, Theme.gold]) { showRamadan = true }
                quickItem("calendar", L10n.t("calendar"), [.blue, .cyan]) { showCalendar = true }
                quickItem("magnifyingglass", L10n.t("quickSearch"), [.gray, .black]) { showSearch = true }
                quickItem("location.north.fill", L10n.t("qiblaWord"), [.red, .orange]) { tab = 1 }
                quickItem("gearshape.fill", L10n.t("settings"), [.purple, .indigo]) { tab = 4 }
            }
        }
    }

    func quickItem(_ symbol: String, _ title: String, _ colors: [Color], action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                GradientIcon(symbol: symbol, colors: colors, size: 48)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1)
            }
        }
    }

    var verseOfDay: (String, String) {
        let verses = [
            ("﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾", "الشرح ٦"),
            ("﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾", "الرعد ٢٨"),
            ("﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾", "طه ١١٤"),
            ("﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾", "البقرة ١٥٣"),
            ("﴿فَاذْكُرُونِي أَذْكُرْكُمْ﴾", "البقرة ١٥٢")
        ]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return verses[day % verses.count]
    }

    var verseCard: some View {
        VStack(spacing: 8) {
            SectionTitle(title: L10n.t("verseOfDay"))
            Text(verseOfDay.0).font(.title3.bold()).multilineTextAlignment(.center)
            Text(verseOfDay.1).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(16).frame(maxWidth: .infinity).background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var continueLabel: String {
        let surah = UserDefaults.standard.integer(forKey: "lastSurah")
        return surah > 0 ? "\(L10n.t("surah")) \(surah)" : L10n.t("mushaf")
    }

    var progressCard: some View {
        let bookmarks = UserDefaults.standard.string(forKey: "bookmarks")?.split(separator: ",").count ?? 0
        let tasbeeh = UserDefaults.standard.integer(forKey: "tasbeehTotal")
        return VStack(spacing: 10) {
            SectionTitle(title: L10n.t("todayProgress"))
            HStack {
                stat("\(bookmarks)", L10n.t("bookmarks"))
                Spacer()
                stat("\(tasbeeh)", L10n.t("tasbeeh"))
                Spacer()
                stat(Prefs.city.name, L10n.t("city"))
            }
        }
        .padding(16).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline).foregroundStyle(Theme.emerald)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
    }

    var arrangeButton: some View {
        VStack(spacing: 8) {
            Button(arranging ? L10n.t("arrangeDone") : L10n.t("reorderHome")) { arranging.toggle() }
                .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.emerald)
            if arranging {
                ForEach(order, id: \.self) { card in
                    HStack {
                        Text(cardName(card)).font(.subheadline)
                        Spacer()
                        Button { move(card, -1) } label: { Image(systemName: "chevron.up") }
                        Button { move(card, 1) } label: { Image(systemName: "chevron.down") }
                    }
                    .padding(10).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 12))
                }
                Text(L10n.t("dragHint")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    func cardName(_ card: String) -> String {
        switch card {
        case "next": return L10n.t("nextPrayer")
        case "carousel": return L10n.t("todayCards")
        case "ramadan": return "رمضان"
        case "quick": return L10n.t("quickAccess")
        case "verse": return L10n.t("verseOfDay")
        default: return L10n.t("todayProgress")
        }
    }

    func move(_ card: String, _ delta: Int) {
        var list = order
        guard let i = list.firstIndex(of: card) else { return }
        let j = i + delta
        guard list.indices.contains(j) else { return }
        let before = orderRaw
        list.swapAt(i, j)
        orderRaw = list.joined(separator: ",")
        toasts.show(L10n.t("homeReordered"), icon: "arrow.up.arrow.down") { orderRaw = before }
    }
}
