# Muslim Lite Agent Notes

## Project Shape

- Root is the project directory.
- Open/build from root with `MuslimLite.xcodeproj`.
- App source lives in `MuslimLite/`.
- Keep generated output ignored: `.DerivedData/`, `.build/`, `DerivedData/`, `xcuserdata/`, `*.xcuserstate`.

## Build

Use repo-local DerivedData so builds do not depend on writable user cache paths:

```sh
xcodebuild -project MuslimLite.xcodeproj -scheme MuslimLite -destination 'generic/platform=iOS Simulator' -derivedDataPath .DerivedData build
```

Expected result: `** BUILD SUCCEEDED **`.

## Simulator Test Workflow

Simulator commands often need sandbox escalation because normal sandbox access can fail with `CoreSimulatorService connection became invalid`.

1. Check available devices:

```sh
xcrun simctl list devices available
```

2. Use the booted device if one exists. If not, boot an available iPhone simulator from the list.

3. Install the built app:

```sh
xcrun simctl install booted .DerivedData/Build/Products/Debug-iphonesimulator/MuslimLite.app
```

4. Launch:

```sh
xcrun simctl launch booted com.sainytk.MuslimLite
```

5. Verify install path:

```sh
xcrun simctl get_app_container booted com.sainytk.MuslimLite app
```

6. Capture screenshot:

```sh
xcrun simctl io booted screenshot /private/tmp/muslim-lite-simulator.png
```

Open the screenshot with the image viewer and check that:

- The app opens instead of returning to Home.
- The title does not overlap the compass.
- The location prompt and `Use Current Location` button are fully visible.

## Known Fixes

- Custom `Info.plist` must include standard bundle keys because `GENERATE_INFOPLIST_FILE = NO`.
- Required keys include `CFBundleIdentifier`, `CFBundleExecutable`, `CFBundlePackageType`, `CFBundleName`, `CFBundleShortVersionString`, and `CFBundleVersion`.
- If simulator install says missing or invalid `CFBundleExecutable`, check `MuslimLite/Info.plist` first.
