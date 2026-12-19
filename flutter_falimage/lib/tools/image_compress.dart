import 'package:flutter/foundation.dart';
import 'package:flutter_falimage/tools/src/compressed_image.dart';
import 'package:flutter_falimage/tools/src/dart_image_compress_engine.dart';
import 'package:flutter_falimage/tools/src/file_stub.dart'
    if (dart.library.io) 'package:flutter_falimage/tools/src/file_io.dart';
import 'package:flutter_falimage/tools/src/format_sniffer.dart';
import 'package:flutter_falimage/tools/src/image_compress_engine.dart';
import 'package:flutter_falimage/tools/src/image_input.dart';
import 'package:flutter_falimage/tools/src/native_image_compress_engine.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

export 'package:flutter_falimage/tools/src/compressed_image.dart';
export 'package:flutter_falimage/tools/src/dart_image_compress_engine.dart';
export 'package:flutter_falimage/tools/src/image_compress_engine.dart';
export 'package:flutter_falimage/tools/src/image_input.dart';
export 'package:flutter_falimage/tools/src/native_image_compress_engine.dart';
export 'package:flutter_image_compress/flutter_image_compress.dart'
    show CompressFormat;

/// Bytes read from a file to detect its format.
const int _headerLength = 32;

/// Image compression that works on every Flutter platform.
///
/// Android, iOS, macOS and web use `flutter_image_compress`; Windows and
/// Linux use `package:image` in a background isolate.
class ImageCompressTool {
  new _();

  static const int defaultQuality = 85;
  static const int defaultMinWidth = 1920;
  static const int defaultMinHeight = 1080;

  static const Map<ImageCompressProfile, ImageCompressConfig> profiles = {
    ImageCompressProfile.thumbnail: ImageCompressConfig(
      minWidth: 150,
      minHeight: 150,
      quality: 70,
    ),
    ImageCompressProfile.preview: ImageCompressConfig(
      minWidth: 800,
      minHeight: 600,
      quality: 80,
    ),
    ImageCompressProfile.standard: ImageCompressConfig(
      minWidth: 1920,
      minHeight: 1080,
      quality: 85,
    ),
    ImageCompressProfile.high: ImageCompressConfig(
      minWidth: 2560,
      minHeight: 1440,
      quality: 90,
    ),
    ImageCompressProfile.original: ImageCompressConfig(
      minWidth: 0,
      minHeight: 0,
      quality: 95,
    ),
  };

  /// Test seam: when set, every call uses this engine.
  @visibleForTesting
  static ImageCompressEngine? debugEngineOverride;

