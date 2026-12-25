import SwiftUI
import CoreLocation
import UserNotifications

struct PrayerView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("cityName") private var cityName = CityPreset.cairo.name
    @AppStorage("notifOn") private var notifOn = false
    @State private var showTable = false
    @State private var showQibla = false
    @EnvironmentObject var toasts: ToastCenter

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let next = Prefs.calculator.nextAndPrevious(at: context.date).next
                        VStack(spacing: 4) {
                            Text(L10n.t("nextPrayer")).font(.subheadline).foregroundStyle(.secondary)
                            Text(next.0.name).font(.largeTitle.bold()).foregroundStyle(Theme.emerald)
                            Text(Fmt.countdown(next.1.timeIntervalSince(context.date)))
                                .font(.title2.monospacedDigit().bold())
                            Text("\(Prefs.city.name) • \(Fmt.hijri(context.date))")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(18).frame(maxWidth: .infinity)
                        .background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    SunArcCard()
                    let today = Prefs.calculator.times(on: Date())
                    let nextPrayer = Prefs.calculator.nextAndPrevious(at: Date()).next.0
                    ForEach(Array(today.ordered.enumerated()), id: \.element.prayer) { idx, entry in
                        let isNext = entry.prayer == nextPrayer
                        HStack(spacing: 12) {
                            GradientIcon(symbol: entry.prayer.systemImage,
                                         colors: isNext ? [Theme.gold, .orange]
                                             : entry.prayer.isPrayer ? [Theme.emerald, .teal] : [.orange, Theme.gold], size: 38)
                            Text(entry.prayer.name).font(.headline)
                            if isNext {
                                Text(L10n.t("nextBadge")).font(.caption.bold())
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Theme.gold).foregroundStyle(.white).clipShape(Capsule())
                            } else if !entry.prayer.isPrayer {
                                Text(L10n.t("timeMark")).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(Fmt.time(entry.time)).font(.headline.monospacedDigit())
                        }
                        .padding(12)
                        .background(isNext ? Theme.gold.opacity(0.16) : Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(isNext ? Theme.gold : Color.clear, lineWidth: 1.5))
                        .staggeredEntry(idx)
                    }
                    HStack(spacing: 12) {
                        Button { showQibla = true } label: {
                            Label(L10n.t("qiblaWord"), systemImage: "location.north.fill")
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(Theme.emerald).foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        Button { showTable = true } label: {
                            Label(L10n.t("tableTitle"), systemImage: "tablecells")
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(Theme.gold).foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    Toggle(L10n.t("prayerAlerts"), isOn: $notifOn)
                        .padding(12).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 16))
                        .onChange(of: notifOn) { _, on in
                            if on { NotificationHelper.requestAndSchedule() }
                            else { let c = UNUserNotificationCenter.current(); c.getPendingNotificationRequests { c.removePendingNotificationRequests(withIdentifiers: $0.map(\.identifier).filter { $0.hasPrefix("prayer-") }) } }
                            toasts.show(on ? L10n.t("notifOn") : L10n.t("notifOff"), icon: "bell.fill")
                        }
                    Text(L10n.t("notifRenewNote")).font(.caption).foregroundStyle(.secondary)
                }
                .padding(16).padding(.bottom, 90)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("prayerTimesTitle"))
            .sheet(isPresented: $showTable) { PrayerTableSheet() }
            .sheet(isPresented: $showQibla) { QiblaSheet() }
        }
    }
}

enum NotificationHelper {
    static func requestAndSchedule() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            center.getPendingNotificationRequests { pending in
                center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("prayer-") })
            }
            let calc = Prefs.calculator
            var count = 0
            for dayOffset in 0..<10 {
                guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
                for entry in calc.times(on: day).ordered where entry.prayer.isPrayer && entry.time > Date() && count < 60 {
                    let content = UNMutableNotificationContent()
                    content.title = "سكينة"
                    content.body = "\(L10n.t("prayerNow")) \(entry.prayer.name)"
                    content.sound = .default
                    let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: entry.time)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    center.add(UNNotificationRequest(identifier: "prayer-\(dayOffset)-\(entry.prayer.rawValue)",
                                                     content: content, trigger: trigger))
                    count += 1
                }
            }
        }
    }
}

