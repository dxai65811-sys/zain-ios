import SwiftUI
import WebKit

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var tab = 0
    @State private var showIntro = true
    var lang: AppLanguage { store.language }

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()
            Group {
                switch tab {
                case 0: HomeView()
                case 1: SearchView()
                case 2: LibraryView()
                default: SettingsView()
                }
            }
            .padding(.bottom, 108)

            HStack(spacing: 6) {
                barItem(0, "house.fill", lang.tr("الرئيسية"))
                barItem(1, "magnifyingglass", lang.tr("بحث"))
                barItem(2, "books.vertical.fill", lang.tr("مكتبتي"))
                barItem(3, "gearshape.fill", lang.tr("الإعدادات"))
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .glassBar()
            .shadow(color: .black.opacity(0.5), radius: 18, y: 8)
            .padding(.horizontal, 22).padding(.bottom, 14)

            if showIntro { IntroView().transition(.opacity).zIndex(10) }
        }
        .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeOut(duration: 0.6)) { showIntro = false }
            }
        }
    }

    func barItem(_ index: Int, _ icon: String, _ label: String) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tab = index }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 19, weight: .semibold))
                Text(label).font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(tab == index ? Theme.goldLight : Color.white.opacity(0.65))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(tab == index ? Theme.gold.opacity(0.18) : Color.clear, in: Capsule())
        }
        .buttonStyle(PressStyle())
    }
}

struct IntroView: View {
    @State private var scale: CGFloat = 0.8
    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            RadialGradient(colors: [Theme.gold.opacity(0.25), .clear], center: .center, startRadius: 10, endRadius: 340)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 26).stroke(Theme.gold, lineWidth: 3)
                        .frame(width: 150, height: 104)
                    Image(systemName: "play.fill").font(.system(size: 42)).foregroundStyle(Theme.goldLight)
                }
                Text("شاشة").font(.system(size: 52, weight: .black, design: .rounded)).foregroundStyle(Theme.goldLight)
                Text("S H A S H A").font(.system(size: 15, weight: .bold)).foregroundStyle(.white.opacity(0.7)).kerning(4)
            }
            .scaleEffect(scale)
        }
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.65)) { scale = 1 } }
    }
}

