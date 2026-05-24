import CoreLocation
import Foundation

@MainActor
final class LocationCompassModel: NSObject, ObservableObject {
    @Published var schedule: PrayerSchedule?
    @Published var heading: Double = 0
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var message = "Use current location to show prayer times and Qibla."

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.headingFilter = 1
        authorizationStatus = manager.authorizationStatus

        if authorizationStatus.allowsLocationUse {
            start()
        }
    }

    var qiblaOffset: Double {
        guard let schedule else { return 0 }
        return schedule.qiblaBearing - heading
    }

    var normalizedQiblaOffset: Double {
        let offset = (qiblaOffset + 540).truncatingRemainder(dividingBy: 360) - 180
        return offset == -180 ? 180 : offset
    }

    var isFacingQibla: Bool {
        abs(normalizedQiblaOffset) <= 8
    }

    var qiblaTurnInstruction: String {
        guard schedule != nil else { return "Find Qibla" }
        if isFacingQibla {
            return "You're facing Qibla"
        }
        return normalizedQiblaOffset > 0 ? "Turn to your right" : "Turn to your left"
    }

    func requestAccess() {
        if authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            start()
        }
    }

    private func start() {
        guard authorizationStatus.allowsLocationUse else {
            message = "Location permission needed."
            return
        }

        manager.requestLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        } else {
            message = "Compass not available on this device."
        }
    }
}

extension LocationCompassModel: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
            if authorizationStatus.allowsLocationUse {
                start()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            let coordinate = location.coordinate
            schedule = PrayerCalculator.schedule(for: coordinate)
            message = "Showing times for \(schedule?.locationName ?? "current location")."
            await updateLocationName(for: location)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        Task { @MainActor in
            heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            message = error.localizedDescription
        }
    }

    private func updateLocationName(for location: CLLocation) async {
        let fallbackName = location.coordinate.approximateLocationName

        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(
                location,
                preferredLocale: Locale(identifier: "en_US")
            )

            guard
                let coordinate = schedule?.coordinate,
                coordinate.isNear(location.coordinate),
                let locationName = placemarks.first?.displayName ?? fallbackName
            else {
                return
            }

            schedule = PrayerCalculator.schedule(for: location.coordinate, locationName: locationName)
            message = "Showing times for \(locationName)."
        } catch {
            if let fallbackName {
                schedule = PrayerCalculator.schedule(for: location.coordinate, locationName: fallbackName)
                message = "Showing times for \(fallbackName)."
            }
        }
    }
}

private extension CLAuthorizationStatus {
    var allowsLocationUse: Bool {
        #if os(iOS)
        self == .authorizedWhenInUse || self == .authorizedAlways
        #else
        self == .authorizedAlways
        #endif
    }
}

private extension CLPlacemark {
    var displayName: String? {
        let city = locality ?? subAdministrativeArea ?? administrativeArea
        let area = subLocality ?? name

        if let area, let city, area != city {
            return "\(area), \(city)"
        }

        if let city, let country, city != country {
            return "\(city), \(country)"
        }

        if let city {
            return city
        }

        if let name {
            return name
        }

        return country
    }
}

private extension CLLocationCoordinate2D {
    var approximateLocationName: String? {
        if (13.45...14.15).contains(latitude), (100.25...100.95).contains(longitude) {
            return "Bangkok, Thailand"
        }

        return nil
    }
}
