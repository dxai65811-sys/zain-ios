import SwiftUI
import WidgetKit

@main
struct ZainApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var locationManager = LocationManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(locationManager)
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar_EG"))
                .task {
                    locationManager.onLocationUpdate = { latitude, longitude, city in
                        settings.updateDeviceLocation(
                            latitude: latitude,
                            longitude: longitude,
                            cityName: city
                        )
                        NotificationScheduler.reschedule(settings: settings)
                    }
                    settings.onScheduleAffectingChange = {
                        NotificationScheduler.reschedule(settings: settings)
                    }
                    if settings.useDeviceLocation {
                        locationManager.requestLocation()
                    }
                    NotificationScheduler.reschedule(settings: settings)
                    _ = BatteryStore.currentLevel()
                    WidgetCenter.shared.reloadTimelines(ofKind: "ZainClockWidget")
                }
        }
    }
}