struct PosterImage: View {
    let url: String
    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            switch phase {
            case .success(let image): image.resizable().scaledToFill()
            default:
                ZStack { Theme.card; Image(systemName: "film").foregroundStyle(Theme.gold.opacity(0.6)) }
            }
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var heroIndex = 0
    @State private var genre = "الكل"
    var lang: AppLanguage { store.language }
    var genres: [String] {
        var set = Set<String>()
        for item in store.catalog { for g in item.genre.split(separator: ",") { set.insert(g.trimmingCharacters(in: .whitespaces)) } }
        return ["الكل"] + Array(set).sorted().prefix(10)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    heroCarousel
                    if !store.continueWatching.isEmpty { row(lang.tr("أكمل المشاهدة"), store.continueWatching) }
                    top10Row
                    genreChips
                    row(lang.tr("الأفلام الرائجة"), filtered(store.movies))
                    row(lang.tr("المسلسلات الرائجة"), filtered(store.series))
                    row(lang.tr("الأعلى تقييمًا"), filtered(store.topRated))
                    if !store.arabicPicks.isEmpty { row(lang.tr("اختيارات عربية"), store.arabicPicks) }
                    Color.clear.frame(height: 10)
                }
                .padding(.top, 8)
            }
            .background(Theme.bg)
            .navigationBarHidden(true)
        }
    }

    var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("شاشة").font(.system(size: 30, weight: .black, design: .rounded)).foregroundStyle(Theme.goldLight)
                Text("SHASHA").font(.system(size: 11, weight: .bold)).foregroundStyle(.white.opacity(0.55)).kerning(3)
            }
            Spacer()
            Image(systemName: "play.rectangle.fill").font(.system(size: 26)).foregroundStyle(Theme.gold)
        }
        .padding(.horizontal, 18)
    }

    var heroCarousel: some View {
        TabView(selection: $heroIndex) {
            ForEach(Array(store.hero.enumerated()), id: \.element.id) { idx, item in
                NavigationLink(value: item) {
                    ZStack(alignment: .bottomLeading) {
                        PosterImage(url: item.backdrop)
                            .frame(height: 430).clipped()
                        LinearGradient(colors: [.clear, Theme.bg.opacity(0.95)], startPoint: .center, endPoint: .bottom)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.kind == "movie" ? lang.tr("فيلم") : lang.tr("مسلسل"))
                                .font(.caption.bold()).foregroundStyle(.black)
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Theme.goldLight, in: Capsule())
                            Text(item.title).font(.system(size: 30, weight: .black)).foregroundStyle(.white).lineLimit(2)
                            HStack(spacing: 10) {
                                if item.rating > 0 { Label(String(format: "%.1f", item.rating), systemImage: "star.fill").foregroundStyle(Theme.goldLight) }
                                if !item.year.isEmpty { Text(item.year).foregroundStyle(.white.opacity(0.8)) }
                                if !item.genre.isEmpty { Text(item.genre).foregroundStyle(.white.opacity(0.8)).lineLimit(1) }
                            }.font(.subheadline.bold())
                            HStack(spacing: 6) {
                                Image(systemName: "play.fill")
                                Text(lang.tr("شاهد التريلر")).fontWeight(.bold)
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 18).padding(.vertical, 11)
                            .background(Theme.goldLight, in: Capsule())
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 430)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                }
                .buttonStyle(PressStyle())
                .padding(.horizontal, 16)
                .tag(idx)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .frame(height: 445)
        .onReceive(Timer.publish(every: 5, on: .main, in: .common).autoconnect()) { _ in
            guard store.hero.count > 1 else { return }
            withAnimation(.easeInOut(duration: 0.7)) { heroIndex = (heroIndex + 1) % store.hero.count }
        }
        .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
    }

    var genreChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(genres, id: \.self) { g in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        genre = g
                    } label: {
                        Text(g == "الكل" ? lang.tr("الكل") : g)
                            .font(.subheadline.bold())
                            .foregroundStyle(genre == g ? .black : .white.opacity(0.85))
                            .padding(.horizontal, 16).padding(.vertical, 9)
                            .background(genre == g ? Theme.goldLight : Theme.card, in: Capsule())
                            .overlay(Capsule().stroke(Theme.gold.opacity(0.35), lineWidth: 1))
                    }.buttonStyle(PressStyle())
                }
            }.padding(.horizontal, 18)
        }
    }

    var top10Row: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top 10").font(.title3.bold()).foregroundStyle(Theme.goldLight).padding(.horizontal, 18)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Array(store.topRated.prefix(10).enumerated()), id: \.element.id) { idx, item in
                        NavigationLink(value: item) {
                            HStack(alignment: .bottom, spacing: -14) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 92, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.gold.opacity(0.9))
                                    .shadow(color: .black.opacity(0.6), radius: 4, y: 2)
                                CardView(item: item)
                            }
                        }.buttonStyle(PressStyle())
                    }
                }.padding(.horizontal, 18)
            }
        }
    }

    func filtered(_ items: [TitleItem]) -> [TitleItem] {
        genre == "الكل" ? items : items.filter { $0.genre.contains(genre) }
    }

    @ViewBuilder
    func row(_ title: String, _ items: [TitleItem]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.title3.bold()).foregroundStyle(.white).padding(.horizontal, 18)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(items) { item in
                            NavigationLink(value: item) { CardView(item: item) }.buttonStyle(PressStyle())
                        }
                    }.padding(.horizontal, 18)
                }
            }
        }
    }
}

