import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_falimage/flutter_falimage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

class _RecordingEngine implements ImageCompressEngine {
  new({Uint8List? output, this.onCompress})
    : output = output ?? Uint8List.fromList([9, 9, 9]);

  final Uint8List output;
  final void Function(Uint8List bytes)? onCompress;
  CompressFormat? lastFormat;
  ImageCompressConfig? lastConfig;

  @override
  Future<Uint8List> compress({
    required Uint8List bytes,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) async {
    onCompress?.call(bytes);
    lastFormat = format;
    lastConfig = config;
    return output;
  }
}

class _ThrowingEngine implements ImageCompressEngine {
  const new(this.error);

  final Object error;

  @override
  Future<Uint8List> compress({
    required Uint8List bytes,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) => Future.error(error);
}

/// Waits in [body] before it returns, so a test controls when each call ends.
class _AsyncEngine implements ImageCompressEngine {
  new(this.body);

  final Future<void> Function(Uint8List bytes) body;
  int inFlight = 0;
  int peakInFlight = 0;

  @override
  Future<Uint8List> compress({
    required Uint8List bytes,
    required ImageCompressConfig config,
    required CompressFormat format,
    bool autoCorrectionAngle = true,
    bool keepExif = false,
  }) async {
    inFlight++;
    if (inFlight > peakInFlight) peakInFlight = inFlight;
    try {
      await body(bytes);
    } finally {
      inFlight--;
    }
    return Uint8List.fromList([9, 9, 9]);
  }
}

Uint8List _png() {
  final image = img.Image(width: 20, height: 20);
  img.fill(image, color: img.ColorRgb8(0, 255, 0));
  return img.encodePng(image);
}

Uint8List _webpHeader() =>
    Uint8List.fromList([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits]);

Uint8List _heicHeader() =>
    Uint8List.fromList([0, 0, 0, 24, ...'ftypheic'.codeUnits, 0, 0, 0, 0]);

Uint8List _png30x30() {
  final image = img.Image(width: 30, height: 30);
  img.fill(image, color: img.ColorRgb8(0, 255, 0));
  return img.encodePng(image);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    ImageCompressTool.debugEngineOverride = null;
  });

