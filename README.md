# Muslim Lite

Simple native SwiftUI iOS app for:

- Prayer times from current location
- Qibla direction using the device compass

## Official Apple docs used

- SwiftUI apps: https://developer.apple.com/documentation/technologyoverviews/swiftui
- Hello, SwiftUI: https://developer.apple.com/tutorials/develop-in-swift/hello-swiftui
- Core Location: https://developer.apple.com/documentation/corelocation
- CoreLocationUI LocationButton: https://developer.apple.com/documentation/corelocationui/locationbutton
- Heading orientation: https://developer.apple.com/documentation/corelocation/cllocationmanager/headingorientation

## Open

Open `MuslimLite.xcodeproj` in Xcode.

Verified local setup:

```sh
xcode-select -p
# /Applications/Xcode.app/Contents/Developer

xcodebuild -version
# Xcode 26.5
```

Build from terminal:

```sh
xcodebuild -project MuslimLite.xcodeproj -scheme MuslimLite -destination 'generic/platform=iOS Simulator' build
```

If command-line builds cannot write to the default DerivedData folder, keep build output inside this repo:

```sh
xcodebuild -project MuslimLite.xcodeproj -scheme MuslimLite -destination 'generic/platform=iOS Simulator' -derivedDataPath .DerivedData build
```

## Simulator

This Mac has Xcode installed, but no simulator runtimes/devices yet:

```sh
xcrun simctl list runtimes
# == Runtimes ==
```

Install an iOS simulator runtime from Xcode:

1. Open Xcode.
2. Go to Settings > Platforms.
3. Download an iOS simulator runtime.
4. Create or select an iPhone simulator.

## Notes

Prayer times use a small built-in solar calculation so the first version has no API dependency. For production, compare against a known prayer-time method for the target country or add a selectable calculation method.
