import SwiftUI
import WebKit
import LocalAuthentication

struct ContentView: View {
    @StateObject private var model = WebModel()
    @State private var locked = true
    @State private var authenticating = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            // خلفية بلون هيدر الموقع تمتد تحت شريط الحالة بشكل متناسق
            model.topColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: model.topColor)

            WebView(model: model)
                .ignoresSafeArea(edges: .bottom)

            if model.hasNav && !locked {
                VStack {
                    Spacer()
                    glassTabBar
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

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
        .overlay {
            if locked {
                lockScreen
            }
        }
        .onAppear { authenticate() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                locked = true
            } else if phase == .active && locked {
                authenticate()
            }
        }
        .onReceive(Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()) { _ in
            model.checkTheme()
            model.checkNav()
            model.syncSiteTheme(deviceDark: colorScheme == .dark)
        }
        .animation(.easeInOut(duration: 0.35), value: model.hasLoadedOnce)
    }
}

extension ContentView {
    private var glassTabBar: some View {
        HStack(spacing: 0) {
            tabItem("التسويات", icon: "banknote")
            tabItem("روابط الدفع", icon: "link")
            centerButton
            tabItem("المعاملات", icon: "arrow.left.arrow.right")
            tabItem("الرئيسية", icon: "square.grid.2x2")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .modifier(GlassBarModifier())
    }

    private func tabItem(_ label: String, icon: String) -> some View {
        let selected = model.selectedTab == label
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                model.tapNav(label)
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .medium))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(
                        selected ? Color(red: 0.49, green: 0.23, blue: 0.93).opacity(0.16) : .clear,
                        in: Capsule()
                    )
                Text(label)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
            }
            .foregroundStyle(selected
                ? Color(red: 0.49, green: 0.23, blue: 0.93)
                : Color.secondary)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var centerButton: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                model.tapNav("إنشاء رابط")
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.62, green: 0.48, blue: 1.0),
                                     Color(red: 0.49, green: 0.23, blue: 0.93)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
                    .shadow(color: Color(red: 0.49, green: 0.23, blue: 0.93).opacity(0.45), radius: 14, y: 6)
                    .offset(y: -16)
                Text("إنشاء رابط")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(red: 0.49, green: 0.23, blue: 0.93))
                    .offset(y: -12)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var lockScreen: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.62, green: 0.48, blue: 1.0),
                         Color(red: 0.49, green: 0.23, blue: 0.93),
                         Color(red: 0.36, green: 0.13, blue: 0.71)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: "faceid")
                    .font(.system(size: 72, weight: .light))
                    .foregroundStyle(.white)
                Text("9Rime مقفل")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("افتح بـ Face ID عشان تكمل")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                Button {
                    authenticate()
                } label: {
                    Label("فتح بـ Face ID", systemImage: "lock.open.fill")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.36, green: 0.13, blue: 0.71))
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(.white, in: Capsule())
                }
                .disabled(authenticating)
            }
            .padding(32)
        }
    }

    private func authenticate() {
        guard locked, !authenticating else { return }
        authenticating = true
        let context = LAContext()
        var error: NSError?
        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication
        context.evaluatePolicy(policy, localizedReason: "افتح 9Rime بـ Face ID") { success, _ in
            DispatchQueue.main.async {
                authenticating = false
                if success {
                    locked = false
                }
            }
        }
    }
}

final class WebModel: ObservableObject {
    @Published var isLoading = true
    @Published var hasLoadedOnce = false
    @Published var loadFailed = false
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var topColor = Color(red: 0.965, green: 0.965, blue: 0.98)
    @Published var isDarkSite = false
    @Published var hasNav = false
    @Published var selectedTab = "الرئيسية"

    func checkNav() {
        let js = """
        (function() {
          var all = document.querySelectorAll('body *');
          for (var i = 0; i < all.length; i++) {
            var t = all[i].textContent || '';
            if (t.indexOf('الرئيسية') === -1 || t.indexOf('التسويات') === -1) continue;
            var r = all[i].getBoundingClientRect();
            if (r.height >= 45 && r.height <= 140 && r.width > window.innerWidth * 0.65 &&
                r.bottom > window.innerHeight - 130) return true;
          }
          return false;
        })()
        """
        webView?.evaluateJavaScript(js) { [weak self] result, _ in
            guard let self else { return }
            DispatchQueue.main.async {
                self.hasNav = (result as? Bool) ?? false
            }
        }
    }

