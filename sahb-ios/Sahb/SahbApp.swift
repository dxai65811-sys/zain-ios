import SwiftUI
import AVKit
import WebKit
import PDFKit
import UniformTypeIdentifiers

@main
struct SahbApp: App {
    @StateObject private var store = DownloadStore()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

enum DLState: String, Codable { case queued, downloading, paused, completed, failed }

struct DLItem: Identifiable, Codable {
    var id = UUID()
    var urlString: String
    var fileName: String
    var state: DLState = .queued
    var progress: Double = 0
    var totalBytes: Int64 = 0
    var receivedBytes: Int64 = 0
    var createdAt = Date()
    var favorite = false
    var folder = "الكل"
    var errorText: String? = nil
    var resumeData: Data? = nil
    var url: URL? { URL(string: urlString) }
    var ext: String { (fileName as NSString).pathExtension.lowercased() }
    var kind: String {
        if ["mp4","mov","m4v","mkv","webm"].contains(ext) { return "فيديو" }
        if ["mp3","m4a","wav","aac","flac","ogg"].contains(ext) { return "صوت" }
        if ["jpg","jpeg","png","gif","webp","heic"].contains(ext) { return "صور" }
        if ext == "pdf" { return "مستندات" }
        return "ملفات"
    }
    var icon: String {
        switch kind {
        case "فيديو": return "play.rectangle.fill"
        case "صوت": return "music.note"
        case "صور": return "photo.fill"
        case "مستندات": return "doc.richtext.fill"
        default: return "doc.fill"
        }
    }
}

final class DownloadStore: NSObject, ObservableObject, URLSessionDownloadDelegate {
    @Published var items: [DLItem] = []
    @Published var speeds: [UUID: Double] = [:] // bytes per second, measured
    private var lastSample: [UUID: (bytes: Int64, time: Date)] = [:]
    private var tasks: [UUID: URLSessionDownloadTask] = [:]
    private var taskItem: [Int: UUID] = [:]
    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.default
        c.allowsCellularAccess = true
        return URLSession(configuration: c, delegate: self, delegateQueue: nil)
    }()
    var downloadsDir: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Downloads")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    private var storeFile: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("sahb-items.json")
    }
    override init() {
        super.init()
        if let data = try? Data(contentsOf: storeFile),
           let decoded = try? JSONDecoder().decode([DLItem].self, from: data) {
            items = decoded.map { var i = $0; if i.state == .downloading { i.state = .paused }; return i }
        }
        importShared()
    }
    func save() {
        if let data = try? JSONEncoder().encode(items) { try? data.write(to: storeFile) }
    }
    func importShared() {
        guard let defaults = UserDefaults(suiteName: "group.com.dx.sahb") else { return }
        let shared = defaults.stringArray(forKey: "sharedURLs") ?? []
        if !shared.isEmpty {
            defaults.set([], forKey: "sharedURLs")
            for s in shared { add(urlString: s, autostart: false) }
        }
    }
    func fileURL(_ item: DLItem) -> URL { downloadsDir.appendingPathComponent(item.fileName) }
    func exists(_ item: DLItem) -> Bool { FileManager.default.fileExists(atPath: fileURL(item).path) }

    @discardableResult
    func add(urlString: String, autostart: Bool = true) -> Bool {
        var s = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !s.contains("://") { s = "https://" + s }
        guard let url = URL(string: s), let scheme = url.scheme, ["http","https"].contains(scheme) else { return false }
        var name = url.lastPathComponent.removingPercentEncoding ?? url.lastPathComponent
        if name.isEmpty || !name.contains(".") { name = "file-\(Int(Date().timeIntervalSince1970)).bin" }
        name = name.components(separatedBy: CharacterSet(charactersIn: "/\\:")).joined(separator: "-")
        var unique = name; var n = 1
        while items.contains(where: { $0.fileName == unique }) || FileManager.default.fileExists(atPath: downloadsDir.appendingPathComponent(unique).path) {
            let base = (name as NSString).deletingPathExtension
            let e = (name as NSString).pathExtension
            unique = e.isEmpty ? "\(base)-\(n)" : "\(base)-\(n).\(e)"; n += 1
        }
        let item = DLItem(urlString: s, fileName: unique)
        items.insert(item, at: 0); save()
        if autostart { start(item.id) }
        return true
    }
    func start(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }), let url = items[idx].url else { return }
        let task: URLSessionDownloadTask
        if let data = items[idx].resumeData {
            task = session.downloadTask(withResumeData: data)
        } else {
            task = session.downloadTask(with: url)
        }
        tasks[id] = task; taskItem[task.taskIdentifier] = id
        items[idx].state = .downloading; items[idx].errorText = nil; save()
        task.resume()
    }
    func pause(_ id: UUID) {
        guard let task = tasks[id] else { return }
        task.cancel(byProducingResumeData: { [weak self] data in
            DispatchQueue.main.async {
                guard let self = self, let idx = self.items.firstIndex(where: { $0.id == id }) else { return }
                self.items[idx].resumeData = data
                self.items[idx].state = .paused
                self.tasks[id] = nil; self.speeds[id] = nil; self.lastSample[id] = nil; self.save()
            }
        })
    }
    func cancel(_ id: UUID) {
        tasks[id]?.cancel(); tasks[id] = nil
        if let idx = items.firstIndex(where: { $0.id == id }) {
            items[idx].state = .paused; items[idx].resumeData = nil; items[idx].progress = 0; save()
        }
    }
    func remove(_ item: DLItem) {
        tasks[item.id]?.cancel(); tasks[item.id] = nil
        try? FileManager.default.removeItem(at: fileURL(item))
        items.removeAll { $0.id == item.id }; save()
    }
    func toggleFavorite(_ item: DLItem) {
        if let idx = items.firstIndex(where: { $0.id == item.id }) { items[idx].favorite.toggle(); save() }
    }
    func setFolder(_ item: DLItem, _ folder: String) {
        if let idx = items.firstIndex(where: { $0.id == item.id }) { items[idx].folder = folder; save() }
    }
    // Delegate
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let id = taskItem[downloadTask.taskIdentifier] else { return }
        DispatchQueue.main.async {
            guard let idx = self.items.firstIndex(where: { $0.id == id }) else { return }
            self.items[idx].receivedBytes = totalBytesWritten
            self.items[idx].totalBytes = totalBytesExpectedToWrite
            if totalBytesExpectedToWrite > 0 {
                self.items[idx].progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
            }
            let now = Date()
            if let last = self.lastSample[id] {
                let dt = now.timeIntervalSince(last.time)
                if dt >= 0.5 {
                    let delta = Double(totalBytesWritten - last.bytes)
                    if delta >= 0 { self.speeds[id] = delta / dt }
                    self.lastSample[id] = (totalBytesWritten, now)
                }
            } else {
                self.lastSample[id] = (totalBytesWritten, now)
            }
        }
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let id = taskItem[downloadTask.taskIdentifier],
              let item = items.first(where: { $0.id == id }) else { return }
        let dest = fileURL(item)
        try? FileManager.default.removeItem(at: dest)
        do {
            try FileManager.default.moveItem(at: location, to: dest)
            let size = (try? FileManager.default.attributesOfItem(atPath: dest.path)[.size] as? Int64) ?? nil
            DispatchQueue.main.async {
                guard let idx = self.items.firstIndex(where: { $0.id == id }) else { return }
                self.items[idx].state = .completed
                self.items[idx].progress = 1
                if let size = size { self.items[idx].totalBytes = size; self.items[idx].receivedBytes = size }
                self.items[idx].resumeData = nil
                self.tasks[id] = nil; self.speeds[id] = nil; self.lastSample[id] = nil; self.save()
            }
        } catch {
            DispatchQueue.main.async {
                guard let idx = self.items.firstIndex(where: { $0.id == id }) else { return }
                self.items[idx].state = .failed; self.items[idx].errorText = error.localizedDescription; self.save()
            }
        }
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error = error, let id = taskItem[task.taskIdentifier] else { return }
        let ns = error as NSError
        if ns.code == NSURLErrorCancelled { return }
        DispatchQueue.main.async {
            guard let idx = self.items.firstIndex(where: { $0.id == id }), self.items[idx].state == .downloading else { return }
            self.items[idx].state = .failed
            self.items[idx].errorText = error.localizedDescription
            self.tasks[id] = nil; self.speeds[id] = nil; self.lastSample[id] = nil; self.save()
        }
    }
}

