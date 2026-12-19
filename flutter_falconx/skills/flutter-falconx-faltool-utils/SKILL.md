---
name: flutter-falconx-faltool-utils
description: Use when writing or changing code with flutter_faltool, including platform detection with PlatformChecker, stable device ids, Log and print helpers, or before adding a device-info, path, shared-preferences, or app-restart dependency, since it already re-exports them.
---

# flutter_faltool utils

Answers "does flutter_faltool already provide this?" here and routes "how do I call it?" to one file under `references/`. `package: flutter_faltool`; its barrel is also where the third-party libraries listed in `references/third-party.md` come from, and it re-exports `dart_faltool`, so that package's extensions, `TypeId`, `UuidGenerator`, and libraries (`rxdart`, `fpdart`, `intl`, ...) come with it; see the skill shipped for `dart_faltool` (installed with this package).

## Capability map

| Need | Use | Ref |
|---|---|---|
| Platform detection | `PlatformChecker.isAndroid/isIosNative/isDesktopOnWeb/...` | `references/utils.md` |
| Stable device id | `DeviceIdGenerator.getDeviceId()` | `references/utils.md` |
| Debug logging | `Log.i/d/w/e/f`, `printInfo`, `printError`, `printSuccess` | `references/utils.md` |
| Third-party libs, free with this package | `device_info_plus`, `flutter_udid`, `leak_tracker`, `package_info_plus`, `path_provider`, `rate_limiter`, `restart_app`, `shared_preferences` | `references/third-party.md` |

## Do not reinvent

- Before adding a pub dependency or writing a helper, scan the map above, `references/third-party.md`, and the skill shipped for `dart_faltool`.
- When this package's barrel is imported, do not also import a library it re-exports; the symbols are already in scope.
- Never `import 'dart:io'` in shared code; this package targets web. Use `PlatformChecker`, `XFile` from `cross_file`, or `package:universal_io/io.dart`, each added to your own pubspec.
- Never `import 'dart:html'` or `dart:js`: dart2js tolerates them, dart2wasm fails to compile them. The browser API is `package:web`.
- Image compression moved to `flutter_falimage`; do not write a `File`-based compressor here.

## Gotchas

- In a browser `PlatformChecker.platform` and `isAndroid`/`isIos`/`isMacOs`/... report the browser's OS, never `DevicePlatform.web`. Test `PlatformChecker.isWeb` first; use `isAndroidOnWeb`, `isIosOnWeb`, ... for the browser's OS.
- Importing this package's barrel next to `package:material_ui/material_ui.dart` (5.0.0, re-derived with the analyzer): `hide TextDirection` on the import — intl's (re-exported through `dart_faltool`) silently shadows `dart:ui`'s without an analyzer error (`TextDirection.ltr` fails with `undefined_getter`; intl's constants are `TextDirection.LTR`/`.RTL`/`.UNKNOWN`).
- An app that imports a package this barrel does not re-export (`cross_file`, ...) must also list that package in its own `pubspec.yaml`; otherwise `flutter analyze` flags `depend_on_referenced_packages`.

## Out of scope

General usage of the re-exported libraries, the extensions and helpers of `dart_faltool`, and package internals.
