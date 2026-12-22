import CoreLocation
import Foundation

@MainActor
final class LocationManager: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var heading: Double?   // اتجاه الجهاز من الشمال الحقيقي

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var lastGeocodedLocation: CLLocation?

    var onLocationUpdate: ((Double, Double, String?) -> Void)?

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.distanceFilter = 500
    }

    var isDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    func requestLocation() {
        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func startHeadingUpdates() {
        guard CLLocationManager.headingAvailable() else { return }
        manager.headingFilter = 2
        manager.startUpdatingHeading()
    }

    func stopHeadingUpdates() {
        manager.stopUpdatingHeading()
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            authorizationStatus = status
            if isAuthorized {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            onLocationUpdate?(location.coordinate.latitude, location.coordinate.longitude, nil)
            reverseGeocode(location)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let trueHeading = newHeading.trueHeading
        guard trueHeading >= 0 else { return }
        Task { @MainActor in
            if let current = heading {
                var diff = abs(trueHeading - current).truncatingRemainder(dividingBy: 360)
                if diff > 180 { diff = 360 - diff }
                guard diff >= 1.5 else { return }
            }
            heading = trueHeading
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // التطبيق يكمل بالمدينة اليدوية عند فشل تحديد الموقع.
    }

    private func reverseGeocode(_ location: CLLocation) {
        if let last = lastGeocodedLocation, location.distance(from: last) < 2000 {
            return
        }
        lastGeocodedLocation = location
        geocoder.reverseGeocodeLocation(
            location,
            preferredLocale: Locale(identifier: "ar_EG")
        ) { [weak self] placemarks, _ in
            guard let self, let placemark = placemarks?.first else { return }
            let city = placemark.locality ?? placemark.administrativeArea
            Task { @MainActor in
                self.onLocationUpdate?(
                    location.coordinate.latitude,
                    location.coordinate.longitude,
                    city
                )
            }
        }
    }
}
