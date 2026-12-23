import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var model = WebModel()
    @State private var showSplash = true
    var body: some View {
        ZStack {
            TabView {
                WebTab(url: "https://quran-egy.web.app/#/")
                    .tabItem { Label("الرئيسية", systemImage: "house.fill") }
                WebTab(url: "https://quran-egy.web.app/#/quran")
                    .tabItem { Label("القرآن", systemImage: "book.fill") }
                AboutView()
                    .tabItem { Label("حول", systemImage: "info.circle.fill") }
            }
            .tint(Color(red:0.04,green:0.42,blue:0.33))
            if showSplash {
                ZStack {
                    LinearGradient(colors: [Color(red:0.02,green:0.16,blue:0.13), Color(red:0.04,green:0.29,blue:0.23)], startPoint:.top, endPoint:.bottom).ignoresSafeArea()
                    VStack(spacing:16) {
                        Image(systemName:"moon.stars.fill").font(.system(size:72)).foregroundStyle(Color(red:0.83,green:0.69,blue:0.22))
                        Text("سكينة").font(.system(size:44,weight:.bold)).foregroundStyle(.white)
                        ProgressView().tint(.white)
                        Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.footnote).foregroundStyle(.white.opacity(0.85)).multilineTextAlignment(.center).padding(.top,24)
                    }.padding(32)
                }.transition(.opacity)
            }
            if model.loadFailed && !showSplash {
                VStack(spacing:14) {
                    Image(systemName:"wifi.slash").font(.largeTitle)
                    Text("مفيش اتصال بالإنترنت").font(.headline)
                    Button("حاول تاني") { model.reload() }.buttonStyle(.borderedProminent)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.caption).foregroundStyle(.secondary)
                }.padding(28).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius:24)).padding(.horizontal,32)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline:.now()+2.2) { withAnimation { showSplash=false } }
        }
        .animation(.easeInOut(duration:0.35), value: showSplash)
    }
}

struct WebTab: View {
    let url: String
    @StateObject private var model = WebModel()
    var body: some View {
        ZStack {
            WebView(model: model, url: URL(string: url)!)
            if model.loadFailed {
                VStack(spacing:14) {
                    Image(systemName:"wifi.slash").font(.largeTitle)
                    Text("مفيش اتصال بالإنترنت").font(.headline)
                    Button("حاول تاني") { model.reload() }.buttonStyle(.borderedProminent)
                }.padding(28).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius:24)).padding(.horizontal,32)
            }
        }
    }
}

struct AboutView: View {
    var body: some View {
        VStack(spacing:16) {
            Image(systemName:"moon.stars.fill").font(.system(size:64)).foregroundStyle(Color(red:0.83,green:0.69,blue:0.22))
            Text("سكينة").font(.largeTitle.bold())
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.headline).multilineTextAlignment(.center)
            Text("الإصدار 1.0").font(.subheadline).foregroundStyle(.secondary)
        }.padding(32)
    }
}

final class WebModel: ObservableObject {
    @Published var loadFailed=false
    weak var webView: WKWebView?
    var home = URL(string:"https://quran-egy.web.app/#/quran")!
    func reload(){ loadFailed=false; if webView?.url==nil { webView?.load(URLRequest(url:home)) } else { webView?.reload() } }
}

struct WebView: UIViewRepresentable {
    @ObservedObject var model: WebModel
    var url: URL = URL(string:"https://quran-egy.web.app/#/quran")!
    func makeCoordinator() -> Coordinator { Coordinator(model:model) }
    func makeUIView(context:Context) -> WKWebView {
        let config=WKWebViewConfiguration(); config.websiteDataStore = .default(); config.allowsInlineMediaPlayback=true
        let webView=WKWebView(frame:.zero, configuration:config)
        webView.navigationDelegate=context.coordinator; webView.uiDelegate=context.coordinator
        webView.allowsBackForwardNavigationGestures=true; webView.scrollView.bounces=true
        let refresh=UIRefreshControl(); refresh.addTarget(context.coordinator, action:#selector(Coordinator.refresh(_:)), for:.valueChanged)
        webView.scrollView.refreshControl=refresh; context.coordinator.refreshControl=refresh
        model.home=url; model.webView=webView; webView.load(URLRequest(url:url)); return webView
    }
    func updateUIView(_ uiView:WKWebView, context:Context) {}
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let model: WebModel; weak var refreshControl: UIRefreshControl?
        init(model:WebModel){ self.model=model }
        @objc func refresh(_ sender:UIRefreshControl){ model.webView?.reload() }
        func webView(_ webView:WKWebView, didFinish navigation:WKNavigation!){ DispatchQueue.main.async{ self.model.loadFailed=false; self.refreshControl?.endRefreshing() } }
        func webView(_ webView:WKWebView, didFail navigation:WKNavigation!, withError error:Error){ handle(error) }
        func webView(_ webView:WKWebView, didFailProvisionalNavigation navigation:WKNavigation!, withError error:Error){ handle(error) }
        private func handle(_ error:Error){ if (error as NSError).code==NSURLErrorCancelled { return }; DispatchQueue.main.async{ self.model.loadFailed=true; self.refreshControl?.endRefreshing() } }
        func webView(_ webView:WKWebView, decidePolicyFor navigationAction:WKNavigationAction, decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
            if let url=navigationAction.request.url, let scheme=url.scheme, ["tel","mailto","sms","whatsapp"].contains(scheme){ UIApplication.shared.open(url); decisionHandler(.cancel); return }
            decisionHandler(.allow)
        }
        func webView(_ webView:WKWebView, createWebViewWith configuration:WKWebViewConfiguration, for navigationAction:WKNavigationAction, windowFeatures:WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame==nil, let url=navigationAction.request.url { webView.load(URLRequest(url:url)) }; return nil
        }
    }
}