func fmtSpeed(_ bps: Double) -> String {
    if bps <= 0 { return "—" }
    return ByteCountFormatter.string(fromByteCount: Int64(bps), countStyle: .file) + "/ث"
}
func fmtETA(_ seconds: Double) -> String {
    if !seconds.isFinite || seconds <= 0 { return "—" }
    let s = Int(seconds.rounded())
    if s < 60 { return "\(s) ثانية" }
    if s < 3600 { return "\(s/60) دقيقة و\(s%60) ثانية" }
    return "\(s/3600) ساعة و\((s%3600)/60) دقيقة"
}
func fmtBytes(_ b: Int64) -> String {
    if b <= 0 { return "—" }
    return ByteCountFormatter.string(fromByteCount: b, countStyle: .file)
}
let dateFmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "dd/MM/yyyy"; return f }()

enum SahbTheme {
    static func gold(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red:0.85,green:0.68,blue:0.25) : Color(red:0.62,green:0.45,blue:0.08)
    }
    static func goldFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red:0.85,green:0.68,blue:0.25) : Color(red:0.78,green:0.60,blue:0.16)
    }
}
struct GlassCard: ViewModifier {
    @Environment(\.colorScheme) var scheme
    func body(content: Content) -> some View {
        content
            .background(scheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 22))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(SahbTheme.gold(scheme).opacity(scheme == .dark ? 0.35 : 0.28), lineWidth: 1))
    }
}
extension View { func glassCard() -> some View { modifier(GlassCard()) } }