struct CardView: View {
    @EnvironmentObject var store: Store
    let item: TitleItem
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topTrailing) {
                PosterImage(url: item.poster)
                    .frame(width: 128, height: 188).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.gold.opacity(0.25), lineWidth: 1))
                if item.rating > 0 {
                    Label(String(format: "%.1f", item.rating), systemImage: "star.fill")
                        .font(.caption2.bold()).foregroundStyle(.black)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Theme.goldLight, in: Capsule()).padding(7)
                }
                if store.watched.contains(item.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.goldLight)
                        .background(Circle().fill(.black.opacity(0.6))).padding(7)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
            }
            Text(item.title).font(.subheadline.bold()).foregroundStyle(.white).lineLimit(1)
            Text([item.year, item.genre].filter { !$0.isEmpty }.joined(separator: " • "))
                .font(.caption).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
        }
        .frame(width: 128)
    }
}

struct DetailsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.openURL) var openURL
    let item: TitleItem
    @State private var showTrailer = false
    @State private var cast: [String] = []
    var lang: AppLanguage { store.language }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ZStack(alignment: .bottomLeading) {
                    PosterImage(url: item.backdrop).frame(height: 400).clipped()
                    LinearGradient(colors: [.clear, Theme.bg], startPoint: .center, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.title).font(.system(size: 32, weight: .black)).foregroundStyle(.white)
                        HStack(spacing: 12) {
                            if item.rating > 0 { Label(String(format: "%.1f", item.rating), systemImage: "star.fill").foregroundStyle(Theme.goldLight) }
                            if !item.year.isEmpty { Text(item.year) }
                            if item.duration > 0 { Text("\(item.duration) \(lang.tr("دقيقة"))") }
                            Text(item.kind == "movie" ? lang.tr("فيلم") : lang.tr("مسلسل"))
                        }.font(.subheadline.bold()).foregroundStyle(.white.opacity(0.85))
                        if !item.genre.isEmpty { Text(item.genre).font(.subheadline).foregroundStyle(Theme.goldLight) }
                    }.padding(18)
                }
                VStack(alignment: .leading, spacing: 16) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        store.recordTrailer(item.id)
                        showTrailer = true
                    } label: {
                        HStack { Image(systemName: "play.fill"); Text(lang.tr("شاهد التريلر")).bold() }
                            .foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 15)
                            .background(Theme.goldLight, in: RoundedRectangle(cornerRadius: 18))
                    }.buttonStyle(PressStyle())

                    HStack(spacing: 12) {
                        actionButton(store.favorites.contains(item.id) ? "heart.fill" : "heart", lang.tr("المفضلة"), store.favorites.contains(item.id)) {
                            store.toggle(&store.favorites, item.id)
                        }
                        actionButton(store.watchlist.contains(item.id) ? "bookmark.fill" : "bookmark", lang.tr("قائمة المشاهدة"), store.watchlist.contains(item.id)) {
                            store.toggle(&store.watchlist, item.id)
                        }
                        actionButton(store.watched.contains(item.id) ? "checkmark.circle.fill" : "checkmark.circle", lang.tr("شاهدته"), store.watched.contains(item.id)) {
                            store.toggle(&store.watched, item.id)
                        }
                    }

                    if !item.overview.isEmpty {
                        Text(lang.tr("القصة")).font(.title3.bold()).foregroundStyle(.white)
                        Text(item.overview).foregroundStyle(.white.opacity(0.8)).lineSpacing(5)
                    }
                    if !item.artist.isEmpty {
                        Text(item.artist).font(.subheadline).foregroundStyle(Theme.goldLight)
                    }

                    if !cast.isEmpty {
                        Text(lang.tr("طاقم العمل")).font(.title3.bold()).foregroundStyle(.white)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(cast, id: \.self) { member in
                                    Text(member).font(.subheadline.bold()).foregroundStyle(.white)
                                        .padding(.horizontal, 14).padding(.vertical, 10)
                                        .glassCard(corner: 16)
                                }
                            }
                        }
                    }
                    Text(lang.tr("عناوين مشابهة")).font(.title3.bold()).foregroundStyle(.white)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(store.similar(to: item)) { similar in
                                NavigationLink(value: similar) { CardView(item: similar) }.buttonStyle(PressStyle())
                            }
                        }
                    }
                    Text(lang.tr("شاهد على المنصات الرسمية")).font(.title3.bold()).foregroundStyle(.white)
                    platformButton("JustWatch", "https://www.justwatch.com/us/search?q=")
                    platformButton("Netflix", "https://www.netflix.com/search?q=")
                    platformButton("Prime Video", "https://www.primevideo.com/search/ref=atv_nb_sr?phrase=")
                    platformButton("Apple TV", "https://tv.apple.com/search?term=")
                    Color.clear.frame(height: 20)
                }
                .padding(.horizontal, 18)
            }
        }
        .background(Theme.bg)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showTrailer) { TrailerView(item: item) }
        .task { cast = await store.fetchCast(for: item) }
    }

    func actionButton(_ icon: String, _ label: String, _ active: Bool, _ action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 20))
                Text(label).font(.caption.bold()).lineLimit(1)
            }
            .foregroundStyle(active ? Theme.goldLight : .white.opacity(0.8))
            .frame(maxWidth: .infinity).padding(.vertical, 13)
            .background(active ? Theme.gold.opacity(0.18) : Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.gold.opacity(active ? 0.6 : 0.2), lineWidth: 1))
        }.buttonStyle(PressStyle())
    }

    func platformButton(_ name: String, _ base: String) -> some View {
        Button {
            let q = item.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? item.title
            if let url = URL(string: base + q) { openURL(url) }
        } label: {
            HStack {
                Image(systemName: "play.tv.fill").foregroundStyle(Theme.goldLight)
                Text(name).bold().foregroundStyle(.white)
                Spacer()
                Image(systemName: "arrow.up.forward").foregroundStyle(.white.opacity(0.5))
            }
            .padding(16)
            .glassCard(corner: 16)
        }.buttonStyle(PressStyle())
    }
}

