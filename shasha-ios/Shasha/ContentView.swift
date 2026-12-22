import SwiftUI
import WebKit

// «شاشة» 1.1 — design matched to Dx's reference video:
// pure-black cinematic UI, full-bleed hero, white Play pill, Trending rows,
// floating Liquid Glass capsule bar + separate circular search button,
// big-title 3-column poster grids. Legal sources only.

enum Ref {
    static let blue = Color(red: 0.04, green: 0.52, blue: 1.0)
    static let silver = Color(red: 0.85, green: 0.87, blue: 0.90)
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var tab = 0
    @State private var showIntro = true
    @State private var showSearch = false
    var lang: AppLanguage { store.language }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()
            Group {
                switch tab {
                case 0: HomeView()
                case 1: GridPage(title: lang.tr("أفلام"), items: store.movies)
                case 2: GridPage(title: lang.tr("مسلسلات"), items: store.series)
                default: LibraryView()
                }
            }
            bottomBar
            if showIntro { IntroView().transition(.opacity).zIndex(10) }
        }
        .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSearch) { SearchView() }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation(.easeOut(duration: 0.6)) { showIntro = false }
            }
        }
    }

    var bottomBar: some View {
        HStack(alignment: .center, spacing: 10) {
            HStack(spacing: 2) {
                barItem(0, "house.fill", lang.tr("الرئيسية"))
                barItem(1, "film.fill", lang.tr("أفلام"))
                barItem(2, "play.rectangle.fill", lang.tr("مسلسلات"))
                barItem(3, "books.vertical.fill", lang.tr("مكتبتي"))
            }
            .padding(.horizontal, 8).padding(.vertical, 7)
            .glassBar()
            .shadow(color: .black.opacity(0.6), radius: 18, y: 8)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showSearch = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
            }
            .buttonStyle(PressStyle())
            .glassBar()
            .shadow(color: .black.opacity(0.6), radius: 18, y: 8)
        }
        .padding(.horizontal, 16).padding(.bottom, 12)
    }

    func barItem(_ index: Int, _ icon: String, _ label: String) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tab = index }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 19, weight: .semibold))
                Text(label).font(.system(size: 10, weight: .semibold)).lineLimit(1)
            }
            .foregroundStyle(tab == index ? Ref.blue : Color.white.opacity(0.75))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(tab == index ? Color.white.opacity(0.14) : Color.clear, in: Capsule())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - New Liquid Glass intro
struct IntroView: View {
    @State private var appear = false
    @State private var sweep: CGFloat = -1.2
    @State private var pulse = false
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [Ref.blue.opacity(0.22), .clear],
                           center: .center, startRadius: 10, endRadius: 380)
                .ignoresSafeArea()
            VStack(spacing: 26) {
                ZStack {
                    // antenna
                    HStack(spacing: 44) {
                        Capsule().fill(Ref.silver).frame(width: 5, height: 34)
                            .rotationEffect(.degrees(-32))
                        Capsule().fill(Ref.silver).frame(width: 5, height: 34)
                            .rotationEffect(.degrees(32))
                    }
                    .offset(y: -86)
                    // glass TV body
                    RoundedRectangle(cornerRadius: 34)
                        .fill(.ultraThinMaterial)
                        .frame(width: 190, height: 140)
                        .overlay(RoundedRectangle(cornerRadius: 34)
                            .stroke(LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0.15)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2.5))
                        .overlay(
                            // light sweep across the glass
                            GeometryReader { geo in
                                LinearGradient(colors: [.clear, .white.opacity(0.35), .clear],
                                               startPoint: .leading, endPoint: .trailing)
                                    .frame(width: geo.size.width * 0.55)
                                    .offset(x: sweep * geo.size.width)
                                    .rotationEffect(.degrees(14))
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 34))
                        )
                        .shadow(color: Ref.blue.opacity(0.45), radius: 34, y: 10)
                    Image(systemName: "play.fill")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(.white)
                        .scaleEffect(pulse ? 1.12 : 0.94)
                }
                .scaleEffect(appear ? 1 : 0.7)
                .opacity(appear ? 1 : 0)

                VStack(spacing: 8) {
                    Text("شاشة")
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.white, Ref.silver],
                                                        startPoint: .top, endPoint: .bottom))
                    Text("S H A S H A")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6)).kerning(5)
                }
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 16)

                HStack(spacing: 7) {
                    ForEach(0..<5, id: \.self) { i in
                        Circle().fill(i == 2 ? Ref.blue : Color.white.opacity(0.35))
                            .frame(width: 7, height: 7)
                    }
                }
                .opacity(appear ? 1 : 0)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.62)) { appear = true }
            withAnimation(.easeInOut(duration: 1.5).delay(0.25)) { sweep = 1.6 }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