struct Bg: View {
    @Environment(\.colorScheme) var scheme
    var body: some View {
        Group {
            if scheme == .dark {
                LinearGradient(colors: [Color(red:0.08,green:0.06,blue:0.02), Color.black, Color(red:0.10,green:0.08,blue:0.03)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            } else {
                LinearGradient(colors: [Color.white, Color(red:0.99,green:0.97,blue:0.92), Color.white],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }.ignoresSafeArea()
    }
}

struct ContentView: View {
    @EnvironmentObject var store: DownloadStore
    @Environment(\.colorScheme) var scheme
    var body: some View {
        TabView {
            ActiveView().tabItem { Label("نشطة", systemImage: "arrow.down.circle.fill") }
            LibraryView().tabItem { Label("ملفاتي", systemImage: "folder.fill") }
            BrowserView().tabItem { Label("المتصفح", systemImage: "safari.fill") }
            SettingsView().tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .tint(SahbTheme.gold(scheme))
        .onAppear { store.importShared() }
    }
}

struct ItemRow: View {
    @EnvironmentObject var store: DownloadStore
    @Environment(\.colorScheme) var scheme
    let item: DLItem
    @State private var showPlayer = false
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(SahbTheme.gold(scheme).opacity(scheme == .dark ? 0.28 : 0.16)).frame(width: 62, height: 62)
                Image(systemName: item.icon).font(.title2).foregroundColor(SahbTheme.gold(scheme))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(item.fileName).font(.headline).lineLimit(1)
                Text("\(dateFmt.string(from: item.createdAt)) • \(fmtBytes(item.totalBytes)) • \(item.ext.uppercased()) • \(item.kind)")
                    .font(.caption).foregroundColor(.secondary).lineLimit(1)
                if item.state == .downloading || item.state == .paused {
                    ProgressView(value: item.progress).tint(SahbTheme.gold(scheme))
                    Text("\(Int(item.progress * 100))٪ • \(fmtBytes(item.receivedBytes)) من \(fmtBytes(item.totalBytes))")
                        .font(.caption2).foregroundColor(.secondary)
                    if item.state == .downloading {
                        let sp = store.speeds[item.id] ?? 0
                        let remain = item.totalBytes > item.receivedBytes ? Double(item.totalBytes - item.receivedBytes) : 0
                        Text("السرعة \(fmtSpeed(sp)) • المتبقي \(sp > 0 ? fmtETA(remain / sp) : "—")")
                            .font(.caption2).foregroundColor(SahbTheme.gold(scheme))
                    }
                }
                if item.state == .failed {
                    Text(item.errorText ?? "فشل التحميل").font(.caption).foregroundColor(.red).lineLimit(2)
                }
                if item.state == .completed {
                    Text("اكتمل").font(.caption).foregroundColor(.green)
                }
            }
            Spacer()
            Menu {
                if item.state == .completed {
                    Button { showPlayer = true } label: { Label("فتح / تشغيل", systemImage: "play.fill") }
                    ShareLink(item: store.fileURL(item)) { Label("مشاركة", systemImage: "square.and.arrow.up") }
                }
                if item.state == .downloading {
                    Button { store.pause(item.id) } label: { Label("إيقاف مؤقت", systemImage: "pause.fill") }
                    Button(role: .destructive) { store.cancel(item.id) } label: { Label("إلغاء", systemImage: "xmark") }
                }
                if item.state == .paused || item.state == .failed || item.state == .queued {
                    Button { store.start(item.id) } label: { Label("استئناف / إعادة", systemImage: "arrow.clockwise") }
                }
                Button { store.toggleFavorite(item) } label: {
                    Label(item.favorite ? "إزالة من المفضلة" : "إضافة للمفضلة", systemImage: item.favorite ? "heart.slash" : "heart")
                }
                Menu("نقل إلى مجلد") {
                    ForEach(["الكل","فيديو","صوت","صور","مستندات","ملفات"], id: \.self) { f in
                        Button(f) { store.setFolder(item, f) }
                    }
                }
                Button(role: .destructive) { store.remove(item) } label: { Label("حذف", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis").foregroundColor(.secondary).padding(8)
            }
        }
        .padding(14).glassCard()
        .contentShape(Rectangle())
        .onTapGesture { if item.state == .completed { showPlayer = true } }
        .sheet(isPresented: $showPlayer) { PlayerView(item: item) }
    }
}

struct WaveCircle: View {
    let pct: Double
    let speed: Double
    @Environment(\.colorScheme) var scheme
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/30.0, paused: speed <= 0)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 2.2
            ZStack {
                Circle().stroke(SahbTheme.gold(scheme).opacity(0.35), lineWidth: 2)
                Canvas { ctx, size in
                    let level = size.height * (1 - min(max(pct, 0), 1))
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: size.height))
                    var x: CGFloat = 0
                    while x <= size.width {
                        let y = level + CGFloat(sin(Double(x) / 18.0 + phase)) * 6
                        path.addLine(to: CGPoint(x: x, y: y))
                        x += 4
                    }
                    path.addLine(to: CGPoint(x: size.width, y: size.height))
                    path.closeSubpath()
                    ctx.fill(path, with: .color(SahbTheme.goldFill(scheme).opacity(0.75)))
                }
                .clipShape(Circle())
                VStack(spacing: 2) {
                    Text("\(Int(pct * 100))٪").font(.system(size: 30, weight: .bold, design: .rounded))
                    Text(fmtSpeed(speed)).font(.caption.bold()).foregroundColor(SahbTheme.gold(scheme))
                }
            }
        }
        .frame(width: 168, height: 168)
    }
}

