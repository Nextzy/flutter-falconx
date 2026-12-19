---
name: flutter-falimage-compress
description: Use when writing or changing image compression or format conversion code with flutter_falimage, including ImageCompressTool compress and compressAll, ImageInput, CompressedImage, ImageCompressProfile, and the HEIC, WebP, and web limits, or before adding an image-compress dependency, since it already re-exports CompressFormat from flutter_image_compress.
---

# flutter_falimage compress

Answers "does flutter_falimage already provide this?" here and routes "how do I call it?" to one file under `references/`. `package: flutter_falimage`; its barrel is also where `CompressFormat` comes from. The umbrella `flutter_falconx` does not include this package: list `flutter_falimage` in your own `pubspec.yaml`.

## Capability map

| Need | Use | Ref |
|---|---|---|
| Compress or convert one image | `ImageCompressTool.compress(ImageInput.bytes(...) / ImageInput.path(...))` returns `CompressedImage` | `references/compress.md` |
| Compress many images | `ImageCompressTool.compressAll` (result in input order, `null` for a failed input) | `references/compress.md` |
| Size and quality presets | `ImageCompressProfile`, `ImageCompressConfig`, `ImageCompressTool.profiles` | `references/compress.md` |
| Output bytes, format, MIME type, extension, size saved | `CompressedImage.bytes/format/mimeType/extension/reductionPercentage` | `references/compress.md` |
| Output format | `CompressFormat` (jpeg, png, webp, heic) | `references/compress.md` |
| Failure | `ImageCompressException`; `UnsupportedError` for a platform gap | `references/compress.md` |
| Third-party lib, free with this package | `CompressFormat` from `flutter_image_compress` | `references/third-party.md` |

## Do not reinvent

- Before adding a pub dependency or writing a compressor, scan the map above and `references/third-party.md`.
- Do not write a `File`-based compressor; Windows and Linux already compress through `package:image`.
- Do not import `flutter_image_compress` only for `CompressFormat`; the barrel exports it.
- The package has no `XFile` API. Read an `XFile` with `await file.readAsBytes()` and pass `ImageInput.bytes(...)`, or pass `ImageInput.path(file.path)` on a non-web platform. `XFile` comes from `cross_file`, which your app lists itself.
- Never `import 'dart:io'` in shared code; this package targets web. Use `PlatformChecker` from `flutter_faltool`, `XFile`, or `package:universal_io/io.dart` added to your own pubspec.

## Gotchas

- `ImageInput.path` throws `UnsupportedError` on web (no file system); use `ImageInput.bytes`.
- An explicit `format: CompressFormat.heic` throws `UnsupportedError` on Windows, Linux, and web. On Android and iOS it needs Android API 28+ or iOS 11+; below that the plugin rejects it: `UnsupportedError` in a release build, `ImageCompressException` in a debug build (the plugin asserts first).
- An explicit `format: CompressFormat.webp` on macOS throws `UnsupportedError`: the plugin rejects it before encoding.
- `keepExif` and `autoCorrectionAngle` are ignored on web.
- `compress` rethrows `UnsupportedError` and wraps every other failure, an engine that returns no bytes included, in `ImageCompressException`; catch both. `compressAll` never throws for one input: it maps that input to `null`. It throws `ArgumentError` for a bad option, and an exception from your `onProgress` ends it.
- With `format:` omitted, the output format is detected from the input's leading bytes: jpeg for an unknown format, and jpeg for a detected format the platform cannot encode (WebP on macOS; HEIC on web, Windows, and Linux). Read the real format from `CompressedImage.format`, `mimeType`, and `extension`, not from what you requested.
- `numberOfRetries` applies to `ImageInput.path` only and must be at least 1, else `ArgumentError`. On Android, after an `OutOfMemoryError` the plugin decodes again with a doubled sample size, at most that many times. `quality` outside 0..100 throws `ArgumentError`.
- `ImageInput.path` takes a regular file only; a directory, device, or pipe throws `ImageCompressException`. Never build the path from remote input (a deep link, a server message): the package reads any path the app gives it.
- `CompressedImage.reductionPercentage` is negative when the output is larger than the input.
- A 0 in `minWidth` or `minHeight` disables resizing on every engine; nothing is upscaled.
- An app that imports a package this barrel does not re-export (`flutter_image_compress`'s `FlutterImageCompress`, `cross_file`, `share_plus`) must list it in its own `pubspec.yaml`; otherwise `flutter analyze` flags `depend_on_referenced_packages`.

## Out of scope

General `flutter_image_compress` and `package:image` usage, and package internals.
