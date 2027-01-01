import Foundation
import SwiftUI
import UIKit

// MARK: - In-app update system
//
// Zain is distributed as an unsigned IPA through GitHub Releases, so
// iOS cannot install an update by itself. This system therefore does
// the honest, complete part on-device: it checks the public Zain
// releases, compares version + build, shows the release notes, size
// and date, and hands the user the exact IPA download (plus copy /
// release-page actions) to sign with AltStore, SideStore or Xcode.
// New builds also publish zain-update.json beside the IPA; older
// releases without that manifest are still understood from their
// title/notes, so the checker works from the first version that
// contains it.

struct ZainUpdateInfo: Codable, Equatable {
    let version: String
    let build: Int
    let tag: String
    let title: String
    let notes: String
    let publishedAt: Date?
    let downloadURL: URL
    let pageURL: URL
    let size: Int64
    let sha256: String?
}

enum ZainUpdateState: Equatable {
    case idle
    case checking
    case upToDate
    case available(ZainUpdateInfo)
    case failed(String)
}

@MainActor
final class UpdateManager: ObservableObject {
    @Published private(set) var state: ZainUpdateState = .idle
    @Published private(set) var latest: ZainUpdateInfo?
    @Published var autoCheck: Bool {
        didSet { UserDefaults.standard.set(autoCheck, forKey: Keys.autoCheck) }
    }
    @Published private(set) var lastCheckedAt: Date?
    @Published private(set) var dismissedBuild: Int {
        didSet { UserDefaults.standard.set(dismissedBuild, forKey: Keys.dismissedBuild) }
    }

    private var isChecking = false

    private enum Keys {
        static let autoCheck = "zain.update.autoCheck"
        static let lastCheckedAt = "zain.update.lastCheckedAt"
        static let dismissedBuild = "zain.update.dismissedBuild"
        static let cachedInfo = "zain.update.cachedInfo"
    }

