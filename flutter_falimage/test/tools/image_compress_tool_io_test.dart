@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_falimage/flutter_falimage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'fake_image_compress_platform.dart';

Uint8List _png() {
  final image = img.Image(width: 20, height: 20);
  img.fill(image, color: img.ColorRgb8(0, 0, 255));
  return img.encodePng(image);
}

/// Counts which route a call takes through [DartImageCompressEngine].
class _SpyDartEngine extends DartImageCompressEngine {
  int compressCalls = 0;
  int compressPathCalls = 0;

  @override
  Future<Uint8List> compress({
    required Uint8List bytes,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) {
    compressCalls++;
    return super.compress(
      bytes: bytes,
      config: config,
      format: format,
      autoCorrectionAngle: autoCorrectionAngle,
      keepExif: keepExif,
    );
  }

  @override
  Future<Uint8List> compressPath({
    required String path,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) {
    compressPathCalls++;
    return super.compressPath(
      path: path,
      config: config,
      format: format,
      autoCorrectionAngle: autoCorrectionAngle,
      keepExif: keepExif,
    );
  }
}

bool _cannotOpen(File file) {
  try {
    file.openSync().closeSync();
    return false;
  } on FileSystemException {
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync(
      'image_compress_tool_io_test',
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    ImageCompressTool.debugEngineOverride = null;
    tempDir.deleteSync(recursive: true);
  });

  test('a HEIC path input with HEIC output on a desktop platform '
      'surfaces UnsupportedError', () async {
    final heicFile = File('${tempDir.path}/photo.heic')
      ..writeAsBytesSync([0, 0, 0, 24, ...'ftypheic'.codeUnits, 0, 0, 0, 0]);

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    await expectLater(
      ImageCompressTool.compress(
        ImageInput.path(heicFile.path),
        format: CompressFormat.heic,
      ),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test('a HEIC path input without format on a desktop platform '
      'fails to decode, as jpeg output', () async {
    final heicFile = File('${tempDir.path}/photo.heic')
      ..writeAsBytesSync([0, 0, 0, 24, ...'ftypheic'.codeUnits, 0, 0, 0, 0]);

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    await expectLater(
      ImageCompressTool.compress(ImageInput.path(heicFile.path)),
      throwsA(isA<ImageCompressException>()),
    );
  });

  test('a path that is not on disk throws, naming the path', () async {
    final missing = '${tempDir.path}/missing.jpg';

    await expectLater(
      ImageCompressTool.compress(ImageInput.path(missing)),
      throwsA(
        isA<ImageCompressException>().having(
          (e) => e.message,
          'message',
          contains(missing),
        ),
      ),
    );
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
    test('a directory on ${platform.name} throws, naming the path', () async {
      debugDefaultTargetPlatformOverride = platform;

      await expectLater(
        ImageCompressTool.compress(ImageInput.path(tempDir.path)),
        throwsA(
          isA<ImageCompressException>().having(
            (e) => e.message,
            'message',
            contains(tempDir.path),
          ),
        ),
      );
    });

    test('a device file on ${platform.name} throws before any read', () async {
      debugDefaultTargetPlatformOverride = platform;

      await expectLater(
        ImageCompressTool.compress(const ImageInput.path('/dev/null')),
        throwsA(
          isA<ImageCompressException>().having(
            (e) => e.message,
            'message',
            allOf(contains('/dev/null'), contains('regular file')),
          ),
        ),
      );
    }, skip: Platform.isWindows ? 'no /dev/null on Windows' : null);

    test('an unreadable file on ${platform.name} throws, naming the '
        'path', () async {
      debugDefaultTargetPlatformOverride = platform;
      final locked = File('${tempDir.path}/locked.png')
        ..writeAsBytesSync(_png());
      if (Platform.isWindows) {
        markTestSkipped('chmod does not apply on Windows');
        return;
      }
      Process.runSync('chmod', ['000', locked.path]);
      if (!_cannotOpen(locked)) {
        markTestSkipped('this user reads files whatever their mode');
        return;
      }

      await expectLater(
        ImageCompressTool.compress(ImageInput.path(locked.path)),
        throwsA(
          isA<ImageCompressException>().having(
            (e) => e.message,
            'message',
            contains(locked.path),
          ),
        ),
      );
    });

    test('an empty file on ${platform.name} throws, naming the path', () async {
      debugDefaultTargetPlatformOverride = platform;
      final empty = File('${tempDir.path}/empty.jpg')..writeAsBytesSync([]);

      await expectLater(
        ImageCompressTool.compress(ImageInput.path(empty.path)),
        throwsA(
          isA<ImageCompressException>().having(
            (e) => e.message,
            'message',
            contains(empty.path),
          ),
        ),
      );
    });
  }

  test('a path input on the Dart engine compresses the file bytes', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final source = File('${tempDir.path}/photo.png')..writeAsBytesSync(_png());

    final out = await ImageCompressTool.compress(ImageInput.path(source.path));

    expect(out.format, CompressFormat.png);
    expect(out.originalSize, source.lengthSync());
    expect(img.decodePng(out.bytes), isNotNull);
  });

  test('a path input on the Dart engine is read by the engine, not the '
      'caller', () async {
    final spy = _SpyDartEngine();
    ImageCompressTool.debugEngineOverride = spy;
    final source = File('${tempDir.path}/photo.png')..writeAsBytesSync(_png());

    final out = await ImageCompressTool.compress(ImageInput.path(source.path));

    expect(spy.compressPathCalls, 1);
    expect(spy.compressCalls, 0);
    expect(out.format, CompressFormat.png);
    expect(out.originalSize, source.lengthSync());
  });

  test('a file under 12 bytes on the Dart engine throws '
      'ImageCompressException', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final tiny = File('${tempDir.path}/tiny.bin')..writeAsBytesSync([1, 2, 3]);

    await expectLater(
      ImageCompressTool.compress(ImageInput.path(tiny.path)),
      throwsA(isA<ImageCompressException>()),
    );
  });

  group('native file-backed compression goes through compressWithFile', () {
    late FlutterImageCompressPlatform original;
    late FakeImageCompressPlatform fake;
    late File source;

    setUp(() {
      original = FlutterImageCompressPlatform.instance;
      fake = FakeImageCompressPlatform();
      FlutterImageCompressPlatform.instance = fake;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      source = File('${tempDir.path}/photo.jpg')..writeAsBytesSync(_png());
    });

    tearDown(() {
      FlutterImageCompressPlatform.instance = original;
    });

    test('compress forwards the path and numberOfRetries', () async {
      final out = await ImageCompressTool.compress(
        ImageInput.path(source.path),
        profile: ImageCompressProfile.original,
        numberOfRetries: 7,
      );

      expect(fake.withListCalls, isEmpty);
      final call = fake.withFileCalls.single;
      expect(call.path, source.path);
      expect(call.numberOfRetries, 7);
      expect(call.format, CompressFormat.png);
      expect(call.minWidth, 1 << 20);
      expect(call.minHeight, 1 << 20);
      expect(call.quality, 95);
      expect(out.bytes, [7, 7, 7]);
      expect(out.originalSize, source.lengthSync());
    });

    test('compressAll forwards numberOfRetries to every path', () async {
      final results = await ImageCompressTool.compressAll([
        ImageInput.path(source.path),
      ], numberOfRetries: 4);

      expect(results.single, isNotNull);
      expect(fake.withFileCalls.single.numberOfRetries, 4);
    });

    test(
      'a null result from compressWithFile throws ImageCompressException',
      () async {
        fake.fileOutput = null;

        await expectLater(
          ImageCompressTool.compress(ImageInput.path(source.path)),
          throwsA(isA<ImageCompressException>()),
        );
      },
    );

    test('a file under 12 bytes compresses as jpeg', () async {
      final tiny = File('${tempDir.path}/tiny.bin')
        ..writeAsBytesSync([1, 2, 3]);

      final out = await ImageCompressTool.compress(ImageInput.path(tiny.path));

      expect(fake.withFileCalls.single.format, CompressFormat.jpeg);
      expect(out.originalSize, 3);
    });

    test('an UnsupportedError from the plugin escapes unwrapped', () async {
      fake.error = UnsupportedError('webp');

      await expectLater(
        ImageCompressTool.compress(ImageInput.path(source.path)),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test(
      'compressAll maps an UnsupportedError from the plugin to null',
      () async {
        fake.error = UnsupportedError('webp');

        final out = await ImageCompressTool.compressAll([
          ImageInput.path(source.path),
        ]);

        expect(out, [null]);
      },
    );

    test('a WebP path input on macOS goes out as jpeg', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final webp = File('${tempDir.path}/photo.webp')
        ..writeAsBytesSync([
          ...'RIFF'.codeUnits,
          0,
          0,
          0,
          0,
          ...'WEBP'.codeUnits,
          ...List<int>.filled(8, 0),
        ]);

      await ImageCompressTool.compress(ImageInput.path(webp.path));

      expect(fake.withFileCalls.single.format, CompressFormat.jpeg);
    });

    test('an empty plugin result throws ImageCompressException', () async {
      fake.fileOutput = Uint8List(0);

      await expectLater(
        ImageCompressTool.compress(ImageInput.path(source.path)),
        throwsA(isA<ImageCompressException>()),
      );
    });

    test('bytes input keeps the compressWithList route', () async {
      await ImageCompressTool.compress(ImageInput.bytes(_png()));

      expect(fake.withFileCalls, isEmpty);
      expect(fake.withListCalls, hasLength(1));
    });
  });
}
