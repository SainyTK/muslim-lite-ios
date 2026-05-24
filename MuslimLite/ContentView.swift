import SwiftUI
import UIKit
import UserNotifications

struct ContentView: View {
    @StateObject private var model = LocationCompassModel()
    @AppStorage("appearanceStyle") private var appearanceStyle = AppearanceStyle.softNature.rawValue
    @AppStorage("notificationLeadMinutes") private var notificationLeadMinutes = 15
    @AppStorage("enabledPrayerNotifications") private var enabledPrayerNotifications = ""
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.english.rawValue
    @State private var selectedPage = AppPage.prayer

    init() {
        _model = StateObject(wrappedValue: LocationCompassModel())
        configureTabBarAppearance()
    }

    init(model: @autoclosure @escaping () -> LocationCompassModel) {
        _model = StateObject(wrappedValue: model())
        configureTabBarAppearance()
    }

    var body: some View {
        TabView(selection: $selectedPage) {
            NavigationStack {
                PrayerTimesView(
                    model: model,
                    appearance: appearance,
                    notificationLeadMinutes: notificationLeadMinutes,
                    enabledPrayerNotifications: $enabledPrayerNotifications
                )
                    .navigationTitle("")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackground(.hidden, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .principal) {
                            Text("Muslim Lite")
                                .font(.headline)
                                .foregroundStyle(appearance.primaryText)
                        }

                    }
            }
            .tabItem {
                Label("Prayer", systemImage: "clock")
            }
            .tag(AppPage.prayer)

            NavigationStack {
                QiblaView(model: model, appearance: appearance)
                    .navigationTitle("")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackground(.hidden, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .principal) {
                            Text("Qibla")
                                .font(.headline)
                                .foregroundStyle(appearance.primaryText)
                        }
                    }
            }
            .tabItem {
                Label("Qibla", systemImage: "location.north.line")
            }
            .tag(AppPage.qibla)

            NavigationStack {
                SettingsView(
                    appearance: appearance,
                    appearanceSelection: $appearanceStyle,
                    notificationLeadMinutes: $notificationLeadMinutes,
                    enabledPrayerNotifications: $enabledPrayerNotifications,
                    languageSelection: $appLanguage
                )
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape")
            }
            .tag(AppPage.settings)
        }
        .tint(appearance.tabTint)
        .toolbarBackground(appearance.tabBarBackground, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .contentShape(Rectangle())
        .simultaneousGesture(pageSwipeGesture)
        .onChange(of: model.schedule?.notificationIdentity) {
            PrayerNotificationScheduler.schedule(
                prayers: model.schedule?.times ?? [],
                enabledPrayerNames: PrayerNotificationSelection.names(from: enabledPrayerNotifications),
                leadMinutes: notificationLeadMinutes
            )
        }
        .onChange(of: notificationLeadMinutes) {
            PrayerNotificationScheduler.schedule(
                prayers: model.schedule?.times ?? [],
                enabledPrayerNames: PrayerNotificationSelection.names(from: enabledPrayerNotifications),
                leadMinutes: notificationLeadMinutes
            )
        }
        .onChange(of: enabledPrayerNotifications) {
            PrayerNotificationScheduler.schedule(
                prayers: model.schedule?.times ?? [],
                enabledPrayerNames: PrayerNotificationSelection.names(from: enabledPrayerNotifications),
                leadMinutes: notificationLeadMinutes
            )
        }
    }

    private var appearance: AppearanceStyle {
        AppearanceStyle(rawValue: appearanceStyle) ?? .softNature
    }

    private func configureTabBarAppearance() {
        let standardAppearance = UITabBarAppearance()
        standardAppearance.configureWithTransparentBackground()
        standardAppearance.stackedLayoutAppearance.normal.iconColor = .white
        standardAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.white]

        let tabBar = UITabBar.appearance()
        tabBar.unselectedItemTintColor = .white
        tabBar.standardAppearance = standardAppearance
        tabBar.scrollEdgeAppearance = standardAppearance
    }

    private var pageSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 30, coordinateSpace: .local)
            .onEnded { value in
                let horizontal = value.translation.width
                let vertical = value.translation.height

                guard abs(horizontal) > abs(vertical), abs(horizontal) > 44 else {
                    return
                }

                withAnimation(.easeOut(duration: 0.18)) {
                    selectedPage = horizontal < 0 ? selectedPage.next : selectedPage.previous
                }
            }
    }
}

