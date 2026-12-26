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
                    }
                    .padding()
                } else {
                    List(items, id: \.self) { item in
                        Button { item.openInMaps() } label: {
                            HStack(spacing: 12) {
                                GradientIcon(symbol: "building.columns.fill",
                                             colors: [Theme.gold, .orange], size: 42)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name ?? L10n.t("mosque")).font(.headline)
                                        .foregroundStyle(.primary).lineLimit(1)
                                    if let title = item.placemark.title {
                                        Text(title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                }
                                Spacer()
                                Text(distanceLabel(item)).font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(Theme.emeraldText(scheme))
                            }
                        }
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
                        Text(centerLabel).font(.caption2)
                            .foregroundStyle(SetPal.muted(scheme))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("doneWord")) { dismiss() }
                }
            }
            .task { await search() }
        }
    }

    func distanceLabel(_ item: MKMapItem) -> String {
        let from = CLLocation(latitude: center.latitude, longitude: center.longitude)
        let to = CLLocation(latitude: item.placemark.coordinate.latitude,
                            longitude: item.placemark.coordinate.longitude)
        let km = from.distance(from: to) / 1000
        return km < 1 ? "\(L10n.num(Int(km * 1000))) \(L10n.t("km") == "كم" ? "م" : "m")" : String(format: "%.1f %@", km, L10n.t("km"))
    }

    func openInMaps() {
        if let url = URL(string: "https://maps.apple.com/?q=mosque&ll=\(center.latitude),\(center.longitude)") {
            UIApplication.shared.open(url)
        }
    }

    func search() async {
        await locator.locate()
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = L10n.lang == "ar" || L10n.lang == "ur" ? "مسجد" : "mosque"
        request.resultTypes = .pointOfInterest
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.mosque])
        request.region = MKCoordinateRegion(center: center,
                                            latitudinalMeters: 15000, longitudinalMeters: 15000)
        do {
            let response = try await MKLocalSearch(request: request).start()
            let from = CLLocation(latitude: center.latitude, longitude: center.longitude)
            items = response.mapItems.sorted {
                from.distance(from: CLLocation(latitude: $0.placemark.coordinate.latitude,
                                               longitude: $0.placemark.coordinate.longitude))
                < from.distance(from: CLLocation(latitude: $1.placemark.coordinate.latitude,
                                                 longitude: $1.placemark.coordinate.longitude))
            }
        } catch {
            failed = true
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
        coordinate = locations.last?.coordinate
        finish()
    }
    func locationManager(_ manager: CLLocationManager,
                         didFailWithError error: Error) { finish() }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus != .notDetermined { finish() }
    }
}
