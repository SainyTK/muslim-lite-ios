import SwiftUI
import UIKit
import UserNotifications
import WidgetKit

struct ContentView: View {
    @StateObject private var model = LocationCompassModel()
    @AppStorage(WidgetSharedState.appearanceKey, store: WidgetSharedState.defaults) private var appearanceStyle = AppearanceStyle.softNature.rawValue
    @AppStorage("notificationLeadMinutes") private var notificationLeadMinutes = 15
    @AppStorage("enabledPrayerNotifications") private var enabledPrayerNotifications = ""
    @AppStorage("isPrePrayerNotificationEnabled") private var isPrePrayerNotificationEnabled = true
    @AppStorage("isPrayerTimeNotificationEnabled") private var isPrayerTimeNotificationEnabled = true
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
        GeometryReader { proxy in
            if proxy.size.width >= 760 {
                regularRoot
            } else {
                compactRoot
            }
        }
        .id(appearanceStyle)
        .tint(appearance.tabTint)
        .toolbarBackground(.hidden, for: .tabBar)
        .onAppear {
            configureTabBarAppearance(for: appearance)
            WidgetSharedState.saveAppearance(appearance)
            if let schedule = model.schedule {
                WidgetSharedState.saveSchedule(schedule)
            }
        }
        .onChange(of: appearanceStyle) { _, newAppearanceStyle in
            let newAppearance = AppearanceStyle(rawValue: newAppearanceStyle) ?? .softNature
            configureTabBarAppearance(for: newAppearance)
            WidgetSharedState.saveAppearance(newAppearance)
            WidgetCenter.shared.reloadAllTimelines()
        }
        .contentShape(Rectangle())
        .simultaneousGesture(pageSwipeGesture)
        .onChange(of: model.schedule?.notificationIdentity) {
            if let schedule = model.schedule {
                WidgetSharedState.saveSchedule(schedule)
                WidgetCenter.shared.reloadAllTimelines()
            }
            scheduleNotifications()
        }
        .onChange(of: notificationLeadMinutes) {
            scheduleNotifications()
        }
        .onChange(of: enabledPrayerNotifications) {
            scheduleNotifications()
        }
        .onChange(of: isPrePrayerNotificationEnabled) {
            scheduleNotifications()
        }
        .onChange(of: isPrayerTimeNotificationEnabled) {
            scheduleNotifications()
        }
    }

    private var compactRoot: some View {
        TabView(selection: $selectedPage) {
            NavigationStack {
                PrayerTimesView(
                    model: model,
                    appearance: appearance,
                    notificationLeadMinutes: notificationLeadMinutes,
                    enabledPrayerNotifications: $enabledPrayerNotifications,
                    isPrePrayerNotificationEnabled: isPrePrayerNotificationEnabled,
                    isPrayerTimeNotificationEnabled: isPrayerTimeNotificationEnabled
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
                    isPrePrayerNotificationEnabled: $isPrePrayerNotificationEnabled,
                    isPrayerTimeNotificationEnabled: $isPrayerTimeNotificationEnabled,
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
    }

    private var regularRoot: some View {
        ZStack {
            appearance.background.ignoresSafeArea()

            HStack(spacing: 0) {
                sidebar

                Divider()
                    .overlay(appearance.divider)

                NavigationStack {
                    pageContent
                        .navigationTitle("")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbarBackground(.hidden, for: .navigationBar)
                        .toolbar {
                            ToolbarItem(placement: .principal) {
                                Text(selectedPage.title)
                                    .font(.headline)
                                    .foregroundStyle(appearance.primaryText)
                            }
                        }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Muslim Lite")
                .font(.title2.bold())
                .foregroundStyle(appearance.primaryText)
                .padding(.bottom, 10)

            ForEach(AppPage.allCases, id: \.self) { page in
                Button {
                    selectedPage = page
                } label: {
                    Label(page.title, systemImage: page.systemImage)
                        .font(.body.weight(selectedPage == page ? .semibold : .regular))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .foregroundStyle(selectedPage == page ? appearance.primaryText : appearance.secondaryText)
                        .background {
                            if selectedPage == page {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(appearance.surface)
                            }
                        }
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(18)
        .frame(width: 220, alignment: .topLeading)
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var pageContent: some View {
        switch selectedPage {
        case .prayer:
            PrayerTimesView(
                model: model,
                appearance: appearance,
                notificationLeadMinutes: notificationLeadMinutes,
                enabledPrayerNotifications: $enabledPrayerNotifications,
                isPrePrayerNotificationEnabled: isPrePrayerNotificationEnabled,
                isPrayerTimeNotificationEnabled: isPrayerTimeNotificationEnabled
            )
        case .qibla:
            QiblaView(model: model, appearance: appearance)
        case .settings:
            SettingsView(
                appearance: appearance,
                appearanceSelection: $appearanceStyle,
                notificationLeadMinutes: $notificationLeadMinutes,
                enabledPrayerNotifications: $enabledPrayerNotifications,
                isPrePrayerNotificationEnabled: $isPrePrayerNotificationEnabled,
                isPrayerTimeNotificationEnabled: $isPrayerTimeNotificationEnabled,
                languageSelection: $appLanguage
            )
        }
    }

    private func scheduleNotifications() {
        PrayerNotificationScheduler.schedule(
            prayers: model.schedule?.times ?? [],
            enabledPrayerNames: PrayerNotificationSelection.names(from: enabledPrayerNotifications),
            timeZone: model.schedule?.timeZone ?? .current,
            leadMinutes: notificationLeadMinutes,
            isPrePrayerNotificationEnabled: isPrePrayerNotificationEnabled,
            isPrayerTimeNotificationEnabled: isPrayerTimeNotificationEnabled
        )
    }

    private var appearance: AppearanceStyle {
        AppearanceStyle(rawValue: appearanceStyle) ?? .softNature
    }

    private func configureTabBarAppearance() {
        configureTabBarAppearance(for: appearance)
    }

    private func configureTabBarAppearance(for appearance: AppearanceStyle) {
        let standardAppearance = UITabBarAppearance()
        standardAppearance.configureWithTransparentBackground()
        standardAppearance.backgroundColor = .clear
        standardAppearance.backgroundEffect = nil
        standardAppearance.shadowColor = .clear
        standardAppearance.stackedLayoutAppearance.normal.iconColor = UIColor(appearance.tabUnselectedTint)
        standardAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor(appearance.tabUnselectedTint)]
        standardAppearance.stackedLayoutAppearance.selected.iconColor = UIColor(appearance.tabTint)
        standardAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(appearance.tabTint)]

        let tabBar = UITabBar.appearance()
        tabBar.unselectedItemTintColor = UIColor(appearance.tabUnselectedTint)
        tabBar.tintColor = UIColor(appearance.tabTint)
        tabBar.standardAppearance = standardAppearance
        tabBar.scrollEdgeAppearance = standardAppearance

        updateVisibleTabBars(with: standardAppearance, appearance: appearance)
    }

    private func updateVisibleTabBars(with standardAppearance: UITabBarAppearance, appearance: AppearanceStyle) {
        updateVisibleTabBarsNow(with: standardAppearance, appearance: appearance)
        DispatchQueue.main.async {
            updateVisibleTabBarsNow(with: standardAppearance, appearance: appearance)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            updateVisibleTabBarsNow(with: standardAppearance, appearance: appearance)
        }
    }

    private func updateVisibleTabBarsNow(with standardAppearance: UITabBarAppearance, appearance: AppearanceStyle) {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .compactMap(\.rootViewController)
            .forEach { updateTabBars(in: $0, with: standardAppearance, appearance: appearance) }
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

private enum AppPage: Hashable, CaseIterable {
    case prayer
    case qibla
    case settings

    var title: String {
        switch self {
        case .prayer: "Prayer"
        case .qibla: "Qibla"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .prayer: "clock"
        case .qibla: "location.north.line"
        case .settings: "gearshape"
        }
    }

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

private func updateTabBars(
    in viewController: UIViewController,
    with standardAppearance: UITabBarAppearance,
    appearance: AppearanceStyle
) {
    if let tabBarController = viewController as? UITabBarController {
        let tabBar = tabBarController.tabBar
        tabBar.unselectedItemTintColor = UIColor(appearance.tabUnselectedTint)
        tabBar.tintColor = UIColor(appearance.tabTint)
        tabBar.standardAppearance = standardAppearance
        tabBar.scrollEdgeAppearance = standardAppearance
    }

    viewController.children.forEach {
        updateTabBars(in: $0, with: standardAppearance, appearance: appearance)
    }

    if let presentedViewController = viewController.presentedViewController {
        updateTabBars(in: presentedViewController, with: standardAppearance, appearance: appearance)
    }
}

private struct PrayerTimesView: View {
    @ObservedObject var model: LocationCompassModel
    let appearance: AppearanceStyle
    let notificationLeadMinutes: Int
    @Binding var enabledPrayerNotifications: String
    let isPrePrayerNotificationEnabled: Bool
    let isPrayerTimeNotificationEnabled: Bool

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

            GeometryReader { proxy in
                ScrollView {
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
                    .padding(.bottom, proxy.size.width >= 760 ? 32 : 120)
                    .frame(maxWidth: proxy.size.width >= 760 ? 620 : .infinity, alignment: .topLeading)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
                }
                .scrollIndicators(.hidden)
            }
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
                timeZone: model.schedule?.timeZone ?? .current,
                leadMinutes: notificationLeadMinutes,
                isPrePrayerNotificationEnabled: isPrePrayerNotificationEnabled,
                isPrayerTimeNotificationEnabled: isPrayerTimeNotificationEnabled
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

            GeometryReader { proxy in
                let compassSize = min(max(proxy.size.width * 0.42, 230), proxy.size.height * 0.45, 360)

                VStack(spacing: proxy.size.width >= 760 ? 34 : 30) {
                    Spacer(minLength: 22)

                    compass(size: compassSize)

                    VStack(spacing: 8) {
                        Text(model.qiblaTurnInstruction)
                            .font(.system(size: proxy.size.width >= 760 ? 40 : 34, weight: .semibold, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(appearance.primaryText)
                            .minimumScaleFactor(0.78)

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

                    Spacer(minLength: 18)
                }
                .padding(24)
                .padding(.bottom, proxy.size.width >= 760 ? 24 : 96)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func compass(size: CGFloat) -> some View {
        let markerOffset = -(size * 0.612)

        return ZStack {
            Circle()
                .fill(appearance.heroSurface)
                .frame(width: size, height: size)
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
                    .offset(y: -(size * 0.42))
                    .rotationEffect(.degrees(Double(index) * 30))
            }

            Image(systemName: "location.north.fill")
                .font(.system(size: size * 0.344, weight: .medium))
                .foregroundStyle(appearance.primaryText)
                .rotationEffect(.degrees(model.qiblaOffset))

            KaabaCompassMarker(angle: model.qiblaOffset, offset: markerOffset)
        }
        .accessibilityLabel("Qibla compass")
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: model.isFacingQibla)
    }
}

private struct KaabaCompassMarker: View {
    let angle: Double
    let offset: CGFloat

    var body: some View {
        Image("KaabaMarker")
            .resizable()
            .scaledToFit()
            .frame(width: 42, height: 42)
            .rotationEffect(.degrees(-angle))
            .offset(y: offset)
            .rotationEffect(.degrees(angle))
    }
}

private struct SettingsView: View {
    let appearance: AppearanceStyle
    @Binding var appearanceSelection: String
    @Binding var notificationLeadMinutes: Int
    @Binding var enabledPrayerNotifications: String
    @Binding var isPrePrayerNotificationEnabled: Bool
    @Binding var isPrayerTimeNotificationEnabled: Bool
    @Binding var languageSelection: String

    private let leadMinuteOptions = [5, 10, 15, 20, 30, 45, 60]

    var body: some View {
        ZStack {
            appearance.background.ignoresSafeArea()

            List {
                Section {
                    Picker("Alert time", selection: $notificationLeadMinutes) {
                        ForEach(leadMinuteOptions, id: \.self) { minutes in
                            Text(notificationLeadTitle(minutes)).tag(minutes)
                        }
                    }

                    Toggle("Before prayer time", isOn: $isPrePrayerNotificationEnabled)
                        .tint(appearance.buttonTint)

                    Toggle("At prayer time", isOn: $isPrayerTimeNotificationEnabled)
                        .tint(appearance.buttonTint)

                    NavigationLink {
                        PrayerNotificationSettingsView(
                            appearance: appearance,
                            enabledPrayerNotifications: $enabledPrayerNotifications
                        )
                    } label: {
                        HStack {
                            Label("Prayer alerts", systemImage: "bell")
                                .foregroundStyle(appearance.primaryText)
                            Spacer()
                            Text(notificationSummary)
                                .foregroundStyle(appearance.secondaryText)
                        }
                    }
                    .listRowBackground(rowBackground)
                    .tint(appearance.primaryText)
                } header: {
                    sectionHeader("Notifications")
                }
                .foregroundStyle(appearance.primaryText)
                .listRowBackground(rowBackground)

                Section {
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
                                        .foregroundStyle(appearance.primaryText)
                                    Text(style.description)
                                        .font(.caption)
                                        .foregroundStyle(appearance.secondaryText)
                                }

                                Spacer()

                                if appearanceSelection == style.rawValue {
                                    Image(systemName: "checkmark")
                                        .fontWeight(.semibold)
                                        .foregroundStyle(appearance.primaryText)
                                }
                            }
                        }
                        .listRowBackground(rowBackground)
                        .tint(appearance.primaryText)
                    }
                } header: {
                    sectionHeader("Background")
                }

                Section {
                    Picker("Language", selection: $languageSelection) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.title).tag(language.rawValue)
                        }
                    }
                    .foregroundStyle(appearance.primaryText)
                    .listRowBackground(rowBackground)
                    .tint(appearance.primaryText)
                } header: {
                    sectionHeader("Language")
                }
            }
            .scrollContentBackground(.hidden)
            .foregroundStyle(appearance.primaryText)
            .toolbarColorScheme(appearance.isDarkPalette ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Settings")
                        .font(.headline)
                        .foregroundStyle(appearance.primaryText)
                }
            }
        }
    }

    private var rowBackground: some View {
        Rectangle().fill(appearance.surface)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(appearance.secondaryText)
    }

    private var notificationSummary: String {
        let count = PrayerNotificationSelection.names(from: enabledPrayerNotifications).count
        guard count > 0, isPrePrayerNotificationEnabled || isPrayerTimeNotificationEnabled else {
            return "Off"
        }

        let typeCount = [isPrePrayerNotificationEnabled, isPrayerTimeNotificationEnabled].filter { $0 }.count
        return "\(count) on, \(typeCount) alert\(typeCount == 1 ? "" : "s")"
    }

    private func notificationLeadTitle(_ minutes: Int) -> String {
        "\(minutes) minutes before"
    }
}

private struct PrayerNotificationSettingsView: View {
    let appearance: AppearanceStyle
    @Binding var enabledPrayerNotifications: String

    var body: some View {
        ZStack {
            appearance.background.ignoresSafeArea()

            List {
                Section {
                    ForEach(PrayerNotificationSelection.prayerNames, id: \.self) { prayerName in
                        Toggle(prayerName, isOn: binding(for: prayerName))
                            .foregroundStyle(appearance.primaryText)
                            .tint(appearance.buttonTint)
                            .listRowBackground(rowBackground)
                    }
                } header: {
                    Text("Prayer Alerts")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(appearance.secondaryText)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(appearance.isDarkPalette ? .dark : .light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Prayer Alerts")
                    .font(.headline)
                    .foregroundStyle(appearance.primaryText)
            }
        }
    }

    private var rowBackground: some View {
        Rectangle().fill(appearance.surface)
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
    private static let prePrayerSuffix = "-before"
    private static let prayerTimeSuffix = "-time"

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    static func schedule(
        prayers: [PrayerTime],
        enabledPrayerNames: Set<String>,
        timeZone: TimeZone,
        leadMinutes: Int,
        isPrePrayerNotificationEnabled: Bool,
        isPrayerTimeNotificationEnabled: Bool
    ) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allIdentifiers)

        guard !enabledPrayerNames.isEmpty, isPrePrayerNotificationEnabled || isPrayerTimeNotificationEnabled else { return }

        Task {
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }

            var calendar = Calendar.current
            calendar.timeZone = timeZone
            let now = Date()

            for prayer in prayers where enabledPrayerNames.contains(prayer.name) {
                let prayerTime = formattedTime(prayer.date, timeZone: calendar.timeZone)

                if isPrePrayerNotificationEnabled {
                    let alertDate = calendar.date(byAdding: .minute, value: -leadMinutes, to: prayer.date) ?? prayer.date
                    await scheduleNotification(
                        center: center,
                        calendar: calendar,
                        now: now,
                        identifier: identifier(for: prayer.name, kind: .prePrayer),
                        date: alertDate,
                        title: "\(prayer.name) prayer",
                        body: "\(prayer.name) is at \(prayerTime)."
                    )
                }

                if isPrayerTimeNotificationEnabled {
                    await scheduleNotification(
                        center: center,
                        calendar: calendar,
                        now: now,
                        identifier: identifier(for: prayer.name, kind: .prayerTime),
                        date: prayer.date,
                        title: "\(prayer.name) prayer",
                        body: "It is time for \(prayer.name) at \(prayerTime)."
                    )
                }
            }
        }
    }

    private static var allIdentifiers: [String] {
        PrayerNotificationSelection.prayerNames.flatMap { prayerName in
            [
                identifier(for: prayerName, kind: .prePrayer),
                identifier(for: prayerName, kind: .prayerTime),
                legacyIdentifier(for: prayerName)
            ]
        }
    }

    private static func scheduleNotification(
        center: UNUserNotificationCenter,
        calendar: Calendar,
        now: Date,
        identifier: String,
        date: Date,
        title: String,
        body: String
    ) async {
        guard date > now else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try? await center.add(request)
    }

    private static func formattedTime(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }

    private static func identifier(for prayerName: String, kind: NotificationKind) -> String {
        legacyIdentifier(for: prayerName) + kind.suffix
    }

    private static func legacyIdentifier(for prayerName: String) -> String {
        identifierPrefix + prayerName.lowercased()
    }

    private enum NotificationKind {
        case prePrayer
        case prayerTime

        var suffix: String {
            switch self {
            case .prePrayer: prePrayerSuffix
            case .prayerTime: prayerTimeSuffix
            }
        }
    }
}

private extension PrayerSchedule {
    var notificationIdentity: String {
        let timeValues = times.map { "\($0.name)-\(Int($0.date.timeIntervalSince1970))" }.joined(separator: "|")
        return "\(locationName)|\(timeZone.identifier)|\(timeValues)"
    }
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
