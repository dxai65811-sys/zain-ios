import SwiftUI

enum MainSection: String, CaseIterable {
    case episodes, settings, sound, language
    var icon: String {
        switch self {
        case .episodes: return "play.rectangle.fill"
        case .settings: return "gearshape.fill"
        case .sound: return "speaker.wave.2.fill"
        case .language: return "globe"
        }
    }
    var titleKey: String {
        switch self {
        case .episodes: return "الحلقات"
        case .settings: return "الإعدادات"
        case .sound: return "الصوت"
        case .language: return "اللغة"
        }
    }
}

struct ContentView: View {
    @StateObject private var store = EpisodeStore()
    @StateObject private var prefs = AppPrefs()
    @State private var showIntro = true
    @State private var section: MainSection = .episodes
    @State private var selectedTab = "current"
    @State private var searchText = ""
    @State private var clearedNote = false
    @State private var heartPulse = false

    private var displayedEpisodes: [Episode] {
        var list: [Episode]
        if selectedTab == "favorites" {
            list = store.allEpisodes.filter { store.favorites.contains($0.key) }
        } else if let season = store.seasons.first(where: { $0.key == selectedTab }) {
            list = season.episodes
            if selectedTab == "current" { list = store.newEpisodes + list }
        } else {
            list = []
        }
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            let digits = query.filter { $0.isNumber }
            if let n = Int(digits) {
                list = list.filter { String($0.n).contains(String(n)) }
            }
        }
        return list.sorted { prefs.sortAscending ? $0.n < $1.n : $0.n > $1.n }
    }

    private var latestEpisode: Episode? {
        let current = store.seasons.first(where: { $0.key == "current" })?.episodes ?? []
        return (store.newEpisodes + current).max { $0.n < $1.n }
    }

    var body: some View {
        ZStack {
            NavigationStack {
                ZStack(alignment: .bottom) {
                    background
                    Group {
                        switch section {
                        case .episodes: episodesHome
                        case .settings: settingsSection
                        case .sound: soundSection
                        case .language: languageSection
                        }
                    }
                    glassBottomBar
                        .padding(.horizontal, 18)
                        .padding(.bottom, 10)
                }
                .navigationBarHidden(true)
                .navigationDestination(for: Episode.self) { ep in
                    PlayerScreen(episode: ep, store: store, prefs: prefs)
                }
            }
            if showIntro { intro }
        }
        .environment(\.layoutDirection, prefs.language.isRTL ? .rightToLeft : .leftToRight)
        .task { await store.refreshFromRSS() }
        .onAppear {
            heartPulse = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeOut(duration: 0.6)) { showIntro = false }
            }
        }
    }

    // MARK: - Background

    private var background: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.wine.opacity(0.75), .clear],
                           center: .top, startRadius: 30, endRadius: 560)
            RadialGradient(colors: [Theme.rose.opacity(0.16), .clear],
                           center: .bottomTrailing, startRadius: 20, endRadius: 460)
            // Subtle heart motifs
            GeometryReader { geo in
                ForEach(0..<7, id: \.self) { i in
                    Image(systemName: "heart.fill")
                        .font(.system(size: CGFloat(14 + (i * 7) % 26)))
                        .foregroundColor(Theme.rose.opacity(0.05))
                        .position(x: geo.size.width * CGFloat(0.12 + 0.13 * Double(i)),
                                  y: geo.size.height * CGFloat(0.15 + 0.11 * Double(i % 4)))
                }
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Episodes home

    private var episodesHome: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                topBar
                if let latest = latestEpisode { hero(latest) }
                if let key = store.lastWatchedKey, let ep = store.episode(forKey: key) {
                    continueWatching(ep)
                }
                seasonChips
                searchBar
                episodesLayout
                footerNote
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 140)
            .frame(maxWidth: .infinity)
        }
        .refreshable { await store.refreshFromRSS() }
    }

    private var topBar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 8) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Theme.accentGradient)
                        .font(.title3)
                        .scaleEffect(prefs.motionOn && heartPulse ? 1.12 : 1.0)
                        .animation(prefs.motionOn ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : .default,
                                   value: heartPulse)
                    Text(prefs.tr("قوة الحب"))
                        .font(.system(size: 30, weight: .heavy, design: .serif))
                        .foregroundStyle(Theme.accentGradient)
                }
                Text(prefs.tr("لكل قلب قصة"))
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.white.opacity(0.65))
            }
            Spacer()
            if let latest = latestEpisode {
                VStack(spacing: 0) {
                    Text("\(latest.n)")
                        .font(.title3.bold())
                        .foregroundColor(Theme.gold)
                    Text(prefs.tr("أحدث حلقة"))
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .liquidGlass(corner: 16)
            }
        }
        .padding(.top, 8)
    }

    private func hero(_ ep: Episode) -> some View {
        NavigationLink(value: ep) {
            ZStack(alignment: .bottomLeading) {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 300)
                    .overlay(
                        AsyncImage(url: URL(string: "https://i.ytimg.com/vi/" + ep.id + "/maxresdefault.jpg")) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            AsyncImage(url: ep.thumbURL) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Theme.burgundy
                            }
                        }
                    )
                    .clipped()

                LinearGradient(colors: [.clear, Theme.bg.opacity(0.55), Theme.bg],
                               startPoint: .top, endPoint: .bottom)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(prefs.tr("أحدث حلقة"))
                            .font(.caption.bold())
                            .foregroundColor(.black)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Capsule().fill(Theme.gold))
                        if ep.dur > 0 {
                            Text(ep.durationText)
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Capsule().fill(.black.opacity(0.45)))
                        }
                    }
                    Text("\(prefs.tr("الحلقة")) \(ep.n)")
                        .font(.system(size: 40, weight: .heavy, design: .serif))
                        .foregroundColor(.white)
                        .shadow(radius: 6)
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                        Text(prefs.tr("شاهد الآن")).bold()
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 20).padding(.vertical, 11)
                    .background(Capsule().fill(Theme.accentGradient))
                }
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Theme.gold.opacity(0.45), lineWidth: 1)
            )
            .shadow(color: Theme.rose.opacity(0.35), radius: 24, y: 10)
        }
        .buttonStyle(PressAnimationStyle())
    }

    private func continueWatching(_ ep: Episode) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(prefs.tr("أكمل المشاهدة"), systemImage: "play.circle.fill")
                .font(.headline)
                .foregroundColor(Theme.roseGold)
            NavigationLink(value: ep) {
                HStack(spacing: 14) {
                    ZStack {
                        AsyncImage(url: ep.thumbURL) { image in
                            image.resizable().scaledToFill()
                        } placeholder: { Theme.burgundy }
                        .frame(width: 128, height: 72)
                        .clipped()
                        Image(systemName: "play.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .shadow(radius: 4)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(prefs.tr("الحلقة")) \(ep.n)")
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Text(prefs.tr(ep.seasonKey == "dubbed" ? "النسخة المدبلجة" : "الموسم الحالي"))
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.6))
                    }
                    Spacer()
                    Image(systemName: prefs.language.isRTL ? "chevron.left" : "chevron.right")
                        .foregroundColor(Theme.gold.opacity(0.85))
                }
                .padding(12)
                .liquidGlass(corner: 20)
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private var seasonChips: some View {
        HStack(spacing: 8) {
            chip(key: "current", title: prefs.tr("الموسم الحالي"), icon: "flame.fill")
            chip(key: "dubbed", title: prefs.tr("المدبلج"), icon: "globe")
            chip(key: "favorites", title: prefs.tr("المفضلة"), icon: "heart.fill")
        }
    }

    private func chip(key: String, title: String, icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selectedTab = key }
        } label: {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .foregroundColor(selectedTab == key ? .black : .white.opacity(0.88))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    Capsule().fill(selectedTab == key
                                   ? AnyShapeStyle(Theme.accentGradient)
                                   : AnyShapeStyle(Color.clear))
                )
                .liquidGlassCapsule(active: selectedTab == key)
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(Theme.gold.opacity(0.85))
                TextField(prefs.tr("ابحث برقم الحلقة…"), text: $searchText)
                    .keyboardType(.numberPad)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .liquidGlass(corner: 18)

            Button { prefs.sortAscending.toggle() } label: {
                Image(systemName: prefs.sortAscending ? "arrow.up" : "arrow.down")
                    .font(.subheadline.bold())
                    .foregroundColor(Theme.gold)
                    .padding(14)
                    .liquidGlass(corner: 18)
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    @ViewBuilder
    private var episodesLayout: some View {
        if displayedEpisodes.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "heart.slash")
                    .font(.largeTitle)
                    .foregroundColor(Theme.rose.opacity(0.7))
                Text(prefs.tr(selectedTab == "favorites" ? "لسه ما ضفتش حلقات للمفضلة" : "لا توجد حلقات مطابقة"))
                    .foregroundColor(.white.opacity(0.65))
            }
            .padding(.vertical, 50)
        } else if prefs.gridLayout {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 16) {
                ForEach(displayedEpisodes) { ep in episodeCard(ep) }
            }
        } else {
            LazyVStack(spacing: 14) {
                ForEach(displayedEpisodes) { ep in episodeRow(ep) }
            }
        }
    }

    private func episodeCard(_ ep: Episode) -> some View {
        NavigationLink(value: ep) {
            ZStack(alignment: .bottomLeading) {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 190)
                    .overlay(
                        AsyncImage(url: ep.thumbURL) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            ZStack {
                                Theme.burgundy
                                Image(systemName: "heart.fill").foregroundColor(Theme.rose.opacity(0.6))
                            }
                        }
                    )
                    .clipped()

                LinearGradient(colors: [.clear, .black.opacity(0.88)],
                               startPoint: .center, endPoint: .bottom)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("\(ep.n)")
                            .font(.system(size: 26, weight: .heavy, design: .serif))
                            .foregroundColor(Theme.gold)
                        if store.newEpisodes.contains(where: { $0.key == ep.key }) {
                            Text(prefs.tr("جديد"))
                                .font(.caption2.bold())
                                .foregroundColor(.black)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Capsule().fill(Theme.gold))
                        }
                        Spacer()
                        if store.watched.contains(ep.key) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(Theme.gold)
                        }
                    }
                    HStack {
                        Text("\(prefs.tr("الحلقة")) \(ep.n)")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                        Spacer()
                        if ep.dur > 0 {
                            Text(ep.durationText)
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                .padding(12)

                VStack {
                    HStack {
                        Spacer()
                        Button { store.toggleFavorite(ep) } label: {
                            Image(systemName: store.favorites.contains(ep.key) ? "heart.fill" : "heart")
                                .foregroundColor(store.favorites.contains(ep.key) ? Theme.rose : .white)
                                .padding(8)
                                .background(Circle().fill(.black.opacity(0.4)))
                        }
                        .buttonStyle(PressAnimationStyle())
                    }
                    Spacer()
                }
                .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.gold.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
        }
        .buttonStyle(PressAnimationStyle())
    }

    private func episodeRow(_ ep: Episode) -> some View {
        NavigationLink(value: ep) {
            HStack(spacing: 14) {
                ZStack(alignment: .bottomLeading) {
                    AsyncImage(url: ep.thumbURL) { image in
                        image.resizable().scaledToFill()
                    } placeholder: { Theme.burgundy }
                    .frame(width: 132, height: 80)
                    .clipped()
                    Text("\(ep.n)")
                        .font(.headline.bold())
                        .foregroundColor(Theme.gold)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Capsule().fill(.black.opacity(0.55)))
                        .padding(6)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(prefs.tr("الحلقة")) \(ep.n)")
                        .font(.headline)
                        .foregroundColor(.white)
                    if ep.dur > 0 {
                        Text(ep.durationText)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                    }
                    if store.watched.contains(ep.key) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(Theme.gold)
                            .font(.caption)
                    }
                }
                Spacer()
                Button { store.toggleFavorite(ep) } label: {
                    Image(systemName: store.favorites.contains(ep.key) ? "heart.fill" : "heart")
                        .foregroundColor(store.favorites.contains(ep.key) ? Theme.rose : .white.opacity(0.55))
                        .padding(8)
                }
                .buttonStyle(PressAnimationStyle())
            }
            .padding(10)
            .liquidGlass(corner: 20)
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var footerNote: some View {
        VStack(spacing: 6) {
            Text(prefs.tr("اسحب لتحت لتحديث الحلقات الجديدة من القناة الرسمية"))
                .font(.caption)
                .foregroundColor(.white.opacity(0.45))
            Text(prefs.tr("الحلقات ملك لأصحابها وتُشغَّل من القناة الرسمية للبرنامج على يوتيوب"))
                .font(.caption2)
                .foregroundColor(.white.opacity(0.35))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }

    // MARK: - Liquid Glass bottom bar

    private var glassBottomBar: some View {
        HStack(spacing: 4) {
            ForEach(MainSection.allCases, id: \.self) { item in
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) { section = item }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 20, weight: .semibold))
                        Text(prefs.tr(item.titleKey))
                            .font(.caption2.bold())
                    }
                    .foregroundColor(section == item ? .black : .white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        Capsule().fill(section == item
                                       ? AnyShapeStyle(Theme.accentGradient)
                                       : AnyShapeStyle(Color.clear))
                    )
                }
                .buttonStyle(PressAnimationStyle())
            }
        }
        .padding(6)
        .liquidGlass(corner: 34)
    }

    // MARK: - Settings / Sound / Language sections

    private func sectionHeader(_ key: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Theme.accentGradient)
            Text(prefs.tr(key))
                .font(.system(size: 30, weight: .heavy, design: .serif))
                .foregroundColor(.white)
            Spacer()
        }
        .padding(.top, 8)
    }

    private func settingCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .liquidGlass(corner: 24)
    }

    private var settingsSection: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                sectionHeader("الإعدادات", icon: "gearshape.fill")

                settingCard {
                    Text(prefs.tr("المظهر")).font(.headline).foregroundColor(Theme.gold)
                    HStack(spacing: 8) {
                        chipToggle(title: prefs.tr("شبكة"), icon: "square.grid.2x2.fill", active: prefs.gridLayout) { prefs.gridLayout = true }
                        chipToggle(title: prefs.tr("قائمة"), icon: "list.bullet", active: !prefs.gridLayout) { prefs.gridLayout = false }
                    }
                    Text(prefs.tr("ترتيب الحلقات")).font(.headline).foregroundColor(Theme.gold)
                    HStack(spacing: 8) {
                        chipToggle(title: prefs.tr("الأحدث أولًا"), icon: "arrow.down", active: !prefs.sortAscending) { prefs.sortAscending = false }
                        chipToggle(title: prefs.tr("الأقدم أولًا"), icon: "arrow.up", active: prefs.sortAscending) { prefs.sortAscending = true }
                    }
                }

                settingCard {
                    Text(prefs.tr("إعادة تعيين")).font(.headline).foregroundColor(Theme.gold)
                    Button {
                        store.resetFavoritesAndWatched()
                        clearedNote = true
                    } label: {
                        Label(clearedNote ? prefs.tr("تم المسح") : prefs.tr("مسح المفضلة والمشاهَدة"),
                              systemImage: clearedNote ? "checkmark.circle.fill" : "trash.fill")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Capsule().fill(Theme.wine))
                    }
                    .buttonStyle(PressAnimationStyle())
                }

                settingCard {
                    Text(prefs.tr("عن التطبيق")).font(.headline).foregroundColor(Theme.gold)
                    Text(prefs.tr("الحلقات ملك لأصحابها وتُشغَّل من القناة الرسمية للبرنامج على يوتيوب"))
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.75))
                    VStack(spacing: 4) {
                        Text("الحقوق محفوظة للمبرمج")
                            .font(.subheadline)
                            .foregroundColor(Theme.roseGold)
                        Text("علاء عبد السلام")
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundStyle(Theme.accentGradient)
                        Text("© 2026 · 1.2")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 140)
            .frame(maxWidth: .infinity)
        }
    }

    private var soundSection: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                sectionHeader("الصوت", icon: "speaker.wave.2.fill")

                settingCard {
                    HStack {
                        Label(prefs.tr("مستوى صوت المشغّل"), systemImage: "speaker.wave.2.fill")
                            .font(.headline).foregroundColor(.white)
                        Spacer()
                        Text("\(Int(prefs.volume * 100))%")
                            .font(.subheadline.bold()).foregroundColor(Theme.gold)
                    }
                    Slider(value: $prefs.volume, in: 0...1)
                        .tint(Theme.rose)
                        .disabled(prefs.muted)
                        .opacity(prefs.muted ? 0.4 : 1)
                    Toggle(isOn: $prefs.muted) {
                        Label(prefs.tr("كتم الصوت"), systemImage: "speaker.slash.fill")
                            .foregroundColor(.white)
                    }
                    .tint(Theme.rose)
                    Text(prefs.tr("يُطبَّق مستوى الصوت على مشغّل الحلقات داخل التطبيق ويُحفظ لجلستك الجاية."))
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }

                settingCard {
                    Toggle(isOn: $prefs.hapticsOn) {
                        Label(prefs.tr("الاهتزاز عند اللمس"), systemImage: "hand.tap.fill")
                            .foregroundColor(.white)
                    }
                    .tint(Theme.rose)
                    Toggle(isOn: $prefs.motionOn) {
                        Label(prefs.tr("مؤثرات الحركة"), systemImage: "heart.fill")
                            .foregroundColor(.white)
                    }
                    .tint(Theme.rose)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 140)
            .frame(maxWidth: .infinity)
        }
    }

    private var languageSection: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                sectionHeader("اللغة", icon: "globe")
                settingCard {
                    Text(prefs.tr("اختر لغة الواجهة")).font(.headline).foregroundColor(Theme.gold)
                    ForEach(AppLanguage.allCases) { lang in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                prefs.language = lang
                            }
                        } label: {
                            HStack {
                                Text(lang.title)
                                    .font(.body.bold())
                                    .foregroundColor(prefs.language == lang ? .black : .white)
                                Spacer()
                                if prefs.language == lang {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.black)
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(prefs.language == lang
                                          ? AnyShapeStyle(Theme.accentGradient)
                                          : AnyShapeStyle(Color.clear))
                            )
                            .liquidGlass(corner: 16)
                        }
                        .buttonStyle(PressAnimationStyle())
                    }
                    Text(prefs.tr("عناوين الحلقات تبقى كما نُشرت على القناة الرسمية."))
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 140)
            .frame(maxWidth: .infinity)
        }
    }

    private func chipToggle(title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .foregroundColor(active ? .black : .white.opacity(0.88))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    Capsule().fill(active
                                   ? AnyShapeStyle(Theme.accentGradient)
                                   : AnyShapeStyle(Color.clear))
                )
                .liquidGlassCapsule(active: active)
        }
        .buttonStyle(PressAnimationStyle())
    }

    // MARK: - Intro

    private var intro: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            RadialGradient(colors: [Theme.wine.opacity(0.9), .clear],
                           center: .center, startRadius: 30, endRadius: 480)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Theme.accentGradient, lineWidth: 2)
                        .frame(width: 150, height: 150)
                    Image(systemName: "heart.fill")
                        .font(.system(size: 78))
                        .foregroundStyle(Theme.accentGradient)
                        .shadow(color: Theme.rose.opacity(0.7), radius: 26)
                        .scaleEffect(prefs.motionOn && heartPulse ? 1.14 : 1.0)
                        .animation(prefs.motionOn ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true) : .default,
                                   value: heartPulse)
                }
                Text(prefs.tr("قوة الحب"))
                    .font(.system(size: 46, weight: .heavy, design: .serif))
                    .foregroundStyle(Theme.accentGradient)
                Text(prefs.tr("لكل قلب قصة"))
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.78))
            }
        }
        .transition(.opacity)
    }
}