    static var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }
    static var currentBuild: Int {
        Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0
    }

    init() {
        let defaults = UserDefaults.standard
        autoCheck = defaults.object(forKey: Keys.autoCheck) as? Bool ?? true
        dismissedBuild = defaults.integer(forKey: Keys.dismissedBuild)
        let last = defaults.double(forKey: Keys.lastCheckedAt)
        lastCheckedAt = last > 0 ? Date(timeIntervalSince1970: last) : nil
        if let data = defaults.data(forKey: Keys.cachedInfo),
           let cached = try? JSONDecoder().decode(ZainUpdateInfo.self, from: data),
           Self.isValid(cached) {
            latest = cached
            state = Self.isNewer(cached) ? .available(cached) : .upToDate
        }
    }

    var availableUpdate: ZainUpdateInfo? {
        guard let latest, Self.isNewer(latest) else { return nil }
        return latest
    }
    var shouldShowHomeBanner: Bool {
        guard let update = availableUpdate else { return false }
        return dismissedBuild != update.build
    }
    var isCheckingNow: Bool {
        if case .checking = state { return true }
        return false
    }

    func dismissHomeBanner() {
        if let update = availableUpdate { dismissedBuild = update.build }
    }

    /// Silent check after the intro / on foreground, at most twice a
    /// day. Never prompts and never runs over the intro: callers only
    /// invoke it once the home screen is visible.
    func autoCheckIfNeeded() {
        guard autoCheck, !isChecking else { return }
        if let lastCheckedAt,
           Date().timeIntervalSince(lastCheckedAt) < 12 * 60 * 60 {
            return
        }
        Task { await check() }
    }

    func check() async {
        guard !isChecking else { return }
        isChecking = true
        state = .checking
        defer { isChecking = false }
        do {
            let info = try await Self.fetchLatest()
            latest = info
            lastCheckedAt = Date()
            UserDefaults.standard.set(lastCheckedAt?.timeIntervalSince1970 ?? 0,
                                      forKey: Keys.lastCheckedAt)
            if let data = try? JSONEncoder().encode(info) {
                UserDefaults.standard.set(data, forKey: Keys.cachedInfo)
            }
            state = Self.isNewer(info) ? .available(info) : .upToDate
        } catch {
            // Keep a cached available update visible; only the check
            // itself failed, the update did not disappear.
            if let update = availableUpdate {
                state = .available(update)
            } else {
                state = .failed(Self.message(for: error))
            }
        }
    }

    static func isNewer(_ info: ZainUpdateInfo) -> Bool {
        compare(version: info.version, build: info.build,
                toVersion: currentVersion, build: currentBuild) == .orderedDescending
    }

    static func compare(version lhsVersion: String, build lhsBuild: Int,
                        toVersion rhsVersion: String, build rhsBuild: Int) -> ComparisonResult {
        let lhs = lhsVersion.split(separator: ".").map { Int($0) ?? 0 }
        let rhs = rhsVersion.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(lhs.count, rhs.count) {
            let l = index < lhs.count ? lhs[index] : 0
            let r = index < rhs.count ? rhs[index] : 0
            if l != r { return l > r ? .orderedDescending : .orderedAscending }
        }
        if lhsBuild == rhsBuild { return .orderedSame }
        return lhsBuild > rhsBuild ? .orderedDescending : .orderedAscending
    }

    private static func isValid(_ info: ZainUpdateInfo) -> Bool {
        info.tag.hasPrefix("zain-")
            && info.build > 0
            && !info.version.isEmpty
            && info.downloadURL.scheme == "https"
            && info.downloadURL.host == "github.com"
            && info.downloadURL.path.contains(
                "/dxai65811-sys/zain-ios/releases/download/")
            && info.downloadURL.lastPathComponent == "Zain-unsigned.ipa"
            && info.pageURL.scheme == "https"
            && info.pageURL.host == "github.com"
            && info.pageURL.path.contains("/dxai65811-sys/zain-ios/releases/")
    }

    private static func message(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "مفيش إنترنت دلوقتي — وصّل الشبكة وحاول تاني."
            case .timedOut:
                return "الفحص أخد وقت طويل — حاول تاني."
            default:
                break
            }
        }
        if let updateError = error as? UpdateError {
            return updateError.message
        }
        return "تعذّر فحص التحديثات دلوقتي — حاول تاني بعد شوية."
    }

    private enum UpdateError: Error {
        case badResponse
        case noRelease
        var message: String {
            switch self {
            case .badResponse:
                return "GitHub ردّ بشكل غير متوقع — حاول تاني بعد شوية."
            case .noRelease:
                return "لسه مفيش إصدار زين منشور للتنزيل."
            }
        }
    }

    private struct Release: Decodable {
        struct Asset: Decodable {
            let name: String
            let size: Int64
            let browserDownloadURL: URL
            enum CodingKeys: String, CodingKey {
                case name, size
                case browserDownloadURL = "browser_download_url"
            }
        }
        let tagName: String
        let name: String?
        let body: String?
        let htmlURL: URL
        let draft: Bool
        let prerelease: Bool
        let publishedAt: Date?
        let assets: [Asset]
        enum CodingKeys: String, CodingKey {
            case name, body, draft, prerelease, assets
            case tagName = "tag_name"
            case htmlURL = "html_url"
            case publishedAt = "published_at"
        }
    }

    private struct Manifest: Decodable {
        let version: String
        let build: Int
        let tag: String?
        let title: String?
        let notes: String?
        let publishedAt: Date?
        let size: Int64?
        let sha256: String?
    }

    private static func fetchLatest() async throws -> ZainUpdateInfo {
        guard let url = URL(string:
            "https://api.github.com/repos/dxai65811-sys/zain-ios/releases?per_page=100")
        else { throw UpdateError.badResponse }
        let releases: [Release] = try await fetchJSON(url)

        struct Candidate {
            let release: Release
            let ipa: Release.Asset
            let version: String
            let build: Int
        }
        var candidates: [Candidate] = []
        for release in releases
        where !release.draft && !release.prerelease
            && release.tagName.hasPrefix("zain-") {
            guard let ipa = release.assets.first(where: { $0.name == "Zain-unsigned.ipa" }),
                  ipa.browserDownloadURL.scheme == "https",
                  ipa.browserDownloadURL.host == "github.com",
                  let parsed = parseVersion(title: release.name ?? "",
                                            body: release.body ?? "")
            else { continue }
            candidates.append(Candidate(release: release, ipa: ipa,
                                        version: parsed.version, build: parsed.build))
        }
        guard let best = candidates.max(by: {
            compare(version: $0.version, build: $0.build,
                    toVersion: $1.version, build: $1.build) == .orderedAscending
        }) else { throw UpdateError.noRelease }

        var info = ZainUpdateInfo(
            version: best.version,
            build: best.build,
            tag: best.release.tagName,
            title: best.release.name ?? "زين \(best.version)",
            notes: cleanNotes(best.release.body ?? ""),
            publishedAt: best.release.publishedAt,
            downloadURL: best.ipa.browserDownloadURL,
            pageURL: best.release.htmlURL,
            size: best.ipa.size,
            sha256: nil)

        // Prefer the machine-readable manifest published beside the
        // IPA from 5.0 onward; fall back to the parsed release above
        // for older releases or if the manifest cannot be read.
        var manifest: Manifest? = nil
        if let manifestAsset = best.release.assets.first(where: {
            $0.name == "zain-update.json"
                && $0.browserDownloadURL.scheme == "https"
                && $0.browserDownloadURL.host == "github.com"
        }) {
            manifest = try? await fetchJSON(manifestAsset.browserDownloadURL)
        }
        if let manifest, manifest.build > 0, !manifest.version.isEmpty {
            info = ZainUpdateInfo(
                version: manifest.version,
                build: manifest.build,
                tag: manifest.tag ?? best.release.tagName,
                title: manifest.title ?? info.title,
                notes: cleanNotes(manifest.notes ?? info.notes),
                publishedAt: manifest.publishedAt ?? info.publishedAt,
                downloadURL: best.ipa.browserDownloadURL,
                pageURL: best.release.htmlURL,
                size: manifest.size ?? best.ipa.size,
                sha256: manifest.sha256)
        }
        guard isValid(info) else { throw UpdateError.badResponse }
        return info
    }

    private static func fetchJSON<T: Decodable>(_ url: URL) async throws -> T {
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Zain-iOS/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw UpdateError.badResponse
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    /// Release titles look like "Zain 5.0 build 12 IPA" and notes
    /// start "Zain 5.0 build 12 — …" (older: "Unsigned Zain 4.9
    /// build 11 (…)"). Parse both shapes.
    private static func parseVersion(title: String, body: String) -> (version: String, build: Int)? {
        let text = title + "\n" + body
        let pattern = #"Zain\s+([0-9]+(?:\.[0-9]+)*)\s+build\s+([0-9]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(
                in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges == 3,
              let versionRange = Range(match.range(at: 1), in: text),
              let buildRange = Range(match.range(at: 2), in: text),
              let build = Int(text[buildRange]) else { return nil }
        return (String(text[versionRange]), build)
    }

    private static func cleanNotes(_ raw: String) -> String {
        var lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // Drop the machine-readable first line and the signing footer;
        // the card explains signing itself, in Arabic.
        if let first = lines.first,
           first.range(of: #"^Zain\s+[0-9].*build\s+[0-9]+"#,
                       options: .regularExpression) != nil {
            lines.removeFirst()
        }
        lines = lines.filter {
            !$0.hasPrefix("Unsigned Zain") && !$0.hasPrefix("Sign with")
        }
        let joined = lines.joined(separator: "\n")
        return String(joined.prefix(1400))
    }
}

