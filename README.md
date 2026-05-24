<p align="center">
  <img src="MuslimLite/app-icon-source.png" alt="Muslim Lite app icon" width="120">
</p>

# Muslim Lite

Muslim Lite is a small native iOS app for Muslims who want a simple way to check daily prayer times and Qibla direction.

The project is intended to be open source and free for everyone. There will be no advertising, no ad-based monetization, and no paid layer on top of the core app. The goal is to keep the first version focused, useful, and respectful: prayer times, location support, and Qibla direction.

More features can come later, but the current priority is a clean app that does the basics well.

## Features

- Daily prayer times based on the user's current location
- Qibla direction using the device compass
- Native SwiftUI interface
- No external prayer-time API required at runtime
- No ads or monetization

## Requirements

- macOS with Xcode installed
- iOS 17.0 or later
- An iPhone simulator or physical iPhone

## Run the App

Open the project in Xcode:

```sh
open MuslimLite.xcodeproj
```

Then select the `MuslimLite` scheme and run it on an iPhone simulator or device.

## Build from Terminal

Use repo-local DerivedData so the build output stays inside this project:

```sh
xcodebuild -project MuslimLite.xcodeproj -scheme MuslimLite -destination 'generic/platform=iOS Simulator' -derivedDataPath .DerivedData build
```

Expected result:

```text
** BUILD SUCCEEDED **
```

## Simulator Workflow

List available simulators:

```sh
xcrun simctl list devices available
```

After building, install and launch on a booted simulator:

```sh
xcrun simctl install booted .DerivedData/Build/Products/Debug-iphonesimulator/MuslimLite.app
xcrun simctl launch booted com.sainytk.MuslimLite
```

## Project Structure

```text
MuslimLite.xcodeproj/     Xcode project
MuslimLite/               App source
MuslimLite/Assets.xcassets App icons, colors, and image assets
```

## Open Source Direction

This project is being prepared as a free and open-source Muslim utility app. Contributions can expand the app over time, for example with calculation method settings, localization, widgets, notifications, or improved design options.

The core principle should stay the same: keep Muslim Lite simple, useful, free, and free from ads.
