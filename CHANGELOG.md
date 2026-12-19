# Changelog

## 7.0.0 — 2026-12-19

### Breaking

- Image compression moves out of `flutter_faltool` into a new package, `flutter_falimage`. The umbrella `flutter_falconx` does not depend on it or export it, so an app that compresses images adds it to `pubspec.yaml` (git dependency, `ref: 7.0.0`, `path: flutter_falimage`) and imports `package:flutter_falimage/flutter_falimage.dart`.
- `ImageCompressTool` takes bytes or a file path instead of an `XFile`, and returns the compressed bytes instead of a file:
  - `compressFile(file: x)` becomes `compress(ImageInput.bytes(await x.readAsBytes()))`, or `compress(ImageInput.path(path))` on a platform with a file system. It returns a `CompressedImage` with `bytes`, `format`, `mimeType`, `extension`, `originalSize`, `compressedSize`, and `reductionPercentage`.
  - `compressBytes(bytes: b)` becomes `compress(ImageInput.bytes(b))`.
  - `batchCompressFiles(files: xs)` becomes `compressAll(inputs)`, which returns a `List<CompressedImage?>` in input order (null where an input failed) instead of a `Map` keyed by path.
  - `compressAndSaveFile`, `getCompressionResult`, `estimateCompressedSize`, and `CompressionResult` are removed. To save a result, write `result.bytes` yourself; the size figures are on `CompressedImage`.
  - The `customConfig:` parameter is now `config:`.
- `flutter_faltool`, and so `flutter_falconx`, no longer export `share_plus` or `cross_file`. An app that uses `SharePlus` or `XFile` adds `share_plus` or `cross_file` to its own `pubspec.yaml`.

### Changed

- With these exports gone, an app on `flutter_falconx` alone can resolve `cross_file` 0.4, which `desktop_drop` 0.9 requires. `flutter_falimage` still resolves `cross_file` 0.3 until `flutter_image_compress` supports 0.4.
- With `format:` omitted, `ImageCompressTool` picks the output format from the input's leading bytes, and uses jpeg when the format is unknown or the platform cannot encode it. `CompressedImage.format` reports the format of the bytes actually produced.
- `ImageCompressTool` rejects an empty input, an engine that returns no bytes, a path that is not a regular file, `numberOfRetries` below 1, and `quality` outside 0..100.
- `compressAll` runs at most `concurrency` compressions at a time and starts the next as soon as one ends.
- The Dart engine on Windows and Linux reads a path input inside its worker isolate and outputs one frame, as the native engines do.

## 6.0.1 — 2026-12-19

### Breaking

- Every package requires Dart 3.14.0 or newer.
- Every `dart-falconx` dependency moves to 3.0.1. `dart_faltool` now re-exports `hashlib` 4.2.4 (was 2.4.4): `pbkdf2` and `scrypt` require their work factor, `HashRegistry` and `BlockHashRegistry` are gone, most algorithm classes are `final`, and every `encoding` parameter takes a `Charset` (pass `Codecs.latin1` where you passed `latin1`). `String.hashSha256()` now hashes UTF-8, so non-ASCII input gives a new hash; to check a hash stored by an older version, compare it with `sha256.convert(s.codeUnits).hex()`. Read the dart-falconx 3.0.1 changelog before you upgrade.

### Changed

- Dependencies upgraded: `bloc_concurrency` 0.3.2, `flutter_bloc` 9.1.4, `flutter_local_notifications` 23.2.0, `material_ui` 1.14.0, `path_provider` 2.1.7, `provider` 6.1.6.
- `cross_file` stays on 0.3.5+5, because `share_plus` 13.3.1 does not allow 0.4 yet. An app that needs `share_plus` from this package keeps `desktop_drop` on 0.8.x, since 0.9 requires `cross_file` 0.4.

## 6.0.0 — 2026-12-01

### Breaking