struct TrailerView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let item: TitleItem
    var body: some View {
        NavigationStack {
            TrailerWebView(title: item.title)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(store.language.tr("التريلر الرسمي"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: { Image(systemName: "xmark.circle.fill") }
                    }
                }
        }
        .preferredColorScheme(.dark)
    }
}

struct TrailerWebView: UIViewRepresentable {
    let title: String
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let web = WKWebView(frame: .zero, configuration: config)
        web.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        let q = (title + " official trailer").addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? title
        if let url = URL(string: "https://m.youtube.com/results?search_query=\(q)") {
            web.load(URLRequest(url: url))
        }
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct SearchView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var remote: [TitleItem] = []
    @State private var filter = "all"
    var lang: AppLanguage { store.language }
    var results: [TitleItem] {
        var base = store.catalog
        for r in remote where !base.contains(where: { $0.id == r.id }) { base.append(r) }
        if filter != "all" { base = base.filter { $0.kind == filter } }
        if query.isEmpty { return base }
        return base.filter { $0.title.localizedCaseInsensitiveContains(query) || $0.genre.localizedCaseInsensitiveContains(query) }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.goldLight)
                    TextField(lang.tr("ابحث عن فيلم أو مسلسل"), text: $query)
                        .foregroundStyle(.white)
                        .onSubmit { Task { remote = await store.searchRemote(query) } }
                }
                .padding(15)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.gold.opacity(0.3), lineWidth: 1))
                HStack(spacing: 8) {
                    chip("all", lang.tr("الكل")); chip("movie", lang.tr("أفلام")); chip("series", lang.tr("مسلسلات"))
                    Spacer()
                }
                if results.isEmpty {
                    Spacer()
                    Image(systemName: "film").font(.system(size: 44)).foregroundStyle(Theme.gold.opacity(0.5))
                    Text(lang.tr("لا نتائج")).foregroundStyle(.white.opacity(0.6))
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 14)], spacing: 18) {
                            ForEach(results) { item in
                                NavigationLink(value: item) { CardView(item: item) }.buttonStyle(PressStyle())
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18).padding(.top, 10)
            .background(Theme.bg)
            .navigationBarHidden(true)
            .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
        }
    }
    func chip(_ value: String, _ label: String) -> some View {
        Button { filter = value } label: {
            Text(label).font(.subheadline.bold())
                .foregroundStyle(filter == value ? .black : .white.opacity(0.85))
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(filter == value ? Theme.goldLight : Theme.card, in: Capsule())
        }.buttonStyle(PressStyle())
    }
}

