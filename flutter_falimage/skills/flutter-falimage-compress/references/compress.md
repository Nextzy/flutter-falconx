# Compress

`package: flutter_falimage` (re-exports `CompressFormat` from `flutter_image_compress`). Compresses and converts images on every platform; takes bytes or a file path, returns bytes.

## Engines

`ImageCompressTool.engine` picks a backend per platform; tests may set `ImageCompressTool.debugEngineOverride` (`@visibleForTesting`).

| Platform | Engine | Output formats | Not supported |
|---|---|---|---|
| Android, iOS | native (`flutter_image_compress`) | jpeg, png, webp, heic | heic needs Android API 28+ or iOS 11+; the plugin rejects it below that |
| macOS | native | jpeg, png, heic | an explicit `format: webp` throws `UnsupportedError`; after `FlutterImageCompress.ignoreCheckSupportPlatform(true)` the plugin encodes JPEG, but `CompressedImage.format` reports the detected output format, jpeg |
| web | native | jpeg, png, webp | an explicit `format: heic` throws `UnimplementedError` (an `UnsupportedError`); `keepExif` and `autoCorrectionAngle` are ignored; `ImageInput.path` throws `UnsupportedError` |
| Windows, Linux | Dart (`package:image`, runs in `compute`) | jpeg, png, webp | an explicit `format: heic` throws `UnsupportedError`; a HEIC input fails to decode (`ImageCompressException`), because with `format:` omitted it compresses as jpeg; a multi-frame input keeps its first frame |

On Android, iOS, and macOS, an `ImageInput.path` that is a regular file goes to `NativeImageCompressEngine.compressPath` (`FlutterImageCompress.compressWithFile`), so the file is never read into Dart memory and Android keeps its `OutOfMemoryError` retry. On Windows and Linux, `DartImageCompressEngine.compressPath` reads the file inside the worker isolate, so the caller never holds its bytes; the decoder still holds the whole decoded image, up to about 268 M pixels.

## `ImageInput`

```dart
sealed class ImageInput {
  const factory ImageInput.bytes(Uint8List bytes); // every platform
  const factory ImageInput.path(String path);      // not on web
}
```

## `ImageCompressTool`

All-static.

```dart
static Future<CompressedImage> compress(
  ImageInput input, {
  ImageCompressProfile profile = ImageCompressProfile.standard,
  ImageCompressConfig? config,   // wins over profile
  CompressFormat? format,        // null: detected from the input's leading bytes; jpeg when unknown or not encodable here
  bool autoCorrectionAngle = true,
  bool keepExif = false,
  int numberOfRetries = 5,       // ImageInput.path only; >= 1, else ArgumentError; Android retries after OutOfMemoryError
});

static Future<List<CompressedImage?>> compressAll(
  List<ImageInput> inputs, {
  // the options of compress, plus:
  int concurrency = 3,           // must be >= 1, else ArgumentError
  void Function(int completed, int total)? onProgress,
}); // input order; null where that input failed, never throws for one input
```

`compress` and `compressAll` throw `ArgumentError` for `numberOfRetries` below 1 or a config `quality` outside 0..100; `compressAll` checks before any work, so a bad option never turns into a list of `null`. `compressAll` takes a copy of `inputs` at the call and keeps `concurrency` inputs running until none are left. An empty list returns `[]` and never calls `onProgress`; an exception thrown by `onProgress` ends `compressAll` with that exception, after the inputs already running finish.

`ImageCompressProfile` table (`ImageCompressTool.profiles`):

| Profile | minWidth × minHeight | quality |
|---|---|---|
| `thumbnail` | 150 × 150 | 70 |
| `preview` | 800 × 600 | 80 |
| `standard` (default) | 1920 × 1080 | 85 |
| `high` | 2560 × 1440 | 90 |
| `original` | 0 × 0 (no resize) | 95 |

A 0 in either dimension disables resizing on every engine; nothing is upscaled. `flutter_image_compress` turns a 0 bound into a 0x0 target, so the native engine sends `1 << 20` instead. Pass `config: ImageCompressConfig(minWidth: ..., minHeight: ..., quality: ...)` to override a profile; `copyWith` changes one field.