- Every `dart-falconx` dependency moves to 3.0.0. Its breaking changes reach your app through the re-exports: the cache keys on cookies, the access token goes only to the base host and `AuthConfig.allowedHosts`, `isUseToken` is `bool?`, `Result.map` and its siblings wrap a thrown callback error, the socket client is rewritten, and `retryWithBackoff`, `guard`, the `Future.delayed` extension and `Stream.combineLatest` are removed. Read the dart-falconx 3.0.0 changelog before you upgrade.
- `BehaviorBloc`, `PublishBloc` and `ReplayBloc` are removed. Their `stream` never emitted, so `BlocBuilder` over them never rebuilt. Extend `FalconBloc` and apply `rxdart` operators to `bloc.stream` if you need subject behavior.
- `PopListener` is now `void Function(S state, bool didPop, Object? result)`, and `buildWithBloc(onPop:)` runs on every pop, not only on a blocked one. Before, `onPop` without `canPop` never ran. To keep the 5.x behavior, write `(state, didPop, result) { if (didPop) return; ... }`. Focus still clears only when the pop is blocked.
- The stream extension `listen(onData:, onError:)` on `Stream<WidgetDataState>` is renamed `listenState`. The old name could never be called as `stream.listen(onData: ...)`, because `Stream.listen` always wins. `onError` now receives the state's `feedback` (a `Failure`) instead of `Exception(data)`.
- `DevicePlatform` gains `fuchsia`, and `PlatformChecker.platform` returns it on native Fuchsia, where it used to return `web`. An exhaustive `switch` over `DevicePlatform` needs the new case. `PlatformChecker.platform` never returns `DevicePlatform.web` now; the value stays so existing switches compile.
- `DeviceIdGenerator` hashes only inputs that survive an OS update, a device rename and travel; it no longer hashes the time zone, OS versions or user-editable names. An id already cached on the device does not change, but an id generated after the cache is lost, or on a fresh install, differs from what 5.x would have produced.

### Added

- `clearData` and `clearId` on `WidgetDataState.toState`, every `to*` transition and `copyWith`, and on the `Emitter` helpers (`emit.success(...)` and the rest); `clearData` on the `NullableContentState` helpers; `clearData` and `clearFailure` on `ValidateState.copyWith`. Passing `null` still keeps the old value, as in 5.x; use a flag to clear.
- `StorageException.rollbackErrors` lists every restore that failed while `saveMultiple` rolled back.
- `PlatformChecker.debugUserAgentOverride`, a `@visibleForTesting` seam that sets the user agent and makes the browser getters behave as on the web.

### Behavior changes

- `ValidatorCubit.isValid` is false while a server error set by `emitErrorMessage` is showing, so a form with an optional field no longer submits past it. `emitErrorMessage` keeps the entered data instead of clearing it.
- `NullableContentState.data = null` clears the data. Before, it kept the old value.
- `Emitter.saveInitial` emits with `build: false`, like the other `save*` helpers.
- `emit.callResultStream` and `emit.callResultFuture` call `onFailure` when the `Result` fails, and also when the source stream or future throws; the error arrives as a `Failure`. Before, both went to `FlutterError.reportError`. `callEitherStream`, `callEitherFuture` and `callStream` still report non-`Failure` errors there.
- `toEitherException` and `toEitherFailure` keep a `CommonException` that an interceptor put in `DioException.error`, keep the connectivity type of a request that got no response, and otherwise map by HTTP status. A 404 now gives `NetworkNotFoundException` instead of an unknown exception.
- `FullWidgetStatesNotifier.disabled` and `state = FullWidgetState.disabled` add or remove only `disabled`; the other states stay.
- `ConnectivityInterceptor` and `InternetConnectionBloc.isConnectedInternet` treat the device as offline only when the result is `[none]` or empty. Bluetooth, satellite, USB tethering and `other` count as online. `InternetConnectionBloc` ignores events after `close()` instead of throwing.
- `EitherStreamFetcherList` closes the fetcher that a fetch of another type replaces under the same key.
- `SecureStorage.saveMultiple` restores each overwritten value when a write fails, including the key whose write threw, and deletes only keys that did not exist; before, it deleted the old values too. It also overwrites an entry it cannot read instead of failing the batch.
- `ImageCompressTool` gives every output its own file path, so concurrent `batchCompressFiles` results no longer overwrite each other. On Android, iOS and macOS, `compressFile` uses the file-based compressor only when the `XFile` path exists as a file; a name-only path is compressed from its bytes, without the Android `OutOfMemoryError` retry. The Dart engine on Windows and Linux sizes with integer math, so the resized image is never under `minWidth` x `minHeight`; it can differ by one pixel from the native engines.
- `PlatformChecker`: `isChromiumWeb` is true for Chromium-based browsers (it was inverted); `isChromeWeb` is false for Edge, Opera and Samsung Internet; `isLinuxOnWeb` is false on Android; `isInAppBrowser` matches Instagram, Facebook, KakaoTalk, WhatsApp and LINE regardless of case; `isBraveWeb` checks `navigator.brave`; `isChromeOS` reads Android's `org.chromium.arc` system feature instead of guessing from the package name.
- `Log` no longer prints a `Null:` prefix when you pass no tag and no error. `printInfo`, `printError`, `printSuccess`, `Log.title` and `Log.success` print strings as they are and maps and lists as indented JSON; before, every message was printed as a quoted JSON string.

