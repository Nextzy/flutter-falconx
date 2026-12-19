import 'package:flutter/foundation.dart';
import 'package:flutter_falimage/tools/image_compress.dart';
import 'package:flutter_falimage/tools/src/file_stub.dart'
    if (dart.library.io) 'package:flutter_falimage/tools/src/file_io.dart';
import 'package:image/image.dart' as img;

/// Pure-Dart backend for platforms without a native plugin (Windows, Linux).
/// Runs the decode/resize/encode in [compute] so the UI isolate stays free.
/// Supports JPEG, PNG and WebP; HEIC throws [UnsupportedError].
///
/// An animated input keeps its first frame only, as on the native engines.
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
    _requireEncodable(format);
    return compute(
      _compressBytesInWorker,
      _DartBytesRequest(
        bytes: bytes,
        options: _DartOptions(
          config: config,
          format: format,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
        ),
      ),
    );
  }

  /// Compresses the file at [path], read inside the worker isolate so the
  /// caller never holds the file bytes.
  Future<Uint8List> compressPath({
    required String path,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) {
    _requireEncodable(format);
    return compute(
      _compressPathInWorker,
      _DartPathRequest(
        path: path,
        options: _DartOptions(
          config: config,
          format: format,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
        ),
      ),
    );
  }

  void _requireEncodable(CompressFormat format) {
    if (format == CompressFormat.heic) {
      throw UnsupportedError(
        'ImageCompressTool: HEIC is not supported on '
        '${defaultTargetPlatform.name}; use jpeg, png or webp.',
      );
    }
  }
}

class _DartOptions {
  const new({
    required this.config,
    required this.format,
    required this.autoCorrectionAngle,
    required this.keepExif,
  });

  final ImageCompressConfig config;
  final CompressFormat format;
  final bool autoCorrectionAngle;
  final bool keepExif;
}

class _DartBytesRequest {
  const new({required this.bytes, required this.options});

  final Uint8List bytes;
  final _DartOptions options;
}

class _DartPathRequest {
  const new({required this.path, required this.options});

  final String path;
  final _DartOptions options;
}

Uint8List _compressBytesInWorker(_DartBytesRequest request) =>
    _compressSync(request.bytes, request.options);

Future<Uint8List> _compressPathInWorker(_DartPathRequest request) async =>
    _compressSync(await readFileBytes(request.path), request.options);

Uint8List _compressSync(Uint8List bytes, _DartOptions options) {
  final config = options.config;
  img.Image? decoded;
  try {
    // Frame 0 only: the native engines also encode a single frame.
    decoded = img.decodeImage(bytes, frame: 0);
  } on Object catch (e) {
    throw ImageCompressException('Cannot decode image bytes: $e');
  }
  if (decoded == null) {
    throw ImageCompressException('Cannot decode image bytes');
  }
  var image = decoded;
  if (options.autoCorrectionAngle) {
    image = img.bakeOrientation(image);
  }
  if (!options.keepExif) {
    image.exif.clear();
  }

  // Same rule as NativeImageCompressEngine: scale down so the result is
  // never smaller than minWidth x minHeight; never scale up; a 0 in either
  // dimension disables resizing on every engine. The dominant side lands
  // exactly on its minimum; the other truncates, as on the native engines.
  if (config.minWidth > 0 &&
      config.minHeight > 0 &&
      image.width > config.minWidth &&
      image.height > config.minHeight) {
    final widthDominates =
        config.minWidth * image.height >= config.minHeight * image.width;
    final width = widthDominates
        ? config.minWidth
        : image.width * config.minHeight ~/ image.height;
    final height = widthDominates
        ? image.height * config.minWidth ~/ image.width
        : config.minHeight;
    image = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }

  switch (options.format) {
    case CompressFormat.jpeg:
      return img.encodeJpg(image, quality: config.quality);
    case CompressFormat.png:
      return img.encodePng(image);
    case CompressFormat.webp:
      return img.encodeWebP(image, lossless: false, quality: config.quality);
    case CompressFormat.heic:
      throw UnsupportedError('HEIC is not supported by the Dart engine');
  }
}