// MARK: - Update UI

func arabicVersion(_ version: String) -> String {
    version.split(separator: ".")
        .map { arNum(Int($0) ?? 0) }
        .joined(separator: ".")
}

struct UpdateHomeBanner: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var updates: UpdateManager
    let pal: Palette

    var body: some View {
        if updates.shouldShowHomeBanner, let update = updates.availableUpdate {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(store.accent).frame(width: 46, height: 46)
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.black)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("فيه تحديث جديد لزين")
                        .zFont(16, .heavy).foregroundColor(.white)
                    Text("الإصدار \(arabicVersion(update.version)) · بناء \(arNum(update.build)) — شوف الجديد ونزّله")
                        .zFont(12.5, .semibold).foregroundColor(.white.opacity(0.65))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button {
                    store.go(4)
                } label: {
                    Text("عرض").zFont(13, .heavy).foregroundColor(.black)
                        .padding(.horizontal, 15).padding(.vertical, 9)
                        .background(Capsule().fill(store.accent))
                }
                .buttonStyle(Pressable())
                Button {
                    store.haptic()
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        updates.dismissHomeBanner()
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(.white.opacity(0.7))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("إخفاء تنبيه التحديث")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(pal.card))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(pal.line, lineWidth: 1))
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
}

struct UpdateSettingsCard: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var updates: UpdateManager
    let pal: Palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(hexColor(0x2FD08C)).frame(width: 44, height: 44)
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("تحديثات زين").zFont(16, .bold).foregroundColor(pal.ink)
                    Text(statusText).zFont(12.5, .semibold).foregroundColor(pal.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if updates.isCheckingNow {
                    ProgressView().tint(store.accent)
                }
            }

            if let update = updates.availableUpdate {
                updateDetails(update)
            }

            HStack(spacing: 10) {
                Button {
                    store.haptic()
                    Task { await updates.check() }
                } label: {
                    Label(updates.isCheckingNow ? "بيفحص…" : "فحص التحديثات",
                          systemImage: "magnifyingglass")
                        .zFont(15, .heavy).foregroundColor(.black)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Capsule().fill(store.accent))
                }
                .buttonStyle(Pressable())
                .disabled(updates.isCheckingNow)
                .opacity(updates.isCheckingNow ? 0.55 : 1)
            }

            Divider().overlay(pal.line)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("فحص تلقائي").zFont(15, .bold).foregroundColor(pal.ink)
                    Text("بعد فتح التطبيق، مرتين في اليوم بالكتير")
                        .zFont(12, .semibold).foregroundColor(pal.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Toggle("", isOn: $updates.autoCheck)
                    .labelsHidden().tint(store.accent)
                    .accessibilityLabel("فحص التحديثات تلقائيًا")
            }

            if let last = updates.lastCheckedAt {
                Text("آخر فحص: \(Self.dateText(last))")
                    .zFont(12, .semibold).foregroundColor(pal.muted)
            }
            Text("الفحص بيتصل بـ GitHub بس عشان يشوف أحدث إصدار، ومفيش بيانات شخصية بتتبعت. ملف التحديث غير موقّع: نزّله ووقّعه بـ AltStore أو SideStore أو Xcode، لأن iOS مش بيسمح للتطبيق يثبّت نفسه مباشرة.")
                .zFont(12.5, .semibold).foregroundColor(pal.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(pal.row))
    }

    private var statusText: String {
        let current = "إصدارك \(arabicVersion(UpdateManager.currentVersion)) · بناء \(arNum(UpdateManager.currentBuild))"
        switch updates.state {
        case .idle:
            return current + " — اضغط فحص عشان تشوف فيه أحدث ولا لا"
        case .checking:
            return current + " — بنشوف أحدث إصدار منشور…"
        case .upToDate:
            return current + " — أنت على أحدث إصدار منشور"
        case .available(let update):
            return "متاح الإصدار \(arabicVersion(update.version)) · بناء \(arNum(update.build)) — وإصدارك \(arabicVersion(UpdateManager.currentVersion))"
        case .failed(let message):
            return current + " — " + message
        }
    }

    @ViewBuilder
    private func updateDetails(_ update: ZainUpdateInfo) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label("إصدار \(arabicVersion(update.version))", systemImage: "sparkles")
                    .zFont(13, .heavy).foregroundColor(.black)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(store.accent))
                Text("بناء \(arNum(update.build))")
                    .zFont(13, .heavy).foregroundColor(pal.ink)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(pal.bg))
                if update.size > 0 {
                    Text(Self.sizeText(update.size))
                        .zFont(13, .heavy).foregroundColor(pal.ink)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Capsule().fill(pal.bg))
                }
            }
            if let published = update.publishedAt {
                Text("اتنشر \(Self.dateText(published))")
                    .zFont(12, .semibold).foregroundColor(pal.muted)
            }
            if !update.notes.isEmpty {
                Text(update.notes)
                    .zFont(13.5, .semibold).foregroundColor(pal.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(pal.bg))
            }
            Button {
                store.haptic(.medium)
                UIApplication.shared.open(update.downloadURL)
            } label: {
                Label("تنزيل التحديث", systemImage: "arrow.down.circle.fill")
                    .zFont(16, .heavy).foregroundColor(.black)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Capsule().fill(store.accent))
            }
            .buttonStyle(Pressable())
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = update.downloadURL.absoluteString
                    store.haptic()
                    store.showToast("اتنسخ رابط تنزيل التحديث")
                } label: {
                    Label("نسخ الرابط", systemImage: "link")
                        .zFont(13.5, .heavy).foregroundColor(pal.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Capsule().fill(pal.bg))
                }
                .buttonStyle(Pressable())
                Button {
                    store.haptic()
                    UIApplication.shared.open(update.pageURL)
                } label: {
                    Label("صفحة الإصدار", systemImage: "safari")
                        .zFont(13.5, .heavy).foregroundColor(pal.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Capsule().fill(pal.bg))
                }
                .buttonStyle(Pressable())
            }
        }
    }

    private static func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_EG")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    private static func sizeText(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useKB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