## 5.1.0 — 2026-12-01

### Changed

- `ValidatorCubit.emit` is no longer `@Deprecated`. Subclasses should still change state through `validate`, `clear`, or `emitErrorMessage`, because a direct `emit` skips `onValidate`. If your app uses `very_good_analysis` and silenced the old warning with `// ignore: deprecated_member_use` on an `emit` call, remove that comment, or `unnecessary_ignore` fails `flutter analyze`.
- Every `dart-falconx` dependency moves to 2.5.1, which upgrades `dio_cache_interceptor` to 4.1.0. No public API changed.

## 5.0.0 — 2026-11-23

### Breaking

- `flutter_falconx` exports `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart`, which Flutter 3.50 deprecates. `material_ui` declares its own copy of every Material class, so `ThemeData`, `MaterialApp`, and the rest are new types. Run `dart fix --apply --code=migrate_design_widgets` in your app to rewrite its imports. The fix also adds `material_ui` to your `pubspec.yaml` and a `material_ui` import beside the `flutter_falconx` import. Remove both, since the umbrella already exports it, unless the app needs Material's `Badge` (see below). If your app uses `flutter_localizations`, switch to `GlobalMaterialLocalizations.delegates` from `material_ui`.
- An app that uses third-party packages that still import `package:flutter/material.dart` can wrap its tree with `MaterialUiCompatibilityBridge`, either in `MaterialApp.builder` or around the one subtree that holds the legacy widget. `material_ui` marks the bridge `@Deprecated` as a temporary migration utility, so `flutter analyze` fails on it unless you add `// ignore: deprecated_member_use` on the line that uses it. Remove the bridge once those packages migrate.
- The umbrella still hides `Badge`, `ImageDecoderCallback`, and `Notification` on the new export. Import `package:material_ui/material_ui.dart` with `show Badge` to get Material's `Badge`, and list `material_ui: ^1.11.1` in your `pubspec.yaml`, or `flutter analyze` reports `depend_on_referenced_packages`.
- The Flutter floor rises from 3.44.0 to 3.47.0 for apps that list `flutter_falconx`, because `material_ui` requires it. The other four packages bring no `material_ui`, so they do not raise your floor to 3.47.0.

### Added

- `flutter_faltool` re-exports `restart_app` ^1.10.2, so apps can call `Restart.restartApp()` without adding it themselves. On iOS it restarts the Flutter engine only and needs `RestartAppPlugin.configureEngineRestart` in `AppDelegate.swift`.
- Each package now ships its own agent skills, and they install with `dart run skills@ get`. See the README. The skills are:
  - `flutter_faltool`: `flutter-faltool-utils`, plus a generated copy of `dart_faltool`'s skill.
  - `flutter_falmodel`: `flutter-falmodel-state`, plus a generated copy of `dart_falmodel`'s skill.
  - `flutter_falconnect`: `flutter-falconnect-network`, plus a generated copy of `dart_falconnect`'s skill.
  - `flutter_falstore`: `flutter-falstore-storage`.
  - `flutter_falconx`: the router `flutter-falconx-package`, plus generated copies of the other skills above.