  group('engine selection', () {
    test(
      'Windows and Linux use the Dart engine',
      () {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        expect(ImageCompressTool.engine, isA<DartImageCompressEngine>());
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        expect(ImageCompressTool.engine, isA<DartImageCompressEngine>());
      },
      skip: kIsWeb
          ? 'engine selection by TargetPlatform applies to native builds'
          : null,
    );

    test('Android, iOS, macOS use the native engine', () {
      for (final p in [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ]) {
        debugDefaultTargetPlatformOverride = p;
        expect(
          ImageCompressTool.engine,
          isA<NativeImageCompressEngine>(),
          reason: p.name,
        );
      }
    });

    test('web always uses the native engine', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(ImageCompressTool.engine, isA<NativeImageCompressEngine>());
    }, skip: !kIsWeb ? 'web-only behaviour' : null);
  });

  group('compress', () {
    test('detects png and reports sizes', () async {
      final engine = _RecordingEngine();
      ImageCompressTool.debugEngineOverride = engine;
      final input = _png();
      final out = await ImageCompressTool.compress(ImageInput.bytes(input));
      expect(engine.lastFormat, CompressFormat.png);
      expect(out.format, CompressFormat.png);
      expect(out.originalSize, input.length);
      expect(out.bytes, [9, 9, 9]);
    });

    test('an unknown header compresses as jpeg', () async {
      final engine = _RecordingEngine();
      ImageCompressTool.debugEngineOverride = engine;
      final out = await ImageCompressTool.compress(
        ImageInput.bytes(Uint8List.fromList([0x47, 0x49, 0x46, 0x38])),
      );
      expect(engine.lastFormat, CompressFormat.jpeg);
      expect(out.format, CompressFormat.jpeg);
    });

    test('an explicit format wins over the detected one', () async {
      final engine = _RecordingEngine();
      ImageCompressTool.debugEngineOverride = engine;
      final out = await ImageCompressTool.compress(
        ImageInput.bytes(_png()),
        format: CompressFormat.webp,
      );
      expect(engine.lastFormat, CompressFormat.webp);
      expect(out.format, CompressFormat.webp);
    });

    test(
      'config wins over profile; the profile applies without config',
      () async {
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;
        const config = ImageCompressConfig(
          minWidth: 10,
          minHeight: 20,
          quality: 30,
        );
        await ImageCompressTool.compress(
          ImageInput.bytes(_png()),
          profile: ImageCompressProfile.thumbnail,
          config: config,
        );
        expect(engine.lastConfig, same(config));
        await ImageCompressTool.compress(
          ImageInput.bytes(_png()),
          profile: ImageCompressProfile.thumbnail,
        );
        expect(
          engine.lastConfig,
          ImageCompressTool.profiles[ImageCompressProfile.thumbnail],
        );
      },
    );

    test(
      'the result format follows the engine output, not the request',
      () async {
        ImageCompressTool.debugEngineOverride = _RecordingEngine(
          output: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
        );
        final out = await ImageCompressTool.compress(
          ImageInput.bytes(_png()),
          format: CompressFormat.webp,
        );
        expect(out.format, CompressFormat.jpeg);
      },
    );

    test('empty bytes throw ImageCompressException', () async {
      ImageCompressTool.debugEngineOverride = _RecordingEngine();
      await expectLater(
        ImageCompressTool.compress(ImageInput.bytes(Uint8List(0))),
        throwsA(isA<ImageCompressException>()),
      );
    });

    test('UnsupportedError escapes; any other error is wrapped', () async {
      ImageCompressTool.debugEngineOverride = _ThrowingEngine(
        UnsupportedError('no'),
      );
      await expectLater(
        ImageCompressTool.compress(ImageInput.bytes(_png())),
        throwsA(isA<UnsupportedError>()),
      );
      ImageCompressTool.debugEngineOverride = _ThrowingEngine(StateError('x'));
      await expectLater(
        ImageCompressTool.compress(ImageInput.bytes(_png())),
        throwsA(isA<ImageCompressException>()),
      );
    });

    test(
      'ImageCompressProfile.original does not resize, '
      'through the real Dart engine',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        final out = await ImageCompressTool.compress(
          ImageInput.bytes(_png30x30()),
          profile: ImageCompressProfile.original,
          format: CompressFormat.png,
        );
        final decoded = img.decodePng(out.bytes)!;
        expect(decoded.width, 30);
        expect(decoded.height, 30);
      },
      skip: kIsWeb
          ? 'engine selection by TargetPlatform applies to native builds'
          : null,
    );

    test('a view into a larger buffer is sniffed from its own start', () async {
      final engine = _RecordingEngine();
      ImageCompressTool.debugEngineOverride = engine;
      final png = _png();
      final buffer = Uint8List(8 + png.length)
        ..setRange(8, 8 + png.length, png);
      final view = Uint8List.sublistView(buffer, 8);

      final out = await ImageCompressTool.compress(ImageInput.bytes(view));

      expect(engine.lastFormat, CompressFormat.png);
      expect(out.originalSize, png.length);
    });

    test('an empty engine output throws ImageCompressException', () async {
      ImageCompressTool.debugEngineOverride = _RecordingEngine(
        output: Uint8List(0),
      );
      await expectLater(
        ImageCompressTool.compress(ImageInput.bytes(_png())),
        throwsA(isA<ImageCompressException>()),
      );
    });

    test('numberOfRetries below 1 throws ArgumentError', () async {
      ImageCompressTool.debugEngineOverride = _RecordingEngine();
      await expectLater(
        () => ImageCompressTool.compress(
          ImageInput.bytes(_png()),
          numberOfRetries: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test(
      'quality outside 0..100 throws ArgumentError; the ends pass',
      () async {
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;
        for (final quality in [-1, 101]) {
          await expectLater(
            () => ImageCompressTool.compress(
              ImageInput.bytes(_png()),
              config: ImageCompressConfig(
                minWidth: 0,
                minHeight: 0,
                quality: quality,
              ),
            ),
            throwsA(isA<ArgumentError>()),
            reason: 'quality $quality',
          );
        }
        for (final quality in [0, 100]) {
          await ImageCompressTool.compress(
            ImageInput.bytes(_png()),
            config: ImageCompressConfig(
              minWidth: 0,
              minHeight: 0,
              quality: quality,
            ),
          );
          expect(engine.lastConfig!.quality, quality);
        }
      },
    );

    group('format detection when format is omitted', () {
      test('a WebP input compresses as jpeg on macOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;

        await ImageCompressTool.compress(ImageInput.bytes(_webpHeader()));

        expect(engine.lastFormat, CompressFormat.jpeg);
      }, skip: kIsWeb ? 'macOS rule applies to native builds' : null);

      test('an explicit WebP format is still sent on macOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;

        await ImageCompressTool.compress(
          ImageInput.bytes(_webpHeader()),
          format: CompressFormat.webp,
        );

        expect(engine.lastFormat, CompressFormat.webp);
      }, skip: kIsWeb ? 'macOS rule applies to native builds' : null);

      test('a WebP input keeps webp on Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;

        await ImageCompressTool.compress(ImageInput.bytes(_webpHeader()));

        expect(engine.lastFormat, CompressFormat.webp);
      });

      test('a HEIC input compresses as jpeg on Windows and Linux', () async {
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;
        for (final platform in [TargetPlatform.windows, TargetPlatform.linux]) {
          debugDefaultTargetPlatformOverride = platform;
          engine.lastFormat = null;

          await ImageCompressTool.compress(ImageInput.bytes(_heicHeader()));

          expect(engine.lastFormat, CompressFormat.jpeg, reason: platform.name);
        }
      });

      test('a HEIC input keeps heic on Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final engine = _RecordingEngine();
        ImageCompressTool.debugEngineOverride = engine;

        await ImageCompressTool.compress(ImageInput.bytes(_heicHeader()));

        expect(engine.lastFormat, CompressFormat.heic);
      }, skip: kIsWeb ? 'a browser cannot encode heic' : null);
    });

    test(
      'HEIC on a desktop platform surfaces UnsupportedError, '
      'not MissingPluginException',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        expect(
          () => ImageCompressTool.compress(
            ImageInput.bytes(_png()),
            format: CompressFormat.heic,
          ),
          throwsA(isA<UnsupportedError>()),
        );
      },
      skip: kIsWeb
          ? 'HEIC fallback applies to native Windows/Linux builds'
          : null,
    );
  });

  group('compressAll', () {
    test('returns results in input order', () async {
      final inputs = [
        for (final n in [1, 2, 3, 4, 5]) ImageInput.bytes(Uint8List(n)),
      ];
      ImageCompressTool.debugEngineOverride = _RecordingEngine();
      final out = await ImageCompressTool.compressAll(inputs, concurrency: 2);
      expect(out.map((e) => e!.originalSize), [1, 2, 3, 4, 5]);
    });

    test('a failing input is null; progress ends at (n, n)', () async {
      ImageCompressTool.debugEngineOverride = _RecordingEngine(
        onCompress: (bytes) {
          if (bytes.length == 2) throw StateError('bad');
        },
      );
      final calls = <(int, int)>[];
      final out = await ImageCompressTool.compressAll([
        ImageInput.bytes(Uint8List(1)..[0] = 1),
        ImageInput.bytes(Uint8List(2)),
        ImageInput.bytes(Uint8List(3)),
      ], onProgress: (done, total) => calls.add((done, total)));
      expect(out.map((e) => e == null), [false, true, false]);
      expect(out.first!.originalSize, 1);
      expect(out.last!.originalSize, 3);
      expect(calls.last, (3, 3));
    });

    test('concurrency below 1 throws ArgumentError', () async {
      await expectLater(
        ImageCompressTool.compressAll(const [], concurrency: 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('numberOfRetries below 1 throws ArgumentError, even for no '
        'inputs', () async {
      await expectLater(
        ImageCompressTool.compressAll(const [], numberOfRetries: 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('quality outside 0..100 throws ArgumentError', () async {
      await expectLater(
        ImageCompressTool.compressAll(
          const [],
          config: const ImageCompressConfig(
            minWidth: 0,
            minHeight: 0,
            quality: 101,
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('an empty list returns [] and never calls onProgress', () async {
      var calls = 0;
      final out = await ImageCompressTool.compressAll(
        const [],
        onProgress: (done, total) => calls++,
      );
      expect(out, isEmpty);
      expect(calls, 0);
    });

    test('an exception from onProgress propagates', () async {
      ImageCompressTool.debugEngineOverride = _RecordingEngine();
      await expectLater(
        ImageCompressTool.compressAll([
          ImageInput.bytes(Uint8List(1)),
        ], onProgress: (done, total) => throw StateError('progress')),
        throwsA(isA<StateError>()),
      );
    });

    test('an exception from onProgress starts no further input', () async {
      var started = 0;
      ImageCompressTool.debugEngineOverride = _AsyncEngine((bytes) async {
        started++;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      });
      await expectLater(
        ImageCompressTool.compressAll(
          [for (var n = 1; n <= 6; n++) ImageInput.bytes(Uint8List(n))],
          concurrency: 2,
          onProgress: (done, total) {
            if (done == 1) throw StateError('progress');
          },
        ),
        throwsA(isA<StateError>()),
      );
      expect(started, 2);
    });

    test('results keep input order when later inputs finish first', () async {
      ImageCompressTool.debugEngineOverride = _AsyncEngine(
        (bytes) => Future<void>.delayed(
          Duration(milliseconds: (6 - bytes.length) * 15),
        ),
      );
      final out = await ImageCompressTool.compressAll([
        for (final n in [1, 2, 3, 4, 5]) ImageInput.bytes(Uint8List(n)),
      ], concurrency: 5);
      expect(out.map((e) => e!.originalSize), [1, 2, 3, 4, 5]);
    });

    test('never runs more than concurrency inputs at once', () async {
      final engine = _AsyncEngine(
        (bytes) => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      ImageCompressTool.debugEngineOverride = engine;
      await ImageCompressTool.compressAll([
        for (var n = 1; n <= 8; n++) ImageInput.bytes(Uint8List(n)),
      ], concurrency: 3);
      expect(engine.peakInFlight, 3);
    });

    test('a slow input does not hold back the free slots', () async {
      final release = Completer<void>();
      ImageCompressTool.debugEngineOverride = _AsyncEngine((bytes) async {
        if (bytes.length == 1) await release.future;
        if (bytes.length == 5) release.complete();
      });
      final out = await ImageCompressTool.compressAll([
        for (final n in [1, 2, 3, 4, 5]) ImageInput.bytes(Uint8List(n)),
      ], concurrency: 2);
      expect(out.every((e) => e != null), isTrue);
    }, timeout: const Timeout(Duration(seconds: 5)));

    test('a list changed during the run does not change the batch', () async {
      final inputs = [
        ImageInput.bytes(Uint8List(1)),
        ImageInput.bytes(Uint8List(2)),
      ];
      ImageCompressTool.debugEngineOverride = _RecordingEngine(
        onCompress: (bytes) {
          if (bytes.length == 1) inputs.add(ImageInput.bytes(Uint8List(9)));
        },
      );
      final totals = <int>[];
      final out = await ImageCompressTool.compressAll(
        inputs,
        concurrency: 1,
        onProgress: (done, total) => totals.add(total),
      );
      expect(out, hasLength(2));
      expect(totals, [2, 2]);
    });

    test('a failure is logged once', () async {
      final logs = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
      addTearDown(() => debugPrint = original);
      ImageCompressTool.debugEngineOverride = _ThrowingEngine(StateError('x'));

      final out = await ImageCompressTool.compressAll([
        ImageInput.bytes(Uint8List(1)),
      ]);

      expect(out, [null]);
      expect(logs, hasLength(1));
    });

    test('an empty engine output is null', () async {
      ImageCompressTool.debugEngineOverride = _RecordingEngine(
        output: Uint8List(0),
      );
      final out = await ImageCompressTool.compressAll([
        ImageInput.bytes(Uint8List(3)),
      ]);
      expect(out, [null]);
    });
  });
}