## `CompressedImage`

```dart
final class CompressedImage {
  final Uint8List bytes;
  final CompressFormat format;      // detected from the output bytes; the requested format when they are unrecognized
  final int originalSize;           // input size in bytes
  int get compressedSize;
  double get reductionPercentage;   // percent saved, negative when the output grew; 0 when originalSize is 0
  String get mimeType;              // image/jpeg, image/png, image/webp, image/heic
  String get extension;             // .jpg, .png, .webp, .heic (with the dot)
}
```

## Examples

Compress a picked file and upload it. `XFile` comes from `cross_file`, which the app lists itself:

```dart
final input = kIsWeb
    ? ImageInput.bytes(await pickedFile.readAsBytes())
    : ImageInput.path(pickedFile.path);

final image = await ImageCompressTool.compress(
  input,
  profile: ImageCompressProfile.preview,
);

await api.uploadPhoto(
  bytes: image.bytes,
  fileName: 'photo${image.extension}',
  contentType: image.mimeType,
);
```

Save the result with `cross_file`:

```dart
await XFile.fromData(image.bytes, mimeType: image.mimeType).saveTo(targetPath);
```

Compress a batch with progress:

```dart
final results = await ImageCompressTool.compressAll(
  [
    for (final file in pickedFiles)
      kIsWeb
          ? ImageInput.bytes(await file.readAsBytes())
          : ImageInput.path(file.path),
  ],
  concurrency: 4,
  onProgress: (done, total) => debugPrint('$done / $total'),
);
final compressed = results.nonNulls.toList();
```

`keepExif` is honored on Android, iOS, macOS, Windows, and Linux: the native engine passes it to `flutter_image_compress`; the Dart engine clears EXIF unless `keepExif: true`, for JPEG and WebP output only. `package:image`'s PNG encoder never writes EXIF, so `keepExif` has no observable effect for `CompressFormat.png` on Windows and Linux. The web plugin ignores `keepExif` and `autoCorrectionAngle`.

## Gotchas

- `ImageInput.path` throws `UnsupportedError` on web; build the input from `await file.readAsBytes()` there. On other platforms it takes a regular file only: a missing path, a directory, a device, or a pipe throws `ImageCompressException` before any read. Never build the path from remote input (a deep link, a server message).
- `compress` rethrows `UnsupportedError` (including the web plugin's `UnimplementedError` for HEIC and the macOS plugin's WebP rejection) and wraps every other failure, an empty input or an engine that returns no bytes included, in `ImageCompressException`. `compressAll` maps any per-input failure to `null`.
- HEIC output below Android API 28 is an `UnsupportedError` in a release build; in a debug build the plugin asserts first, so it surfaces as `ImageCompressException`.
- The Dart engine throws `UnsupportedError` for an explicit `format: CompressFormat.heic`. A HEIC input with `format:` omitted compresses as jpeg, and one with `format: CompressFormat.jpeg` too: both fail to decode (`package:image` has no HEIC decoder) and throw `ImageCompressException`.
- With `format:` omitted, an input in an unknown format compresses to jpeg, and so does one whose detected format the platform cannot encode (WebP on macOS; HEIC on web, Windows, and Linux). On web the browser still has to decode the input: a browser without HEIC support, such as Chrome, fails on a HEIC input with `ImageCompressException`. Pass `format:` to convert, for example `CompressFormat.png` for a PNG output from a JPEG input.
- `numberOfRetries` takes effect for `ImageInput.path` only, and Android is the only platform that retries; iOS, macOS, and web accept the value and do nothing with it. A value below 1 throws `ArgumentError` on every platform, because the Android and iOS plugin rejects it.
- A HEIC file is detected from the `ftyp` box: a HEIC brand, or a generic `mif1`/`msf1` brand next to a HEIC compatible brand. An AVIF is not HEIC.
- `XFile.fromData(bytes, name: ...)` ignores `name` on native platforms (a `cross_file` limitation); set `mimeType:` when you build one from `CompressedImage.bytes`, as in the example above.
- `CompressFormat` is exported by `flutter_falimage`; no `flutter_image_compress` import is needed to pass `format:`.
