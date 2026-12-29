import SwiftUI
import UIKit
import WebKit
import AVKit
import AVFoundation
import UserNotifications

// «إدارة المحتوى» 3.1 — نسخة الموقع نفسه بالكامل داخل التطبيق.
// ملف index.html المدمج هو موقع المعاينة حرفيًا (نفس الأقسام والترتيب
// والألوان والحركة والانترو وبار جوجل وكل الإضافات)، ومكتباته وخطوطه
// مدمجة داخله فيعمل دون اتصال. الغلاف الأصلي يضيف: حفظ دائم لبيانات
// الموقع، تنزيل الملفات المولّدة ومشاركتها، فتح الروابط الخارجية،
// هابتك عند الضغط، وسطر الحقوق.
// الحقوق محفوظة للمبرمج علاء عبد السلام

@main struct IdaraApp: App {
    var body: some Scene {
        WindowGroup { RootView().ignoresSafeArea() }
    }
}

struct RootView: View {
    @State private var failed = false
    @State private var loading = true
    @State private var reloadToken = 0

    var body: some View {
        ZStack {
            Color(UIColor.systemBackground).ignoresSafeArea()
            SiteWebView(failed: $failed, loading: $loading, reloadToken: reloadToken)
                .ignoresSafeArea()
            if loading && !failed {
                ProgressView().controlSize(.large)
            }
            if failed {
                VStack(spacing: 14) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 40)).foregroundStyle(.orange)
                    Text("تعذّر فتح النظام").font(.headline)
                    Text("جرّب مرة أخرى، وبياناتك المحفوظة لن تضيع.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Button("إعادة المحاولة") {
                        failed = false; loading = true; reloadToken += 1
                    }
                    .buttonStyle(.borderedProminent)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(.caption).foregroundStyle(.secondary).padding(.top, 8)
                }
                .padding(24)
                .background(Color(UIColor.systemBackground))
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct SiteWebView: UIViewRepresentable {
    @Binding var failed: Bool
    @Binding var loading: Bool
    var reloadToken: Int

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsAirPlayForMediaPlayback = true

        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "idara")
        if let restore = Coordinator.restoreScript() {
            controller.addUserScript(WKUserScript(
                source: restore, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        controller.addUserScript(WKUserScript(
            source: Coordinator.bridgeScript,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true))
        config.userContentController = controller

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground
        context.coordinator.webView = webView
        UNUserNotificationCenter.current().delegate = context.coordinator
        load(webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastReloadToken = reloadToken
            load(webView)
        }
    }

    private func load(_ webView: WKWebView) {
        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            DispatchQueue.main.async { failed = true; loading = false }
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate,
                             WKScriptMessageHandler, WKDownloadDelegate,
                             UNUserNotificationCenterDelegate,
                             AVSpeechSynthesizerDelegate {
        var parent: SiteWebView
        weak var webView: WKWebView?
        var lastReloadToken = 0
        private var downloadDestination: URL?
        private var chunkedDownloads: [String: (name: String, mime: String, url: URL, handle: FileHandle, total: Int, received: Int)] = [:]
        // الصوت البشري الأصلي: نطق iOS نفسه، يشتغل حتى لو الجهاز صامت
        private let synthesizer = AVSpeechSynthesizer()
        private var utteranceIds: [ObjectIdentifier: String] = [:]

        init(parent: SiteWebView) {
            self.parent = parent
            super.init()
            synthesizer.delegate = self
        }

        private func speakEvent(_ id: String, _ event: String, _ charIndex: Int = 0) {
            DispatchQueue.main.async {
                self.webView?.evaluateJavaScript(
                    "window.__idaraSpeakEvent && window.__idaraSpeakEvent('\(id)','\(event)',\(charIndex))",
                    completionHandler: nil)
            }
        }

        private func nativeSpeak(body: [String: Any]) {
            let id = body["id"] as? String ?? "s0"
            let text = (body["text"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { speakEvent(id, "error"); return }
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try? AVAudioSession.sharedInstance().setActive(true)
            let utterance = AVSpeechUtterance(string: text)
            let lang = body["lang"] as? String ?? "ar-EG"
            let wantedName = body["voiceName"] as? String ?? ""
            let wantedGender = body["gender"] as? String ?? ""
            let voices = AVSpeechSynthesisVoice.speechVoices()
            func voiceScore(_ v: AVSpeechSynthesisVoice) -> Int {
                var score = 0
                if v.language == "ar-EG" { score += 60 }
                else if v.language == "ar-SA" { score += 40 }
                else if v.language.hasPrefix("ar") { score += 25 }
                else { return -1 }
                switch v.quality {
                case .premium: score += 50
                case .enhanced: score += 35
                default: break
                }
                if wantedGender == "female" && v.gender == .female { score += 45 }
                if wantedGender == "male" && v.gender == .male { score += 45 }
                return score
            }
            utterance.voice =
                voices.first { $0.name == wantedName && !wantedName.isEmpty }
                ?? voices.filter { voiceScore($0) >= 0 }
                    .max { voiceScore($0) < voiceScore($1) }
                ?? AVSpeechSynthesisVoice(language: lang)
                ?? AVSpeechSynthesisVoice(language: "ar")
            let jsRate = (body["rate"] as? NSNumber)?.floatValue ?? 0.92
            utterance.rate = min(0.62, max(0.32, AVSpeechUtteranceDefaultSpeechRate * jsRate))
            let jsPitch = (body["pitch"] as? NSNumber)?.floatValue ?? 0.95
            utterance.pitchMultiplier = min(1.3, max(0.6, jsPitch))
            utterance.volume = 1
            utteranceIds[ObjectIdentifier(utterance)] = id
            synthesizer.speak(utterance)
        }

        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                               didStart utterance: AVSpeechUtterance) {
            if let id = utteranceIds[ObjectIdentifier(utterance)] { speakEvent(id, "start") }
        }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                               didFinish utterance: AVSpeechUtterance) {
            if let id = utteranceIds.removeValue(forKey: ObjectIdentifier(utterance)) {
                speakEvent(id, "end")
            }
        }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                               didCancel utterance: AVSpeechUtterance) {
            if let id = utteranceIds.removeValue(forKey: ObjectIdentifier(utterance)) {
                speakEvent(id, "cancel")
            }
        }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                               willSpeakRangeOfSpeechString characterRange: NSRange,
                               utterance: AVSpeechUtterance) {
            if let id = utteranceIds[ObjectIdentifier(utterance)] {
                speakEvent(id, "boundary", characterRange.location)
            }
        }

        // نظام الحفظ في الجهاز: نسخة احتياطية من كل بيانات الموقع في
        // ملف داخل التطبيق، تُستعاد تلقائيًا لو مساحة المتصفح اتمسحت.
        static var backupURL: URL {
            FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("idara-device-backup.json")
        }

        static func restoreScript() -> String? {
            guard let data = try? Data(contentsOf: backupURL), !data.isEmpty else { return nil }
            let b64 = data.base64EncodedString()
            return """
            (function(){
              try {
                var json = decodeURIComponent(escape(atob('\(b64)')));
                var obj = JSON.parse(json);
                Object.keys(obj).forEach(function(k){
                  if (k === 'idara-cloud-server') return;
                  if (k.indexOf('idara') !== 0 && k !== 'hakawi-launch-v1') return;
                  if (typeof obj[k] !== 'string') return;
                  if (localStorage.getItem(k) === null) localStorage.setItem(k, obj[k]);
                });
              } catch(_){}
            })();
            """
        }

        static let bridgeScript = """
        (function(){
          if (window.__idaraBridge) return; window.__idaraBridge = true;
          var lastHaptic = 0;
          window.__idaraDlWait = {};
          window.__idaraDownloadResult = function(id, ok, name){
            var w = window.__idaraDlWait[id]; if (!w) return;
            delete window.__idaraDlWait[id]; clearTimeout(w.t);
            if (ok) w.res(name || true); else w.rej(new Error('native-save-failed'));
          };
          window.__idaraSaveBlob = function(blob, name){
            return blob.arrayBuffer().then(function(buf){
              var bytes = new Uint8Array(buf);
              var id = 'dl' + Date.now() + Math.floor(Math.random()*1e6);
              var CH = 262144;
              return new Promise(function(res, rej){
                var t = setTimeout(function(){ delete window.__idaraDlWait[id]; rej(new Error('native-save-timeout')); }, 120000);
                window.__idaraDlWait[id] = {res:res, rej:rej, t:t};
                window.webkit.messageHandlers.idara.postMessage({
                  type:'downloadStart', id:id, name:name,
                  mime: blob.type || 'application/octet-stream', total: bytes.length
                });
                for (var off = 0; off < bytes.length; off += CH) {
                  var part = bytes.subarray(off, Math.min(off + CH, bytes.length));
                  var bin = '', S = 0x8000;
                  for (var i = 0; i < part.length; i += S) {
                    bin += String.fromCharCode.apply(null, part.subarray(i, i + S));
                  }
                  window.webkit.messageHandlers.idara.postMessage({
                    type:'downloadChunk', id:id, data: btoa(bin)
                  });
                }
                window.webkit.messageHandlers.idara.postMessage({type:'downloadEnd', id:id});
              });
            });
          };
          document.addEventListener('click', function(e){
            var btn = e.target.closest('button, a, [role="button"]');
            if (btn) {
              var now = Date.now();
              if (now - lastHaptic > 70) {
                lastHaptic = now;
                try { if (localStorage.getItem('idara-haptics') !== 'off') window.webkit.messageHandlers.idara.postMessage({type:'haptic'}); } catch(_){}
              }
            }
            var a = e.target.closest('a[download]');
            if (!a) return;
            var href = a.getAttribute('href') || '';
            if (href.indexOf('blob:') !== 0 && href.indexOf('data:') !== 0) return;
            e.preventDefault(); e.stopPropagation();
            var name = a.getAttribute('download') || 'idara-file';
            (window.fetch ? fetch(href).then(function(r){ return r.blob(); })
              : Promise.reject(new Error('no fetch')))
            .catch(function(){
              return new Promise(function(resolve, reject){
                var xhr = new XMLHttpRequest();
                xhr.open('GET', href); xhr.responseType = 'blob';
                xhr.onload = function(){ resolve(xhr.response); };
                xhr.onerror = reject; xhr.send();
              });
            }).then(function(blob){
              return window.__idaraSaveBlob(blob, name);
            }).catch(function(){
              if (window.toast) toast('فشل حفظ الملف في الجهاز — جرّب تاني', 'triangle-alert');
            });
          }, true);
          function dumpStorage(){
            if (window.__idaraSuppressSave) return;
            try {
              if (localStorage.length === 0) return;
              var out = {};
              for (var i = 0; i < localStorage.length; i++) {
                var k = localStorage.key(i);
                if (k === 'idara-cloud-server') continue;
                if (k.indexOf('idara') !== 0 && k !== 'hakawi-launch-v1') continue;
                out[k] = localStorage.getItem(k);
              }
              window.webkit.messageHandlers.idara.postMessage({type:'save', data: JSON.stringify(out)});
            } catch(_){}
          }
          var saveTimer = null;
          function scheduleSave(){ clearTimeout(saveTimer); saveTimer = setTimeout(dumpStorage, 400); }
          ['setItem','removeItem','clear'].forEach(function(m){
            var orig = Storage.prototype[m];
            Storage.prototype[m] = function(){ var r = orig.apply(this, arguments); scheduleSave(); return r; };
          });
          window.addEventListener('pagehide', dumpStorage);
          document.addEventListener('visibilitychange', function(){ if (document.hidden) dumpStorage(); });
          setTimeout(dumpStorage, 1500);
          var credit = document.createElement('div');
          credit.textContent = 'الحقوق محفوظة للمبرمج علاء عبد السلام';
          credit.style.cssText = 'text-align:center;padding:18px 16px 110px;font-size:12.5px;opacity:.55';
          document.body.appendChild(credit);
        })();
        """

        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any],
                  let type = body["type"] as? String else { return }
            if type == "save", let json = body["data"] as? String {
                try? json.write(to: Coordinator.backupURL, atomically: true, encoding: .utf8)
                return
            }
            if type == "scheduleAuto" {
                let enabled = body["enabled"] as? Bool ?? false
                let times = body["times"] as? [String] ?? []
                scheduleAutoNotifications(enabled: enabled, times: times)
                return
            }
            if type == "listVideos" { sendVideoList(); return }
            if type == "clearBackup" {
                try? FileManager.default.removeItem(at: Coordinator.backupURL)
                return
            }
            if type == "clearVideos" {
                let fm = FileManager.default
                if let files = try? fm.contentsOfDirectory(
                    at: Coordinator.videosURL, includingPropertiesForKeys: nil) {
                    files.forEach { try? fm.removeItem(at: $0) }
                }
                sendVideoList()
                return
            }
            if type == "downloadStart",
               let id = body["id"] as? String,
               let name = body["name"] as? String {
                let total = (body["total"] as? NSNumber)?.intValue ?? -1
                let tmp = FileManager.default.temporaryDirectory
                    .appendingPathComponent("idara-dl-\(id)")
                try? FileManager.default.removeItem(at: tmp)
                guard total >= 0,
                      FileManager.default.createFile(atPath: tmp.path, contents: nil),
                      let handle = try? FileHandle(forWritingTo: tmp) else {
                    downloadResult(id: id, ok: false, name: nil); return
                }
                chunkedDownloads[id] = (name, body["mime"] as? String ?? "", tmp, handle, total, 0)
                return
            }
            if type == "downloadChunk",
               let id = body["id"] as? String,
               let data64 = body["data"] as? String,
               let data = Data(base64Encoded: data64),
               var entry = chunkedDownloads[id] {
                do {
                    try entry.handle.write(contentsOf: data)
                    entry.received += data.count
                    chunkedDownloads[id] = entry
                } catch {
                    chunkedDownloads[id] = nil
                    try? entry.handle.close()
                    try? FileManager.default.removeItem(at: entry.url)
                    downloadResult(id: id, ok: false, name: nil)
                }
                return
            }
            if type == "downloadEnd", let id = body["id"] as? String {
                guard let entry = chunkedDownloads.removeValue(forKey: id) else {
                    downloadResult(id: id, ok: false, name: nil); return
                }
                try? entry.handle.close()
                guard entry.received == entry.total else {
                    try? FileManager.default.removeItem(at: entry.url)
                    downloadResult(id: id, ok: false, name: nil); return
                }
                let saved = finishDownload(tempURL: entry.url, name: entry.name)
                downloadResult(id: id, ok: saved != nil, name: saved)
                return
            }
            if type == "playVideo", let name = body["name"] as? String {
                playVideo(named: name); return
            }
            if type == "shareVideo", let name = body["name"] as? String {
                let url = Coordinator.videosURL.appendingPathComponent(safeFileName(name))
                if FileManager.default.fileExists(atPath: url.path) { presentShare(for: url) }
                else { sendVideoList() }
                return
            }
            if type == "deleteVideo", let name = body["name"] as? String {
                try? FileManager.default.removeItem(
                    at: Coordinator.videosURL.appendingPathComponent(safeFileName(name)))
                sendVideoList(); return
            }
            if type == "listVoices" {
                let items: [[String: String]] = AVSpeechSynthesisVoice.speechVoices()
                    .filter { $0.language.hasPrefix("ar") }
                    .map { v in
                        ["name": v.name, "lang": v.language,
                         "quality": v.quality == .premium ? "premium"
                             : v.quality == .enhanced ? "enhanced" : "default",
                         "gender": v.gender == .female ? "female"
                             : v.gender == .male ? "male" : ""]
                    }
                if let data = try? JSONSerialization.data(withJSONObject: items),
                   let json = String(data: data, encoding: .utf8) {
                    DispatchQueue.main.async {
                        self.webView?.evaluateJavaScript(
                            "window.__idaraVoices && window.__idaraVoices(\(json))",
                            completionHandler: nil)
                    }
                }
                return
            }
            if type == "speak" { nativeSpeak(body: body); return }
            if type == "stopSpeak" {
                synthesizer.stopSpeaking(at: .immediate)
                return
            }
            if type == "haptic" {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                return
            }
            if type == "download",
               let name = body["name"] as? String,
               let data64 = body["data"] as? String,
               let data = Data(base64Encoded: data64) {
                let ext = (name as NSString).pathExtension.lowercased()
                if ["mp4", "mov", "m4v", "webm"].contains(ext) {
                    let url = uniqueURL(in: Coordinator.videosURL, for: name)
                    try? data.write(to: url, options: .atomic)
                    sendVideoList()
                } else {
                    let url = uniqueDocumentsURL(for: name)
                    try? data.write(to: url, options: .atomic)
                    presentShare(for: url)
                }
            }
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.shouldPerformDownload {
                decisionHandler(.download)
                return
            }
            if let url = navigationAction.request.url,
               let scheme = url.scheme?.lowercased(),
               (scheme == "http" || scheme == "https"),
               navigationAction.targetFrame?.isMainFrame == true {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView,
                     navigationAction: WKNavigationAction,
                     didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView,
                     navigationResponse: WKNavigationResponse,
                     didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                    UIApplication.shared.open(url)
                } else {
                    webView.load(navigationAction.request)
                }
            }
            return nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.loading = false
                self.parent.failed = false
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            reportFailure(error)
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            reportFailure(error)
        }

        private func reportFailure(_ error: Error) {
            let ns = error as NSError
            if ns.code == NSURLErrorCancelled { return }
            DispatchQueue.main.async {
                self.parent.loading = false
                self.parent.failed = true
            }
        }

        func download(_ download: WKDownload,
                      decideDestinationUsing response: URLResponse,
                      suggestedFilename: String,
                      completionHandler: @escaping (URL?) -> Void) {
            let url = uniqueDocumentsURL(for: suggestedFilename)
            downloadDestination = url
            completionHandler(url)
        }

        func downloadDidFinish(_ download: WKDownload) {
            if let url = downloadDestination { presentShare(for: url) }
            downloadDestination = nil
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            downloadDestination = nil
            DispatchQueue.main.async {
                self.webView?.evaluateJavaScript(
                    "window.toast && toast('فشل التنزيل — جرّب تاني', 'triangle-alert')",
                    completionHandler: nil)
            }
        }

        // قسم «فيديوهاتي المنشأة»: الفيديوهات المولّدة محفوظة في الجهاز
        // وتشتغل داخل التطبيق بمشغّل iOS الأصلي.
        static var videosURL: URL {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let dir = docs.appendingPathComponent("IdaraVideos", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }

        // تنبيهات النظام التلقائي: ٥ تنبيهات يومية بمواعيد النشر
        private func scheduleAutoNotifications(enabled: Bool, times: [String]) {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(
                withIdentifiers: (0..<5).map { "idara-auto-\($0)" })
            guard enabled else { return }
            center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                DispatchQueue.main.async {
                    self.webView?.evaluateJavaScript(
                        "window.__idaraNotifyResult && window.__idaraNotifyResult(\(granted))",
                        completionHandler: nil)
                }
                guard granted else { return }
                let labels = ["رعب ١", "زمن جميل ١", "رعب ٢", "زمن جميل ٢", "رعب ٣"]
                for (index, time) in times.prefix(5).enumerated() {
                    let parts = time.split(separator: ":").compactMap { Int($0) }
                    guard parts.count == 2, (0...23).contains(parts[0]),
                          (0...59).contains(parts[1]) else { continue }
                    let content = UNMutableNotificationContent()
                    content.title = "إدارة المحتوى — فيديو \(index + 1) من ٥"
                    content.body = "معاد \(labels[index]): افتح النظام التلقائي وولّد وانشر"
                    content.sound = .default
                    var date = DateComponents()
                    date.hour = parts[0]
                    date.minute = parts[1]
                    let trigger = UNCalendarNotificationTrigger(
                        dateMatching: date, repeats: true)
                    center.add(UNNotificationRequest(
                        identifier: "idara-auto-\(index)",
                        content: content, trigger: trigger))
                }
            }
        }

        func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification,
                                    withCompletionHandler completionHandler:
                                        @escaping (UNNotificationPresentationOptions) -> Void) {
            completionHandler([.banner, .sound, .badge])
        }

        private func sendVideoList() {
            let fm = FileManager.default
            let files = (try? fm.contentsOfDirectory(
                at: Coordinator.videosURL,
                includingPropertiesForKeys: [.fileSizeKey, .creationDateKey])) ?? []
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.locale = Locale(identifier: "ar_EG")
            let items: [[String: String]] = files
                .sorted {
                    let d0 = (try? $0.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
                    let d1 = (try? $1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
                    return d0 > d1
                }
                .map { url in
                    let values = try? url.resourceValues(forKeys: [.fileSizeKey, .creationDateKey])
                    let size = ByteCountFormatter.string(
                        fromByteCount: Int64(values?.fileSize ?? 0), countStyle: .file)
                    let date = values?.creationDate.map { formatter.string(from: $0) } ?? ""
                    return ["name": url.lastPathComponent, "size": size, "date": date]
                }
            guard let data = try? JSONSerialization.data(withJSONObject: items),
                  let json = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async {
                self.webView?.evaluateJavaScript(
                    "window.__idaraVideos && window.__idaraVideos(\(json))",
                    completionHandler: nil)
            }
        }

        private func safeFileName(_ name: String) -> String {
            let base = (name as NSString).lastPathComponent
            return base.isEmpty ? "idara-file" : base
        }

        private func downloadResult(id: String, ok: Bool, name: String?) {
            let jsName = name.map { "'\($0.replacingOccurrences(of: "'", with: ""))'" } ?? "null"
            DispatchQueue.main.async {
                self.webView?.evaluateJavaScript(
                    "window.__idaraDownloadResult && window.__idaraDownloadResult('\(id)', \(ok), \(jsName))",
                    completionHandler: nil)
            }
        }

        @discardableResult
        private func finishDownload(tempURL: URL, name: String) -> String? {
            let safe = safeFileName(name)
            let ext = (safe as NSString).pathExtension.lowercased()
            let isVideo = ["mp4", "mov", "m4v", "webm"].contains(ext)
            let url = isVideo ? uniqueURL(in: Coordinator.videosURL, for: safe)
                              : uniqueDocumentsURL(for: safe)
            do { try FileManager.default.moveItem(at: tempURL, to: url) }
            catch {
                do { try FileManager.default.copyItem(at: tempURL, to: url)
                     try? FileManager.default.removeItem(at: tempURL) }
                catch { return nil }
            }
            guard FileManager.default.fileExists(atPath: url.path) else { return nil }
            if isVideo { sendVideoList() } else { presentShare(for: url) }
            return url.lastPathComponent
        }

        private func playVideo(named name: String) {
            let url = Coordinator.videosURL.appendingPathComponent(safeFileName(name))
            guard FileManager.default.fileExists(atPath: url.path) else { sendVideoList(); return }
            if url.pathExtension.lowercased() == "webm" {
                presentShare(for: url)
                return
            }
            DispatchQueue.main.async {
                guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                      let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
                else { return }
                var top = root
                while let presented = top.presentedViewController { top = presented }
                try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                try? AVAudioSession.sharedInstance().setActive(true)
                let player = AVPlayer(url: url)
                let controller = AVPlayerViewController()
                controller.player = player
                controller.allowsPictureInPicturePlayback = true
                top.present(controller, animated: true) { player.play() }
            }
        }

        private func uniqueURL(in folder: URL, for name: String) -> URL {
            let safe = name.isEmpty ? "idara-video.mp4" : safeFileName(name)
            var url = folder.appendingPathComponent(safe)
            if FileManager.default.fileExists(atPath: url.path) {
                let ext = url.pathExtension
                let base = url.deletingPathExtension().lastPathComponent
                var i = 2
                repeat {
                    let candidate = ext.isEmpty ? "\(base)-\(i)" : "\(base)-\(i).\(ext)"
                    url = folder.appendingPathComponent(candidate)
                    i += 1
                } while FileManager.default.fileExists(atPath: url.path)
            }
            return url
        }

        private func uniqueDocumentsURL(for name: String) -> URL {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let safe = name.isEmpty ? "idara-file" : safeFileName(name)
            var url = docs.appendingPathComponent(safe)
            if FileManager.default.fileExists(atPath: url.path) {
                let ext = url.pathExtension
                let base = url.deletingPathExtension().lastPathComponent
                var i = 2
                repeat {
                    let candidate = ext.isEmpty ? "\(base)-\(i)" : "\(base)-\(i).\(ext)"
                    url = docs.appendingPathComponent(candidate)
                    i += 1
                } while FileManager.default.fileExists(atPath: url.path)
            }
            return url
        }

        private func presentShare(for url: URL) {
            DispatchQueue.main.async {
                guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                      let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
                else { return }
                var top = root
                while let presented = top.presentedViewController { top = presented }
                let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                if let pop = share.popoverPresentationController {
                    pop.sourceView = top.view
                    pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY,
                                            width: 0, height: 0)
                }
                top.present(share, animated: true)
            }
        }
    }
}