struct LibraryView: View {
    @EnvironmentObject var store: Store
    var lang: AppLanguage { store.language }
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    Text(lang.tr("مكتبتي")).font(.largeTitle.bold()).foregroundStyle(.white)
                    section(lang.tr("المفضلة"), store.items(store.favorites))
                    section(lang.tr("قائمة المشاهدة"), store.items(store.watchlist))
                    section(lang.tr("شاهدته"), store.items(store.watched))
                    if store.favorites.isEmpty && store.watchlist.isEmpty && store.watched.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "books.vertical").font(.system(size: 48)).foregroundStyle(Theme.gold.opacity(0.5))
                            Text(lang.tr("مكتبتك فارغة")).foregroundStyle(.white.opacity(0.6))
                        }.frame(maxWidth: .infinity).padding(.top, 70)
                    }
                }.padding(18)
            }
            .background(Theme.bg)
            .navigationBarHidden(true)
            .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
        }
    }
    @ViewBuilder
    func section(_ title: String, _ items: [TitleItem]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.title3.bold()).foregroundStyle(Theme.goldLight)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(items) { item in
                            NavigationLink(value: item) { CardView(item: item) }.buttonStyle(PressStyle())
                        }
                    }
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    var lang: AppLanguage { store.language }
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    Text(lang.tr("الإعدادات")).font(.largeTitle.bold()).foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(lang.tr("اللغة")).font(.title3.bold()).foregroundStyle(Theme.goldLight)
                        ForEach(AppLanguage.allCases, id: \.self) { l in
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                store.language = l
                            } label: {
                                HStack {
                                    Text(l.label).bold().foregroundStyle(.white)
                                    Spacer()
                                    if store.language == l {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.goldLight)
                                    }
                                }
                                .padding(16)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.gold.opacity(store.language == l ? 0.6 : 0.2), lineWidth: 1))
                                .contentShape(Rectangle())
                            }.buttonStyle(PressStyle())
                        }
                    }
                    Button(role: .destructive) {
                        store.favorites = []; store.watchlist = []; store.watched = []; store.save()
                    } label: {
                        HStack { Image(systemName: "trash"); Text(lang.tr("مسح المكتبة")).bold() }
                            .foregroundStyle(.red).frame(maxWidth: .infinity).padding(16)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(PressStyle())

                    VStack(spacing: 10) {
                        Text(lang.tr("عن شاشة")).font(.title3.bold()).foregroundStyle(Theme.goldLight)
                        Text("شاشة | SHASHA").font(.headline).foregroundStyle(.white)
                        Text("الحقوق محفوظة للمبرمج").foregroundStyle(.white.opacity(0.7))
                        Text("علاء عبد السلام").font(.system(size: 24, weight: .bold, design: .serif)).foregroundStyle(Theme.goldLight)
                        Text("© 2026").foregroundStyle(.white.opacity(0.5))
                        Text("التريلرات وروابط المشاهدة من المنصات الرسمية، وحقوق الأعمال لأصحابها.")
                            .font(.caption).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(22)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.gold.opacity(0.3), lineWidth: 1))
                }.padding(18)
            }
            .background(Theme.bg)
            .navigationBarHidden(true)
        }
    }
}
