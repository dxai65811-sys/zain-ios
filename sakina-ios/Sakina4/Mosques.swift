import SwiftUI
import MapKit
import UIKit
import CoreLocation

/// Nearby mosques from a real MapKit local search around the DEVICE
/// location when permission is granted, otherwise around the selected
/// city — and the subtitle says which. No invented list.
struct MosquesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var items: [MKMapItem] = []
    @State private var loading = true
    @State private var failed = false
    @StateObject private var locator = MosqueLocator()
    /// Snapshot the displayed results were actually searched from
    /// (MED-app24): the header label and every distance bind to
    /// this, so a late location fix or a city change can never
    /// relabel results that came from somewhere else.
    @State private var resultCenter: CLLocationCoordinate2D? = nil
    @State private var resultLabel: String? = nil
    private static var distanceFormatterCache: [String: NumberFormatter] = [:]
    static func distanceFormatter() -> NumberFormatter {
        if let hit = distanceFormatterCache[L10n.lang] { return hit }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: L10n.lang)
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        distanceFormatterCache[L10n.lang] = formatter
        return formatter
    }

    var center: CLLocationCoordinate2D {
        locator.coordinate
            ?? CLLocationCoordinate2D(latitude: Prefs.city.latitude,
                                      longitude: Prefs.city.longitude)
    }
    var centerLabel: String {
        locator.coordinate != nil
            ? setText("حول موقعك الحالي", "nearbyDeviceWord")
            : "\(setText("حول المدينة المختارة", "aroundCityWord")): \(CityNames.display(Prefs.city.name))"
    }

    var body: some View {
        NavigationStack {
            Group {
                if loading {
                    VStack(spacing: 12) { ProgressView(); Text(L10n.t("nearbyMosques")).foregroundStyle(.secondary) }
                } else if items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "building.columns").font(.largeTitle).foregroundStyle(.secondary)
                        Text(failed ? L10n.t("loadFailed") : L10n.t("noResults")).foregroundStyle(.secondary)
                        Button(L10n.t("nearbyMosques")) { openInMaps() }
                            .font(.subheadline.bold()).foregroundStyle(Theme.emeraldText(scheme))
                            .frame(minHeight: 44)
                            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                    .padding()
                } else {
                    List(items, id: \.self) { item in
                        Button { item.openInMaps() } label: {
                            HStack(spacing: 12) {
                                GradientIcon(symbol: "building.columns.fill",
                                             colors: [Theme.gold, .orange], size: 42)
                                VStack(alignment: .leading, spacing: 2) {
                                    DynText(text: item.name ?? L10n.t("mosque"), size: 17, weight: .semibold)
                                        .foregroundStyle(.primary).lineLimit(2)
                                    if let title = item.placemark.title {
                                        Text(title).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                    }
                                }
                                Spacer()
                                Text(distanceLabel(item)).font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(Theme.emeraldText(scheme))
                            }
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.98, duration: 0.15))
                        .accessibilityLabel(
                            "\(item.name ?? L10n.t("mosque")) — \(distanceLabel(item))")
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(L10n.t("nearbyMosques"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text(L10n.t("nearbyMosques")).font(.headline)
                        Text(resultLabel ?? centerLabel).font(.caption2)
                            .foregroundStyle(SetPal.muted(scheme))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("doneWord")) { MotionPrefs.presentSheet { dismiss() } }
                        .buttonStyle(PressVariantStyle(scale: 0.94, duration: 0.15))
                }
            }
            .task { await search() }
        }
    }

    func distanceLabel(_ item: MKMapItem) -> String {
        let origin = resultCenter ?? center
        let from = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
        let to = CLLocation(latitude: item.placemark.coordinate.latitude,
                            longitude: item.placemark.coordinate.longitude)
        let km = from.distance(from: to) / 1000
        if km < 1 {
            return "\(L10n.num(Int(km * 1000))) \(L10n.t("km") == "كم" ? "م" : "m")"
        }
        // Cached per language: this ran in every mosque
        // row's body (build 98 smoothness).
        let value = Self.distanceFormatter()
            .string(from: NSNumber(value: km)) ?? L10n.num(Int(km.rounded()))
        return "\(value) \(L10n.t("km"))"
    }

    func openInMaps() {
        let origin = resultCenter ?? center
        let query = (L10n.lang == "ar" || L10n.lang == "ur") ? "مسجد" : "mosque"
        let encoded = query.addingPercentEncoding(
            withAllowedCharacters: .urlQueryAllowed) ?? "mosque"
        if let url = URL(string: "https://maps.apple.com/?q=\(encoded)&ll=\(origin.latitude),\(origin.longitude)") {
            UIApplication.shared.open(url)
        }
    }

    func search() async {
        await locator.locate()
        // Capture origin + label once; results, header and distances
        // all describe this same search.
        let origin = center
        let label = centerLabel
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = L10n.lang == "ar" || L10n.lang == "ur" ? "مسجد" : "mosque"
        request.resultTypes = .pointOfInterest
        request.region = MKCoordinateRegion(center: origin,
                                            latitudinalMeters: 15000, longitudinalMeters: 15000)
        do {
            let response = try await MKLocalSearch(request: request).start()
            let from = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
            items = response.mapItems.sorted {
                from.distance(from: CLLocation(latitude: $0.placemark.coordinate.latitude,
                                               longitude: $0.placemark.coordinate.longitude))
                < from.distance(from: CLLocation(latitude: $1.placemark.coordinate.latitude,
                                                 longitude: $1.placemark.coordinate.longitude))
            }
            resultCenter = origin
            resultLabel = label
        } catch {
            failed = true
            resultCenter = origin
            resultLabel = label
        }
        loading = false
    }
}

/// One-shot device location for the mosques search. Denied/unavailable
/// leaves coordinate nil and the sheet falls back to the selected city.
final class MosqueLocator: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D? = nil
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<Void, Never>? = nil

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func locate() async {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            break
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
            await waitBriefly()
            guard manager.authorizationStatus == .authorizedWhenInUse
                    || manager.authorizationStatus == .authorizedAlways else { return }
        default:
            return
        }
        manager.requestLocation()
        await waitBriefly()
    }

    private func waitBriefly() async {
        guard continuation == nil else { return }
        await withCheckedContinuation { cont in
            continuation = cont
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
                self?.finish()
            }
        }
    }
    private func finish() {
        continuation?.resume()
        continuation = nil
    }
    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        // Fresh, usable fixes only: a cached pre-travel location
        // must not label results "near your current location".
        if let location = locations.last,
           location.horizontalAccuracy >= 0,
           location.horizontalAccuracy < 5000,
           abs(location.timestamp.timeIntervalSinceNow) < 120 {
            coordinate = location.coordinate
            finish()
        }
    }
    func locationManager(_ manager: CLLocationManager,
                         didFailWithError error: Error) { finish() }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus != .notDetermined { finish() }
    }
}
