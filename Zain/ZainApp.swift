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
                .preferredColorScheme(settings.autoTheme ? nil : .dark)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar_EG"))
                .task {
                    locationManager.onLocationUpdate = { latitude, longitude, city in
                        let changed = settings.updateDeviceLocation(
                            latitude: latitude,
                            longitude: longitude,
                            cityName: city
                        )
                        if changed {
                            NotificationScheduler.reschedule(settings: settings)
                        }
                    }
                    settings.onScheduleAffectingChange = {
                        NotificationScheduler.reschedule(settings: settings)
                    }
                    if settings.useDeviceLocation {
                        locationManager.requestLocation()
                    }
                    NotificationScheduler.reschedule(settings: settings)
                    BatteryStore.refreshAndStore()
                    WidgetCenter.shared.reloadTimelines(ofKind: "ZainClockWidget")
                }
        }
    }
}