struct DownloadCounterCard: View {
    @EnvironmentObject var store: DownloadStore
    @Environment(\.colorScheme) var scheme
    var active: [DLItem] { store.items.filter { $0.state == .downloading } }
    var totalSpeed: Double { active.reduce(0) { $0 + (store.speeds[$1.id] ?? 0) } }
    var received: Int64 { active.reduce(0) { $0 + $1.receivedBytes } }
    var total: Int64 { active.reduce(0) { $0 + max($1.totalBytes, 0) } }
    var pct: Double { total > 0 ? Double(received) / Double(total) : 0 }
    var eta: Double { totalSpeed > 0 && total > received ? Double(total - received) / totalSpeed : 0 }
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Label("عدّاد التحميل", systemImage: "gauge.with.dots.needle.67percent").bold()
                Spacer()
                Text(active.isEmpty ? "لا تحميل جارٍ" : "\(active.count) جارٍ").font(.caption).foregroundColor(.secondary)
            }
            WaveCircle(pct: pct, speed: totalSpeed)
            HStack {
                Text("\(fmtBytes(received)) من \(fmtBytes(total))")
                Spacer()
                Text("المتبقي: \(eta > 0 ? fmtETA(eta) : "—")")
            }.font(.caption).foregroundColor(.secondary)
        }.padding(18).glassCard()
    }
}