struct PosterImage: View {
    let url: String
    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            switch phase {
            case .success(let image): image.resizable().scaledToFill()
            default:
                ZStack {
                    Color.white.opacity(0.08)
                    Image(systemName: "film").foregroundStyle(.white.opacity(0.4))
                }
            }
        }
    }
}

// Top overlay buttons like the video: circular glass TV icon + sources menu.
struct TopChrome: View {
    @EnvironmentObject var store: Store
    @Environment(\.openURL) var openURL
    @State private var showSettings = false
    var lang: AppLanguage { store.language }
    var body: some View {
        HStack {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showSettings = true
            } label: {
                Image(systemName: "tv.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(PressStyle()).glassBar()
            Spacer()
            Menu {
                Button("JustWatch") { open("https://www.justwatch.com") }
                Button("Netflix") { open("https://www.netflix.com") }
                Button("Prime Video") { open("https://www.primevideo.com") }
                Button("Apple TV") { open("https://tv.apple.com") }
            } label: {
                Image(systemName: "play.tv.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
            }
            .glassBar()
        }
        .padding(.horizontal, 16)
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
    func open(_ s: String) { if let u = URL(string: s) { openURL(u) } }
}

// MARK: - Home (hero + Trending rows, as in the video)
struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var heroIndex = 0
    var lang: AppLanguage { store.language }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    hero
                    if !store.continueWatching.isEmpty {
                        row(lang.tr("أكمل المشاهدة"), store.continueWatching)
                    }
                    row(lang.tr("الأفلام الرائجة"), store.movies)
                    row(lang.tr("المسلسلات الرائجة"), store.series)
                    top10Row
                    row(lang.tr("الأعلى تقييمًا"), store.topRated)
                    if !store.arabicPicks.isEmpty {
                        row(lang.tr("اختيارات عربية"), store.arabicPicks)
                    }
                    Color.clear.frame(height: 96)
                }
            }
            .background(Color.black)
            .ignoresSafeArea(edges: .top)
            .navigationBarHidden(true)
            .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
        }
    }

    var hero: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                TabView(selection: $heroIndex) {
                    ForEach(Array(store.hero.enumerated()), id: \.element.id) { idx, item in
                        HeroPage(item: item, width: geo.size.width)
                            .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                TopChrome().padding(.top, 54)
            }
        }
        .frame(height: 560)
        .onReceive(Timer.publish(every: 5, on: .main, in: .common).autoconnect()) { _ in
            guard store.hero.count > 1 else { return }
            withAnimation(.easeInOut(duration: 0.7)) { heroIndex = (heroIndex + 1) % store.hero.count }
        }
    }

    var top10Row: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Top 10")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(store.topRated.prefix(10).enumerated()), id: \.element.id) { idx, item in
                        NavigationLink(value: item) {
                            HStack(alignment: .bottom, spacing: -12) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 88, weight: .black, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.92))
                                    .shadow(color: .black.opacity(0.7), radius: 4, y: 2)
                                PosterCard(item: item)
                            }
                        }.buttonStyle(PressStyle())
                    }
                }.padding(.horizontal, 16)
            }
        }
    }

    func sectionTitle(_ title: String) -> some View {
        HStack(spacing: 4) {
            Text(title).font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
            Image(systemName: lang.isRTL ? "chevron.left" : "chevron.right")
                .font(.system(size: 13, weight: .bold)).foregroundStyle(.white.opacity(0.6))
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    func row(_ title: String, _ items: [TitleItem]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle(title)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: item) { PosterCard(item: item) }
                                .buttonStyle(PressStyle())
                        }
                    }.padding(.horizontal, 16)
                }
            }
        }
    }
}

struct HeroPage: View {
    @EnvironmentObject var store: Store
    let item: TitleItem
    let width: CGFloat
    @State private var showTrailer = false
    var lang: AppLanguage { store.language }

