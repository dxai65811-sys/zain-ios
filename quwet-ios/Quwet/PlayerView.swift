import SwiftUI
import WebKit

struct YouTubePlayerView: UIViewRepresentable {
    let videoId: String

    func makeCoordinator() -> Coordinator { Coordinator(videoId: videoId) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = true
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.navigationDelegate = context.coordinator
        // Safari-like UA so the official player serves inline playback.
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        context.coordinator.loadEmbed(in: webView)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if context.coordinator.videoId != videoId {
            context.coordinator.videoId = videoId
            context.coordinator.usedFallback = false
            context.coordinator.loadEmbed(in: uiView)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var videoId: String
        var usedFallback = false

        init(videoId: String) { self.videoId = videoId }

        func loadEmbed(in webView: WKWebView) {
            // Load the official embed as the top-level page (not via an
            // HTML string): YouTube rejects/redirects embeds whose
            // referer/origin does not match, which bounced playback
            // out to the YouTube app.
            let urlString = "https://www.youtube-nocookie.com/embed/\(videoId)?autoplay=1&playsinline=1&rel=0&modestbranding=1&vq=hd1080"
            if let url = URL(string: urlString) {
                webView.load(URLRequest(url: url))
            }
        }

        private func loadWatchFallback(in webView: WKWebView) {
            usedFallback = true
            if let url = URL(string: "https://m.youtube.com/watch?v=\(videoId)&playsinline=1") {
                webView.load(URLRequest(url: url))
            }
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }
            let scheme = (url.scheme ?? "").lowercased()
            // Never hand off to the YouTube app or any other app.
            if scheme != "http" && scheme != "https" && scheme != "about" && scheme != "data" && scheme != "blob" {
                decisionHandler(.cancel)
                return
            }
            let host = (url.host ?? "").lowercased()
            let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? false
            if isMainFrame {
                // Main frame may only show the embed itself (or, in
                // fallback mode, the official mobile watch page).
                // Taps on the title/logo that would open the watch
                // page — and from there the YouTube app via universal
                // links — are swallowed so playback stays in-app.
                let isEmbed = host.hasSuffix("youtube-nocookie.com") && url.path.hasPrefix("/embed/")
                let isWatchFallback = usedFallback && host == "m.youtube.com"
                if !isEmbed && !isWatchFallback {
                    decisionHandler(.cancel)
                    return
                }
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            // Popups / target=_blank (e.g. "Watch on YouTube") stay out.
            return nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            applyVolume(in: webView)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self, weak webView] in
                guard let self, let webView else { return }
                self.applyVolume(in: webView)
            }
        }

        private func applyVolume(in webView: WKWebView) {
            let d = UserDefaults.standard
            let volume = d.object(forKey: "playerVolume") as? Double ?? 1.0
            let muted = d.object(forKey: "playerMuted") as? Bool ?? false
            let js = "var v=document.querySelector('video'); if(v){ v.volume=\(volume); v.muted=\(muted ? "true" : "false"); }"
            webView.evaluateJavaScript(js, completionHandler: nil)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if !usedFallback { loadWatchFallback(in: webView) }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            if !usedFallback { loadWatchFallback(in: webView) }
        }
    }
}

struct PlayerScreen: View {
    let episode: Episode
    @ObservedObject var store: EpisodeStore
    @ObservedObject var prefs: AppPrefs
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
                        Text("\(prefs.tr("الحلقة")) \(episode.n)")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(Theme.gold)
                        Text(prefs.tr(episode.seasonKey == "dubbed" ? "النسخة المدبلجة" : "الموسم الحالي"))
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))
                        if episode.dur > 0 {
                            Text("\(prefs.tr("المدة")): \(episode.durationText)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.55))
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            store.toggleFavorite(episode)
                        } label: {
                            Label(prefs.tr(store.favorites.contains(episode.key) ? "في المفضلة" : "أضف للمفضلة"),
                                  systemImage: store.favorites.contains(episode.key) ? "heart.fill" : "heart")
                                .font(.subheadline.bold())
                                .foregroundColor(Theme.roseGold)
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .liquidGlass(corner: 14)
                        }
                        .buttonStyle(PressAnimationStyle())

                        Button {
                            if let url = URL(string: "https://www.youtube.com/watch?v=" + episode.id) {
                                openURL(url)
                            }
                        } label: {
                            Label(prefs.tr("فتح في يوتيوب"), systemImage: "play.rectangle.fill")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .liquidGlass(corner: 14)
                        }
                        .buttonStyle(PressAnimationStyle())
                    }

                    Button {
                        if let url = URL(string: "https://www.primevideo.com/search/ref=atv_nb_sr?phrase=Quwet%20El%20Hob") {
                            openURL(url)
                        }
                    } label: {
                        Label(prefs.tr("المشاهدة على Prime Video"), systemImage: "tv.fill")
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

                    Text(prefs.tr("الحلقة تُشغَّل من القناة الرسمية للبرنامج على يوتيوب. لو عندك يوتيوب بريميوم هتشتغل بدون إعلانات وبأعلى جودة تلقائيًا."))
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
                .padding(18)
            }
        }
        .navigationTitle(prefs.tr("قوة الحب"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.bg, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { store.markWatched(episode) }
    }
}
