import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var model = WebModel()

    var body: some View {
        ZStack {
            WebView(model: model)
                .ignoresSafeArea(edges: .bottom)

            if model.isLoading && !model.hasLoadedOnce {
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.62, green: 0.48, blue: 1.0),
                                 Color(red: 0.49, green: 0.23, blue: 0.93),
                                 Color(red: 0.36, green: 0.13, blue: 0.71)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()

                    VStack(spacing: 18) {
                        Text("9")
                            .font(.system(size: 110, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("9Rime")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.3)
                    }
                }
                .transition(.opacity)
            }

            if model.loadFailed {
                VStack(spacing: 14) {
                    Image(systemName: "wifi.slash")
                        .font(.largeTitle)
                        .foregroundStyle(Color(red: 0.49, green: 0.23, blue: 0.93))
                    Text("مفيش اتصال بالإنترنت")
                        .font(.headline)
                    Text("اتأكد من الاتصال وحاول تاني")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("حاول تاني") { model.reload() }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.49, green: 0.23, blue: 0.93))
                }
                .padding(28)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal, 32)
            }
        }
        .overlay(alignment: .bottom) {
            if model.hasLoadedOnce {
                glassToolbar
                    .padding(.bottom, 18)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.35), value: model.hasLoadedOnce)
    }
}

extension ContentView {
    private var glassToolbar: some View {
        HStack(spacing: 26) {
            toolbarButton(icon: "chevron.backward", enabled: model.canGoBack) { model.goBack() }
            toolbarButton(icon: "chevron.forward", enabled: model.canGoForward) { model.goForward() }
            toolbarButton(icon: "house.fill", enabled: true) { model.goHome() }
            toolbarButton(icon: "arrow.clockwise", enabled: true) { model.reload() }
            ShareLink(item: model.currentURL) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Color(red: 0.49, green: 0.23, blue: 0.93))
            }
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 15)
        .liquidGlassCapsule()
        .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 6)
    }

    private func toolbarButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(enabled ? Color(red: 0.49, green: 0.23, blue: 0.93) : Color.gray.opacity(0.4))
        }
        .disabled(!enabled)
    }
}

extension View {
    @ViewBuilder
    func liquidGlassCapsule() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            self.background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
        }
    }
}

final class WebModel: ObservableObject {
    @Published var isLoading = true
    @Published var hasLoadedOnce = false
    @Published var loadFailed = false
    @Published var canGoBack = false
    @Published var canGoForward = false
    weak var webView: WKWebView?

    func goBack() { webView?.goBack() }
    func goForward() { webView?.goForward() }
    func goHome() { webView?.load(URLRequest(url: URL(string: "https://9rime.app")!)) }
    var currentURL: URL { webView?.url ?? URL(string: "https://9rime.app")! }

    func reload() {
        loadFailed = false
        if webView?.url == nil {
            webView?.load(URLRequest(url: URL(string: "https://9rime.app")!))
        } else {
            webView?.reload()
        }
    }
}

struct WebView: UIViewRepresentable {
    @ObservedObject var model: WebModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = true

        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.refresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        context.coordinator.refreshControl = refresh

        model.webView = webView
        webView.load(URLRequest(url: URL(string: "https://9rime.app")!))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let model: WebModel
        weak var refreshControl: UIRefreshControl?

        init(model: WebModel) { self.model = model }

        @objc func refresh(_ sender: UIRefreshControl) {
            model.webView?.reload()
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.isLoading = true
                self.model.loadFailed = false
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.isLoading = false
                self.model.hasLoadedOnce = true
                self.model.loadFailed = false
                self.model.canGoBack = webView.canGoBack
                self.model.canGoForward = webView.canGoForward
                self.refreshControl?.endRefreshing()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleFailure(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleFailure(error)
        }

        private func handleFailure(_ error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            DispatchQueue.main.async {
                self.model.isLoading = false
                if !self.model.hasLoadedOnce {
                    self.model.loadFailed = true
                }
                self.refreshControl?.endRefreshing()
            }
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            if let scheme = url.scheme, ["tel", "mailto", "sms", "whatsapp"].contains(scheme) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        // روابط تفتح نافذة جديدة: افتحها في نفس الشاشة
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
