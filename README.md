# flutter_full_security

A Flutter plugin that checks whether the device running your app is safe to use, on Android and iOS.

## Features

| Check | Getter | Android | iOS |
|---|---|---|---|
| Root / jailbreak | `isRootedDevice` | ✅ (RootBeer 0.1.2) | ✅ (DTTJailbreakDetection + rootless checks) |
| Emulator / simulator | `isEmulatorDevice` | ✅ | ✅ |
| Proxy | `isProxyApply`, `proxySetting` | ✅ | ✅ |
| VPN | `isVpnActive` | ✅ | ✅ |
| Developer mode | `isDeveloperModeEnabled` | ✅ | ⚠️ always `false` (see below) |
| USB debugging | `isUsbDebuggingEnabled` | ✅ (USB + wireless debugging) | ⚠️ debugger attached (see below) |

`isAppFullSecurity` returns `true` only when none of the enabled checks detect a problem.

## Installation

```yaml
dependencies:
  flutter_full_security:
    git:
      url: <repository-url>
```

## Usage

```dart
import 'package:flutter_full_security/flutter_full_security.dart';

final security = FlutterFullSecurity();

if (!await security.isAppFullSecurity) {
  // Block the app, show a warning, log out, etc.
}
```

### Individual checks

```dart
final rooted     = await security.isRootedDevice;
final emulator   = await security.isEmulatorDevice;
final proxy      = await security.isProxyApply;
final vpn        = await security.isVpnActive;
final devMode    = await security.isDeveloperModeEnabled;
final usbDebug   = await security.isUsbDebuggingEnabled;

final setting = await security.proxySetting; // host / port
```

### Feature flags

Every check is included in `isAppFullSecurity` by default. Turn any of them off through the constructor:

```dart
final security = FlutterFullSecurity(
  checkProxy: true,          // isProxyApply
  checkRoot: true,           // isRootedDevice
  checkEmulator: true,       // isEmulatorDevice
  checkVpn: false,           // allow VPN users
  checkDeveloperMode: true,  // isDeveloperModeEnabled
  checkUsbDebugging: true,   // isUsbDebuggingEnabled
);
```

A flag only affects `isAppFullSecurity`; the individual getters always run their check.

A common setup is to skip the device checks during development:

```dart
import 'package:flutter/foundation.dart';

final security = FlutterFullSecurity(
  checkEmulator: !kDebugMode,
  checkDeveloperMode: !kDebugMode,
  checkUsbDebugging: !kDebugMode,
);
```

> Note: with the defaults, `isAppFullSecurity` returns `false` on any Android device that has developer options or USB debugging turned on, including your own test phone.

## Platform notes

### Android
- **Developer mode** reads `DEVELOPMENT_SETTINGS_ENABLED` (Global, then Secure). It also returns `true` when USB or wireless debugging is on, because some OEM ROMs (for example Nubia) leave the flag at `0` even when developer options are on.
- **USB debugging** reads `Settings.Global.ADB_ENABLED`, and on Android 11+ also `adb_wifi_enabled` (wireless debugging).
- No extra permissions are required.

### iOS
- **Jailbreak:** combines DTTJailbreakDetection with extra checks for modern rootless jailbreaks (Dopamine, palera1n). It looks for `/var/jb`, Sileo/Zebra and ElleKit files, for hooking libraries loaded into the app (Substrate, libhooker, ElleKit, Frida), and tests whether the app can write outside its sandbox. Jailbreak detection is best-effort and can be bypassed by a determined user, so don't rely on it alone. It always returns `false` on the simulator.
- **Developer mode:** iOS has no public API for reading the Developer Mode setting (iOS 16+), so `isDeveloperModeEnabled` always returns `false`.
- **USB debugging:** iOS has no such setting. The closest equivalent is to detect an attached debugger (such as Xcode over USB or Wi-Fi), and that is what `isUsbDebuggingEnabled` reports.

## Example

See [`example/lib/main.dart`](example/lib/main.dart) for a screen that runs every check and shows how to set the feature flags.