struct ActiveView: View {
    @EnvironmentObject var store: DownloadStore
    @Environment(\.colorScheme) var scheme
    @State private var link = ""
    @State private var filter = "الكل"
    @State private var search = ""
    @State private var badLink = false
    var filtered: [DLItem] {
        store.items.filter { item in
            let okFilter: Bool
            switch filter {
            case "جارية": okFilter = item.state == .downloading || item.state == .paused || item.state == .queued
            case "مكتملة": okFilter = item.state == .completed
            case "فاشلة": okFilter = item.state == .failed
            default: okFilter = true
            }
            return okFilter && (search.isEmpty || item.fileName.localizedCaseInsensitiveContains(search))
        }
    }
    var body: some View {
        NavigationStack {
            ZStack {
                Bg()
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("الصق رابط التحميل").font(.title3.bold())
                            Text("روابط مباشرة لملفات تملك حق تنزيلها.").font(.caption).foregroundColor(.secondary)
                            TextField("https://example.com/file.mp4", text: $link)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .keyboardType(.URL)
                                .padding(14).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                            HStack(spacing: 10) {
                                Button {
                                    if let s = UIPasteboard.general.string { link = s }
                                } label: { Label("لصق", systemImage: "doc.on.clipboard").frame(maxWidth: .infinity).padding(12) }
                                    .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                                Button {
                                    if store.add(urlString: link) { link = "" } else { badLink = true }
                                } label: { Label("تحميل الآن", systemImage: "arrow.down").bold().frame(maxWidth: .infinity).padding(12) }
                                    .background(SahbTheme.goldFill(scheme), in: RoundedRectangle(cornerRadius: 16)).foregroundColor(.black)
                            }
                        }
                        .padding(18).glassCard()

                        DownloadCounterCard()
                        Picker("", selection: $filter) {
                            ForEach(["الكل","جارية","مكتملة","فاشلة"], id: \.self) { Text($0).tag($0) }
                        }.pickerStyle(.segmented)

                        if filtered.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "arrow.down.circle").font(.largeTitle).foregroundColor(.secondary)
                                Text("لا توجد تحميلات بعد").foregroundColor(.secondary)
                            }.padding(.vertical, 40)
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(filtered) { ItemRow(item: $0) }
                            }
                        }
                    }
                    .padding(16).padding(.bottom, 30)
                }
            }
            .navigationTitle("سحب")
            .searchable(text: $search, prompt: "ابحث في ملفاتك")
            .alert("رابط غير صحيح", isPresented: $badLink) { Button("تمام", role: .cancel) {} }
        }
    }
}

struct LibraryView: View {
    @EnvironmentObject var store: DownloadStore
    @Environment(\.colorScheme) var scheme
    @State private var folder = "الكل"
    @State private var search = ""
    let folders = ["الكل","المفضلة","فيديو","صوت","صور","مستندات","ملفات"]
    var filtered: [DLItem] {
        store.items.filter { $0.state == .completed }.filter { item in
            let ok: Bool
            switch folder {
            case "الكل": ok = true
            case "المفضلة": ok = item.favorite
            default: ok = item.kind == folder || item.folder == folder
            }
            return ok && (search.isEmpty || item.fileName.localizedCaseInsensitiveContains(search))
        }
    }
    func count(_ f: String) -> Int {
        let done = store.items.filter { $0.state == .completed }
        switch f {
        case "الكل": return done.count
        case "المفضلة": return done.filter { $0.favorite }.count
        default: return done.filter { $0.kind == f || $0.folder == f }.count
        }
    }
    var body: some View {
        NavigationStack {
            ZStack {
                Bg()
                ScrollView {
                    VStack(spacing: 16) {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(folders, id: \.self) { f in
                                Button { folder = f } label: {
                                    VStack(spacing: 8) {
                                        Image(systemName: f == "المفضلة" ? "heart.fill" : "folder.fill")
                                            .font(.title2).foregroundColor(folder == f ? SahbTheme.gold(scheme) : .secondary)
                                        Text(f).bold().foregroundColor(.primary)
                                        Text("\(count(f)) ملف").font(.caption).foregroundColor(.secondary)
                                    }.frame(maxWidth: .infinity).padding(18)
                                }.glassCard()
                            }
                        }
                        if filtered.isEmpty {
                            Text("لا ملفات هنا بعد").foregroundColor(.secondary).padding(.vertical, 30)
                        } else {
                            LazyVStack(spacing: 12) { ForEach(filtered) { ItemRow(item: $0) } }
                        }
                    }.padding(16).padding(.bottom, 30)
                }
            }
            .navigationTitle("ملفاتي")
            .searchable(text: $search, prompt: "ابحث في ملفاتك")
        }
    }
}