- `melos run skills:sync` regenerates the copies. `melos run check:skills` fails when a copy has drifted, and `melos run check:skills:test` tests the sync tool. After every `dart_fal*` `ref:` bump, run `melos run get`, then `melos run skills:sync`.

### Changed

- Every `dart-falconx` dependency moves to 2.5.0, which ships the `dart_fal*` skills. No public API changed.
- `flutter_falmodel` imports `package:flutter/widgets.dart` instead of `package:flutter/material.dart`, so it does not depend on `material_ui`.

### Removed

- The repo-root `skills/` folder. If you copied `flutter-falconx-package` into `.claude/skills/` by hand and your app lists `flutter_falconx`, `dart run skills@ get` replaces that copy for Claude. Otherwise, or for another agent, delete `.claude/skills/flutter-falconx-package/` first, then run `get`.

## 4.1.1 — 2026-11-01

### Changed

- `flutter_falconnect`, `flutter_falmodel`, and `flutter_faltool` depend on dart-falconx 2.4.2, which drops `dart_faltool`'s unused `web` dependency. Every hosted dependency's lower bound now matches its current release, for example `share_plus: ^13.3.1` and `web: ^1.1.2`.
- WebAssembly (dart2wasm) is now a verified web target. `melos run test:web` runs each package's web-proving tests in Chrome under dart2js and again under dart2wasm; no package imports `dart:html` or `dart:js`, and the only browser API used is `package:web` in `flutter_faltool`. Apps can build with `flutter build web --wasm`. The web limits listed under Gotchas in `skills/flutter-falconx-package/SKILL.md` apply unchanged under wasm.

## 4.1.0 — 2026-09-30

### Breaking

1. Every `dart-falconx` dependency moves to 2.4.0, whose barrels changed:
   - `dart_faltool` no longer exports `dart:math`'s `log`, which collided with `dart:developer`'s; write `import 'dart:math' as math;` and call `math.log`.
   - `dart_falconnect`'s `SocketException` is now `SocketClientException`, so `SocketException` next to `dart:io` means `dart:io`'s class again.
   - `dart_falconnect`'s `RefreshCallback` is now `TokenRefreshCallback`.
   - `dart_falmodel`'s `RemoteError` is now `RemoteErrorBody`.
2. `flutter_falconx` hides `log` on its `dart:math` export for the same reason.
3. `flutter_falconx` no longer hides the auth typedef on its `flutter_falconnect` export; it exports `TokenRefreshCallback`.

### Changed

- `melos run check:exports` (`tool/export_check/`) fails when a barrel exports a name that collides with a `dart:` library or Flutter and the allowlist in `tool/export_check/bin/check.dart` does not record it.

## 4.0.1 — 2026-09-30

### Breaking

1. A non-umbrella package barrel no longer re-exports a sibling package; only the umbrella `flutter_falconx` exports all four. An app must list and import every package it uses directly, or depend on `flutter_falconx` alone.
   - `flutter_falconnect` no longer re-exports `flutter_falmodel` (so no longer `flutter_faltool` transitively through it either). A consumer that imported only `flutter_falconnect` and used `WidgetDataState` (from `flutter_falmodel`) or `PlatformChecker`/`DeviceIdGenerator`/`ImageCompressTool`/`Log`/print helpers (from `flutter_faltool`) must now add those packages directly.
   - `flutter_falmodel` no longer re-exports `flutter_faltool`.
   - `flutter_falstore` no longer re-exports `flutter_faltool`.
   - `flutter_faltool` has no sibling package to re-export; unaffected by this rule.
