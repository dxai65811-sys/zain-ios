import SwiftUI
import CoreLocation

struct PrayerTimesView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    nextCard.cardMotion(0)
                    todayList.cardMotion(1)
                    tracking.cardMotion(2)
                    tools.cardMotion(3)
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 104)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(store.t("times"))
        }
    }

    private var nextCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let next = store.nextPrayer(at: context.date)
            let remaining = max(0, Int(next.1.timeIntervalSince(context.date)))
            VStack(spacing: 8) {
                Label("الصلاة القادمة", systemImage: next.0.systemImage)
                    .font(store.font(14, .semibold)).foregroundColor(.white.opacity(0.9))
                Text("\(store.t(next.0.rawValue)) • \(store.timeString(next.1))")
                    .font(store.font(30, .bold)).foregroundColor(.white)
                Text("متبقي \(remaining / 3600) ساعة و\((remaining % 3600) / 60) دقيقة و\(remaining % 60) ثانية")
                    .font(store.font(15)).foregroundColor(.white.opacity(0.92))
                    .monospacedDigit()
                Text(store.cityName).font(store.font(13)).foregroundColor(.white.opacity(0.85))
            }
            .frame(maxWidth: .infinity).padding(22)
            .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius) + 6)
                .fill(LinearGradient(colors: [store.palette.primary, store.palette.accent],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)))
        }
    }

    private var todayList: some View {
        let times = store.times()
        let next = store.nextPrayer()
        return VStack(alignment: .leading, spacing: 0) {
            Text("مواقيت اليوم").font(store.font(18, .bold)).padding(.bottom, 10)
            ForEach(Array(times.ordered.enumerated()), id: \.element.prayer) { index, entry in
                if entry.prayer != .sunrise || store.showSunrise {
                    HStack(spacing: 12) {
                        Image(systemName: entry.prayer.systemImage)
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(RoundedRectangle(cornerRadius: 12)
                                .fill(prayerColor(entry.prayer)))
                        Text(store.t(entry.prayer.rawValue))
                            .font(store.font(17, entry.prayer == next.0 ? .bold : .regular))
                        if entry.prayer == next.0 {
                            Text("القادمة").font(store.font(11, .bold)).foregroundColor(.white)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Capsule().fill(store.palette.accent))
                        }
                        Spacer()
                        Text(store.timeString(entry.time))
                            .font(store.font(17, .semibold)).monospacedDigit()
                        if entry.prayer.isPrayer {
                            Button { store.toggleBell(entry.prayer) } label: {
                                Image(systemName: store.bellOn(entry.prayer) ? "bell.fill" : "bell.slash")
                                    .foregroundColor(store.bellOn(entry.prayer) ? store.palette.accent : .secondary)
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                    .padding(.vertical, 9)
                    .cardMotion(index)
                    if index < times.ordered.count - 1 { Divider().padding(.leading, 50) }
                }
            }
        }
        .padding(16).fajrCard(store)
    }

    private func prayerColor(_ p: Prayer) -> Color {
        switch p {
        case .fajr: return hexColor(0x2B4C9B)
        case .sunrise: return hexColor(0xF2A03C)
        case .dhuhr: return hexColor(0xE8842C)
        case .asr: return hexColor(0x0E8A6D)
        case .maghrib: return hexColor(0xC75146)
        case .isha: return hexColor(0x6D4AC8)
        }
    }

    private var tracking: some View {
        let prayers = Prayer.allCases.filter { $0.isPrayer }
        let done = prayers.filter { store.prayed($0) }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("متابعة صلوات اليوم").font(store.font(18, .bold))
                Spacer()
                Text("\(done) من ٥").font(store.font(14, .semibold)).foregroundColor(.secondary)
            }
            ProgressView(value: Double(done), total: 5).tint(store.palette.accent)
            HStack(spacing: 10) {
                ForEach(prayers, id: \.self) { prayer in
                    Button { store.togglePrayed(prayer) } label: {
                        VStack(spacing: 6) {
                            Image(systemName: store.prayed(prayer) ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 26))
                                .foregroundColor(store.prayed(prayer) ? hexColor(0x0E8A6D) : .secondary)
                            Text(store.t(prayer.rawValue)).font(store.font(12, .semibold))
                                .foregroundColor(.primary)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 14)
                            .fill(store.prayed(prayer)
                                  ? hexColor(0x0E8A6D).opacity(0.12)
                                  : Color(uiColor: .tertiarySystemGroupedBackground)))
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
        .padding(16).fajrCard(store)
    }

    private var tools: some View {
        VStack(spacing: 0) {
            NavigationLink { QiblaView().hideFajrBar() } label: {
                toolRow(icon: "location.north.fill", color: hexColor(0xC75146),
                        title: "اتجاه القبلة",
                        value: "\(Int(store.calculator.qiblaBearing.rounded()))° من الشمال")
            }
            Divider().padding(.leading, 62)
            Button {
                store.openSettingsPage = "alarm"
                store.tab = 4
            } label: {
                toolRow(icon: "bell.fill", color: hexColor(0xE8842C),
                        title: "منبه الصلاة",
                        value: store.alarmOn ? "مفعّل" : "متوقف")
            }
            Divider().padding(.leading, 62)
            Button {
                store.openSettingsPage = "location"
                store.tab = 4
            } label: {
                toolRow(icon: "location.fill", color: hexColor(0x0B5CAD),
                        title: "الموقع والمواقيت", value: store.cityName)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
        .fajrCard(store)
    }
    private func toolRow(icon: String, color: Color, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 12).fill(color))
            Text(title).font(store.font(16)).foregroundColor(.primary)
            Spacer()
            Text(value).font(store.font(14)).foregroundColor(.secondary)
            Image(systemName: "chevron.left").font(.system(size: 13)).foregroundColor(.secondary)
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }
}

// MARK: - Qibla compass (real heading)

final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    @Published var authorized = false
    private let manager = CLLocationManager()
    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = 1
    }
    func start() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        manager.startUpdatingHeading()
        authorized = manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways
    }
    func stop() { manager.stopUpdatingHeading() }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        if abs(value - heading) > 0.5 { heading = value }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorized = manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways
        if authorized { manager.startUpdatingHeading() }
    }
}