    func syncSiteTheme(deviceDark: Bool) {
        let js = """
        (function() {
          var c = getComputedStyle(document.body).backgroundColor;
          var m = c.match(/\\d+/g);
          if (!m) return 'unknown';
          var dark = (0.299 * m[0] + 0.587 * m[1] + 0.114 * m[2]) < 90;
          var wantDark = \\(deviceDark ? "true" : "false");
          if (dark === wantDark) return 'ok';
          var btns = document.querySelectorAll('header button, button');
          for (var i = 0; i < btns.length; i++) {
            var b = btns[i];
            var label = (b.getAttribute('aria-label') || '') + ' ' + (b.title || '');
            var r = b.getBoundingClientRect();
            if (r.top < 120 && (label.indexOf('theme') !== -1 || label.indexOf('dark') !== -1 ||
                label.indexOf('light') !== -1 || label.indexOf('ثيم') !== -1 || b.querySelector('svg'))) {
              b.click();
              return 'toggled';
            }
          }
          return 'notfound';
        })()
        """
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    func tapNav(_ label: String) {
        selectedTab = label
        let js = """
        (function() {
          var els = document.querySelectorAll('a, button, [role=button]');
          for (var i = 0; i < els.length; i++) {
            if ((els[i].textContent || '').indexOf('\\(label)') !== -1) { els[i].click(); return true; }
          }
          return false;
        })()
        """
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    func checkTheme() {
        let js = """
        (function() {
          // اللون الحقيقي المرسوم أعلى الصفحة (الهيدر نفسه)، مش meta theme-color
          // ولا لون body الثابت، لأن دول ممكن يفضلوا أسود في ثيمَي الموقع.
          function solidBg(el) {
            while (el && el !== document.documentElement) {
              var c = getComputedStyle(el).backgroundColor;
              var m = c && c.match(/rgba?\\((\\d+),\\s*(\\d+),\\s*(\\d+)(?:,\\s*([0-9.]+))?\\)/);
              if (m && (m[4] === undefined || parseFloat(m[4]) > 0.05)) return c;
              el = el.parentElement;
            }
            return null;
          }
          var fractions = [0.5, 0.38, 0.62, 0.28, 0.72];
          for (var i = 0; i < fractions.length; i++) {
            var x = Math.floor(window.innerWidth * fractions[i]);
            var stack = document.elementsFromPoint ? document.elementsFromPoint(x, 10) : [];
            for (var j = 0; j < stack.length; j++) {
              var found = solidBg(stack[j]);
              if (found) return found;
            }
          }
          var header = document.querySelector('header');
          if (header) { var hc = solidBg(header); if (hc) return hc; }
          var root = document.documentElement;
          var cls = (root.className || '') + ' ' + (document.body ? document.body.className : '');
          var attr = (root.getAttribute('data-theme') || '') + ' ' + (document.body ? (document.body.getAttribute('data-theme') || '') : '');
          if (/dark/i.test(cls + ' ' + attr)) return 'dark';
          if (/light/i.test(cls + ' ' + attr)) return 'light';
          return null;
        })()
        """
        webView?.evaluateJavaScript(js) { [weak self] result, _ in
            guard let self, let text = result as? String else { return }
            let lowered = text.lowercased()
            if lowered == "dark" || lowered == "light" {
                DispatchQueue.main.async {
                    if lowered == "dark" {
                        self.topColor = Color(red: 0.051, green: 0.043, blue: 0.078)
                        self.isDarkSite = true
                    } else {
                        self.topColor = Color(red: 0.957, green: 0.957, blue: 0.973)
                        self.isDarkSite = false
                    }
                }
                return
            }
            if lowered.hasPrefix("#"), lowered.count == 7,
               let value = Int(lowered.dropFirst(), radix: 16) {
                let r = Double((value >> 16) & 0xFF) / 255
                let g = Double((value >> 8) & 0xFF) / 255
                let b = Double(value & 0xFF) / 255
                DispatchQueue.main.async {
                    self.topColor = Color(red: r, green: g, blue: b)
                    self.isDarkSite = (0.299 * r + 0.587 * g + 0.114 * b) < 0.5
                }
                return
            }
            let numbers = text.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted)
                .filter { !$0.isEmpty }
                .compactMap { Double($0) }
            guard numbers.count >= 3 else { return }
            let r = numbers[0] / 255, g = numbers[1] / 255, b = numbers[2] / 255
            DispatchQueue.main.async {
                self.topColor = Color(red: r, green: g, blue: b)
                self.isDarkSite = (0.299 * r + 0.587 * g + 0.114 * b) < 0.5
                let ui = UIColor(red: r, green: g, blue: b, alpha: 1)
                self.webView?.backgroundColor = ui
                self.webView?.scrollView.backgroundColor = ui
            }
        }
    }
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

        // شريط التنقل السفلي بتاع الموقع يبقى Liquid Glass بنفس تصميمه
        let navScript = WKUserScript(
            source: """
            (function() {
              function findNav() {
                var all = document.querySelectorAll('body *');
                var best = null, bestArea = Infinity;
                for (var i = 0; i < all.length; i++) {
                  var el = all[i];
                  var t = el.textContent || '';
                  if (t.indexOf('الرئيسية') === -1 || t.indexOf('التسويات') === -1) continue;
                  var r = el.getBoundingClientRect();
                  if (r.height < 45 || r.height > 140) continue;
                  if (r.width < window.innerWidth * 0.65) continue;
                  if (r.bottom < window.innerHeight - 130) continue;
                  var area = r.width * r.height;
                  if (area < bestArea) { bestArea = area; best = el; }
                }
                return best;
              }
              function isDark() {
                var c = getComputedStyle(document.body).backgroundColor;
                var m = c.match(/\\d+/g);
                if (!m) return false;
                return (0.299 * m[0] + 0.587 * m[1] + 0.114 * m[2]) < 90;
              }
              function apply() {
                var nav = findNav();
                if (!nav) return;
                var dark = isDark();
                nav.style.setProperty('visibility', 'hidden', 'important');
              }
              apply();
              setInterval(apply, 800);
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(navScript)

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = true
        webView.backgroundColor = .white
        webView.scrollView.backgroundColor = .white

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
                self.model.checkTheme()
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


struct GlassBarModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            content.background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        }
    }
}
