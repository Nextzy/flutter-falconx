import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// The output of one compression.
final class CompressedImage {
  const new({
    required this.bytes,
    required this.format,
    required this.originalSize,
  });

  final Uint8List bytes;

  /// The format of [bytes].
  final CompressFormat format;

  /// Input size in bytes.
  final int originalSize;

  int get compressedSize => bytes.length;

  /// Size saved as a percent of [originalSize]; 0 when it is 0, negative when
  /// the output is larger than the input.
  double get reductionPercentage => originalSize == 0
      ? 0
      : (originalSize - compressedSize) / originalSize * 100;

  String get mimeType {
    switch (format) {
      case CompressFormat.jpeg:
        return 'image/jpeg';
      case CompressFormat.png:
        return 'image/png';
      case CompressFormat.webp:
        return 'image/webp';
      case CompressFormat.heic:
        return 'image/heic';
    }
  }

  /// File extension with its leading dot.
  String get extension {
    switch (format) {
      case CompressFormat.jpeg:
        return '.jpg';
      case CompressFormat.png:
        return '.png';
      case CompressFormat.webp:
        return '.webp';
      case CompressFormat.heic:
        return '.heic';
    }
  }
}
