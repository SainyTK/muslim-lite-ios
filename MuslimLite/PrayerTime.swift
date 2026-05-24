import Adhan
import CoreLocation
import Foundation

struct PrayerTime: Identifiable {
    let id = UUID()
    let name: String
    let date: Date
}

struct PrayerSchedule {
    let locationName: String
    let coordinate: CLLocationCoordinate2D
    let times: [PrayerTime]
    let qiblaBearing: Double
}

enum PrayerCalculator {
    static func schedule(
        for coordinate: CLLocationCoordinate2D,
        on date: Date = Date(),
        locationName: String? = nil
    ) -> PrayerSchedule {
        let coordinates = Coordinates(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let dateComponents = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        var parameters = CalculationMethod.muslimWorldLeague.params
        parameters.madhab = .shafi

        guard let prayers = PrayerTimes(
            coordinates: coordinates,
            date: dateComponents,
            calculationParameters: parameters
        ) else {
            return PrayerSchedule(
                locationName: locationName ?? coordinate.formattedShort,
                coordinate: coordinate,
                times: [],
                qiblaBearing: qiblaBearing(from: coordinate)
            )
        }

        return PrayerSchedule(
            locationName: locationName ?? coordinate.formattedShort,
            coordinate: coordinate,
            times: [
                PrayerTime(name: "Fajr", date: prayers.fajr),
                PrayerTime(name: "Sunrise", date: prayers.sunrise),
                PrayerTime(name: "Dhuhr", date: prayers.dhuhr),
                PrayerTime(name: "Asr", date: prayers.asr),
                PrayerTime(name: "Maghrib", date: prayers.maghrib),
                PrayerTime(name: "Isha", date: prayers.isha)
            ],
            qiblaBearing: qiblaBearing(from: coordinate)
        )
    }

    static func qiblaBearing(from coordinate: CLLocationCoordinate2D) -> Double {
        let coordinates = Coordinates(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return Qibla(coordinates: coordinates).direction
    }
}

extension CLLocationCoordinate2D {
    var formattedShort: String {
        "\(String(format: "%.4f", latitude)), \(String(format: "%.4f", longitude))"
    }

    func isNear(_ other: CLLocationCoordinate2D) -> Bool {
        abs(latitude - other.latitude) < 0.0001 && abs(longitude - other.longitude) < 0.0001
    }
}