struct PlayerView: View {
    @EnvironmentObject var store: DownloadStore
    let item: DLItem
    @State private var player: AVPlayer? = nil
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if item.kind == "فيديو" || item.kind == "صوت" {
                    if let player = player {
                        VStack {
                            VideoPlayer(player: player).frame(maxHeight: item.kind == "صوت" ? 220 : .infinity)
                            if item.kind == "صوت" {
                                Text(item.fileName).foregroundColor(.white).padding()
                                HStack(spacing: 30) {
                                    Button { player.seek(to: CMTime(seconds: max(0, player.currentTime().seconds - 10), preferredTimescale: 600)) } label: {
                                        Image(systemName: "gobackward.10").font(.title)
                                    }
                                    Button { player.rate == 0 ? player.play() : player.pause() } label: {
                                        Image(systemName: "playpause.fill").font(.largeTitle)
                                    }
                                    Button { player.seek(to: CMTime(seconds: player.currentTime().seconds + 10, preferredTimescale: 600)) } label: {
                                        Image(systemName: "goforward.10").font(.title)
                                    }
                                }.foregroundColor(.white)
                            }
                        }
                    }
                } else if item.kind == "صور" {
                    if let img = UIImage(contentsOfFile: store.fileURL(item).path) {
                        Image(uiImage: img).resizable().scaledToFit()
                    } else { Text("تعذر عرض الصورة").foregroundColor(.white) }
                } else if item.ext == "pdf" {
                    PDFKitView(url: store.fileURL(item))
                } else {
                    VStack(spacing: 14) {
                        Image(systemName: item.icon).font(.largeTitle).foregroundColor(.white)
                        Text(item.fileName).foregroundColor(.white).multilineTextAlignment(.center)
                        ShareLink(item: store.fileURL(item)) { Label("مشاركة / فتح في تطبيق آخر", systemImage: "square.and.arrow.up") }
                            .buttonStyle(.borderedProminent)
                    }.padding()
                }
            }
            .navigationTitle(item.fileName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("إغلاق") { dismiss() } } }
            .onAppear {
                if item.kind == "فيديو" || item.kind == "صوت" {
                    let p = AVPlayer(url: store.fileURL(item)); player = p; p.play()
                }
            }
            .onDisappear { player?.pause() }
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView(); v.autoScales = true; v.document = PDFDocument(url: url); return v
    }
    func updateUIView(_ uiView: PDFView, context: Context) {}
}

