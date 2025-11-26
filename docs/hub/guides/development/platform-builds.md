## Platform Build & Simulator Guide

This guide documents how to bring up VenueBooks on Android, iOS, and macOS, plus how to provision emulators/simulators when none exist.

### Prerequisites

- Flutter SDK (see `docs/hub/guides/development/environment.md`)
- Android Studio + Android SDK/NDK, `platform-tools`
- Xcode 15+ with Command Line Tools
- macOS host (required for iOS, macOS builds)

> **Tip:** Only run *one* simulator/emulator at a time to avoid resource contention.

---

### Android (emulator or device)

1. **Check tooling / connected devices**
   ```bash
   flutter doctor
   flutter devices
   ```
2. **List available emulators**
   ```bash
   flutter emulators
   ```
   If none exist, create via Android Studio’s **Device Manager** or:
   ```bash
   flutter emulators --create --name Medium_Phone_API_36
   ```
3. **Launch emulator**
   ```bash
   flutter emulators --launch Medium_Phone_API_36
   # or
   $ANDROID_HOME/emulator/emulator -avd Medium_Phone_API_36
   ```
4. **Run VenueBooks**
   ```bash
   flutter run -d emulator-5554
   ```
5. **Build APK (release)**
   ```bash
   flutter build apk --release
   # output: build/app/outputs/flutter-apk/app-release.apk
   ```
6. **Shut down emulator**
   ```bash
   adb -s emulator-5554 emu kill
   ```

---

### iOS (simulator)

1. **Boot simulator**
   ```bash
   xcrun simctl list devices
   # create if missing:
   xcrun simctl create "iPhone 16e" \
     com.apple.CoreSimulator.SimDeviceType.iPhone-16 \
     com.apple.CoreSimulator.SimRuntime.iOS-17-4
   xcrun simctl boot "iPhone 16e"
   ```
   You can also launch via `flutter emulators --launch apple_ios_simulator`.
2. **Verify device is visible**
   ```bash
   flutter devices --device-timeout=30
   ```
3. **Run VenueBooks**
   ```bash
   flutter run -d <SIMULATOR-UDID>
   ```
4. **Build iOS app (unsigned)**
   ```bash
   flutter build ios --no-codesign
   # produces build/ios/iphoneos/Runner.app
   ```
5. **Shutdown simulator**
   ```bash
   xcrun simctl shutdown "iPhone 16e"
   ```
6. **Code signing (when ready)**
   - Open `ios/Runner.xcworkspace` in Xcode.
   - Select your team & provisioning profile under Runner target.
   - Archive + distribute via Xcode Organizer.

---

### macOS Desktop

1. Ensure macOS target is enabled (default in Flutter desktop).
2. Build & run:
   ```bash
   flutter run -d macos          # Debug run
   flutter build macos           # Release bundle
   # Output: build/macos/Build/Products/Release/venuebook.app
   ```
3. Gatekeeper notarization/signing is only required for distribution; see Apple docs if needed.

---

### Adding / Managing Devices Summary

| Platform | Command / Tool | Notes |
|----------|----------------|-------|
| Android  | Android Studio **Device Manager**, `flutter emulators --create`, `avdmanager` | Prefer Pixel/Medium profiles, API 34+. |
| iOS      | Xcode **Simulator**, `xcrun simctl create` | Device/Runtime names must match `simctl list`. |
| macOS    | Uses host machine | No simulator required. |

Always close emulators/simulators (`adb emu kill`, `xcrun simctl shutdown …`) before launching another platform run to keep CPU/RAM usage predictable. For physical devices, ensure USB debugging (Android) or device trust (iOS) is enabled, then re-run `flutter devices`.