    var body: some View {
        ZStack(alignment: .bottom) {
            PosterImage(url: item.backdrop)
                .frame(width: width, height: 560)
                .clipped()
            LinearGradient(colors: [.black.opacity(0.25), .clear, .black.opacity(0.55), .black],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 10) {
                Text(item.title.uppercased())
                    .font(.system(size: 40, weight: .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .shadow(color: .black.opacity(0.6), radius: 8, y: 2)
                HStack(spacing: 14) {
                    if item.rating > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill").font(.system(size: 12))
                            Text(String(format: "%.1f/10", item.rating))
                        }
                    }
                    if !item.year.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar").font(.system(size: 12))
                            Text(item.year)
                        }
                    }
                    if let g = item.genre.split(separator: ",").first {
                        HStack(spacing: 4) {
                            Image(systemName: "globe").font(.system(size: 12))
                            Text(g.trimmingCharacters(in: .whitespaces)).lineLimit(1)
                        }
                    }
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                if !item.overview.isEmpty {
                    Text(item.overview)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 28)
                }
                HStack(spacing: 12) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        store.recordTrailer(item.id)
                        showTrailer = true
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "play.fill").font(.system(size: 15, weight: .bold))
                            Text(lang.tr("تشغيل")).font(.system(size: 17, weight: .bold))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 34).padding(.vertical, 13)
                        .background(Color.white, in: Capsule())
                    }.buttonStyle(PressStyle())

                    HStack(spacing: 20) {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            store.toggle(&store.watchlist, item.id)
                        } label: {
                            Image(systemName: store.watchlist.contains(item.id) ? "checkmark" : "plus")
                                .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                        }.buttonStyle(PressStyle())
                        NavigationLink(value: item) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 19, weight: .semibold)).foregroundStyle(.white)
                        }.buttonStyle(PressStyle())
                    }
                    .padding(.horizontal, 22).padding(.vertical, 13)
                    .glassBar()
                }
                .padding(.top, 6)
            }
            .padding(.bottom, 34)
            .frame(width: width)
        }
        .frame(width: width, height: 560)
        .sheet(isPresented: $showTrailer) { TrailerView(item: item) }
    }
}

struct PosterCard: View {
    @EnvironmentObject var store: Store
    let item: TitleItem
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                PosterImage(url: item.poster)
                    .frame(width: 112, height: 168)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                if store.watched.contains(item.id) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Ref.blue)
                        .background(Circle().fill(.black.opacity(0.6)))
                        .padding(6)
                }
            }
            Text(item.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .frame(width: 112, alignment: .leading)
        }
        .frame(width: 112)
    }
}

// MARK: - Movies / Series grid pages (big title + 3-column grid, as in the video)
struct GridPage: View {
    @EnvironmentObject var store: Store
    let title: String
    let items: [TitleItem]
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TopChrome()
                    Text(title)
                        .font(.system(size: 34, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                              spacing: 20) {
                        ForEach(items) { item in
                            NavigationLink(value: item) { GridCard(item: item) }
                                .buttonStyle(PressStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                    Color.clear.frame(height: 96)
                }
                .padding(.top, 8)
            }
            .background(Color.black)
            .navigationBarHidden(true)
            .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
        }
    }
}

struct GridCard: View {
    @EnvironmentObject var store: Store
    let item: TitleItem
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                PosterImage(url: item.poster)
                    .aspectRatio(2 / 3, contentMode: .fill)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                if store.watched.contains(item.id) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Ref.blue)
                        .background(Circle().fill(.black.opacity(0.6)))
                        .padding(6)
                }
            }
            Text(item.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
        }
    }
}

