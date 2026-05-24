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
    let timeZone: TimeZone

    static var previewBangkok: PrayerSchedule {
        let coordinate = CLLocationCoordinate2D(latitude: 13.7563, longitude: 100.5018)
        let calendar = Calendar(identifier: .gregorian)
        let startOfDay = calendar.startOfDay(for: Date())

        func time(_ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: startOfDay) ?? startOfDay
        }

        return PrayerSchedule(
            locationName: "Bangkok, Thailand",
            coordinate: coordinate,
            times: [
                PrayerTime(name: "Fajr", date: time(4, 36)),
                PrayerTime(name: "Sunrise", date: time(5, 52)),
                PrayerTime(name: "Dhuhr", date: time(12, 15)),
                PrayerTime(name: "Asr", date: time(15, 34)),
                PrayerTime(name: "Maghrib", date: time(18, 37)),
                PrayerTime(name: "Isha", date: time(19, 49))
            ],
            qiblaBearing: 286,
            timeZone: TimeZone(identifier: "Asia/Bangkok") ?? .current
        )
    }
}

enum PrayerCalculator {
    static func schedule(
        for coordinate: CLLocationCoordinate2D,
        on date: Date = Date(),
        locationName: String? = nil,
        timeZone: TimeZone = .current
    ) -> PrayerSchedule {
        let coordinates = Coordinates(latitude: coordinate.latitude, longitude: coordinate.longitude)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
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
                qiblaBearing: qiblaBearing(from: coordinate),
                timeZone: timeZone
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
            qiblaBearing: qiblaBearing(from: coordinate),
            timeZone: timeZone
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