struct QiblaView: View {
    @EnvironmentObject var store: Store
    @StateObject private var heading = HeadingManager()
    @State private var aligned = false
    var body: some View {
        let bearing = store.calculator.qiblaBearing
        let relative = bearing - heading.heading
        let diff = abs((relative + 540).truncatingRemainder(dividingBy: 360) - 180)
        let isAligned = diff < 5
        ScrollView {
            VStack(spacing: 22) {
                Text("اتجاه القبلة من \(store.cityName)")
                    .font(store.font(18, .bold))
                ZStack {
                    Circle().fill(Color(uiColor: .secondarySystemGroupedBackground))
                        .frame(width: 300, height: 300)
                        .shadow(color: .black.opacity(0.08), radius: 16, y: 8)
                    Circle().stroke(store.palette.accent.opacity(isAligned ? 0.9 : 0.25),
                                    lineWidth: isAligned ? 5 : 2)
                        .frame(width: 300, height: 300)
                    ForEach(0..<12, id: \.self) { i in
                        Rectangle().fill(Color.secondary.opacity(0.5))
                            .frame(width: 2, height: i % 3 == 0 ? 18 : 10)
                            .offset(y: -132)
                            .rotationEffect(.degrees(Double(i) * 30 - heading.heading))
                    }
                    Text("ش").font(store.font(16, .bold))
                        .offset(y: -108)
                        .rotationEffect(.degrees(-heading.heading))
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 92))
                        .foregroundColor(isAligned ? hexColor(0x0E8A6D) : store.palette.accent)
                        .rotationEffect(.degrees(relative))
                        .animation(.easeOut(duration: 0.25), value: relative)
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 26))
                        .foregroundColor(store.palette.primary)
                        .offset(y: 78)
                }
                VStack(spacing: 6) {
                    Text("\(Int(bearing.rounded()))° من الشمال الحقيقي")
                        .font(store.font(22, .bold))
                    Text(isAligned ? "أنت الآن باتجاه القبلة ✓" : "أدر الهاتف حتى يصبح السهم للأعلى")
                        .font(store.font(15))
                        .foregroundColor(isAligned ? hexColor(0x0E8A6D) : .secondary)
                    Text("المسافة إلى الكعبة \(Int(store.calculator.distanceToKaabaKm.rounded())) كم تقريبًا")
                        .font(store.font(14)).foregroundColor(.secondary)
                    if !heading.authorized {
                        Text("اسمح بالموقع ليعمل اتجاه البوصلة الحقيقي")
                            .font(store.font(13)).foregroundColor(.orange)
                    }
                }
                .padding(18).frame(maxWidth: .infinity).fajrCard(store)
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("القبلة")
        .onAppear { heading.start() }
        .onDisappear { heading.stop() }
        .onChange(of: isAligned) { value in
            if value && !aligned { store.haptic(.medium) }
            aligned = value
        }
    }
}
