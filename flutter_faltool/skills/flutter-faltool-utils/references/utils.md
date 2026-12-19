# Utils

`package: flutter_faltool` (re-exports `dart_faltool`, `device_info_plus`, `flutter_udid`, `leak_tracker`, `package_info_plus`, `path_provider`, `rate_limiter`, `restart_app`, and `shared_preferences`).

## `PlatformChecker`

All-static; grouped `bool` getters plus `platform` (a `DevicePlatform` enum: `android`, `ios`, `windows`, `macOs`, `linux`, `fuchsia`, `web`).

`platform` and the per-OS getters read `defaultTargetPlatform`, which in a browser is the browser's OS. On web `platform` therefore returns `android`, `ios`, `windows`, `macOs`, or `linux`, never `DevicePlatform.web`. Test `isWeb` first.

| Group | Getters |
|---|---|
| Category | `isMobile`/`isNotMobile`, `isMobileNative`, `isMobileOnWeb`, `isDesktop`/`isNotDesktop`, `isDesktopNative`, `isDesktopOnWeb`, `isNativeApplicaation` *(sic)*/`isNotNativeApplicaation` |
| Runtime | `isWeb`/`isNotWeb` (`kIsWeb`) |
| Per-OS | `isAndroid`, `isIos`, `isLinux`, `isWindows`, `isMacOs`, `isFuchsia` — each with `isNot*`, `is*Native` (OS match and not web), and `is*OnWeb` (browser user-agent match while `isWeb`; `isLinuxOnWeb` is false for an Android user agent) |
| Browser (web only) | `isChromeWeb` (Chrome itself: not Chromium, Edge `Edg/`, Opera `OPR/`, Samsung Internet), `isChromiumWeb` (any Chromium-engine browser, Chrome and Edge included), `isFirefoxWeb`, `isInternetExplorerWeb`, `isBraveWeb` (true when `navigator.brave` exists; a Brave user agent looks like Chrome), `isInAppBrowser` (Instagram/Facebook/KakaoTalk/WhatsApp/Line in-app browsers, matched case-insensitively) |
| Async | `Future<bool> get isChromeOS` (native Android whose `device_info_plus` `systemFeatures` contain `org.chromium.arc`; false elsewhere) |

```dart
if (PlatformChecker.isIosNative) requestApplePush();
if (PlatformChecker.isDesktopOnWeb) showDesktopWebBanner();
final label = PlatformChecker.isWeb
    ? 'Web'
    : switch (PlatformChecker.platform) {
        DevicePlatform.android || DevicePlatform.ios => 'Mobile',
        _ => 'Desktop',
      };
```

Tests set `PlatformChecker.debugUserAgentOverride` (`@visibleForTesting`) to replace `userAgent` and make the browser getters treat the run as web.

`*NativeXxx` means "this OS, and not running inside a browser"; `*XxxOnWeb` means "running inside a browser whose user agent claims this OS" — the two are mutually exclusive per OS.

## `DeviceIdGenerator`

A cached device fingerprint, persisted through `shared_preferences`. It hashes only hardware inputs that survive an OS update, a rename, and a time-zone change (never the OS version, build id, device name, or time zone), so the same install keeps the same id.

```dart
class DeviceIdGenerator {
  static Future<String> getDeviceId();
}
```

```dart
final deviceId = await DeviceIdGenerator.getDeviceId(); // cached after first call
```

Derives a SHA-256 hash from `flutter_udid` plus `device_info_plus` fields per platform (Android: ID/brand/model/device/product/hardware/display; iOS: vendor ID/model/name/system name+version; macOS/Windows/Linux: analogous machine identifiers). On web it uses `device_info_plus`'s `webBrowserInfo` instead of `flutter_udid` (which has no web implementation); the web check runs before the OS checks, because in a browser `defaultTargetPlatform` is the browser's OS. Falls back to a timestamp-and-timezone fingerprint if `flutter_udid` or `device_info_plus` throws.

## `Log`

Static, `logger`-package-backed; every method is a no-op in release mode (`kReleaseMode`).

```dart
class Log {
  static void setup({LogFilter? filter, LogPrinter? printer, LogOutput? output, Level? level});
  static void t(Object? message, {String? tag, DateTime? time, Object? error, StackTrace? stackTrace});
  static void d(Object? message, {String? tag, DateTime? time, Object? error, StackTrace? stackTrace});
  static void i(Object? message, {String? tag, DateTime? time, Object? error, StackTrace? stackTrace});
  static void w(Object? message, {String? tag, DateTime? time, Object? error, StackTrace? stackTrace}); // auto-extracts stack trace from an Error/Exception message
  static void e(Object? message, {String? tag, DateTime? time, Object? error, StackTrace? stackTrace}); // same auto-extraction
  static void error(Object error, StackTrace? stackTrace, {String? tag, DateTime? time});
  static void f(Object? message, {String? tag, DateTime? time, Object? error, StackTrace? stackTrace});
  static void title(Object? message);    // white bold, pretty-printed
  static void success(Object? message);  // green bold, pretty-printed
}
```

Each level prefixes the message with `tag`, else with the runtime type of `error`; with neither, the message is logged without a prefix.

```dart
Log.i('User signed in', tag: 'Auth');
try {
  await repo.save(user);
} catch (error, stackTrace) {
  Log.e('Save failed', error: error, stackTrace: stackTrace);
}
```

## Print helpers

Top-level functions, `kDebugMode`-gated, ANSI-colored. A `String`, `num`, `bool`, or `null` prints as is; a `Map` or `Iterable` prints as indented JSON, falling back to `toString()` when it cannot be encoded. `Log.title` and `Log.success` format the same way.

```dart
void printInfo(Object? message);                       // white
void printError(Object? message, [StackTrace? stacktrace]); // red
void printSuccess(Object? message);                     // green
```

## Gotchas

- `PlatformChecker.isNativeApplicaation` / `isNotNativeApplicaation` are misspelled ("Applicaation") in source; there is no correctly spelled alias.
- `flutter_udid` and `path_provider` have no web implementation; `DeviceIdGenerator` routes around this per-platform (see above) rather than calling them on web.