  /// The engine for the current platform.
  static ImageCompressEngine get engine {
    final override = debugEngineOverride;
    if (override != null) return override;
    if (kIsWeb) return const NativeImageCompressEngine();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return const NativeImageCompressEngine();
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return const DartImageCompressEngine();
    }
  }

  /// Compresses [input] into a [CompressedImage].
  ///
  /// [format] is the output format. When null it is detected from the
  /// input's leading bytes, with jpeg for an unknown format and for a
  /// detected format this platform cannot encode (webp on macOS; heic on
  /// web, Windows and Linux). [config] wins over [profile]. The result's
  /// format is detected from the output bytes, so it is never wrong when a
  /// plugin encodes a different format than requested. A [PathImageInput]
  /// throws [UnsupportedError] on web.
  ///
  /// [numberOfRetries] applies to [PathImageInput] only: on Android, the
  /// plugin retries after OutOfMemoryError with a doubled sample size, at
  /// most that many times. It must be at least 1 on every platform.
  ///
  /// Throws [ArgumentError] when [numberOfRetries] is below 1 or the quality
  /// of the resolved config is outside 0..100. Throws
  /// [ImageCompressException] on any failure other than an
  /// [UnsupportedError], which escapes unwrapped, including an engine that
  /// returns no bytes. HEIC output below Android API 28 surfaces as an
  /// [ImageCompressException] in a debug build (the plugin asserts first) and
  /// as an [UnsupportedError] in a release build.
  static Future<CompressedImage> compress(
    ImageInput input, {
    ImageCompressProfile profile = ImageCompressProfile.standard,
    ImageCompressConfig? config,
    CompressFormat? format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
    int numberOfRetries = 5,
  }) async {
    final resolved = config ?? profiles[profile]!;
    _checkOptions(resolved, numberOfRetries);
    switch (input) {
      case BytesImageInput(:final bytes):
        return _compressBytes(
          bytes,
          config: resolved,
          format: format,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
        );
      case PathImageInput(:final path):
        return _compressPath(
          path,
          config: resolved,
          format: format,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
          numberOfRetries: numberOfRetries,
        );
    }
  }

  /// Compresses [inputs], [concurrency] at a time, with the options of
  /// [compress].
  ///
  /// The result is in input order, with null where that input failed; an
  /// empty list returns `[]` without calling [onProgress]. [inputs] is read
  /// once, at the call. [onProgress] runs after each input finishes; an
  /// exception it throws ends the call with that exception, once the inputs
  /// already running finish.
  ///
  /// Throws [ArgumentError] before any work when [concurrency] or
  /// [numberOfRetries] is below 1 or the quality of the resolved config is
  /// outside 0..100.
  static Future<List<CompressedImage?>> compressAll(
    List<ImageInput> inputs, {
    ImageCompressProfile profile = ImageCompressProfile.standard,
    ImageCompressConfig? config,
    CompressFormat? format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
    int numberOfRetries = 5,
    int concurrency = 3,
    void Function(int completed, int total)? onProgress,
  }) async {
    if (concurrency < 1) {
      throw ArgumentError.value(concurrency, 'concurrency', 'must be >= 1');
    }
    _checkOptions(config ?? profiles[profile]!, numberOfRetries);
    final batch = List.of(inputs);
    final results = List<CompressedImage?>.filled(batch.length, null);
    var next = 0;
    var completed = 0;

    Future<void> work() async {
      while (next < batch.length) {
        final index = next++;
        results[index] = await _compressOrNull(
          batch[index],
          profile: profile,
          config: config,
          format: format,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
          numberOfRetries: numberOfRetries,
        );
        completed++;
        try {
          onProgress?.call(completed, batch.length);
        } on Object {
          next = batch.length;
          rethrow;
        }
      }
    }

    final workerCount = concurrency < batch.length ? concurrency : batch.length;
    await Future.wait([for (var i = 0; i < workerCount; i++) work()]);
    return results;
  }

  // ---- internals ----

  static void _checkOptions(ImageCompressConfig config, int numberOfRetries) {
    if (numberOfRetries < 1) {
      throw ArgumentError.value(
        numberOfRetries,
        'numberOfRetries',
        'must be >= 1',
      );
    }
    if (config.quality < 0 || config.quality > 100) {
      throw ArgumentError.value(
        config.quality,
        'quality',
        'must be between 0 and 100',
      );
    }
  }

  static Future<CompressedImage?> _compressOrNull(
    ImageInput input, {
    required ImageCompressProfile profile,
    required ImageCompressConfig? config,
    required CompressFormat? format,
    required bool autoCorrectionAngle,
    required bool keepExif,
    required int numberOfRetries,
  }) async {
    try {
      return await compress(
        input,
        profile: profile,
        config: config,
        format: format,
        autoCorrectionAngle: autoCorrectionAngle,
        keepExif: keepExif,
        numberOfRetries: numberOfRetries,
      );
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Failed to compress image: $e');
      return null;
    }
  }

  /// The output format: [format], else the one detected in [header] when
  /// this platform can encode it, else jpeg.
  static CompressFormat _outputFormat(
    CompressFormat? format,
    List<int> header,
  ) {
    if (format != null) return format;
    final detected = sniffCompressFormat(header);
    if (detected == null || !_canEncode(detected)) return CompressFormat.jpeg;
    return detected;
  }

  static bool _canEncode(CompressFormat format) {
    switch (format) {
      case CompressFormat.jpeg:
      case CompressFormat.png:
        return true;
      case CompressFormat.webp:
        return kIsWeb || defaultTargetPlatform != TargetPlatform.macOS;
      case CompressFormat.heic:
        if (kIsWeb) return false;
        return switch (defaultTargetPlatform) {
          TargetPlatform.android ||
          TargetPlatform.iOS ||
          TargetPlatform.macOS => true,
          TargetPlatform.windows ||
          TargetPlatform.linux ||
          TargetPlatform.fuchsia => false,
        };
    }
  }

  static Future<CompressedImage> _compressBytes(
    Uint8List bytes, {
    required ImageCompressConfig config,
    required CompressFormat? format,
    required bool autoCorrectionAngle,
    required bool keepExif,
  }) async {
    if (bytes.isEmpty) {
      throw ImageCompressException('Cannot compress empty image bytes');
    }
    final requested = _outputFormat(format, bytes);
    final output = await _guard(
      'image bytes',
      () => engine.compress(
        bytes: bytes,
        config: config,
        format: requested,
        autoCorrectionAngle: autoCorrectionAngle,
        keepExif: keepExif,
      ),
    );
    return CompressedImage(
      bytes: output,
      format: sniffCompressFormat(output) ?? requested,
      originalSize: bytes.length,
    );
  }

  /// The native engine and the Dart engine compress a file on disk by path,
  /// so the caller never holds its bytes (and the plugin can retry after an
  /// Android OutOfMemoryError). Any other engine reads the bytes first.
  static Future<CompressedImage> _compressPath(
    String path, {
    required ImageCompressConfig config,
    required CompressFormat? format,
    required bool autoCorrectionAngle,
    required bool keepExif,
    required int numberOfRetries,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'ImageInput.path: web has no file system; use ImageInput.bytes.',
      );
    }
    final size = await _regularFileSizeOrThrow(path);
    final selected = engine;
    if (selected is NativeImageCompressEngine) {
      return _compressFile(
        path,
        size: size,
        format: format,
        run: (requested) => selected.compressPath(
          path: path,
          config: config,
          format: requested,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
          numberOfRetries: numberOfRetries,
        ),
      );
    }
    if (selected is DartImageCompressEngine) {
      return _compressFile(
        path,
        size: size,
        format: format,
        run: (requested) => selected.compressPath(
          path: path,
          config: config,
          format: requested,
          autoCorrectionAngle: autoCorrectionAngle,
          keepExif: keepExif,
        ),
      );
    }
    final bytes = await _readOrThrow(path, () => readFileBytes(path));
    return _compressBytes(
      bytes,
      config: config,
      format: format,
      autoCorrectionAngle: autoCorrectionAngle,
      keepExif: keepExif,
    );
  }

  /// Compresses the file at [path] through [run], reading only its
  /// header here.
  static Future<CompressedImage> _compressFile(
    String path, {
    required int size,
    required CompressFormat? format,
    required Future<Uint8List> Function(CompressFormat requested) run,
  }) async {
    final header = await _readOrThrow(
      path,
      () => readFileHeader(path, _headerLength),
    );
    final requested = _outputFormat(format, header);
    final output = await _guard(path, () => run(requested));
    return CompressedImage(
      bytes: output,
      format: sniffCompressFormat(output) ?? requested,
      originalSize: size,
    );
  }

  /// One `stat` before any read: the path must be a non-empty regular file.
  static Future<int> _regularFileSizeOrThrow(String path) async {
    final size = await _readOrThrow(path, () => regularFileSize(path));
    if (size == null) {
      throw ImageCompressException(
        'Cannot read $path: not found or not a regular file',
      );
    }
    if (size == 0) {
      throw ImageCompressException('Cannot compress empty file $path');
    }
    return size;
  }

  static Future<T> _readOrThrow<T>(
    String path,
    Future<T> Function() read,
  ) async {
    try {
      return await read();
    } on Object catch (e) {
      throw ImageCompressException('Cannot read $path: $e');
    }
  }

  /// Runs [compress]; part of the 4.0.0 contract: [UnsupportedError] escapes
  /// unwrapped and any other failure, an empty output included, becomes an
  /// [ImageCompressException].
  static Future<Uint8List> _guard(
    String what,
    Future<Uint8List> Function() compress,
  ) async {
    final Uint8List output;
    try {
      output = await compress();
      // UnsupportedError is an Error, but callers rely on it unwrapped.
      // ignore: avoid_catching_errors
    } on UnsupportedError {
      rethrow;
    } on ImageCompressException {
      rethrow;
    } catch (e) {
      throw ImageCompressException('Failed to compress $what: $e');
    }
    if (output.isEmpty) {
      throw ImageCompressException('Compression returned no data for $what');
    }
    return output;
  }
}

/// Compression profiles for different use cases
enum ImageCompressProfile {
  /// Small thumbnails (150x150, 70% quality)
  thumbnail,

  /// Preview images (800x600, 80% quality)
  preview,

  /// Standard compression (1920x1080, 85% quality)
  standard,

  /// High quality (2560x1440, 90% quality)
  high,

  /// Minimal compression (original size, 95% quality)
  original,
}

/// Configuration for image compression
class ImageCompressConfig {
  const new({
    required this.minWidth,
    required this.minHeight,
    required this.quality,
  });

  /// Minimum width of the compressed image
  final int minWidth;

  /// Minimum height of the compressed image
  final int minHeight;

  /// Compression quality (0-100)
  final int quality;

  /// Creates a copy with optional parameter overrides
  ImageCompressConfig copyWith({int? minWidth, int? minHeight, int? quality}) {
    return ImageCompressConfig(
      minWidth: minWidth ?? this.minWidth,
      minHeight: minHeight ?? this.minHeight,
      quality: quality ?? this.quality,
    );
  }
}

/// Custom exception for image compression errors
class ImageCompressException implements Exception {
  new(this.message);

  final String message;

  @override
  String toString() => 'ImageCompressException: $message';
}
