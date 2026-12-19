import 'dart:typed_data';

import 'package:flutter_falimage/flutter_falimage.dart';
import 'package:flutter_test/flutter_test.dart';

CompressedImage _image(
  CompressFormat format, {
  int size = 250,
  int original = 1000,
}) => CompressedImage(
  bytes: Uint8List(size),
  format: format,
  originalSize: original,
);

void main() {
  test('mimeType and extension follow the format', () {
    const expected = {
      CompressFormat.jpeg: ('image/jpeg', '.jpg'),
      CompressFormat.png: ('image/png', '.png'),
      CompressFormat.webp: ('image/webp', '.webp'),
      CompressFormat.heic: ('image/heic', '.heic'),
    };
    for (final entry in expected.entries) {
      final image = _image(entry.key);
      expect(image.mimeType, entry.value.$1, reason: entry.key.name);
      expect(image.extension, entry.value.$2, reason: entry.key.name);
    }
  });

  test('compressedSize is the byte length and the reduction is a percent', () {
    final image = _image(CompressFormat.jpeg);
    expect(image.compressedSize, 250);
    expect(image.reductionPercentage, 75.0);
  });

  test('reductionPercentage is negative when the output grew', () {
    final image = _image(CompressFormat.png, size: 150, original: 100);
    expect(image.reductionPercentage, -50.0);
  });

  test('reductionPercentage is 0 when originalSize is 0', () {
    expect(_image(CompressFormat.jpeg, original: 0).reductionPercentage, 0);
  });
}
