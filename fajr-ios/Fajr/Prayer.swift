import SwiftUI
import CoreLocation

struct PrayerTimesView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @StateObject private var heading = HeadingManager()
    @State private var aligned = false

    var body: some View {
        let theme = Theme(scheme: scheme)
        ScreenScroll {
            cityCard(theme).cardMotion(0)
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("صلوات اليوم"),
                            badge: store.tr("صلّيت \(prayedCount) من ٥"))
                TimelineView(.periodic(from: .now, by: 60)) { _ in
                    prayerList(theme)
                }
                Text(store.tr("اضغط الدائرة لتسجيل الصلاة، والجرس لتشغيل منبهها أو إيقافه."))
                    .font(store.font(13)).foregroundColor(theme.ink2)
            }.cardMotion(1)
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("اتجاه القبلة"),
                            badge: store.tr("\(Int(store.calculator.qiblaBearing.rounded()))° من الشمال"))
                qiblaCard(theme)
            }.cardMotion(2)
        }
        .onAppear { if store.tab == 1 { heading.start() } }
        .onDisappear { heading.stop() }
        .onChange(of: store.tab) { tab in
            if tab == 1 { heading.start() } else { heading.stop() }
        }
    }

    private var prayedCount: Int {
        Prayer.allCases.filter { $0.isPrayer && store.prayed($0) }.count
    }

    private func cityCard(_ theme: Theme) -> some View {
        HStack(spacing: 14) {
            IconTile(icon: "location.fill", color: DS.green700, size: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(store.tr(store.cityName)).font(store.font(18, .bold)).foregroundColor(theme.ink)
                Text(store.tr("طريقة الحساب: \(methodName)"))
                    .font(store.font(13)).foregroundColor(theme.ink2)
            }
            Spacer()
            Button {
                store.openSettingsPage = "location"
                store.tab = 4
            } label: {
                Label(store.tr("موقعي"), systemImage: "location.north.fill")
                    .font(store.font(14, .bold)).foregroundColor(DS.green700)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Capsule().fill(theme.surface2))
            }
            .buttonStyle(PressStyle())
        }
        .padding(18).dsCard(theme, radius: 28)
    }
    private var methodName: String {
        switch store.method {
        case .egyptian: return store.tr("الهيئة المصرية")
        case .ummAlQura: return store.tr("أم القرى")
        case .muslimWorldLeague: return store.tr("رابطة العالم الإسلامي")
        case .karachi: return store.tr("كراتشي")
        case .dubai: return store.tr("دبي")
        case .kuwait: return store.tr("الكويت")
        case .qatar: return store.tr("قطر")
        case .isna: return store.tr("أمريكا الشمالية")
        case .turkey: return store.tr("تركيا")
        case .morocco: return store.tr("المغرب")
        case .malaysia: return store.tr("ماليزيا")
        case .indonesia: return store.tr("إندونيسيا")
        }
    }

    private func prayerList(_ theme: Theme) -> some View {
        let times = store.times()
        let next = store.nextPrayer()
        let entries = times.ordered.filter { $0.prayer != .sunrise || store.showSunrise }
        return VStack(spacing: 0) {
            ForEach(Array(entries.enumerated()), id: \.element.prayer) { index, entry in
                HStack(spacing: 12) {
                    IconTile(icon: entry.prayer.systemImage,
                             color: entry.prayer == .sunrise ? hexColor(0x8A5A10) : DS.green700,
                             size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.t(entry.prayer.rawValue))
                            .font(store.font(17, entry.prayer == next.0 ? .bold : .semibold))
                            .foregroundColor(theme.ink)
                        Text(statusText(entry.prayer))
                            .font(store.font(12)).foregroundColor(theme.ink2)
                    }
                    Spacer()
                    Text(store.timeString(entry.time))
                        .font(store.font(17, .bold)).foregroundColor(theme.ink)
                        .monospacedDigit()
                    if entry.prayer.isPrayer {
                        Button { store.toggleBell(entry.prayer) } label: {
                            Image(systemName: store.bellOn(entry.prayer)
                                  ? "bell.fill" : "bell.slash")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(store.bellOn(entry.prayer)
                                                 ? DS.amber : theme.ink3)
                                .frame(width: 40, height: 40)
                        }
                        .buttonStyle(PressStyle())
                        Button {
                            let wasPrayed = store.prayed(entry.prayer)
                            if !wasPrayed && entry.time > Date() {
                                store.showToast(store.tr("لم يحن وقتها بعد"))
                                return
                            }
                            store.togglePrayed(entry.prayer)
                            if !wasPrayed {
                                store.showToast(store.tr("سُجّلت صلاة \(store.t(entry.prayer.rawValue)) ✓")) {
                                    store.togglePrayed(entry.prayer)
                                }
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(store.prayed(entry.prayer) ? DS.green600 : Color.clear)
                                    .overlay(Circle().stroke(
                                        store.prayed(entry.prayer) ? DS.green600 : theme.border,
                                        lineWidth: 2))
                                    .frame(width: 34, height: 34)
                                if store.prayed(entry.prayer) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            .frame(width: 40, height: 40)
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(entry.prayer == next.0
                            ? DS.amberPale.opacity(scheme == .dark ? 0.16 : 0.65)
                            : Color.clear)
                if index < entries.count - 1 {
                    Divider().background(theme.border).padding(.leading, 70)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .dsCard(theme, radius: 28)
    }
    private func statusText(_ prayer: Prayer) -> String {
        if prayer == .sunrise { return store.tr("شروق الشمس") }
        return store.prayed(prayer) ? store.tr("تمت بحمد الله") : store.tr("لم تُسجّل بعد")
    }

    private func qiblaCard(_ theme: Theme) -> some View {
        let origin = heading.coordinate
        let calculator = origin.map {
            PrayerCalculator(latitude: $0.latitude, longitude: $0.longitude,
                             method: store.method, madhab: store.madhab,
                             timeZone: store.city.timeZone)
        } ?? store.calculator
        let bearing = calculator.qiblaBearing
        let relative = bearing - heading.heading
        let diff = abs((relative + 540).truncatingRemainder(dividingBy: 360) - 180)
        let isAligned = diff < 5
        return VStack(spacing: 16) {
            ZStack {
                Circle().fill(theme.surface2).frame(width: 196, height: 196)
                Circle().stroke(isAligned ? DS.green600 : theme.border,
                                lineWidth: isAligned ? 3 : 1.5)
                    .frame(width: 196, height: 196)
                ForEach(0..<24, id: \.self) { i in
                    let angle = Double(i) * 15 - heading.heading
                    Rectangle().fill(theme.ink3.opacity(0.7))
                        .frame(width: 2, height: i % 6 == 0 ? 14 : 8)
                        .rotationEffect(.degrees(angle))
                        .position(x: 98 + 86 * sin(angle * .pi / 180),
                                  y: 98 - 86 * cos(angle * .pi / 180))
                }
                ForEach(Array([store.tr("ش"), store.tr("ق"), store.tr("ج"), store.tr("غ")].enumerated()), id: \.offset) { i, label in
                    let angle = Double(i) * 90 - heading.heading
                    Text(label).font(store.font(14, .bold)).foregroundColor(theme.ink2)
                        .position(x: 98 + 68 * sin(angle * .pi / 180),
                                  y: 98 - 68 * cos(angle * .pi / 180))
                }
                Image(systemName: "location.north.fill")
                    .font(.system(size: 64))
                    .foregroundColor(isAligned ? DS.green600 : DS.amber)
                    .rotationEffect(.degrees(relative))
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 20)).foregroundColor(DS.green800)
                    .offset(y: 52)
                Circle().fill(DS.green800).frame(width: 10, height: 10)
            }
            .frame(width: 196, height: 196)
            Text(isAligned ? store.tr("أنت باتجاه القبلة الآن")
                 : store.tr("باقي \(Int(diff.rounded()))° على القبلة"))
                .font(store.font(17, .bold))
                .foregroundColor(isAligned ? DS.green600 : theme.ink)
            Text(store.tr("المسافة إلى الكعبة \(Int(calculator.distanceToKaabaKm.rounded())) كم تقريبًا من \(store.tr(store.cityName))"))
                .font(store.font(13)).foregroundColor(theme.ink2)
                .multilineTextAlignment(.center)
            if !heading.authorized {
                Text(store.tr("اسمح بالموقع ليعمل اتجاه البوصلة الحقيقي"))
                    .font(store.font(13, .semibold)).foregroundColor(DS.orange)
            }
        }
        .frame(maxWidth: .infinity).padding(22)
        .dsCard(theme, radius: 28)
        .onChange(of: isAligned) { value in
            if value && !aligned { store.haptic(.medium) }
            aligned = value
        }
    }
}

final class HeadingManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    @Published var authorized = false
    @Published var coordinate: CLLocationCoordinate2D? = nil
    private let manager = CLLocationManager()
    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = 2
    }
    func start() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        authorized = manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways
        if authorized {
            manager.startUpdatingHeading()
            manager.requestLocation()
        }
    }
    func stop() { manager.stopUpdatingHeading() }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last,
              CLLocationCoordinate2DIsValid(location.coordinate) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.coordinate = location.coordinate
        }
    }
    // CoreLocation requires this delegate method for requestLocation();
    // without it the app crashes as soon as permission is granted.
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if manager.authorizationStatus == .denied
                || manager.authorizationStatus == .restricted {
                self.authorized = false
            }
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        if abs(value - heading) > 1.5 { heading = value }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.authorized = manager.authorizationStatus == .authorizedWhenInUse
                || manager.authorizationStatus == .authorizedAlways
            if self.authorized {
                manager.startUpdatingHeading()
                manager.requestLocation()
            } else {
                manager.stopUpdatingHeading()
            }
        }
    }
}