// MARK: - Details
struct DetailsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.openURL) var openURL
    let item: TitleItem
    @State private var showTrailer = false
    @State private var cast: [String] = []
    var lang: AppLanguage { store.language }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                ZStack(alignment: .bottom) {
                    PosterImage(url: item.backdrop)
                        .frame(height: 480).clipped()
                    LinearGradient(colors: [.black.opacity(0.2), .clear, .black],
                                   startPoint: .top, endPoint: .bottom)
                    VStack(spacing: 10) {
                        Text(item.title.uppercased())
                            .font(.system(size: 34, weight: .black))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center).lineLimit(2)
                        HStack(spacing: 14) {
                            if item.rating > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "star.fill").font(.system(size: 12))
                                    Text(String(format: "%.1f/10", item.rating))
                                }
                            }
                            if !item.year.isEmpty { Text(item.year) }
                            if item.duration > 0 { Text("\(item.duration) \(lang.tr("دقيقة"))") }
                            Text(item.kind == "movie" ? lang.tr("فيلم") : lang.tr("مسلسل"))
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        if !item.genre.isEmpty {
                            Text(item.genre).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                        }
                        HStack(spacing: 12) {
                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                store.recordTrailer(item.id)
                                showTrailer = true
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: "play.fill").font(.system(size: 15, weight: .bold))
                                    Text(lang.tr("تشغيل")).font(.system(size: 17, weight: .bold))
                                }
                                .foregroundStyle(.black)
                                .padding(.horizontal, 34).padding(.vertical, 13)
                                .background(Color.white, in: Capsule())
                            }.buttonStyle(PressStyle())
                            HStack(spacing: 20) {
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    store.toggle(&store.watchlist, item.id)
                                } label: {
                                    Image(systemName: store.watchlist.contains(item.id) ? "checkmark" : "plus")
                                        .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                                }.buttonStyle(PressStyle())
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    store.toggle(&store.favorites, item.id)
                                } label: {
                                    Image(systemName: store.favorites.contains(item.id) ? "heart.fill" : "heart")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(store.favorites.contains(item.id) ? .red : .white)
                                }.buttonStyle(PressStyle())
                            }
                            .padding(.horizontal, 22).padding(.vertical, 13)
                            .glassBar()
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 22)
                }
                .ignoresSafeArea(edges: .top)

                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        actionButton(store.favorites.contains(item.id) ? "heart.fill" : "heart",
                                     lang.tr("المفضلة"), store.favorites.contains(item.id)) {
                            store.toggle(&store.favorites, item.id)
                        }
                        actionButton(store.watchlist.contains(item.id) ? "bookmark.fill" : "bookmark",
                                     lang.tr("قائمة المشاهدة"), store.watchlist.contains(item.id)) {
                            store.toggle(&store.watchlist, item.id)
                        }
                        actionButton(store.watched.contains(item.id) ? "checkmark.circle.fill" : "checkmark.circle",
                                     lang.tr("شاهدته"), store.watched.contains(item.id)) {
                            store.toggle(&store.watched, item.id)
                        }
                    }
                    if !item.overview.isEmpty {
                        Text(lang.tr("القصة")).font(.title3.bold()).foregroundStyle(.white)
                        Text(item.overview).foregroundStyle(.white.opacity(0.8)).lineSpacing(5)
                    }
                    if !item.artist.isEmpty {
                        Text(item.artist).font(.subheadline).foregroundStyle(.white.opacity(0.6))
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
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(store.similar(to: item)) { similar in
                                NavigationLink(value: similar) { PosterCard(item: similar) }
                                    .buttonStyle(PressStyle())
                            }
                        }
                    }
                    Text(lang.tr("شاهد على المنصات الرسمية")).font(.title3.bold()).foregroundStyle(.white)
                    platformButton("JustWatch", "https://www.justwatch.com/us/search?q=")
                    platformButton("Netflix", "https://www.netflix.com/search?q=")
                    platformButton("Prime Video", "https://www.primevideo.com/search/ref=atv_nb_sr?phrase=")
                    platformButton("Apple TV", "https://tv.apple.com/search?term=")
                    Color.clear.frame(height: 96)
                }
                .padding(.horizontal, 16)
            }
        }
        .background(Color.black)
        .ignoresSafeArea(edges: .top)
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
            .foregroundStyle(active ? Ref.blue : .white.opacity(0.85))
            .frame(maxWidth: .infinity).padding(.vertical, 13)
            .glassCard(corner: 16)
        }.buttonStyle(PressStyle())
    }

    func platformButton(_ name: String, _ base: String) -> some View {
        Button {
            let q = item.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? item.title
            if let url = URL(string: base + q) { openURL(url) }
        } label: {
            HStack {
                Image(systemName: "play.tv.fill").foregroundStyle(.white)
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

// MARK: - Search
struct SearchView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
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
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(.white.opacity(0.6))
                        TextField(lang.tr("ابحث عن فيلم أو مسلسل"), text: $query)
                            .foregroundStyle(.white)
                            .onSubmit { Task { remote = await store.searchRemote(query) } }
                    }
                    .padding(14)
                    .glassCard(corner: 16)
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26)).foregroundStyle(.white.opacity(0.7))
                    }.buttonStyle(PressStyle())
                }
                HStack(spacing: 8) {
                    chip("all", lang.tr("الكل")); chip("movie", lang.tr("أفلام")); chip("series", lang.tr("مسلسلات"))
                    Spacer()
                }
                if results.isEmpty {
                    Spacer()
                    Image(systemName: "film").font(.system(size: 44)).foregroundStyle(.white.opacity(0.35))
                    Text(lang.tr("لا نتائج")).foregroundStyle(.white.opacity(0.6))
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                                  spacing: 20) {
                            ForEach(results) { item in
                                NavigationLink(value: item) { GridCard(item: item) }
                                    .buttonStyle(PressStyle())
                            }
                        }
                        Color.clear.frame(height: 30)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 14)
            .background(Color.black)
            .navigationBarHidden(true)
            .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
        }
        .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }
    func chip(_ value: String, _ label: String) -> some View {
        Button { filter = value } label: {
            Text(label).font(.subheadline.bold())
                .foregroundStyle(filter == value ? .black : .white.opacity(0.85))
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(filter == value ? Color.white : Color.white.opacity(0.1), in: Capsule())
        }.buttonStyle(PressStyle())
    }
}