// Browser
final class BrowserModel: ObservableObject {
    @Published var urlString = "https://www.google.com"
    @Published var mediaLinks: [String] = []
    let webView = WKWebView()
    func load() {
        var s = urlString.trimmingCharacters(in: .whitespaces)
        if !s.contains("://") { s = s.contains(".") && !s.contains(" ") ? "https://" + s : "https://www.google.com/search?q=" + (s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s) }
        if let u = URL(string: s) { webView.load(URLRequest(url: u)) }
    }
    func detect() {
        let js = """
        (function(){var out=[];var exts=['.mp4','.mov','.m4v','.mp3','.m4a','.wav','.jpg','.jpeg','.png','.gif','.webp','.pdf','.zip'];
        function add(u){if(u&&exts.some(function(e){return u.toLowerCase().indexOf(e)>-1})&&out.indexOf(u)<0)out.push(u);}
        document.querySelectorAll('a[href]').forEach(function(a){add(a.href)});
        document.querySelectorAll('video[src],audio[src],source[src],img[src]').forEach(function(e){add(e.src)});
        return out.slice(0,50);})()
        """
        webView.evaluateJavaScript(js) { [weak self] result, _ in
            DispatchQueue.main.async { self?.mediaLinks = (result as? [String]) ?? [] }
        }
    }
}
struct WebViewWrap: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
struct BrowserView: View {
    @EnvironmentObject var store: DownloadStore
    @Environment(\.colorScheme) var scheme
    @StateObject private var model = BrowserModel()
    @State private var showLinks = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button { model.webView.goBack() } label: { Image(systemName: "chevron.backward") }
                    Button { model.webView.goForward() } label: { Image(systemName: "chevron.forward") }
                    TextField("ابحث أو اكتب رابطًا", text: $model.urlString)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                        .padding(10).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
                        .onSubmit { model.load() }
                    Button { model.load() } label: { Image(systemName: "arrow.clockwise") }
                }.padding(12)
                WebViewWrap(webView: model.webView)
                Button {
                    model.detect(); showLinks = true
                } label: {
                    Label("ابحث عن روابط وسائط مباشرة في الصفحة", systemImage: "link")
                        .bold().frame(maxWidth: .infinity).padding(14)
                }
                .background(SahbTheme.goldFill(scheme), in: RoundedRectangle(cornerRadius: 18)).foregroundColor(.black)
                .padding(12)
            }
            .background(scheme == .dark ? Color.black : Color.white)
            .navigationTitle("المتصفح")
            .onAppear { if model.webView.url == nil { model.load() } }
            .sheet(isPresented: $showLinks) {
                NavigationStack {
                    List {
                        if model.mediaLinks.isEmpty {
                            Text("لا روابط وسائط مباشرة ظاهرة في هذه الصفحة.")
                        }
                        ForEach(model.mediaLinks, id: \.self) { link in
                            HStack {
                                Text(link).font(.caption).lineLimit(2)
                                Spacer()
                                Button("تحميل") { _ = store.add(urlString: link); showLinks = false }
                                    .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                    .navigationTitle("روابط مباشرة")
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: DownloadStore
    @AppStorage("sahbGlass") var glass = true
    @State private var confirmClear = false
    var totalSize: Int64 { store.items.filter { $0.state == .completed }.reduce(0) { $0 + $1.totalBytes } }
    var body: some View {
        NavigationStack {
            ZStack {
                Bg()
                List {
                    Section("التطبيق") {
                        HStack { Text("الاسم"); Spacer(); Text("سحب | Sahb").foregroundColor(.secondary) }
                        HStack { Text("الإصدار"); Spacer(); Text("1.1").foregroundColor(.secondary) }
                        HStack { Text("الملفات"); Spacer(); Text("\(store.items.count)").foregroundColor(.secondary) }
                        HStack { Text("حجم المكتبة"); Spacer(); Text(fmtBytes(totalSize)).foregroundColor(.secondary) }
                    }
                    Section("المظهر") {
                        Toggle("Liquid Glass", isOn: $glass)
                        Text("المظهر يتبع الجهاز: أسود وذهبي في الوضع الداكن، وأبيض في الوضع الفاتح. البار السفلي هو بار أبل الأصلي؛ على iOS 26 يظهر بزجاج Liquid Glass الحقيقي.")
                            .font(.caption).foregroundColor(.secondary)
                    }
                    Section("المشاركة") {
                        Text("من أي تطبيق: مشاركة ← سحب، وسيظهر الرابط في قائمة التحميلات عند فتح التطبيق.")
                            .font(.caption).foregroundColor(.secondary)
                    }
                    Section {
                        Button(role: .destructive) { confirmClear = true } label: { Text("حذف كل الملفات") }
                    }
                    Section {
                        Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.caption).foregroundColor(.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("الإعدادات")
            .confirmationDialog("حذف كل الملفات؟", isPresented: $confirmClear) {
                Button("حذف الكل", role: .destructive) {
                    for item in store.items { store.remove(item) }
                }
                Button("إلغاء", role: .cancel) {}
            }
        }
    }
}
