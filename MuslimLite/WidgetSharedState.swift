import Foundation
import CoreLocation

enum WidgetSharedState {
    static let appGroupIdentifier = "group.com.sainytk.MuslimLite"
    static let appearanceKey = "appearanceStyle"
    private static let scheduleKey = "prayerScheduleSnapshot"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }

    static func saveAppearance(_ appearance: AppearanceStyle) {
        defaults.set(appearance.rawValue, forKey: appearanceKey)
    }

    static func loadAppearance() -> AppearanceStyle {
        let rawValue = defaults.string(forKey: appearanceKey)
            ?? UserDefaults.standard.string(forKey: appearanceKey)
            ?? AppearanceStyle.softNature.rawValue
        return AppearanceStyle(rawValue: rawValue) ?? .softNature
    }

    static func saveSchedule(_ schedule: PrayerSchedule) {
        let snapshot = PrayerScheduleSnapshot(schedule: schedule)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: scheduleKey)
    }

    static func loadSchedule() -> PrayerScheduleSnapshot? {
        guard let data = defaults.data(forKey: scheduleKey) else { return nil }
        return try? JSONDecoder().decode(PrayerScheduleSnapshot.self, from: data)
    }
}

struct PrayerScheduleSnapshot: Codable {
    let locationName: String
    let latitude: Double
    let longitude: Double
    let timeZoneIdentifier: String
    let prayers: [PrayerTimeSnapshot]

    init(schedule: PrayerSchedule) {
        locationName = schedule.locationName
        latitude = schedule.coordinate.latitude
        longitude = schedule.coordinate.longitude
        timeZoneIdentifier = schedule.timeZone.identifier
        prayers = schedule.times.map { PrayerTimeSnapshot(name: $0.name, date: $0.date) }
    }

    static var previewBangkok: PrayerScheduleSnapshot {
        PrayerScheduleSnapshot(schedule: .previewBangkok)
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }

    var displayPrayers: [PrayerTimeSnapshot] {
        prayers.filter { $0.name != "Sunrise" }
    }

    func nextPrayer(after date: Date = Date()) -> PrayerTimeSnapshot? {
        if let prayer = displayPrayers.first(where: { $0.date >= date }) {
            return prayer
        }

        guard
            let firstPrayer = displayPrayers.first,
            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: firstPrayer.date)
        else {
            return nil
        }

        return PrayerTimeSnapshot(name: firstPrayer.name, date: tomorrow)
    }
}

struct PrayerTimeSnapshot: Codable, Identifiable {
    var id: String { name }
    let name: String
    let date: Date
}