extension NotificationHelper {
    /// Real reminder 10 minutes before each prayer (identifiers prayer10-*).
    static func setReminder10(_ on: Bool) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { pending in
            center.removePendingNotificationRequests(
                withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("prayer10-") })
            guard on else { return }
            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                let calc = Prefs.calculator
                var count = 0
                for dayOffset in 0..<10 {
                    guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
                    for entry in calc.times(on: day).ordered where entry.prayer.isPrayer && count < 40 {
                        let fire = entry.time.addingTimeInterval(-600)
                        guard fire > Date() else { continue }
                        let content = UNMutableNotificationContent()
                        content.title = "سكينة"
                        content.body = "\(L10n.t("prayerSoon")) \(entry.prayer.name)"
                        content.sound = .default
                        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                        center.add(UNNotificationRequest(
                            identifier: "prayer10-\(dayOffset)-\(entry.prayer.rawValue)",
                            content: content,
                            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
                        count += 1
                    }
                }
            }
        }
    }
}

struct PrayerTableSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var sortByTime = true
    var body: some View {
        NavigationStack {
            List {
                Section(L10n.t("todayProgress")) {
                    let adhkar = HomeData.adhkarProgress()
                    let percent = adhkar.total > 0 ? adhkar.done * 100 / adhkar.total : 0
                    LabeledContent(L10n.t("prayersWord"), value: "\(HomeData.prayersPassed()) / 5")
                    LabeledContent(L10n.t("dailyWird"), value: "\(HomeData.wirdPages) / 4")
                    LabeledContent(L10n.t("adhkarWord"), value: "\(percent)٪")
                    LabeledContent(L10n.t("tasbeeh"),
                                   value: "\(UserDefaults.standard.integer(forKey: "tasbeehTotal"))")
                }
                let rows = filtered
                ForEach(rows, id: \.0) { row in
                    HStack {
                        Text(row.0).font(.headline)
                        Spacer()
                        Text(row.1).foregroundStyle(.secondary)
                        Text(row.2).font(.headline.monospacedDigit())
                    }
                }
            }
            .searchable(text: $query, prompt: L10n.t("tableSearchHint"))
            .navigationTitle(L10n.t("tableTitle"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu(L10n.t("sortBy")) {
                        Button(L10n.t("sortTime")) { sortByTime = true }
                        Button(L10n.t("sortName")) { sortByTime = false }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } }
            }
        }
    }
    var filtered: [(String, String, String)] {
        var rows: [(String, String, String)] = []
        for offset in 0..<7 {
            guard let day = Calendar.current.date(byAdding: .day, value: offset, to: Date()) else { continue }
            for entry in Prefs.calculator.times(on: day).ordered where entry.prayer.isPrayer {
                rows.append((entry.prayer.name, Fmt.gregorian(day), Fmt.time(entry.time)))
            }
        }
        if !query.isEmpty { rows = rows.filter { $0.0.contains(query) || $0.1.contains(query) } }
        return sortByTime ? rows : rows.sorted { $0.0 < $1.0 }
    }
}

final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    @Published var denied = false
    private let manager = CLLocationManager()
    override init() { super.init(); manager.delegate = self }
    func start() {
        manager.requestWhenInUseAuthorization()
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }
    func stop() { manager.stopUpdatingHeading() }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        denied = manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted
    }
}

