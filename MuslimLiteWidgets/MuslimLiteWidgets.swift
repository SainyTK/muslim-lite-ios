import SwiftUI
import WidgetKit

struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let schedule: PrayerScheduleSnapshot
    let appearance: AppearanceStyle
}

struct PrayerWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerWidgetEntry {
        PrayerWidgetEntry(
            date: Date(),
            schedule: .previewBangkok,
            appearance: .softNature
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerWidgetEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerWidgetEntry>) -> Void) {
        let current = entry()
        let refreshDate = current.schedule.nextPrayer(after: Date())?.date
            ?? Calendar.current.date(byAdding: .hour, value: 1, to: Date())
            ?? Date()

        completion(Timeline(entries: [current], policy: .after(refreshDate)))
    }

    private func entry() -> PrayerWidgetEntry {
        PrayerWidgetEntry(
            date: Date(),
            schedule: WidgetSharedState.loadSchedule() ?? .previewBangkok,
            appearance: WidgetSharedState.loadAppearance()
        )
    }
}

struct MuslimLiteWidgetsEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerWidgetEntry

    var body: some View {
        ZStack {
            widgetBackground

            switch family {
            case .systemMedium:
                MediumPrayerWidget(entry: entry)
            default:
                SmallPrayerWidget(entry: entry)
            }
        }
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    private var widgetBackground: some View {
        ZStack {
            entry.appearance.background
            Rectangle().fill(entry.appearance.heroSurface)
        }
    }
}

struct SmallPrayerWidget: View {
    let entry: PrayerWidgetEntry

    private var nextPrayer: PrayerTimeSnapshot? {
        entry.schedule.nextPrayer(after: entry.date)
    }

    private var upcomingPrayers: [PrayerTimeSnapshot] {
        entry.schedule.displayPrayers
            .filter { $0.name != nextPrayer?.name }
            .prefix(3)
            .map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Muslim Lite")
                .font(.caption.weight(.semibold))
                .foregroundStyle(entry.appearance.secondaryText)

            if let nextPrayer {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next Prayer")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(entry.appearance.secondaryText)

                    Text(nextPrayer.name)
                        .font(.system(size: 27, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .foregroundStyle(entry.appearance.primaryText)

                    Text(formattedTime(nextPrayer.date))
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .foregroundStyle(entry.appearance.primaryText)
                }
            }

            Spacer(minLength: 0)

            VStack(spacing: 3) {
                ForEach(upcomingPrayers) { prayer in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(entry.appearance.tabTint)
                            .frame(width: 4, height: 4)

                        Text(prayer.name)
                            .font(.caption2.weight(.medium))
                            .lineLimit(1)
                            .foregroundStyle(entry.appearance.primaryText)

                        Spacer(minLength: 4)

                        Text(formattedTime(prayer.date))
                            .font(.caption2.monospacedDigit().weight(.medium))
                            .foregroundStyle(entry.appearance.secondaryText)
                    }
                }
            }
        }
        .padding(14)
    }

    private func formattedTime(_ date: Date) -> String {
        WidgetTimeFormatter.string(from: date, timeZone: entry.schedule.timeZone)
    }
}

struct MediumPrayerWidget: View {
    let entry: PrayerWidgetEntry

    private var prayers: [PrayerTimeSnapshot] {
        entry.schedule.displayPrayers
    }

    private var nextPrayerName: String? {
        entry.schedule.nextPrayer(after: entry.date)?.name
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Today")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(entry.appearance.primaryText)

                Spacer()

                Text(entry.schedule.locationName)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .foregroundStyle(entry.appearance.secondaryText)
            }

            HStack(spacing: 8) {
                ForEach(prayers) { prayer in
                    prayerColumn(prayer)
                }
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(entry.appearance.divider)
                        .frame(height: 4)

                    Capsule()
                        .fill(entry.appearance.tabTint)
                        .frame(width: progressWidth(in: proxy.size.width), height: 4)
                }
            }
            .frame(height: 4)
        }
        .padding(16)
    }

    private func prayerColumn(_ prayer: PrayerTimeSnapshot) -> some View {
        let isNext = prayer.name == nextPrayerName

        return VStack(spacing: 5) {
            Text(prayer.name)
                .font(.caption2.weight(isNext ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(isNext ? entry.appearance.primaryText : entry.appearance.secondaryText)

            Text(WidgetTimeFormatter.string(from: prayer.date, timeZone: entry.schedule.timeZone))
                .font(.caption.monospacedDigit().weight(isNext ? .semibold : .medium))
                .foregroundStyle(entry.appearance.primaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background {
            if isNext {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(entry.appearance.surface)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func progressWidth(in width: CGFloat) -> CGFloat {
        guard let nextPrayerName, let index = prayers.firstIndex(where: { $0.name == nextPrayerName }) else {
            return width
        }

        return width * CGFloat(index + 1) / CGFloat(max(prayers.count, 1))
    }
}

enum WidgetTimeFormatter {
    static func string(from date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }
}

@main
struct MuslimLiteWidgets: Widget {
    let kind = "MuslimLitePrayerTimes"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerWidgetProvider()) { entry in
            MuslimLiteWidgetsEntryView(entry: entry)
        }
        .configurationDisplayName("Prayer Times")
        .description("Shows today's Muslim Lite prayer times.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
