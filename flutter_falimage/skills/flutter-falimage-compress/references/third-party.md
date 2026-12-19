# Third-party

Every package here reaches your app once you depend on `flutter_falimage`. Do not list it again in your own `pubspec.yaml` just to use `CompressFormat`. List it only to use another of its symbols; keep its version within the constraint in `flutter_falimage/pubspec.yaml`, so pub resolves one copy.

| Package | For | Platform gaps |
|---|---|---|
| `flutter_image_compress` | `CompressFormat` (the only symbol the barrel exports from it), and the rest of the plugin API once you list it yourself; backs the native engine on Android, iOS, macOS, and web | HEIC output is unsupported on web; WebP output is unsupported on macOS; the web plugin ignores `keepExif` and `autoCorrectionAngle` |

## Not re-exported

Only `CompressFormat` of `flutter_image_compress` is exported; to call `FlutterImageCompress` or the rest of its API, add it to your own `pubspec.yaml`. This dependency of `flutter_falimage` is never `export`ed by the barrel. Add a package to your own `pubspec.yaml` if you reference its types directly (otherwise `flutter analyze` flags `depend_on_referenced_packages`):

| Package | Why you might import it |
|---|---|
| `image` (`package:image`) | Only used internally by the Dart engine (Windows, Linux) |

## Not dependencies

`flutter_falimage` has no `XFile` or share API and does not depend on these; add them to your own `pubspec.yaml` when the app needs them:

| Package | Why you might add it |
|---|---|
| `cross_file` | `XFile`, to read a picked file into `ImageInput.bytes` or to save `CompressedImage.bytes` |
| `share_plus` | OS share sheet for a compressed image |