2. `flutter_faltool` (and so `flutter_falconx`, which re-exports it) no longer exports dartx's `IterableFilter` extension (the `.filter()` method on `Iterable`); use `where` instead.
3. `flutter_falconx` drops `hide` clauses that no longer hide anything, now that the packages above stopped chaining to `flutter_faltool`: `TextDirection` is no longer hidden on its `flutter_falmodel` and `flutter_falstore` exports, and no longer part of the `hide` list on its `flutter_falconnect` export (now `hide Path, RefreshCallback`). `flutter_falconx` itself is unaffected: `dart:ui`'s `TextDirection` is still the only one reachable, since intl's `TextDirection` is still hidden on the `flutter_faltool` export.

### Fixed

- `ImageCompressTool.batchCompressFiles` keyed its result map by `file.path`, so two inputs sharing a path — or two byte-backed `XFile`s with no path — silently collapsed into one entry. The key for the file at index `i` is now `file.path` when non-empty, otherwise `file.name` when non-empty, otherwise `'#$i'`; a candidate key already produced for an earlier file in the same call becomes `'$key#$i'` instead.
- `ImageCompressTool`'s format detection (`compressFile`, `compressAndSaveFile`) now falls back to the input `XFile.mimeType` when the file name's extension is empty or unrecognized (`image/png` → png, `image/webp` → webp, `image/heic`/`image/heif` → heic, `image/jpeg`/`image/jpg` → jpeg, case-insensitive), instead of always defaulting to jpeg. A known extension still wins over a conflicting `mimeType`.

### Changed

- `flutter_falconx/test/internal_dependencies_test.dart` now reads sibling dependencies from both `dependencies` and `dev_dependencies`; the version, direction, and git-shape checks apply to the union. The same test file gained a drift check: a non-umbrella barrel must contain no `export 'package:flutter_fal...'` line naming another package in this repo, and the umbrella barrel must export all four siblings.
- Repo-wide `dart format .` pass (formatting only, no behavior change).

## 4.0.0 — 2026-09-30

### Breaking

