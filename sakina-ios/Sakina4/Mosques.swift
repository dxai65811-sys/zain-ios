import SwiftUI
import MapKit
import UIKit

/// Nearby mosques from a real MapKit local search around the selected city.
/// No invented list: results come from Apple Maps data, with real distances;
/// if the search finds nothing or fails, that is said plainly.
struct MosquesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var items: [MKMapItem] = []
    @State private var loading = true
    @State private var failed = false

    var center: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: Prefs.city.latitude, longitude: Prefs.city.longitude)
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
                            .font(.subheadline.bold()).foregroundStyle(Theme.emerald)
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
                                    .foregroundStyle(Theme.emerald)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(L10n.t("nearbyMosques"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L10n.t("doneWord")) { dismiss() } } }
            .task { await search() }
        }
    }

    func distanceLabel(_ item: MKMapItem) -> String {
        let from = CLLocation(latitude: center.latitude, longitude: center.longitude)
        let to = CLLocation(latitude: item.placemark.coordinate.latitude,
                            longitude: item.placemark.coordinate.longitude)
        let km = from.distance(from: to) / 1000
        return km < 1 ? "\(Int(km * 1000)) م" : String(format: "%.1f كم", km)
    }

    func openInMaps() {
        if let url = URL(string: "https://maps.apple.com/?q=mosque&ll=\(center.latitude),\(center.longitude)") {
            UIApplication.shared.open(url)
        }
    }

    func search() async {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "mosque"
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
