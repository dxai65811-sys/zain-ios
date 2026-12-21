import SwiftUI

struct ContentView: View {
    @StateObject private var store = EpisodeStore()
    @State private var showIntro = true
    @State private var selectedTab = "current"
    @State private var searchText = ""
    @State private var showAbout = false
    @State private var sortAscending = false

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
        return list.sorted { sortAscending ? $0.n < $1.n : $0.n > $1.n }
    }

    var body: some View {
        ZStack {
            NavigationStack {
                ZStack {
                    background
                    ScrollView {
                        VStack(spacing: 16) {
                            header
                            if let key = store.lastWatchedKey, let ep = store.episode(forKey: key) {
                                continueWatching(ep)
                            }
                            tabPicker
                            searchBar
                            episodesGrid
                            footerNote
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 30)
                    }
                    .refreshable { await store.refreshFromRSS() }
                }
                .navigationBarHidden(true)
                .navigationDestination(for: Episode.self) { ep in
                    PlayerScreen(episode: ep, store: store)
                }
            }
            if showIntro { intro }
        }
        .sheet(isPresented: $showAbout) { aboutSheet }
        .task { await store.refreshFromRSS() }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeOut(duration: 0.6)) { showIntro = false }
            }
        }
    }

    private var background: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.burgundy.opacity(0.85), .clear],
                           center: .top, startRadius: 40, endRadius: 520)
            VStack {
                Spacer()
                RadialGradient(colors: [Theme.rose.opacity(0.18), .clear],
                               center: .bottom, startRadius: 20, endRadius: 420)
                    .frame(height: 320)
            }
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Image(systemName: "heart.fill")
                        .foregroundColor(Theme.rose)
                        .font(.title2)
                    Text("قوة الحب")
                        .font(.system(size: 34, weight: .bold, design: .serif))
                        .foregroundColor(Theme.gold)
                }
                Text("كل الحلقات من القناة الرسمية")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.65))
            }
            Spacer()
            Button { showAbout = true } label: {
                Image(systemName: "info.circle")
                    .font(.title3)
                    .foregroundColor(Theme.gold)
                    .padding(10)
                    .glassCard(corner: 12)
            }
            .buttonStyle(PressAnimationStyle())
        }
        .padding(.top, 10)
    }

    private func continueWatching(_ ep: Episode) -> some View {
        NavigationLink(value: ep) {
            HStack(spacing: 14) {
                AsyncImage(url: ep.thumbURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Theme.burgundy
                }
                .frame(width: 110, height: 62)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Label("أكمل المشاهدة", systemImage: "play.circle.fill")
                        .font(.caption.bold())
                        .foregroundColor(Theme.roseGold)
                    Text("الحلقة \(ep.n)")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(ep.seasonKey == "dubbed" ? "النسخة المدبلجة" : "الموسم الحالي")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
                Spacer()
                Image(systemName: "chevron.left")
                    .foregroundColor(Theme.gold.opacity(0.8))
            }
            .padding(12)
            .glassCard()
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var tabPicker: some View {
        HStack(spacing: 8) {
            tabButton(key: "current", title: "الموسم الحالي", icon: "flame.fill")
            tabButton(key: "dubbed", title: "المدبلج", icon: "globe")
            tabButton(key: "favorites", title: "المفضلة", icon: "heart.fill")
        }
    }

    private func tabButton(key: String, title: String, icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selectedTab = key }
        } label: {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .foregroundColor(selectedTab == key ? .black : .white.opacity(0.85))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(selectedTab == key
                              ? AnyShapeStyle(LinearGradient(colors: [Theme.gold, Theme.roseGold],
                                                             startPoint: .leading, endPoint: .trailing))
                              : AnyShapeStyle(Theme.card))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Theme.gold.opacity(0.35), lineWidth: 1)
                )
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(Theme.gold.opacity(0.8))
                TextField("ابحث برقم الحلقة…", text: $searchText)
                    .keyboardType(.numberPad)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .glassCard(corner: 14)

            Button { sortAscending.toggle() } label: {
                Image(systemName: sortAscending ? "arrow.up" : "arrow.down")
                    .font(.subheadline.bold())
                    .foregroundColor(Theme.gold)
                    .padding(12)
                    .glassCard(corner: 14)
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private var episodesGrid: some View {
        Group {
            if displayedEpisodes.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "heart.slash")
                        .font(.largeTitle)
                        .foregroundColor(Theme.rose.opacity(0.7))
                    Text(selectedTab == "favorites" ? "لسه ما ضفتش حلقات للمفضلة" : "لا توجد حلقات مطابقة")
                        .foregroundColor(.white.opacity(0.65))
                }
                .padding(.vertical, 50)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(displayedEpisodes) { ep in
                        episodeCard(ep)
                    }
                }
            }
        }
    }

    private func episodeCard(_ ep: Episode) -> some View {
        NavigationLink(value: ep) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    AsyncImage(url: ep.thumbURL) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        ZStack {
                            Theme.burgundy
                            Image(systemName: "heart.fill")
                                .foregroundColor(Theme.rose.opacity(0.6))
                        }
                    }
                    .frame(height: 104)
                    .clipped()

                    if store.newEpisodes.contains(where: { $0.key == ep.key }) {
                        Text("جديد")
                            .font(.caption2.bold())
                            .foregroundColor(.black)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Theme.gold))
                            .padding(8)
                    }

                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Image(systemName: "play.circle.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .shadow(radius: 4)
                                .padding(8)
                        }
                    }
                }

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("الحلقة \(ep.n)")
                            .font(.headline)
                            .foregroundColor(.white)
                        if ep.dur > 0 {
                            Text(ep.durationText)
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.55))
                        }
                    }
                    Spacer()
                    Button {
                        store.toggleFavorite(ep)
                    } label: {
                        Image(systemName: store.favorites.contains(ep.key) ? "heart.fill" : "heart")
                            .foregroundColor(store.favorites.contains(ep.key) ? Theme.rose : .white.opacity(0.5))
                            .padding(6)
                    }
                    .buttonStyle(PressAnimationStyle())
                    if store.watched.contains(ep.key) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(Theme.gold)
                            .font(.caption)
                    }
                }
                .padding(12)
            }
            .glassCard()
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var footerNote: some View {
        VStack(spacing: 6) {
            Text("اسحب لتحت لتحديث الحلقات الجديدة من القناة الرسمية")
                .font(.caption)
                .foregroundColor(.white.opacity(0.45))
            Text("الحلقات ملك لأصحابها وتُشغَّل من القناة الرسمية للبرنامج على يوتيوب")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.35))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private var intro: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            RadialGradient(colors: [Theme.burgundy.opacity(0.9), .clear],
                           center: .center, startRadius: 30, endRadius: 460)
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 84))
                    .foregroundStyle(LinearGradient(colors: [Theme.gold, Theme.rose],
                                                    startPoint: .top, endPoint: .bottom))
                    .shadow(color: Theme.rose.opacity(0.6), radius: 24)
                Text("قوة الحب")
                    .font(.system(size: 44, weight: .bold, design: .serif))
                    .foregroundColor(Theme.gold)
                Text("لكل قلب قصة")
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.75))
            }
        }
        .transition(.opacity)
    }

    private var aboutSheet: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(LinearGradient(colors: [Theme.gold, Theme.rose],
                                                    startPoint: .top, endPoint: .bottom))
                Text("قوة الحب")
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundColor(Theme.gold)
                Text("تطبيق بسيط يجمع كل حلقات برنامج «قوة الحب» مرتبة، ويشغّلها من القناة الرسمية للبرنامج على يوتيوب بأعلى جودة متاحة. لو عندك يوتيوب بريميوم أو اشتراك Prime Video هتكون المشاهدة بدون إعلانات.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Text("الحلقات وحقوقها ملك لأصحابها، وهذا التطبيق لا يستضيف أي محتوى.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.55))
                    .multilineTextAlignment(.center)

                VStack(spacing: 4) {
                    Text("الحقوق محفوظة للمبرمج")
                        .font(.subheadline)
                        .foregroundColor(Theme.roseGold)
                    Text("علاء عبد السلام")
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundColor(Theme.gold)
                    Text("© 2026")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.top, 10)
                Spacer()
            }
            .padding(28)
        }
        .presentationDetents([.medium, .large])
        .environment(\.layoutDirection, .rightToLeft)
    }
}