1. `flutter_falkit` is removed. `ImageCompressTool` now lives in `flutter_faltool`; the falkit widgets, animations, styles, and extensions are no longer provided.
2. `ImageCompressTool` takes and returns `XFile` (from `cross_file`, re-exported by `flutter_faltool`) instead of `dart:io` `File`. `compressAndSaveFile` throws `UnsupportedError` on web. On Android, iOS, and macOS a disk-backed `XFile` still reaches `flutter_image_compress` by path (`compressWithFile`), so `numberOfRetries` keeps the Android `OutOfMemoryError` retry with a doubled sample size.
3. `Platform`, `File`, `HttpClient`, and other `dart:io` names are no longer re-exported by any package; import `dart:io` or `universal_io` in the app. `ansicolor` is no longer re-exported.
4. `url_strategy` is removed; call `usePathUrlStrategy()` from `flutter_web_plugins` in the app.
5. `flutter_local_notifications` ^22.3.1 (named parameters since 20.0.0; web support; requires Flutter >=3.38.1) and `app_links` ^7.2.1 (requires Flutter >=3.44.0, the floor for this repo). Both build with Android `compileSdk` 36; apps need `compileSdk` 36 or higher.
6. Packages in this repository depend on each other through git tags. An app lists any mix of `flutter_falconx`, `flutter_falconnect`, `flutter_falmodel`, `flutter_falstore`, `flutter_faltool` with the same `ref:` and `url: https://github.com/Nextzy/flutter-falconx`.
7. `flutter_falconnect` no longer declares `dio`, `retrofit`, `web_socket_channel`, `dio_cache_interceptor`, or `freezed_annotation` directly; they still arrive through `dart_falconnect` and `dart_faltool`, so app code is unchanged.
8. `ValidatorCubit.emitErrorMessage` no longer takes a `data` parameter or a `<T>` type argument (`dart_falmodel` 2.3.1's `Failure` has no `data`).
9. `flutter_falconx` no longer exports `dart_falconnect`'s `RefreshCallback` (hidden on its `flutter_falconnect` export) or intl's `TextDirection` (hidden on its `flutter_falconnect`, `flutter_falmodel`, `flutter_falstore`, and `flutter_faltool` exports); import them directly if needed.
10. `flutter_falmodel` no longer re-exports `dio`.
11. `flutter_falconx` no longer re-exports `flutter_falkit`'s third-party packages: `extended_image`, `flutter_animate`, `flutter_svg`, `gap`, `smooth_page_indicator`. Add the ones you use to your app's `pubspec.yaml`.
12. `ImageCompressTool.compressBytes`, `compressFile`, and `compressAndSaveFile` let `UnsupportedError` escape. That covers the Dart engine's HEIC rejection, the `UnimplementedError` the web plugin throws for HEIC output, and the macOS plugin's WebP rejection. Before 4.0.0 every failure became `ImageCompressException`; catch both. `batchCompressFiles` still maps any per-file failure to `null`.
13. An app that imports a single package next to `package:flutter/material.dart` must hide the names that shadow Flutter's: `flutter_falconnect` needs `hide Path, RefreshCallback, TextDirection`; `flutter_falmodel`, `flutter_falstore`, and `flutter_faltool` need `hide TextDirection`. Without the hide, intl's `TextDirection` and Retrofit's `Path` replace `dart:ui`'s (`TextDirection.ltr` and `Path()..moveTo(...)` stop compiling), and `RefreshCallback` is an ambiguous import.
14. `WillPopListener` is removed, along with the `onWillPop` parameter of `buildWithBloc` (`FalconWidgetBlocState`, `FalconNullableWidgetBlocState`) and of `FalconBlocState.buildCompatPopScope`, which now builds only `PopScope`. Pass `canPop` and `onPop` instead.
15. `DeviceIdGenerator` falls back to its fingerprint only when device info throws an `Exception`; an `Error` from a device-info plugin now propagates.

### Added

- `ImageCompressTool` runs on Windows and Linux through `package:image` (JPEG, PNG, WebP).
- The Dart engine (`ImageCompressTool` on Windows and Linux) honors `keepExif`, matching the native engine.
- Each package barrel re-exports the sibling below it; `flutter_falconnect` alone gives you `WidgetDataState` and `PlatformChecker`.
- `flutter_falconx/test/internal_dependencies_test.dart` guards version and dependency drift.
- `skills/flutter-falconx-package/` consumer skill.
- `flutter_faltool` re-exports `CompressFormat` from `flutter_image_compress`, so every barrel provides it.
- `NativeImageCompressEngine.compressPath` compresses a file by path through `FlutterImageCompress.compressWithFile`.

### Fixed

- `ImageCompressProfile.original` (0 × 0) keeps the source size on Android, iOS, macOS, and web. `flutter_image_compress` 2.5.1 has no "no resize" value and turns a 0 bound into a 0x0 target, so the native engine sends `1 << 20` instead, which the plugin never scales up to. A 0 in either dimension now disables resizing on both engines.
- `DeviceIdGenerator` checks `PlatformChecker.isWeb` before the OS branches, so on web it hashes `device_info_plus`'s `webBrowserInfo` and never calls `flutter_udid`. In a browser `defaultTargetPlatform` is the browser's OS, so an OS branch used to match first.

### Upgrading from 3.11.4

- The packages were renamed: `falconx` → `flutter_falconx`, `falconnect` → `flutter_falconnect`, `falmodel` → `flutter_falmodel`, `falstore` → `flutter_falstore`, `faltool` → `flutter_faltool`. Rename the pubspec entries and the imports (`package:falconx/falconx.dart` → `package:flutter_falconx/flutter_falconx.dart`). `falkit` was removed (Breaking 1).
- The HTTP engine left `falconnect` (commit `4871756`): `BaseHttpClient` and the Dio interceptors now live in `dart_falconnect`, and the HTTP exceptions in `dart_falmodel`. `flutter_falconnect` re-exports both; only `ConnectivityInterceptor` stayed in this repo. See the `dart-falconx-package` skill for the current names.
