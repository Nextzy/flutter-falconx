import 'package:flutter/foundation.dart';
import 'package:flutter_faltool/tools/image_compress.dart';
import 'package:image/image.dart' as img;

/// Pure-Dart backend for platforms without a native plugin (Windows, Linux).
/// Runs the decode/resize/encode in [compute] so the UI isolate stays free.
/// Supports JPEG, PNG and WebP; HEIC throws [UnsupportedError].
///
/// `keepExif` is honored for JPEG and WebP output (the only two
/// `package:image` 4.10.1 encoders that write EXIF): when `false`, the
/// decoded image's EXIF is cleared before encoding. `package:image`'s PNG
/// encoder never writes EXIF, so `keepExif` has no observable effect for
/// [CompressFormat.png].
class DartImageCompressEngine implements ImageCompressEngine {
  const new();

  @override
  Future<Uint8List> compress({
    required Uint8List bytes,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) {
    if (format == CompressFormat.heic) {
      throw UnsupportedError(
        'ImageCompressTool: HEIC is not supported on '
        '${defaultTargetPlatform.name}; use jpeg, png or webp.',
      );
    }
    return compute(
      _compressSync,
      _DartCompressRequest(
        bytes: bytes,
        minWidth: config.minWidth,
        minHeight: config.minHeight,
        quality: config.quality,
        format: format,
        autoCorrectionAngle: autoCorrectionAngle,
        keepExif: keepExif,
      ),
    );
  }
}

class _DartCompressRequest {
  const new({
    required this.bytes,
    required this.minWidth,
    required this.minHeight,
    required this.quality,
    required this.format,
    required this.autoCorrectionAngle,
    required this.keepExif,
  });

  final Uint8List bytes;
  final int minWidth;
  final int minHeight;
  final int quality;
  final CompressFormat format;
  final bool autoCorrectionAngle;
  final bool keepExif;
}

Uint8List _compressSync(_DartCompressRequest request) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(request.bytes);
  } on Object catch (e) {
    throw ImageCompressException('Cannot decode image bytes: $e');
  }
  if (decoded == null) {
    throw ImageCompressException('Cannot decode image bytes');
  }
  var image = decoded;
  if (request.autoCorrectionAngle) {
    image = img.bakeOrientation(image);
  }
  if (!request.keepExif) {
    image.exif.clear();
  }

  // Same rule as NativeImageCompressEngine: scale down so the result is
  // never smaller than minWidth x minHeight; never scale up; a 0 in either
  // dimension disables resizing on every engine. The dominant side lands
  // exactly on its minimum; the other truncates, as on the native engines.
  if (request.minWidth > 0 &&
      request.minHeight > 0 &&
      image.width > request.minWidth &&
      image.height > request.minHeight) {
    final widthDominates =
        request.minWidth * image.height >= request.minHeight * image.width;
    final width = widthDominates
        ? request.minWidth
        : image.width * request.minHeight ~/ image.height;
    final height = widthDominates
        ? image.height * request.minWidth ~/ image.width
        : request.minHeight;
    image = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }

  switch (request.format) {
    case CompressFormat.jpeg:
      return img.encodeJpg(image, quality: request.quality);
    case CompressFormat.png:
      return img.encodePng(image);
    case CompressFormat.webp:
      return img.encodeWebP(image, lossless: false, quality: request.quality);
    case CompressFormat.heic:
      throw UnsupportedError('HEIC is not supported by the Dart engine');
  }
}