struct QiblaSheet: View {
    @StateObject private var compass = HeadingManager()
    @Environment(\.dismiss) private var dismiss
    var bearing: Double {
        let lat1 = Prefs.city.latitude * .pi / 180, lat2 = 21.4225 * .pi / 180
        let dLon = (39.8262 - Prefs.city.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        var deg = atan2(y, x) * 180 / .pi
        if deg < 0 { deg += 360 }
        return deg
    }
    /// Great-circle distance from the selected city to the Kaaba (km).
    var distanceKm: Double {
        let r = 6371.0
        let lat1 = Prefs.city.latitude * .pi / 180, lat2 = 21.4225 * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (39.8262 - Prefs.city.longitude) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * r * asin(min(1, sqrt(a)))
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text("\(L10n.t("qiblaFrom")) \(Prefs.city.name)").font(.headline)
                ZStack {
                    Circle().stroke(Theme.gold.opacity(0.5), lineWidth: 2).frame(width: 240, height: 240)
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 90)).foregroundStyle(Theme.emerald)
                        .rotationEffect(.degrees(bearing - compass.heading))
                    Text("الكعبة").font(.caption.bold()).offset(y: -100)
                }
                Text("\(Int(bearing.rounded()))° \(L10n.t("fromNorth"))").font(.title3.bold())
                Text("\(L10n.t("kaabaDistance")): \(Int(distanceKm.rounded())) كم")
                    .font(.headline).foregroundStyle(Theme.emerald)
                Text(compass.denied ? L10n.t("locationDenied") : L10n.t("calibrate"))
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding()
            .navigationTitle(L10n.t("qiblaWord"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
            .onAppear { compass.start() }
            .onDisappear { compass.stop() }
        }
    }
}

/// Sun arc inside the app (website hero): prayer dots on a gold arc with the
/// sun disc at the real position of now between Fajr and Isha.
struct SunArcCard: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let today = Prefs.calculator.times(on: context.date)
            let prayers = today.ordered.filter { $0.prayer.isPrayer }
            let next = Prefs.calculator.nextAndPrevious(at: context.date).next.0
            VStack(spacing: 6) {
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    let start = prayers.first?.time ?? context.date
                    let end = prayers.last?.time ?? context.date
                    let span = max(1, end.timeIntervalSince(start))
                    ZStack {
                        Path { path in
                            path.move(to: CGPoint(x: 6, y: h - 6))
                            path.addQuadCurve(to: CGPoint(x: w - 6, y: h - 6),
                                              control: CGPoint(x: w / 2, y: -h * 0.55))
                        }
                        .stroke(Theme.gold.opacity(0.85), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        ForEach(prayers, id: \.prayer) { item in
                            let tt = min(1, max(0, item.time.timeIntervalSince(start) / span))
                            Circle()
                                .fill(item.prayer == next ? Theme.gold : Theme.card(scheme))
                                .overlay(Circle().stroke(Theme.gold, lineWidth: 1.5))
                                .frame(width: item.prayer == next ? 14 : 8,
                                       height: item.prayer == next ? 14 : 8)
                                .position(arcPoint(t: tt, w: w, h: h))
                        }
                        let nowT = min(1, max(0, context.date.timeIntervalSince(start) / span))
                        Circle().fill(Theme.goldLight)
                            .frame(width: 18, height: 18)
                            .shadow(color: Theme.gold.opacity(0.8), radius: 7)
                            .position(arcPoint(t: nowT, w: w, h: h))
                    }
                }
                .frame(height: 74)
                HStack {
                    ForEach(prayers, id: \.prayer) { item in
                        Text(item.prayer.name)
                            .font(.caption2.weight(item.prayer == next ? .bold : .regular))
                            .foregroundStyle(item.prayer == next ? Theme.gold : .secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 20))
        }
    }
    private func arcPoint(t: Double, w: CGFloat, h: CGFloat) -> CGPoint {
        let x0: CGFloat = 6, y0: CGFloat = h - 6
        let cx: CGFloat = w / 2, cy: CGFloat = -h * 0.55
        let x1: CGFloat = w - 6, y1: CGFloat = h - 6
        let u = CGFloat(1 - t), tt = CGFloat(t)
        return CGPoint(x: u * u * x0 + 2 * u * tt * cx + tt * tt * x1,
                       y: u * u * y0 + 2 * u * tt * cy + tt * tt * y1)
    }
}
