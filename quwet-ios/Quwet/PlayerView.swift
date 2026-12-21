import SwiftUI
import WebKit

struct YouTubePlayerView: UIViewRepresentable {
    let videoId: String

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        let html = """
        <!DOCTYPE html><html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>body{margin:0;background:#000}iframe{position:absolute;top:0;left:0;width:100%;height:100%;border:0}</style></head>
        <body><iframe src="https://www.youtube.com/embed/\(videoId)?autoplay=1&playsinline=1&rel=0&modestbranding=1&vq=hd1080"
        allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe></body></html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: "https://www.youtube.com"))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct PlayerScreen: View {
    let episode: Episode
    @ObservedObject var store: EpisodeStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    YouTubePlayerView(videoId: episode.id)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Theme.gold.opacity(0.4), lineWidth: 1)
                        )

                    VStack(spacing: 6) {
                        Text("الحلقة \(episode.n)")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(Theme.gold)
                        Text(episode.seasonKey == "dubbed" ? "النسخة المدبلجة" : "الموسم الحالي")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))
                        if episode.dur > 0 {
                            Text("المدة: \(episode.durationText)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.55))
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            store.toggleFavorite(episode)
                        } label: {
                            Label(store.favorites.contains(episode.key) ? "في المفضلة" : "أضف للمفضلة",
                                  systemImage: store.favorites.contains(episode.key) ? "heart.fill" : "heart")
                                .font(.subheadline.bold())
                                .foregroundColor(Theme.roseGold)
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .glassCard(corner: 14)
                        }
                        .buttonStyle(PressAnimationStyle())

                        Button {
                            if let url = URL(string: "https://www.youtube.com/watch?v=" + episode.id) {
                                openURL(url)
                            }
                        } label: {
                            Label("فتح في يوتيوب", systemImage: "play.rectangle.fill")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .glassCard(corner: 14)
                        }
                        .buttonStyle(PressAnimationStyle())
                    }

                    Button {
                        if let url = URL(string: "https://www.primevideo.com/search/ref=atv_nb_sr?phrase=Quwet%20El%20Hob") {
                            openURL(url)
                        }
                    } label: {
                        Label("المشاهدة على Prime Video", systemImage: "tv.fill")
                            .font(.subheadline.bold())
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(LinearGradient(colors: [Theme.gold, Theme.roseGold],
                                                         startPoint: .leading, endPoint: .trailing))
                            )
                    }
                    .buttonStyle(PressAnimationStyle())

                    Text("الحلقة تُشغَّل من القناة الرسمية للبرنامج على يوتيوب. لو عندك يوتيوب بريميوم هتشتغل بدون إعلانات وبأعلى جودة تلقائيًا.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
                .padding(18)
            }
        }
        .navigationTitle("قوة الحب")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.bg, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { store.markWatched(episode) }
    }
}