private enum AppPage: Hashable {
    case prayer
    case qibla
    case settings

    var next: AppPage {
        switch self {
        case .prayer: .qibla
        case .qibla: .settings
        case .settings: .settings
        }
    }

    var previous: AppPage {
        switch self {
        case .prayer: .prayer
        case .qibla: .prayer
        case .settings: .qibla
        }
    }
}

private struct PrayerTimesView: View {
    @ObservedObject var model: LocationCompassModel
    let appearance: AppearanceStyle
    let notificationLeadMinutes: Int
    @Binding var enabledPrayerNotifications: String

    private var prayerTimes: [PrayerTime] {
        model.schedule?.times.filter { $0.name != "Sunrise" } ?? []
    }

    private var nextPrayer: UpcomingPrayer? {
        let now = Date()
        if let prayer = prayerTimes.first(where: { $0.date >= now }) {
            return UpcomingPrayer(name: prayer.name, date: prayer.date)
        }

        guard
            let firstPrayer = prayerTimes.first,
            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: firstPrayer.date)
        else {
            return nil
        }

        return UpcomingPrayer(name: firstPrayer.name, date: tomorrow)
    }

    var body: some View {
        ZStack {
            appearance.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                if let schedule = model.schedule {
                    Text(schedule.locationName)
                        .font(.subheadline)
                        .foregroundStyle(appearance.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if let nextPrayer {
                        nextPrayerCard(nextPrayer)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Today")
                            .font(.headline)
                            .foregroundStyle(appearance.primaryText)

                        VStack(spacing: 0) {
                            ForEach(prayerTimes) { prayer in
                                prayerRow(prayer)

                                if prayer.id != prayerTimes.last?.id {
                                    Divider()
                                        .overlay(appearance.divider)
                                        .padding(.leading, 4)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(appearance.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                } else {
                    permissionState
                }
            }
            .padding(20)
            .padding(.bottom, 120)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func nextPrayerCard(_ prayer: UpcomingPrayer) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Next Prayer")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(appearance.secondaryText)

            HStack(alignment: .lastTextBaseline) {
                Text(prayer.name)
                    .font(.system(size: 42, weight: .semibold, design: .rounded))
                    .foregroundStyle(appearance.primaryText)
                    .minimumScaleFactor(0.8)

                Spacer()

                Text(formattedTime(prayer.date))
                    .font(.title2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(appearance.primaryText)
            }

            Text(countdownText(to: prayer.date))
                .font(.callout)
                .foregroundStyle(appearance.secondaryText)
        }
        .padding(20)
        .background(appearance.heroSurface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(appearance.border, lineWidth: 1)
        }
    }

    private func prayerRow(_ prayer: PrayerTime) -> some View {
        let isNext = prayer.name == nextPrayer?.name
        let isNotificationEnabled = PrayerNotificationSelection
            .names(from: enabledPrayerNotifications)
            .contains(prayer.name)

        return HStack(spacing: 12) {
            Circle()
                .fill(isNext ? appearance.primaryText : .clear)
                .frame(width: 7, height: 7)
                .overlay {
                    Circle().stroke(appearance.secondaryText.opacity(0.35), lineWidth: isNext ? 0 : 1)
                }

            Text(prayer.name)
                .font(.body.weight(isNext ? .semibold : .regular))
                .foregroundStyle(appearance.primaryText)

            Spacer()

            Text(formattedTime(prayer.date))
                .font(.body.monospacedDigit().weight(isNext ? .semibold : .regular))
                .foregroundStyle(isNext ? appearance.primaryText : appearance.secondaryText)

            Button {
                toggleNotification(for: prayer)
            } label: {
                Image(systemName: isNotificationEnabled ? "bell.fill" : "bell")
                    .font(.body.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(isNotificationEnabled ? appearance.primaryText : appearance.secondaryText)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(isNotificationEnabled ? "Disable" : "Enable") \(prayer.name) notification")
        }
        .padding(.vertical, 12)
    }

    private func toggleNotification(for prayer: PrayerTime) {
        Task {
            let isAllowed = await PrayerNotificationScheduler.requestAuthorization()
            guard isAllowed else { return }

            var names = PrayerNotificationSelection.names(from: enabledPrayerNotifications)
            if names.contains(prayer.name) {
                names.remove(prayer.name)
            } else {
                names.insert(prayer.name)
            }

            enabledPrayerNotifications = PrayerNotificationSelection.storageValue(from: names)
            PrayerNotificationScheduler.schedule(
                prayers: model.schedule?.times ?? [],
                enabledPrayerNames: names,
                leadMinutes: notificationLeadMinutes
            )
        }
    }

    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.timeZone = model.schedule?.timeZone ?? .current
        return formatter.string(from: date)
    }

    private var permissionState: some View {
        VStack(spacing: 16) {
            Image(systemName: "location.circle")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(appearance.primaryText)

            VStack(spacing: 8) {
                Text("Prayer Times")
                    .font(.title2.bold())
                    .foregroundStyle(appearance.primaryText)

                Text(model.message)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(appearance.secondaryText)
            }

            Button("Use Current Location") {
                model.requestAccess()
            }
            .buttonStyle(.borderedProminent)
            .tint(appearance.buttonTint)
            .foregroundStyle(appearance.buttonText)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(appearance.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func countdownText(to date: Date) -> String {
        let interval = max(0, Int(date.timeIntervalSince(Date())))
        let hours = interval / 3600
        let minutes = (interval % 3600) / 60

        if hours == 0 {
            return "in \(minutes)m"
        }

        return "in \(hours)h \(minutes)m"
    }
}

private struct UpcomingPrayer {
    let name: String
    let date: Date
}

private struct QiblaView: View {
    @ObservedObject var model: LocationCompassModel
    let appearance: AppearanceStyle

    var body: some View {
        ZStack {
            appearance.background.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer(minLength: 16)

                compass

                VStack(spacing: 6) {
                    Text(model.qiblaTurnInstruction)
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(appearance.primaryText)

                    Text("\(Int(model.schedule?.qiblaBearing.rounded() ?? 0))° Qibla direction")
                        .font(.headline)
                        .foregroundStyle(appearance.secondaryText)
                }

                if model.schedule == nil {
                    Button("Use Current Location") {
                        model.requestAccess()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(appearance.buttonTint)
                    .foregroundStyle(appearance.buttonText)

                    Text(model.message)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(appearance.secondaryText)
                        .padding(.horizontal)
                }

                Spacer()
            }
            .padding(24)
            .padding(.bottom, 96)
        }
    }

    private var compass: some View {
        ZStack {
            Circle()
                .fill(appearance.heroSurface)
                .frame(width: 250, height: 250)
                .overlay {
                    Circle().stroke(appearance.border, lineWidth: 1)
                }
                .overlay {
                    Circle()
                        .stroke(Color(red: 0.08, green: 0.84, blue: 0.48).opacity(model.isFacingQibla ? 0.9 : 0), lineWidth: 8)
                        .blur(radius: model.isFacingQibla ? 7 : 0)
                }
                .overlay {
                    Circle()
                        .stroke(Color(red: 0.08, green: 0.84, blue: 0.48).opacity(model.isFacingQibla ? 0.95 : 0), lineWidth: 3)
                }

            ForEach(0..<12) { index in
                Capsule()
                    .fill(index % 3 == 0 ? appearance.primaryText : appearance.secondaryText)
                    .frame(width: 3, height: index % 3 == 0 ? 18 : 10)
                    .offset(y: -105)
                    .rotationEffect(.degrees(Double(index) * 30))
            }

            Image(systemName: "location.north.fill")
                .font(.system(size: 86, weight: .medium))
                .foregroundStyle(appearance.primaryText)
                .rotationEffect(.degrees(model.qiblaOffset))

            KaabaCompassMarker(angle: model.qiblaOffset)
        }
        .accessibilityLabel("Qibla compass")
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: model.isFacingQibla)
    }
}

private struct KaabaCompassMarker: View {
    let angle: Double

    var body: some View {
        Image("KaabaMarker")
            .resizable()
            .scaledToFit()
            .frame(width: 42, height: 42)
            .rotationEffect(.degrees(-angle))
            .offset(y: -153)
            .rotationEffect(.degrees(angle))
    }
}

private struct SettingsView: View {
    let appearance: AppearanceStyle
    @Binding var appearanceSelection: String
    @Binding var notificationLeadMinutes: Int
    @Binding var enabledPrayerNotifications: String
    @Binding var languageSelection: String

    private let leadMinuteOptions = [0, 5, 10, 15, 20, 30, 45, 60]

    var body: some View {
        ZStack {
            appearance.background.ignoresSafeArea()

            List {
                Section("Notifications") {
                    Picker("Alert time", selection: $notificationLeadMinutes) {
                        ForEach(leadMinuteOptions, id: \.self) { minutes in
                            Text(notificationLeadTitle(minutes)).tag(minutes)
                        }
                    }

                    NavigationLink {
                        PrayerNotificationSettingsView(enabledPrayerNotifications: $enabledPrayerNotifications)
                    } label: {
                        HStack {
                            Label("Prayer alerts", systemImage: "bell")
                            Spacer()
                            Text(notificationSummary)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Background") {
                    ForEach(AppearanceStyle.allCases) { style in
                        Button {
                            appearanceSelection = style.rawValue
                        } label: {
                            HStack(spacing: 14) {
                                wallpaperImage(named: style.wallpaperName)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 44, height: 58)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(style.border, lineWidth: 1)
                                    }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(style.title)
                                        .foregroundStyle(.primary)
                                    Text(style.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                if appearanceSelection == style.rawValue {
                                    Image(systemName: "checkmark")
                                        .fontWeight(.semibold)
                                }
                            }
                        }
                    }
                }

                Section("Language") {
                    Picker("Language", selection: $languageSelection) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.title).tag(language.rawValue)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
    }

    private var notificationSummary: String {
        let count = PrayerNotificationSelection.names(from: enabledPrayerNotifications).count
        return count == 0 ? "Off" : "\(count) on"
    }

    private func notificationLeadTitle(_ minutes: Int) -> String {
        minutes == 0 ? "At prayer time" : "\(minutes) minutes before"
    }
}

private struct PrayerNotificationSettingsView: View {
    @Binding var enabledPrayerNotifications: String

    var body: some View {
        List {
            Section("Prayer alerts") {
                ForEach(PrayerNotificationSelection.prayerNames, id: \.self) { prayerName in
                    Toggle(prayerName, isOn: binding(for: prayerName))
                }
            }
        }
        .navigationTitle("Prayer Alerts")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func binding(for prayerName: String) -> Binding<Bool> {
        Binding {
            PrayerNotificationSelection.names(from: enabledPrayerNotifications).contains(prayerName)
        } set: { isEnabled in
            Task {
                if isEnabled {
                    let isAllowed = await PrayerNotificationScheduler.requestAuthorization()
                    guard isAllowed else { return }
                }

                var names = PrayerNotificationSelection.names(from: enabledPrayerNotifications)
                if isEnabled {
                    names.insert(prayerName)
                } else {
                    names.remove(prayerName)
                }
                enabledPrayerNotifications = PrayerNotificationSelection.storageValue(from: names)
            }
        }
    }
}

private enum AppearanceStyle: String, CaseIterable, Identifiable {
    case pureNative
    case softNature
    case premiumCalm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pureNative: "Pure Native"
        case .softNature: "Soft Nature"
        case .premiumCalm: "Premium Calm"
        }
    }

    var description: String {
        switch self {
        case .pureNative: "Warm cream minimal"
        case .softNature: "Sunrise forest palette"
        case .premiumCalm: "Night forest palette"
        }
    }

    var wallpaperName: String {
        switch self {
        case .pureNative: "wallpaper-pure-native"
        case .softNature: "wallpaper-soft-nature"
        case .premiumCalm: "wallpaper-premium-calm"
        }
    }

    var primaryText: Color {
        switch self {
        case .pureNative: Color(red: 0.18, green: 0.15, blue: 0.10)
        case .softNature: Color(red: 0.12, green: 0.16, blue: 0.08)
        case .premiumCalm: Color(red: 0.92, green: 0.98, blue: 0.96)
        }
    }

    var secondaryText: Color {
        switch self {
        case .pureNative: Color(red: 0.33, green: 0.28, blue: 0.20).opacity(0.72)
        case .softNature: Color(red: 0.16, green: 0.22, blue: 0.11).opacity(0.72)
        case .premiumCalm: Color(red: 0.78, green: 0.90, blue: 0.89).opacity(0.76)
        }
    }

    var divider: Color {
        switch self {
        case .pureNative: Color(red: 0.45, green: 0.34, blue: 0.18).opacity(0.12)
        case .softNature: Color(red: 0.20, green: 0.30, blue: 0.12).opacity(0.16)
        case .premiumCalm: Color(red: 0.66, green: 0.86, blue: 0.84).opacity(0.18)
        }
    }

    var border: Color {
        switch self {
        case .pureNative: Color(red: 0.55, green: 0.42, blue: 0.22).opacity(0.14)
        case .softNature: Color(red: 0.20, green: 0.30, blue: 0.12).opacity(0.22)
        case .premiumCalm: Color(red: 0.68, green: 0.92, blue: 0.91).opacity(0.22)
        }
    }

    var tabTint: Color {
        switch self {
        case .pureNative: Color(red: 0.28, green: 0.22, blue: 0.13)
        case .softNature: Color(red: 0.78, green: 0.39, blue: 0.08)
        case .premiumCalm: Color(red: 0.90, green: 1.00, blue: 0.98)
        }
    }

    var buttonTint: Color {
        switch self {
        case .pureNative: Color(red: 0.37, green: 0.27, blue: 0.15)
        case .softNature: Color(red: 0.28, green: 0.35, blue: 0.12)
        case .premiumCalm: Color(red: 0.77, green: 0.95, blue: 0.93)
        }
    }

    var buttonText: Color {
        switch self {
        case .premiumCalm: Color(red: 0.02, green: 0.09, blue: 0.10)
        default: .white
        }
    }

    var tabBarBackground: some ShapeStyle {
        switch self {
        case .pureNative:
            return AnyShapeStyle(Color(red: 1.00, green: 0.97, blue: 0.90).opacity(0.86))
        case .softNature:
            return AnyShapeStyle(Color(red: 1.00, green: 0.88, blue: 0.58).opacity(0.88))
        case .premiumCalm:
            return AnyShapeStyle(Color(red: 0.02, green: 0.10, blue: 0.11).opacity(0.86))
        }
    }

    var surface: some ShapeStyle {
        switch self {
        case .pureNative:
            return AnyShapeStyle(Color(red: 1.00, green: 0.97, blue: 0.90).opacity(0.88))
        case .softNature:
            return AnyShapeStyle(Color(red: 0.98, green: 0.88, blue: 0.68).opacity(0.58))
        case .premiumCalm:
            return AnyShapeStyle(Color(red: 0.03, green: 0.12, blue: 0.13).opacity(0.70))
        }
    }

    var heroSurface: some ShapeStyle {
        switch self {
        case .pureNative:
            return AnyShapeStyle(Color(red: 1.00, green: 0.98, blue: 0.93).opacity(0.92))
        case .softNature:
            return AnyShapeStyle(Color(red: 0.98, green: 0.74, blue: 0.36).opacity(0.42))
        case .premiumCalm:
            return AnyShapeStyle(Color(red: 0.04, green: 0.16, blue: 0.18).opacity(0.78))
        }
    }

    var overlayColors: [Color] {
        switch self {
        case .pureNative:
            [
                Color(red: 1.00, green: 0.97, blue: 0.90).opacity(0.52),
                Color(red: 0.98, green: 0.91, blue: 0.76).opacity(0.18)
            ]
        case .softNature:
            [
                Color(red: 1.00, green: 0.82, blue: 0.48).opacity(0.22),
                Color(red: 0.18, green: 0.25, blue: 0.10).opacity(0.28)
            ]
        case .premiumCalm:
            [
                Color(red: 0.01, green: 0.06, blue: 0.08).opacity(0.34),
                Color(red: 0.00, green: 0.03, blue: 0.04).opacity(0.58)
            ]
        }
    }

    @ViewBuilder
    var background: some View {
        GeometryReader { proxy in
            wallpaperImage(named: wallpaperName)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: overlayColors,
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
    }
}

private enum AppLanguage: String, CaseIterable, Identifiable {
    case english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .english: "English"
        }
    }
}

private enum PrayerNotificationSelection {
    static let prayerNames = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

    static func names(from storageValue: String) -> Set<String> {
        Set(
            storageValue
                .split(separator: ",")
                .map(String.init)
                .filter { prayerNames.contains($0) }
        )
    }

    static func storageValue(from names: Set<String>) -> String {
        prayerNames
            .filter { names.contains($0) }
            .joined(separator: ",")
    }
}

private enum PrayerNotificationScheduler {
    private static let identifierPrefix = "prayer-notification-"

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    static func schedule(prayers: [PrayerTime], enabledPrayerNames: Set<String>, leadMinutes: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: PrayerNotificationSelection.prayerNames.map(identifier))

        guard !enabledPrayerNames.isEmpty else { return }

        Task {
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }

            let calendar = Calendar.current
            let now = Date()

            for prayer in prayers where enabledPrayerNames.contains(prayer.name) {
                let alertDate = calendar.date(byAdding: .minute, value: -leadMinutes, to: prayer.date) ?? prayer.date
                guard alertDate > now else { continue }

                let content = UNMutableNotificationContent()
                content.title = "\(prayer.name) prayer"
                content.body = leadMinutes == 0 ? "It is time for \(prayer.name)." : "\(prayer.name) is in \(leadMinutes) minutes."
                content.sound = .default

                let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: alertDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(identifier: identifier(for: prayer.name), content: content, trigger: trigger)

                do {
                    try await center.add(request)
                } catch {
                    continue
                }
            }
        }
    }

    private static func identifier(for prayerName: String) -> String {
        identifierPrefix + prayerName.lowercased()
    }
}

private extension PrayerSchedule {
    var notificationIdentity: String {
        let timeValues = times.map { "\($0.name)-\(Int($0.date.timeIntervalSince1970))" }.joined(separator: "|")
        return "\(locationName)|\(timeZone.identifier)|\(timeValues)"
    }
}

private extension UIImage {
    static func wallpaper(named name: String) -> UIImage? {
        if let image = UIImage(named: name) {
            return image
        }

        let path = Bundle.main.path(forResource: name, ofType: "png")
            ?? Bundle.main.path(forResource: name, ofType: "png", inDirectory: "Wallpapers")

        guard let path else {
            return nil
        }

        return UIImage(contentsOfFile: path)
    }
}

private func wallpaperImage(named name: String) -> Image {
    if let image = UIImage.wallpaper(named: name) {
        return Image(uiImage: image)
    }

    return Image(systemName: "photo")
}

#Preview("Prayer Times") {
    ContentView(model: .preview(
        schedule: .previewBangkok,
        heading: 276,
        message: "Showing times for Bangkok, Thailand."
    ))
}

#Preview("Location Prompt") {
    ContentView(model: .preview(
        schedule: nil,
        message: "Use current location to show prayer times and Qibla."
    ))
}