// MARK: - Library
struct LibraryView: View {
    @EnvironmentObject var store: Store
    var lang: AppLanguage { store.language }
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    TopChrome()
                    Text(lang.tr("مكتبتي"))
                        .font(.system(size: 34, weight: .black)).foregroundStyle(.white)
                        .padding(.horizontal, 16)
                    section(lang.tr("المفضلة"), store.items(store.favorites))
                    section(lang.tr("قائمة المشاهدة"), store.items(store.watchlist))
                    section(lang.tr("شاهدته"), store.items(store.watched))
                    if store.favorites.isEmpty && store.watchlist.isEmpty && store.watched.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "books.vertical").font(.system(size: 48))
                                .foregroundStyle(.white.opacity(0.3))
                            Text(lang.tr("مكتبتك فارغة")).foregroundStyle(.white.opacity(0.6))
                        }.frame(maxWidth: .infinity).padding(.top, 70)
                    }
                    Color.clear.frame(height: 96)
                }
                .padding(.top, 8)
            }
            .background(Color.black)
            .navigationBarHidden(true)
            .navigationDestination(for: TitleItem.self) { DetailsView(item: $0) }
        }
    }
    @ViewBuilder
    func section(_ title: String, _ items: [TitleItem]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
                    .padding(.horizontal, 16)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: item) { PosterCard(item: item) }
                                .buttonStyle(PressStyle())
                        }
                    }.padding(.horizontal, 16)
                }
            }
        }
    }
}

// MARK: - Settings (sheet from top TV icon; Liquid Glass cards)
struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    var lang: AppLanguage { store.language }
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    Text(lang.tr("الإعدادات"))
                        .font(.system(size: 34, weight: .black)).foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(lang.tr("اللغة")).font(.title3.bold()).foregroundStyle(.white)
                        ForEach(AppLanguage.allCases, id: \.self) { l in
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                store.language = l
                            } label: {
                                HStack {
                                    Text(l.label).bold().foregroundStyle(.white)
                                    Spacer()
                                    if store.language == l {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Ref.blue)
                                    }
                                }
                                .padding(16)
                                .glassCard(corner: 16)
                                .contentShape(Rectangle())
                            }.buttonStyle(PressStyle())
                        }
                    }
                    Button(role: .destructive) {
                        store.favorites = []; store.watchlist = []; store.watched = []; store.save()
                    } label: {
                        HStack { Image(systemName: "trash"); Text(lang.tr("مسح المكتبة")).bold() }
                            .foregroundStyle(.red).frame(maxWidth: .infinity).padding(16)
                            .glassCard(corner: 16)
                    }.buttonStyle(PressStyle())

                    VStack(spacing: 10) {
                        Text(lang.tr("عن شاشة")).font(.title3.bold()).foregroundStyle(.white)
                        Text("شاشة | SHASHA").font(.headline).foregroundStyle(.white)
                        Text("الحقوق محفوظة للمبرمج").foregroundStyle(.white.opacity(0.7))
                        Text("علاء عبد السلام")
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundStyle(Ref.silver)
                        Text("© 2026").foregroundStyle(.white.opacity(0.5))
                        Text("التريلرات وروابط المشاهدة من المنصات الرسمية، وحقوق الأعمال لأصحابها.")
                            .font(.caption).foregroundStyle(.white.opacity(0.55))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(22)
                    .glassCard(corner: 22)
                    Color.clear.frame(height: 30)
                }.padding(16)
            }
            .background(Color.black)
            .navigationBarHidden(true)
            .overlay(alignment: .topTrailing) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 28)).foregroundStyle(.white.opacity(0.7))
                }.buttonStyle(PressStyle()).padding(16)
            }
        }
        .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }
}
